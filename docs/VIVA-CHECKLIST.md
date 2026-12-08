# Viva checklist — MindEase

A short guide for the demo day. Read it once the day before and follow it
from top to bottom on the day. All commands are run in PowerShell from the
repo folder `D:\FYP 7th Semester\mindease` unless a line says `cd`.

---

## 1. The day before

- [ ] `git pull` on branch `integration/v1` (or `main` after Umayya merged it).
- [ ] Docker Desktop starts (only needed for the dev setup and the tests).
- [ ] The files that are not in git are on the laptop:
  `backend\.env`, `backend\.env.supabase`, `app\env\dev.json`,
  `app\env\prod.json`, `app\env\admin.json`, `app\env\admin.prod.json`.
- [ ] Run the checks (section 4). Every line must say PASS.
- [ ] Phone: USB debugging on, the app installed once with `flutter run`.
- [ ] Close what you do not need. The laptop has 16 GB; **each backend with
  its ML models takes about 1.5 GB**. Run only ONE backend for the viva (the
  Supabase one).

---

## 2. Start everything — real Supabase project (use this for the viva)

**Backend** (port 8000, reads `backend\.env.supabase`):

```powershell
cd backend
$env:MINDEASE_ENV_FILE=".env.supabase"
.venv\Scripts\python -m uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

Wait about one minute for the line `Application startup complete` and for the
models to load (Whisper, diary model, topic embedder — one after another).
Check: open http://localhost:8000/health → `{"status":"ok"}`.

**Student / counselor app** (Android emulator):

```powershell
cd app
flutter run -t lib/main_mobile.dart --dart-define-from-file=env/prod.json
```

On a **real phone** `10.0.2.2` does not work: put the laptop's Wi-Fi address
in `API_BASE_URL` in `app\env\prod.json` (for example
`http://192.168.1.5:8000`, find it with `ipconfig`), phone and laptop on the
same Wi-Fi, and allow Python through the Windows firewall.

**Admin portal** (Chrome):

```powershell
cd app
flutter run -t lib/main_admin.dart -d chrome --web-port 5555 --dart-define-from-file=env/admin.prod.json
```

**Demo numbers for the admin dashboard** (already loaded on 2026-12-07; run
again only if they were removed):

```powershell
backend\.venv\Scripts\python scripts\seed_supabase_demo.py          # shows the plan, writes nothing
backend\.venv\Scripts\python scripts\seed_supabase_demo.py --yes    # writes 50 made-up "(demo)" students
backend\.venv\Scripts\python scripts\seed_supabase_demo.py --remove --yes   # deletes them again
```

## 3. Start everything — dev setup (local database, no internet needed)

Use this only if the internet or Supabase fails on the day.

```powershell
powershell -ExecutionPolicy Bypass -File scripts\dev_db.ps1      # local Postgres in Docker + dev accounts
cd backend
.venv\Scripts\python -m uvicorn app.main:app --reload --host 0.0.0.0 --port 8001
```

```powershell
cd app
flutter run -t lib/main_mobile.dart --dart-define-from-file=env/dev.json
flutter run -t lib/main_admin.dart -d chrome --web-port 5555 --dart-define-from-file=env/admin.json
```

Dev accounts: `admin@dev.mindease.edu` / `Admin-dev-1`,
`counselor.verified@dev.mindease.edu` and `counselor.pending@dev.mindease.edu`
/ `Counselor-dev-1`, `student1..5@demo.mindease.edu` / `Student-dev-1`.
The dev dashboard shows small groups ("Demo mode" label).

## 4. Checks before the viva (5 minutes)

With the Supabase backend running:

```powershell
backend\.venv\Scripts\python scripts\check_supabase_login.py    # every role: login, allowed / refused routes, logout
backend\.venv\Scripts\python scripts\e2e_supabase_check.py      # the whole demo by API, PASS / FAIL table, cleans up
```

Result on 2026-12-07: **45 PASS, 0 FAIL**.

Tests:

