-- Consolidate overlapping policies while preserving the tested access model.
-- Scalar auth/helper calls are wrapped in SELECT to reduce per-row initplan overhead.

DROP POLICY IF EXISTS "Own profile" ON public.profiles;
DROP POLICY IF EXISTS "profiles read" ON public.profiles;
CREATE POLICY "profiles read" ON public.profiles FOR SELECT TO authenticated
USING (
  id = (SELECT auth.uid())
  OR (role = 'counselor' AND is_active = TRUE)
  OR (SELECT private.is_admin())
  OR ((SELECT private.is_counselor()) AND share_data_with_counsellor = TRUE
    AND EXISTS (SELECT 1 FROM public.appointments a
      WHERE a.counselor_id = (SELECT auth.uid()) AND a.student_id = profiles.id
        AND a.status IN ('pending','confirmed','completed')))
);

DROP POLICY IF EXISTS "profiles admin update" ON public.profiles;
DROP POLICY IF EXISTS "profiles own update" ON public.profiles;
DROP POLICY IF EXISTS "profiles update" ON public.profiles;
CREATE POLICY "profiles update" ON public.profiles FOR UPDATE TO authenticated
USING ((SELECT private.is_admin()) OR (id = (SELECT auth.uid()) AND (SELECT private.is_active_user())))
WITH CHECK ((SELECT private.is_admin()) OR (id = (SELECT auth.uid())
  AND role = (SELECT private.my_role()) AND is_active = (SELECT private.is_active_user())));

DROP POLICY IF EXISTS "library admin write" ON public.content_items;
DROP POLICY IF EXISTS "library read" ON public.content_items;
CREATE POLICY "library read" ON public.content_items FOR SELECT TO anon, authenticated
USING (is_active = TRUE OR (SELECT private.is_admin()));
CREATE POLICY "library admin insert" ON public.content_items FOR INSERT TO authenticated
WITH CHECK ((SELECT private.is_admin()));
CREATE POLICY "library admin update" ON public.content_items FOR UPDATE TO authenticated
USING ((SELECT private.is_admin())) WITH CHECK ((SELECT private.is_admin()));

DROP POLICY IF EXISTS "own habits" ON public.habit_logs;
DROP POLICY IF EXISTS "mindease counselor reads shared habit logs" ON public.habit_logs;
CREATE POLICY "habit logs read own or assigned" ON public.habit_logs FOR SELECT TO authenticated
USING (user_id = (SELECT auth.uid()) OR (SELECT private.counselor_can_view_student(user_id)));
CREATE POLICY "habit logs insert own" ON public.habit_logs FOR INSERT TO authenticated
WITH CHECK (user_id = (SELECT auth.uid()) AND (SELECT private.my_role()) = 'student');
CREATE POLICY "habit logs update own" ON public.habit_logs FOR UPDATE TO authenticated
USING (user_id = (SELECT auth.uid()) AND (SELECT private.my_role()) = 'student')
WITH CHECK (user_id = (SELECT auth.uid()) AND (SELECT private.my_role()) = 'student');
CREATE POLICY "habit logs delete own" ON public.habit_logs FOR DELETE TO authenticated
USING (user_id = (SELECT auth.uid()) AND (SELECT private.my_role()) = 'student');

DROP POLICY IF EXISTS "own results" ON public.stress_results;
DROP POLICY IF EXISTS "counselor reads shared results" ON public.stress_results;
DROP POLICY IF EXISTS "mindease counselor stress result consent guard" ON public.stress_results;
CREATE POLICY "stress results read own or consented counselor" ON public.stress_results FOR SELECT TO authenticated
USING (user_id = (SELECT auth.uid()) OR ((SELECT private.counselor_can_view_student(user_id))
  AND EXISTS (SELECT 1 FROM public.appointments a
    WHERE a.student_id = stress_results.user_id AND a.counselor_id = (SELECT auth.uid())
      AND a.share_results = TRUE AND a.status IN ('pending','confirmed','completed'))));
