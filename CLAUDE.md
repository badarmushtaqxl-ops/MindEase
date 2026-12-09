# CLAUDE.md — MindEase

Read this file fully before you change anything. It is short on purpose.
The full specification is in `docs/MASTER-PLAN.md`. The approved documents are
the proposal (12 modules) and the SRDS. When this file, the master plan and the
SRDS disagree, stop and ask — do not guess.

---

## 1. What this project is

MindEase is an **AI-based stress awareness and support app for university
students**. A student answers 10 stress questions picked and shuffled from the
team's **60-question Student Stress Detection Questionnaire** every time (answers
1–5, scored the same way as PSS-10, each viewable in English, Urdu or Roman Urdu), can write or
speak about the day (speech to text with **Whisper**, diary scored by our own
**ML stress model**), and can add sleep time, screen time and steps. The
backend combines this into one score, sets the level as **Low, Moderate or
High** with fixed rules, explains the main reasons in easy words with **SHAP**,
saves the result, and then helps: suggested content, a study plan with breaks,
an AI chatbot, a moderated community and counselor appointments (free or paid
through Polar test mode).

- Final Year Project, BS Computer Science, COMSATS University Islamabad, Wah Campus.
- Supervisor: **Ma'am Seema Islam**.
- Team: **Muhammad Rehan Khalid**
- Module 1 — Multilingual Stress Questionnaire and Scoring (60-question bank, 10 shuffled from all 60 each check-in, three languages, PSS-10-style scoring, ML score suggestion for written answers)
- Module 2 — Voice and Text Check-in (Daily Diary) (Whisper speech to text, ML stress model, topics, safety check)
- Module 5 — Explainable AI (XAI) and Insights (SHAP per area, word-level SHAP for the diary, easy sentences)
- Module 7 — AI Chatbot and Conversational Support
- Module 11 — Community Support
- Module 12 — Payments and Appointment Billing (Polar)
- **Scoring** (decided 2026-12-06): `app/scoring/` combine and levels (S = 0.5Q + 0.3D + 0.2H)
- Shared core he leads: **ML training (`ml/`), speech, the AI provider adapter**,
  backend auth (JWT check, role guard)

**Umayya Wahid** (decided 2026-12-06)
- Module 3 — Habit Tracking (sleep, screen time, steps; her sub-score curves are used inside H)
- Module 4 — **only** the 7-day / 30-day stress trend chart (baseline, exams, weekly summary not in scope now)
- Module 6 — Content Library + breathing exercise + suggestions (favourites, ratings)
- Module 9 — Booking + Counsellor dashboard (built by her)
- Module 10 — Admin Portal (rebuilt in **Flutter Web**, `app/lib/main_admin.dart`, her React portal is the design reference)
- **Module 8 (planner) is NOT in scope now.**
- Shared core she leads: **Supabase schema and RLS policies**, consent model,
  the mobile app shell and the admin web shell (navigation, theme, localisation)

> M10 and M11 are swapped compared with the proposal form (proposal: M10 Rehan,
> M11 Umayya). Tell the supervisor and update the module table in the SRDS (Table 1).

**Built together (pair on the seams):**
- The check-in pipeline: M1 + M2 (Rehan) and M3 habits (Umayya) feed the backend
  scoring (Rehan: combine, level), which feeds M5 (Rehan).
- Booking: M9 (Umayya) creates the appointment, M12 (Rehan) takes the payment.
- Community: M11 (Rehan) uses the counselor label from M9 (Umayya); reported
  posts are reviewed in M10 (Umayya).
- Admin screens (M10, Umayya) read counts from every module through service functions.

---

## 3. Tech stack (fixed — do not swap without both members agreeing)

