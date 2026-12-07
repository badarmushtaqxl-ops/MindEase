-- M7 AI chatbot: sessions and messages (MASTER-PLAN §7.2, §15 M7).
-- A student sees and writes only their own chats. A verified counselor may
-- READ them only while the student's sharing consent is active (helpers return
-- false until the consents table lands). The admin has NO policy here (rule 14).

create table app.chat_sessions (
  id          uuid primary key default gen_random_uuid(),
  student_id  uuid not null references app.users (id) on delete cascade,
  title       text not null default '',
  -- consent: may the chatbot see the latest level and top reasons? (§9.5)
  use_result  boolean not null default false,
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now()
);

create index chat_sessions_student on app.chat_sessions (student_id, updated_at desc);

create trigger chat_sessions_set_updated_at
  before update on app.chat_sessions
  for each row execute function app.set_updated_at();

create table app.chat_messages (
  id          uuid primary key default gen_random_uuid(),
  session_id  uuid not null references app.chat_sessions (id) on delete cascade,
  student_id  uuid not null references app.users (id) on delete cascade,
  role        text not null check (role in ('user', 'assistant')),
  content     text not null check (length(content) between 1 and 4000),
  source      text not null default 'text' check (source in ('text', 'voice')),
  -- user message: the safety keywords fired (then it was NEVER sent to the AI).
  -- assistant message: the AI raised its own safety flag.
  safety_flag boolean not null default false,
  provider    text,          -- assistant only: which AI provider wrote it
  latency_ms  integer,
  created_at  timestamptz not null default now()
);

create index chat_messages_session on app.chat_messages (session_id, created_at);
-- daily rate limit: count a student's messages per day
create index chat_messages_student_day on app.chat_messages (student_id, created_at);

-- ---------------------------------------------------------------------------
-- RLS
-- ---------------------------------------------------------------------------
alter table app.chat_sessions enable row level security;
alter table app.chat_sessions force  row level security;
alter table app.chat_messages enable row level security;
alter table app.chat_messages force  row level security;

create policy chat_sessions_select_own on app.chat_sessions
  for select to authenticated
  using (student_id = (select auth.uid()));

create policy chat_sessions_insert_own on app.chat_sessions
  for insert to authenticated
  with check (student_id = (select auth.uid()) and (select app.my_role()) = 'student');

create policy chat_sessions_update_own on app.chat_sessions
  for update to authenticated
  using (student_id = (select auth.uid()))
  with check (student_id = (select auth.uid()));

create policy chat_sessions_delete_own on app.chat_sessions
  for delete to authenticated
  using (student_id = (select auth.uid()));

create policy chat_messages_select_own on app.chat_messages
  for select to authenticated
  using (student_id = (select auth.uid()));

-- A message may only go into the student's OWN session.
create policy chat_messages_insert_own on app.chat_messages
  for insert to authenticated
  with check (
    student_id = (select auth.uid())
    and (select app.my_role()) = 'student'
    and exists (
      select 1 from app.chat_sessions s
      where s.id = session_id and s.student_id = (select auth.uid())
    )
  );

-- Messages are never edited; they go when their session is deleted (cascade).

create policy chat_sessions_counselor_shared_read on app.chat_sessions
  for select to authenticated
  using ((select app.is_verified_counselor()) and app.has_active_share(student_id));

create policy chat_messages_counselor_shared_read on app.chat_messages
  for select to authenticated
  using ((select app.is_verified_counselor()) and app.has_active_share(student_id));

grant select, insert, update, delete on app.chat_sessions to authenticated;
grant select, insert on app.chat_messages to authenticated;