```powershell
cd backend; .venv\Scripts\python -m pytest; .venv\Scripts\python -m ruff check .
powershell -ExecutionPolicy Bypass -File scripts\test_db.ps1     # migrations + RLS on a throwaway database
cd app; flutter analyze; flutter test
```

---

## 5. Test accounts (real Supabase project)

Full list and notes: `docs/TEST-ACCOUNTS.md`. Made-up people, TEST passwords.

| Use it for | Email | Password |
|---|---|---|
| Admin portal (Chrome) | admin@mindease-test.com | `Test-Admin-1` |
| Counselor, verified, free | counselor1@mindease-test.com | `Test-Counselor-1` |
| Counselor, fee 1500 PKR | counselor2@mindease-test.com | `Test-Counselor-2` |
| Student | student1@mindease-test.com … student5@ | `Test-Student-1` … `Test-Student-5` |

For "a new counselor waits for approval", sign up a new counselor in the app
during the demo (any made-up email, password like `Demo-Pass-1`) and approve
it in the admin portal. The 50 "(demo)" students have no password: nobody can
log in with them, they only fill the charts.

---

## 6. Demo steps, in order (about 15 minutes)

**A. Student (phone)**
1. Open the app → splash → intro pages → **Create account** (made-up name and
   email, a strong password: the bar shows Weak / Medium / Strong).
2. Home → **Start check-in**. Switch the language to **Urdu**, then Roman Urdu,
   then back. 10 questions from the 60, one from each area plus 4 more.
3. On one question tap **Write instead** and type a sentence → the app
   suggests an option → confirm it or pick another.
4. **Diary**: type a few lines (or use the mic: Whisper turns speech into
   text, you correct it). Topics appear.
5. **Habits**: sleep, screen time, steps (each one may be skipped).
6. **Result**: Low / Moderate / High, the score, and **"Why this result?"**
   (SHAP reasons in easy words, the diary words that pushed the score up or
   down). Point at the line "MindEase gives general support and is not a
   medical diagnosis."
7. **Suggested content** for this level → open the breathing exercise → rate
   before / after.
8. **Book a private session** → Test Counselor One (after a High result the
   app also offers a counselor). Then **Profile → sharing** → turn sharing on
   for this counselor (booking alone shares nothing).
9. Log out → log in again: the result and the history are still there.

**B. Counselor (phone, log out the student first)**
1. Log in as counselor1 → **Requests** → accept (add a meeting link).
2. **Students** → the student who shares → level and score by day only. No
   diary, no chat.
3. Write a **private note** → mark the session **completed**.
4. (Optional) Log in as the new counselor you signed up → "Waiting for
   approval".

**C. Admin (Chrome)**
1. Log in as admin → **Dashboard**: totals, stress level donut, active
   students per day, most helpful content. Say: "groups smaller than 5 are
   hidden; the numbers come from made-up demo students."
2. **Accounts** → approve the waiting counselor → the counselor can now use
   the portal.
3. **Content** → add an item (English, Urdu, Roman Urdu title) → it appears in
   the student's library.
4. Show that there is no screen for diaries, chats, notes or one student's
   results — counts only.

---

## 7. What to say for each module

**M1 — Questionnaire (Rehan).** Our own 60-question Student Stress Detection
Questionnaire, six areas. Each check-in picks 10 from all 60: one per area
plus 4 more, at most 3 repeats from the last check-in, shuffled, unseen
questions first. Answers 1–5, scored like PSS-10: item = answer − 1, raw = sum
(0–40), Q = raw ÷ 40 × 100. Every question in English, Urdu and Roman Urdu.
A written answer goes to our text model, which only *suggests* an option —
the student decides. It is new and not yet validated (pilot with Cronbach's
alpha still to do), so we never call it a diagnostic test.

**M2 — Diary (Rehan).** Typed or spoken. Whisper (faster-whisper, on our own
server) turns speech into text; the audio is deleted right after. A text
normaliser fixes chat spelling ("bht tnsn" → "bohat tension"). Our trained
model gives D (0–100); topics come from keyword lists plus multilingual
embeddings. A safety check runs first: danger words show the help message
before anything else, and never wait for the AI.

