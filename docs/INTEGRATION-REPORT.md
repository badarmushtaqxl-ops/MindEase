# MindEase — Integration report (Phase 1)

Date: 2026-12-06 · Branch: `integration/v1` (made from `rehan/checkin`, not pushed)
Scope: read-only check of both branches. **No code was changed and nothing was merged.**
Chatbot (M7) is out of scope; community (M11) stays hidden (`FEATURE_COMMUNITY=false`).

---

## 1. Git situation

| | `origin/main` (Umayya) | `origin/rehan/checkin` (Rehan) |
|---|---|---|
| Common ancestor | `e19cb05` "Merge branch 'main' …" | same |
| Commits since | 3 (`a7a737c` Initial commit – MindEase Flutter App, `11e68c1` Merge GitHub changes, `249740f` Add MindEase Web Admin project) | 19 (skeleton → M1, M2, M5, voice, chat, community, polish) |
| Files changed | 125 files, +25,293 lines | `app/` 116, `backend/` 86, `docs/` 64, `supabase/` 18, `ml/` 11, `scripts/` 5, `CLAUDE.md`, `.env.example` |
| What | Flutter app at the repo **root** (`lib/`, `android/`, `web/`, `test/`, `pubspec.yaml`, `.metadata`, `setup_platforms.ps1`, `analysis_options.yaml`) + `MindEase-Web-Admin/` (React + TypeScript + Vite + Tailwind + Capacitor, **not Flutter**) | `app/` (Flutter), `backend/` (FastAPI), `supabase/` (migrations, RLS), `ml/`, `scripts/` |

**Dry-run merge** (`git merge --no-commit --no-ff origin/main` on `integration/v1`, then
`git merge --abort`): **0 textual conflicts** — the two sides touch different paths.
But "no conflict" is misleading:

1. **`.gitignore` and `README.md` on `main` contain committed conflict markers**
   (`<<<<<<< HEAD` … `>>>>>>> e19cb05`) from Umayya's merge commit `11e68c1`. Git merges
   them in silently. They must be cleaned by hand in Phase 2 (keep both halves:
   our secret / data ignores + her Flutter ignores).
2. The merge would put **two Flutter apps** in one repo: root `pubspec.yaml` (hers)
   and `app/pubspec.yaml` (ours). Both are package `mindease`. Running `flutter`
   at the root would build hers.
3. Her Android id is `com.example.mindease`; ours is `pk.edu.cuiwah.mindease`.

Nothing on `main` is a real secret (checked for service-role keys, Polar tokens,
JWTs, Google keys). The service-role key is only read from the environment in a
Supabase Edge Function. But see §2.4: the **Supabase project URL and publishable
key are hard-coded** as defaults in `lib/config/supabase_config.dart` and
`MindEase-Web-Admin/.env.example`. Publishable keys are meant to be public, so
this is not a leak, but it breaks our rule of passing config with `--dart-define`.

---

## 2. Umayya's work

### 2.1 Root Flutter app (student + counsellor)

Plain `StatefulWidget`s + one `AppState extends ChangeNotifier` (1,257 lines) +
`Navigator` (no go_router, no Riverpod, no localisation files). All screens read
and write **Supabase tables directly from the phone** (`supabase_flutter`), in the
`public` schema. No FastAPI calls. No dummy data in the Flutter app (only an icon
fallback when a thumbnail fails); data is **live** from her Supabase project.

