# MindEase — Prompts for Claude Code (copy, paste, one at a time)

How to use this file:
- Open the `mindease` folder in VS Code, open the Claude Code panel, and paste
  **one prompt at a time**. Wait until it finishes, test what it built, then go
  to the next prompt.
- Start every new day with **Prompt 0**, so Claude reads the rules again.
- For big steps, switch the panel to **Plan** mode first (mode button at the
  bottom of the prompt box). Read the plan, then approve.
- If something breaks, paste the error text and say: "Fix this. Do not change
  anything else."
- Prompts R = Rehan, U = Umayya. Day numbers follow MASTER-PLAN §23.3.

---

## Prompt 0 — start of every session

```
Read CLAUDE.md fully, then docs/MASTER-PLAN.md sections 1–13 and the module
sections in §15 for my modules. I am <Rehan | Umayya>. Today is day <N> of the
fast start (MASTER-PLAN §23.3). Tell me in 5 short lines: what exists in the repo
now, what my tasks for today are, and the order you will do them in. Do not
write code yet.
```

## Prompt 0b — end of every session

```
Update CLAUDE.md §8 "Current status": tick what is done today, add one line per
feature saying what was run and what was seen, and list anything left broken.
Then show me the git commands to commit this on my branch with a plain message.
```

---

## Day 1

**R1 — repo skeleton + backend start**
```
Follow MASTER-PLAN §6.1. Create the repository skeleton: backend/ (FastAPI app
with app/main.py, app/core/config.py using pydantic-settings, GET /health),
supabase/ folder, ml/ folder with a README (data/ in .gitignore), scripts/,
.env.example with every setting name and fake values, .gitattributes
(* text=auto eol=lf), .gitignore (Python, Flutter, .env, ml/data/).
Add backend/pyproject.toml with fastapi, uvicorn, pydantic-settings,
sqlalchemy[asyncio], asyncpg, httpx, pyjwt[crypto], pytest, ruff.
Add a GitHub Actions workflow that runs ruff and pytest.
Write a test for /health. Show me the exact commands to create a virtual
environment on Windows, install, run the server and run the tests.
```

**U1 — Supabase + move existing work**
```
Follow MASTER-PLAN §5.3 and §7.1. Write supabase/migrations/0001_schema_and_roles.sql:
create schema app, roles mindease_api (login, noinherit, granted authenticated)
and mindease_system, and the grants they need. Tell me which Supabase dashboard
settings to change so schema app is NOT exposed by the Data API.
Then look at my existing Flutter project in <path> (UI + modules M3, M8, M10
that I already started). Propose how to move it into app/ with lib/core and
lib/features/<feature> (MASTER-PLAN §6.1) without losing any screen or theme.
Show the plan first, then do it.
```

## Day 2

**R2 — login checks on the backend**
```
Implement MASTER-PLAN §8.3–§8.5 in backend/app/core: auth.py (verify Supabase
JWT with JWKS, or HS256 if SUPABASE_JWT_SECRET is set), db.py with
user_session() that runs SET LOCAL ROLE authenticated and request.jwt.claims,
and system_session(), deps.py with current_user, require_role(*roles),
require_verified_counselor(). Add the "no open doors" test from §14.3 that
walks every route without a token. Use FakeJWT helpers in tests so no real
Supabase is needed.
```

**U2 — accounts tables + RLS**
```
Write migration 0002 for MASTER-PLAN §7.2 "Accounts and consent": users,
student_profiles, counselors, consents, activity_logs, with RLS enabled and
forced, and the helper functions from §7.3 (app.my_role, app.is_verified_counselor,
app.has_active_share). Then, with Rehan's deps, add backend module accounts/
with POST /api/v1/accounts/bootstrap and GET /api/v1/accounts/me (§8.1–8.2).
Add tests: student cannot become admin through bootstrap.
```

## Day 3

