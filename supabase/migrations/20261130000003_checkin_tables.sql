-- Check-in tables for Rehan's modules (MASTER-PLAN §7.2):
--   M1  question_bank, answer_options, assessments, assessment_questions, assessment_answers
--   M2  journal_entries
--   M5  stores its SHAP values inside analysis_results (M3, Umayya's migration).
-- The 60 questions and the 1–5 options are loaded by the seed (prompt 3),
-- not here.

-- ---------------------------------------------------------------------------
-- M1 — the question bank (60 rows, Appendix A) and the answer scale
-- ---------------------------------------------------------------------------
create table app.question_bank (
  id           text primary key check (id ~ '^Q[0-9]+$'),
  area         char(1) not null check (area in ('A', 'B', 'C', 'D', 'E', 'F')),
  text_en      text not null,
  text_ur      text not null,
  text_ur_latn text not null,
  source       text not null,
  version      int  not null default 1,
  active       boolean not null default true,
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);

create index question_bank_area_active on app.question_bank (area) where active;

create trigger question_bank_set_updated_at
  before update on app.question_bank
  for each row execute function app.set_updated_at();

create table app.answer_options (
  value         smallint primary key check (value between 1 and 5),
  label_en      text not null,
  label_ur      text not null,
  label_ur_latn text not null,
  created_at    timestamptz not null default now()
);

-- ---------------------------------------------------------------------------
-- M1 — one assessment per student per local day (Asia/Karachi)
-- ---------------------------------------------------------------------------
create table app.assessments (
  id            uuid primary key default gen_random_uuid(),
  student_id    uuid not null references app.users (id) on delete cascade,
  checkin_date  date not null,
  language      text not null default 'en' check (language in ('en', 'ur', 'ur_latn')),
  raw           smallint check (raw between 0 and 40),
  q_score       numeric(5, 2) check (q_score between 0 and 100),
  area_scores   jsonb,
  self_rating   smallint check (self_rating between 0 and 10),
  status        text not null default 'draft' check (status in ('draft', 'submitted')),
  submitted_at  timestamptz,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now(),
  unique (student_id, checkin_date),
  -- lets child tables prove their row belongs to the same student
  unique (id, student_id),
  -- a submitted assessment always has its scores
  check (
    status = 'draft'
    or (raw is not null and q_score is not null and area_scores is not null
        and submitted_at is not null)
  )
);

create index assessments_student_date on app.assessments (student_id, checkin_date desc);

create trigger assessments_set_updated_at
  before update on app.assessments
  for each row execute function app.set_updated_at();

-- The 10 questions picked for this check-in, in the order shown.
create table app.assessment_questions (
  assessment_id uuid not null,
  student_id    uuid not null,
  position      smallint not null check (position between 1 and 10),
  question_id   text not null references app.question_bank (id),
  created_at    timestamptz not null default now(),
  primary key (assessment_id, position),
  unique (assessment_id, question_id),
  foreign key (assessment_id, student_id)
    references app.assessments (id, student_id) on delete cascade
);

create index assessment_questions_student on app.assessment_questions (student_id);

create table app.assessment_answers (
  id                  uuid primary key default gen_random_uuid(),
  assessment_id       uuid not null,
  student_id          uuid not null,
  question_id         text not null,
  shown_language      text not null check (shown_language in ('en', 'ur', 'ur_latn')),
  answer_type         text not null default 'option' check (answer_type in ('option', 'written')),
  written_text        text,
  ai_suggested_option smallint check (ai_suggested_option between 1 and 5),
  confirmed_option    smallint not null check (confirmed_option between 1 and 5),
  changed_by_student  boolean not null default false,
  created_at          timestamptz not null default now(),
  updated_at          timestamptz not null default now(),
  unique (assessment_id, question_id),
  foreign key (assessment_id, student_id)
    references app.assessments (id, student_id) on delete cascade,
  -- only the 10 questions picked for THIS check-in can be answered
  foreign key (assessment_id, question_id)
    references app.assessment_questions (assessment_id, question_id) on delete cascade,
  check (answer_type = 'written' or written_text is null)
);

create index assessment_answers_student on app.assessment_answers (student_id);

create trigger assessment_answers_set_updated_at
  before update on app.assessment_answers
  for each row execute function app.set_updated_at();

-- ---------------------------------------------------------------------------
-- M2 — diary (typed or spoken). Private by default.
-- ---------------------------------------------------------------------------
create table app.journal_entries (
  id            uuid primary key default gen_random_uuid(),
  student_id    uuid not null references app.users (id) on delete cascade,
  checkin_date  date not null,
  source        text not null default 'text' check (source in ('text', 'voice')),
  text          text not null check (length(text) between 1 and 5000),
  language      text check (language in ('en', 'ur', 'ur_latn', 'mixed')),
  topics        jsonb not null default '[]'::jsonb,
  d_score       numeric(5, 2) check (d_score between 0 and 100),
  stress_prob   numeric(6, 5) check (stress_prob between 0 and 1),
  model_version text,
  word_shap     jsonb,
  stt_model     text,
  safety_flag   boolean not null default false,
  created_at    timestamptz not null default now(),
  updated_at    timestamptz not null default now()
);

create index journal_entries_student_date on app.journal_entries (student_id, checkin_date desc);

create trigger journal_entries_set_updated_at
  before update on app.journal_entries
  for each row execute function app.set_updated_at();
