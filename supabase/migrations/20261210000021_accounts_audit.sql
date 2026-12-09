-- Accounts and audit log for the admin portal (DECISIONS 2026-12-10).
--
--  * app.account_events: one row per ACCOUNT event — sign up, email confirmed,
--    login, logout, password reset asked / sent, password changed, profile
--    updated, role changed, disabled / enabled, counselor approved / rejected.
--    Students are named here ONLY for these account events. Check-ins,
--    answers, results, diaries, chats and content use never appear per
--    student (rule 14). No IP address is ever stored.
--  * Supabase does not write its own auth audit table on this project, so
--    the login-side events come from a trigger on auth.users. The trigger
--    swallows its own errors: logging can never block a login.
--  * Disable = app.users.status 'suspended' AND a Supabase ban AND every
--    session ended, so the person cannot log in again until enabled.
--  * app.session_alive(): the backend checks on every request that the
--    token's session still exists, so "Sign out everywhere" and Disable work
--    at once (not only when the 1-hour access token expires).
--  * Admin read functions: accounts with last login, the audit log.

-- ---------------------------------------------------------------------------
-- The table
-- ---------------------------------------------------------------------------
create table app.account_events (
  id          uuid primary key default gen_random_uuid(),
  -- whose account the event is about
  user_id     uuid not null references app.users (id) on delete cascade,
  -- who did it (null = the person themself / Supabase)
  actor_id    uuid references app.users (id) on delete set null,
  actor_role  text not null check (actor_role in ('student', 'counselor', 'admin', 'system')),
  action      text not null check (action in (
                'sign_up', 'email_confirmed', 'login', 'logout', 'logout_everywhere',
                'password_reset_requested', 'password_reset_sent', 'password_changed',
                'profile_updated', 'role_changed', 'account_disabled', 'account_enabled',
                'counselor_approved', 'counselor_unapproved', 'counselor_rejected')),
  -- small, fixed facts only (e.g. {"fields": ["full_name"]}, {"from": "student"})
  details     jsonb not null default '{}'::jsonb
                check (jsonb_typeof(details) = 'object' and length(details::text) <= 300),
  created_at  timestamptz not null default now()
);

create index account_events_time on app.account_events (created_at desc);
create index account_events_user on app.account_events (user_id, created_at desc);

alter table app.account_events enable row level security;
alter table app.account_events force row level security;
-- No policy and no grant: only the SECURITY DEFINER functions below write or
-- read it (the admin through app.admin_audit).
revoke all on app.account_events from public, anon, authenticated;

