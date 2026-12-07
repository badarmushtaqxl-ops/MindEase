-- RLS test for Phase 3 (habits, combined results, content, consent, booking,
-- counsellor notes, notifications, activity log, admin counts).
-- CLAUDE.md rules 11–15: RLS is the second wall. Runs in one transaction,
-- rolled back at the end; any failed check stops with "FAIL: ...".
-- Run by scripts/test_db.ps1 (local throwaway Postgres only).

\set ON_ERROR_STOP 1
begin;

-- ---------------------------------------------------------------- setup (owner)
insert into auth.users (id) values
  ('00000000-0000-0000-0000-0000000000a1'),  -- student A
  ('00000000-0000-0000-0000-0000000000b1'),  -- student B
  ('00000000-0000-0000-0000-0000000000c1'),  -- counsellor C (verified)
  ('00000000-0000-0000-0000-0000000000d1'),  -- counsellor D (NOT verified)
  ('00000000-0000-0000-0000-0000000000e1');  -- admin E

insert into app.users (id, role, full_name) values
  ('00000000-0000-0000-0000-0000000000a1', 'student',   'Student A'),
  ('00000000-0000-0000-0000-0000000000b1', 'student',   'Student B'),
  ('00000000-0000-0000-0000-0000000000c1', 'counselor', 'Counsellor C'),
  ('00000000-0000-0000-0000-0000000000d1', 'counselor', 'Counsellor D'),
  ('00000000-0000-0000-0000-0000000000e1', 'admin',     'Admin E');

insert into app.counselor_profiles (user_id, title, fee_pkr, verified) values
  ('00000000-0000-0000-0000-0000000000c1', 'Counsellor', 0, true),
  ('00000000-0000-0000-0000-0000000000d1', 'Counsellor', 0, false);

-- Student B: a submitted check-in with its result, habits, a diary.
insert into app.assessments (id, student_id, checkin_date, raw, q_score, area_scores,
                             status, submitted_at, scoring_version)
values ('33333333-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1',
        current_date, 20, 50, '{"A": 50}', 'submitted', now(), 'test');
insert into app.analysis_results (id, student_id, assessment_id, checkin_date, q_score,
                                  weights_used, final_score, level, scoring_version)
values ('44444444-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1',
        '33333333-0000-0000-0000-0000000000b1', current_date, 50, '{"q": 1}', 50,
        'moderate', 'test');
insert into app.habit_logs (student_id, log_date, sleep_hours)
values ('00000000-0000-0000-0000-0000000000b1', current_date, 5);
insert into app.journal_entries (student_id, checkin_date, text)
values ('00000000-0000-0000-0000-0000000000b1', current_date, 'made-up diary of B');

-- B and C had a confirmed session; C wrote a note.
insert into app.appointments (id, student_id, counselor_id, starts_at, session_type, fee_pkr, status)
values ('55555555-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1',
        '00000000-0000-0000-0000-0000000000c1', now() - interval '1 day', 'video', 0, 'confirmed');
insert into app.counselor_notes (counselor_id, student_id, body)
values ('00000000-0000-0000-0000-0000000000c1', '00000000-0000-0000-0000-0000000000b1',
        'made-up private note');

create temporary table who (name text primary key, id uuid);
insert into who values
  ('A', '00000000-0000-0000-0000-0000000000a1'), ('B', '00000000-0000-0000-0000-0000000000b1'),
  ('C', '00000000-0000-0000-0000-0000000000c1'), ('D', '00000000-0000-0000-0000-0000000000d1'),
  ('E', '00000000-0000-0000-0000-0000000000e1');
grant select on who to authenticated;

create or replace function pg_temp.login(n text) returns void language sql as $$
  select set_config('request.jwt.claims',
    json_build_object('sub', (select id from who where name = n), 'role', 'authenticated')::text,
    true);
$$;

set local role authenticated;

