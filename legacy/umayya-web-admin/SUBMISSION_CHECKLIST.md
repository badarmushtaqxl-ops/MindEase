# MindEase FYP Submission Checklist

## Architecture
- [x] Student mobile app: Flutter
- [x] Counsellor mobile app: Flutter
- [x] Admin web portal: React + Vite
- [x] Shared Supabase backend

## Security and data integrity
- [x] Public signup is student-only through the trusted Auth trigger
- [x] Admin portal is login-only and requires an active admin profile
- [x] Counsellor accounts can be activated/deactivated by an admin
- [x] Student-to-counsellor data sharing defaults OFF
- [x] Counsellor student data requires assignment and consent
- [x] Stress-result access also requires appointment-level sharing consent
- [x] Admin analytics are aggregate-only and suppress groups below three
- [x] Appointment updates are constrained by database transition rules
- [x] Notifications are constrained to appointment participants
- [x] Permanent account deletion is disabled; records are preserved
- [x] Existing populated tables were preserved and mapped to app code
- [x] Legacy security-definer analytics views are no longer directly accessible through API roles
- [ ] Enable leaked-password protection in Supabase Authentication settings

## Local configuration
- [x] Copy `.env.example` to `.env` in `MindEase-Web-Admin` and add Supabase URL + anon/publishable key
- [x] Create `content-thumbnails` Supabase Storage bucket and admin-only write policies
- [x] `MindEase-Flutter` `android/` and `web/` runner folders present
- [x] Run `flutter pub get` in `MindEase-Flutter`
- [ ] Run Flutter with `SUPABASE_URL` and `SUPABASE_ANON_KEY` dart-defines on an emulator/device
- [ ] Confirm Android emulator/device permissions and app behavior

## Automated verification (completed in workspace with fake transports / static build)
- [x] `npm install`, `npm run lint` (`0` errors), and `npm run build` for Admin Portal
- [x] `flutter analyze` (`No issues found`)
- [x] `flutter test` (`38/38` unit and widget tests passed using isolated fake transports)

## Manual & live Supabase validation (still required before submission)
- [ ] `flutter run` on Android emulator/device and live Admin Portal browser walkthrough
- [ ] Live end-to-end check: Student A cannot read Student B's records (including `diary_entries`)
- [ ] Live end-to-end check: Counsellor cannot see student data when global consent is OFF
- [ ] Live end-to-end check: Counsellor sees habits only after assignment + global consent
- [ ] Live end-to-end check: Counsellor sees stress results only after assignment + global consent + appointment-level consent
- [ ] Live end-to-end check: Student cannot alter appointment participants/schedule/status beyond permitted cancellation
- [ ] Live end-to-end check: Counsellor can only perform allowed appointment status transitions
- [ ] Live end-to-end check: Admin sees aggregate stress metrics but no individual stress/habit/diary/note rows
- [ ] Manually test empty and populated states for every dashboard tab on device and browser
- [ ] Verify email confirmation and password reset in the deployed Supabase Auth configuration

## Notes
Automated Flutter analysis/tests (using fake transports), React Admin lint/production build, and Supabase `content-thumbnails` Storage setup have been completed. Manual on-device (`flutter run`) and live-browser end-to-end tests, plus enabling leaked-password protection in Supabase Auth settings, remain outstanding.
