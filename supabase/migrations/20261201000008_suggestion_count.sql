-- M1: count how many option suggestions a check-in has used, for the limit of
-- 20 per check-in (MASTER-PLAN §9.6; the number lives in app/scoring/constants.py).
alter table app.assessments
  add column suggestions_used smallint not null default 0 check (suggestions_used >= 0);
