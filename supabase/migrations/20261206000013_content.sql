-- M6 content library, favourites and before / after ratings (MASTER-PLAN §15 M6).
-- Reference: legacy/umayya-web-admin/database (content_items, favorites,
-- activity_ratings). Titles and texts are stored in the three app languages.

create table app.content_items (
  id               uuid primary key default gen_random_uuid(),
  slug             text not null unique check (slug ~ '^[a-z0-9-]{3,60}$'),
  type             text not null
                     check (type in ('exercise', 'article', 'story', 'music', 'video', 'recitation')),
  title            jsonb not null,           -- {"en": ..., "ur": ..., "ur_latn": ...}
  description      jsonb not null default '{}'::jsonb,
  body             jsonb not null default '{}'::jsonb,  -- text shown in the app (articles, steps)
  url              text check (url is null or url ~ '^https://'),
  app_route        text,                      -- an in-app screen, e.g. 'breathing-478'
  duration_minutes smallint not null default 5 check (duration_minutes between 1 and 180),
  tags             text[] not null default '{}',
  target_levels    text[] not null default '{}'
                     check (target_levels <@ array['low', 'moderate', 'high']),
  topics           text[] not null default '{}',  -- diary topic codes (app/ai/topics.py)
  is_active        boolean not null default true,
  created_by       uuid references app.users (id) on delete set null,
  created_at       timestamptz not null default now(),
  updated_at       timestamptz not null default now(),
  check (title ? 'en')
);

create index content_items_active on app.content_items (is_active, type);

create trigger content_items_set_updated_at
  before update on app.content_items
  for each row execute function app.set_updated_at();

alter table app.content_items enable row level security;
alter table app.content_items force  row level security;

-- Everyone logged in reads ACTIVE items; the admin reads and manages all
-- (soft delete = is_active false; no hard delete, ratings keep their item).
create policy content_items_read_active on app.content_items
  for select to authenticated
  using (is_active or (select app.my_role()) = 'admin');

create policy content_items_admin_insert on app.content_items
  for insert to authenticated
  with check ((select app.my_role()) = 'admin');

create policy content_items_admin_update on app.content_items
  for update to authenticated
  using ((select app.my_role()) = 'admin')
  with check ((select app.my_role()) = 'admin');

grant select, insert, update on app.content_items to authenticated;

-- ---------------------------------------------------------------------------
create table app.content_favourites (
  student_id  uuid not null references app.users (id) on delete cascade,
  content_id  uuid not null references app.content_items (id) on delete cascade,
  created_at  timestamptz not null default now(),
  primary key (student_id, content_id)
);

alter table app.content_favourites enable row level security;
alter table app.content_favourites force  row level security;

create policy content_favourites_own on app.content_favourites
  for all to authenticated
  using (student_id = (select auth.uid()))
  with check (student_id = (select auth.uid()) and (select app.my_role()) = 'student');

grant select, insert, delete on app.content_favourites to authenticated;

-- ---------------------------------------------------------------------------
-- How stressed the student felt BEFORE and AFTER an activity (1–10). For a
-- content item, or for the breathing exercise (content_id null, kind breathing).
create table app.activity_ratings (
  id            uuid primary key default gen_random_uuid(),
  student_id    uuid not null references app.users (id) on delete cascade,
  kind          text not null check (kind in ('content', 'breathing')),
  content_id    uuid references app.content_items (id) on delete set null,
  before_rating smallint not null check (before_rating between 1 and 10),
  after_rating  smallint not null check (after_rating between 1 and 10),
  created_at    timestamptz not null default now(),
  check ((kind = 'content') = (content_id is not null))
);

create index activity_ratings_student on app.activity_ratings (student_id, created_at desc);
create index activity_ratings_content on app.activity_ratings (content_id);

alter table app.activity_ratings enable row level security;
alter table app.activity_ratings force  row level security;

create policy activity_ratings_select_own on app.activity_ratings
  for select to authenticated
  using (student_id = (select auth.uid()));

create policy activity_ratings_insert_own on app.activity_ratings
  for insert to authenticated
  with check (student_id = (select auth.uid()) and (select app.my_role()) = 'student');

grant select, insert on app.activity_ratings to authenticated;

-- Average improvement (before − after) per item, for "helped others" badges.
-- Aggregate only; items with fewer than 5 ratings show nothing (rule 14 spirit).
create or replace function app.content_improvement()
returns table (content_id uuid, ratings bigint, avg_improvement numeric)
language sql
stable
security definer
set search_path = ''
as $$
  select r.content_id, count(*),
         case when count(*) >= 5
              then round(avg(r.before_rating - r.after_rating), 1) end
  from app.activity_ratings r
  where r.content_id is not null
  group by r.content_id
$$;

revoke all on function app.content_improvement() from public;
grant execute on function app.content_improvement() to authenticated;
