-- Sign-up bootstrap: every new Supabase Auth user gets its app.users row in
-- the SAME transaction (no half-made accounts). DECISIONS 2026-12-07 (Phase 7).
--
-- The phone may never choose its own power:
--   * no account_type, or anything else       → role student
--   * account_type = 'counselor'               → role counselor + a
--     counselor_profiles card with verified = FALSE; the portal stays closed
--     until the admin approves it (rule 11)
--   * admin is NEVER possible from sign-up (made by scripts/create_test_accounts.py
--     or by hand in the SQL editor)
-- Rows without an email (the dev / test shims insert only an id and make
-- app.users themselves) are skipped.
-- The auth row is read as jsonb so this also compiles on the test shim, whose
-- auth.users has only the id column.

create or replace function app.make_profile_for_auth_user(uid uuid, rec jsonb)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  meta  jsonb := coalesce(rec -> 'raw_user_meta_data', '{}'::jsonb);
  email text  := lower(nullif(trim(rec ->> 'email'), ''));
  kind  text  := case when meta ->> 'account_type' = 'counselor' then 'counselor' else 'student' end;
  fee   integer := 0;
begin
  if email is null then
    return;
  end if;

  insert into app.users (id, role, full_name, email)
  values (uid, kind, left(trim(coalesce(meta ->> 'full_name', '')), 120), email)
  on conflict (id) do nothing;

  if kind = 'counselor' then
    if coalesce(meta ->> 'fee_pkr', '') ~ '^[0-9]{1,6}$' then
      fee := least((meta ->> 'fee_pkr')::integer, 100000);
    end if;
    insert into app.counselor_profiles (user_id, title, fee_pkr, verified)
    values (uid, left(trim(coalesce(meta ->> 'title', '')), 120), fee, false)
    on conflict (user_id) do nothing;
  end if;
end;
$$;

create or replace function app.handle_new_auth_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  perform app.make_profile_for_auth_user(new.id, to_jsonb(new));
  return new;
end;
$$;

revoke all on function app.make_profile_for_auth_user(uuid, jsonb) from public, anon, authenticated;
revoke all on function app.handle_new_auth_user() from public, anon, authenticated;

drop trigger if exists mindease_on_auth_user_created on auth.users;
create trigger mindease_on_auth_user_created
  after insert on auth.users
  for each row execute function app.handle_new_auth_user();

-- Accounts made BEFORE this trigger existed get their row now, by the same
-- rules. Rows that already exist are kept as they are.
select app.make_profile_for_auth_user(a.id, to_jsonb(a)) from auth.users a;
