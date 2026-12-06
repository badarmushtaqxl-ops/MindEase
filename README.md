<<<<<<< HEAD
# MindEase Flutter Apps

This Flutter source contains both the Student and Counsellor mobile experiences. Role is verified against the Supabase `profiles` table after login; the Admin portal is a separate React web app.

## 1. Generate missing Flutter platforms (first run only)

The uploaded project archive contains the Dart source but does not contain complete Android/Web platform scaffolding. On your Windows computer, open PowerShell in this folder and run:

```powershell
.\setup_platforms.ps1
```

Or run the commands manually:

```powershell
flutter create --platforms=android,web .
flutter pub get
```

This generates the Android and Web runner folders while preserving `lib/`, `test/`, and `pubspec.yaml`.

## 2. Run the app

The project URL is preconfigured. Add the Supabase publishable/anon key when launching:

```powershell
flutter run --dart-define=SUPABASE_URL=https://aphiulrzclnzqybrvgok.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_PUBLISHABLE_OR_ANON_KEY
```

Never use a service-role key in Flutter or any browser application.

## 3. Validate

```powershell
flutter analyze
flutter test
flutter run
```

Student registration is public. Counsellor accounts are provisioned/promoted and activated by an administrator. Admin accounts must use the web portal.
=======
# MindEase
>>>>>>> e19cb05256c616ca49e4a2c3a5de967c388b7ca9
