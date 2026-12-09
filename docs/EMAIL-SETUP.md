# Email from MindEase (Supabase Auth + Gmail SMTP)

Sign-up confirmation and password reset emails come from Supabase Auth.
Without our own email server (SMTP), Supabase only emails the project's team
members and its templates cannot be changed. With Gmail SMTP every student
gets the branded MindEase emails in `docs/email-templates/`.

Nobody puts the Gmail App Password in git, in chat or in any file in this
repository. It goes only into the Supabase dashboard.

## Why no email arrived so far

"Confirm email" is **OFF** in the project (checked 2026-12-10: new accounts
have `email_confirmed_at` set at sign-up and no `confirmation_sent_at`).
Supabase confirms the account at once and sends **no** email. Password reset
emails do go out, but without custom SMTP only to the project team's own
addresses.

## When to do this — the exact moment to turn "Confirm email" ON

In this order. Turning it on too early leaves new students stuck on an old
app without the "Check your inbox" screen.

1. Migrations 0019 and 0021 are applied to the real project.
2. The new backend runs (`.env.supabase` has `SUPABASE_PUBLISHABLE_KEY`,
   `RESET_REDIRECT_APP`, `RESET_REDIRECT_ADMIN`) and the new app is what
   people use (branch `improve/polish`).
3. Steps A–D below (Gmail, SMTP, templates, URLs) — nothing changes for
   users yet. Send yourself one "Forgot password" email to prove SMTP works.
4. **Now** step E: turn on **Confirm email**. From this moment every new
   sign-up gets the confirmation email.
5. Run `scripts\live_check.py --yes`: it confirms its own throwaway accounts
   through the database, so it passes with confirmation on, and tells you
   whether Confirm email is ON or OFF.

## A. The project Gmail

1. Create the separate project Gmail (for example `mindease.fyp@gmail.com`).
2. Google Account → **Security** → turn on **2-Step Verification**
   (App Passwords need it).
3. Google Account → Security → **App passwords**
   (https://myaccount.google.com/apppasswords) → name it `Supabase MindEase`
   → **Create**. Google shows a 16-letter password once. Copy it straight
   into step B; do not save it anywhere else.

## B. Supabase → Authentication → Emails → SMTP Settings

Turn on **Enable custom SMTP** and fill in:

| Field | Value |
|---|---|
| Sender email | the project Gmail address (must be the same Gmail) |
| Sender name | `MindEase` |
| Host | `smtp.gmail.com` |
| Port number | `465` |
| Minimum interval between emails | `60` seconds (the app's Resend waits 60 s too) |
| Username | the project Gmail address |
| Password | the 16-letter App Password (without spaces) |

**Save**. Then Authentication → **Rate Limits** → "Rate limit for sending
emails": Supabase sets 30 per hour after custom SMTP; keep it (raise to 60
for a demo day if needed). Gmail itself allows about 500 emails a day.

## C. Supabase → Authentication → Emails → Templates

| Template | Subject | Body (paste the whole file) |
|---|---|---|
| Confirm sign up | `Confirm your MindEase account` | `docs/email-templates/confirm-signup.html` |
| Reset password | `Reset your MindEase password` | `docs/email-templates/reset-password.html` |

Keep `{{ .ConfirmationURL }}` exactly as it is: Supabase puts the link there.
Use **Preview** to check, then **Save**.

## D. Supabase → Authentication → URL Configuration

- **Site URL**: `http://localhost:5555`
- **Redirect URLs** (Add URL, one by one):
  - `pk.edu.cuiwah.mindease://reset-password`
  - `pk.edu.cuiwah.mindease://confirm-email`
  - `http://localhost:5555/**` (admin web)
  - `http://localhost:3000/**` (student app in Chrome)

The phone app asks for the phone links; the web pages ask for their own
address (`http://localhost:3000/` or `http://localhost:5555/`). The admin's
"Reset password" button uses `RESET_REDIRECT_APP` from `.env.supabase`
(`http://localhost:3000/` while the demo runs in Chrome).
A link that is not in this list falls back to the Site URL.

## E. Supabase → Authentication → Sign In / Providers → Email

- **Confirm email**: ON
- **Secure email change**: ON (default)
- Email OTP expiration: `3600` seconds (1 hour, what the emails say)

Then **Save**.

## What the student sees

- **Sign up** → "Check your inbox — we sent a link to <email>", with
  **Resend** (60 s wait). The link opens the app on the phone and signs in.
- If the email is opened on a laptop: the address `localhost:5555` shows
  "Email confirmed — now sign in on the MindEase app" only while the admin
  web runs on that laptop; otherwise the browser cannot open the app link,
  **but the email is confirmed anyway** (Supabase confirms before it
  redirects) — the student just signs in on the phone.
- **Sign in before confirming** → "Your email is not confirmed yet" + Resend.
- **Forgot password** → the same message whether or not the email has an
  account → link → "Set a new password" (password + confirm, each with an
  eye) → saved → sign in with the new password.
- **Old or used link** → "This link no longer works" + send a new one.

## Gmail test list (after step E)

Use plus-addresses of the project Gmail: everything lands in the one inbox
(`mindease.cuiwah@gmail.com`), and Supabase treats each as a new account.

| # | Do this | Expected |
|---|---|---|
| 1 | Sign up as student with `mindease.cuiwah+t1@gmail.com` (Chrome, port 3000) | "Check your inbox"; email "Confirm your MindEase account" arrives within a minute |
| 2 | Click the link in the email | Signed in; audit log shows "Email confirmed" |
| 3 | Sign in before confirming (second account `+t2`) | "Your email is not confirmed yet" + Resend (60 s wait) |
| 4 | Forgot password with `+t1` | email "Reset your MindEase password" → "Set a new password" (two fields, eyes, strength bar) → sign in with the new one |
| 5 | Click the same reset link again | "This link no longer works" → **Send a new link** |
| 6 | Admin → Users & roles → `+t1` → Reset password | the reset email arrives; audit log "Reset email sent" |
| 7 | Profile → Change password (student and admin) | old password refused afterwards, new one works |
| 8 | Delete the test accounts (`scripts\cleanup_made_up.py --also EMAIL --yes`) | they are gone from Users & roles |

**If an email does not arrive:** wait 1–2 minutes; open Gmail → **Spam**
(and the **Promotions** / **Updates** tabs). If it is in Spam, open it and
click **Report not spam** — Gmail then trusts later MindEase emails. Search
Gmail for `from:mindease` or the subject. Still nothing: Supabase →
**Authentication → Logs** shows whether it was sent, or the error (wrong App
Password, rate limit — wait the 60 s, redirect URL not in the list).

## Test accounts

`@mindease-test.com` has no mailbox. `scripts\create_test_accounts.py`
confirms those accounts through the database, so they keep working with
"Confirm email" on.
