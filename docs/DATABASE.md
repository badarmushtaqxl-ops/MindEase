# MindEase database guide

What is stored where, which screen writes it, and how to look at it in the
Supabase dashboard. All tables are in the private schema **`app`** (the
Supabase Data API does not expose it, so the app can only reach it through
FastAPI). Logins are in Supabase's own **`auth.users`**.

Every table has row level security (RLS) on: even inside FastAPI a student only
gets their own rows, a counselor only what an active consent allows, and the
admin only counts (CLAUDE.md rules 11–15).

---

## 1. How to see the data in the dashboard

1. Open the project on supabase.com → **Table Editor**.
2. At the top left, change the schema from `public` to **`app`**. All the tables
   below appear in the list.
3. For logins: **Authentication → Users** (this is `auth.users`).
4. For your own queries: **SQL Editor → New query**, paste one of the queries
   from section 4, **Run**. The SQL Editor runs as the database owner, so it
   sees every row; use it only with demo / test accounts, and never put diary,
   chat or note text on a slide or in the report (rule 17, 24).

Demo students are marked: email `demoNN@demo.mindease.edu`, name ending in
"(demo)", and `scoring_version` starting with `demo-seed/`.

---

## 2. Tables

### Accounts

| Table | What it holds | Written by |
|---|---|---|
| `auth.users` | login email, password hash, email confirmed, sign-up metadata | Sign-up screens (student, counselor), password reset, Supabase Auth; `scripts/create_test_accounts.py` |
| `app.users` | one row per person: role (student / counselor / admin), name, email, status, language, **age (15–30), department** | The sign-up trigger `app.make_profile_for_auth_user` (from the sign-up form); Profile tab → Edit (`PATCH /me/profile`); admin Accounts page (deactivate / reactivate) |
| `app.counselor_profiles` | title, specialization, fee, session types, **verified** | Counselor sign-up (trigger, unverified); admin Accounts page → Approve |

### Check-in (M1 questionnaire, M2 diary, M3 habits)

| Table | What it holds | Written by |
|---|---|---|
| `app.question_bank` | the 60 questions in English, Urdu and Roman Urdu, with their area | `supabase/seed.sql` only |
| `app.answer_options` | the 5 answers (Never … Very often) in 3 languages | `supabase/seed.sql` only |
| `app.assessments` | one check-in attempt: date, attempt number, raw 0–40, Q score, area scores, status | Check-in start screen ("Start" / "Take it again"), Review → Submit |
| `app.assessment_questions` | the 10 questions picked for that attempt, in their order | Check-in start (backend picks 10 of 60) |
| `app.assessment_answers` | each answer 1–5, shown language, written words and the model's suggested option | Question screen (tap an answer, or "Write instead") |
| `app.daily_checkins` (view) | the **latest submitted** attempt of each day — the one that counts | (a view, nothing writes it) |
| `app.journal_entries` | the diary of the day: text, language, topics, D score, word SHAP, safety flag | Diary screen (typed or voice) |
| `app.habit_logs` | sleep hours, screen hours, steps per day | Habits screen |

### Result and explanation (scoring, M5)

| Table | What it holds | Written by |
|---|---|---|
| `app.analysis_results` | the result: Q, D, H, habit parts, **weights used**, final score, level, scoring version — never changed later (rule 19) | Result screen (`POST /checkins/{id}/result`, one transaction) |
| `app.result_explanations` | the saved SHAP explanation (pieces, reasons, diary words) | Made together with the result; shown in "Why this result?" |

### Support

| Table | What it holds | Written by |
|---|---|---|
| `app.content_items` | library items in 3 languages, type, link, target levels | Admin Content page (add / edit / hide); `supabase/seed.sql` |
| `app.content_thumbnails` | the picture of an item | Admin Content page (upload) |
| `app.content_views` | who opened which item on which day | Opening an item in the Library |
| `app.content_favourites` | a student's favourites | The heart on an item |
| `app.activity_ratings` | stress before → after (1–10) for an item or the breathing exercise | Rating panel on an item / Breathing screen |
| `app.chat_sessions`, `app.chat_messages` | chatbot conversations | Chat screens (M7) |
| `app.community_aliases`, `app.community_posts`, `app.post_replies`, `app.post_reactions`, `app.post_reports` | community (M11, hidden for now) | Community screens; admin Reported posts |

### Counselors and appointments (M9, M12)

