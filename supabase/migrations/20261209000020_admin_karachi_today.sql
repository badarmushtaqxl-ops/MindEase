-- The admin's "today" is the Karachi day (2026-12-09, DECISIONS).
--
-- Check-ins are saved with the student's local (Asia/Karachi) date, but the
-- admin counts compared them with current_date, which is the UTC date on
-- Supabase. Between 00:00 and 05:00 Karachi time "Active today" therefore
-- looked at yesterday. Every admin count now uses app.local_today().
--
-- Old migrations are not edited; the four functions are replaced here with
-- the same bodies, only current_date → app.local_today().

-- The moment "now". Tests may fake it with
--   set local app.fake_now = '2026-12-09 02:30:00+05';
-- The API never sets it (a student cannot run SQL); empty = the real clock.
create or replace function app.local_now()
returns timestamptz
language sql
stable
set search_path = ''
as $$
  select coalesce(nullif(current_setting('app.fake_now', true), '')::timestamptz, now());
$$;

-- Today's date in Karachi, the day a check-in is saved under.
create or replace function app.local_today()
returns date
language sql
stable
set search_path = ''
as $$
  select (app.local_now() at time zone 'Asia/Karachi')::date;
$$;

grant execute on function app.local_now() to authenticated;
grant execute on function app.local_today() to authenticated;

-- A content view counts for the Karachi day it happened on.
alter table app.content_views alter column viewed_on set default app.local_today();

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
    where a.status = 'submitted' and a.checkin_date > app.local_today() - 14
    group by 1, 2  -- one check-in per student and day (rule 21b)
  )
  select
    (select count(*) from app.users where role = 'student' and status = 'active'),
    (select count(*) from app.users where role = 'student' and created_at > now() - interval '7 days'),
    (select count(*) from app.users where role = 'student'
       and created_at <= now() - interval '7 days' and created_at > now() - interval '14 days'),
    app.suppress_small((select count(*) from checkins where checkin_date = app.local_today())),
    app.suppress_small((select count(*) from checkins where checkin_date = app.local_today() - 1)),
    app.suppress_small((select count(*) from checkins where checkin_date > app.local_today() - 7)),
    app.suppress_small((select count(*) from checkins where checkin_date <= app.local_today() - 7)),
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

create or replace function app.admin_level_totals(p_days integer)
returns table (low bigint, moderate bigint, high bigint, students bigint)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform app.require_admin();
  return query
  with latest as (
    select distinct on (r.student_id) r.level
    from app.analysis_results r
    join app.users u on u.id = r.student_id and u.status = 'active'
    where r.checkin_date > app.local_today() - p_days
    order by r.student_id, r.checkin_date desc, r.created_at desc
  )
  select app.suppress_small(count(*) filter (where level = 'low')),
         app.suppress_small(count(*) filter (where level = 'moderate')),
         app.suppress_small(count(*) filter (where level = 'high')),
         app.suppress_small(count(*))
  from latest;
end;
$$;

create or replace function app.admin_active_students(p_days integer)
returns bigint
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform app.require_admin();
  return (
    select app.suppress_small(count(distinct a.student_id))
    from app.assessments a
    join app.users u on u.id = a.student_id and u.status = 'active'
    where a.status = 'submitted' and a.checkin_date > app.local_today() - p_days
  );
end;
$$;

create or replace function app.admin_active_by_day(p_days integer)
returns table (day date, students bigint)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform app.require_admin();
  return query
  select d::date,
         app.suppress_small((
           select count(distinct a.student_id)
           from app.assessments a
           where a.status = 'submitted' and a.checkin_date = d::date
         ))
  from generate_series(app.local_today() - (p_days - 1), app.local_today(), interval '1 day') d
  order by 1;
end;
$$;
