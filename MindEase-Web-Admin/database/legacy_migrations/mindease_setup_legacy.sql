-- IMPORTANT SAFETY NOTICE FOR EXISTING PROJECTS:
-- This is the legacy full setup script. Its RLS section drops existing policies
-- on several tables before recreating them. Do NOT rerun it blindly on a
-- populated Supabase project. First run database/migrations/000_preflight_audit.sql
-- and use reviewed, additive migrations for the live schema.
-- See database/migrations/README.md.

-- ============================================================================
-- MindEase: Student Stress Detection, Management and Recovery System
-- Supabase PostgreSQL Schema Definition (FYP Database Architecture)
-- ============================================================================

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- 1. PROFILES TABLE (Role-Based Access: student, counsellor, admin)
CREATE TABLE IF NOT EXISTS public.profiles (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    email TEXT UNIQUE NOT NULL,
    full_name TEXT NOT NULL,
    role TEXT NOT NULL CHECK (role IN ('admin', 'student', 'counsellor', 'counselor')),
    title TEXT, -- e.g. "Dr. Sadia Rauf" or "Student"
    department TEXT, -- e.g. "Computer Science"
    avatar_url TEXT,
    share_data_with_counsellor BOOLEAN DEFAULT FALSE,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- 2. STRESS ASSESSMENTS TABLE (Privacy-Preserved Score Storage)
CREATE TABLE IF NOT EXISTS public.stress_assessments (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    student_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    score INTEGER NOT NULL CHECK (score >= 0 AND score <= 100),
    category TEXT NOT NULL CHECK (category IN ('Low', 'Moderate', 'High')),
    factors JSONB DEFAULT '[]'::jsonb,
    notes TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- 3. DAILY HABITS TABLE (Sleep, Screen Time, Steps Tracker)
CREATE TABLE IF NOT EXISTS public.daily_habits (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    student_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    date DATE NOT NULL DEFAULT CURRENT_DATE,
    sleep_hours NUMERIC(3, 1) DEFAULT 0.0 CHECK (sleep_hours >= 0 AND sleep_hours <= 24),
    screen_time_hours NUMERIC(3, 1) DEFAULT 0.0 CHECK (screen_time_hours >= 0 AND screen_time_hours <= 24),
    step_count INTEGER DEFAULT 0 CHECK (step_count >= 0),
    water_glasses INTEGER DEFAULT 0,
    mood_rating INTEGER CHECK (mood_rating BETWEEN 1 AND 5),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL,
    UNIQUE(student_id, date)
);

-- 4. APPOINTMENTS TABLE (Counselling Bookings & State Machine)
CREATE TABLE IF NOT EXISTS public.appointments (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    student_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    counsellor_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    date_str TEXT NOT NULL, -- e.g. "Wed 26 Nov"
    time_str TEXT NOT NULL, -- e.g. "10:00"
    session_type TEXT NOT NULL CHECK (session_type IN ('video', 'voice', 'chat', 'in-person')),
    fee TEXT DEFAULT 'Free',
    status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'confirmed', 'completed', 'cancelled')),
    notes TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- 5. REPORTED POSTS TABLE (Content Moderation without Accessing Private Diaries)
CREATE TABLE IF NOT EXISTS public.reported_posts (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    author_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    reported_by TEXT NOT NULL,
    reason TEXT NOT NULL,
    content_snippet TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'reviewed', 'dismissed')),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- 6. ACTIVITY LOGS (Admin Audit Trail)
CREATE TABLE IF NOT EXISTS public.activity_logs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    message TEXT NOT NULL,
    category TEXT NOT NULL CHECK (category IN ('auth', 'assessment', 'appointment', 'system')),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- 7. CONTENT ITEMS (Module 6: Recommendations & Wellness Media Library)
