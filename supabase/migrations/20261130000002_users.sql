-- app.users — the MINIMUM the backend's auth check needs (current_user loads
-- role + status from here). MASTER-PLAN §7.2.
-- Owner: shared core. Umayya leads the accounts schema (student_profiles,
-- counselors, consents, sign-up bootstrap); she extends this table in her own
-- migrations — do not create app.users a second time.

create table if not exists app.users (
  id                 uuid primary key references auth.users (id) on delete cascade,
  role               text not null check (role in ('student', 'counselor', 'admin')),
  full_name          text not null default '',
  email              text,
  status             text not null default 'active'
                       check (status in ('active', 'suspended', 'deleted')),
  preferred_language text not null default 'en'
                       check (preferred_language in ('en', 'ur', 'ur_latn')),
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now()
);

create trigger users_set_updated_at
  before update on app.users
  for each row execute function app.set_updated_at();

alter table app.users enable row level security;
alter table app.users force row level security;

-- A user reads only their own row. Role and status are changed by the admin
-- module / sign-up bootstrap (added later), never by the user.
create policy users_read_own on app.users
  for select to authenticated
  using (id = (select auth.uid()));

grant select on app.users to authenticated;

-- ---------------------------------------------------------------------------
-- app.my_role(): role of the logged-in user, for use inside RLS policies.
-- SECURITY DEFINER so policies can call it without a recursive RLS check.
-- MASTER-PLAN §7.3 says the owner is mindease_system; it stays owned by the
-- migration user for now (simplest on hosted Supabase) — revisit with the
-- full RLS work.
-- ---------------------------------------------------------------------------
create or replace function app.my_role()
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select u.role
  from app.users u
  where u.id = (select auth.uid()) and u.status = 'active'
$$;

revoke all on function app.my_role() from public;
grant execute on function app.my_role() to authenticated;
