# Features

| Folder | Module | Owner | Screens |
|---|---|---|---|
| `onboarding/` | shell | Umayya (ported) | splash, intro |
| `auth/` | accounts | Umayya (ported) | login, student sign-up, counselor sign-up (starts unverified), password reset (role from `GET /api/v1/me`) |
| `home/` | shell | Umayya (ported) | bottom tabs Home · Habits · Library · Care · Profile, Home tab, notification bell (student + counselor) |
| `checkin/` | M1 | Rehan | start, 10 questions, review, past check-ins |
| `diary/` | M2 | Rehan | diary (type or voice, ML score, topics, safety help) |
| `habits/` | M3 | Umayya (ported) | habit form (skip allowed), Habits tab, today's habit cards |
| `result/` | M3 level + M5 | both | combined result, parts and weights, "Why this result?", counselor link after High |
| `result_explain/` | M5 | Rehan | "Why this result?" card |
| `trends/` | M4 | Umayya (ported) | 7 / 30-day chart, latest level card |
| `content/` | M6 | Umayya (ported) | Library tab, item detail (favourite, before/after rating), suggestions, 4-7-8 breathing |
| `appointments/` | M9 (student side) | Umayya (ported) | Care tab, booking, sharing consent |
| `counselor/` | M9 (counselor side) | Umayya (ported) | portal tabs Home · Sessions · Students · Notes · Profile: accept / decline requests (meeting link), mark completed, fee badge, shared students' level by day only, private notes, waiting-for-approval screen |
| `admin/` | M10 | Umayya (rebuilt, web) | admin portal (`lib/main_admin.dart`): admin-only login, dashboard counts (groups < 5 hidden), accounts (approve counselors, deactivate), content manager + thumbnails, appointments monitor, reported posts, activity log |
| `profile/` | shell | Umayya (ported) | account, app language, sharing, past check-ins, log out |
| `chat/` | M7 | Rehan | chatbot |
| `community/` | M11 | Rehan | hidden (`FEATURE_COMMUNITY`) |

Each folder is one module's screens: `data/` (API calls + models),
`state/` (Riverpod providers), `ui/` (widgets and screens), and a
`<feature>_routes.dart` file with its GoRoutes.

**Rule:** a feature imports only `package:flutter`, packages from pubspec, its
own files and `lib/core/`. Never `lib/host/`, and never another feature's
inner files — only its public entry file `lib/features/<x>/<x>.dart` (e.g.
`habits/habits.dart` exports `TodayHabitsCard`). Screens open other features
by path (`lib/core/routing/app_paths.dart`), not by importing them.
`test/feature_boundary_test.dart` enforces this.

`lib/host/host_router.dart` puts every feature's routes into one GoRouter
(login redirect, role gate from `/me`, the tab shell). All data goes through
FastAPI (`ApiClient`); Supabase is used only to log in (rule 9).