-- ------------------------------------- 1. student A sees none of B's rows
select pg_temp.login('A');
do $$ begin
  if (select count(*) from app.habit_logs) <> 0
     or (select count(*) from app.analysis_results) <> 0
     or (select count(*) from app.appointments) <> 0
     or (select count(*) from app.counselor_notes) <> 0
     or (select count(*) from app.consents) <> 0
     or (select count(*) from app.notifications) <> 0
     or (select count(*) from app.activity_log) <> 0 then
    raise exception 'FAIL: student A sees other people''s rows';
  end if;
  begin
    insert into app.habit_logs (student_id, log_date, steps)
      values ('00000000-0000-0000-0000-0000000000b1', current_date - 1, 1000);
    raise exception 'FAIL: A wrote habits for B';
  exception when insufficient_privilege then null;
  end;
  begin
    insert into app.analysis_results (student_id, assessment_id, checkin_date, q_score,
                                      weights_used, final_score, level, scoring_version)
    values ('00000000-0000-0000-0000-0000000000a1', '33333333-0000-0000-0000-0000000000b1',
            current_date, 1, '{}', 1, 'low', 'x');
    raise exception 'FAIL: A saved a result for B''s check-in';
  exception when insufficient_privilege or foreign_key_violation then null;
  end;
  begin
    insert into app.content_items (slug, type, title) values ('hack-item', 'article', '{"en": "x"}');
    raise exception 'FAIL: a student added content';
  exception when insufficient_privilege then null;
  end;
  begin
    perform app.admin_counts();
    raise exception 'FAIL: a student read admin counts';
  exception when insufficient_privilege then null;
  end;
  if (select count(*) from app.content_items where is_active) < 10 then
    raise exception 'FAIL: students cannot read the active content';
  end if;
end $$;

-- ------------------------------------- 2. verified C, NO consent yet: nothing of B's records
select pg_temp.login('C');
do $$ begin
  if (select count(*) from app.habit_logs) <> 0
     or (select count(*) from app.analysis_results) <> 0
     or (select count(*) from app.journal_entries) <> 0 then
    raise exception 'FAIL: counsellor sees records without consent';
  end if;
  if (select count(*) from app.appointments) <> 1 then
    raise exception 'FAIL: counsellor does not see their own appointment';
  end if;
  if (select count(*) from app.counselor_notes) <> 1 then
    raise exception 'FAIL: counsellor does not see their own note';
  end if;
  begin
    update app.counselor_profiles set verified = true
      where user_id = '00000000-0000-0000-0000-0000000000c1';
    raise exception 'FAIL: a counsellor could change "verified"';
  exception when insufficient_privilege then null;
  end;
end $$;

-- ------------------------------------- 3. B shares with C and with unverified D
select pg_temp.login('B');
insert into app.consents (student_id, counselor_id) values
  ('00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000c1'),
  ('00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000d1');
do $$ begin
  if (select count(*) from app.counselor_notes) <> 0 then
    raise exception 'FAIL: the student can read the counsellor''s note about them';
  end if;
end $$;

select pg_temp.login('C');
do $$ begin
  if (select count(*) from app.habit_logs) <> 1
     or (select count(*) from app.analysis_results) <> 1
     or (select count(*) from app.journal_entries) <> 1
     or (select count(*) from app.users where id = '00000000-0000-0000-0000-0000000000b1') <> 1 then
    raise exception 'FAIL: counsellor with consent cannot read the shared records';
  end if;
end $$;

select pg_temp.login('D');
do $$ begin
  if (select count(*) from app.habit_logs) <> 0 or (select count(*) from app.journal_entries) <> 0 then
    raise exception 'FAIL: an UNVERIFIED counsellor reads shared records';
  end if;
  begin
    insert into app.counselor_notes (counselor_id, student_id, body)
      values ('00000000-0000-0000-0000-0000000000d1', '00000000-0000-0000-0000-0000000000b1', 'x');
    raise exception 'FAIL: unverified counsellor wrote a note';
  exception when insufficient_privilege then null;
  end;
  if (select count(*) from app.counselor_notes) <> 0 then
    raise exception 'FAIL: another counsellor reads C''s note';
  end if;
end $$;

-- ------------------------------------- 4. withdrawing consent works at once
select pg_temp.login('B');
update app.consents set active = false where counselor_id = '00000000-0000-0000-0000-0000000000c1';
select pg_temp.login('C');
do $$ begin
  if (select count(*) from app.habit_logs) <> 0 or (select count(*) from app.analysis_results) <> 0
     or (select count(*) from app.journal_entries) <> 0 then
    raise exception 'FAIL: counsellor still reads records after consent was withdrawn';
  end if;
end $$;

-- ------------------------------------- 5. booking and the status guard
select pg_temp.login('A');
insert into app.appointments (id, student_id, counselor_id, starts_at, session_type, fee_pkr)
values ('66666666-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1',
        '00000000-0000-0000-0000-0000000000c1', date_trunc('hour', now()) + interval '2 days',
        'chat', 0);
