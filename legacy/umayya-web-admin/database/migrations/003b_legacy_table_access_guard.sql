-- Applied after the main 003 migration to close legacy stress_assessments access.
DROP POLICY IF EXISTS "mindease legacy stress assessment consent guard" ON public.stress_assessments;
CREATE POLICY "mindease legacy stress assessment consent guard"
ON public.stress_assessments AS RESTRICTIVE FOR SELECT
USING (student_id = auth.uid() OR private.counselor_can_view_student(student_id));

DROP POLICY IF EXISTS "mindease legacy stress assessment active guard" ON public.stress_assessments;
CREATE POLICY "mindease legacy stress assessment active guard"
ON public.stress_assessments AS RESTRICTIVE FOR ALL
USING (private.is_active_user())
WITH CHECK (private.is_active_user());
