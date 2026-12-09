-- ONLY for testing the migrations on a plain postgres:17 Docker container
-- (no full Supabase stack). Creates the few Supabase pieces our migrations use:
-- the roles anon / authenticated / service_role, auth.users and auth.uid().
-- Never run this on the real Supabase project — it already has all of these.

create role anon nologin noinherit;
create role authenticated nologin noinherit;
create role service_role nologin noinherit bypassrls;

create schema auth;
grant usage on schema auth to anon, authenticated, service_role;

create table auth.users (id uuid primary key);

create function auth.uid() returns uuid
language sql stable
as $$
  select nullif(
    coalesce(
      current_setting('request.jwt.claim.sub', true),
      nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'sub'
    ),
    ''
  )::uuid
$$;

grant execute on function auth.uid() to anon, authenticated, service_role;

-- The auth.users columns and auth.sessions that migration 0021 (account
-- events, last login, disable = ban, session check) reads. Same names and
-- types as on Supabase.
alter table auth.users
  add column email text,
  add column encrypted_password text,
  add column email_confirmed_at timestamptz,
  add column last_sign_in_at timestamptz,
  add column recovery_sent_at timestamptz,
  add column banned_until timestamptz,
  add column raw_user_meta_data jsonb,
  add column raw_app_meta_data jsonb,
  add column created_at timestamptz default now();

create table auth.sessions (
  id         uuid primary key,
  user_id    uuid not null references auth.users (id) on delete cascade,
  created_at timestamptz default now(),
  not_after  timestamptz
);
