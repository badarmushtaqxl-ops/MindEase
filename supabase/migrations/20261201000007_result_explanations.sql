-- M5: the saved explanation of a result (MASTER-PLAN §12, CLAUDE.md rule 19).
-- One row per result. Written once, never changed: an old result is always
-- shown exactly as it was explained (FR5.4).
-- result_id is M3's analysis_results.id; the foreign key is added when
-- Umayya's analysis_results table is merged.

create table app.result_explanations (
  id              uuid primary key default gen_random_uuid(),
  result_id       uuid not null unique,
  student_id      uuid not null references app.users (id) on delete cascade,
  assessment_id   uuid references app.assessments (id) on delete cascade,
  checkin_date    date not null,
  explanation     jsonb not null,  -- pieces (φ), reference, headline, reasons (3 languages)
  diary_words     jsonb not null default '{}'::jsonb,
  scoring_version text not null,
  created_at      timestamptz not null default now()
);

create index result_explanations_student_date
  on app.result_explanations (student_id, checkin_date desc);

alter table app.result_explanations enable row level security;
alter table app.result_explanations force  row level security;

create policy result_explanations_select_own on app.result_explanations
  for select to authenticated
  using (student_id = (select auth.uid()));

create policy result_explanations_insert_own on app.result_explanations
  for insert to authenticated
  with check (student_id = (select auth.uid()) and (select app.my_role()) = 'student');

-- Counselor: read only with active consent (helpers return false until the
-- consents table exists). Admin: no policy at all (rule 14). No update/delete.
create policy result_explanations_counselor_shared_read on app.result_explanations
  for select to authenticated
  using ((select app.is_verified_counselor()) and app.has_active_share(student_id));

grant select, insert on app.result_explanations to authenticated;
