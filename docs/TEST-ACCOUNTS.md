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
| student | student1@mindease-test.com | `Test-Student-1` | |
| student | student2@mindease-test.com | `Test-Student-2` | |
| student | student3@mindease-test.com | `Test-Student-3` | |
| student | student4@mindease-test.com | `Test-Student-4` | |
| student | student5@mindease-test.com | `Test-Student-5` | |

`mindease-test.com` is not our domain and has no mailbox: emails to these
addresses (reset links) go nowhere.

## Password reset — what works on the free plan

- The reset email is Supabase's **default** template (with a link). The free
  plan cannot edit email templates without our own email server (custom SMTP).
- The free built-in email service **only sends to the email addresses of the
  Supabase project's team members**. So "Forgot password?" can be tested only
  with the project owner's own email (sign up with it first). For everyone
  else, reset needs custom SMTP — a later step.
- The link opens the phone app (`pk.edu.cuiwah.mindease://reset-password`)
  or the admin web (`http://localhost:5555/`), which then shows "Set a new
  password". Both addresses must be in Supabase → Authentication → URL
  Configuration → Redirect URLs.

## Check every role again

With the backend running against Supabase (see CLAUDE.md §6):

```
backend\.venv\Scripts\python scripts\check_supabase_login.py
```

It signs in / checks the role and the allowed and refused routes / signs out
for every account above, signs up a new student, a new counselor and one
that tries to make itself admin, and deletes those new accounts again.
