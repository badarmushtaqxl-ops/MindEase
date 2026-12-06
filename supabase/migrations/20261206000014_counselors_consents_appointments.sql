-- M9 counsellors, consent and booking (MASTER-PLAN §8, §15 M9, §16; CLAUDE.md
-- rules 11, 13, 15). Reference: legacy/umayya-web-admin/database (profiles
-- title / fee, appointments, session_notes, consent flags, status guard).

-- ---------------------------------------------------------------------------
-- counselor_profiles: the public card of a counsellor. Only VERIFIED
-- counsellors can use the portal or be booked (rule 11). Only the admin sets
-- `verified` (app.admin_verify_counselor in the admin migration).
-- ---------------------------------------------------------------------------
create table app.counselor_profiles (
  user_id        uuid primary key references app.users (id) on delete cascade,
  title          text not null default '' check (length(title) <= 120),
  specialization text not null default '' check (length(specialization) <= 200),
  bio            text not null default '' check (length(bio) <= 1000),
  fee_pkr        integer not null default 0 check (fee_pkr between 0 and 100000),  -- 0 = free
  session_types  text[] not null default array['video', 'chat']
                   check (session_types <@ array['video', 'voice', 'chat', 'in_person']),
  languages      text[] not null default array['en', 'ur']
                   check (languages <@ array['en', 'ur', 'ur_latn']),
  verified       boolean not null default false,
  verified_at    timestamptz,
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now()
);

create trigger counselor_profiles_set_updated_at
  before update on app.counselor_profiles
  for each row execute function app.set_updated_at();

alter table app.counselor_profiles enable row level security;
alter table app.counselor_profiles force  row level security;

-- Everyone logged in sees verified counsellors (the booking list); a
-- counsellor sees their own card; the admin sees all (to verify them).
create policy counselor_profiles_read on app.counselor_profiles
  for select to authenticated
  using (verified or user_id = (select auth.uid()) or (select app.my_role()) = 'admin');

create policy counselor_profiles_insert_own on app.counselor_profiles
  for insert to authenticated
  with check (user_id = (select auth.uid()) and (select app.my_role()) = 'counselor'
              and not verified);

create policy counselor_profiles_update_own on app.counselor_profiles
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

grant select on app.counselor_profiles to authenticated;
grant insert (user_id, title, specialization, bio, fee_pkr, session_types, languages)
  on app.counselor_profiles to authenticated;
-- `verified` is NOT in this list: a counsellor can never verify themselves.
grant update (title, specialization, bio, fee_pkr, session_types, languages)
  on app.counselor_profiles to authenticated;

-- ---------------------------------------------------------------------------
-- consents: a student shares their records with ONE counsellor. Withdrawing
-- (active = false) works at once (rule 13): every counsellor read checks it.
-- ---------------------------------------------------------------------------
create table app.consents (
  id           uuid primary key default gen_random_uuid(),
  student_id   uuid not null references app.users (id) on delete cascade,
  counselor_id uuid not null references app.users (id) on delete cascade,
  scope        text not null default 'share_records' check (scope = 'share_records'),
  active       boolean not null default true,
  granted_at   timestamptz not null default now(),
  withdrawn_at timestamptz,
  updated_at   timestamptz not null default now(),
  unique (student_id, counselor_id, scope),
  check (student_id <> counselor_id)
);

create trigger consents_set_updated_at
  before update on app.consents
  for each row execute function app.set_updated_at();

alter table app.consents enable row level security;
alter table app.consents force  row level security;

create policy consents_student_own on app.consents
  for all to authenticated
  using (student_id = (select auth.uid()))
  with check (student_id = (select auth.uid()) and (select app.my_role()) = 'student');

-- The counsellor sees which students share with them (not the admin: rule 14).
create policy consents_counselor_read on app.consents
  for select to authenticated
  using (counselor_id = (select auth.uid()));

grant select, insert, update on app.consents to authenticated;

