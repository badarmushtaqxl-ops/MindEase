-- MindEase RLS hardening (additive/restrictive; no table rows or existing policies are deleted).
-- Run only after 000_preflight_audit.sql confirms the expected schema and helper functions.

-- Role/activation helpers must reflect the current database profile, not stale client state.
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS boolean
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = auth.uid() AND role = 'admin' AND is_active = TRUE
  );
$$;

CREATE OR REPLACE FUNCTION public.is_counsellor()
RETURNS boolean
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = auth.uid() AND role IN ('counsellor', 'counselor') AND is_active = TRUE
  );
$$;

CREATE OR REPLACE FUNCTION public.my_role()
RETURNS text
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = ''
AS $$
  SELECT CASE WHEN is_active = TRUE THEN role ELSE NULL END
  FROM public.profiles
  WHERE id = auth.uid();
$$;

CREATE OR REPLACE FUNCTION public.my_is_active()
RETURNS boolean
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = ''
AS $$
  SELECT COALESCE((SELECT is_active FROM public.profiles WHERE id = auth.uid()), FALSE);
$$;

CREATE OR REPLACE FUNCTION public.counsellor_can_view(student UUID)
RETURNS boolean
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = ''
AS $$
  SELECT public.is_counsellor()
     AND EXISTS (
       SELECT 1 FROM public.profiles s
       WHERE s.id = student
         AND s.share_data_with_counsellor = TRUE
         AND s.is_active = TRUE
     )
     AND EXISTS (
       SELECT 1 FROM public.appointments a
       WHERE a.student_id = student AND a.counsellor_id = auth.uid()
     );
$$;

-- Public client registration may insert student profiles only. Trusted auth trigger
-- functions run as their owner and are not restricted by this client-facing policy.
DROP POLICY IF EXISTS "mindease student profile insert guard" ON public.profiles;
CREATE POLICY "mindease student profile insert guard"
  ON public.profiles
  AS RESTRICTIVE
  FOR INSERT
  WITH CHECK (id = auth.uid() AND role = 'student');

-- A disabled account must not continue reading or writing user-linked data through
-- an already-issued JWT. The profile itself remains readable for login error handling.
DROP POLICY IF EXISTS "mindease active account guard stress_assessments" ON public.stress_assessments;
CREATE POLICY "mindease active account guard stress_assessments"
  ON public.stress_assessments
  AS RESTRICTIVE
  FOR ALL
  USING (public.my_is_active() = TRUE)
  WITH CHECK (public.my_is_active() = TRUE);

DROP POLICY IF EXISTS "mindease active account guard daily_habits" ON public.daily_habits;
CREATE POLICY "mindease active account guard daily_habits"
  ON public.daily_habits
  AS RESTRICTIVE
  FOR ALL
  USING (public.my_is_active() = TRUE)
  WITH CHECK (public.my_is_active() = TRUE);

DROP POLICY IF EXISTS "mindease active account guard appointments" ON public.appointments;
CREATE POLICY "mindease active account guard appointments"
  ON public.appointments
  AS RESTRICTIVE
  FOR ALL
  USING (public.my_is_active() = TRUE)
  WITH CHECK (public.my_is_active() = TRUE);

DROP POLICY IF EXISTS "mindease active account guard notifications" ON public.notifications;
CREATE POLICY "mindease active account guard notifications"
  ON public.notifications
  AS RESTRICTIVE
  FOR ALL
  USING (public.my_is_active() = TRUE)
  WITH CHECK (public.my_is_active() = TRUE);

DROP POLICY IF EXISTS "mindease active account guard activity_ratings" ON public.activity_ratings;
CREATE POLICY "mindease active account guard activity_ratings"
  ON public.activity_ratings
  AS RESTRICTIVE
  FOR ALL
  USING (public.my_is_active() = TRUE)
  WITH CHECK (public.my_is_active() = TRUE);

DROP POLICY IF EXISTS "mindease active account guard content_favourites" ON public.content_favourites;
CREATE POLICY "mindease active account guard content_favourites"
  ON public.content_favourites
  AS RESTRICTIVE
  FOR ALL
  USING (public.my_is_active() = TRUE)
  WITH CHECK (public.my_is_active() = TRUE);

DROP POLICY IF EXISTS "mindease active account guard session_notes" ON public.session_notes;
CREATE POLICY "mindease active account guard session_notes"
  ON public.session_notes
  AS RESTRICTIVE
  FOR ALL
  USING (public.my_is_active() = TRUE)
  WITH CHECK (public.my_is_active() = TRUE);

DROP POLICY IF EXISTS "mindease active account guard device_tokens" ON public.device_tokens;
CREATE POLICY "mindease active account guard device_tokens"
  ON public.device_tokens
  AS RESTRICTIVE
  FOR ALL
  USING (public.my_is_active() = TRUE)
  WITH CHECK (public.my_is_active() = TRUE);

DROP POLICY IF EXISTS "mindease active account guard reported_posts" ON public.reported_posts;
CREATE POLICY "mindease active account guard reported_posts"
  ON public.reported_posts
  AS RESTRICTIVE
  FOR ALL
  USING (public.my_is_active() = TRUE)
  WITH CHECK (public.my_is_active() = TRUE);

DROP POLICY IF EXISTS "mindease active account guard activity_logs" ON public.activity_logs;
CREATE POLICY "mindease active account guard activity_logs"
  ON public.activity_logs
  AS RESTRICTIVE
  FOR ALL
  USING (public.my_is_active() = TRUE)
  WITH CHECK (public.my_is_active() = TRUE);

