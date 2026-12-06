-- MindEase live RLS hardening based on the actual project schema.
-- This migration only adds/replaces named policies and triggers; it does not delete rows.

-- Rebuild profile read/update policies with active-role checks.
DROP POLICY IF EXISTS "profiles read" ON public.profiles;
CREATE POLICY "profiles read"
  ON public.profiles FOR SELECT
  USING (
    id = auth.uid()
    OR (role = 'counselor' AND is_active = TRUE)
    OR private.is_admin()
    OR (
      private.is_counselor()
      AND share_data_with_counsellor = TRUE
      AND EXISTS (
        SELECT 1 FROM public.appointments a
        WHERE a.counselor_id = auth.uid()
          AND a.student_id = profiles.id
          AND a.status IN ('pending', 'confirmed', 'completed')
      )
    )
  );

DROP POLICY IF EXISTS "profiles admin update" ON public.profiles;
CREATE POLICY "profiles admin update"
  ON public.profiles FOR UPDATE
  USING (private.is_admin())
  WITH CHECK (private.is_admin());

DROP POLICY IF EXISTS "profiles own update" ON public.profiles;
CREATE POLICY "profiles own update"
  ON public.profiles FOR UPDATE
  USING (id = auth.uid() AND private.is_active_user())
  WITH CHECK (
    id = auth.uid()
    AND role = private.my_role()
    AND is_active = private.is_active_user()
  );

-- Content remains readable when active; only an active admin may manage the library.
DROP POLICY IF EXISTS "library read" ON public.content_items;
CREATE POLICY "library read"
  ON public.content_items FOR SELECT
  USING (is_active = TRUE OR private.is_admin());

DROP POLICY IF EXISTS "library admin write" ON public.content_items;
CREATE POLICY "library admin write"
  ON public.content_items FOR ALL
  USING (private.is_admin())
  WITH CHECK (private.is_admin());

-- Admin may read appointments, but only active parties may read/write their own rows.
DROP POLICY IF EXISTS "appointments read" ON public.appointments;
CREATE POLICY "appointments read"
  ON public.appointments FOR SELECT
  USING (
    private.is_admin()
    OR student_id = auth.uid()
    OR (counselor_id = auth.uid() AND private.is_counselor())
  );

DROP POLICY IF EXISTS "appointments student create" ON public.appointments;
CREATE POLICY "appointments student create"
  ON public.appointments FOR INSERT
  WITH CHECK (
    student_id = auth.uid()
    AND private.my_role() = 'student'
    AND EXISTS (
      SELECT 1 FROM public.profiles c
      WHERE c.id = counselor_id
        AND c.role = 'counselor'
        AND c.is_active = TRUE
    )
  );

-- Prevent appointment parties from changing identities, schedule, fee, sharing consent, or notes.
CREATE OR REPLACE FUNCTION public.guard_mindease_appointment_update()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
  IF private.is_admin() THEN
    RETURN NEW;
  END IF;

  IF OLD.student_id = auth.uid() THEN
    IF NEW.id IS DISTINCT FROM OLD.id
      OR NEW.student_id IS DISTINCT FROM OLD.student_id
      OR NEW.counselor_id IS DISTINCT FROM OLD.counselor_id
      OR NEW.scheduled_at IS DISTINCT FROM OLD.scheduled_at
      OR NEW.mode IS DISTINCT FROM OLD.mode
      OR NEW.fee_pkr IS DISTINCT FROM OLD.fee_pkr
      OR NEW.share_results IS DISTINCT FROM OLD.share_results
      OR NEW.notes IS DISTINCT FROM OLD.notes
      OR NEW.created_at IS DISTINCT FROM OLD.created_at
      OR OLD.status NOT IN ('pending', 'confirmed')
      OR NEW.status <> 'cancelled' THEN
      RAISE EXCEPTION 'Students may only cancel their own pending or confirmed appointment.';
    END IF;
    RETURN NEW;
  END IF;

  IF OLD.counselor_id = auth.uid() AND private.is_counselor() THEN
    IF NEW.id IS DISTINCT FROM OLD.id
      OR NEW.student_id IS DISTINCT FROM OLD.student_id
      OR NEW.counselor_id IS DISTINCT FROM OLD.counselor_id
      OR NEW.scheduled_at IS DISTINCT FROM OLD.scheduled_at
      OR NEW.mode IS DISTINCT FROM OLD.mode
      OR NEW.fee_pkr IS DISTINCT FROM OLD.fee_pkr
      OR NEW.share_results IS DISTINCT FROM OLD.share_results
      OR NEW.notes IS DISTINCT FROM OLD.notes
      OR NEW.created_at IS DISTINCT FROM OLD.created_at THEN
      RAISE EXCEPTION 'Counsellors may only update appointment status.';
    END IF;
    IF NOT (
      (OLD.status = 'pending' AND NEW.status IN ('confirmed', 'cancelled'))
      OR (OLD.status = 'confirmed' AND NEW.status IN ('completed', 'cancelled'))
    ) THEN
      RAISE EXCEPTION 'Invalid appointment status transition.';
    END IF;
    RETURN NEW;
  END IF;

  RAISE EXCEPTION 'You are not allowed to update this appointment.';
