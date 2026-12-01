-- M1: a student may take the check-in AGAIN on the same day (docs/DECISIONS.md,
-- CLAUDE.md rule 21b). Every attempt is its own assessment with a NEW set of 10
-- questions; all attempts are kept. The LATEST SUBMITTED attempt of a day is
-- the one used for that day's result and for trends (M3 combine, M4 baseline).

alter table app.assessments
  drop constraint assessments_student_id_checkin_date_key;

alter table app.assessments
  add column attempt smallint not null default 1 check (attempt between 1 and 50);

alter table app.assessments
  add constraint assessments_day_attempt unique (student_id, checkin_date, attempt);

-- At most ONE unfinished attempt per student per day (the app resumes it).
create unique index assessments_one_draft_per_day
  on app.assessments (student_id, checkin_date)
  where status = 'draft';

-- The day's check-in = its latest submitted attempt. Use THIS view (or
-- questionnaire.service.latest_for_day) for the day's result and for trends,
-- never "any assessment of that day". security_invoker → RLS of the caller.
create view app.daily_checkins
  with (security_invoker = true) as
  select distinct on (a.student_id, a.checkin_date)
         a.id as assessment_id, a.student_id, a.checkin_date, a.attempt,
         a.q_score, a.raw, a.area_scores, a.scoring_version, a.submitted_at
  from app.assessments a
  where a.status = 'submitted'
  order by a.student_id, a.checkin_date, a.attempt desc;

grant select on app.daily_checkins to authenticated;