-- A counsellor may read habit logs only for a student who consented and has an appointment.
DROP POLICY IF EXISTS "mindease counsellors read shared habits" ON public.daily_habits;
CREATE POLICY "mindease counsellors read shared habits"
  ON public.daily_habits
  FOR SELECT
  USING (public.counsellor_can_view(student_id));

-- Restrict appointment creation to students booking an active counsellor.
DROP POLICY IF EXISTS "mindease appointment insert guard" ON public.appointments;
CREATE POLICY "mindease appointment insert guard"
  ON public.appointments
  AS RESTRICTIVE
  FOR INSERT
  WITH CHECK (
    student_id = auth.uid()
    AND public.my_role() = 'student'
    AND EXISTS (
      SELECT 1
      FROM public.profiles c
      WHERE c.id = counsellor_id
        AND c.role IN ('counsellor', 'counselor')
        AND c.is_active = TRUE
    )
  );

-- Prevent either appointment party from changing the other party, date, type, notes, or fee.
CREATE OR REPLACE FUNCTION public.guard_mindease_appointment_update()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
  IF public.is_admin() THEN
    RETURN NEW;
  END IF;

  IF OLD.student_id = auth.uid() THEN
    IF NEW.id IS DISTINCT FROM OLD.id
      OR NEW.student_id IS DISTINCT FROM OLD.student_id
      OR NEW.counsellor_id IS DISTINCT FROM OLD.counsellor_id
      OR NEW.date_str IS DISTINCT FROM OLD.date_str
      OR NEW.time_str IS DISTINCT FROM OLD.time_str
      OR NEW.session_type IS DISTINCT FROM OLD.session_type
      OR NEW.fee IS DISTINCT FROM OLD.fee
      OR NEW.notes IS DISTINCT FROM OLD.notes
      OR NEW.created_at IS DISTINCT FROM OLD.created_at
      OR OLD.status <> 'pending'
      OR NEW.status <> 'cancelled' THEN
      RAISE EXCEPTION 'Students may only cancel their own pending appointment.';
    END IF;
    RETURN NEW;
  END IF;

  IF OLD.counsellor_id = auth.uid() AND public.is_counsellor() THEN
    IF NEW.id IS DISTINCT FROM OLD.id
      OR NEW.student_id IS DISTINCT FROM OLD.student_id
      OR NEW.counsellor_id IS DISTINCT FROM OLD.counsellor_id
      OR NEW.date_str IS DISTINCT FROM OLD.date_str
      OR NEW.time_str IS DISTINCT FROM OLD.time_str
      OR NEW.session_type IS DISTINCT FROM OLD.session_type
      OR NEW.fee IS DISTINCT FROM OLD.fee
      OR NEW.notes IS DISTINCT FROM OLD.notes
      OR NEW.created_at IS DISTINCT FROM OLD.created_at THEN
      RAISE EXCEPTION 'Counsellors may only update the appointment status.';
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
  ON public.appointments
  AS RESTRICTIVE
  FOR UPDATE
  USING (
    public.is_admin()
    OR student_id = auth.uid()
    OR (counsellor_id = auth.uid() AND public.is_counsellor())
  )
  WITH CHECK (
    public.is_admin()
    OR student_id = auth.uid()
    OR (counsellor_id = auth.uid() AND public.is_counsellor())
  );

-- Notifications can only be sent between the two parties of an appointment.
DROP POLICY IF EXISTS "mindease notification insert guard" ON public.notifications;
CREATE POLICY "mindease notification insert guard"
  ON public.notifications
  AS RESTRICTIVE
  FOR INSERT
  WITH CHECK (
    public.is_admin()
    OR (
      auth.uid() IS NOT NULL
      AND user_id <> auth.uid()
      AND EXISTS (
        SELECT 1
        FROM public.appointments a
        WHERE (a.student_id = auth.uid() AND a.counsellor_id = user_id)
           OR (a.counsellor_id = auth.uid() AND a.student_id = user_id)
      )
    )
  );

-- A recipient may only mark their own notification as read; they cannot rewrite its content or owner.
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
    RAISE EXCEPTION 'Notification content cannot be changed by the recipient.';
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
  ON public.notifications
  AS RESTRICTIVE
  FOR UPDATE
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

-- Private notes remain visible only to their authoring counsellor and only for an assigned student.
DROP POLICY IF EXISTS "mindease session notes assignment guard" ON public.session_notes;
CREATE POLICY "mindease session notes assignment guard"
  ON public.session_notes
  AS RESTRICTIVE
  FOR ALL
  USING (
    counsellor_id = auth.uid()
    AND public.is_counsellor()
    AND EXISTS (
      SELECT 1 FROM public.appointments a
      WHERE a.student_id = session_notes.student_id
        AND a.counsellor_id = auth.uid()
    )
  )
  WITH CHECK (
    counsellor_id = auth.uid()
    AND public.is_counsellor()
    AND EXISTS (
      SELECT 1 FROM public.appointments a
      WHERE a.student_id = session_notes.student_id
        AND a.counsellor_id = auth.uid()
    )
  );

REVOKE ALL ON FUNCTION public.guard_mindease_appointment_update() FROM PUBLIC, anon, authenticated;
REVOKE ALL ON FUNCTION public.guard_mindease_notification_update() FROM PUBLIC, anon, authenticated;
