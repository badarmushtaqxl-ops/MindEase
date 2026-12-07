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
