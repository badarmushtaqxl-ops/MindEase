-- RLS test for the check-in tables. Proves "RLS is the second wall"
-- (CLAUDE.md rule 12): even a buggy route cannot read another student's rows.
--
-- Run against a LOCAL database only (supabase start, or the Docker test in
-- supabase/tests/README.md). Everything runs inside one transaction and is
-- rolled back at the end. Any failed check stops the script with "FAIL: ...".
--   psql "<local db url>" -v ON_ERROR_STOP=1 -f supabase/tests/checkin_rls_test.sql

\set ON_ERROR_STOP 1
begin;

-- ---------------------------------------------------------------- setup (owner)
insert into auth.users (id) values
  ('00000000-0000-0000-0000-00000000000a'),   -- student A
  ('00000000-0000-0000-0000-00000000000b'),   -- student B
  ('00000000-0000-0000-0000-00000000000c');   -- counselor C

insert into app.users (id, role, full_name) values
  ('00000000-0000-0000-0000-00000000000a', 'student',   'Test Student A'),
  ('00000000-0000-0000-0000-00000000000b', 'student',   'Test Student B'),
  ('00000000-0000-0000-0000-00000000000c', 'counselor', 'Test Counselor C');

insert into app.question_bank (id, area, text_en, text_ur, text_ur_latn, source) values
  ('Q1', 'A', 'test en 1', 'test ur 1', 'test latn 1', 'rls test'),
  ('Q2', 'A', 'test en 2', 'test ur 2', 'test latn 2', 'rls test');

-- Student B already has a check-in and a diary.
insert into app.assessments (id, student_id, checkin_date) values
  ('11111111-0000-0000-0000-00000000000b', '00000000-0000-0000-0000-00000000000b', '2026-11-30');
insert into app.assessment_questions (assessment_id, student_id, position, question_id, area) values
  ('11111111-0000-0000-0000-00000000000b', '00000000-0000-0000-0000-00000000000b', 1, 'Q1', 'A');
insert into app.journal_entries (id, student_id, checkin_date, text) values
  ('22222222-0000-0000-0000-00000000000b', '00000000-0000-0000-0000-00000000000b',
   '2026-11-30', 'made-up private diary of B');

-- ------------------------------------- 1. the backend role without SET ROLE has no rights
set local role mindease_api;
do $$ begin
  begin
    perform 1 from app.assessments;
    raise exception 'FAIL: mindease_api can read tables without SET ROLE authenticated';
  exception when insufficient_privilege then null;
  end;
end $$;

-- ------------------------------------- 2. no claims → sees nothing
set local role authenticated;
select set_config('request.jwt.claims', '', true);
do $$ begin
  if (select count(*) from app.assessments) <> 0 then
    raise exception 'FAIL: no claims but assessments visible';
  end if;
  if (select count(*) from app.journal_entries) <> 0 then
    raise exception 'FAIL: no claims but diaries visible';
  end if;
end $$;

-- ------------------------------------- 3. student A cannot see or touch B's rows
select set_config('request.jwt.claims',
  '{"sub":"00000000-0000-0000-0000-00000000000a","role":"authenticated"}', true);
do $$
declare n int;
begin
  if (select count(*) from app.question_bank) <> 2 then
    raise exception 'FAIL: student cannot read the question bank';
  end if;
  if (select count(*) from app.assessments) <> 0 then
    raise exception 'FAIL: A sees B''s assessment';
  end if;
  if (select count(*) from app.assessment_questions) <> 0 then
    raise exception 'FAIL: A sees B''s picked questions';
  end if;
  if (select count(*) from app.journal_entries) <> 0 then
    raise exception 'FAIL: A sees B''s diary';
  end if;
  if (select count(*) from app.users) <> 1 then
    raise exception 'FAIL: A sees other users';
  end if;

  update app.assessments set language = 'ur' where id = '11111111-0000-0000-0000-00000000000b';
  get diagnostics n = row_count;
  if n <> 0 then raise exception 'FAIL: A updated B''s assessment'; end if;

  delete from app.journal_entries where id = '22222222-0000-0000-0000-00000000000b';
  get diagnostics n = row_count;
  if n <> 0 then raise exception 'FAIL: A deleted B''s diary'; end if;

  begin
    insert into app.assessments (student_id, checkin_date)
      values ('00000000-0000-0000-0000-00000000000b', '2026-12-01');
    raise exception 'FAIL: A created an assessment for B';
  exception when insufficient_privilege then null;
  end;

  begin
    insert into app.journal_entries (student_id, checkin_date, text)
      values ('00000000-0000-0000-0000-00000000000b', '2026-12-01', 'x');
    raise exception 'FAIL: A wrote a diary for B';
  exception when insufficient_privilege then null;
  end;

  begin
    insert into app.assessment_answers
      (assessment_id, student_id, question_id, shown_language, confirmed_option)
      values ('11111111-0000-0000-0000-00000000000b', '00000000-0000-0000-0000-00000000000a',
              'Q1', 'en', 3);
    raise exception 'FAIL: A answered on B''s assessment';
  exception when insufficient_privilege or foreign_key_violation then null;
  end;

  begin
    update app.users set role = 'admin' where id = '00000000-0000-0000-0000-00000000000a';
    raise exception 'FAIL: A changed their own role';
  exception when insufficient_privilege then null;
  end;