CREATE POLICY "stress results insert own" ON public.stress_results FOR INSERT TO authenticated
WITH CHECK (user_id = (SELECT auth.uid()) AND (SELECT private.my_role()) = 'student');

DROP POLICY IF EXISTS "Counsellors view shared student data" ON public.stress_assessments;
DROP POLICY IF EXISTS "Students see own stress assessments" ON public.stress_assessments;
DROP POLICY IF EXISTS "mindease legacy stress assessment consent guard" ON public.stress_assessments;
DROP POLICY IF EXISTS "Students insert own assessments" ON public.stress_assessments;
CREATE POLICY "legacy stress read own or assigned counselor" ON public.stress_assessments FOR SELECT TO authenticated
USING (student_id = (SELECT auth.uid()) OR (SELECT private.counselor_can_view_student(student_id)));
CREATE POLICY "legacy stress insert own" ON public.stress_assessments FOR INSERT TO authenticated
WITH CHECK (student_id = (SELECT auth.uid()) AND (SELECT private.my_role()) = 'student');

DROP POLICY IF EXISTS "own notes" ON public.counselor_notes;
DROP POLICY IF EXISTS "mindease counselor notes assignment guard" ON public.counselor_notes;
CREATE POLICY "counselor notes assigned counselor only" ON public.counselor_notes FOR ALL TO authenticated
USING (counselor_id = (SELECT auth.uid()) AND (SELECT private.is_counselor())
  AND EXISTS (SELECT 1 FROM public.appointments a
    WHERE a.student_id = counselor_notes.student_id AND a.counselor_id = (SELECT auth.uid())
      AND a.status IN ('pending','confirmed','completed')))
WITH CHECK (counselor_id = (SELECT auth.uid()) AND (SELECT private.is_counselor())
  AND EXISTS (SELECT 1 FROM public.appointments a
    WHERE a.student_id = counselor_notes.student_id AND a.counselor_id = (SELECT auth.uid())
      AND a.status IN ('pending','confirmed','completed')));

DROP POLICY IF EXISTS "send to anyone signed in" ON public.notifications;
DROP POLICY IF EXISTS "mindease notification insert guard" ON public.notifications;
CREATE POLICY "notifications send to appointment participant" ON public.notifications FOR INSERT TO authenticated
WITH CHECK (user_id <> (SELECT auth.uid()) AND EXISTS (SELECT 1 FROM public.appointments a
  WHERE (a.student_id = (SELECT auth.uid()) AND a.counselor_id = notifications.user_id)
     OR (a.counselor_id = (SELECT auth.uid()) AND a.student_id = notifications.user_id)));
