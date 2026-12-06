-- Add covering indexes for frequently filtered FK columns and RLS joins.
CREATE INDEX IF NOT EXISTS activity_logs_user_id_idx ON public.activity_logs(user_id);
CREATE INDEX IF NOT EXISTS activity_ratings_content_id_idx ON public.activity_ratings(content_id);
CREATE INDEX IF NOT EXISTS activity_ratings_user_id_idx ON public.activity_ratings(user_id);
CREATE INDEX IF NOT EXISTS appointments_counselor_id_idx ON public.appointments(counselor_id);
CREATE INDEX IF NOT EXISTS appointments_student_id_idx ON public.appointments(student_id);
CREATE INDEX IF NOT EXISTS counselor_notes_counselor_id_idx ON public.counselor_notes(counselor_id);
CREATE INDEX IF NOT EXISTS counselor_notes_student_id_idx ON public.counselor_notes(student_id);
CREATE INDEX IF NOT EXISTS diary_entries_user_id_idx ON public.diary_entries(user_id);
CREATE INDEX IF NOT EXISTS favorites_content_id_idx ON public.favorites(content_id);
CREATE INDEX IF NOT EXISTS notifications_user_id_idx ON public.notifications(user_id);
CREATE INDEX IF NOT EXISTS post_reports_reporter_id_idx ON public.post_reports(reporter_id);
CREATE INDEX IF NOT EXISTS reported_posts_author_id_idx ON public.reported_posts(author_id);
CREATE INDEX IF NOT EXISTS stress_assessments_student_id_idx ON public.stress_assessments(student_id);
CREATE INDEX IF NOT EXISTS stress_results_user_id_idx ON public.stress_results(user_id);