-- Internal writer (no grant to anyone).
create or replace function app.add_account_event(
  p_user uuid, p_action text, p_actor uuid, p_details jsonb default '{}'::jsonb
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  r text := coalesce((select u.role from app.users u where u.id = p_actor), 'system');
begin
  if not exists (select 1 from app.users u where u.id = p_user) then
    return;  -- an auth user without a profile (dev shims): nothing to log
  end if;
  insert into app.account_events (user_id, actor_id, actor_role, action, details)
  values (p_user, p_actor, r, p_action, coalesce(p_details, '{}'::jsonb));
end;
$$;

revoke all on function app.add_account_event(uuid, text, uuid, jsonb)
  from public, anon, authenticated;

-- ---------------------------------------------------------------------------
-- Sign up: when the profile row is made (sign-up trigger, scripts, tests).
-- ---------------------------------------------------------------------------
create or replace function app.on_user_created()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  begin
    perform app.add_account_event(new.id, 'sign_up', new.id,
                                  jsonb_build_object('role', new.role));
  exception when others then
    null;  -- never block a sign-up because of the log
  end;
  return new;
end;
$$;

revoke all on function app.on_user_created() from public, anon, authenticated;

create trigger account_events_sign_up
  after insert on app.users
  for each row execute function app.on_user_created();

-- ---------------------------------------------------------------------------
-- Supabase Auth changes: email confirmed, login, reset asked, password changed.
-- Read through to_jsonb so the trigger only needs the columns that exist.
-- ---------------------------------------------------------------------------
create or replace function app.on_auth_user_changed()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  o jsonb := to_jsonb(old);
  n jsonb := to_jsonb(new);
begin
  begin
    if o ->> 'email_confirmed_at' is null and n ->> 'email_confirmed_at' is not null then
      perform app.add_account_event(new.id, 'email_confirmed', new.id);
    end if;
    if n ->> 'last_sign_in_at' is not null
       and n ->> 'last_sign_in_at' is distinct from o ->> 'last_sign_in_at' then
      perform app.add_account_event(new.id, 'login', new.id);
    end if;
    if n ->> 'recovery_sent_at' is not null
       and n ->> 'recovery_sent_at' is distinct from o ->> 'recovery_sent_at' then
      perform app.add_account_event(new.id, 'password_reset_requested', new.id);
    end if;
    if coalesce(o ->> 'encrypted_password', '') <> ''
       and n ->> 'encrypted_password' is distinct from o ->> 'encrypted_password' then
      perform app.add_account_event(new.id, 'password_changed', new.id);
    end if;
  exception when others then
    null;  -- never block a login, a reset or a confirmation because of the log
  end;
  return new;
end;
$$;

revoke all on function app.on_auth_user_changed() from public, anon, authenticated;

drop trigger if exists mindease_on_auth_user_changed on auth.users;
create trigger mindease_on_auth_user_changed
  after update on auth.users
  for each row execute function app.on_auth_user_changed();

-- ---------------------------------------------------------------------------
-- Events the logged-in person reports about themself (through FastAPI).
-- ---------------------------------------------------------------------------
create or replace function app.log_my_account_event(p_action text, p_fields text[] default null)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := (select auth.uid());
begin
  if me is null or (select app.my_role()) is null then
    raise exception 'not logged in' using errcode = '42501';
  end if;
  if p_action not in ('logout', 'logout_everywhere', 'profile_updated') then
    raise exception 'action not allowed' using errcode = '22023';
  end if;
  perform app.add_account_event(
    me, p_action, me,
    case when p_fields is null then '{}'::jsonb
         else jsonb_build_object('fields', to_jsonb(p_fields[1:5])) end
  );
end;
$$;

revoke all on function app.log_my_account_event(text, text[]) from public, anon;
grant execute on function app.log_my_account_event(text, text[]) to authenticated;

-- ---------------------------------------------------------------------------
-- Is the token's session still there? (Sign out everywhere, Disable.)
-- Only the caller's own sessions can be asked about.
-- ---------------------------------------------------------------------------
create or replace function app.session_alive(p_session uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from auth.sessions s
    where s.id = p_session
      and s.user_id = (select auth.uid())
      and (s.not_after is null or s.not_after > now())
  )
$$;

revoke all on function app.session_alive(uuid) from public, anon;
grant execute on function app.session_alive(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- Admin: disable / enable (now also a Supabase ban + sessions ended)
-- ---------------------------------------------------------------------------
create or replace function app.admin_set_user_status(p_user uuid, p_status text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := (select auth.uid());
  old_status text;
begin
  perform app.require_admin();
  if p_user = me then
    raise exception 'you cannot change your own account' using errcode = '42501';
  end if;
  if p_status not in ('active', 'suspended') then
    raise exception 'status must be active or suspended' using errcode = '22023';
  end if;
  select status into old_status from app.users where id = p_user for update;
  if not found then
    raise exception 'user not found' using errcode = 'P0002';
  end if;
  if old_status = p_status then
    return;  -- nothing changes, nothing logged
  end if;
  update app.users set status = p_status where id = p_user;
  update auth.users
     set banned_until = case when p_status = 'suspended' then 'infinity'::timestamptz end
   where id = p_user;
  if p_status = 'suspended' then
    delete from auth.sessions where user_id = p_user;
  end if;
  perform app.add_account_event(
    p_user, case when p_status = 'active' then 'account_enabled' else 'account_disabled' end, me
  );
end;
$$;

-- Approve / remove approval: now logged as account events.
create or replace function app.admin_verify_counselor(p_user uuid, p_verified boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform app.require_admin();
  update app.counselor_profiles
     set verified = p_verified, verified_at = case when p_verified then now() end
   where user_id = p_user;
  if not found then
    raise exception 'counsellor profile not found' using errcode = 'P0002';
  end if;
  if p_verified then
    insert into app.notifications (user_id, kind) values (p_user, 'counselor_verified');
  end if;
  perform app.add_account_event(
    p_user, case when p_verified then 'counselor_approved' else 'counselor_unapproved' end,
    (select auth.uid())
  );
end;
$$;

-- Reject a WAITING counselor = disable the account (can be undone by Enable).
create or replace function app.admin_reject_counselor(p_user uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform app.require_admin();
  if not exists (
    select 1 from app.counselor_profiles p join app.users u on u.id = p.user_id
    where p.user_id = p_user and not p.verified and u.status = 'active'
  ) then
    raise exception 'not a waiting counselor' using errcode = 'P0002';
  end if;
  perform app.admin_set_user_status(p_user, 'suspended');
  perform app.add_account_event(p_user, 'counselor_rejected', (select auth.uid()));
end;
$$;

revoke all on function app.admin_reject_counselor(uuid) from public, anon;
grant execute on function app.admin_reject_counselor(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- Admin: edit a user's name and role (student <-> counselor only).
-- A role changes only while the account has no check-ins and no appointments.
-- Errors: 42501 own account, ME002 admin account, 22023 bad name / role,
-- ME001 role change refused (the account has data), P0002 not found.
-- ---------------------------------------------------------------------------
create or replace function app.admin_update_user(p_user uuid, p_name text, p_role text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := (select auth.uid());
  cur app.users%rowtype;
  nm text := app.normalize_name(p_name);
begin
  perform app.require_admin();
  if p_user = me then
    raise exception 'edit your own account under My profile' using errcode = '42501';
  end if;
  select * into cur from app.users where id = p_user for update;
  if not found then
    raise exception 'user not found' using errcode = 'P0002';
  end if;
  if cur.role = 'admin' then
    raise exception 'admin accounts are not edited here' using errcode = 'ME002';
  end if;
  if not app.is_valid_name(nm) then
    raise exception 'invalid_name' using errcode = '22023';
  end if;
  if p_role not in ('student', 'counselor') then
    raise exception 'role must be student or counselor' using errcode = '22023';
  end if;

  if p_role <> cur.role then
    if exists (select 1 from app.assessments a where a.student_id = p_user)
       or exists (select 1 from app.appointments a
                  where a.student_id = p_user or a.counselor_id = p_user) then
      raise exception 'role_has_data' using errcode = 'ME001';
    end if;
    if p_role = 'counselor' then
      update app.users set role = 'counselor', age = null, department = null where id = p_user;
      insert into app.counselor_profiles (user_id, title, fee_pkr, verified)
      values (p_user, '', 0, false)
      on conflict (user_id) do nothing;
    else
      delete from app.consents where counselor_id = p_user;
      delete from app.counselor_profiles where user_id = p_user;
      update app.users set role = 'student' where id = p_user;
    end if;
    perform app.add_account_event(
      p_user, 'role_changed', me, jsonb_build_object('from', cur.role, 'to', p_role)
    );
  end if;

  if nm <> cur.full_name then
    update app.users set full_name = nm where id = p_user;
    perform app.add_account_event(
      p_user, 'profile_updated', me, jsonb_build_object('fields', jsonb_build_array('full_name'))
    );
  end if;
end;
$$;

revoke all on function app.admin_update_user(uuid, text, text) from public, anon;
grant execute on function app.admin_update_user(uuid, text, text) to authenticated;

-- The backend sent a reset email for a user (admin "Reset password").
create or replace function app.admin_log_reset_sent(p_user uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform app.require_admin();
  if not exists (select 1 from app.users where id = p_user) then
    raise exception 'user not found' using errcode = 'P0002';
  end if;
  perform app.add_account_event(p_user, 'password_reset_sent', (select auth.uid()));
end;
$$;

revoke all on function app.admin_log_reset_sent(uuid) from public, anon;
grant execute on function app.admin_log_reset_sent(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- Admin: accounts with last login (Users & roles page)
-- ---------------------------------------------------------------------------
create or replace function app.admin_accounts(
  p_q text default null,
  p_role text default null,
  p_status text default null,
  p_pending boolean default false,
  p_sort text default 'joined',
  p_limit integer default 50,
  p_offset integer default 0,
  p_id uuid default null
)
returns table (
  id uuid, full_name text, email text, role text, status text,
  created_at timestamptz, last_sign_in_at timestamptz, email_confirmed boolean,
  counselor_verified boolean, has_data boolean, total bigint
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  q text := nullif(trim(coalesce(p_q, '')), '');
begin
  perform app.require_admin();
  return query
  select u.id, u.full_name, u.email, u.role, u.status, u.created_at,
         a.last_sign_in_at, a.email_confirmed_at is not null,
         case when u.role = 'counselor' then coalesce(p.verified, false) end,
         exists (select 1 from app.assessments s where s.student_id = u.id)
           or exists (select 1 from app.appointments x
                      where x.student_id = u.id or x.counselor_id = u.id),
         count(*) over ()
  from app.users u
  left join auth.users a on a.id = u.id
  left join app.counselor_profiles p on p.user_id = u.id
  where (p_id is null or u.id = p_id)
    and (p_role is null or u.role = p_role)
    and (p_status is null or u.status = p_status)
    and (not p_pending or (u.role = 'counselor' and not coalesce(p.verified, false)
                           and u.status = 'active'))
    and (q is null or u.full_name ilike '%' || q || '%' or u.email ilike '%' || q || '%')
  order by
    case when p_sort = 'name' then lower(u.full_name) end asc,
    case when p_sort = 'last_login' then a.last_sign_in_at end desc nulls last,
    u.created_at desc
  limit least(greatest(coalesce(p_limit, 50), 1), 200)
  offset greatest(coalesce(p_offset, 0), 0);
end;
$$;

revoke all on function app.admin_accounts(text, text, text, boolean, text, integer, integer, uuid)
  from public, anon;
grant execute on function app.admin_accounts(text, text, text, boolean, text, integer, integer, uuid)
  to authenticated;

-- ---------------------------------------------------------------------------
-- Admin: the audit log = account events + the admin's own content and
-- moderation actions (app.activity_log). Never results, answers, diaries,
-- chats, notes or IP addresses. Student rows of activity_log stay out (they
-- are anonymous by design).
-- ---------------------------------------------------------------------------
create or replace function app.admin_audit(
  p_action text default null,
  p_q text default null,
  p_days integer default 30,
  p_limit integer default 25,
  p_offset integer default 0
)
returns table (
  id uuid, created_at timestamptz,
  user_name text, user_email text, user_role text,
  action text, target text, details jsonb, total bigint
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  q text := nullif(trim(coalesce(p_q, '')), '');
begin
  perform app.require_admin();
  return query
  with ev as (
    -- account events: "user" = who did it; "target" = the account, when
    -- somebody else (the admin) acted on it
    select e.id, e.created_at,
           coalesce(a.full_name, s.full_name) as user_name,
           coalesce(a.email, s.email) as user_email,
           case when e.actor_id is null or e.actor_id = e.user_id then s.role
                else e.actor_role end as user_role,
           e.action,
           case when e.actor_id is not null and e.actor_id <> e.user_id
                then coalesce(nullif(s.full_name, ''), s.email) end as target,
           e.details
    from app.account_events e
    join app.users s on s.id = e.user_id
    left join app.users a on a.id = e.actor_id
    union all
    -- the admin's content / moderation actions (and older account actions)
    select l.id, l.created_at, a.full_name, a.email, l.actor_role,
           case l.action
             when 'content_created' then 'content_added'
             when 'content_updated' then 'content_edited'
             when 'content_deactivated' then 'content_hidden'
             when 'content_thumbnail_set' then 'content_picture_changed'
             when 'content_thumbnail_removed' then 'content_picture_removed'
             when 'account_deactivated' then 'account_disabled'
             when 'account_reactivated' then 'account_enabled'
             else l.action end,
           case l.target_kind
             when 'content' then (select c.title ->> 'en' from app.content_items c
                                  where c.id = l.target_id)
             when 'user' then (select coalesce(nullif(t.full_name, ''), t.email)
                               from app.users t where t.id = l.target_id)
             when 'post' then 'Reported post'
             when 'reply' then 'Reported reply'
           end,
           '{}'::jsonb
    from app.activity_log l
    left join app.users a on a.id = l.actor_id
    where l.actor_role = 'admin'
  )
  select ev.id, ev.created_at, ev.user_name, ev.user_email, ev.user_role,
         ev.action, ev.target, ev.details, count(*) over ()
  from ev
  where ev.created_at > now() - make_interval(days => least(greatest(coalesce(p_days, 30), 1), 366))
    and (p_action is null or ev.action = p_action)
    and (q is null or ev.user_name ilike '%' || q || '%' or ev.user_email ilike '%' || q || '%'
         or ev.target ilike '%' || q || '%')
  order by ev.created_at desc, ev.id
  limit least(greatest(coalesce(p_limit, 25), 1), 500)
  offset greatest(coalesce(p_offset, 0), 0);
end;
$$;

revoke all on function app.admin_audit(text, text, integer, integer, integer) from public, anon;
grant execute on function app.admin_audit(text, text, integer, integer, integer) to authenticated;

-- ---------------------------------------------------------------------------
-- Accounts that already exist: one "sign up" row each, at their real time,
-- so the log does not start empty. (No logins: their history is unknown.)
-- ---------------------------------------------------------------------------
insert into app.account_events (user_id, actor_id, actor_role, action, details, created_at)
select u.id, u.id, u.role, 'sign_up', jsonb_build_object('role', u.role), u.created_at
from app.users u;

-- Accounts already suspended get the matching Supabase ban.
update auth.users a set banned_until = 'infinity'::timestamptz
from app.users u
where u.id = a.id and u.status = 'suspended' and a.banned_until is null;
