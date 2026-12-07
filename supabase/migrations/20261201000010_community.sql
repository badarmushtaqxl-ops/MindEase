-- M11 Community (MASTER-PLAN §7.2, §15 M11). Rehan; the moderation screen is
-- Umayya's (M10) and uses app.moderate() / the admin routes.
--
-- Privacy: every post and reply carries the writer's ANONYMOUS alias, copied in
-- when it is written. The real name is never read by this module. author_id is
-- kept for ownership and safety, and the API never returns it.
-- Statuses: published → visible; held → the safety keywords fired, only the
-- writer sees it; under_review → reported, hidden until the admin decides;
-- removed → hidden by the admin.

-- ---------------------------------------------------------------------------
-- Aliases: one stable anonymous name per user ("Calm Owl 42").
-- ---------------------------------------------------------------------------
create table app.community_aliases (
  user_id    uuid primary key references app.users (id) on delete cascade,
  alias      text not null unique check (length(alias) between 3 and 40),
  created_at timestamptz not null default now()
);

alter table app.community_aliases enable row level security;
alter table app.community_aliases force  row level security;

create policy community_aliases_own on app.community_aliases
  for select to authenticated using (user_id = (select auth.uid()));
create policy community_aliases_insert_own on app.community_aliases
  for insert to authenticated with check (user_id = (select auth.uid()));

grant select, insert on app.community_aliases to authenticated;

-- ---------------------------------------------------------------------------
-- Posts and replies
-- ---------------------------------------------------------------------------
create table app.community_posts (
  id             uuid primary key default gen_random_uuid(),
  author_id      uuid not null references app.users (id) on delete cascade,
  author_alias   text not null,
  text           text not null check (length(text) between 1 and 2000),
  status         text not null default 'published'
                   check (status in ('published', 'held', 'under_review', 'removed')),
  safety_checked boolean not null default true,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now()
);

create index community_posts_feed on app.community_posts (status, created_at desc);
create index community_posts_author on app.community_posts (author_id, created_at desc);

create table app.post_replies (
  id                 uuid primary key default gen_random_uuid(),
  post_id            uuid not null references app.community_posts (id) on delete cascade,
  author_id          uuid not null references app.users (id) on delete cascade,
  author_alias       text not null,
  text               text not null check (length(text) between 1 and 1000),
  status             text not null default 'published'
                       check (status in ('published', 'held', 'under_review', 'removed')),
  is_counselor_reply boolean not null default false,
  created_at         timestamptz not null default now(),
  updated_at         timestamptz not null default now()
);

create index post_replies_post on app.post_replies (post_id, created_at);

create trigger community_posts_set_updated_at
  before update on app.community_posts
  for each row execute function app.set_updated_at();
create trigger post_replies_set_updated_at
  before update on app.post_replies
  for each row execute function app.set_updated_at();

create table app.post_reactions (
  post_id    uuid not null references app.community_posts (id) on delete cascade,
  user_id    uuid not null references app.users (id) on delete cascade,
  kind       text not null default 'support' check (kind = 'support'),
  created_at timestamptz not null default now(),
  primary key (post_id, user_id)
);

create table app.post_reports (
  id          uuid primary key default gen_random_uuid(),
  post_id     uuid references app.community_posts (id) on delete cascade,
  reply_id    uuid references app.post_replies (id) on delete cascade,
  reporter_id uuid not null references app.users (id) on delete cascade,
  reason      text not null check (reason in ('unkind', 'harmful', 'spam', 'private_info', 'other')),
  status      text not null default 'open' check (status in ('open', 'closed')),
  decision    text check (decision in ('restored', 'removed')),
  decided_by  uuid references app.users (id) on delete set null,
  decided_at  timestamptz,
  created_at  timestamptz not null default now(),
  check ((post_id is null) <> (reply_id is null))  -- exactly one target
);

create index post_reports_open on app.post_reports (status, created_at);
create index post_reports_reporter on app.post_reports (reporter_id, created_at);

-- ---------------------------------------------------------------------------
-- RLS
-- ---------------------------------------------------------------------------
alter table app.community_posts enable row level security;
alter table app.community_posts force  row level security;
alter table app.post_replies    enable row level security;
alter table app.post_replies    force  row level security;
alter table app.post_reactions  enable row level security;
alter table app.post_reactions  force  row level security;
alter table app.post_reports    enable row level security;
alter table app.post_reports    force  row level security;

-- Posts: published ones for students and counselors; own posts in any status;
-- the admin sees everything except held posts (those hold danger signals and
-- are a safety matter for the writer, not moderation content).
create policy community_posts_read on app.community_posts
  for select to authenticated
  using (
    author_id = (select auth.uid())
    or (status = 'published' and (select app.my_role()) in ('student', 'counselor'))
    or (status <> 'held' and (select app.my_role()) = 'admin')
  );

create policy community_posts_insert_own on app.community_posts
  for insert to authenticated
  with check (
    author_id = (select auth.uid())
    and (select app.my_role()) = 'student'
    and status in ('published', 'held')
  );

-- The writer edits only their OWN, PUBLISHED post, and only its text (column
-- grant below): a reported post cannot be edited back into the feed.
create policy community_posts_update_own on app.community_posts
  for update to authenticated
  using (author_id = (select auth.uid()) and status = 'published')
  with check (author_id = (select auth.uid()));

