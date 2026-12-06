# MindEase live Supabase migrations

These migrations were prepared against the connected MindEase project and applied without deleting or rebuilding its existing user or wellbeing records. The app uses the populated live tables directly: `profiles`, `stress_results`, `habit_logs`, `appointments`, `content_items`, `favorites`, `activity_ratings`, `counselor_notes`, `post_reports`, `notifications`, and `activity_logs`.

## Applied migration history

| Migration | Live migration name | Status | Purpose |
|---|---|---|---|
| `001_live_schema_compatibility_and_auth.sql` | `mindease_live_schema_compatibility_and_auth` | Applied | Adds app metadata columns, backfills profile emails, and makes the Auth trigger create student profiles by default; staff roles come only from trusted app metadata |
| `002_private_helpers_and_aggregate_rpcs.sql` | `mindease_private_helpers_and_aggregate_rpcs` | Applied | Adds private authorization helpers, aggregate-only admin RPCs, and removes API access to old security-definer admin views |
| `003_live_rls_hardening.sql` | `mindease_live_rls_hardening` | Applied | Enforces consent, appointment state transitions, notifications, notes, report access, and active-account restrictions |
| `003b_legacy_table_access_guard.sql` | `mindease_legacy_table_access_guard` | Applied | Restricts the empty legacy `stress_assessments` table using assignment and consent |
| `004_student_only_analytics_and_note_assignment.sql` | `mindease_student_only_analytics_and_note_assignment` | Applied | Limits aggregate metrics to active students and closes counsellor note access after cancelled/expired assignment relationships |
| `005_disable_legacy_reported_posts.sql` | `mindease_disable_legacy_reported_posts_table` | Applied | Denies API access to the unused legacy `reported_posts` table; real reports are in `post_reports` |
| `006_aggregate_small_group_suppression.sql` | `mindease_aggregate_small_group_suppression` | Applied | Returns NULL (not a misleading zero) when fewer than three active students are present |
| `007_rls_policy_consolidation_and_query_optimization.sql` | `mindease_rls_policy_consolidation_and_query_optimization` | Applied | Consolidates overlapping policies and wraps scalar auth/helper calls to reduce per-row policy overhead |
| `008_index_foreign_keys_for_rls_queries.sql` | `mindease_index_foreign_keys_for_rls_queries` | Applied | Adds indexes to foreign-key columns used by RLS joins and lookups |

`000_preflight_audit.sql` is read-only and can be used to inspect the current schema and policies.

## Key protections
- Public Auth signups always create student profiles. Admin/counsellor roles are never accepted from user-editable metadata.
- New counsellor accounts are inactive until explicitly approved by an admin.
- Counsellors can see assigned students' profiles and habits only when global sharing consent is ON. Stress results additionally require appointment-level `share_results = TRUE`.
- Admin analytics return aggregates only. The portal cannot select individual stress-result, habit-log, diary, or private counsellor-note rows. Aggregate groups below three are suppressed.
- Appointment parties cannot change each other's identity, schedule, fee, or consent flags; status transitions are validated in the database.
- Notifications are restricted to users who are appointment participants.
- Disabled accounts cannot continue reading/writing user-linked data with an old JWT.
- Accounts and content are disabled/soft-disabled rather than physically deleted from the Admin Portal.

**Do not run `database/legacy_migrations/mindease_setup_legacy.sql` against the live project.** It is an older template and contains broad policy drops that are inappropriate for the populated database.

## Remaining dashboard setting
The Supabase security scan now reports one security warning: leaked-password protection is disabled. It also marks 12 of the 14 new FK indexes as unused until application traffic exercises them; these indexes are intentionally retained because they support the RLS joins and FK lookups. Enable it in Supabase Dashboard → Authentication → Settings → Password Security.