| Screen (file) | Module | What it does | Data source |
|---|---|---|---|
| `onboarding_screens.dart` | shell | splash, loading, intro (matches docs/design) | SharedPreferences (intro seen) |
| `auth_screen.dart` | accounts | student sign-up, student / counsellor login, password reset; role checked from `profiles` | Supabase Auth + `profiles` |
| `student/student_dashboard.dart` | shell, M3, M4, M6, M9 | bottom nav: Home · Habits · Library · Care · Profile; 7d / 30d stress trend chart; habits cards; appointments; consent toggle | `stress_results`, `habit_logs`, `appointments`, `profiles` |
| `student/stress_assessment_screen.dart` | **M1 (duplicate)** | **4 fixed English questions** + "factors" chips | inserts `stress_results` (kind `questionnaire`) |
| `student/habit_entry_screen.dart` | M3 | sleep, screen time (h + min), steps, "how are you feeling" text; validation; skip = NULL | upsert `habit_logs`; combined score computed **in the app** and inserted into `stress_results` (kind `combined`) |
| `student/stress_result_screen.dart` | M3 | score, level, factor sub-scores, next actions | from `stress_results.sub_scores` |
| `student/diary_screen.dart` | **M2 (duplicate)** | private diary list, add / edit / delete | `diary_entries` |
| `student/content_library_screen.dart` (+ detail) | M6 | filter by type, favourites, rating before / after, "recommended for you" | `content_items`, `favorites`, `activity_ratings`, RPC `mindease_content_avg_improvement` |
| `student/breathing_screen.dart` | M6 | 4-7-8 breathing exercise with optional 1–5 rating | `activity_ratings` |
| `student/book_appointment_screen.dart` | M9 | pick counsellor, next 7 days, time, online / in-person, fee shown | `appointments`, `notifications`, `profiles` |
| `counsellor/counsellor_dashboard.dart` | M9 | requests (accept / reject), sessions, session notes, students who shared, fee badge | `appointments`, `counselor_notes`, `profiles`, `notifications` |
| `services/recommendation_service.dart` | M6 | rule-based next actions by level / factors | in-app rules |
| `config/scoring_config.dart` | M3 (+M2) | weights Q 0.40 · D 0.25 · sleep 0.15 · screen 0.10 · steps 0.10; levels 0–33 / 34–66 / 67–100; piecewise habit sub-scores; **diary score from a stress / calm word list** | in-app (Dart) |

Tests on `main`: 8 files (`auth_routing`, `appointment_flow`, `habit_stress_module`,
`content_library_module`, `diary_module`, `qa_edge_cases`, `scoring_config`, `widget`).
**Not run in this phase** (would need checking out her app).

**Not found anywhere on `main`:** a study / recovery planner (M8), personal baseline,
exam comparison or weekly summary (M4 beyond the trend chart), payments (M12), Urdu /
Roman Urdu UI text, the 60-question bank.

### 2.2 `MindEase-Web-Admin/` (M10)

React 19 + TypeScript + Vite + Tailwind, plus Capacitor (Android / push) packages.
Only `role = admin` can enter (`App.tsx`). Screens in `AdminDashboard.tsx` +
`ContentManager.tsx`: dashboard (stress distribution donut, daily active students,
content stats), accounts (approve counsellors, deactivate), content manager
(add / edit / soft-delete, thumbnail upload to Storage), appointments monitor,
reported posts, activity log.

Data: **live Supabase** via `@supabase/supabase-js` (`services/realDb.ts`), with a
`localStorage` cache (`services/storage.ts`) and seed content types
(`contentSeedData.ts`). Admin numbers come from **aggregate-only RPCs**
(`mindease_admin_stress_distribution`, `…_daily_active`, `…_active_students`,
`…_content_stats`) that hide groups smaller than 3 — this matches our rule 14
in spirit (our plan says groups smaller than **5**).

### 2.3 Her database (a live Supabase project already exists)

`MindEase-Web-Admin/database/migrations/` (000–008) are documented as **already
applied** to the live project `aphiulrzclnzqybrvgok`. Tables in `public`:
`profiles`, `stress_results`, `habit_logs`, `appointments`, `content_items`,
`favorites`, `activity_ratings`, `counselor_notes`, `post_reports`, `notifications`,
`activity_logs`, `diary_entries` (+ legacy `stress_assessments`, `reported_posts`,
`daily_habits`, `session_notes`, `device_tokens`). RLS, consent checks, an
"inactive until approved" rule for counsellors and aggregate RPCs are in place.
These migrations are **not** in `supabase/migrations/`, so the repo cannot rebuild
her database.

**This contradicts CLAUDE.md ("the shared Supabase project is not created yet")
and rule 9** (the app uses Supabase only for login; tables in a private schema
`app`; all data through FastAPI).

### 2.4 Risks found in her code

