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
- 2026-12-01 — M5 explanations are saved in their own table `app.result_explanations`
  (one row per result, `result_id` = M3's `analysis_results.id`, FK added when M3
  merges; select/insert only — never changed). M3's result route calls
  `shap_explain.explain(...)` + `explain_service.save_explanation(...)` in its
  transaction. Until then a DEV-only `POST /api/v1/dev/checkins/{id}/result-preview`
  builds a preview from the real Q and D (habits missing, weights re-balanced).
- 2026-12-01 — Explanation sentences: "added to" / "helped" / "may", never "because"
  or medical words (tested in EN / UR / Roman). Headline names the top two pieces.
- 2026-12-01 — Diary words: exact linear SHAP on the TF-IDF + LR model,
  φ = w·(x − training mean) in log-odds; n-gram values shared by their words;
  computed at save (≈20 ms) and stored in `journal_entries.word_shap`; words of
  any danger phrase are removed. The model file now also stores the training mean.
- 2026-12-01 — Flutter: a feature may import another feature only through its
  public entry file `lib/features/<x>/<x>.dart` (first one: `result_explain`).
- 2026-12-01 — M1 written answers: `POST …/answers/{qid}/suggest` runs the safety
  keywords first, then our text model (p → option by `SUGGEST_OPTION_BANDS` in
  constants.py); it saves nothing. On `PUT …/answers/{qid}` with `written_text` the
  backend works the suggestion out again itself (never trusts the app) and stores
  `ai_suggested_option` and `changed_by_student`. Only `confirmed_option` is scored.
  The help sheet moved to `lib/core/widgets/help_sheet.dart` (used by M1 and M2).
- 2026-12-01 — M2 voice diary: `POST /api/v1/diary/voice` (student only) turns a
  voice note (≤ 2 min, ≤ 10 MB) into text with faster-whisper on the backend and
  saves nothing; the audio is deleted on the server and the phone right after.
  The student edits the text, then saves the diary with `source = voice` (and
  `stt_model`). Own timeout 180 s (Whisper on CPU is slower than the 10 s AI
  limit); on failure the app says "type instead". PyAV pinned below 15.
- 2026-12-01 — M7 chatbot: one `AIProvider` adapter (`app/ai/provider.py`) with
  `fake` (default; dev and tests) and `gemini` (free tier, `AI_PROVIDER` /
  `AI_API_KEY` / `AI_MODEL` in .env). Provider is **not final** until the
  language-model spike, including whether its terms allow sending student text.
- 2026-12-01 — M7 danger signals: if the safety keywords fire, the message is
  saved with `safety_flag`, the help message is shown and the text is **not sent
  to the AI at all** (stricter than master plan §15 M7, which still asked for a
  general AI reply). Flagged messages are also left out of later history.
- 2026-12-01 — M7 rate limit: **50 messages per student per local day**
  (`CHAT_DAILY_LIMIT`, counted in the database so it survives restarts), instead
  of §9.6's 30 per hour. Flagged messages do not count and always get the help message.
- 2026-12-01 — M7 context: the latest level and top reason names go into the
  prompt only when the session's `use_result` switch is on. Text is redacted
  (email, phone, registration number, the student's own name) before it leaves.
  "Talk to a counselor" shows always; the tip appears when the AI suggests it,
  the AI safety flag is set, or the latest level is High.
- 2026-12-01 — M11 community: every post and reply shows a stable anonymous
  alias ("Calm Owl 42"), copied into the row when written; there is no "show my
  name" option and the real name is never read. `author_id` stays in the table
  for ownership and safety and is never in a response (also not for the admin).
- 2026-12-01 — M11 safety: the keywords run before publishing; a match saves
  the post or reply as `held` (only the writer sees it, as "Not published") and
  shows the help message. An edit that matches is not saved. Held items are not
  in the admin queue (a safety matter, not moderation).
- 2026-12-01 — M11 moderation: one report hides a post or reply at once
  (`under_review`); max 5 reports per user per day; own items cannot be
  reported. Admin API for Umayya's M10 screen: `GET /api/v1/admin/community/reports`,
  `POST /api/v1/admin/community/{posts|replies}/{id}/hide|restore` (hide →
  `removed`). Status changes go only through `app.report_content()` /
  `app.moderate()` (security definer, role checked inside); students can update
  only the `text` column of their own published posts. Counselors use the
  community only once verified (stub says no until M9).
- 2026-12-01 — Pinned `permission_handler` to 12.0.1 (→ `permission_handler_android`
  13.0.1, compileSdk 35). 13.x pulls android 14.x, which needs compileSdk 37;
  our Android Gradle plugin 9.1 supports up to 36 and C: has no space for SDK 37.
  Upgrade only together with AGP.
- 2026-12-01 — **Take the check-in again (M1).** After "Done for today" the
  student may take it again: `POST /api/v1/checkins/today/again` creates a new
  attempt (`assessments.attempt` 1, 2, …) with a NEW set of 10 from all 60 (same
  picking rules; ≤3 repeats from the previous attempt). At most one unfinished
  attempt per day. All attempts are saved. **The latest submitted attempt of a
  day is the one used for the day's result and for trends** (view
  `app.daily_checkins`, `questionnaire.service.latest_for_day()`) — Umayya: use
  this in combine (M3) and baseline / trends (M4). The diary stays one per day.
  `GET /api/v1/checkins/history` lists every finished attempt ("My past check-ins").
