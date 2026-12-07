-- M3 habits and the combined result (MASTER-PLAN §11.3–11.4, DECISIONS 2026-12-06).
-- Reference for columns: legacy/umayya-web-admin/database (habit_logs, stress_results).
-- New tables in schema app; nothing in any live database is dropped or renamed.

-- ---------------------------------------------------------------------------
-- habit_logs: one row per student per day. A skipped habit is NULL, never 0
-- (FR3.4: the weights are re-balanced over the habits that exist).
-- ---------------------------------------------------------------------------
create table app.habit_logs (
  id            uuid primary key default gen_random_uuid(),
  student_id    uuid not null references app.users (id) on delete cascade,
  log_date      date not null,
  sleep_hours   numeric(4, 2) check (sleep_hours between 0 and 24),
  screen_hours  numeric(4, 2) check (screen_hours between 0 and 24),
  steps         integer check (steps between 0 and 100000),
  source        text not null default 'manual' check (source in ('manual', 'device')),
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  unique (student_id, log_date)
);

create index habit_logs_student_date on app.habit_logs (student_id, log_date desc);

create trigger habit_logs_set_updated_at
  before update on app.habit_logs
  for each row execute function app.set_updated_at();

alter table app.habit_logs enable row level security;
alter table app.habit_logs force  row level security;

create policy habit_logs_select_own on app.habit_logs
  for select to authenticated
  using (student_id = (select auth.uid()));

create policy habit_logs_insert_own on app.habit_logs
  for insert to authenticated
  with check (student_id = (select auth.uid()) and (select app.my_role()) = 'student');

create policy habit_logs_update_own on app.habit_logs
  for update to authenticated
  using (student_id = (select auth.uid()))
  with check (student_id = (select auth.uid()));

-- Counselor: read only with the student's active consent (rule 13).
-- Admin: no policy (rule 14).
create policy habit_logs_counselor_shared_read on app.habit_logs
  for select to authenticated
  using ((select app.is_verified_counselor()) and app.has_active_share(student_id));

grant select, insert, update on app.habit_logs to authenticated;

-- ---------------------------------------------------------------------------
-- analysis_results: the combined result of ONE submitted check-in attempt.
-- Written once and never changed (rule 19): it keeps every part, the weights
-- actually used and the scoring version, so an old result is shown exactly
-- as it was calculated. Its explanation is app.result_explanations (same id).
-- ---------------------------------------------------------------------------
create table app.analysis_results (
  id              uuid primary key default gen_random_uuid(),
  student_id      uuid not null references app.users (id) on delete cascade,
  assessment_id   uuid not null unique,
  checkin_date    date not null,
  q_score         numeric(5, 2) not null check (q_score between 0 and 100),
  d_score         numeric(5, 2) check (d_score between 0 and 100),
  h_score         numeric(5, 2) check (h_score between 0 and 100),
  habit_parts     jsonb not null default '{}'::jsonb,  -- {"sleep": 50, "screen": 75, ...}
  habit_inputs    jsonb not null default '{}'::jsonb,  -- the hours / steps used
  weights_used    jsonb not null,                       -- {"q": .5, "d": .3, "h": .2}
  final_score     numeric(5, 2) not null check (final_score between 0 and 100),
  level           text not null check (level in ('low', 'moderate', 'high')),
  scoring_version text not null,
  created_at      timestamptz not null default now(),
  foreign key (assessment_id, student_id)
    references app.assessments (id, student_id) on delete cascade
);

create index analysis_results_student_date on app.analysis_results (student_id, checkin_date desc);

alter table app.analysis_results enable row level security;
alter table app.analysis_results force  row level security;

create policy analysis_results_select_own on app.analysis_results
  for select to authenticated
  using (student_id = (select auth.uid()));

-- Only for the student's own SUBMITTED check-in.
create policy analysis_results_insert_own on app.analysis_results
  for insert to authenticated
  with check (
    student_id = (select auth.uid())
    and (select app.my_role()) = 'student'
    and exists (
      select 1 from app.assessments a
      where a.id = assessment_id and a.student_id = (select auth.uid())
        and a.status = 'submitted'
    )
  );

create policy analysis_results_counselor_shared_read on app.analysis_results
  for select to authenticated
  using ((select app.is_verified_counselor()) and app.has_active_share(student_id));

-- No update, no delete (rule 19).
grant select, insert on app.analysis_results to authenticated;

-- The explanation belongs to a result. NOT VALID: rows made by the old
-- dev-only preview route on a dev database are left alone; every new row is checked.
alter table app.result_explanations
  add constraint result_explanations_result_fk
  foreign key (result_id) references app.analysis_results (id) on delete cascade not valid;