| Risk | Where | Why it matters |
|---|---|---|
| `material_ui: ^0.0.1` (a pub.dev package) is imported **instead of** `package:flutter/material.dart` in every screen | `pubspec.yaml`, `lib/**` | unknown third-party package at v0.0.1 sitting in the place of the SDK — a supply-chain risk. Replace with `package:flutter/material.dart` |
| Scoring done in the app | `scoring_config.dart`, `habit_entry_screen.dart` | breaks rules 5 and 18 (level only from backend rules; pure tested Python). Weights and cut-offs differ from MASTER-PLAN §11.3–11.4 (0.5 / 0.3 / 0.2, Low < 35, High ≥ 67.5) |
| Diary scored by a word list | `scoring_config.dart` `diaryStressScore` | replaces Model A / SHAP (M2, M5); the word list includes "depressed" — fine as input, but the result is not explainable the way M5 requires |
| Direct table access from the phone and the browser | `app_state.dart`, `realDb.ts` | breaks rules 9, 12; any bug in RLS exposes data. Our design keeps tables in schema `app` behind FastAPI |
| Conflict markers committed | `.gitignore`, `README.md` on `main` | a broken `.gitignore` can let files like `.env` slip through |
| Supabase URL / key as code defaults | `supabase_config.dart` | config should come from `--dart-define` / `env/*.json` |
| Pushed straight to `main` | git history | CLAUDE.md §7 rule 1 (branches + review) |

---

## 3. Her app vs our `app/`

| Topic | Her root app | Our `app/` |
|---|---|---|
| Entry points | `lib/main.dart` (student + counsellor) | `lib/main_mobile.dart`, `lib/main_admin.dart` (placeholder) |
| State | one `ChangeNotifier` (`AppState`) | `flutter_riverpod` 3.5 (per-feature providers) |
| Routing | `Navigator` + role switch in `_RootRouter` | `go_router` 18 + `AppPaths` / feature route lists |
| Data | `supabase_flutter` direct to tables | `dio` → FastAPI; Supabase **login only** |
| Languages | English only | EN / Urdu (RTL) / Roman Urdu via gen-l10n, Nastaliq font |
| Theme | `AppColors` teal `#315F56`, cream `#FAF5EC`, many soft tints | `AppColors` green `#2F5D50`, cream `#F7F3EC` — nearly the same palette; Outfit font |
| Packages | `supabase_flutter ^2.5.6`, `fl_chart ^0.68.0`, `intl ^0.19.0`, `http`, `flutter_svg`, `url_launcher`, `shared_preferences`, `material_ui` | `supabase_flutter ^2.18.3`, `fl_chart ^1.3.2`, `intl ^0.20.3`, `dio`, `riverpod`, `go_router`, `google_fonts`, `record`, `permission_handler 12.0.1`, `flutter_tts`, `path_provider` |
| SDK constraint | `>=3.0.0 <4.0.0`, `flutter_lints ^4` | `^3.13.4`, `flutter_lints ^6` |
| Android id | `com.example.mindease` | `pk.edu.cuiwah.mindease` |
| Tests | 8 files, mostly logic + flows | 13 files, 169 tests incl. a layout test on 3 phone sizes × 3 languages |

**Overlapping screens**

| Screen | Hers | Ours | Keep |
|---|---|---|---|
| Splash / intro | yes (design-matching art) | no | **hers** |
| Login / sign-up / reset | yes, role check from `profiles` | simple login + DEV fake login | **hers** (UI), wired to Supabase Auth only, role from our `app.users` via `/api/v1/me` |
| Home | student dashboard with bottom nav | temporary home card | **hers** (as the shell), with our check-in / chat entries |
| Check-in questions | 4 English questions | 60-bank, 10 shuffled, 3 languages, written answers | **ours** (M1) |
| Diary | list + CRUD, word-list score | ML score, safety help, topics, voice, SHAP words | **ours** (M2); her list view can become "past entries" |
| Result | score + sub-scores + next actions | Q result + SHAP "Why this result?" | **merge**: her level card / gauge + our SHAP card, numbers from the backend result route |
| Habits | full form | none | **hers** (M3), saved through FastAPI |
| Theme | hers | ours | one `AppColors`; CLAUDE.md says her theme is the source of truth → map her colours onto our names |