- 2026-12-01 — **Question rotation (M1, §11.1 extension).** Pure random picking
  showed all 60 questions within 30 check-ins only ~75% of the time (simulation,
  2,000 students). Now every random choice is made first among the questions
  the student has not seen in the current cycle (a cycle ends once all 60 were
  seen). All §11.1 rules stay: 1 per area + 4 extra, ≤3 repeats, shuffled.
  Result: all 60 within at most 7 check-ins (2,000-student simulation and the
  e2e run). **Needs the supervisor's OK** as a change to the picking rule.
- 2026-12-01 — M5: the saved explanation also stores `final_score_exact` (the
  unrounded S). `final_score` stays rounded to 2 decimals for display; with the
  exact S the saved φ values prove Σφ = S − reference exactly (rule 19).
- 2026-12-01 — `scripts/e2e_check.py`: repeatable end-to-end check of M1, M2, M5
  against the dev backend + local dev database (new test student each run).
  `scripts/dev_db.ps1` now applies new migrations on start (tracked in
  `public.dev_migrations`) instead of needing -Reset.
- 2026-12-06 — **Diary text normaliser and new topics (M2).** Before the ML
  model, the topics and (in addition to the raw text) the safety check, the
  diary goes through `backend/app/ai/normalise.py`: short forms / chat spelling
  / common misspellings → one spelling, from three editable word lists
  (`backend/app/ai/wordlists/en.txt`, `ur_latn.txt`, `ur.txt`). The text is still
  saved exactly as written. Why: "accessive work … children care" gave "No clear
  topic found"; chat spelling also lowered the model (0.815 vs 0.868 macro-F1 on
  the chat-spelled own test set, `ml/MODEL_CARD.md`). Topics are now: studies,
  assignments, work, family, caregiving, relationships, money, health, sleep,
  future, loneliness, and "other" (shown as "General stress"); keywords in EN /
  Urdu / Roman Urdu first, then multilingual embedding similarity as a second
  step. Old entries keep their old codes (exams, friends) and still show.
- 2026-12-06 — **Community (M11) hidden for now.** Feature flag
  `FEATURE_COMMUNITY` (default false) in the backend (`.env`: no community or
  admin-community routes) and in the app (`--dart-define FEATURE_COMMUNITY=true`
  to show it: home button and routes). Code, tests and tables stay; its tests
  turn the flag on. Why: focus on M1, M2, M5 and M7 for the demo.
- 2026-12-06 — **Chatbot (M7) completed.** The reply follows the language and
  script of the student's message (Urdu script / Roman Urdu / English, plain
  keyword rules in `backend/app/ai/language.py`; the app language is only the
  fallback). The system prompt now covers student life in general (studies,
  exams, time management, healthy habits, relationships, career, general
  questions) with the same limits (no diagnosis, no medicine, politely decline
  harmful or clearly unrelated requests). Memory: the last 12 messages of the
  chat (`CHAT_HISTORY_MESSAGES`). Voice message: `POST /api/v1/chat/voice`
  (Whisper, same checks as the diary; nothing goes to the AI until the student
  sends the edited text, which gets the safety check first). Read-aloud uses
  the PHONE's text-to-speech (`flutter_tts`), so reply text does not leave the
  phone for it; an Urdu voice exists only if the phone has one installed.