**R3 — the 60-question bank**
```
Follow MASTER-PLAN §11.1 and Appendix A. Write migration 0003 with
question_bank (id Q1..Q60, area A..F, text_en, text_ur, text_ur_latn, source,
version, active) and answer_options (1..5, labels in three languages).
Put all 60 English questions from Appendix A into supabase/seed.sql exactly as
written. Leave text_ur and text_ur_latn as TODO for now.
Write backend/app/scoring/questions.py with pick_questions(all_ids_by_area,
previous_ids, rng) exactly as §11.1 (one per area + 4 more from all 60, at
most 3 repeats from previous, shuffled) and tests that prove every rule,
including "two students get different sets".
```

**U3 — real login in Flutter**
```
In the Flutter app: add supabase_flutter (login only), dio with an interceptor
that adds the JWT and refreshes once on 401, flutter_riverpod and go_router.
Make two entry points lib/main_mobile.dart and lib/main_admin.dart
(MASTER-PLAN §20.1). After login call GET /api/v1/accounts/me and route by role
(§8.2). Keep the existing screens and theme exactly as they are.
```

## Day 4

**R4 — Module 1 API + scoring**
```
Build Module 1 backend (MASTER-PLAN §15 M1, §11.1): migration for assessments,
assessment_questions, assessment_answers (§7.2); app/scoring/pss.py with
item_score = answer − 1, raw, Q = raw/40×100, area scores; routes
POST /checkins/today (returns the 10 picked questions with all three texts),
PUT /checkins/{id}/answers/{qid}, POST /checkins/{id}/submit.
One check-in per day. Tests: all 1s → 0, all 5s → 100, Ayesha example → 72.5,
submit blocked if an answer is missing, student B cannot read student A's check-in.
```

**U4 — Module 3 habits**
```
Build Module 3 habits (MASTER-PLAN §11.3, §15 M3): behaviour_daily migration,
app/scoring/habits.py with sleep/screen/steps sub-scores exactly as §11.3,
PUT /habits/{date}, and the Flutter habits form with Automatic / Manual / Skip
for screen time and steps (manual only for now) and sleep typed. Tests for every
boundary in §11.3.
```

## Day 5

**R5 — Module 1 screens**
```
Build the Module 1 Flutter screens (MASTER-PLAN §15 M1, §20.4): one question per
screen, progress "3 of 10", five answer buttons (Never … Very Often), the
EN | اردو | Roman switch and "Show all three", Urdu right-to-left, Back / Next,
submit at the end, optional 0–10 slider "How stressed do you feel right now?".
Loading, empty and error states. Use the existing theme.
```

**U5 — combine + level + result save**
```
Build MASTER-PLAN §11.4: app/scoring/combine.py with base weights, re-balancing,
thresholds, and POST /checkins/{id}/result that loads Q (from Rehan's service),
D (missing for now) and H, computes S and the level, and saves analysis_results
in ONE transaction (§10.2). Tests: every row of the re-balancing table and the
edge values 34.99 / 35 / 67.49 / 67.5.
```

## Day 6

**R6 — AI spike + written answers**
```
Create backend/app/ai/provider.py with the AIProvider interface from MASTER-PLAN
§9.4, a FakeAIProvider for tests, and one real provider for <provider name>.
Add a script scripts/ai_spike.py that runs the 30 samples (10 EN, 10 UR, 10 Roman)
for suggest_option and prints results and timings; I will fill the samples.
Then add POST /checkins/{id}/answers/{qid}/suggest and the Confirm / Change card
in the question screen.
```

**U6 — result screen shell**
```
Build the result screen shell: level card with colour + word + icon, the
"not a medical diagnosis" line, and placeholders for the SHAP chart and
suggestions (MASTER-PLAN §12.3, §20.4).
```

## Day 7 — pair day (both)

```
We want one full check-in working end to end on an Android phone: login →
10 shuffled questions → habits → result saved and shown. Run through it with me
step by step, find what is broken, fix it one thing at a time, and then help me
deploy the backend (MASTER-PLAN §22). Do not add new features today.
```

## Day 8