---

## 4. Recommendation

### 4.1 One Flutter app for student + counsellor: `app/`

Use **`app/` as the single Flutter project** and move her screens into it as
feature folders. Reasons: it already follows the fixed stack (Riverpod,
go_router, gen-l10n in three languages, dio → FastAPI), has the feature-boundary
test, layout tests and the check-in / diary / result pipeline, and keeps
Supabase for login only (rule 9). Her root app would need all of that added.

How (Phase 3–4):

```
app/lib/features/
  onboarding/     ← onboarding_screens.dart, mindease_illustrations.dart
  auth/           ← auth_screen.dart (Supabase Auth only; role from /api/v1/me)
  home/           ← student_dashboard.dart split into tabs (shell + bottom nav)
  habits/         ← habit_entry_screen.dart (M3)  → POST /api/v1/habits/{date}
  result/         ← stress_result_screen.dart + stress_gauge.dart (M3) + our result_explain (M5)
  trends/         ← weekly_trend_chart.dart (M4)  → GET /api/v1/trends
  content/        ← content_library_screen.dart, breathing_screen.dart (M6) → /api/v1/content/*
  appointments/   ← book_appointment_screen.dart (M9 student side)
  counselor/      ← counsellor_dashboard.dart (M9 portal)
```

For each screen: keep the widget tree and look, replace `AppState` calls with a
small `XxxApi` (dio) + Riverpod provider, add strings to the three `.arb` files,
and replace `material_ui` with `flutter/material.dart`. Her root app is moved,
not deleted: `git mv` it to `legacy/umayya-flutter/` in the merge (history kept)
until every screen is ported, then removed in a reviewed PR.

### 4.2 Admin portal: two options

| | A. Keep `MindEase-Web-Admin` (React), switch its data to FastAPI | B. Rebuild as `app/lib/main_admin.dart` (Flutter Web) |
|---|---|---|
| Pros | already built and polished; Umayya knows it; aggregate RPC logic can be reused in SQL; fastest to demo | matches the **fixed stack** in CLAUDE.md §3 and SRDS; one code base, one theme, one API client, shared l10n; one language to explain in the viva |
| Cons | a second stack (React / TS / Vite / Tailwind / Capacitor) to maintain and explain; CLAUDE.md says "do not swap without both members agreeing"; today it writes `profiles` and `content_items` directly | ~1,800 lines of TSX to redo; time before the evaluation |
| Work | replace `realDb.ts` with `fetch` calls to `/api/v1/admin/*` (counts, accounts, content, reports, activity log), keep the UI; drop unused Capacitor / push parts | port dashboard + content + accounts screens to Flutter using the same `/api/v1/admin/*` routes |

**Recommendation: A for now** (keep React, change only its data layer to FastAPI admin
routes), **if both of you agree and the supervisor accepts React for the admin web**.
Write it in `docs/DECISIONS.md` and update CLAUDE.md §3. Either way the backend
work is the same (`/api/v1/admin/*` returning counts only), so B stays possible later.

### 4.3 One database

Two designs exist: her **live project** (public tables, phone talks to tables) and
ours (schema `app`, FastAPI only, migrations in `supabase/migrations/`, tested in
a throwaway Postgres). Recommendation:

1. Use **her existing Supabase project** as the shared project (do not create a
   second one), but apply **our** migrations to it (schema `app`, roles
   `mindease_api` / `mindease_system`).
2. Port her tables into new migrations in `supabase/migrations/` under `app`:
   `app.habit_logs`, `app.analysis_results`, `app.content_items`,
   `app.content_favourites`, `app.activity_ratings`, `app.appointments`,
   `app.counselor_notes`, `app.notifications`, `app.activity_log`, plus our
   `app.users` / consents. Reuse her RLS ideas (consent, counsellor approval,
   appointment state checks, small-group suppression).
3. **Do not drop or change her `public` tables** during the move. After the app
   and the admin read from FastAPI, revoke Data API access to them (a reviewed
   migration), and only later decide whether to delete them.
4. If her project holds **real student data**, it must not be copied around or
   used for testing (rule 24). If it is test data, no migration of rows is needed.