END;
$$;

DROP TRIGGER IF EXISTS mindease_guard_appointment_update ON public.appointments;
CREATE TRIGGER mindease_guard_appointment_update
  BEFORE UPDATE ON public.appointments
  FOR EACH ROW EXECUTE FUNCTION public.guard_mindease_appointment_update();

DROP POLICY IF EXISTS "mindease appointment update guard" ON public.appointments;
CREATE POLICY "mindease appointment update guard"
  ON public.appointments AS RESTRICTIVE FOR UPDATE
  USING (
    private.is_admin()
    OR student_id = auth.uid()
    OR (counselor_id = auth.uid() AND private.is_counselor())
  )
  WITH CHECK (
    private.is_admin()
    OR student_id = auth.uid()
    OR (counselor_id = auth.uid() AND private.is_counselor())
  );

-- Counsellors can read only consented habit logs for students assigned by appointment.
DROP POLICY IF EXISTS "mindease counselor reads shared habit logs" ON public.habit_logs;
CREATE POLICY "mindease counselor reads shared habit logs"
  ON public.habit_logs FOR SELECT
  USING (private.counselor_can_view_student(user_id));

-- Stress results require both the student's global consent and appointment-level sharing.
DROP POLICY IF EXISTS "mindease counselor stress result consent guard" ON public.stress_results;
CREATE POLICY "mindease counselor stress result consent guard"
  ON public.stress_results AS RESTRICTIVE FOR SELECT
  USING (
    user_id = auth.uid()
    OR (
      private.counselor_can_view_student(user_id)
      AND EXISTS (
        SELECT 1 FROM public.appointments a
        WHERE a.student_id = stress_results.user_id
          AND a.counselor_id = auth.uid()
          AND a.share_results = TRUE
          AND a.status IN ('pending', 'confirmed', 'completed')
      )
    )
  );

-- Private counsellor notes are limited to the counsellor's assigned students.
DROP POLICY IF EXISTS "mindease counselor notes assignment guard" ON public.counselor_notes;
CREATE POLICY "mindease counselor notes assignment guard"
  ON public.counselor_notes AS RESTRICTIVE FOR ALL
  USING (
    counselor_id = auth.uid()
    AND private.is_counselor()
    AND EXISTS (
      SELECT 1 FROM public.appointments a
      WHERE a.student_id = counselor_notes.student_id
        AND a.counselor_id = auth.uid()
    )
  )
  WITH CHECK (
    counselor_id = auth.uid()
    AND private.is_counselor()
    AND EXISTS (
      SELECT 1 FROM public.appointments a
      WHERE a.student_id = counselor_notes.student_id
        AND a.counselor_id = auth.uid()
    )
  );

