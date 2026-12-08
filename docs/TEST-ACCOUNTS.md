# Test accounts (real Supabase project "Mindease")

**Test data only.** These are made-up people with TEST passwords. Never use
one of these passwords anywhere else, never put real student data in these
accounts, and change or delete them before real volunteers use the app.

Created by `scripts/create_test_accounts.py` (sign-up through Supabase, then
the admin role and one counselor approval set with the postgres connection).
Safe to run again.

| Role | Email | Test password | Notes |
|---|---|---|---|
| admin | admin@mindease-test.com | `Test-Admin-1` | Admin web only (the phone app refuses admins) |
| counselor | counselor1@mindease-test.com | `Test-Counselor-1` | **Verified**, free sessions (fee 0) |
| counselor | counselor2@mindease-test.com | `Test-Counselor-2` | Fee 1500 PKR. Made as **waiting for approval**; approved in the admin portal on 2026-12-07 (test of that step). Running `create_test_accounts.py` again does not undo the approval |
| student | student1@mindease-test.com | `Test-Student-1` | "Test Student One", 20, Computer Science |
| student | student2@mindease-test.com | `Test-Student-2` | "Test Student Two", 21, Software Engineering |
| student | student3@mindease-test.com | `Test-Student-3` | "Test Student Three", 22, Electrical and Computer Engineering |
| student | student4@mindease-test.com | `Test-Student-4` | "Test Student Four", 23, Management Sciences |
| student | student5@mindease-test.com | `Test-Student-5` | "Test Student Five", 24, Mathematics |

Since 2026-12-09 every student sign-up needs a name (letters only), an age
(15–30) and a department; the sign-up trigger refuses anything else. When
"Confirm email" is on, the script marks these test emails as confirmed
through the database (they have no mailbox).

`mindease-test.com` is not our domain and has no mailbox: emails to these
addresses (reset links) go nowhere.

## Emails (confirm sign-up, reset password)

- Without custom SMTP the free built-in email service **only sends to the
  Supabase project's team members**, with Supabase's default templates.
- With Gmail SMTP and our own templates set up (steps in
  `docs/EMAIL-SETUP.md`), confirmation and reset emails reach any address.
- The link opens the phone app (`pk.edu.cuiwah.mindease://reset-password`)
  or the admin web (`http://localhost:5555/`), which then shows "Set a new
  password". The confirm link opens `pk.edu.cuiwah.mindease://confirm-email`
  (or the admin web page "Email confirmed, now sign in on the app"). All of
  them must be in Supabase → Authentication → URL Configuration → Redirect
  URLs (list in `docs/EMAIL-SETUP.md`). An expired or used link shows a page
  that can send a new one.

## Check every role again

With the backend running against Supabase (see CLAUDE.md §6):

```
backend\.venv\Scripts\python scripts\check_supabase_login.py
```

It signs in / checks the role and the allowed and refused routes / signs out
for every account above, signs up a new student, a new counselor and one
that tries to make itself admin, and deletes those new accounts again.