| Part | Choice |
|---|---|
| Mobile app (Student, Counselor) | Flutter (stable channel), Dart, Android |
| Admin portal | Same Flutter code base, built for the web (`lib/main_admin.dart`) |
| Flutter libraries | flutter_riverpod (state), go_router (navigation), dio (HTTP), supabase_flutter (**login only**), fl_chart (charts), flutter_localizations + gen-l10n (EN / UR / Roman Urdu), record (voice), permission_handler |
| Backend | Python 3.12, FastAPI, Pydantic v2, SQLAlchemy 2 (async) + asyncpg, httpx |
| Database and login | Supabase: PostgreSQL + Supabase Auth. Tables live in a **private schema `app`** that the Supabase Data API does not expose |
| Migrations | Supabase CLI SQL migrations in `supabase/migrations/` (tables, RLS policies, functions) |
| Scoring and XAI | Plain Python (question bank scoring, weighted average, exact SHAP for the linear score) + the `shap` library (checks, and word-level reasons for the diary) |
| Speech to text | **Whisper** via Hugging Face `transformers` / `faster-whisper` (model size chosen in the Whisper spike) |
| ML models | **Model A** diary text (used in the app): **chosen by measurement** on our own Urdu / Roman Urdu test set from five candidates (TF-IDF + LR / SVM, `paraphrase-multilingual-MiniLM-L12-v2` embeddings + LR / RF / MLP), rules in master plan §9.8. **Currently `stress_text_v1` = TF-IDF + Logistic Regression** (scikit-learn) — see `ml/MODEL_CARD.md`. It scores the diary (D) **and** suggests an option (1–5) for written questionnaire answers · **Model C** stress level on survey answers (after the pilot): Gradient Boosting explained with SHAP TreeExplainer |
| Datasets | **Dreaddit** (English, stress / not stress) + **our own Urdu / Roman Urdu labelled set** (200–300 sentences); public student-stress survey datasets optional for model C |
| AI language model | **Provider to be confirmed** (Phase 0 spike). **Chatbot replies only** (SRDS 2.5.2, 3.3.4). Always through one `AIProvider` adapter, only from the backend. Transliteration and AI checks of community posts are a **later option**, not used now |
| Payments | Polar **sandbox** (test mode), checkout sessions + `order.paid` webhook |
| Video / voice sessions | In-app chat + a meeting link (Jitsi Meet) per appointment — confirm in Phase 0 |
| Quality | pytest, ruff, `flutter analyze`, `flutter test`, GitHub Actions |

Node.js is only needed for the Supabase CLI. It is not part of the app.

---

## 4. Repository layout

```
CLAUDE.md                      ← this file (rules + current status)
docs/MASTER-PLAN.md            ← full specification
docs/DECISIONS.md              ← short log of decisions and why
docs/SRDS.pdf                  ← the approved SRDS (read-only reference)
.env.example                   ← every backend setting, no real values
supabase/
  config.toml
  migrations/                  ← one SQL file per change (tables, RLS, functions)
  seed.sql                     ← the 60 questions (EN / UR / Roman), answer options 1–5, demo content, demo accounts (demo only)
backend/
  app/main.py
  app/core/                    ← config, db (user session + system session), auth, roles, consent, errors, ratelimit, activity_log
  app/ai/                      ← provider adapter, prompts, safety, redaction
  app/ml/                      ← speech.py (Whisper), text_model.py (ML stress model + word SHAP), models/ (versioned files + metrics)
  app/scoring/                 ← pss10.py, habits.py, combine.py, shap_explain.py, baseline.py (pure functions)
  app/modules/<module>/        ← schemas.py, service.py, router.py
  tests/
app/                           ← the Flutter project
  lib/main_mobile.dart         ← Student + Counselor portals (Android)
  lib/main_admin.dart          ← Admin portal (web)
  lib/core/                    ← api client, auth, theme, l10n, widgets
  lib/features/<feature>/      ← one folder per module: data/, state/, ui/
  l10n/                        ← app_en.arb, app_ur.arb, app_ur_Latn.arb (Roman Urdu)
ml/                            ← notebooks, train_lr.py, train_tf.py, evaluate.py (data/ NOT in git)
scripts/                       ← create_admin.py, seed_demo.py, check_rls.py
legacy/umayya-flutter/         ← Umayya's earlier Flutter app: REFERENCE ONLY, screens are moved into app/
legacy/umayya-web-admin/       ← Umayya's earlier React admin: design reference for main_admin.dart
```

---

## 5. Non-negotiable rules

Break none of these. If a task seems to need breaking one, stop and ask.

**Safety and honesty about health**
1. MindEase **never diagnoses**. No screen, chatbot reply, report or log says a
   student "has" depression, anxiety or any condition. Words used: "stress
   level", "estimated", "possible link".