**R8 — ML model A and model C stage 1**
```
Follow MASTER-PLAN §9.3 and §9.7. In ml/: notebook and train_lr.py that load
Dreaddit (I will put the files in ml/data/) and our own Urdu / Roman Urdu set,
split by post, encode with paraphrase-multilingual-MiniLM-L12-v2 and train
Logistic Regression (plus a TF-IDF baseline), and save models/stress_text_v1.joblib
+ metrics_v1.json (accuracy, precision, recall, F1 per language). Then train_tabular.py for model C on the
Student Stress Factors CSV: compare Logistic Regression, Random Forest and
Gradient Boosting with 5-fold CV, save metrics, a confusion matrix and a SHAP
summary plot. Explain each result to me in simple words.
```

**U8 — admin dashboard counts**
```
Build MASTER-PLAN §17.1: SQL functions app.admin_counts(), admin_level_totals,
admin_active_students, admin_active_students_by_day (security definer, admin
check first, aggregates only), GET /api/v1/admin/dashboard, and connect the
existing admin dashboard screen to real numbers. Test that no admin response
contains diary, chat, notes or individual results.
```

## Day 9

**R9 — Module 2 typed diary**
```
Build Module 2 typed diary (MASTER-PLAN §15 M2): journal_entries migration,
app/ai/safety.py keyword lists in three languages (I will review them),
app/ml/text_model.py loading stress_text_v1, POST /diary that runs safety first,
then the model (D = 100 × p), then topics from the AI provider, and saves.
Help message sheet from §18.3 in Flutter. Feed D into the result.
```

**U9 — content library (admin)**
```
Build Module 10 content management: content_items migration, admin CRUD routes,
and the admin screens to add / edit / deactivate items with type, title,
language, levels, tags, URL and source. Seed 20 demo items.
```

## Day 10

**R10 — Module 5 SHAP**
```
Build MASTER-PLAN §12.1–12.4: app/scoring/shap_explain.py with φ per area, diary
and habit, reference 50 before the baseline, sentences and actions from the
§12.3 table in three languages, and a test that compares with shap.LinearExplainer.
Show the bar chart and the headline sentence on the result screen.
```

**U10 — Module 6 suggestions + My Collection**
```
Build MASTER-PLAN §15 M6: recommendations ranking, favourites (heart), play
history with "Play again", "My own" items, and the Suggestions and My Collection
screens.
```

## Day 11

**R11 — Whisper spike + voice diary**
```
Follow MASTER-PLAN §9.2: backend/app/ml/speech.py with silence trimming and
Whisper through Hugging Face (start with whisper-small), a script that
transcribes my 20 test clips and computes WER, and POST /diary/transcribe.
Add the microphone button and editable transcript in the diary screen.
```

**U11 — planner**
```
Finish Module 8 (MASTER-PLAN §15 M8) from the work I already started: the
normal / light plan table, daily maximum, calming activities, and carry-over.
Tests: the same tasks give a normal plan at Low and a light plan at High.
```

## Day 12

**R12 — chatbot**
```
Build Module 7 text chat (MASTER-PLAN §15 M7, §9.5–9.6): sessions, messages,
consent switch, safety check, context with only level + top reasons when
consent is on, diagnosis-word filter, "AI-generated" label, Book Counselor button.
Test that no result reaches the prompt when consent is off.
```

**U12 — progress + counselors list**
```
Build MASTER-PLAN §13.1–13.3 (baseline counter, trend, weekly graph) and the
Module 9 counselor list and profile screens (read-only for now).
```

## Day 13

**R13 — community + Polar test**
```
Build Module 11 feed, post, reply and anonymous option (MASTER-PLAN §15 M11),
and a Polar sandbox test: POST /payments/checkout and the webhook with signature
check and idempotency (§16.3) — test screen only for now.
```

**U13 — accounts + verification**
```
Build Module 10 accounts list, edit, suspend, and counselor verification
(MASTER-PLAN §17.2), with activity log rows.
```

## Day 14 — pair day (both)

```
Prepare the 40–50% demo (MASTER-PLAN §23.1): write scripts/seed_demo.py with
demo students, counselors and 30 days of results, run the full story in all
three languages, list everything that fails, fix the most important ones, and
then quiz me on my partner's modules like an examiner (5 questions each).
```