| Table | What it holds | Written by |
|---|---|---|
| `app.consents` | a student's sharing consent for one counselor (active / withdrawn) | Care tab → sharing switches; booking |
| `app.appointments` | time, type, fee, payment status, status, meeting link (no card numbers, rule 16) | Book screen; counselor Accept / Decline / Completed; student Cancel |
| `app.counselor_notes` | private notes, readable only by their author (rule 15) | Counselor Notes tab |
| `app.notifications` | "new request", "accepted" … | Backend, when an appointment changes |
| `app.activity_log` | who did what (no diary or chat text) | Backend, on admin and account actions |

---

## 3. Rules the database itself checks

- `users_age_range`: age is empty or 15–30.
- `users_department_known`: department is empty or one of the 10 codes
  (`cs, se, ece, me, ce, ms, math, phy, hum, other`).
- The sign-up trigger refuses a student with a bad name (letters and single
  spaces, 2–50), age or department, and never makes an admin.
- Answers are 1–5 (`answer_options`, `assessment_answers`); sleep hours 0–24;
  diary and notes 1–5000 characters; attempts 1–50 per day.
- Results: the app's database role may only **read and add** rows in
  `analysis_results` (no update grant), so a saved result is never changed.

---

## 4. Ten queries for the viva

Run in **SQL Editor**. All of them only read, except 10, which is rolled back.

**1. How many accounts of each role (and how many are demo)?**

```sql
select role,
       count(*)                                         as accounts,
       count(*) filter (where email like '%@demo.mindease.edu') as demo
from app.users
group by role
order by role;
```

**2. Students per department and their average age**

```sql
select coalesce(department, '(not given)') as department,
       count(*)                as students,
       round(avg(age), 1)      as avg_age
from app.users
where role = 'student'
group by department
order by students desc;
```

**3. The question bank: 60 questions in 6 areas, all in 3 languages**

```sql
select area,
       count(*)                                         as questions,
       count(*) filter (where text_ur <> '' and text_ur_latn <> '') as with_urdu_and_roman
from app.question_bank
where active
group by area
order by area;
```

**4. Each student's latest level (the numbers behind the admin donut)**

```sql
with latest as (
  select distinct on (student_id) student_id, checkin_date, level
  from app.analysis_results
  order by student_id, checkin_date desc, created_at desc
)
select level, count(*) as students
from latest
group by level
order by level;
```

**5. One result exactly as it was calculated (rule 19)**

```sql
select checkin_date, q_score, d_score, h_score,
       weights_used, final_score, level, scoring_version
from app.analysis_results
order by created_at desc
limit 5;
```

Point at `weights_used`: without a diary the weights are re-balanced over Q and
H (rule 21), and `final_score` = the weighted average of the parts that exist.

**6. "Take it again": several attempts, only the latest one counts (rule 21b)**

```sql
select a.student_id, a.checkin_date,
       count(*)                 as attempts,
       max(a.attempt)           as latest_attempt,
       (select d.attempt from app.daily_checkins d
         where d.student_id = a.student_id
           and d.checkin_date = a.checkin_date) as counted_attempt
from app.assessments a
where a.status = 'submitted'
group by a.student_id, a.checkin_date
having count(*) > 1
order by a.checkin_date desc
limit 10;
```

**7. RLS is on for every table in schema `app`**

```sql
select c.relname as table_name, c.relrowsecurity as rls_on
from pg_class c
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'app' and c.relkind = 'r'
order by c.relname;
```

**8. Daily active students over the last 30 days (the admin line chart)**

```sql
select checkin_date, count(distinct student_id) as students
from app.daily_checkins
where checkin_date > current_date - 30
group by checkin_date
order by checkin_date;
```

**9. Which content helps most (average stress before → after)**

```sql
select c.title,
       count(r.*)                         as ratings,
       round(avg(r.before_rating), 1)     as before,
       round(avg(r.after_rating), 1)      as after
from app.activity_ratings r
join app.content_items c on c.id = r.content_id
where r.kind = 'content'
group by c.title
having count(r.*) >= 5          -- groups under 5 stay hidden, as on the dashboard
order by avg(r.before_rating - r.after_rating) desc;
```

**10. The database refuses a wrong age (nothing is saved)**

```sql
begin;
update app.users set age = 99
where id = (select id from app.users where role = 'student' limit 1);
-- ERROR: new row for relation "users" violates check constraint "users_age_range"
rollback;
```

Also worth showing, read-only: appointments by status and payment status —
`select status, payment_status, count(*) from app.appointments group by 1, 2;`
— and that there is no column for a card number anywhere.

---

## 5. Removing the demo data

```
backend\.venv\Scripts\python scripts\seed_supabase_demo.py --remove --yes
```

Deletes every `demoNN@demo.mindease.edu` login; all their rows go with them
(foreign keys cascade). Do this before testing with real volunteers.
