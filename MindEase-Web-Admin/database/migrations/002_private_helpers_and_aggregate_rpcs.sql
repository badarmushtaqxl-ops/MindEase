-- MindEase private authorization helpers and aggregate-only analytics.
-- No individual student diary, stress result, or habit row is returned to admins.

CREATE SCHEMA IF NOT EXISTS private;
REVOKE ALL ON SCHEMA private FROM PUBLIC, anon;
GRANT USAGE ON SCHEMA private TO authenticated, anon;

CREATE OR REPLACE FUNCTION private.is_active_user()
RETURNS boolean
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = ''
AS $$
  SELECT COALESCE((SELECT p.is_active FROM public.profiles p WHERE p.id = auth.uid()), FALSE);
$$;

CREATE OR REPLACE FUNCTION private.is_admin()
RETURNS boolean
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = auth.uid() AND p.role = 'admin' AND p.is_active = TRUE
  );
$$;

CREATE OR REPLACE FUNCTION private.is_counselor()
RETURNS boolean
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = auth.uid() AND p.role = 'counselor' AND p.is_active = TRUE
  );
$$;

CREATE OR REPLACE FUNCTION private.my_role()
RETURNS text
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = ''
AS $$
  SELECT CASE WHEN p.is_active = TRUE THEN p.role ELSE NULL END
  FROM public.profiles p
  WHERE p.id = auth.uid();
$$;

CREATE OR REPLACE FUNCTION private.counselor_can_view_student(p_student_id uuid)
RETURNS boolean
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = ''
AS $$
  SELECT private.is_counselor()
     AND EXISTS (
       SELECT 1 FROM public.profiles s
       WHERE s.id = p_student_id
         AND s.role = 'student'
         AND s.is_active = TRUE
         AND s.share_data_with_counsellor = TRUE
     )
     AND EXISTS (
       SELECT 1 FROM public.appointments a
       WHERE a.student_id = p_student_id
         AND a.counselor_id = auth.uid()
         AND a.status IN ('pending', 'confirmed', 'completed')
     );
$$;

GRANT EXECUTE ON FUNCTION private.is_active_user() TO authenticated;
GRANT EXECUTE ON FUNCTION private.is_admin() TO authenticated;
GRANT EXECUTE ON FUNCTION private.is_counselor() TO authenticated;
GRANT EXECUTE ON FUNCTION private.my_role() TO authenticated;
GRANT EXECUTE ON FUNCTION private.counselor_can_view_student(uuid) TO authenticated;
-- These helpers return false/null for anonymous callers and are needed by public
-- content/profile RLS expressions; the private schema is not exposed through PostgREST.
GRANT EXECUTE ON FUNCTION private.is_active_user() TO anon;
GRANT EXECUTE ON FUNCTION private.is_admin() TO anon;
GRANT EXECUTE ON FUNCTION private.is_counselor() TO anon;
GRANT EXECUTE ON FUNCTION private.my_role() TO anon;
GRANT EXECUTE ON FUNCTION private.counselor_can_view_student(uuid) TO anon;
GRANT EXECUTE ON FUNCTION private.admin_stress_distribution() TO authenticated;
GRANT EXECUTE ON FUNCTION private.admin_daily_active(integer) TO authenticated;
GRANT EXECUTE ON FUNCTION private.admin_active_students(integer) TO authenticated;
GRANT EXECUTE ON FUNCTION private.admin_content_stats() TO authenticated;
GRANT EXECUTE ON FUNCTION private.content_avg_improvement() TO authenticated;
REVOKE ALL ON FUNCTION private.admin_stress_distribution() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION private.admin_daily_active(integer) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION private.admin_active_students(integer) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION private.admin_content_stats() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION private.content_avg_improvement() FROM PUBLIC, anon;

-- Admin stress distribution: only the latest stress result per student is counted.
CREATE OR REPLACE FUNCTION private.admin_stress_distribution()
RETURNS TABLE(category text, n bigint)
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = ''
AS $$
  WITH latest_per_student AS (
    SELECT DISTINCT ON (r.user_id) r.user_id, r.level
    FROM public.stress_results r
    ORDER BY r.user_id, r.result_date DESC, r.created_at DESC, r.id DESC
  ), counts AS (
    SELECT level, COUNT(*) AS n
    FROM latest_per_student
    WHERE private.is_admin()
    GROUP BY level
  )
  SELECT level, n FROM counts WHERE n >= 3;
$$;

CREATE OR REPLACE FUNCTION private.admin_daily_active(days integer DEFAULT 7)
RETURNS TABLE(day date, students bigint)
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = ''
AS $$
  WITH activity AS (
    SELECT h.user_id AS uid, h.log_date AS active_day FROM public.habit_logs h
    UNION
    SELECT r.user_id AS uid, r.result_date AS active_day FROM public.stress_results r
  ), counts AS (
    SELECT active_day, COUNT(DISTINCT uid) AS n
    FROM activity
    WHERE private.is_admin()
      AND active_day >= CURRENT_DATE - GREATEST(days, 1) + 1
      AND active_day <= CURRENT_DATE
    GROUP BY active_day
  )
  SELECT active_day, n FROM counts WHERE n >= 3 ORDER BY active_day;
