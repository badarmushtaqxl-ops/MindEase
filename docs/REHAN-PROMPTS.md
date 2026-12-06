# Rehan — prompts for Claude Code (M1, M2, M5 full stack)

Paste **one prompt at a time**. Wait for it to finish, test it, then paste the
next one. Every prompt ends with a commit and a push, so GitHub always has the
latest work.

Before prompt 1, put these files in the repo folder:
- `docs/questions/Student_Stress_Detection_Questionnaire.pdf` — the 60 questions
- `docs/design/` — screenshots of the app design (theme, home, any screen)

---

## Prompt 1 — connect to GitHub and set the working rules

```
Read CLAUDE.md, docs/TWO-DAY-PLAN.md, docs/REHAN-PROMPTS.md and in
docs/MASTER-PLAN.md: §6, §7, §8.3–8.5, §9.2, §9.3, §11.1, §11.2, §12, §15 (M1, M2,
M5) and Appendix A. I am Rehan. I build M1, M2 and M5 completely: database,
backend and Flutter screens.

1. Connect this folder to the private GitHub repo
   https://github.com/badarmushtaqxl-ops/MindEase (it has only README.md on main).
   If git is not initialised, init it. Add origin, pull main (allow unrelated
   histories), keep README.md and our CLAUDE.md/docs, commit, push main.
   Create and push branch rehan/checkin. If git asks me to log in, tell me
   exactly what to click.
2. From now on, after EVERY finished step: run the tests, then
   git add, commit with a short plain message (no AI attribution lines), and
   git push to rehan/checkin. Tell me the commit message you used.
3. Never put .env, API keys, datasets (ml/data/) or model weights in git.
Explain each command to me in one simple line.
```

## Prompt 2 — project skeleton (backend + Flutter + database)

```
Umayya's Flutter app is not in the repo yet. Build my work so it can be moved
into her app later without changes:

Backend (backend/): FastAPI skeleton from MASTER-PLAN §6.1 — config from .env,
GET /health, Supabase JWT check (JWKS, or HS256 if SUPABASE_JWT_SECRET is set),
current_user and require_role("student"), requirements.txt, .env.example,
pytest test for /health.

Database (supabase/migrations/): schema app and the tables I need for M1, M2,
M5 (MASTER-PLAN §7.2), with RLS so a student sees only their own rows.

Flutter (app/): a minimal Flutter project ONLY as a host for my features, with
lib/core/ (api client with dio + JWT, supabase login, theme taken from the
screenshots in docs/design/ — same colours, fonts, rounded cards, dark green
main button) and lib/features/ for my screens. Each of my features must depend
only on lib/core so the folder can be copied into Umayya's app later.

Show me the Windows commands to run the backend and the app. Then commit and push.
```

## Prompt 3 — the 60 questions (M1: database + backend)

```
M1 backend, following MASTER-PLAN §11.1 and Appendix A.

Questions: create supabase/seed/questions.csv with columns
id, area, text_en, text_ur, text_ur_latn, source, active
for all 60 questions from docs/questions/Student_Stress_Detection_Questionnaire.pdf
(same English text, ids Q1–Q60, areas A–F as in Appendix A). Write Urdu and
Roman Urdu translations as drafts (source = "draft translation") — we will
correct them later by editing only this CSV. Add a loader that fills
app.question_bank from the CSV, and answer_options 1–5
(Never, Rarely, Sometimes, Often, Very Often) in all three languages.
Ignore the scoring note at the bottom of the PDF.

Picking: pick_questions() — every check-in picks 10 from ALL 60, one per area
+ 4 more, at most 3 repeats from this student's previous check-in, shuffled.

Scoring (PSS-10 method): item = answer − 1 (0–4), raw = sum of 10 (0–40),
Q = raw / 40 × 100, area scores = average item × 25.

API: POST /api/v1/checkins/today (returns the 10 questions with all three
texts), PUT /checkins/{id}/answers/{qid}, POST /checkins/{id}/submit,
and questionnaire_result() exactly as the contract in docs/TWO-DAY-PLAN.md.

Tests: picking rules; all answers 1 → Q 0; all 5 → Q 100; the example in §11.1
→ 72.5; a student cannot read another student's check-in.
Commit and push.
```

## Prompt 4 — question screens (M1: Flutter)

```
M1 screens in app/lib/features/checkin/ using the theme from docs/design/:
- one question per screen, progress "3 of 10"
- five big answer buttons: Never · Rarely · Sometimes · Often · Very Often
- a small switch EN | اردو | Roman that changes the question text at once,
  and a "Show all three" option that shows all three versions
- Urdu right-to-left, Roman Urdu left-to-right
- "Write in my own words" box (optional answer text, saved with the answer)
- Back / Next, Submit at the end (blocked until all 10 are answered)
- optional slider 0–10 "How stressed do you feel right now?"
- loading, empty and error states; then open the diary screen
Call the M1 API. Run it on the emulator and tell me what to click to test.
Commit and push.
```