- 2026-12-06 — **Integration decisions (final, Rehan + Umayya).**
  - Owners: Rehan = M1, M2, M5, M7 (chatbot stays, real provider configured
    later), M11 (hidden), M12, and the scoring (`combine`, levels). Umayya = M3
    habits, M6 content library + breathing + suggestions, M9 booking +
    counsellor dashboard, M10 admin. **M8 planner is not in scope now.**
    **M4 = only her 7-day / 30-day trend chart.**
  - **One Flutter app in `app/`** for student + counsellor. Her screens move in
    and keep their design. Her 4-question assessment, word-list diary and
    in-app scoring are retired (M1, M2 and backend scoring replace them).
  - **Admin portal = Flutter Web** (`app/lib/main_admin.dart`), rebuilt using her
    React portal as the design and feature reference. The React code stays in
    `legacy/umayya-web-admin/` only until the Flutter admin is done.
  - **Scoring:** S = 0.5·Q + 0.3·D + 0.2·H (SRDS / master plan §11.4, re-balanced
    over present parts), Low < 35, Moderate < 67.5, High ≥ 67.5. **Her
    sleep / screen / steps sub-score curves are used inside H** (replacing the
    §11.3 curves); goes into `app/scoring/constants.py` with tests.
  - **Database:** Supabase; all data through FastAPI; Supabase only for login.
    Admin counts hide groups smaller than **5**.
  - Why: one code base and one stack (CLAUDE.md §3), the backend as the only
    door to the data (rules 9, 12), and scoring in pure tested Python (rules 5, 18).
- 2026-12-06 — Umayya's root Flutter app → `legacy/umayya-flutter/`, her React
  admin → `legacy/umayya-web-admin/` (`git mv`, history kept). The Supabase
  project URL and publishable key that were written into her code are removed;
  config comes only from env files / `--dart-define`.
- 2026-12-06 — **Phase 3 backend.** `POST /api/v1/checkins/{id}/result` (results
  module) replaces the DEV `result-preview` stub: Q + D + H → `combine()` → level →
  SHAP, saved in one transaction. H = average of the habit sub-scores entered
  (her curves, `constants.py`, version `habits-uw-v1`). New routes for habits,
  7/30-day trends, content, counselor booking + consents + notes, notifications
  and admin counts (counts only). M4 baseline / weekly summary and M8 stay out of scope.
