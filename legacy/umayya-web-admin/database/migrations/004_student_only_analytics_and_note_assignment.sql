-- Aggregate only student activity (not counselor activity) and close cancelled note assignments.
CREATE OR REPLACE FUNCTION private.admin_stress_distribution()
RETURNS TABLE(category text, n bigint)
LANGUAGE sql SECURITY DEFINER STABLE SET search_path = ''
AS $$
  WITH latest_per_student AS (
    SELECT DISTINCT ON (r.user_id) r.user_id, r.level
    FROM public.stress_results r
    JOIN public.profiles p ON p.id = r.user_id AND p.role = 'student' AND p.is_active = TRUE
    ORDER BY r.user_id, r.result_date DESC, r.created_at DESC, r.id DESC
  ), counts AS (
    SELECT level, COUNT(*) AS n FROM latest_per_student
    WHERE private.is_admin() GROUP BY level
  )
  SELECT level, n FROM counts WHERE n >= 3;
$$;

CREATE OR REPLACE FUNCTION private.admin_daily_active(days integer DEFAULT 7)
RETURNS TABLE(day date, students bigint)
LANGUAGE sql SECURITY DEFINER STABLE SET search_path = ''
AS $$
  WITH activity AS (
    SELECT h.user_id AS uid, h.log_date AS active_day FROM public.habit_logs h
    JOIN public.profiles p ON p.id = h.user_id AND p.role = 'student' AND p.is_active = TRUE
    UNION
    SELECT r.user_id AS uid, r.result_date AS active_day FROM public.stress_results r
    JOIN public.profiles p ON p.id = r.user_id AND p.role = 'student' AND p.is_active = TRUE
  ), counts AS (
    SELECT active_day, COUNT(DISTINCT uid) AS n FROM activity
    WHERE private.is_admin()
      AND active_day >= CURRENT_DATE - GREATEST(days,1) + 1
      AND active_day <= CURRENT_DATE
    GROUP BY active_day
  )
  SELECT active_day, n FROM counts WHERE n >= 3 ORDER BY active_day;
$$;

CREATE OR REPLACE FUNCTION private.admin_active_students(days integer DEFAULT 7)
RETURNS bigint
LANGUAGE sql SECURITY DEFINER STABLE SET search_path = ''
AS $$
  WITH active_students AS (
    SELECT h.user_id AS uid FROM public.habit_logs h
    JOIN public.profiles p ON p.id = h.user_id AND p.role = 'student' AND p.is_active = TRUE
    WHERE h.log_date >= CURRENT_DATE - GREATEST(days,1) + 1 AND h.log_date <= CURRENT_DATE
    UNION
    SELECT r.user_id AS uid FROM public.stress_results r
    JOIN public.profiles p ON p.id = r.user_id AND p.role = 'student' AND p.is_active = TRUE
    WHERE r.result_date >= CURRENT_DATE - GREATEST(days,1) + 1 AND r.result_date <= CURRENT_DATE
  )
  SELECT CASE WHEN private.is_admin() AND COUNT(*) >= 3 THEN COUNT(*) ELSE 0 END FROM active_students;
$$;

CREATE OR REPLACE FUNCTION private.admin_content_stats()
RETURNS TABLE(content_id text, avg_drop numeric, n bigint)
LANGUAGE sql SECURITY DEFINER STABLE SET search_path = ''
AS $$
  SELECT r.content_id::text, AVG(r.stress_before - r.stress_after), COUNT(*)
  FROM public.activity_ratings r
  JOIN public.profiles p ON p.id = r.user_id AND p.role = 'student' AND p.is_active = TRUE
  WHERE private.is_admin() GROUP BY r.content_id HAVING COUNT(*) >= 3;
$$;

CREATE OR REPLACE FUNCTION private.content_avg_improvement()
RETURNS TABLE(content_id text, avg_drop numeric, n bigint)
LANGUAGE sql SECURITY DEFINER STABLE SET search_path = ''
AS $$
  SELECT r.content_id::text, AVG(r.stress_before - r.stress_after), COUNT(*)
  FROM public.activity_ratings r
  JOIN public.profiles p ON p.id = r.user_id AND p.role = 'student' AND p.is_active = TRUE
  GROUP BY r.content_id HAVING COUNT(*) >= 3;
$$;

DROP POLICY IF EXISTS "mindease counselor notes assignment guard" ON public.counselor_notes;
CREATE POLICY "mindease counselor notes assignment guard"
ON public.counselor_notes AS RESTRICTIVE FOR ALL
USING (
  counselor_id = auth.uid() AND private.is_counselor()
  AND EXISTS (SELECT 1 FROM public.appointments a
    WHERE a.student_id = counselor_notes.student_id AND a.counselor_id = auth.uid()
      AND a.status IN ('pending','confirmed','completed'))
)
WITH CHECK (
  counselor_id = auth.uid() AND private.is_counselor()
  AND EXISTS (SELECT 1 FROM public.appointments a
    WHERE a.student_id = counselor_notes.student_id AND a.counselor_id = auth.uid()
      AND a.status IN ('pending','confirmed','completed'))
);