DROP POLICY IF EXISTS "mindease notification update guard" ON public.notifications;
DROP POLICY IF EXISTS "read own" ON public.notifications;
CREATE POLICY "notifications read own" ON public.notifications FOR SELECT TO authenticated
USING (user_id = (SELECT auth.uid()));
DROP POLICY IF EXISTS "update own" ON public.notifications;
CREATE POLICY "notifications update own" ON public.notifications FOR UPDATE TO authenticated
USING (user_id = (SELECT auth.uid())) WITH CHECK (user_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS "appointments read" ON public.appointments;
CREATE POLICY "appointments read" ON public.appointments FOR SELECT TO authenticated
USING ((SELECT private.is_admin()) OR student_id = (SELECT auth.uid())
  OR (counselor_id = (SELECT auth.uid()) AND (SELECT private.is_counselor())));
DROP POLICY IF EXISTS "appointments student create" ON public.appointments;
CREATE POLICY "appointments student create" ON public.appointments FOR INSERT TO authenticated
WITH CHECK (student_id = (SELECT auth.uid()) AND (SELECT private.my_role()) = 'student'
  AND EXISTS (SELECT 1 FROM public.profiles c
    WHERE c.id = appointments.counselor_id AND c.role = 'counselor' AND c.is_active = TRUE));
DROP POLICY IF EXISTS "appointments update" ON public.appointments;
CREATE POLICY "appointments update" ON public.appointments FOR UPDATE TO authenticated
USING (student_id = (SELECT auth.uid()) OR counselor_id = (SELECT auth.uid()))
WITH CHECK (student_id = (SELECT auth.uid()) OR counselor_id = (SELECT auth.uid()));
DROP POLICY IF EXISTS "mindease appointment update guard" ON public.appointments;
CREATE POLICY "mindease appointment update guard" ON public.appointments AS RESTRICTIVE FOR UPDATE TO authenticated
USING ((SELECT private.is_admin()) OR student_id = (SELECT auth.uid())
  OR (counselor_id = (SELECT auth.uid()) AND (SELECT private.is_counselor())))
WITH CHECK ((SELECT private.is_admin()) OR student_id = (SELECT auth.uid())
  OR (counselor_id = (SELECT auth.uid()) AND (SELECT private.is_counselor())));

DROP POLICY IF EXISTS "own diary" ON public.diary_entries;
CREATE POLICY "own diary" ON public.diary_entries FOR ALL TO authenticated
USING (user_id = (SELECT auth.uid())) WITH CHECK (user_id = (SELECT auth.uid()));
DROP POLICY IF EXISTS "own favorites" ON public.favorites;
CREATE POLICY "own favorites" ON public.favorites FOR ALL TO authenticated
USING (user_id = (SELECT auth.uid())) WITH CHECK (user_id = (SELECT auth.uid()));
DROP POLICY IF EXISTS "own ratings" ON public.activity_ratings;
CREATE POLICY "own ratings read" ON public.activity_ratings FOR SELECT TO authenticated
USING (user_id = (SELECT auth.uid()));
CREATE POLICY "own ratings insert" ON public.activity_ratings FOR INSERT TO authenticated
WITH CHECK (user_id = (SELECT auth.uid()));
DROP POLICY IF EXISTS "Own habits" ON public.daily_habits;
CREATE POLICY "Own habits" ON public.daily_habits FOR ALL TO authenticated
USING (student_id = (SELECT auth.uid())) WITH CHECK (student_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS "mindease activity logs admin read" ON public.activity_logs;
CREATE POLICY "mindease activity logs admin read" ON public.activity_logs FOR SELECT TO authenticated
USING ((SELECT private.is_admin()));
DROP POLICY IF EXISTS "mindease activity logs insert own" ON public.activity_logs;
CREATE POLICY "mindease activity logs insert own" ON public.activity_logs FOR INSERT TO authenticated
WITH CHECK (user_id = (SELECT auth.uid()));
DROP POLICY IF EXISTS "report admin read" ON public.post_reports;
CREATE POLICY "report admin read" ON public.post_reports FOR SELECT TO authenticated
USING ((SELECT private.is_admin()));
DROP POLICY IF EXISTS "report admin update" ON public.post_reports;
CREATE POLICY "report admin update" ON public.post_reports FOR UPDATE TO authenticated
USING ((SELECT private.is_admin())) WITH CHECK ((SELECT private.is_admin()));
DROP POLICY IF EXISTS "report create" ON public.post_reports;
CREATE POLICY "report create" ON public.post_reports FOR INSERT TO authenticated
WITH CHECK (reporter_id = (SELECT auth.uid()));

DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY[
    'stress_results','habit_logs','diary_entries','favorites','activity_ratings',
    'appointments','counselor_notes','notifications','post_reports','activity_logs','stress_assessments'
  ] LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', 'mindease active account guard ' || t, t);
    IF t = 'stress_assessments' THEN
      EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', 'mindease legacy stress assessment active guard', t);
    END IF;
    EXECUTE format(
      'CREATE POLICY %I ON public.%I AS RESTRICTIVE FOR ALL USING ((SELECT private.is_active_user())) WITH CHECK ((SELECT private.is_active_user()))',
      'mindease active account guard ' || t, t
    );
  END LOOP;
END $$;