$$;

CREATE OR REPLACE FUNCTION private.admin_active_students(days integer DEFAULT 7)
RETURNS bigint
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = ''
AS $$
  WITH active_students AS (
    SELECT h.user_id AS uid FROM public.habit_logs h
    WHERE h.log_date >= CURRENT_DATE - GREATEST(days, 1) + 1 AND h.log_date <= CURRENT_DATE
    UNION
    SELECT r.user_id AS uid FROM public.stress_results r
    WHERE r.result_date >= CURRENT_DATE - GREATEST(days, 1) + 1 AND r.result_date <= CURRENT_DATE
  )
  SELECT CASE WHEN private.is_admin() AND COUNT(*) >= 3 THEN COUNT(*) ELSE 0 END
  FROM active_students;
$$;

CREATE OR REPLACE FUNCTION private.admin_content_stats()
RETURNS TABLE(content_id text, avg_drop numeric, n bigint)
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = ''
AS $$
  SELECT r.content_id::text, AVG(r.stress_before - r.stress_after), COUNT(*)
  FROM public.activity_ratings r
  WHERE private.is_admin()
  GROUP BY r.content_id
  HAVING COUNT(*) >= 3;
$$;

-- Community averages are aggregate-only and suppressed until at least three ratings exist.
CREATE OR REPLACE FUNCTION private.content_avg_improvement()
RETURNS TABLE(content_id text, avg_drop numeric, n bigint)
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = ''
AS $$
  SELECT r.content_id::text, AVG(r.stress_before - r.stress_after), COUNT(*)
  FROM public.activity_ratings r
  GROUP BY r.content_id
  HAVING COUNT(*) >= 3;
$$;

REVOKE ALL ON FUNCTION private.admin_stress_distribution() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION private.admin_daily_active(integer) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION private.admin_active_students(integer) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION private.admin_content_stats() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION private.content_avg_improvement() FROM PUBLIC, anon;

-- Public PostgREST wrappers are invoker functions; privileged work stays in private schema.
CREATE OR REPLACE FUNCTION public.mindease_admin_stress_distribution()
RETURNS TABLE(category text, n bigint)
LANGUAGE sql
SECURITY INVOKER
SET search_path = ''
AS $$ SELECT * FROM private.admin_stress_distribution(); $$;

CREATE OR REPLACE FUNCTION public.mindease_admin_daily_active(days integer DEFAULT 7)
RETURNS TABLE(day date, students bigint)
LANGUAGE sql
SECURITY INVOKER
SET search_path = ''
AS $$ SELECT * FROM private.admin_daily_active(days); $$;

CREATE OR REPLACE FUNCTION public.mindease_admin_active_students(days integer DEFAULT 7)
RETURNS bigint
LANGUAGE sql
SECURITY INVOKER
SET search_path = ''
AS $$ SELECT private.admin_active_students(days); $$;

CREATE OR REPLACE FUNCTION public.mindease_admin_content_stats()
RETURNS TABLE(content_id text, avg_drop numeric, n bigint)
LANGUAGE sql
SECURITY INVOKER
SET search_path = ''
AS $$ SELECT * FROM private.admin_content_stats(); $$;

CREATE OR REPLACE FUNCTION public.mindease_content_avg_improvement()
RETURNS TABLE(content_id text, avg_drop numeric, n bigint)
LANGUAGE sql
SECURITY INVOKER
SET search_path = ''
AS $$ SELECT * FROM private.content_avg_improvement(); $$;

GRANT EXECUTE ON FUNCTION public.mindease_admin_stress_distribution() TO authenticated;
GRANT EXECUTE ON FUNCTION public.mindease_admin_daily_active(integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.mindease_admin_active_students(integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.mindease_admin_content_stats() TO authenticated;
GRANT EXECUTE ON FUNCTION public.mindease_content_avg_improvement() TO authenticated;
REVOKE ALL ON FUNCTION public.mindease_admin_stress_distribution() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.mindease_admin_daily_active(integer) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.mindease_admin_active_students(integer) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.mindease_admin_content_stats() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.mindease_content_avg_improvement() FROM PUBLIC, anon;

-- Retire direct API access to legacy SECURITY DEFINER aggregate views.
ALTER VIEW public.admin_daily_active SET (security_invoker = true);
ALTER VIEW public.admin_stats SET (security_invoker = true);
ALTER VIEW public.admin_stress_distribution SET (security_invoker = true);
REVOKE ALL ON TABLE public.admin_daily_active, public.admin_stats, public.admin_stress_distribution FROM PUBLIC, anon, authenticated;

-- The old public helper remains only for legacy internal definitions; policies will use private.is_admin.
-- Keep the legacy helper's existing grants intact until every dependent policy is migrated.
