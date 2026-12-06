-- READ-ONLY preflight for the CURRENT MindEase Supabase project.
-- Run before migrations and save the results. No records or schema are changed.

SELECT table_name, column_name, data_type, is_nullable, column_default
FROM information_schema.columns
WHERE table_schema = 'public'
ORDER BY table_name, ordinal_position;

SELECT tablename, policyname, permissive, roles, cmd, qual, with_check
FROM pg_policies
WHERE schemaname = 'public'
ORDER BY tablename, policyname;

SELECT n.nspname AS schema_name, c.relname AS table_name,
       t.tgname AS trigger_name, pg_get_triggerdef(t.oid) AS trigger_definition
FROM pg_trigger t
JOIN pg_class c ON c.oid = t.tgrelid
JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE NOT t.tgisinternal AND n.nspname IN ('auth', 'public')
ORDER BY n.nspname, c.relname, t.tgname;

SELECT p.proname AS function_name,
       pg_get_function_identity_arguments(p.oid) AS arguments,
       pg_get_function_result(p.oid) AS result,
       p.prosecdef AS security_definer
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
ORDER BY p.proname, arguments;

SELECT schemaname, viewname, definition
FROM pg_views
WHERE schemaname = 'public'
ORDER BY viewname;

SELECT 'profiles' AS table_name, COUNT(*) AS row_count FROM public.profiles
UNION ALL SELECT 'habit_logs', COUNT(*) FROM public.habit_logs
UNION ALL SELECT 'stress_results', COUNT(*) FROM public.stress_results
UNION ALL SELECT 'appointments', COUNT(*) FROM public.appointments
UNION ALL SELECT 'content_items', COUNT(*) FROM public.content_items
UNION ALL SELECT 'activity_ratings', COUNT(*) FROM public.activity_ratings
UNION ALL SELECT 'post_reports', COUNT(*) FROM public.post_reports
UNION ALL SELECT 'counselor_notes', COUNT(*) FROM public.counselor_notes;
