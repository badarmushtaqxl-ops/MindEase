-- RLS for the check-in tables (MASTER-PLAN §7.3, CLAUDE.md rules 12–14).
-- A student sees and writes ONLY their own rows. The admin has NO policy on
-- any of these tables (admin sees counts only, through security definer
-- functions added with M10). Counselor read-with-consent on journal_entries is
-- added together with the consents table (M9) — until then counselors see nothing.

-- Question bank and answer options: read-only for logged-in users.
alter table app.question_bank  enable row level security;
alter table app.question_bank  force  row level security;
alter table app.answer_options enable row level security;
alter table app.answer_options force  row level security;

create policy question_bank_read on app.question_bank
  for select to authenticated using (true);
create policy answer_options_read on app.answer_options
  for select to authenticated using (true);

grant select on app.question_bank  to authenticated;
grant select on app.answer_options to authenticated;

-- ---------------------------------------------------------------------------
-- assessments: students create their own; edit only while draft;
-- a submitted result is never changed in place (rule 19); no delete.
-- ---------------------------------------------------------------------------
alter table app.assessments enable row level security;
alter table app.assessments force  row level security;

create policy assessments_select_own on app.assessments
  for select to authenticated
  using (student_id = (select auth.uid()));

create policy assessments_insert_own on app.assessments
  for insert to authenticated
  with check (student_id = (select auth.uid()) and (select app.my_role()) = 'student');

create policy assessments_update_own_draft on app.assessments
  for update to authenticated
  using (student_id = (select auth.uid()) and status = 'draft')
  with check (student_id = (select auth.uid()));

grant select, insert, update on app.assessments to authenticated;

-- ---------------------------------------------------------------------------
-- assessment_questions: written once when the check-in is created.
-- ---------------------------------------------------------------------------
alter table app.assessment_questions enable row level security;
alter table app.assessment_questions force  row level security;

create policy assessment_questions_select_own on app.assessment_questions
  for select to authenticated
  using (student_id = (select auth.uid()));

create policy assessment_questions_insert_own on app.assessment_questions
  for insert to authenticated
  with check (student_id = (select auth.uid()));

grant select, insert on app.assessment_questions to authenticated;

-- ---------------------------------------------------------------------------
-- assessment_answers: own rows; insert / change only while the check-in is draft.
-- ---------------------------------------------------------------------------
alter table app.assessment_answers enable row level security;
alter table app.assessment_answers force  row level security;

create policy assessment_answers_select_own on app.assessment_answers
  for select to authenticated
  using (student_id = (select auth.uid()));

create policy assessment_answers_insert_own_draft on app.assessment_answers
  for insert to authenticated
  with check (
    student_id = (select auth.uid())
    and exists (
      select 1 from app.assessments a
      where a.id = assessment_id and a.student_id = (select auth.uid()) and a.status = 'draft'
    )
  );

create policy assessment_answers_update_own_draft on app.assessment_answers
  for update to authenticated
  using (
    student_id = (select auth.uid())
    and exists (
      select 1 from app.assessments a
      where a.id = assessment_id and a.student_id = (select auth.uid()) and a.status = 'draft'
    )
  )
  with check (student_id = (select auth.uid()));

grant select, insert, update on app.assessment_answers to authenticated;

-- ---------------------------------------------------------------------------
-- journal_entries: own rows only; the student may delete their own diary.
-- ---------------------------------------------------------------------------
alter table app.journal_entries enable row level security;
alter table app.journal_entries force  row level security;

create policy journal_entries_select_own on app.journal_entries
  for select to authenticated
  using (student_id = (select auth.uid()));

create policy journal_entries_insert_own on app.journal_entries
  for insert to authenticated
  with check (student_id = (select auth.uid()) and (select app.my_role()) = 'student');

create policy journal_entries_update_own on app.journal_entries
  for update to authenticated
  using (student_id = (select auth.uid()))
  with check (student_id = (select auth.uid()));

create policy journal_entries_delete_own on app.journal_entries
  for delete to authenticated
  using (student_id = (select auth.uid()));

grant select, insert, update, delete on app.journal_entries to authenticated;