2. Every result, diary and chat screen shows the line: *"MindEase gives general
   support and is not a medical diagnosis."*
3. **Danger signals always win.** If a diary entry or chat message suggests the
   student may be in danger (keyword check **or** AI safety flag), the app shows
   the help message (trusted person, counselor, helpline) **before anything
   else**. The safety check never waits for, and is never skipped because of, a
   slow or failed AI call.
4. Patterns are described as **possible links**, never as causes (FR4.6).

**AI**
5. **AI and ML never set the stress level directly.** The level comes only from
   the scoring rules in `app/scoring/`. Whisper turns speech into text. Our
   **trained text model** (the SRDS's "trained text model", runs on our server)
   gives the diary score D (one input to the rules) **and suggests an option
   (1–5) for a written questionnaire answer** — the student confirms or changes
   it. Diary topics come from **keywords**. The **AI language model API writes
   chatbot replies only.** Transliteration (Urdu ↔ Roman Urdu) and AI checks of
   community posts are later options, not used now; community safety is user
   reports + the safety keyword list.
6. AI never sees a student's name, email, university ID or any other identity
   field. It sees only the text that needs analysis (and, for the chatbot, the
   latest level and top reasons **only if the student consented**).
7. Every AI call has a timeout (10 s) and a friendly fallback ("Please try
   again" — and the student's text is kept). AI replies are labelled as
   AI-generated. The chatbot never gives a diagnosis or medicine advice.
8. AI and ML run **only in the backend**. No AI key or model file is ever in the
   Flutter app.
8a. Datasets and model files are never committed. Every ML choice is made by
   comparing candidates on the same split (master plan §9.8); the results, the
   winner and why the others lost are written in `ml/MODEL_CARD.md`. Every model number in
   the report comes from `ml/models/metrics_vN.json` (measured, per language).

**Privacy and access**
9. The Flutter app uses Supabase **only for login**. All data goes through
   FastAPI. Tables live in schema `app`, which is not exposed by the Supabase
   Data API, so the app cannot bypass the backend.
10. Every FastAPI route except `/health`, `/api/v1/payments/polar/webhook` and
    `/api/v1/content/public` needs a valid Supabase JWT. A test walks every route
    and fails if a new route is open by mistake.
11. Every route checks the **role** (student / counselor / admin) and the
    **owner** of the data. A student can never open the counselor or admin
    portal (FR0.3). A counselor must be **verified** before using the portal.
12. Every request runs inside a transaction with `SET LOCAL ROLE authenticated`
    and `request.jwt.claims` set, so **RLS is the second wall**: even a bug in a
    route cannot return another student's rows.
13. A counselor sees a student's results, graphs, habits, diary and chat history
    **only while that student's sharing consent for that counselor is active**.
    Withdrawing consent works immediately.
14. The admin has **no screen and no API** for diaries, chatbot messages,
    counselor notes or an individual student's stress results. Admin sees
    **counts only** (FR10.6). There is no "super admin" exception.
15. Counselor notes are readable **only by the counselor who wrote them**.
16. Card numbers are never stored. Only payment status, amount and the Polar
    reference (FR12.4). A paid appointment is confirmed **only after the backend
    verifies the Polar webhook signature and the event** (FR12.3).
17. `.env` is never committed. No secret, diary text, chat text or token ever
    goes into a log line, a commit, a screenshot in the report or an AI prompt
    other than the one that analyses it.

**Data and scoring**
18. Scoring functions are **pure** (no database, no network) and fully unit
    tested. The same inputs always give the same score and the same SHAP values.
19. Every saved result stores its component scores, the weights actually used,
    the SHAP values and the reference values, so an old result is always shown
    exactly as it was calculated (FR5.4). Results are never recalculated in place.
20. A check-in is saved **all or nothing** (one transaction). No half-saved
    check-ins (SRDS 4.3.1).
21. Skipped parts are allowed everywhere (diary, each habit). The weights are
   re-balanced over the parts that exist (FR3.4). Only the questionnaire is
   required for a result.
21a. Every check-in, for every student, picks 10 questions **from all 60**: one
   from each of the 6 areas plus 4 more, at most 3 repeats from that student's
   previous check-in, in shuffled order; questions not yet seen in the
   student's current cycle are preferred (rotation, DECISIONS 2026-12-01). Score: item = answer − 1 (0–4), raw =
   sum (0–40), Q = raw / 40 × 100 — the PSS-10 method. No item is reversed.

21b. **Taking the check-in again.** A student may take the check-in again on the
   same day ("Take it again"). Every attempt is its own assessment with a NEW set
   of 10 (rule 21a; "previous check-in" = the previous attempt, even the same
   day). All attempts are saved and never changed. **The LATEST submitted attempt
   of a day is THE check-in of that day**: the day's result, M3 combine, M4
   baseline and trends use only it (view `app.daily_checkins`, or
   `questionnaire.service.latest_for_day()`), never "any assessment of that
   day". The diary stays one per day and belongs to every attempt of that day.

**Honesty**
22. "Done" means: tests pass **and** it was run end-to-end on a real phone or
    emulator against the real Supabase project **and** a human clicked through
    the screens. Tests alone are not proof.
23. Never claim a number you did not measure (speed, accuracy, number of users).
    If something is partial, say so in the status table.
24. Testing with real students uses **volunteers who agreed in writing**, and no
    real names or diary text go into the report or the demo.

---

## 6. How to work

Commands (run from the repo root on Windows; there is no `make`):

```
supabase start                                  # local Supabase in Docker (optional)
supabase migration new <what_changed>           # new SQL migration
supabase db push                                # apply migrations to the linked project
cd backend && uvicorn app.main:app --reload     # backend on :8000
cd backend && pytest                            # backend tests
cd backend && ruff check .                      # backend lint
cd app && flutter run -t lib/main_mobile.dart   # student / counselor app on emulator or phone
cd app && flutter run -t lib/main_admin.dart -d chrome   # admin portal
cd app && flutter analyze && flutter test
cd app && flutter build apk -t lib/main_mobile.dart --release
cloudflared tunnel --url http://localhost:8000  # public URL for Polar webhooks (or ngrok)

# Real Supabase project (Phase 7; files backend/.env.supabase, app/env/*.prod.json — git-ignored)
cd backend; $env:MINDEASE_ENV_FILE=".env.supabase"; .venv\Scripts\python -m uvicorn app.main:app --reload
cd app && flutter run -t lib/main_mobile.dart --dart-define-from-file=env/prod.json
cd app && flutter run -t lib/main_admin.dart -d chrome --web-port 5555 --dart-define-from-file=env/admin.prod.json
backend\.venv\Scripts\python scripts\check_supabase_login.py   # every role against Supabase
```

- **Module boundary:** a module may call another module's `service.py`
  functions. It must never query another module's tables directly.
- **Scoring changes:** any change to weights, thresholds or habit rules goes in
  `app/scoring/constants.py`, gets a line in `docs/DECISIONS.md`, and must keep
  every scoring test green.
- **Phone permissions:** microphone, activity recognition and usage access are
  always optional. Refusing any of them must never block a check-in.
- **Safe AI testing:** use made-up diary text. Never paste a real student's text
  into an AI playground.
- Keep `.gitattributes` with `* text=auto eol=lf`.

---

## 7. Teamwork rules

1. Branches: `rehan/<feature>` and `umayya/<feature>`. Never push straight to `main`.
2. Every pull request is **reviewed by the other member** before merge. The
   reviewer must be able to explain what the change does.
3. Weekly walkthrough (about 1 hour): each person demos what they built and
   explains how it works. The other asks questions.
4. Swap test before each evaluation: Rehan explains Umayya's modules and Umayya
   explains Rehan's, without notes, using the story in master plan §3.
5. Commit messages are plain and human: "add question picking from the 60-item bank".
   No "Day N:" prefixes. No AI attribution lines.
6. Big decisions go in `docs/DECISIONS.md` (date, decision, why).
7. Update section 8 below at the end of every work session.

---

## 8. Current status

**Integration (2026-12-06):** branch `integration/v1` = `rehan/checkin` + Umayya's
`main`. Her apps are in `legacy/` (reference only); the ONE Flutter app is `app/`.
Plan and questions: `docs/INTEGRATION-REPORT.md`. Decisions: `docs/DECISIONS.md` 2026-12-06.

**Phase:** 0 — Setup. **Focus now: M1, M2, M5 until perfect (chatbot later).** `scripts/e2e_check.py` checks them end to end against the dev backend. **For the next 2 days follow `docs/TWO-DAY-PLAN.md`**
(one working check-in flow for the demo). Rehan's step-by-step prompts are in
`docs/REHAN-PROMPTS.md`. After the demo, continue with master plan §23.3–23.4.

**Files in the repo for reference:**
- `docs/SRDS.pdf` — the approved SRDS
- `docs/questions/Student_Stress_Detection_Questionnaire.pdf` — the 60 questions
  (ignore the scoring note at its end; scoring is master plan §11.1)
- `docs/design/` — screenshots of the existing MindEase design; new screens must
  use the same colours, fonts, rounded cards and dark green main button

**Already exists (reference):** Umayya's Flutter app (intro, sign-up / login,
student dashboard, habits, content library, breathing, booking, counsellor
dashboard) and React admin portal, now in `legacy/` — move her screens into
`app/lib/features/` keeping their design, do not restart them. Her 4-question
assessment, word-list diary and in-app scoring are **retired** (M1, M2 and backend scoring replace them);
prototype backend (FastAPI + SQLite, `mindease_v9`); approved SRDS with 11 diagrams.

**Next steps (days 1–7)**
- [ ] Repository skeleton (folders above, `.env.example`, `.gitattributes`, `.gitignore` with `ml/data/`)
- [ ] Supabase project, schema `app` not exposed, roles `mindease_api` and `mindease_system`
- [ ] Migrations: users/profiles, consents, `question_bank` (the 60 items from the Student Stress Detection Questionnaire) + `answer_options` (1–5)
- [ ] FastAPI `/health`, JWT check against Supabase JWKS, role guard, "no open doors" test
- [x] **Phase 4 student app (2026-12-07):** her screens moved into `app/lib/features/` (onboarding, auth, home tabs, habits, result, trends, content + breathing, appointments, profile + consent), dio + Riverpod + go_router, 3 languages, daily flow questions → diary → habits → result + SHAP + suggestions (+ counselor after High); 410 Flutter tests incl. layout on 3 phones × 3 languages — **partial:** not run on a phone or against the real backend/Supabase (no emulator on this laptop); Urdu / Roman Urdu texts are drafts; sign-up has no backend profile step yet (DECISIONS 2026-12-07); counselor portal (M9) and admin (M10) not ported yet; M12 payment step missing
- [x] **Phase 5 counselor portal (2026-12-07):** `app/lib/features/counselor/` — requests (accept with optional meeting link / decline), upcoming + finished sessions (mark completed), fee badge, students with active consent → level + score by day only (never diary / chat), private notes (author only), profile, notifications, "waiting for approval" for unverified counselors; counselor sign-up on the auth screen (dev login → always unverified); 2 dev counselors seeded (DECISIONS 2026-12-07); 3 languages, layout test on 3 phones — **partial:** not run on a phone or against the running dev backend; counselor sign-up not possible with Supabase yet; profile editing (bio, session types, languages) not in the app
- [x] **Phase 6 admin portal (2026-12-07):** Flutter Web `lib/main_admin.dart` + `app/lib/features/admin/` — admin-only login (same dev login; students / counselors refused), dashboard (account totals, stress level donut, daily active students, content use; groups < 5 hidden), accounts (approve / remove approval for counselors — replaces the manual SQL — deactivate / reactivate), content manager (add / edit EN / UR / Roman Urdu, hide, publish again, thumbnail upload stored in the DB), appointments (counts + list, no student names), reported posts, activity log; only `/api/v1/admin/*`; dev admin + made-up demo students seeded (DECISIONS 2026-12-07); 27 widget tests incl. layout on 3 window sizes; `flutter build web` works — **partial:** not yet clicked through in Chrome against the running dev backend (no uvicorn during this session)
- [x] **Admin polish + sign-up rules (2026-12-07):** email (lower case, proper format, gmail allowed) and password rules (8+, capital, small, number, special; live Weak / Medium / Strong bar in 3 languages) the same in the app and the backend, with tests; admin redesign (side menu with icons, top bar with search + profile menu, KPI cards with trend arrows, 7/14/30-day active students chart, stress donut, content engagement bars, recent activity, quick actions, skeletons, empty states; all colours in `core/theme/admin_tokens.dart`, no dark mode yet); `GET /admin/overview` + content views; `ADMIN_MIN_GROUP_SIZE` (5, 1 in dev only → "Demo mode" label); small demo seed (1 admin, 2 counselors, 5 students, 4 appointments, 8 log lines, 4 weeks of check-ins); 22 calming content items with checked official links (`docs/CONTENT-SOURCES.md`) and our own thumbnails; 36 admin widget tests incl. layout on 4 window sizes, 609 Flutter tests, backend unit + DB tests pass, `flutter build web` works — **partial:** not clicked through in Chrome against the running dev backend; every content link still to be ticked by Rehan; Urdu / Roman Urdu content texts are drafts
- [x] **Admin tidy-up (2026-12-07):** KPI cards without trend lines; clearer content engagement (top 5, Views / Favourites bars with numbers, stress before → after out of 10); activity log 10 at a time with "Show more" and the exact item in "On" (student emails masked); content preview with videos / recitation playing inside the portal (YouTube iframe, web only), text for articles / exercises, "Open link"; all seeded links re-checked (none broken); 40 admin widget tests, 613 Flutter tests, backend unit + DB tests pass, `flutter build web` works — **partial:** the in-portal player not yet tried in Chrome (tests use a placeholder)
- [x] **Dashboard polish (2026-12-07):** "Most helpful content" card (top 5, opened / favourites, one "x% calmer after use" badge), recent activity = latest 5 + "View all", one gold accent in the tokens for highlights only, green header band, 24 px spacing; 43 admin widget tests, 616 Flutter tests, `flutter build web` works — **partial:** not yet looked at in Chrome
- [x] **Real start flow + dev login (2026-12-07):** splash → 3-page intro (first time) → Create account / Sign in → role check → Home or counselor home; logout → auth screen; no automatic fake login. Backend dev-only `/api/v1/dev-auth` (APP_ENV=dev + local DB): bcrypt passwords, Supabase-shaped JWT; app `AuthService` interface (dev now, Supabase later), session in secure storage, "Continue as test student" in debug builds (DECISIONS 2026-12-07) — **partial:** not run on a phone or against the running dev backend (no emulator here); department only in the dev table
- [x] **Phase 7 real Supabase (2026-12-07):** own project "Mindease" (Mumbai), 18 migrations pushed, roles checked, 60 questions + 22 content items seeded; Supabase Auth in the app and the admin web (`AUTH_PROVIDER=supabase`), backend checks ES256 tokens by JWKS; sign-up trigger makes a student or an unverified counselor (never admin); reset by email link → "Set a new password" (phone deep link / admin web); dev-auth unchanged for dev; test accounts in `docs/TEST-ACCOUNTS.md`; `scripts/check_supabase_login.py` passes for every role (sign in, /me role, allowed + refused routes, wrong password, logout, sign-up incl. a "make me admin" attempt) — **clicked through in Chrome by Rehan (2026-12-07):** admin login, dashboard with real counts (groups < 5 hidden), student refused, approving counselor2 — **partial:** phone not tried yet (sign in / log out per role, student + counselor sign-up, counselor portal after approval, password reset by email link; to test on a real phone at the end); reset email only reaches the project team's addresses (free plan, no custom SMTP); access tokens stay valid until expiry after logout (DECISIONS 2026-12-07)
- [x] **Phase 8 checks + viva prep (2026-12-07):** ML models load one after another with one lock (torch circular-import crash fixed, test); `scripts/seed_supabase_demo.py` put 20 made-up "(demo)" students (no password, 4 weeks of data) in the real project, `--remove --yes` deletes them — remove before real volunteers; `scripts/e2e_supabase_check.py` runs the whole student / counselor / admin / security demo by API against the real project and cleans up (45 PASS, 0 FAIL); 1344 backend tests + ruff, migrations + RLS + 75 DB tests, `flutter analyze` (no issues) and 621 Flutter tests pass; `docs/VIVA-CHECKLIST.md` (start commands, accounts, demo order, what to say, known limits) — **partial:** still not run on a real phone
- [x] **Supervisor polish, branch `improve/polish` (2026-12-09):** (A) eye on every password field, confirm password ("Passwords do not match"), name (letters of any alphabet, single spaces, 2–50) / email / age 15–30 dropdown / department dropdown (10 codes) checked in the app, the backend and the new sign-up trigger (migration 0019, CHECK constraints), buttons disabled until valid, profile tab shows + edits age and department, one-time "Complete your profile" with Skip, "check your inbox" + Resend (60 s), unconfirmed-login message + Resend, expired / used link pages, admin sign-in frame, branded email templates + `docs/EMAIL-SETUP.md`; (B) "No internet" / "Cannot reach MindEase" banner with Try again, offline fails at once, messages tell no internet / server down / timeout apart, check-in answers + written answers + diary text kept as drafts (secure storage) and sent when back; (C) motion 150–400 ms with reduce motion respected: splash fade, question slide + progress fill + answer fade, gauge count-up, growing SHAP bars, explanation opens smoothly, breathing circle timed to its words, cards rise in, heart pop, skeletons, new empty state, drawn check mark after booking / profile save, admin KPI count-up, line / donut / bars animate in; (D) seed = 50 "(demo)" students with age, department, varied use; (E) `docs/DATABASE.md` — **partial:** migration 0019, the new seed and the e2e check not yet run on the real Supabase project (waiting for Rehan's OK); SMTP / templates / redirect URLs to be set by Rehan; not yet on a real phone
- [x] **Real data + accounts + audit, branch `improve/polish` (2026-12-10):** demo students and student1–5 deleted from the real project (`scripts/cleanup_made_up.py`); migration 0021 (`app.account_events` audit log, last login, disable = ban + sessions deleted, session check on every request, admin user functions); admin portal: Users & roles (search, filters, sort, paging, Edit name / role, Reset password email, Disable / Enable, Pending requests with Approve / Reject, "Add user" = share the sign-up link), Audit log (filters, 7/30/90 days, CSV export), profile menu (My profile, Change password, Sign out, Sign out everywhere), 30 s auto-refresh, "Hidden (fewer than 5)"; student greeting by first name, change password for every role; `scripts/create_admin.py`, `scripts/live_check.py`; docs `DATABASE.md`, `EMAIL-SETUP.md` — **partial:** migrations 0021 + 0022 pushed, real admin created, live check 43 PASS / 0 FAIL on the real project (2026-12-10) — **partial:** screens not clicked through in a browser by Claude (no browser tool) and not on a phone
- [ ] M1: pick 10 from all 60, shuffle, EN / UR / Roman switch, PSS-10-style scoring + tests
- [ ] Urdu and Roman Urdu versions of the 60 questions drafted and checked
- [x] **Phase 3 backend (2026-12-06):** migrations + RLS for habits, results, content, counselors, consents, appointments, notes, notifications, activity log, admin count functions; `combine()` + habit curves; `POST /checkins/{id}/result` (one transaction, replaces the dev stub); routes for M3, M4 trends, M6, M9, M10 (counts only); route + DB tests pass on the throwaway DB — **partial:** not run on a phone, M12 payments not started, her screens not ported yet (Phase 5)
- [x] M3: habits form in the app (backend done), level + tests — **partial:** not clicked through on a phone
- [ ] **Language-model spike:** 30 samples in three languages → provider chosen
- [x] **M7 chatbot:** sessions/messages + RLS, adapter (fake + Gemini), safety first (danger text never sent), redaction, reply check, daily limit; reply in the language **and script the student wrote in** (`app/ai/language.py`); system prompt for all of student life (studies, exams, time, habits, relationships, career, general) with the limits; memory = last 12 messages of the chat; "My chats" (open / continue / delete), new chat; voice message (`POST /chat/voice`, Whisper, edit before send); speaker on replies (phone text-to-speech, `flutter_tts`) — **partial:** tested only with the fake provider; no real AI key tried; not yet run on a phone (mic, speaker, Urdu voice availability unchecked)
- [x] **M11 community (first version):** posts, replies, support, report → hidden, anonymous aliases, safety hold, RLS, admin moderation API for M10 — **HIDDEN for now** (`FEATURE_COMMUNITY=false` in backend `.env` and the app's dart-define; code and tables stay, DECISIONS 2026-12-06); not yet run on a phone; activity log for admin decisions waits for `activity_log.py`
- [ ] **Whisper spike:** 20 clips → model chosen, WER written down — **partial:** voice diary built (`POST /diary/voice`, app mic button); only 6 synthetic English clips checked (base vs small, `ml/MODEL_CARD.md`); 20 real phone clips incl. Urdu still to do
- [x] **ML:** Dreaddit + own Urdu / Roman Urdu set → five candidates compared, model A chosen by measurement (v1: TF-IDF + LR); metrics per language in `ml/models/metrics_v1.json` — **partial:** own set is a draft, must be checked by both members and grown, then re-run
- [x] **M2 text normaliser + 11 diary topics** (2026-12-06): short forms / chat spelling / misspellings from `backend/app/ai/wordlists/*.txt` before model, topics and safety; topics by keywords then multilingual embeddings; "General stress" when none — **partial:** word lists and embedding thresholds hand-made, to be reviewed by both members; not yet clicked through on a phone
- [ ] Day 7: full check-in on a phone, first deploy

**Known open problems (to settle with the supervisor):**
- Score weights for questionnaire / diary / habits are **starting values** (master plan §11.4).
- The 60-question questionnaire is **newly drafted**: run the pilot (all 60 items,
  Cronbach's alpha per area), get ethics/research approval, and never call it a
  validated diagnostic instrument (its own scoring note says so).
- App wording "recently" instead of "past 4 weeks" — agree with the supervisor.
- M10 / M11 swap must be shown in the SRDS module table.
- M8 planner and most of M4 (baseline, exams, weekly summary) are out of scope
  for now (2026-12-06) — tell the supervisor; the SRDS still lists them.
- Umayya's live Supabase project (`public` tables, direct access from her apps)
  must move to our design (schema `app`, FastAPI only) — see INTEGRATION-REPORT §4.3.
- AI provider and backend hosting are not fixed yet.
- Use case diagram: Book Appointment «include» Pay vs one free appointment after
  a High result. Agree which one is final.
- Sign-up screen says counselors see "anonymized" ratings; SRDS FR9.6 lets the
  booked counselor see named records with consent. Fix the screen text.
- Spelling: app says "Counsellor", SRDS says "Counselor". Pick one.
- Helpline numbers in the help message must be checked before the demo.

---

## 9. Change log

- 2026-12-06 — Integration decisions (owners, one app in `app/`, Flutter Web admin,
  S = 0.5Q + 0.3D + 0.2H with her habit curves, counts hide groups < 5, M8 out of
  scope, M4 = trend chart only). Umayya's apps moved to `legacy/`.
- 2026-11-28 — Plan written from the approved proposal (12 modules) and the SRDS.
- 2026-11-30 — AI roles follow the updated SRDS: the trained text model scores the
  diary and suggests 1–5 for written answers; diary topics by keywords; the
  language model API is for chatbot replies only; transliteration and AI post
  checks are later options (community = reports + safety keywords).
- 2026-11-30 — Diary Model A is chosen by measurement on our own Urdu / Roman Urdu
  test set (master plan §9.3, §9.8). v1 = TF-IDF + Logistic Regression: 0.868
  macro-F1 on our own set vs 0.697 for embeddings + LR, which fails on Roman Urdu
  (`ml/MODEL_CARD.md`). Replaces "embeddings + LR" as the fixed choice.
- 2026-11-30 — ML model for the diary: multilingual embeddings + Logistic Regression
  (Dreaddit + own Urdu / Roman Urdu set); DAIC-WOZ dropped (not needed).
- 2026-11-30 — Question bank = the team's 60-item Student Stress Detection
  Questionnaire (1–5 answers, PSS-10-style scoring, 10 shuffled from all 60 each
  time, six areas for SHAP); optional self-rating slider; ML model C (tabular,
  student-stress datasets → own data).
- 2026-11-28 — M10 → Umayya, M11 → Rehan; question bank of 60; Whisper; own ML
  stress model (Dreaddit); favourites / play again / own items;
  word-level SHAP; 14-day fast start and work workflow added.