## Prompt 5 — diary: text understanding with ML (M2)

```
M2 typed diary, following MASTER-PLAN §9.3, §11.2, §15 M2 and §18.

ML (MASTER-PLAN §9.3): in ml/,
1. tell me exactly which Dreaddit files to download and where to put them (ml/data/);
2. create ml/data/mindease_own.csv with 200 short diary-style sentences you draft
   in Urdu and Roman Urdu (half stressed, half calm; studies, exams, sleep,
   family, money), with a label column — I will check and correct the labels;
3. train.py: split Dreaddit by post and our own set 70/30; train ALL the
   candidates in MASTER-PLAN §9.8 table A (1–5) on the same split:
   TF-IDF + LR, TF-IDF + Linear SVM, and multilingual embeddings
   (paraphrase-multilingual-MiniLM-L12-v2) + LR / Random Forest / MLP;
   save metrics_v1.json with accuracy, precision, recall and macro-F1 per
   language (English, Urdu, Roman Urdu), confusion matrices, and speed per text;
4. pick the winner with the decision rules in §9.8 (written before results),
   save it as ml/models/stress_text_v1.joblib, and write ml/MODEL_CARD.md
   (§9.8 C) including the models that lost and why;
5. explain the results to me in simple words, and give me a 5-line answer I can
   say in the viva: why this model and not the others.
Model and data files are NOT committed (add to .gitignore); tell me how my
partner gets them.

Backend: app/ml/text_model.py (loads the embedding model + stress_text_v1 once
at start-up; D = 100 × stress probability), app/ai/safety.py
(danger keyword lists in English, Urdu and Roman Urdu — show me the lists to
review), journal_entries table, POST /api/v1/diary (safety check FIRST, then
the model, then simple keyword topics: studies, exams, sleep, family, friends,
money, health, future, loneliness, other), diary_for_day() as the contract.

Flutter: app/lib/features/diary/ — text box, Skip button, topics chips, and the
help sheet from §18.3 when the safety check fires.
Tests for safety and the API. Commit and push.
```

## Prompt 6 — voice check-in with Whisper (M2)

```
Voice diary, following MASTER-PLAN §9.2. Use OpenAI Whisper through the
Hugging Face transformers library (start with openai/whisper-small; if it is
too slow on my laptop, use faster-whisper). Steps: record in Flutter with the
record package (16 kHz mono, max 2 minutes) → POST /api/v1/diary/transcribe →
trim silence → Whisper with language auto (Urdu or English) → return the text →
the student edits the text → then the normal diary analysis from prompt 5.
Add a "Show in Roman Urdu" button (simple transliteration for now; mark it as
basic). Delete the audio after transcription. Microphone permission must be
optional — typing always works.
Write scripts/test_whisper.py that transcribes the clips in a folder I choose and
prints the text and time per clip. Tell me how to install everything on Windows
(ffmpeg too). Commit and push.
```

## Prompt 7 — SHAP explanation (M5)

```
M5 following MASTER-PLAN §12.1–12.3 and the contract in docs/TWO-DAY-PLAN.md:
app/scoring/shap_explain.py with explain() — exact SHAP φ for each of the 6
question areas, the diary and each habit, reference 50, easy-words headline for
High / Moderate / Low, top-3 reasons with actions in EN / UR / Roman.
Tests: φ values add up to S − 50; the Ayesha example gives +19.75; match
shap.LinearExplainer within 0.0001.
Also word-level SHAP for the diary model (§12.5, shap text masker on the
embedding + Logistic Regression pipeline, 10-second limit): GET /api/v1/diary/{id}/why
returns the top words that made the diary sound stressed or calm.

Flutter: app/lib/features/result_explain/ — a widget with a horizontal bar chart
(fl_chart), the headline and the reasons, made to sit under the level card on
the result screen; and a "Why this diary score?" view with highlighted words.
Until Umayya's combine() is merged, use the stub from the contract.
Commit and push.
```

## Prompt 8 — when Umayya's app is in the repo

```
Umayya has pushed her Flutter app (branch <her branch>). Merge it with my
branch carefully: keep her app, theme and screens; move my features
(checkin, diary, result_explain) and my lib/core pieces into her app without
duplicating anything; connect her Home "Start check-in" button to my
questions screen, my diary screen to her habits screen, and put my explanation
widget under her level card. Replace the stubs with the real functions.
Run the full flow on the emulator and list what breaks, then fix one thing at
a time. Commit and push, then tell me how to open a pull request to main.
```
