-- MindEase: private schema `app` and the two backend database roles.
-- MASTER-PLAN §5.3, §7.1. The schema `app` is NOT in the Data API's exposed
-- schemas (see supabase/config.jsonc → api.schemas), so the Flutter app cannot
-- reach these tables directly — everything goes through FastAPI (CLAUDE.md rule 9).

create schema if not exists app;

-- Nobody gets anything by default.
revoke all on schema app from public;
revoke all on schema app from anon;

-- ---------------------------------------------------------------------------
-- Roles
--   mindease_api    → the backend logs in with this for every user request,
--                     then runs SET LOCAL ROLE authenticated (RLS applies).
--   mindease_system → webhook + scheduled jobs only; gets exactly the grants
--                     those jobs need (added in their own migrations).
-- The password of mindease_api is set BY HAND in the SQL editor, never in git:
--   alter role mindease_api with password '<strong password>';
-- ---------------------------------------------------------------------------
do $$
begin
  if not exists (select 1 from pg_roles where rolname = 'mindease_api') then
    create role mindease_api with login noinherit;
  end if;
  if not exists (select 1 from pg_roles where rolname = 'mindease_system') then
    create role mindease_system with nologin noinherit;
  end if;
end
$$;

-- mindease_api may switch to `authenticated` (user requests) or
-- `mindease_system` (webhook / jobs). With NOINHERIT it has no table rights of
-- its own: it must SET ROLE first, so a forgotten SET LOCAL ROLE fails closed.
grant authenticated to mindease_api;
grant mindease_system to mindease_api;

grant usage on schema app to authenticated;
grant usage on schema app to mindease_system;

-- ---------------------------------------------------------------------------
-- Shared helper: keep updated_at current.
-- ---------------------------------------------------------------------------
create or replace function app.set_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;
