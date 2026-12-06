# Push notifications status

The current architecture uses Flutter for Student and Counsellor apps and React for the Admin web portal. The old Capacitor push-registration implementation has been removed from the Admin portal.

MindEase currently supports in-app notifications stored in Supabase. External push delivery (FCM/APNs) is **not configured or validated** in this source package. Do not enable push flags or add Firebase credentials until the Flutter push implementation and server-side sender have been designed and tested.
