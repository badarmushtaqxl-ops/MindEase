# MindEase app (Flutter)

Student + Counselor portals: `lib/main_mobile.dart` (Android).
Features live in `lib/features/<feature>/` and import only `lib/core/`
(see `lib/features/README.md`). UI text: `l10n/app_en.arb`, `app_ur.arb`,
`app_ur_Latn.arb` (Roman Urdu) → generated into `lib/core/l10n/`.

## Run with real login (Supabase)
Copy `env/dev.example.json` to `env/dev.json`, fill in the Supabase URL and
publishable key, keep `DEV_FAKE_LOGIN` false.

## Run before login is ready (DEV fake login, local database)
From the repo root, Docker Desktop running:

    powershell -ExecutionPolicy Bypass -File scripts\dev_db.ps1
    backend\.venv\Scripts\python scripts\dev_token.py
    cd backend; .\.venv\Scripts\Activate.ps1; uvicorn app.main:app --reload --host 0.0.0.0 --port 8000

`dev_token.py` writes `DEV_FAKE_LOGIN` and a 30-day token for the dev student
into `env/dev.json`. The backend checks it like a real login token. Fake login
is always off in release builds.

    cd app
    flutter run -t lib/main_mobile.dart --dart-define-from-file=env/dev.json

`API_BASE_URL` in `env/dev.json` must match the backend port
(`http://10.0.2.2:<port>` on the emulator).
