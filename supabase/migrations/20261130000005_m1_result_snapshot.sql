-- M1: keep everything a saved questionnaire result was calculated with
-- (CLAUDE.md rule 19, FR5.4), so an old result is shown exactly as it was
-- even if the question bank CSV is edited later (e.g. a question moved to
-- another area).
--   assessment_questions.area    → the area the question had when it was picked
--   assessments.scoring_version  → app/scoring/constants.py SCORING_VERSION used at submit

alter table app.assessment_questions
  add column area char(1) not null check (area in ('A', 'B', 'C', 'D', 'E', 'F'));

alter table app.assessments
  add column scoring_version text;

alter table app.assessments
  add constraint assessments_submitted_has_version
  check (status = 'draft' or scoring_version is not null);