**M3 — Habits (Umayya).** Sleep, screen time and steps. Each one becomes a
0–100 sub-score with her curves; H is their average. Any habit can be skipped.

**Scoring (Rehan).** S = 0.5 Q + 0.3 D + 0.2 H. When the diary or the habits
are missing, the weights are shared over what exists. Low below 35, Moderate
35 to 67.5, High from 67.5. **AI and ML never set the level** — only these
fixed rules do. Every result is saved with its parts, weights and SHAP
values and is never recalculated.

**M5 — Explainable AI (Rehan).** The score is a weighted sum, so SHAP values
are exact: each part's value = weight × (its score − 50). They add up exactly
to the score minus the reference (we test this). The six questionnaire areas
and the three habits get their own pieces. The diary gets word-level SHAP
from the TF-IDF + Logistic Regression model (weight × how far the word is
from the training average). Sentences say "added to" / "helped" / "may",
never "because", and appear in all three languages.

**M6 — Content (Umayya).** 22 calming items (breathing, meditation, nature
sounds, Quran recitation, short articles from NHS / WHO), official links
only. Suggestions follow the level and the diary topics. Favourites, ratings
before / after.

**M9 — Booking (Umayya).** The student books a verified counselor; the
counselor accepts or declines, adds a meeting link, marks completed. The
counselor sees results **only while the student's sharing consent is on**;
withdrawing works at once. Notes are private to the counselor who wrote them.

**M10 — Admin (Umayya, Flutter Web).** Counts only: totals, level donut,
active students, content use, appointments. Groups under 5 are hidden.
Approves counselors, manages content, reads the activity log. No route for
diaries, chats, notes or one student's results.

**ML part.** Diary model chosen by measurement: five candidates on the same
split (TF-IDF + LR / SVM, multilingual MiniLM embeddings + LR / RF / MLP).
TF-IDF + Logistic Regression won on our own Urdu + Roman Urdu test set:
**macro-F1 0.868**, against 0.710 for embeddings + LR, which is weak on Roman
Urdu. English (Dreaddit) 0.729. Numbers come from `ml/models/metrics_v1.json`,
details in `ml/MODEL_CARD.md`. Training data: Dreaddit (English) plus our own
small Urdu / Roman Urdu set (still a draft, to be checked and grown).

**Security in one breath.** The app uses Supabase only to log in; all data
goes through FastAPI; the tables are in a private schema the Supabase API does
not expose. Every route checks the token, the role and the owner, and the
database's row-level security is a second wall. A test fails if any route is
left open by mistake.

---

## 8. Known limits — say them before they are asked

- **Chatbot runs in demo mode** (a fake provider gives fixed replies). The
  real AI provider is not chosen yet. The safety check, the AI-generated label
  and the daily limit work.
- **Emails need our Gmail SMTP set up** (`docs/EMAIL-SETUP.md`). Without it
  the free plan only emails the project owner, so confirm and reset links
  cannot reach other accounts.
- **Offline:** check-in answers, written answers and the diary text are kept
  on the phone and sent when the network is back; other screens (booking,
  chat, content) need the internet and say so.
- **M8 (study planner) and M12 (payments with Polar) are not built.** Paid
  counselors can be booked but no payment is taken. Most of M4 (baseline,
  exams, weekly summary) is out of scope; only the 7 / 30-day trend chart is
  built.
- **Urdu and Roman Urdu texts are drafts** — questions, app texts and content
  still need checking by both members, a third person and the supervisor.
- The questionnaire is newly drafted, not validated. Score weights are
  starting values.
- Helpline numbers in the help message are not filled in yet ("Numbers will
  be added after we check them").
- Community (M11) is built but hidden for now.
- The full flow has been checked by API against the real Supabase project
  and the admin portal was clicked through in Chrome, but **not yet on a real
  phone** (no emulator on the development laptop). Do this before the viva.
- The diary model's own Urdu / Roman Urdu set is small and unchecked, so its
  numbers will change after it is grown.
- After logout an access token stays valid until it expires (1 hour).
