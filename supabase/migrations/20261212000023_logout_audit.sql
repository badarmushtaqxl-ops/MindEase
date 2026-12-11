-- Every logout in the audit log under "Logged out" (DECISIONS 2026-12-12).
--  * the "Logged out" filter (action = 'logout') also shows "everywhere";
--  * disabling an account that has open sessions ends them, and now adds a
--    "Logged out" row for that user (reason: account_disabled, by the system).
-- Sign out in the app / admin portal is already logged (app.log_my_account_event).

create or replace function app.admin_set_user_status(p_user uuid, p_status text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  me uuid := (select auth.uid());
  old_status text;
  ended integer := 0;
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
     set banned_until = case when p_status = 'suspended' then now() + interval '100 years' end
   where id = p_user;
  if p_status = 'suspended' then
    delete from auth.sessions where user_id = p_user;
    get diagnostics ended = row_count;
  end if;
  perform app.add_account_event(
    p_user, case when p_status = 'active' then 'account_enabled' else 'account_disabled' end, me
  );
  if ended > 0 then
    -- the user's open sessions ended: a "Logged out" row for them (system)
    perform app.add_account_event(
      p_user, 'logout', null, jsonb_build_object('reason', 'account_disabled')
    );
  end if;
end;
$$;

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
    and (p_action is null or ev.action = p_action
         -- "Logged out" = every way a session ends
         or (p_action = 'logout' and ev.action = 'logout_everywhere'))
    and (q is null or ev.user_name ilike '%' || q || '%' or ev.user_email ilike '%' || q || '%'
         or ev.target ilike '%' || q || '%')
  order by ev.created_at desc, ev.id
  limit least(greatest(coalesce(p_limit, 25), 1), 500)
  offset greatest(coalesce(p_offset, 0), 0);
end;
$$;

revoke all on function app.admin_audit(text, text, integer, integer, integer) from public, anon;
grant execute on function app.admin_audit(text, text, integer, integer, integer) to authenticated;
