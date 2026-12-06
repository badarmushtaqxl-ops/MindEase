-- MindEase live schema compatibility + safe profile creation.
-- Additive only: no table or existing row is deleted.

ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS email text,
  ADD COLUMN IF NOT EXISTS department text,
  ADD COLUMN IF NOT EXISTS title text;

-- Backfill existing profile emails from Supabase Auth without changing identities.
UPDATE public.profiles p
SET email = u.email
FROM auth.users u
WHERE p.id = u.id
  AND (p.email IS NULL OR p.email = '');

ALTER TABLE public.content_items
  ADD COLUMN IF NOT EXISTS thumbnail text,
  ADD COLUMN IF NOT EXISTS target_stress_level text[] NOT NULL DEFAULT '{}',
  ADD COLUMN IF NOT EXISTS description text NOT NULL DEFAULT '';

ALTER TABLE public.stress_results
  ADD COLUMN IF NOT EXISTS kind text NOT NULL DEFAULT 'combined',
  ADD COLUMN IF NOT EXISTS factors jsonb NOT NULL DEFAULT '[]'::jsonb,
  ADD COLUMN IF NOT EXISTS sub_scores jsonb;

ALTER TABLE public.appointments
  ADD COLUMN IF NOT EXISTS notes text;

ALTER TABLE public.counselor_notes
  ADD COLUMN IF NOT EXISTS updated_at timestamptz NOT NULL DEFAULT now();

ALTER TABLE public.activity_logs
  ADD COLUMN IF NOT EXISTS user_id uuid REFERENCES public.profiles(id) ON DELETE SET NULL;

-- Replace the existing auth.users trigger function. Public signups always become
-- students. Only trusted app_metadata (not user_metadata) can provision staff roles.
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_role text;
  v_share boolean := false;
BEGIN
  v_role := CASE lower(COALESCE(NEW.raw_app_meta_data ->> 'mindease_role', ''))
    WHEN 'admin' THEN 'admin'
    WHEN 'counselor' THEN 'counselor'
    WHEN 'counsellor' THEN 'counselor'
    ELSE 'student'
  END;

  v_share := lower(COALESCE(NEW.raw_user_meta_data ->> 'share_data_with_counsellor', 'false')) = 'true';

  INSERT INTO public.profiles (
    id, email, full_name, role, department, title,
    share_data_with_counsellor, is_active
  ) VALUES (
    NEW.id,
    NEW.email,
    COALESCE(NULLIF(NEW.raw_user_meta_data ->> 'full_name', ''), split_part(COALESCE(NEW.email, 'Student'), '@', 1)),
    v_role,
    NULLIF(NEW.raw_user_meta_data ->> 'department', ''),
    NULLIF(NEW.raw_app_meta_data ->> 'mindease_title', ''),
    CASE WHEN v_role = 'student' THEN v_share ELSE false END,
    CASE WHEN v_role = 'counselor' THEN false ELSE true END
  )
  ON CONFLICT (id) DO NOTHING;

  RETURN NEW;
END;
$$;

-- The function is called by the existing auth.users trigger only, never as an RPC.
REVOKE ALL ON FUNCTION public.handle_new_user() FROM PUBLIC, anon, authenticated;
