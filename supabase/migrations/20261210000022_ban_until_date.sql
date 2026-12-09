-- Disable = ban until a real date, not 'infinity'.
-- Supabase Auth reads auth.users.banned_until into a normal date and fails
-- with HTTP 500 on 'infinity', so a disabled user saw "something went wrong"
-- instead of "this account is disabled". 100 years is the same as the
-- Supabase admin API's longest ban.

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
     set banned_until = case when p_status = 'suspended' then now() + interval '100 years' end
   where id = p_user;
  if p_status = 'suspended' then
    delete from auth.sessions where user_id = p_user;
  end if;
  perform app.add_account_event(
    p_user, case when p_status = 'active' then 'account_enabled' else 'account_disabled' end, me
  );
end;
$$;


update auth.users
   set banned_until = now() + interval '100 years'
 where banned_until = 'infinity'::timestamptz;
