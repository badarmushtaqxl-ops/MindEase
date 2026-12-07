-- Notifications, the admin activity log and the admin's COUNT-ONLY functions
-- (MASTER-PLAN §17; CLAUDE.md rule 14: the admin never sees a diary, a chat,
-- a counsellor note or one student's stress result). Groups smaller than 5
-- are shown as NULL ("fewer than 5"), never as a number (DECISIONS 2026-12-06).
-- Reference: legacy/umayya-web-admin/database (notifications, activity_logs,
-- mindease_admin_* RPCs, small-group suppression).

-- ---------------------------------------------------------------------------
-- notifications
-- ---------------------------------------------------------------------------
create table app.notifications (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references app.users (id) on delete cascade,
  kind        text not null check (kind in (
                'appointment_booked', 'appointment_confirmed', 'appointment_rejected',
                'appointment_cancelled', 'appointment_completed',
                'counselor_verified', 'consent_given', 'consent_withdrawn')),
  data        jsonb not null default '{}'::jsonb,  -- ids only, never health data
  is_read     boolean not null default false,
  created_at  timestamptz not null default now()
);

create index notifications_user on app.notifications (user_id, created_at desc);

alter table app.notifications enable row level security;
alter table app.notifications force  row level security;

create policy notifications_own_read on app.notifications
  for select to authenticated
  using (user_id = (select auth.uid()));

create policy notifications_own_mark_read on app.notifications
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

grant select on app.notifications to authenticated;
grant update (is_read) on app.notifications to authenticated;

-- A party of an appointment notifies the OTHER party. Nobody can write a
-- notification into a stranger's list.
create or replace function app.notify_appointment(p_appointment uuid, p_kind text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  a app.appointments;
  me uuid := (select auth.uid());
  target uuid;
begin
  select * into a from app.appointments where id = p_appointment;
  if not found or me not in (a.student_id, a.counselor_id) then
    raise exception 'not a party of this appointment' using errcode = '42501';
  end if;
  if p_kind not like 'appointment\_%' then
    raise exception 'wrong kind' using errcode = '22023';
  end if;
  target := case when me = a.student_id then a.counselor_id else a.student_id end;
  insert into app.notifications (user_id, kind, data)
  values (target, p_kind, jsonb_build_object('appointment_id', a.id, 'starts_at', a.starts_at));
end;
$$;

-- A student tells a counsellor that sharing started / stopped.
create or replace function app.notify_consent(p_counselor uuid, p_active boolean)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if (select app.my_role()) is distinct from 'student'
     or not exists (select 1 from app.consents c
                    where c.student_id = (select auth.uid()) and c.counselor_id = p_counselor) then
    raise exception 'no consent row for this counsellor' using errcode = '42501';
  end if;
  insert into app.notifications (user_id, kind, data)
  values (p_counselor, case when p_active then 'consent_given' else 'consent_withdrawn' end,
          jsonb_build_object('student_id', (select auth.uid())));
end;
$$;

revoke all on function app.notify_appointment(uuid, text) from public;
revoke all on function app.notify_consent(uuid, boolean) from public;
grant execute on function app.notify_appointment(uuid, text) to authenticated;
grant execute on function app.notify_consent(uuid, boolean) to authenticated;

-- ---------------------------------------------------------------------------
-- activity_log: what happened, for the admin. Never health data, never text
-- the user wrote. A STUDENT's own actions are logged without their id, so the
-- log cannot be used to follow one student.
-- ---------------------------------------------------------------------------
create table app.activity_log (
  id          uuid primary key default gen_random_uuid(),
  actor_id    uuid references app.users (id) on delete set null,
  actor_role  text not null check (actor_role in ('student', 'counselor', 'admin', 'system')),
  action      text not null check (action ~ '^[a-z_]{3,60}$'),
  category    text not null
                check (category in ('account', 'checkin', 'appointment', 'content', 'moderation', 'system')),
  target_kind text check (target_kind ~ '^[a-z_]{3,40}$'),
  target_id   uuid,
  created_at  timestamptz not null default now()
);

create index activity_log_time on app.activity_log (created_at desc);

alter table app.activity_log enable row level security;
alter table app.activity_log force  row level security;

create policy activity_log_admin_read on app.activity_log
  for select to authenticated
  using ((select app.my_role()) = 'admin');

grant select on app.activity_log to authenticated;

create or replace function app.log_activity(
  p_action text, p_category text, p_target_kind text default null, p_target_id uuid default null
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  r text := (select app.my_role());
begin
  if r is null then
    raise exception 'not logged in' using errcode = '42501';
  end if;
  insert into app.activity_log (actor_id, actor_role, action, category, target_kind, target_id)
  values (
    case when r = 'student' then null else (select auth.uid()) end,
    r, p_action, p_category,
    case when r = 'student' then null else p_target_kind end,
    case when r = 'student' then null else p_target_id end
  );
end;
$$;

revoke all on function app.log_activity(text, text, text, uuid) from public;
grant execute on function app.log_activity(text, text, text, uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- Admin: accounts (name, email, role, status, joined) — never results,
-- diaries, chats or notes (§17.2).
-- ---------------------------------------------------------------------------
create policy users_admin_read on app.users
  for select to authenticated
  using ((select app.my_role()) = 'admin');

create or replace function app.require_admin()
returns void
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if (select app.my_role()) is distinct from 'admin' then
    raise exception 'admin only' using errcode = '42501';
  end if;
end;
$$;

create or replace function app.admin_set_user_status(p_user uuid, p_status text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform app.require_admin();
  if p_user = (select auth.uid()) then
    raise exception 'you cannot change your own account' using errcode = '42501';
  end if;
  if p_status not in ('active', 'suspended') then
    raise exception 'status must be active or suspended' using errcode = '22023';
  end if;
  update app.users set status = p_status where id = p_user;
  if not found then
    raise exception 'user not found' using errcode = 'P0002';
  end if;
end;
$$;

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
end;
$$;

-- ---------------------------------------------------------------------------
-- Admin counts. A number below 5 that is about students' wellbeing or
-- activity is returned as NULL. Account totals are not about health and are shown.
-- ---------------------------------------------------------------------------
create or replace function app.suppress_small(n bigint)
returns bigint
language sql
immutable
set search_path = ''
as $$
  select case when n < 5 then null else n end
$$;

create or replace function app.admin_counts()
returns table (
  students bigint, counselors bigint, counselors_verified bigint, counselors_waiting bigint,
  admins bigint, suspended bigint, open_reports bigint, upcoming_appointments bigint,
  content_active bigint
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform app.require_admin();
  return query
  select
    (select count(*) from app.users where role = 'student' and status = 'active'),
    (select count(*) from app.users where role = 'counselor' and status = 'active'),
    (select count(*) from app.counselor_profiles p join app.users u on u.id = p.user_id
      where p.verified and u.status = 'active'),
    (select count(*) from app.counselor_profiles p join app.users u on u.id = p.user_id
      where not p.verified and u.status = 'active'),
    (select count(*) from app.users where role = 'admin' and status = 'active'),
    (select count(*) from app.users where status = 'suspended'),
    (select count(*) from app.post_reports where status = 'open'),
    (select count(*) from app.appointments
      where status in ('pending', 'confirmed') and starts_at > now()),
    (select count(*) from app.content_items where is_active);
end;
$$;

-- Low / Moderate / High: the LATEST result of each student in the last p_days.
create or replace function app.admin_level_totals(p_days integer)
returns table (low bigint, moderate bigint, high bigint, students bigint)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform app.require_admin();
  return query
  with latest as (
    select distinct on (r.student_id) r.level
    from app.analysis_results r
    join app.users u on u.id = r.student_id and u.status = 'active'
    where r.checkin_date > current_date - p_days
    order by r.student_id, r.checkin_date desc, r.created_at desc
  )
  select app.suppress_small(count(*) filter (where level = 'low')),
         app.suppress_small(count(*) filter (where level = 'moderate')),
         app.suppress_small(count(*) filter (where level = 'high')),
         app.suppress_small(count(*))
  from latest;
end;
$$;

-- Students with at least one submitted check-in in the last p_days.
create or replace function app.admin_active_students(p_days integer)
returns bigint
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform app.require_admin();
  return (
    select app.suppress_small(count(distinct a.student_id))
    from app.assessments a
    join app.users u on u.id = a.student_id and u.status = 'active'
    where a.status = 'submitted' and a.checkin_date > current_date - p_days
  );
end;
$$;

create or replace function app.admin_active_by_day(p_days integer)
returns table (day date, students bigint)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform app.require_admin();
  return query
  select d::date,
         app.suppress_small((
           select count(distinct a.student_id)
           from app.assessments a
           where a.status = 'submitted' and a.checkin_date = d::date
         ))
  from generate_series(current_date - (p_days - 1), current_date, interval '1 day') d
  order by 1;
end;
$$;

-- Per content item: favourites and ratings (numbers below 5 → NULL), and the
-- average improvement only with 5+ ratings.
create or replace function app.admin_content_stats()
returns table (content_id uuid, slug text, favourites bigint, ratings bigint,
               avg_improvement numeric)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform app.require_admin();
  return query
  select c.id, c.slug,
         app.suppress_small((select count(*) from app.content_favourites f where f.content_id = c.id)),
         app.suppress_small((select count(*) from app.activity_ratings r where r.content_id = c.id)),
         (select case when count(*) >= 5 then round(avg(r.before_rating - r.after_rating), 1) end
            from app.activity_ratings r where r.content_id = c.id)
  from app.content_items c
  order by c.slug;
end;
$$;

do $$
declare
  f text;
begin
  foreach f in array array[
    'app.require_admin()', 'app.admin_set_user_status(uuid, text)',
    'app.admin_verify_counselor(uuid, boolean)', 'app.admin_counts()',
    'app.admin_level_totals(integer)', 'app.admin_active_students(integer)',
    'app.admin_active_by_day(integer)', 'app.admin_content_stats()'
  ] loop
    execute format('revoke all on function %s from public', f);
    execute format('grant execute on function %s to authenticated', f);
  end loop;
end
$$;