create policy community_posts_delete_own on app.community_posts
  for delete to authenticated
  using (author_id = (select auth.uid()));

grant select, insert, delete on app.community_posts to authenticated;
grant update (text) on app.community_posts to authenticated;

-- Replies: visible when published AND their post is visible to the reader.
create policy post_replies_read on app.post_replies
  for select to authenticated
  using (
    author_id = (select auth.uid())
    or (
      status = 'published'
      and (select app.my_role()) in ('student', 'counselor')
      and exists (
        select 1 from app.community_posts p where p.id = post_id and p.status = 'published'
      )
    )
    or (status <> 'held' and (select app.my_role()) = 'admin')
  );

create policy post_replies_insert_own on app.post_replies
  for insert to authenticated
  with check (
    author_id = (select auth.uid())
    and status in ('published', 'held')
    and (
      (select app.my_role()) = 'student'
      or ((select app.my_role()) = 'counselor' and (select app.is_verified_counselor()))
    )
    and is_counselor_reply = ((select app.my_role()) = 'counselor')
    and exists (
      select 1 from app.community_posts p where p.id = post_id and p.status = 'published'
    )
  );

create policy post_replies_update_own on app.post_replies
  for update to authenticated
  using (author_id = (select auth.uid()) and status = 'published')
  with check (author_id = (select auth.uid()));

create policy post_replies_delete_own on app.post_replies
  for delete to authenticated
  using (author_id = (select auth.uid()));

grant select, insert, delete on app.post_replies to authenticated;
grant update (text) on app.post_replies to authenticated;

-- Reactions: a user sees and changes only their own (who liked what is never
-- shown). Totals come from app.support_counts().
create policy post_reactions_own on app.post_reactions
  for all to authenticated
  using (user_id = (select auth.uid()))
  with check (
    user_id = (select auth.uid())
    and exists (
      select 1 from app.community_posts p where p.id = post_id and p.status = 'published'
    )
  );

grant select, insert, delete on app.post_reactions to authenticated;

-- Reports: the reporter sees their own (for the daily limit); the admin sees
-- all. Written only through app.report_content() / app.moderate().
create policy post_reports_read on app.post_reports
  for select to authenticated
  using (reporter_id = (select auth.uid()) or (select app.my_role()) = 'admin');

grant select on app.post_reports to authenticated;

-- ---------------------------------------------------------------------------
-- Functions (SECURITY DEFINER: they change rows the caller cannot change
-- directly, after checking the caller's role themselves).
-- ---------------------------------------------------------------------------

-- Support totals for a page of posts (no user ids leave the function).
create or replace function app.support_counts(post_ids uuid[])
returns table (post_id uuid, n bigint)
language sql
stable
security definer
set search_path = ''
as $$
  select r.post_id, count(*)
  from app.post_reactions r
  join app.community_posts p on p.id = r.post_id and p.status = 'published'
  where r.post_id = any (post_ids)
  group by r.post_id
$$;

-- Report a post OR a reply: it is hidden at once (under_review). Not one's own.
create or replace function app.report_content(p_post uuid, p_reply uuid, p_reason text)
returns uuid
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  me uuid := (select auth.uid());
  rid uuid;
begin
  if (select app.my_role()) not in ('student', 'counselor') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if (p_post is null) = (p_reply is null) then
    raise exception 'report exactly one post or reply' using errcode = '22023';
  end if;
  if p_post is not null then
    update app.community_posts set status = 'under_review'
      where id = p_post and status = 'published' and author_id <> me;
  else
    update app.post_replies set status = 'under_review'
      where id = p_reply and status = 'published' and author_id <> me;
  end if;
  if not found then
    raise exception 'not found' using errcode = 'P0002';
  end if;
  insert into app.post_reports (post_id, reply_id, reporter_id, reason)
    values (p_post, p_reply, me, p_reason)
    returning id into rid;
  return rid;
end
$$;

-- Admin decision on a post or reply: 'hide' (→ removed) or 'restore'
-- (→ published). Closes every open report on it. Works on unreported items too.
create or replace function app.moderate(p_kind text, p_id uuid, p_action text)
returns text
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  new_status text := case p_action when 'hide' then 'removed' when 'restore' then 'published' end;
  v_decision text := case p_action when 'hide' then 'removed' when 'restore' then 'restored' end;
begin
  if (select app.my_role()) is distinct from 'admin' then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if new_status is null or p_kind not in ('post', 'reply') then
    raise exception 'bad action' using errcode = '22023';
  end if;
  if p_kind = 'post' then
    update app.community_posts set status = new_status where id = p_id and status <> 'held';
  else
    update app.post_replies set status = new_status where id = p_id and status <> 'held';
  end if;
  if not found then
    raise exception 'not found' using errcode = 'P0002';
  end if;
  update app.post_reports
    set status = 'closed', decision = v_decision,
        decided_by = (select auth.uid()), decided_at = now()
    where status = 'open'
      and (case when p_kind = 'post' then post_id else reply_id end) = p_id;
  return new_status;
end
$$;

revoke all on function app.support_counts(uuid[]) from public;
revoke all on function app.report_content(uuid, uuid, text) from public;
revoke all on function app.moderate(text, uuid, text) from public;
grant execute on function app.support_counts(uuid[]) to authenticated;
grant execute on function app.report_content(uuid, uuid, text) to authenticated;
grant execute on function app.moderate(text, uuid, text) to authenticated;
