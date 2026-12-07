# MindEase app (Flutter)

Student + Counselor portals: `lib/main_mobile.dart` (Android).
Admin portal: `lib/main_admin.dart` (web, see "Admin portal" below).
Features live in `lib/features/<feature>/` and import only `lib/core/`
(see `lib/features/README.md`). UI text: `l10n/app_en.arb`, `app_ur.arb`,
`app_ur_Latn.arb` (Roman Urdu) → generated into `lib/core/l10n/`.

## Start flow
splash → intro (3 pages, Skip / Next, first time only) → auth screen
(Create account / Sign in) → role check (`GET /api/v1/me`) → Home (student)
or counselor home. The session is kept in secure storage across restarts;
log out returns to the auth screen. All login code goes through ONE
`AuthService` (`lib/core/auth/auth_service.dart`): `DevAuthService` now,
`SupabaseAuthService` later — the screens do not change.

## Run with the dev login (now, before Supabase)
`env/dev.json` has `"AUTH_PROVIDER": "dev"`. From the repo root, Docker
Desktop running:

    powershell -ExecutionPolicy Bypass -File scripts\dev_db.ps1
    cd backend; .\.venv\Scripts\Activate.ps1; pip install -r requirements.txt
    uvicorn app.main:app --reload --host 0.0.0.0 --port 8000

The backend opens `/api/v1/dev-auth/signup`, `/signup-counselor`, `/login` and `/test-student`
ONLY with `APP_ENV=dev`, a localhost `DEV_ADMIN_DATABASE_URL` and a local
`SUPABASE_JWT_SECRET` (what `dev_db.ps1` writes). Passwords are bcrypt hashes
in the dev-only schema `dev_auth` of the local database. Sign-up checks the
email (lower case, `name@domain.tld`; gmail is fine for the demo) and the
password (8+ characters with a capital, a small letter, a number and a special
character; a live Weak / Medium / Strong bar shows what is missing) — the same
rules in the app and in the backend. In debug builds the sign-in page has
a small "Continue as test student (dev)" button.

Two dev counselors (made by `dev_db.ps1`, or `scripts\seed_dev_accounts.py`),
password `Counselor-dev-1` for both:

| Email | State |
|---|---|
| `counselor.verified@dev.mindease.edu` | verified: full portal, students can book them |
| `counselor.pending@dev.mindease.edu` | not verified: "waiting for approval" screen |

A counselor made with "I am a counselor: create a counselor account" on the
auth screen is always NOT verified. Only the admin verifies (rule 11): in the
admin portal, Accounts → "Waiting for approval" → Approve.

The same seed makes the dev admin `admin@dev.mindease.edu` / `Admin-dev-1`
and 5 made-up demo students `student1..5@demo.mindease.edu` /
`Student-dev-1` with four weeks of check-ins, 4 appointments and 8 activity
log lines, so the dashboard charts have shapes. Because 5 students is a small
group, `dev_db.ps1` writes `ADMIN_MIN_GROUP_SIZE=1` into `backend/.env` (dev
only) and the dashboard shows "Demo mode — small groups shown".

    cd app
    flutter run -t lib/main_mobile.dart --dart-define-from-file=env/dev.json

## Admin portal (Chrome)
Only an admin account gets in (students and counselors are refused). The
backend must allow the origin `http://localhost:5555` (the default
`CORS_ORIGINS` does). Copy `env/admin.example.json` to `env/admin.json` and
set `API_BASE_URL` to your backend on this computer
(`http://localhost:<port>`, not 10.0.2.2), then:

    powershell -ExecutionPolicy Bypass -File scripts\dev_db.ps1   # dev DB + demo seed
    cd backend; .venv\Scripts\uvicorn app.main:app --reload --port 8001
    cd app
    flutter run -t lib/main_admin.dart -d chrome --web-port 5555 --dart-define-from-file=env/admin.json
    flutter build web -t lib/main_admin.dart --dart-define-from-file=env/admin.json   # → build/web

## Run with real login (Supabase, later)
Fill in the Supabase URL and publishable key in `env/dev.json` and remove
`AUTH_PROVIDER` (or set it to `supabase`).

`API_BASE_URL` in `env/dev.json` must match the backend port
(`http://10.0.2.2:<port>` on the emulator).
