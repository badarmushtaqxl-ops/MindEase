-- M10 admin dashboard (2026-12-07, DECISIONS): content views, the smallest
-- group size as a setting, the overview numbers with last week's for the
-- trend arrows, and richer content stats. Still COUNTS ONLY (rule 14).

-- ---------------------------------------------------------------------------
-- Content views: one row per student, item and day (opened in the Library).
-- Only counted for the admin; a student cannot read the table.
-- ---------------------------------------------------------------------------
create table app.content_views (
  content_id uuid not null references app.content_items (id) on delete cascade,
  student_id uuid not null references app.users (id) on delete cascade,
  viewed_on  date not null default current_date,
  primary key (content_id, student_id, viewed_on)
);

alter table app.content_views enable row level security;
alter table app.content_views force  row level security;

create policy content_views_insert_own on app.content_views
  for insert to authenticated
  with check (student_id = (select auth.uid()) and (select app.my_role()) = 'student');

grant insert on app.content_views to authenticated;

-- ---------------------------------------------------------------------------
-- The smallest group the admin may see. Real rule: 5. The backend sets
-- app.min_group_size for each admin request from ADMIN_MIN_GROUP_SIZE, which
-- may be below 5 only with APP_ENV=dev (made-up demo data). Never below 1.
-- ---------------------------------------------------------------------------
create or replace function app.min_group_size()
returns integer
language sql
stable
set search_path = ''
as $$
  select greatest(1, coalesce(nullif(current_setting('app.min_group_size', true), '')::integer, 5))
$$;

create or replace function app.suppress_small(n bigint)
returns bigint
language sql
stable
set search_path = ''
as $$
  select case when n < app.min_group_size() then null else n end
$$;

-- ---------------------------------------------------------------------------
-- Dashboard numbers: this week (last 7 days) and the week before, for the
-- trend arrows. Wellbeing / activity numbers go through suppress_small.
-- ---------------------------------------------------------------------------
create or replace function app.admin_overview()
returns table (
  students bigint, students_new_week bigint, students_new_prev_week bigint,
  active_today bigint, active_yesterday bigint,
  checkins_week bigint, checkins_prev_week bigint,
  content_active bigint, content_new_week bigint,
  counselors_waiting bigint,
  appointments_week bigint, appointments_prev_week bigint,
  min_group_size integer
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform app.require_admin();
  return query
  with checkins as (
    select a.student_id, a.checkin_date
    from app.assessments a
    join app.users u on u.id = a.student_id and u.status = 'active'
    where a.status = 'submitted' and a.checkin_date > current_date - 14
    group by 1, 2  -- one check-in per student and day (rule 21b)
  )
  select
    (select count(*) from app.users where role = 'student' and status = 'active'),
    (select count(*) from app.users where role = 'student' and created_at > now() - interval '7 days'),
    (select count(*) from app.users where role = 'student'
       and created_at <= now() - interval '7 days' and created_at > now() - interval '14 days'),
    app.suppress_small((select count(*) from checkins where checkin_date = current_date)),
    app.suppress_small((select count(*) from checkins where checkin_date = current_date - 1)),
    app.suppress_small((select count(*) from checkins where checkin_date > current_date - 7)),
    app.suppress_small((select count(*) from checkins where checkin_date <= current_date - 7)),
    (select count(*) from app.content_items where is_active),
    (select count(*) from app.content_items where created_at > now() - interval '7 days'),
    (select count(*) from app.counselor_profiles p join app.users u on u.id = p.user_id
      where not p.verified and u.status = 'active'),
    (select count(*) from app.appointments where created_at > now() - interval '7 days'),
    (select count(*) from app.appointments
      where created_at <= now() - interval '7 days' and created_at > now() - interval '14 days'),
    app.min_group_size();
end;
$$;

-- Per item: views, favourites, ratings, and the average stress rating before
-- and after (only with enough ratings). Small numbers → NULL.
drop function app.admin_content_stats();
create function app.admin_content_stats()
returns table (content_id uuid, slug text, views bigint, favourites bigint, ratings bigint,
               avg_before numeric, avg_after numeric, avg_improvement numeric)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform app.require_admin();
  return query
  select c.id, c.slug,
         app.suppress_small((select count(*) from app.content_views v where v.content_id = c.id)),
         app.suppress_small((select count(*) from app.content_favourites f where f.content_id = c.id)),
         app.suppress_small(r.n),
         case when r.n >= app.min_group_size() then r.before end,
         case when r.n >= app.min_group_size() then r.after end,
         case when r.n >= app.min_group_size() then round(r.before - r.after, 1) end
  from app.content_items c
  cross join lateral (
    select count(*) as n,
           round(avg(x.before_rating), 1) as before,
           round(avg(x.after_rating), 1) as after
    from app.activity_ratings x where x.content_id = c.id
  ) r
  order by c.slug;
end;
$$;

do $$
declare
  f text;
begin
  foreach f in array array['app.admin_overview()', 'app.admin_content_stats()'] loop
    execute format('revoke all on function %s from public', f);
    execute format('grant execute on function %s to authenticated', f);
  end loop;
end
$$;
