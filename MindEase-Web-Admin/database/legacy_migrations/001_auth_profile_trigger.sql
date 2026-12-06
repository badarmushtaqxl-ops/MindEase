-- MindEase: trusted profile creation for new Supabase Auth users.
-- ADDITIVE migration: does not drop policies, alter existing rows, or delete data.
-- Run only after reviewing database/migrations/000_preflight_audit.sql output.

CREATE OR REPLACE FUNCTION public.handle_new_mindease_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_role text;
  v_share boolean := false;
BEGIN
  -- app_metadata is writable only by trusted server/admin operations. Never
  -- accept a privileged role from user_metadata supplied by public sign-up.
  v_role := CASE lower(COALESCE(NEW.raw_app_meta_data ->> 'mindease_role', ''))
    WHEN 'admin' THEN 'admin'
    WHEN 'counsellor' THEN 'counsellor'
    WHEN 'counselor' THEN 'counsellor'
    ELSE 'student'
  END;

  IF lower(COALESCE(NEW.raw_user_meta_data ->> 'share_data_with_counsellor', 'false')) = 'true' THEN
    v_share := true;
  END IF;

  INSERT INTO public.profiles (
    id, email, full_name, role, department, title,
    share_data_with_counsellor, is_active
  ) VALUES (
    NEW.id,
    COALESCE(NEW.email, ''),
    COALESCE(NULLIF(NEW.raw_user_meta_data ->> 'full_name', ''), split_part(COALESCE(NEW.email, 'Student'), '@', 1)),
    v_role,
    NULLIF(NEW.raw_user_meta_data ->> 'department', ''),
    NULLIF(NEW.raw_app_meta_data ->> 'mindease_title', ''),
    CASE WHEN v_role = 'student' THEN v_share ELSE false END,
    CASE WHEN v_role = 'counsellor' THEN false ELSE true END
  )
  ON CONFLICT (id) DO NOTHING;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created_mindease ON auth.users;
CREATE TRIGGER on_auth_user_created_mindease
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_mindease_user();

REVOKE ALL ON FUNCTION public.handle_new_mindease_user() FROM PUBLIC, anon, authenticated;

COMMENT ON FUNCTION public.handle_new_mindease_user() IS
  'Creates a MindEase profile for a new Supabase Auth user; public signups are always students, trusted app_metadata may provision staff.';
