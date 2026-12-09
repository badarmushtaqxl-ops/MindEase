r"""Make the REAL admin account on the Supabase project (a real mailbox).

    backend\.venv\Scripts\python scripts\create_admin.py mindease.cuiwah@gmail.com        # show
    backend\.venv\Scripts\python scripts\create_admin.py mindease.cuiwah@gmail.com --yes  # do

1. Signs the address up through the normal Supabase sign-up (publishable key)
   with a RANDOM password that is never printed or saved: nobody knows it.
   The database trigger makes it a student first (it never makes an admin).
2. With the postgres connection (SEED_DATABASE_URL): confirms the email, makes
   the row an admin (age / department cleared) and removes any counselor card.
3. Sends the "Reset your MindEase password" email to the address, with the
   link going to the admin web (default http://localhost:5555/). The owner
   sets the real password there. The admin is never made from the app.

Safe to run again: an existing account is only promoted, its password is not
changed (use "Forgot password" on the admin web). Prints no key or password.
"""

import argparse
import asyncio
import secrets
import string
import sys
from pathlib import Path

import asyncpg
import httpx

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from create_test_accounts import _pg_params, _settings  # noqa: E402

ADMIN_NAME = "MindEase Admin"


def random_password() -> str:
    """Passes our rules (8+, capital, small, digit, special); thrown away."""
    core = "".join(secrets.choice(string.ascii_letters + string.digits) for _ in range(28))
    return f"Aa1!{core}"


async def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("email")
    ap.add_argument("--name", default=ADMIN_NAME)
    ap.add_argument("--redirect", default="http://localhost:5555/")
    ap.add_argument("--yes", action="store_true", help="really change the Supabase project")
    args = ap.parse_args()
    email = args.email.strip().lower()
    if "@" not in email or email.endswith("@mindease-test.com"):
        sys.exit("give the real admin mailbox")

    url, key, seed = _settings()
    conn = await asyncpg.connect(**_pg_params(seed), statement_cache_size=0)
    try:
        row = await conn.fetchrow(
            "select u.role, u.status, a.email_confirmed_at is not null as confirmed "
            "from auth.users a left join app.users u on u.id = a.id where a.email = $1",
            email,
        )
        print(f"now: {dict(row) if row else 'no account'}")
        if not args.yes:
            print("Nothing written. Add --yes to create / promote the admin and send the email.")
            return 0

        headers = {"apikey": key, "Content-Type": "application/json"}
        async with httpx.AsyncClient(timeout=20) as http:
            if row is None:
                r = await http.post(
                    f"{url}/auth/v1/signup",
                    headers=headers,
                    json={
                        "email": email,
                        "password": random_password(),
                        "data": {"full_name": args.name, "age": 30, "department": "other"},
                    },
                )
                if r.status_code != 200:
                    body = r.json() if r.content else {}
                    sys.exit(f"sign-up failed: HTTP {r.status_code} {body.get('error_code')}")
                print("signed up (random password, not kept)")

            async with conn.transaction():
                await conn.execute(
                    "update auth.users set email_confirmed_at = "
                    "coalesce(email_confirmed_at, now()) where email = $1",
                    email,
                )
                await conn.execute(
                    "update app.users set role = 'admin', status = 'active', age = null, "
                    "department = null, full_name = coalesce(full_name, $2) where email = $1",
                    email,
                    args.name,
                )
                await conn.execute(
                    "delete from app.counselor_profiles where user_id = "
                    "(select id from app.users where email = $1)",
                    email,
                )
            print("confirmed and made admin")

            r = await http.post(
                f"{url}/auth/v1/recover",
                headers=headers,
                params={"redirect_to": args.redirect},
                json={"email": email},
            )
            if r.status_code == 200:
                print(f"reset email sent to {email} (link opens {args.redirect})")
            else:
                body = r.json() if r.content else {}
                print(
                    f"reset email NOT sent: HTTP {r.status_code} "
                    f"{body.get('error_code') or body.get('msg')} - use Forgot password later"
                )
        row = await conn.fetchrow(
            "select u.role, u.status, a.email_confirmed_at is not null as confirmed "
            "from auth.users a join app.users u on u.id = a.id where a.email = $1",
            email,
        )
        print(f"after: {dict(row)}")
    finally:
        await conn.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(asyncio.run(main()))
