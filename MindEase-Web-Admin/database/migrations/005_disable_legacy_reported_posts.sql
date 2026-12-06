-- Legacy public.reported_posts is unused; real moderation data lives in post_reports.
-- Keep the old table closed to every API role so no future client can accidentally expose it.
DROP POLICY IF EXISTS "mindease legacy reported_posts deny all" ON public.reported_posts;
CREATE POLICY "mindease legacy reported_posts deny all"
ON public.reported_posts FOR ALL
USING (FALSE)
WITH CHECK (FALSE);