-- ---------------------------------------------------------------------------
-- The two consent helpers used by every counsellor-read policy (they said
-- "no" since migration 6). Same names and signatures → the policies on
-- journal_entries, result_explanations, habit_logs, analysis_results start
-- working without being changed.
-- ---------------------------------------------------------------------------
create or replace function app.is_verified_counselor()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from app.users u
    join app.counselor_profiles p on p.user_id = u.id
    where u.id = (select auth.uid()) and u.role = 'counselor'
      and u.status = 'active' and p.verified
  )
$$;

create or replace function app.has_active_share(student uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from app.consents c
    where c.student_id = student and c.counselor_id = (select auth.uid())
      and c.scope = 'share_records' and c.active
  )
$$;

-- The counsellor may read the NAME of a student who shares with them
-- (FR9.6: the booked counsellor sees named records with consent).
create policy users_counselor_shared_read on app.users
  for select to authenticated
  using ((select app.is_verified_counselor()) and app.has_active_share(id));

-- Fee of a VERIFIED counsellor (null otherwise) — used by the booking check.
create or replace function app.counselor_fee(counselor uuid)
returns integer
language sql
stable
security definer
set search_path = ''
as $$
  select p.fee_pkr
  from app.counselor_profiles p
  join app.users u on u.id = p.user_id
  where p.user_id = counselor and p.verified and u.status = 'active' and u.role = 'counselor'
$$;

