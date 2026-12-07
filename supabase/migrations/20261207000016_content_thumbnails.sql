-- M10 admin portal: a thumbnail picture per content item (Umayya's React
-- content manager had image upload). Kept IN the database (bytea, at most
-- 1 MB, PNG / JPEG / WebP checked by the backend from the file's first
-- bytes) so the whole app keeps one door to the data (FastAPI, rule 9) and
-- needs no public storage bucket. Moving to Supabase Storage later is an
-- open option (DECISIONS 2026-12-07).

create table app.content_thumbnails (
  content_id uuid primary key references app.content_items (id) on delete cascade,
  mime       text not null check (mime in ('image/png', 'image/jpeg', 'image/webp')),
  bytes      bytea not null check (octet_length(bytes) between 1 and 1048576),
  updated_at timestamptz not null default now()
);

alter table app.content_thumbnails enable row level security;
alter table app.content_thumbnails force  row level security;

-- Every logged-in user may see a picture (the library shows them later);
-- only the admin adds, changes or removes one.
create policy content_thumbnails_read on app.content_thumbnails
  for select to authenticated
  using (true);

create policy content_thumbnails_admin_insert on app.content_thumbnails
  for insert to authenticated
  with check ((select app.my_role()) = 'admin');

create policy content_thumbnails_admin_update on app.content_thumbnails
  for update to authenticated
  using ((select app.my_role()) = 'admin')
  with check ((select app.my_role()) = 'admin');

create policy content_thumbnails_admin_delete on app.content_thumbnails
  for delete to authenticated
  using ((select app.my_role()) = 'admin');

grant select, insert, update, delete on app.content_thumbnails to authenticated;