- 2026-12-07 — **Phase 4: Umayya's student screens moved into `app/`.** Feature
  folders onboarding, auth, home (tab shell), habits, result, trends, content
  (+ breathing), appointments (student side), profile. Every screen talks to
  FastAPI through dio + Riverpod; Supabase only logs in; the role comes from
  `GET /api/v1/me` and a student account cannot enter the counselor portal (or
  the other way round). `material_ui` is gone (Flutter's own material). One
  `AppColors` with her palette (her names kept as aliases). All text in the
  three .arb files; the Urdu and Roman Urdu texts are **drafts** to be checked.
  The daily flow is questions → diary → habits → result (`AppPaths.afterQuestions`);
  habits are saved before the result is made, because the result is made once.
  Why: one app, one stack (CLAUDE.md §3), rules 5 and 9.
- 2026-12-07 — Added `flutter_svg` (her logo and illustrations are SVG) and
  `url_launcher` (content links, meeting links; https only). Both are
  flutter.dev / dart.dev packages already used in her app.
- 2026-12-07 — The app never applies the level cut-offs: the gauge colour and
  the "Talk to a counselor" card follow the level the backend gave (her gauge
  coloured by score bands; removed). Content ratings use the backend's 1–10
  scale (her screens used 1–5). Booking times: every 30 min, 9:00–16:30, the
  next 7 days, at least 30 min ahead (backend checks again). A paid session is
  booked as `unpaid`; the payment step is M12 (not built yet), the app says so.
- 2026-12-07 — App wording uses **"counselor"** (as the SRDS and the existing
  strings); her screens said "Counsellor". Still an open point to confirm.
- 2026-12-07 — Sign-up creates only the Supabase Auth user (with `full_name` in
  its metadata, never a role). The backend has **no step yet that creates the
  `app.users` row** for a new sign-up, so `/me` answers `profile_not_found`
  and the app says "Your account is not set up yet". To settle with Umayya's
  schema work (trigger or admin step).

- 2026-12-07 — **Dev login provider replaces the automatic fake login.** The app
  always starts with splash → intro (3 pages, first time only) → auth screen
  (Create account / Sign in) → role check (`/me`) → Home or counselor home.
  Until Supabase is connected, `AUTH_PROVIDER=dev` makes the app log in through
  the backend's `/api/v1/dev-auth/signup|login|test-student`, mounted ONLY with
  `APP_ENV=dev` + a localhost `DEV_ADMIN_DATABASE_URL` + a local
  `SUPABASE_JWT_SECRET`. Accounts: `app.users` row (role always `student`) +
  bcrypt hash and department in a dev-only schema `dev_auth`, created on first
  use by the dev router — NOT a Supabase migration, so it never reaches the real
  project. The token has the Supabase shape (HS256, aud `authenticated`, 30
  days), so all other routes work unchanged. Sign-up needs a university email
  (`.edu.pk` / `.edu`), department, password 8–72 bytes and the consent tick.
  The dev login tells "wrong password" and "unknown email" apart (dev only; a
  real provider should not). Session kept in `flutter_secure_storage`; logout
  deletes it. All login code goes through ONE `AuthService` interface
  (`DevAuthService` / `SupabaseAuthService`). "Continue as test student" shows
  only with the dev login in a non-release build. `DEV_FAKE_LOGIN` and
  `DEV_STUDENT_TOKEN` are gone; `dev_token.py` now only prints a token for curl.
  Department is stored only in the dev table for now: the real profile column
  belongs to Umayya's accounts schema.
- 2026-12-07 — **Phase 5: counselor portal in the same app** (Umayya's
  `counsellor_dashboard.dart`, feature folder `counselor/`). After login a
  counselor gets tabs Home · Sessions · Students · Notes · Profile; a counselor
  whose `counselor_profiles.verified` is false (or who has no card) sees only
  "waiting for approval" (rule 11), and the backend refuses the portal routes
  anyway. Students tab = students whose sharing consent for this counselor is
  active; the detail shows **only the level and final score per day** (latest
  attempt of the day, rule 21b) — the app drops the part scores it receives,
  and diary / chat are never sent to a counselor. Notes use the Phase 3 routes
  (author-only by RLS, rule 15; only for a student with a confirmed or
  completed session). Accept takes an optional https meeting link. "Mark
  completed" shows for confirmed sessions that are over. Requests whose time
  has passed are hidden. Notification texts read differently for the
  counselor (a "booked" notification = a new request).
  **Counselor sign-up** (name, email, qualification / title, fee, password,
  consent tick) goes through the same `AuthService`: dev provider →
  `POST /api/v1/dev-auth/signup-counselor`, which creates the `app.users` row
  with role counselor and a `counselor_profiles` row with `verified = false`;
  the role comes from the route, never from a field the phone sends. Counselors
  need not have a university email. With Supabase login this is **not
  available yet** (the phone may not set its own role; needs a backend or
  admin step) — the screen says so. Two dev counselors (one verified, one
  waiting, password `counselor-dev-1`) are seeded by `dev_db.ps1` →
  `scripts/seed_dev_accounts.py` (localhost only).
- 2026-12-07 — **Phase 6: admin portal rebuilt in Flutter Web** (M10,
  `app/lib/main_admin.dart` + feature folder `admin/`; her React portal in
  `legacy/umayya-web-admin` is the design reference: dark green side menu,
  coloured number cards, donut + bars). English UI only (staff tool). Same
  `AuthService` login as the app (dev now, Supabase later; shared setup moved
  to `core/auth/login_service.dart`), then `GET /api/v1/me`: **only role
  admin gets in**; a student or counselor is signed out again at once with
  "admins only" (the backend refuses them on every `/admin` route anyway).
  The portal calls only `/api/v1/admin/*` (plus `/me`); a test checks it.
  Pages: dashboard (account totals, stress level totals donut = latest level
  per student in 7 / 30 / 90 days, daily active students, content use),
  accounts (approve / remove approval for counselors — **replaces the manual
  SQL approval** — and deactivate / reactivate anyone; own account refused
  with 409), content (add / edit with EN / UR / Roman Urdu fields, soft delete
  = hide, publish again, thumbnail), appointments (counts per status + time,
  counselor, type, status — no student name, no notes), reported posts (open /
  closed, hide / restore; kept while the community is hidden), activity log.
  Every count under 5 shows "Hidden (<5)" (rule 14). Buttons in the admin
  theme are sized to their label (the phone theme makes them full width).
  **Thumbnails** are stored in the database (`app.content_thumbnails`, bytea,
  at most 1 MB, PNG / JPEG / WebP) and served only through FastAPI
  (`/api/v1/admin/content/{id}/thumbnail`) — no public storage bucket, one
  door (rule 9). The type is read from the file's first bytes, not from the
  browser's claim; anything else is refused (415). New package `file_picker`
  (the browser's file chooser). New route `GET /api/v1/admin/appointment-counts`.
  **Dev seed:** `seed_dev_accounts.py` now also makes the dev admin
  (`admin@dev.mindease.edu` / `admin-dev-1`) and 18 **made-up** demo students
  (`student01..18@demo.mindease.edu` / `student-dev-1`) with 14 days of
  check-ins (6 low, 7 moderate, 5 high latest), favourites, ratings, 10
  appointments with the verified dev counselor and one reported post + reply,
  so the dashboard is not all hidden. Localhost only, safe to run again.
  CORS default now also allows `http://localhost:5555` (the admin in Chrome).
- 2026-12-07 — **Sign-up rules, the same in the app and the backend.** Email:
  trimmed, saved in lower case, format `name@domain.tld`; the
  university-email rule is dropped so normal emails (gmail) work for the demo
  (`core/credentials.py`, `core/validation/credentials.dart`). Password: at
  least 8 characters with a capital, a small letter, a number and a special
  character (and at most 72 bytes, the bcrypt limit). A live bar shows Weak /
  Medium / Strong and the missing rules in EN / UR / Roman Urdu; a weak
  password blocks sign-up in the app and is refused by the backend (422
  `weak_password`; a bad email → 422 `invalid_email`). Admin login checks the
  email format the same way. Dev passwords changed to pass the rules:
  `Admin-dev-1`, `Counselor-dev-1`, `Student-dev-1` (the seed resets them).
- 2026-12-07 — **Smallest group size is a setting.** The real rule stays
  "hide groups smaller than 5" (rule 14). `ADMIN_MIN_GROUP_SIZE` in `.env`,
  default 5; the backend refuses a value below 5 unless `APP_ENV` is `dev`
  (or `test`), and never below 1. Each admin request sets
  `app.min_group_size` for its transaction and `app.suppress_small()` reads
  it. `dev_db.ps1` sets it to **1 in dev only**, because the demo seed has
  only 5 made-up students; the dashboard then shows "Demo mode — small groups
  shown". Tests always run with 5.
- 2026-12-07 — **Smaller demo seed (seed version 2):** 1 admin, 2 counselors
  (1 waiting), 5 made-up students ("… (demo)", `student1..5@demo.mindease.edu`)
  with 4 weeks of check-ins in different shapes (exam bump, calming down,
  steady, up and down, high), 4 appointments (completed, confirmed, pending,
  cancelled), 8 activity log lines, favourites, ratings and views. The old 18
  demo students are removed when the version changes. Localhost only.
- 2026-12-07 — **Admin dashboard numbers:** new `GET /api/v1/admin/overview`
  (`app.admin_overview()`: totals plus this week vs last week for the trend
  arrows) and **content views** (`app.content_views`, one row per student,
  item and day, written when a student opens an item; the admin sees only
  counts). Content stats now include views and the average stress rating
  before → after (only with enough ratings). Still counts only.
- 2026-12-07 — **Admin design tokens:** every admin colour, shadow and radius
  comes from `core/theme/admin_tokens.dart` (`AdminTokens`, a
  `ThemeExtension`, built from the green-and-cream palette). A dark theme
  later = one more token set; **dark mode is not built now.** Layout: side
  menu with icons (full ≥ 1200 px, icons only 900–1200, drawer below), top
  bar with title, search (accounts and content) and the profile menu (logout).
- 2026-12-07 — **Calming content library (22 items):** breathing / relaxation
  exercises in our own words, guided meditations (Headspace), nature sounds
  (BBC Earth), Quran recitation (Mishary Alafasy, official channel), soothing
  music, and short articles linking to NHS / WHO pages. Only official,
  free-to-view links; every link is listed in `docs/CONTENT-SOURCES.md`, to be
  checked by Rehan before the demo. Urdu / Roman Urdu texts are drafts.
  Thumbnails are our own pictures drawn by `scripts/content_thumbnails.py`
  (no copied images); an uploaded picture is never replaced.
- 2026-12-07 — **Admin portal tidy-up.** KPI cards show only the icon, the
  number and its label (no trend lines). Content engagement: top 5 items,
  Views and Favourites as rounded horizontal bars with their numbers, and a
  column "Stress before → after use (out of 10)" (the ratings are 1–10) with
  "x points lower" or "Not enough ratings yet". Activity log: the latest 10,
  "Show more" asks for 10 more; the "On" column names the exact item
  (`target_name` from the backend: a counselor's / admin's name, a student's
  **masked** email like `s***@demo.mindease.edu`, the content title or the
  appointment time). Content preview: videos and Quran recitation play inside
  the portal through a YouTube iframe on `youtube-nocookie.com` (web only,
  `core/widgets/embed/`, needs the `web` package; on the phone and in tests a
  placeholder), articles and exercises show their text, plus "Open link".
  All seeded links were checked again: none broken.
- 2026-12-07 — **Dashboard polish.** "Content engagement" becomes **"Most
  helpful content"** (top 5): type icon, title, "Opened N times · N
  favourites", one thin bar for how often it is opened, and ONE plain badge
  "x% calmer after use" = (before − after) ÷ before of the students' own 1–10
  stress rating, rounded (green when it dropped; grey "Not enough ratings yet"
  under the privacy limit). Recent activity on the dashboard: latest 5 +
  "View all". Look: one warm accent added to the tokens, **gold `#D9A441`**
  with a light tint, used only for highlights (active menu marker, KPI icon
  circles, the demo chip, the selected chart toggle, chart points); a soft
  green gradient band behind each page header; cards with a subtle shadow and
  a 1 px light border; 24 px spacing everywhere. No other colours added.
- 2026-12-07 — **Phase 7: the real Supabase project is connected** (project
  "Mindease", region South Asia / Mumbai, Rehan's own account). All 18
  migrations pushed with `supabase db push`; schema `app` is not exposed by the
  Data API; `mindease_api` logs in through the **session pooler** (IPv4; the
  free direct connection is IPv6 only) and can do nothing without
  `SET LOCAL ROLE authenticated` (checked). 60 questions, 5 answer options and
  22 content items (with our thumbnails) seeded. Tokens are ES256, checked
  with the project's JWKS (no JWT secret). Email confirmation is OFF for the
  demo (the free email service only sends to the project's team).
  **Settings files:** the dev `backend/.env` stays as it is (dev-auth, local
  DB); the Supabase settings live in `backend/.env.supabase`, read only when
  the backend starts with `MINDEASE_ENV_FILE=.env.supabase`
  (`app/core/config.py`). App: `env/prod.json` and `env/admin.prod.json`
  (`AUTH_PROVIDER=supabase`). All git-ignored; examples are in git.
- 2026-12-07 — **Sign-up bootstrap = a database trigger** (settles the open
  point above). `app.handle_new_auth_user()` on `auth.users` makes the
  `app.users` row in the same transaction as the auth user: a **student**, or
  for the counselor form (`account_type = counselor` in the sign-up metadata) a
  counselor with an **unverified** card (title, fee). Nothing the phone sends
  can make an admin or a verified counselor; the admin is made by
  `scripts/create_test_accounts.py` / by hand. Department stays in the auth
  user's metadata (no profile column yet). Counselor sign-up now works with
  Supabase too.
- 2026-12-07 — **Password reset by email link**, because the free plan cannot
  edit the email template (no 6-digit code). Default email → link →
  phone deep link `pk.edu.cuiwah.mindease://reset-password` (Android intent
  filter; Flutter's own deep linking is off so the link goes to
  supabase_flutter, not to go_router) or the admin web page → "Set a new
  password" (same password rules), then the usual role check. While in this
  state the router shows nothing else. Limit: the free email service sends
  only to the project team's addresses, so reset works for the owner's email
  until custom SMTP is set up.
- 2026-12-07 — **Logout** ends the Supabase session (refresh token dead,
  checked). An access token already handed out stays valid until it expires
  (Supabase default 1 hour) — JWTs are not checked against a session list.
  Accepted for now; shorten the JWT expiry in Supabase if needed.
- 2026-12-07 — **ML models load one after another.** Start-up used three
  worker threads (diary model, Whisper, topic embedder); two imported `torch`
  at the same time and start-up failed with "partially initialized module
  'torch' has no attribute 'Tensor' (circular import)". Now every loader takes
  one shared lock (`app/ml/loading.py`, `LOAD_LOCK`) and start-up runs
  `warm_up_all()` in ONE thread: Whisper first, then the diary model, then the
  embedder (Whisper's large buffer failed to allocate after torch on a laptop
  with ~2 GB free RAM). Each backend process with all models takes about
  1.5 GB, so do not run more than two at once on the 16 GB laptop.
- 2026-12-07 — **Demo data in the real Supabase project** (Rehan agreed before
  it was run). `scripts/seed_supabase_demo.py` adds 20 made-up students
  "… (demo)" (`demo01..20@demo.mindease.edu`, `raw_app_meta_data.mindease_demo
  = true`, **no password**, so nobody can log in with them) with 30 days of
  check-ins scored by the real rules (no diary → weights over Q and H; latest
  level 7 low / 7 moderate / 6 high), habits, content views / favourites /
  ratings and 6 appointments + 3 consents with counselor1. Reason: the real
  rule hides groups under 5 (rule 14), and 5 test students left the dashboard
  empty. The rule itself is unchanged (`ADMIN_MIN_GROUP_SIZE=5`). Their
  `scoring_version` starts with `demo-seed/`. Without `--yes` it only prints
  the plan; `--remove --yes` deletes every demo student (rows cascade). Remove
  it before real volunteers use the project, and say in the viva that the
  dashboard numbers are made up.
- 2026-12-07 — **Phase 8 check = `scripts/e2e_supabase_check.py`**: the whole
  demo by API against the real project (student, counselor, admin, security),
  with a throwaway student, counselor and content item that are deleted at the
  end. It refuses to run against the dev backend. First run: 45 PASS, 0 FAIL.
- 2026-12-09 — Sign-up checks every field in three places with the SAME
  rules: the app (`credentials.dart`), the backend (`credentials.py`, dev-auth
  and `PATCH /api/v1/me/profile`) and the Supabase sign-up trigger (migration
  0019). Supabase sign-up never passes through FastAPI, so the trigger is the
  server-side wall: a student sign-up with a bad name, age or department is
  refused (Supabase answers "Database error saving new user", the app says
  "Some details are not right"). A test keeps the three copies in step.
  Supabase dashboard "Add user" now fails for students (no metadata): make
  accounts with `scripts/create_test_accounts.py`. — Supervisor's request;
  never trust the app.
- 2026-12-09 — Name = letters (English / Latin and Urdu script with vowel
  marks) and single spaces, 2–50 characters, trimmed; no digits (also no
  ۰–۹), dots, hyphens or symbols. Age = dropdown 15–30 (`ageMin` / `ageMax`,
  `AGE_MIN` / `AGE_MAX`; the DB CHECK is 15–30, so making the app stricter
  needs no migration, widening does). Department = one of 10 codes
  (`cs, se, ece, me, ce, ms, math, phy, hum, other`), shown translated.
  `app.users.age` / `department` are nullable: older accounts and counselors
  have none; the app asks a student once ("Complete your profile", Skip
  remembered per account on the phone).
- 2026-12-09 — Email confirmation: the link opens the phone app
  (`pk.edu.cuiwah.mindease://confirm-email`); opened on a laptop the email is
  still confirmed (Supabase confirms before redirecting) and the admin web
  shows "Email confirmed, now sign in on the app" when it receives the link.
  After "Set a new password" the user is signed out and signs in with the new
  password (app and admin). Resend waits 60 s. Steps: `docs/EMAIL-SETUP.md`.
- 2026-12-09 — The Supabase test scripts confirm only their OWN throwaway
  accounts (and the `@mindease-test.com` test accounts) through the postgres
  connection, so they still pass with "Confirm email" on. Test names have
  no digits now ("Test Student One").
- 2026-12-09 — The admin's "today" is the Karachi day (migration 0020).
  Check-ins are saved under the Asia/Karachi date, but the admin counts used
  `current_date` (UTC on Supabase), so between 00:00 and 05:00 Karachi time
  "Active today" counted yesterday. `app.local_today()` now drives the admin
  overview, level totals, active students, the daily chart and the default
  day of a content view; the seeds use it too. Tests fake the clock with
  `set local app.fake_now = '…'` (the API never sets it).
- 2026-12-10 — Real data only in the Supabase project: the 50 "(demo)"
  students, student1–5@mindease-test.com and the gmil.com typo account were
  deleted (`scripts/cleanup_made_up.py`, approved by Rehan). Test admin and
  counselor1 / counselor2 stay until the real admin (mindease.cuiwah@gmail.com)
  works. `ADMIN_MIN_GROUP_SIZE` stays 5; hidden numbers say "Hidden (fewer
  than 5)" with a tooltip.
- 2026-12-10 — Audit log (migration 0021, `app.account_events`): students
  are named ONLY for account events (sign-up, email confirmed, login, logout,
  password, profile fields changed — names of fields, never values —,
  disabled / enabled, counsellor approved / rejected). Check-ins, answers,
  results, diaries, chats, content use, notes and IP addresses never appear.
  Failed logins are not listed (Supabase keeps them in its own logs only).
  Events come from our own triggers because the Supabase auth audit table is
  empty on this project.
- 2026-12-10 — No service role key anywhere. "Add user" shares the sign-up
  link instead of inviting; the admin's "Reset password" calls Supabase's
  public recover endpoint with the publishable key. Reject of a waiting
  counsellor = disable (can be undone, logged). Role change student ↔
  counsellor only while the account has no check-ins or appointments.
- 2026-12-10 — Disable really blocks: the Supabase user is banned and its
  sessions deleted, and the backend checks the token's `session_id` on every
  request, so a disabled account or "Sign out everywhere" stops working at
  once (not only when the token expires).
- 2026-12-10 — Admin pages refresh by themselves every 30 s (dashboard,
  users, audit log) and have a Refresh button; filters and page stay.
- 2026-12-10 — Privacy limit 5 → 3: `ADMIN_MIN_GROUP_SIZE=3` is now the
  lowest value allowed outside dev (`PRIVACY_FLOOR` in `config.py`); every
  "fewer than N" text and tooltip reads the setting. Reason: a class-sized
  pilot rarely has 5 students in one group on one day, so the dashboard
  stayed empty; 3 still never shows one student's level. The students' own
  "helped others" badge on content keeps its fixed 5.
- 2026-12-10 — Admin periods are 3 · 7 · 14 · 30 days (default 7). The audit
  filter lists only the main actions; every event is still recorded and
  shows under "All actions".
- 2026-12-10 — Sample students (`scripts/seed_sample_students.py`): four
  plus-address students of the project Gmail, marked
  `raw_app_meta_data.mindease_sample = true`, with 14 days of data scored by
  the real rules, so the dashboard can be shown with real-looking numbers.
  Removed with `--remove --yes` before real volunteers.
- 2026-12-12 — Diary model guards (robustness; `app/ml/text_guard.py`,
  ml/MODEL_CARD.md "Limits"). Fewer than 3 real words, or a short text
  (< 8 real words) with stress probability 0.40–0.60 → D is not used (weights
  re-balanced over Q and H, like a skipped diary; the app says "Your diary was
  too short to use in the score" in 3 languages) and written answers get no
  suggestion. All stress words negated ("not stressed", "tension nahi hai",
  "پریشانی نہیں") → p capped at 0.30; an un-negated stress word → p at least
  0.62. Why: the TF-IDF model gave numbers for "ok" / "123" / emoji and read
  negation as stress. The level still comes only from the scoring rules (rule
  5). Fixed set: `app/ml/robustness.py`, table: `scripts/robustness_check.py`.
- 2026-12-12 — Every logout is in the audit log under "Logged out" (time,
  name, email, role): app / portal sign out ("This device"), sign out
  everywhere ("Every device"), and — migration 0023 — a session ended because
  an admin disabled the account (a system "logout" row, reason
  account_disabled, only if a session was open). The "Logged out" filter
  shows all of them. The admin sidebar has a "Log out" button (asks first;
  icon + tooltip in the icon-only sidebar; also in the narrow-window drawer).
- 2026-12-12 — Diary mood (bug: "i am soo happy today … just do chill" showed
  "General stress"). `app/ml/text_guard.py` reads the mood with fixed word
  lists (English, Roman Urdu, Urdu, emoji) after the normaliser: stress cues
  (stress / negative words, "neend nahi", a negated good word) vs calm cues
  (good words, "maza aya", a negated stress word); a negation counts within 3
  words in the same clause. Calm → D <= 30, green chip "No stress noticed"
  plus good things only (good mood, rest, friends / family time, exercise,
  faith). No cues → ordinary day, D 35-55, grey chip, no topics (the model
  alone may still say stressed at p >= 0.70). Stressed → D >= 62, its topics,
  "General stress" ONLY here. Too short → no chip, D not used (now: under 5
  real words with no cue and p 0.40-0.60, or under 3 real words). Written
  answers follow the same p: calm 1-2, ordinary 2-3, stressed 4-5, too short
  none. "Why this result?" says a calm diary lowered the score and a stressed
  one raised it (3 languages). The model was NOT retrained: the rules reach
  the targets; retraining with more calm Roman Urdu sentences stays the next
  step (ml/MODEL_CARD.md). Fixed set: `app/ml/mood_cases.py` (156 + 34
  held-out), table: `scripts/mood_check.py`.
