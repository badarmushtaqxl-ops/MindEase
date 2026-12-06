-- MindEase admin analytics: aggregate-only RPCs.
-- No individual assessment or habit rows are returned to the Admin Portal.
-- Run after the read-only preflight and after confirming the source tables/columns.

CREATE OR REPLACE FUNCTION public.admin_stress_distribution()
RETURNS TABLE(category TEXT, n BIGINT)
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = ''
AS $$
  WITH latest_per_student AS (
    SELECT DISTINCT ON (student_id) student_id, category
    FROM public.stress_assessments
    ORDER BY student_id, created_at DESC, id DESC
  )
  SELECT category, COUNT(*)
  FROM latest_per_student
  WHERE public.is_admin()
  GROUP BY category;
$$;

CREATE OR REPLACE FUNCTION public.admin_daily_active(days INT DEFAULT 7)
RETURNS TABLE(day DATE, students BIGINT)
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = ''
AS $$
  WITH activity AS (
    SELECT student_id AS sid, created_at::date AS activity_day
    FROM public.stress_assessments
    UNION
    SELECT student_id AS sid, date AS activity_day
    FROM public.daily_habits
  )
  SELECT activity_day, COUNT(DISTINCT sid)
  FROM activity
  WHERE public.is_admin()
    AND activity_day >= CURRENT_DATE - GREATEST(days, 1) + 1
    AND activity_day <= CURRENT_DATE
  GROUP BY activity_day
  ORDER BY activity_day;
$$;

CREATE OR REPLACE FUNCTION public.admin_active_students(days INT DEFAULT 7)
RETURNS BIGINT
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = ''
AS $$
  WITH active_students AS (
    SELECT student_id AS sid
    FROM public.stress_assessments
    WHERE created_at::date >= CURRENT_DATE - GREATEST(days, 1) + 1
      AND created_at::date <= CURRENT_DATE
    UNION
    SELECT student_id AS sid
    FROM public.daily_habits
    WHERE date >= CURRENT_DATE - GREATEST(days, 1) + 1
      AND date <= CURRENT_DATE
  )
  SELECT CASE WHEN public.is_admin() THEN COUNT(*) ELSE 0 END
  FROM active_students;
$$;

-- Keep execution limited to authenticated callers; each function independently
-- checks the caller's admin role before returning any aggregate.
REVOKE ALL ON FUNCTION public.admin_stress_distribution() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.admin_daily_active(INT) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.admin_active_students(INT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_stress_distribution() TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_daily_active(INT) TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_active_students(INT) TO authenticated;