### 4.4 Backend work for Umayya's modules (FastAPI, `backend/app/`)

| Module | Tables (schema `app`) | Code | Routes |
|---|---|---|---|
| M3 Habits + level | `habit_logs` (student, date, sleep_h, screen_h, steps, source), `analysis_results` (assessment_id, Q, D, H, parts, weights_used, final_score, level, scoring_version) | `scoring/habits.py` (§11.3 sub-scores), `scoring/combine.py` `combine(q, d, h)` (§11.4, re-balancing, cut-offs from `constants.py`), `modules/habits/service.py` `habits_for_day()` (contract), `modules/results/service.py` | `PUT/GET /api/v1/habits/{date}`; **`POST /api/v1/checkins/{id}/result`** (contract): calls `questionnaire_result`, `diary_for_day`, `habits_for_day`, `combine`, `explain`; saves `analysis_results` + `result_explanations` in **one transaction**; uses `latest_for_day()` (rule 21b). Replaces the stub in `modules/dev/router.py` |
| M4 Baseline + trends | reads `analysis_results` | `scoring/baseline.py` (pure) | `GET /api/v1/trends?days=7|30`, `GET /api/v1/summary/week` |
| M6 Content | `content_items`, `content_favourites`, `activity_ratings`, own items | `modules/content/` | `GET /api/v1/content`, `/content/public` (already in the open-route list), favourites, ratings, recommendations by level / topics |
| M8 Planner | `study_plans`, `plan_items` | `modules/planner/` | `GET/POST /api/v1/planner` (normal vs light plan by level) |
| M9 Counselor | `counselor_profiles` (verified), `consents`, `appointments`, `counselor_notes`, `notifications` | `modules/counselor/`, consent check in `core/consent.py` | booking, accept / reject, notes (author only, rule 15), shared results only with active consent (rule 13) |
| M10 Admin | aggregate SQL functions `app.admin_*` (groups < 5 hidden) | `modules/admin/` | `GET /api/v1/admin/counts`, `/admin/active-students`, `/admin/level-totals`, accounts, content, reports, activity log — **counts only** (rule 14) |
| M12 Payments (Rehan) | `payments` | `modules/payments/` | Polar checkout + `/api/v1/payments/polar/webhook` |

The habits sub-score formulas and weights must be agreed: hers (piecewise,
0.40 / 0.25 / 0.15 / 0.10 / 0.10, 33 / 66) vs the master plan (0.5 / 0.3 / 0.2 over
Q / D / H, 35 / 67.5). Whatever is chosen goes into `app/scoring/constants.py`
and `docs/DECISIONS.md` and is unit-tested (rule 18).

---

## 5. Module status (M1–M12)

| Module | Owner | Status | Notes |
|---|---|---|---|
| M1 Questionnaire | Rehan | **Partly** (works end to end on the dev DB) | 60-bank, rotation, 3 languages, written answers; not on a phone with real login; pilot pending. Her 4-question screen is a duplicate to retire |
| M2 Diary + voice | Rehan | **Partly** | ML Model A, safety, topics, normaliser, Whisper; real Urdu clips + checked own set pending. Her word-list diary is a duplicate |
| M3 Habits + level | Umayya | **Partly / not connected** | UI + Supabase table + in-app scoring exist; no backend `habits_for_day`, `combine`, result route; weights differ from the plan |
| M4 Baseline + trends | Umayya | **Partly / not connected** | 7d / 30d trend chart only; no baseline, exams, weekly summary, no API |
| M5 XAI | Rehan | **Partly** | SHAP per area + diary words, 3 languages; waits for M3's real H and combine (dev stub today) |
| M6 Content | Umayya | **Partly / not connected** | library, favourites, ratings, breathing, rule-based suggestions on Supabase direct; no API |
| M7 Chatbot | Rehan | Partly (excluded from this task) | fake provider only |
| M8 Planner | Umayya | **Missing** | not found on `main` (CLAUDE.md says "already started" — maybe on her laptop?) |
| M9 Counselor + booking | Umayya | **Partly / not connected** | booking, requests, notes, consent toggle on Supabase direct; no API; no verified-counselor gate in FastAPI |
| M10 Admin | Umayya | **Partly / not connected** (React, not Flutter) | dashboard counts via aggregate RPCs, accounts, content, reports, activity log on her Supabase |
| M11 Community | Rehan | Partly, **hidden** | backend + app done; her admin reads `post_reports` in her DB, ours is `app.post_reports` |
| M12 Payments | Rehan | **Missing** | her screens show a fee only |

