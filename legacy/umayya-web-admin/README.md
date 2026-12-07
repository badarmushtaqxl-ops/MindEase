# MindEase Admin Web Portal

This folder contains **only the administrator web portal**. The Student and Counsellor applications are Flutter apps in `../MindEase-Flutter/`.

## Requirements
- Node.js 20+ and npm
- The MindEase Supabase project URL and publishable/anon key

## Configure
1. Copy `.env.example` to `.env`.
2. The `.env.example` already contains the connected MindEase project URL; keep it or replace it if you use a different project.
3. Set `VITE_SUPABASE_ANON_KEY` to the project's publishable/anon key.
4. Never put a Supabase `service_role` key in a browser app or commit a real `.env` file.

## Run locally (Windows PowerShell)
```powershell
npm ci
npm run dev
```

## Production build
```powershell
npm run build
```

## Admin access
- The portal is login-only. There is no public admin registration.
- The account must have an active `admin` role in `public.profiles`.
- Students and counsellors must sign in through the Flutter app.
- Admin dashboards use aggregate stress/activity RPCs; individual stress-result rows, habit logs, diaries, and confidential counsellor notes are not loaded into the portal.
- Account deactivation is supported; permanent account deletion is intentionally disabled to preserve linked records.

## Supabase database
The connected project already contains real records. The application uses the existing live tables including `profiles`, `stress_results`, `habit_logs`, `appointments`, `content_items`, `favorites`, `activity_ratings`, `counselor_notes`, `post_reports`, `notifications`, and `activity_logs`.

Read `database/migrations/README.md` for the applied migration history. **Do not rerun `database/mindease_setup.sql`**; it is an older template whose policy section is not appropriate for the populated live project.

## Security setting still required
In Supabase Dashboard, open Authentication → Settings → Password Security and enable leaked-password protection. The project security scan currently reports this setting as disabled.