CREATE TABLE IF NOT EXISTS public.content_items (
    id TEXT PRIMARY KEY DEFAULT gen_random_uuid()::text,
    title TEXT NOT NULL,
    type TEXT NOT NULL CHECK (type IN ('exercise', 'recitation', 'music', 'story', 'video')),
    language TEXT DEFAULT 'English',
    duration_minutes INTEGER NOT NULL DEFAULT 5,
    url TEXT NOT NULL,
    thumbnail TEXT,
    tags TEXT[] DEFAULT '{}',
    target_stress_level TEXT[] DEFAULT '{}',
    description TEXT,
    avg_improvement NUMERIC(3, 1) DEFAULT 2.0,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- 8. ACTIVITY RATINGS (Before/After 1-10 Stress Rating Sliders)
CREATE TABLE IF NOT EXISTS public.activity_ratings (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
    content_id TEXT NOT NULL,
    before_rating INTEGER NOT NULL CHECK (before_rating BETWEEN 1 AND 10),
    after_rating INTEGER NOT NULL CHECK (after_rating BETWEEN 1 AND 10),
    drop_score INTEGER NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- 9. NOTIFICATIONS TABLE (Student & Counsellor Appointment Alerts)
CREATE TABLE IF NOT EXISTS public.notifications (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    title TEXT NOT NULL,
    body TEXT,
    is_read BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- 10. DEVICE TOKENS (optional push notifications: one row per phone)
CREATE TABLE IF NOT EXISTS public.device_tokens (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    token TEXT UNIQUE NOT NULL,
    platform TEXT DEFAULT 'android',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- ============================================================================
-- UPGRADE OLDER PROJECTS (safe to run on a new project too)
-- ============================================================================
DO $$
BEGIN
  -- older versions called the profile name column "name"
  IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'profiles' AND column_name = 'name')
     AND NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'profiles' AND column_name = 'full_name') THEN
    ALTER TABLE public.profiles RENAME COLUMN name TO full_name;
  END IF;

  -- older versions used UUID ids for library items, the app uses text ids such as "cnt-1"
  IF (SELECT data_type FROM information_schema.columns WHERE table_schema = 'public' AND table_name = 'content_items' AND column_name = 'id') = 'uuid' THEN
    ALTER TABLE public.content_items ALTER COLUMN id DROP DEFAULT;
    ALTER TABLE public.content_items ALTER COLUMN id TYPE TEXT USING id::text;
    ALTER TABLE public.content_items ALTER COLUMN id SET DEFAULT gen_random_uuid()::text;
  END IF;
END $$;

-- ============================================================================
-- ROW LEVEL SECURITY
-- ============================================================================
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.stress_assessments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.daily_habits ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.appointments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.reported_posts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.activity_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.content_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.activity_ratings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.device_tokens ENABLE ROW LEVEL SECURITY;

-- Start from a clean slate: remove every old policy on these tables so that no
-- older, more permissive policy survives. The policies below are recreated.
DO $$
DECLARE r RECORD;
BEGIN
  FOR r IN
    SELECT tablename, policyname FROM pg_policies
    WHERE schemaname = 'public'
      AND tablename IN ('profiles','stress_assessments','daily_habits','appointments','reported_posts',
                        'activity_logs','content_items','activity_ratings','notifications','device_tokens')
  LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.%I', r.policyname, r.tablename);
  END LOOP;
END $$;

-- Helper functions (SECURITY DEFINER so policies on "profiles" cannot recurse)
CREATE OR REPLACE FUNCTION public.is_admin() RETURNS boolean
LANGUAGE sql SECURITY DEFINER STABLE SET search_path = public AS $$
  SELECT EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin');
$$;

CREATE OR REPLACE FUNCTION public.is_counsellor() RETURNS boolean
LANGUAGE sql SECURITY DEFINER STABLE SET search_path = public AS $$
  SELECT EXISTS (SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role IN ('counsellor', 'counselor'));
$$;

-- A counsellor may see a student's results only if the student agreed to share
-- them AND the student has an appointment with that counsellor.
CREATE OR REPLACE FUNCTION public.counsellor_can_view(student UUID) RETURNS boolean
LANGUAGE sql SECURITY DEFINER STABLE SET search_path = public AS $$
  SELECT EXISTS (SELECT 1 FROM public.profiles me WHERE me.id = auth.uid() AND me.role IN ('counsellor', 'counselor'))
     AND EXISTS (SELECT 1 FROM public.profiles s WHERE s.id = student AND s.share_data_with_counsellor = TRUE)
     AND EXISTS (SELECT 1 FROM public.appointments a WHERE a.student_id = student AND a.counsellor_id = auth.uid());
$$;

CREATE OR REPLACE FUNCTION public.my_role() RETURNS text
LANGUAGE sql SECURITY DEFINER STABLE SET search_path = public AS $$
  SELECT role FROM public.profiles WHERE id = auth.uid();
$$;

CREATE OR REPLACE FUNCTION public.my_is_active() RETURNS boolean
LANGUAGE sql SECURITY DEFINER STABLE SET search_path = public AS $$
  SELECT is_active FROM public.profiles WHERE id = auth.uid();
$$;

-- ---------------------------------------------------------------- profiles
-- Everyone signed in can see counsellor profiles (needed for booking).
-- Students are visible only to themselves, to admins, and to counsellors they have booked with.
CREATE POLICY "profiles read" ON public.profiles FOR SELECT USING (
  id = auth.uid()
  OR public.is_admin()
  OR role IN ('counsellor', 'counselor')
  OR (public.is_counsellor() AND EXISTS (
        SELECT 1 FROM public.appointments a
        WHERE a.student_id = profiles.id AND a.counsellor_id = auth.uid()))
);
-- Nobody can sign up as an admin.
CREATE POLICY "no self admin" ON public.profiles FOR INSERT
WITH CHECK (id = auth.uid() AND role IN ('student', 'counsellor', 'counselor'));
-- Users edit their own profile but cannot change their role or re-activate themselves.
CREATE POLICY "own profile update" ON public.profiles FOR UPDATE
USING (id = auth.uid())
WITH CHECK (id = auth.uid() AND role = public.my_role() AND is_active IS NOT DISTINCT FROM public.my_is_active());
-- Admins manage accounts.
CREATE POLICY "admins update profiles" ON public.profiles FOR UPDATE USING (public.is_admin());
CREATE POLICY "admins delete profiles" ON public.profiles FOR DELETE USING (public.is_admin());

-- ------------------------------------------------------- stress_assessments
-- Students write and read their own results. Counsellors read only results the student chose to share
-- and only for students they have an appointment with.
-- Admins have no access to individual results.
CREATE POLICY "students insert own assessments" ON public.stress_assessments FOR INSERT WITH CHECK (student_id = auth.uid());
CREATE POLICY "students read own assessments" ON public.stress_assessments FOR SELECT USING (student_id = auth.uid());
CREATE POLICY "counsellors read shared assessments" ON public.stress_assessments FOR SELECT
USING (public.counsellor_can_view(student_id));

-- ------------------------------------------------------------ daily_habits
CREATE POLICY "own habits" ON public.daily_habits FOR ALL
USING (student_id = auth.uid()) WITH CHECK (student_id = auth.uid());

-- ------------------------------------------------------------ appointments
CREATE POLICY "appointments read" ON public.appointments FOR SELECT
USING (student_id = auth.uid() OR counsellor_id = auth.uid() OR public.is_admin());
CREATE POLICY "students book" ON public.appointments FOR INSERT WITH CHECK (student_id = auth.uid());
CREATE POLICY "appointments update" ON public.appointments FOR UPDATE
USING (student_id = auth.uid() OR counsellor_id = auth.uid() OR public.is_admin());

-- ---------------------------------------------------------- reported_posts
CREATE POLICY "anyone signed in can report" ON public.reported_posts FOR INSERT WITH CHECK (auth.uid() IS NOT NULL);
CREATE POLICY "admins manage reports" ON public.reported_posts FOR ALL USING (public.is_admin()) WITH CHECK (public.is_admin());

-- ----------------------------------------------------------- activity_logs
CREATE POLICY "signed in can log" ON public.activity_logs FOR INSERT WITH CHECK (auth.uid() IS NOT NULL);
CREATE POLICY "admins read logs" ON public.activity_logs FOR SELECT USING (public.is_admin());

-- ----------------------------------------------------------- content_items
CREATE POLICY "Public read wellness content" ON public.content_items FOR SELECT USING (true);
CREATE POLICY "Admins manage content" ON public.content_items FOR ALL
USING (public.is_admin()) WITH CHECK (public.is_admin());

-- -------------------------------------------------------- activity_ratings
CREATE POLICY "own ratings insert" ON public.activity_ratings FOR INSERT WITH CHECK (user_id = auth.uid());
CREATE POLICY "own ratings read" ON public.activity_ratings FOR SELECT USING (user_id = auth.uid());

-- ----------------------------------------------------------- notifications
CREATE POLICY "read own notifications" ON public.notifications FOR SELECT USING (user_id = auth.uid());
CREATE POLICY "update own notifications" ON public.notifications FOR UPDATE USING (user_id = auth.uid());
CREATE POLICY "send notifications" ON public.notifications FOR INSERT WITH CHECK (auth.uid() IS NOT NULL);

-- ----------------------------------------------------------- device_tokens
CREATE POLICY "own tokens select" ON public.device_tokens FOR SELECT USING (user_id = auth.uid());
CREATE POLICY "own tokens insert" ON public.device_tokens FOR INSERT WITH CHECK (user_id = auth.uid());
CREATE POLICY "own tokens update" ON public.device_tokens FOR UPDATE USING (user_id = auth.uid());
CREATE POLICY "own tokens delete" ON public.device_tokens FOR DELETE USING (user_id = auth.uid());

-- ============================================================================
-- MODULE 3, 6, 9, 10 MIGRATIONS & RPCs
-- ============================================================================

-- Step 2: Module 3 (skipped habits = NULL, assessment kind & sub_scores)
ALTER TABLE public.daily_habits
  ALTER COLUMN sleep_hours DROP DEFAULT,
  ALTER COLUMN sleep_hours SET DEFAULT NULL,
  ALTER COLUMN screen_time_hours DROP DEFAULT,
  ALTER COLUMN screen_time_hours SET DEFAULT NULL,
  ALTER COLUMN step_count DROP DEFAULT,
  ALTER COLUMN step_count SET DEFAULT NULL;

ALTER TABLE public.stress_assessments
  ADD COLUMN IF NOT EXISTS kind TEXT NOT NULL DEFAULT 'combined' CHECK (kind IN ('questionnaire', 'combined')),
  ADD COLUMN IF NOT EXISTS sub_scores JSONB;

-- Optional counsellor fee on profiles (Step 5)
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS fee TEXT DEFAULT 'Free';

-- Step 3: Module 6 (content_favourites & community avg improvement RPC)
CREATE TABLE IF NOT EXISTS public.content_favourites (
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE,
  content_id TEXT REFERENCES public.content_items(id) ON DELETE CASCADE,
  PRIMARY KEY (user_id, content_id)
);

ALTER TABLE public.content_favourites ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "own favs" ON public.content_favourites;
CREATE POLICY "own favs" ON public.content_favourites FOR ALL
  USING (user_id = auth.uid()) WITH CHECK (user_id = auth.uid());

CREATE OR REPLACE FUNCTION public.content_avg_improvement()
RETURNS TABLE(content_id TEXT, avg_drop NUMERIC, n BIGINT)
LANGUAGE sql SECURITY DEFINER SET search_path = public AS $$
  SELECT content_id, ROUND(AVG(drop_score), 1), COUNT(*)
  FROM public.activity_ratings
  GROUP BY content_id;
$$;

-- Step 4: Module 10 (Admin aggregate-only RPCs)
CREATE OR REPLACE FUNCTION public.admin_stress_distribution()
RETURNS TABLE(category TEXT, n BIGINT)
LANGUAGE sql SECURITY DEFINER SET search_path = public AS $$
  SELECT category, COUNT(*)
  FROM public.stress_assessments
  WHERE public.is_admin()
  GROUP BY category;
$$;

CREATE OR REPLACE FUNCTION public.admin_daily_active(days INT DEFAULT 7)
RETURNS TABLE(day DATE, students BIGINT)
LANGUAGE sql SECURITY DEFINER SET search_path = public AS $$
  SELECT d, COUNT(DISTINCT sid)
  FROM (
    SELECT student_id AS sid, created_at::date AS d FROM public.stress_assessments
    UNION ALL
    SELECT student_id, date FROM public.daily_habits
  ) t
  WHERE public.is_admin() AND d >= CURRENT_DATE - days
  GROUP BY d
  ORDER BY d;
$$;

CREATE OR REPLACE FUNCTION public.admin_content_stats()
RETURNS TABLE(content_id TEXT, avg_drop NUMERIC, n BIGINT)
LANGUAGE sql SECURITY DEFINER SET search_path = public AS $$
  SELECT content_id, ROUND(AVG(drop_score), 1), COUNT(*)
  FROM public.activity_ratings
  WHERE public.is_admin()
  GROUP BY content_id;
$$;

-- Step 5: Counsellor private session notes
CREATE TABLE IF NOT EXISTS public.session_notes (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  counsellor_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  student_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  text TEXT NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL,
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

ALTER TABLE public.session_notes ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "counsellor own notes" ON public.session_notes;
CREATE POLICY "counsellor own notes" ON public.session_notes FOR ALL
  USING (counsellor_id = auth.uid() AND public.is_counsellor())
  WITH CHECK (counsellor_id = auth.uid() AND public.is_counsellor());