end $$;

-- ------------------------------------- 4. student A's own check-in works, and is locked after submit
do $$
declare n int;
begin
  insert into app.assessments (id, student_id, checkin_date) values
    ('11111111-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-00000000000a', '2026-11-30');
  insert into app.assessment_questions (assessment_id, student_id, position, question_id, area) values
    ('11111111-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-00000000000a', 1, 'Q1', 'A');
  insert into app.assessment_answers
    (assessment_id, student_id, question_id, shown_language, confirmed_option) values
    ('11111111-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-00000000000a', 'Q1', 'ur', 4);

  begin
    insert into app.assessment_answers
      (assessment_id, student_id, question_id, shown_language, confirmed_option) values
      ('11111111-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-00000000000a', 'Q2', 'en', 2);
    raise exception 'FAIL: answered a question that was not picked for this check-in';
  exception when foreign_key_violation then null;
  end;

  begin
    update app.assessments set status = 'submitted'
      where id = '11111111-0000-0000-0000-00000000000a';
    raise exception 'FAIL: submitted without scores';
  exception when check_violation then null;
  end;

  update app.assessments
     set status = 'submitted', raw = 3, q_score = 75, area_scores = '{"A": 75}',
         scoring_version = 'test', submitted_at = now()
   where id = '11111111-0000-0000-0000-00000000000a';
  get diagnostics n = row_count;
  if n <> 1 then raise exception 'FAIL: A could not submit own check-in'; end if;

  update app.assessments set q_score = 10 where id = '11111111-0000-0000-0000-00000000000a';
  get diagnostics n = row_count;
  if n <> 0 then raise exception 'FAIL: submitted result changed in place'; end if;

  update app.assessment_answers set confirmed_option = 1
   where assessment_id = '11111111-0000-0000-0000-00000000000a';
  get diagnostics n = row_count;
  if n <> 0 then raise exception 'FAIL: answer changed after submit'; end if;

  insert into app.journal_entries (student_id, checkin_date, text, d_score) values
    ('00000000-0000-0000-0000-00000000000a', '2026-11-30', 'made-up diary of A', 70);
  if (select count(*) from app.journal_entries) <> 1 then
    raise exception 'FAIL: A cannot see own diary';
  end if;
end $$;

-- ------------------------------------- 5. counselor C (no consent table yet) sees nothing, writes nothing
select set_config('request.jwt.claims',
  '{"sub":"00000000-0000-0000-0000-00000000000c","role":"authenticated"}', true);
do $$ begin
  if (select count(*) from app.assessments) <> 0
     or (select count(*) from app.journal_entries) <> 0
     or (select count(*) from app.assessment_answers) <> 0 then
    raise exception 'FAIL: counselor sees student rows without consent';
  end if;
  begin
    insert into app.assessments (student_id, checkin_date)
      values ('00000000-0000-0000-0000-00000000000c', '2026-11-30');
    raise exception 'FAIL: counselor created a check-in';
  exception when insufficient_privilege then null;
  end;
end $$;

-- ------------------------------------- 6. anon (Data API without login) cannot reach schema app
reset role;
set local role anon;
do $$ begin
  begin
    perform 1 from app.question_bank;
    raise exception 'FAIL: anon can read schema app';
  exception when insufficient_privilege then null;
  end;
end $$;

reset role;
select 'ALL RLS CHECKS PASSED' as result;
rollback;
