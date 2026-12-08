# Email from MindEase (Supabase Auth + Gmail SMTP)

Sign-up confirmation and password reset emails come from Supabase Auth.
Without our own email server (SMTP), Supabase only emails the project's team
members and its templates cannot be changed. With Gmail SMTP every student
gets the branded MindEase emails in `docs/email-templates/`.

Nobody puts the Gmail App Password in git, in chat or in any file in this
repository. It goes only into the Supabase dashboard.

## When to do this

In this order. Steps 4–5 break nothing in the old app, but step 6 does: an
app without the "Check your inbox" screen would leave new students stuck.

1. Migration 0019 is applied to the real project (age + department).
2. The new backend is running and the new app is installed (branch
   `improve/polish`).
3. Steps A–D below (Gmail, SMTP, templates, URLs) — nothing changes for users yet.
4. Step E: turn on **Confirm email**.
5. Run `scripts\check_supabase_login.py` and `scripts\e2e_supabase_check.py`:
   they confirm their own throwaway accounts through the database, so they
   still pass with confirmation on.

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
  - `http://localhost:5555/**`

The app asks for the phone links; the admin web asks for its own address.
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

## Test accounts

`@mindease-test.com` has no mailbox. `scripts\create_test_accounts.py`
confirms those accounts through the database, so they keep working with
"Confirm email" on.