do $$ begin
  begin
    insert into app.appointments (student_id, counselor_id, starts_at, session_type, fee_pkr)
    values ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000d1',
            now() + interval '3 days', 'chat', 0);
    raise exception 'FAIL: booked an unverified counsellor';
  exception when insufficient_privilege then null;
  end;
  begin
    insert into app.appointments (student_id, counselor_id, starts_at, session_type, fee_pkr)
    values ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000c1',
            now() + interval '4 days', 'chat', 999);
    raise exception 'FAIL: booked with a wrong fee';
  exception when insufficient_privilege then null;
  end;
  begin
    update app.appointments set status = 'confirmed' where id = '66666666-0000-0000-0000-0000000000a1';
    raise exception 'FAIL: the student confirmed their own booking';
  exception when insufficient_privilege then null;
  end;
  begin
    update app.appointments set starts_at = starts_at + interval '1 hour'
      where id = '66666666-0000-0000-0000-0000000000a1';
    raise exception 'FAIL: booking time changed after booking';
  exception when insufficient_privilege then null;
  end;
  begin
    perform app.notify_appointment('55555555-0000-0000-0000-0000000000b1', 'appointment_booked');
    raise exception 'FAIL: A notified about an appointment that is not theirs';
  exception when insufficient_privilege then null;
  end;
end $$;
select app.notify_appointment('66666666-0000-0000-0000-0000000000a1', 'appointment_booked');
select app.log_activity('appointment_booked', 'appointment', 'appointment',
                        '66666666-0000-0000-0000-0000000000a1');

select pg_temp.login('C');
update app.appointments set status = 'confirmed' where id = '66666666-0000-0000-0000-0000000000a1';
do $$ begin
  if (select count(*) from app.notifications where kind = 'appointment_booked') <> 1 then
    raise exception 'FAIL: counsellor did not get the booking notification';
  end if;
end $$;

select pg_temp.login('A');
update app.appointments set status = 'cancelled' where id = '66666666-0000-0000-0000-0000000000a1';
select pg_temp.login('C');
do $$ begin
  begin
    update app.appointments set status = 'completed' where id = '66666666-0000-0000-0000-0000000000a1';
    raise exception 'FAIL: a cancelled session was completed';
  exception when insufficient_privilege then null;
  end;
end $$;

-- ------------------------------------- 6. admin: counts only, never private records
select pg_temp.login('E');
do $$ declare t record; begin
  if (select count(*) from app.journal_entries) <> 0
     or (select count(*) from app.analysis_results) <> 0
     or (select count(*) from app.result_explanations) <> 0
     or (select count(*) from app.habit_logs) <> 0
     or (select count(*) from app.counselor_notes) <> 0
     or (select count(*) from app.chat_messages) <> 0
     or (select count(*) from app.consents) <> 0 then
    raise exception 'FAIL: the admin sees private records';
  end if;
  select * into t from app.admin_counts();
  if t.students < 2 or t.counselors_verified < 1 or t.counselors_waiting < 1 then
    raise exception 'FAIL: admin counts wrong %', t;
  end if;
  select * into t from app.admin_level_totals(30);
  if t.low is not null or t.moderate is not null or t.high is not null or t.students is not null then
    raise exception 'FAIL: a group smaller than 5 was shown: %', t;
  end if;
  if app.admin_active_students(7) is not null then
    raise exception 'FAIL: active students below 5 was shown';
  end if;
  if (select count(*) from app.activity_log where actor_id is not null and actor_role = 'student') <> 0 then
    raise exception 'FAIL: a student''s id is in the activity log';
  end if;
  if (select count(*) from app.activity_log) < 1 then
    raise exception 'FAIL: admin cannot read the activity log';
  end if;
  begin
    perform app.admin_set_user_status('00000000-0000-0000-0000-0000000000e1', 'suspended');
    raise exception 'FAIL: the admin suspended their own account';
  exception when insufficient_privilege then null;
  end;
end $$;
insert into app.content_items (slug, type, title) values ('admin-test-item', 'article', '{"en": "x"}');
select app.admin_verify_counselor('00000000-0000-0000-0000-0000000000d1', true);

-- ------------------------------------- 7. anon cannot reach the new tables
reset role;
set local role anon;
do $$ begin
  begin
    perform 1 from app.content_items;
    raise exception 'FAIL: anon can read content';
  exception when insufficient_privilege then null;
  end;
end $$;

reset role;
select 'ALL PHASE 3 RLS CHECKS PASSED' as result;
rollback;
