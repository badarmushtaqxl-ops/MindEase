-- Age and department in the student profile, and the sign-up trigger checks
-- the sign-up details itself (DECISIONS 2026-12-09).
--
-- Supabase sign-up goes from the app straight to Supabase Auth: FastAPI never
-- sees it. So THIS trigger is the server-side wall for sign-up data ("never
-- trust the app"): a student sign-up with a bad name, age or department is
-- refused (the whole sign-up rolls back, no auth user is made). The same rules
-- are in backend/app/core/credentials.py and app/lib/core/validation/credentials.dart.
--
-- Old accounts and counselors keep age / department empty (null); the app asks
-- a student once to complete the profile (with Skip).

alter table app.users
  add column if not exists age smallint,
  add column if not exists department text;

-- Keep AGE_MIN / AGE_MAX of credentials.py and credentials.dart inside this
-- range. Making the app stricter (e.g. 17 or 18) needs no change here; a wider
-- range needs a NEW migration.
alter table app.users
  add constraint users_age_range check (age is null or age between 15 and 30);

alter table app.users
  add constraint users_department_known check (
    department is null
    or department in ('cs', 'se', 'ece', 'me', 'ce', 'ms', 'math', 'phy', 'hum', 'other')
  );

-- Name rule: English / Latin letters and Urdu (Arabic) script letters with
-- their vowel marks, single spaces between words, 2-50 characters after
-- trimming (spaces inside collapsed). No digits (also no ۰-۹), dots, hyphens
-- or symbols. Input must already be normalised (app.normalize_name).
create or replace function app.normalize_name(n text)
returns text
language sql
immutable
set search_path = ''
as $$
  select regexp_replace(trim(coalesce(n, '')), ' {2,}', ' ', 'g')
$$;

create or replace function app.is_valid_name(n text)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select char_length(n) between 2 and 50
     and n ~ '^[A-Za-z\u00C0-\u00D6\u00D8-\u00F6\u00F8-\u024F\u0610-\u061A\u0620-\u065F\u066E-\u06D3\u06D5-\u06DC\u06DF-\u06E8\u06EA-\u06EF\u06FA-\u06FC\u06FF\u0750-\u077F\u200C]+( [A-Za-z\u00C0-\u00D6\u00D8-\u00F6\u00F8-\u024F\u0610-\u061A\u0620-\u065F\u066E-\u06D3\u06D5-\u06DC\u06DF-\u06E8\u06EA-\u06EF\u06FA-\u06FC\u06FF\u0750-\u077F\u200C]+)*$'
     -- a word of only zero-width non-joiners is not a word
     and n !~ '(^| )\u200C+( |$)'
$$;

revoke all on function app.normalize_name(text) from public, anon, authenticated;
revoke all on function app.is_valid_name(text) from public, anon, authenticated;

-- Same rules as migration 0018 (role never chosen by the phone; admin never
-- from sign-up), plus the checks above. Rows without an email (the dev / test
-- shims) are still skipped.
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
  nm    text  := app.normalize_name(meta ->> 'full_name');
  age_t text  := trim(coalesce(meta ->> 'age', ''));
  dept  text  := trim(coalesce(meta ->> 'department', ''));
  fee   integer := 0;
begin
  if email is null then
    return;
  end if;

  if not app.is_valid_name(nm) then
    raise exception 'invalid_name: Please enter your name using letters only.'
      using errcode = '22023';
  end if;

  if kind = 'student' then
    if (case when age_t ~ '^[0-9]{1,3}$' then age_t::integer else -1 end) not between 15 and 30 then
      raise exception 'age_out_of_range: Age must be between 15 and 30.'
        using errcode = '22023';
    end if;
    if dept not in ('cs', 'se', 'ece', 'me', 'ce', 'ms', 'math', 'phy', 'hum', 'other') then
      raise exception 'unknown_department: Please choose your department from the list.'
        using errcode = '22023';
    end if;
  end if;

  insert into app.users (id, role, full_name, email, age, department)
  values (
    uid, kind, nm, email,
    case when kind = 'student' then age_t::smallint end,
    case when kind = 'student' then dept end
  )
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

revoke all on function app.make_profile_for_auth_user(uuid, jsonb) from public, anon, authenticated;

-- A student edits their OWN name, age and department (PATCH /api/v1/me/profile).
-- Only these three columns: role, status and email stay out of reach.
create policy users_update_own_profile on app.users
  for update to authenticated
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

grant update (full_name, age, department) on app.users to authenticated;