---

## 6. Plan for phases 2–8

| Phase | Goal | Steps | Risks |
|---|---|---|---|
| 2. Merge history | `main`'s work inside `integration/v1`, nothing lost | merge `origin/main` into `integration/v1`; fix the conflict markers in `.gitignore` (keep both halves) and `README.md`; `git mv` her root Flutter app to `legacy/umayya-flutter/` (or leave at root if she prefers — decide first); keep `MindEase-Web-Admin/` as is; run both test suites; push `integration/v1`; PR into `main` reviewed by Umayya | a broken `.gitignore` committing `.env` / `ml/data`; her app breaking after the move (paths); RAM during two Flutter builds — build one at a time |
| 3. One database design | her features in schema `app` | new migrations for habits, analysis results, content, appointments, notes, notifications, activity log, consents, admin functions; RLS tests in `supabase/tests`; run on the throwaway DB (`scripts/test_db.ps1`) | mismatching her live columns; forgetting rule 13 / 14 / 15 checks |
| 4. Backend for M3 / M4 / M6 / M9 / M10 | contract routes | `combine()` + `habits_for_day()` + `POST /checkins/{id}/result` first (unblocks M5 and the demo flow), then trends, content, booking, admin counts; replace the dev stub; tests for every route + the no-open-doors test | weights not agreed; one-transaction save (rule 20) |
| 5. Port her screens into `app/` | one student / counsellor app | onboarding → auth → home shell → habits → result → content → appointments → counsellor; each with an API client, Riverpod, 3-language strings, layout test; drop `material_ui` | scope creep; English-only strings; her `AppState` logic hidden in widgets |
| 6. Admin portal | M10 on FastAPI | option A or B (§4.2); counts only; privacy banner | stack decision; direct DB writes left behind |
| 7. Shared Supabase | real login | link her project (`supabase link`), apply our migrations with `supabase db push` (**ask before**), create roles, set backend `.env`, revoke Data API on old public tables later | applying to a project with data — take a backup first; real student data (rule 24) |
| 8. End-to-end + demo | "done" per rule 22 | full check-in on a phone (login → questions → diary → habits → result + SHAP → planner), counsellor booking, admin counts; e2e script extended; update CLAUDE.md §8 | emulator RAM; helpline numbers; weights still "starting values" |

---

## 7. Questions to answer before Phase 2

**For Umayya**
1. Is the data in the live Supabase project (`aphiulrzclnzqybrvgok`) test data, or
   are there real students / counsellors in it? Who owns the project (account)?
2. Where is the M8 planner (CLAUDE.md says "already started")? Not on `main`.
3. Why `material_ui: ^0.0.1` instead of `package:flutter/material.dart`? OK to replace?
4. Do your 8 Flutter tests and the web admin build pass on your machine today?
5. Are you OK with moving your screens into `app/` (Riverpod, go_router, FastAPI)
   and retiring the 4-question assessment and the word-list diary in favour of M1 / M2?

**For both of you (and the supervisor where marked)**
6. Admin portal: keep React (option A) or rebuild in Flutter Web (option B)?
   Changing the fixed stack needs both of you + a DECISIONS entry (supervisor if
   the SRDS says Flutter Web).
7. Scoring: her weights / cut-offs / habit curves, or MASTER-PLAN §11.3–11.4? (supervisor)
8. Database: use her existing project as the shared one with our schema `app`
   (recommended), or a new project?
9. Small-group suppression for admin counts: fewer than 3 (hers) or 5 (plan)?
10. Phase 2 layout: move her root app to `legacy/umayya-flutter/`, or keep it at
    the root until it is fully ported?
11. Who reviews and merges the `integration/v1` → `main` PR, and should `main`
    get branch protection so nobody pushes to it directly again?
