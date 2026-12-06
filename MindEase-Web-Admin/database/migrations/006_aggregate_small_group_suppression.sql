-- Return NULL rather than zero when fewer than three active students are present.
-- This avoids implying that a suppressed small group is a true zero.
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
  SELECT CASE WHEN private.is_admin() AND COUNT(*) >= 3 THEN COUNT(*) ELSE NULL END
  FROM active_students;
$$;
