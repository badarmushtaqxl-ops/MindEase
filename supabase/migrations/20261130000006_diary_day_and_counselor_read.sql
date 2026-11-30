-- M2 diary: one entry per student per day, and the counselor read-with-consent
-- policy (MASTER-PLAN §7.3, CLAUDE.md rule 13).

-- One diary entry per student per local day (it can be edited that day).
create unique index journal_entries_one_per_day
  on app.journal_entries (student_id, checkin_date);

-- ---------------------------------------------------------------------------
-- Consent helpers. The consents and counselors tables belong to Umayya's
-- accounts / M9 migrations and do not exist yet. Until they land, these two
-- functions say "no" — so a counselor sees NO diary at all. Her migration
-- replaces them (create or replace, same names and signatures) with the real
-- checks; the policy below then starts working without being changed.
-- ---------------------------------------------------------------------------
create or replace function app.is_verified_counselor()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select false
$$;

create or replace function app.has_active_share(student uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select false
$$;

revoke all on function app.is_verified_counselor() from public;
revoke all on function app.has_active_share(uuid) from public;
grant execute on function app.is_verified_counselor() to authenticated;
grant execute on function app.has_active_share(uuid) to authenticated;

-- A verified counselor may READ a student's diary only while that student's
-- share_records consent for that counselor is active. Never write. The admin
-- has no policy on journal_entries at all (rule 14).
create policy journal_entries_counselor_shared_read on app.journal_entries
  for select to authenticated
  using ((select app.is_verified_counselor()) and app.has_active_share(student_id));