-- Notifications can only be sent between parties with an appointment relationship.
DROP POLICY IF EXISTS "mindease notification insert guard" ON public.notifications;
CREATE POLICY "mindease notification insert guard"
  ON public.notifications AS RESTRICTIVE FOR INSERT
  WITH CHECK (
    auth.uid() IS NOT NULL
    AND private.is_active_user()
    AND user_id <> auth.uid()
    AND EXISTS (
      SELECT 1 FROM public.appointments a
      WHERE (a.student_id = auth.uid() AND a.counselor_id = user_id)
         OR (a.counselor_id = auth.uid() AND a.student_id = user_id)
    )
  );

CREATE OR REPLACE FUNCTION public.guard_mindease_notification_update()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
  IF NEW.id IS DISTINCT FROM OLD.id
    OR NEW.user_id IS DISTINCT FROM OLD.user_id
    OR NEW.title IS DISTINCT FROM OLD.title
    OR NEW.body IS DISTINCT FROM OLD.body
    OR NEW.created_at IS DISTINCT FROM OLD.created_at THEN
    RAISE EXCEPTION 'Notification content cannot be changed by its recipient.';
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS mindease_guard_notification_update ON public.notifications;
CREATE TRIGGER mindease_guard_notification_update
  BEFORE UPDATE ON public.notifications
  FOR EACH ROW EXECUTE FUNCTION public.guard_mindease_notification_update();

DROP POLICY IF EXISTS "mindease notification update guard" ON public.notifications;
CREATE POLICY "mindease notification update guard"
  ON public.notifications AS RESTRICTIVE FOR UPDATE
  USING (user_id = auth.uid() AND private.is_active_user())
  WITH CHECK (user_id = auth.uid() AND private.is_active_user());

-- The legacy stress_assessments table is currently empty, but keep its old
-- counsellor policy from bypassing assignment checks if legacy rows are ever added.
DROP POLICY IF EXISTS "mindease legacy stress assessment consent guard" ON public.stress_assessments;
CREATE POLICY "mindease legacy stress assessment consent guard"
  ON public.stress_assessments AS RESTRICTIVE FOR SELECT
  USING (student_id = auth.uid() OR private.counselor_can_view_student(student_id));

DROP POLICY IF EXISTS "mindease legacy stress assessment active guard" ON public.stress_assessments;
CREATE POLICY "mindease legacy stress assessment active guard"
  ON public.stress_assessments AS RESTRICTIVE FOR ALL
  USING (private.is_active_user()) WITH CHECK (private.is_active_user());

-- Admin can see sanitized event logs; each active user may write only their own event.
DROP POLICY IF EXISTS "mindease activity logs admin read" ON public.activity_logs;
CREATE POLICY "mindease activity logs admin read"
  ON public.activity_logs FOR SELECT
  USING (private.is_admin());

DROP POLICY IF EXISTS "mindease activity logs insert own" ON public.activity_logs;
CREATE POLICY "mindease activity logs insert own"
  ON public.activity_logs FOR INSERT
  WITH CHECK (user_id = auth.uid() AND private.is_active_user());

-- Admin-only moderation of reports uses the real post_reports table.
DROP POLICY IF EXISTS "report admin read" ON public.post_reports;
CREATE POLICY "report admin read"
  ON public.post_reports FOR SELECT
  USING (private.is_admin());

DROP POLICY IF EXISTS "report admin update" ON public.post_reports;
CREATE POLICY "report admin update"
  ON public.post_reports FOR UPDATE
  USING (private.is_admin())
  WITH CHECK (private.is_admin());

-- Restrictive active-account guards prevent disabled accounts using old JWTs.
DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY[
    'stress_results','habit_logs','diary_entries','favorites','activity_ratings',
    'appointments','counselor_notes','notifications','post_reports','activity_logs'
  ] LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', 'mindease active account guard ' || t, t);
    EXECUTE format(
      'CREATE POLICY %I ON public.%I AS RESTRICTIVE FOR ALL USING (private.is_active_user()) WITH CHECK (private.is_active_user())',
      'mindease active account guard ' || t, t
    );
  END LOOP;
END $$;

REVOKE ALL ON FUNCTION public.is_admin() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.guard_mindease_appointment_update() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.guard_mindease_notification_update() FROM PUBLIC, anon, authenticated;