revoke all on function app.counselor_fee(uuid) from public;
grant execute on function app.counselor_fee(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- appointments
-- ---------------------------------------------------------------------------
create table app.appointments (
  id             uuid primary key default gen_random_uuid(),
  student_id     uuid not null references app.users (id) on delete cascade,
  counselor_id   uuid not null references app.users (id) on delete cascade,
  starts_at      timestamptz not null,
  duration_min   smallint not null default 45 check (duration_min between 15 and 120),
  session_type   text not null check (session_type in ('video', 'voice', 'chat', 'in_person')),
  fee_pkr        integer not null check (fee_pkr >= 0),
  payment_status text not null default 'not_needed'
                   check (payment_status in ('not_needed', 'unpaid', 'paid', 'refunded')),
  status         text not null default 'pending'
                   check (status in ('pending', 'confirmed', 'rejected', 'cancelled', 'completed')),
  student_note   text check (length(student_note) <= 500),
  meeting_link   text check (meeting_link is null or meeting_link ~ '^https://'),
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now(),
  check (student_id <> counselor_id)
);

create index appointments_student on app.appointments (student_id, starts_at desc);
create index appointments_counselor on app.appointments (counselor_id, starts_at desc);
-- A counsellor cannot have two open bookings at the same time.
create unique index appointments_no_double_booking
  on app.appointments (counselor_id, starts_at)
  where status in ('pending', 'confirmed');

-- Display name of a counsellor or of a booked student, for the two parties of
-- an appointment only (the student list never shows other students).
create or replace function app.party_name(person uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select u.full_name
  from app.users u
  where u.id = person
    and (
      exists (select 1 from app.counselor_profiles p where p.user_id = person and p.verified)
      or exists (
        select 1 from app.appointments a
        where (a.student_id = person and a.counselor_id = (select auth.uid()))
           or (a.counselor_id = person and a.student_id = (select auth.uid()))
      )
      or (select app.my_role()) = 'admin'
    )
$$;

revoke all on function app.party_name(uuid) from public;
grant execute on function app.party_name(uuid) to authenticated;

create trigger appointments_set_updated_at
  before update on app.appointments
  for each row execute function app.set_updated_at();

-- Who may change what (reference: her guard_mindease_appointment_update):
--   student   : pending / confirmed → cancelled
--   counsellor: pending → confirmed / rejected; confirmed → completed / cancelled;
--               may set the meeting link
--   payment_status: only the system role (M12 webhook)
-- The people, time, type and fee never change after booking.
create or replace function app.guard_appointment_update()
returns trigger
language plpgsql
set search_path = ''
as $$
declare
  me uuid := (select auth.uid());
begin
  if new.student_id <> old.student_id or new.counselor_id <> old.counselor_id
     or new.starts_at <> old.starts_at or new.session_type <> old.session_type
     or new.fee_pkr <> old.fee_pkr or new.duration_min <> old.duration_min
     or new.created_at <> old.created_at
     or coalesce(new.student_note, '') <> coalesce(old.student_note, '') then
    raise exception 'appointment details cannot be changed' using errcode = '42501';
  end if;
  if new.payment_status <> old.payment_status and current_user <> 'mindease_system' then
    raise exception 'payment status is set by the payment webhook only' using errcode = '42501';
  end if;
  if new.status = old.status then
    if coalesce(new.meeting_link, '') <> coalesce(old.meeting_link, '') and me <> old.counselor_id then
      raise exception 'only the counsellor sets the meeting link' using errcode = '42501';
    end if;
    return new;
  end if;
  if me = old.student_id then
    if old.status in ('pending', 'confirmed') and new.status = 'cancelled' then
      return new;
    end if;
  elsif me = old.counselor_id then
    if (old.status = 'pending' and new.status in ('confirmed', 'rejected'))
       or (old.status = 'confirmed' and new.status in ('completed', 'cancelled')) then
      return new;
    end if;
  elsif current_user = 'mindease_system' then
    return new;
  end if;
  raise exception 'status change % → % is not allowed', old.status, new.status
    using errcode = '42501';
end;
$$;

create trigger appointments_guard_update
  before update on app.appointments
  for each row execute function app.guard_appointment_update();

alter table app.appointments enable row level security;
alter table app.appointments force  row level security;

create policy appointments_party_read on app.appointments
  for select to authenticated
  using (student_id = (select auth.uid()) or counselor_id = (select auth.uid()));

-- The admin sees the appointments panel (date, counsellor, status, type) —
-- never notes or results (§17.1).
create policy appointments_admin_read on app.appointments
  for select to authenticated
  using ((select app.my_role()) = 'admin');

create policy appointments_student_book on app.appointments
  for insert to authenticated
  with check (
    student_id = (select auth.uid())
    and (select app.my_role()) = 'student'
    and status = 'pending'
    and fee_pkr = app.counselor_fee(counselor_id)
    and payment_status = case when fee_pkr = 0 then 'not_needed' else 'unpaid' end
    and starts_at > now()
  );

create policy appointments_party_update on app.appointments
  for update to authenticated
  using (student_id = (select auth.uid())
         or (counselor_id = (select auth.uid()) and (select app.is_verified_counselor())))
  with check (student_id = (select auth.uid()) or counselor_id = (select auth.uid()));

grant select, insert, update on app.appointments to authenticated;

-- ---------------------------------------------------------------------------
-- counselor_notes: readable ONLY by the counsellor who wrote them (rule 15).
-- Not the student, not other counsellors, not the admin.
-- ---------------------------------------------------------------------------
create table app.counselor_notes (
  id             uuid primary key default gen_random_uuid(),
  counselor_id   uuid not null references app.users (id) on delete cascade,
  student_id     uuid not null references app.users (id) on delete cascade,
  appointment_id uuid references app.appointments (id) on delete set null,
  body           text not null check (length(body) between 1 and 5000),
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now()
);

create index counselor_notes_author on app.counselor_notes (counselor_id, student_id, created_at desc);

create trigger counselor_notes_set_updated_at
  before update on app.counselor_notes
  for each row execute function app.set_updated_at();

alter table app.counselor_notes enable row level security;
alter table app.counselor_notes force  row level security;

create policy counselor_notes_author_only on app.counselor_notes
  for all to authenticated
  using (counselor_id = (select auth.uid()) and (select app.is_verified_counselor()))
  with check (
    counselor_id = (select auth.uid())
    and (select app.is_verified_counselor())
    -- only about a student they have (or had) an appointment with
    and exists (
      select 1 from app.appointments a
      where a.counselor_id = (select auth.uid()) and a.student_id = counselor_notes.student_id
        and a.status in ('confirmed', 'completed')
    )
  );

grant select, insert, update, delete on app.counselor_notes to authenticated;
