# Decisions

Short log: date — decision — why.

- 2026-11-30 — The 60 questions live in `supabase/seed/questions.csv` (answer
  scale in `answer_options.csv`); `supabase/seed.sql` is generated from them by
  `scripts/load_questions.py`. — Translations get corrected often; one CSV is
  easy to review and edit (also in Excel), and a test fails if `seed.sql` is stale.
- 2026-11-30 — Urdu and Roman Urdu texts are drafts (`source = "draft translation"`)
  until both members, a third person and the supervisor have checked them.
- 2026-11-30 — Questionnaire scoring `q-pss10-v1` (`app/scoring/constants.py`):
  item = answer − 1, raw = sum of 10, Q = raw / 40 × 100, area score = average
  item × 25, rounded to 2 decimals. Saved as `assessments.scoring_version`.
- 2026-11-30 — `assessment_questions.area` stores the area a question had when it
  was picked. — An old result must show exactly as calculated (rule 19), even if
  a question moves to another area in the CSV later.
- 2026-11-30 — One check-in per student per local day in `Asia/Karachi`
  (`APP_TIMEZONE`). A second `POST /checkins/today` resumes the draft with the
  same questions; after submit it returns 409 `already_checked_in`.
- 2026-11-30 — "Previous check-in" for the max-3-repeats rule = the student's
  latest check-in on an earlier day (draft or submitted).
- 2026-11-30 — `google_fonts` pinned to 6.x: 9.x needs a newer Flutter SDK
  (its `TextTheme` comes from a different package).
- 2026-11-30 — Before Supabase login is ready the app can use a DEV fake login:
  `scripts/dev_token.py` signs a token for a fixed dev student with a LOCAL
  HS256 secret (localhost database only); the app gets only the token, the
  backend has no bypass. `DEV_FAKE_LOGIN` is ignored in release builds.
- 2026-11-30 — The level for a score comes only from `app/scoring/levels.py`
  (`level_for`, SRDS thresholds in `constants.py`). The M1 placeholder result
  shows the level of Q alone; M3's combined result replaces it.
- 2026-11-30 — Question language switch also switches the screen's own words
  (Back, Next…) and direction (Urdu RTL). Noto Nastaliq Urdu is bundled in
  `app/assets/fonts` (OFL) so Urdu shows correctly offline.
- 2026-11-30 — Diary model `stress_text_v1` = **TF-IDF + Logistic Regression**, not
  the expected embeddings + LR. Five candidates on one split (ml/MODEL_CARD.md):
  TF-IDF + LR scored 0.868 macro-F1 on our own Urdu + Roman Urdu test vs 0.697 for
  embeddings + LR, which fails on Roman Urdu (0.574). Rules of MASTER-PLAN §9.8
  decided. Own set is a small, unchecked draft — re-run when it is checked.
- 2026-11-30 — One diary entry per student per day (unique index); editable only
  on that day; deletable any time by the student. D is missing (null), never
  invented, when the model file is absent or times out — the entry is still saved.
- 2026-11-30 — Counselor diary read policy is in place now, behind
  `app.is_verified_counselor()` / `app.has_active_share()` which return false
  until Umayya's consents / counselors migration replaces them.
- 2026-11-30 — Diary topics: keywords (EN / Urdu / Roman) + embedding similarity
  when the model has an embedder. With the TF-IDF winner, keywords only.
