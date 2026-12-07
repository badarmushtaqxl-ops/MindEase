# MindEase

AI-based stress awareness and support app for university students — Final Year
Project, BS Computer Science, COMSATS University Islamabad, Wah Campus.
Supervisor: Ma'am Seema Islam. Team: Muhammad Rehan Khalid, Umayya Wahid.

MindEase gives general support and is not a medical diagnosis.

## What is where

| Folder | What |
|---|---|
| `app/` | **The one Flutter app**: `lib/main_mobile.dart` (student + counsellor, Android), `lib/main_admin.dart` (admin portal, Flutter Web) |
| `backend/` | FastAPI backend (Python 3.12): all data goes through it; scoring, SHAP, ML diary model, Whisper, chatbot adapter |
| `supabase/` | SQL migrations (tables in the private schema `app`, RLS), seed (the 60 questions), SQL tests |
| `ml/` | Training and comparison of the diary stress model (datasets are not in git) |
| `scripts/` | Local dev database, dev token, end-to-end check, question loader |
| `docs/` | `MASTER-PLAN.md` (full spec), `DECISIONS.md`, `INTEGRATION-REPORT.md`, SRDS, design pictures, screenshots |
| `legacy/umayya-flutter/` | Umayya's earlier Flutter app — **reference only**; its screens are being moved into `app/` |
| `legacy/umayya-web-admin/` | Umayya's earlier React admin portal — **design / feature reference** for the Flutter admin |

Rules for everyone working in this repo (people and AI tools): read `CLAUDE.md` first.

## Run it (Windows, from the repo root)

```powershell
# 1. Local dev database (Docker Desktop running)
powershell -ExecutionPolicy Bypass -File scripts\dev_db.ps1

# 2. Backend on :8000 (copy .env.example to backend\.env first)
cd backend; .venv\Scripts\uvicorn app.main:app --reload

# 3. App on an emulator or phone (copy app\env\dev.example.json to app\env\dev.json)
cd app; flutter run -t lib/main_mobile.dart --dart-define-from-file=env/dev.json
```

Supabase URL and keys come only from `backend/.env` and `app/env/*.json`
(both ignored by git). Never put a service-role key in the app or in git.

## Tests

```powershell
cd backend; .venv\Scripts\python -m pytest; .venv\Scripts\ruff check .
powershell -ExecutionPolicy Bypass -File scripts\test_db.ps1     # migrations + RLS on a throwaway Postgres
cd app; flutter analyze; flutter test
backend\.venv\Scripts\python scripts\e2e_check.py                # M1 + M2 + M5 against the dev backend
```
