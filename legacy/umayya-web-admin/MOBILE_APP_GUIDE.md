# MindEase Flutter Mobile App Guide

The student and counsellor apps are in `../MindEase-Flutter/`. The Admin Portal remains the React web app in this folder.

## Configure Flutter (Windows PowerShell)
From the `MindEase-Flutter` directory, generate the missing platform folders once, then install packages:

```powershell
.\setup_platforms.ps1
flutter pub get
flutter run --dart-define=SUPABASE_URL=https://aphiulrzclnzqybrvgok.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLISHABLE_OR_ANON_KEY
```

Use the same Supabase project as the Admin Portal. Never use the `service_role` key in Flutter.

## Account roles
- Student: may register from the Flutter app. The database creates a student profile.
- Counsellor: must be provisioned by an administrator and activated before signing in.
- Admin: uses the React web portal only.

## Check the app
```powershell
flutter analyze
flutter test
flutter run
```

The app shows a configuration screen if the Supabase compile-time values are missing. It displays a session-restoration splash while checking the current session and shows retry banners when data requests fail.
