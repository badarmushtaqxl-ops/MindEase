"""Create the TEST accounts on the real Supabase project (test data only).

    backend\\.venv\\Scripts\\python scripts\\create_test_accounts.py

1. Signs every account up through the normal Supabase sign-up (publishable
   key, the same call the app makes), so the database trigger makes the
   app.users row: a student, or an UNVERIFIED counselor.
2. Then, with the postgres connection (SEED_DATABASE_URL), does the two things
   no sign-up may ever do: makes the admin an admin and verifies ONE counselor.

Safe to run again (existing accounts are kept; passwords are not changed).
Reads SUPABASE_URL + SUPABASE_PUBLISHABLE_KEY from app/env/prod.json and
SEED_DATABASE_URL from backend/.env.supabase. Prints no key or password.
The accounts and their TEST passwords are listed in docs/TEST-ACCOUNTS.md.
"""

import asyncio
import json
import re
import sys
import urllib.parse as up
from pathlib import Path

import asyncpg
import httpx

ROOT = Path(__file__).resolve().parents[1]
DOMAIN = "mindease-test.com"

# Names may hold letters only (no digits): "Test Student One".
_WORDS = {1: "One", 2: "Two", 3: "Three", 4: "Four", 5: "Five"}

# (email, password, metadata, kind) — TEST passwords only, never a real one.
ACCOUNTS = [
    # The sign-up trigger makes a student first (age / department required,
    # migration 0019); the admin role is set below and those two cleared.
    (
        f"admin@{DOMAIN}",
        "Test-Admin-1",
        {"full_name": "Test Admin", "age": 30, "department": "other"},
        "admin",
    ),
    (
        f"counselor1@{DOMAIN}",
        "Test-Counselor-1",
        {
            "account_type": "counselor",
            "full_name": "Test Counselor One",
            "title": "Clinical Psychologist (test)",
            "fee_pkr": "0",
        },
        "counselor_verified",
    ),
    (
        f"counselor2@{DOMAIN}",
        "Test-Counselor-2",
        {
            "account_type": "counselor",
            "full_name": "Test Counselor Two",
            "title": "Counselor (test)",
            "fee_pkr": "1500",
        },
        "counselor_waiting",
    ),
] + [
    (
        f"student{i}@{DOMAIN}",
        f"Test-Student-{i}",
        {
            "account_type": "student",
            "full_name": f"Test Student {_WORDS[i]}",
            "age": 19 + i,
            "department": ("cs", "se", "ece", "ms", "math")[i - 1],
        },
        "student",
    )
    for i in range(1, 6)
]


def _settings() -> tuple[str, str, str]:
    app_env = json.loads((ROOT / "app/env/prod.json").read_text(encoding="utf-8"))
    env = (ROOT / "backend/.env.supabase").read_text(encoding="utf-8")
    m = re.search(r"^SEED_DATABASE_URL=(.*)$", env, re.M)
    if not m or not m.group(1).strip():
        sys.exit("SEED_DATABASE_URL is missing in backend/.env.supabase")
    return (
        app_env["SUPABASE_URL"].rstrip("/"),
        app_env["SUPABASE_PUBLISHABLE_KEY"],
        m.group(1).strip(),
    )


def _pg_params(url: str) -> dict:
    """Split by hand: the password may hold '@' that is not URL-encoded."""
    p = up.urlsplit(url)
    return {
        "host": p.hostname,
        "port": p.port or 5432,
        "user": up.unquote(p.username or ""),
        "password": up.unquote(p.password or ""),
        "database": p.path.lstrip("/") or "postgres",
    }


async def main() -> int:
    url, key, seed = _settings()
    headers = {"apikey": key, "Content-Type": "application/json"}
    async with httpx.AsyncClient(timeout=20) as http:
        for email, password, meta, _ in ACCOUNTS:
            r = await http.post(
                f"{url}/auth/v1/signup",
                headers=headers,
                json={"email": email, "password": password, "data": meta},
            )
            body = r.json() if r.content else {}
            code = body.get("error_code") or body.get("code")
            if r.status_code == 200:
                print(f"created   {email}")
            elif code in ("user_already_exists", "email_exists"):
                print(f"exists    {email}")
            else:
                print(f"FAILED    {email}: HTTP {r.status_code} {code} {body.get('msg', '')}")
                return 1

    conn = await asyncpg.connect(**_pg_params(seed), statement_cache_size=0)
    try:
        async with conn.transaction():
            # With "Confirm email" ON these made-up addresses can never get the
            # email (no mailbox): confirm the TEST accounts here.
            await conn.execute(
                "update auth.users set email_confirmed_at = coalesce(email_confirmed_at, now()) "
                "where email = any($1::text[])",
                [a[0] for a in ACCOUNTS],
            )
            for email, _, _, kind in ACCOUNTS:
                if kind == "admin":
                    await conn.execute(
                        "update app.users set role = 'admin', age = null, department = null "
                        "where email = $1",
                        email,
                    )
                    await conn.execute(
                        "delete from app.counselor_profiles where user_id = "
                        "(select id from app.users where email = $1)",
                        email,
                    )
                elif kind == "counselor_verified":
                    await conn.execute(
                        "update app.counselor_profiles set verified = true, "
                        "verified_at = coalesce(verified_at, now()) "
                        "where user_id = (select id from app.users where email = $1)",
                        email,
                    )
        rows = await conn.fetch(
            "select u.email, u.role, u.status, cp.verified "
            "from app.users u left join app.counselor_profiles cp on cp.user_id = u.id "
            "where u.email like $1 order by u.role, u.email",
            f"%@{DOMAIN}",
        )
    finally:
        await conn.close()
    print("\nrole        verified  email")
    for r in rows:
        v = "" if r["verified"] is None else ("yes" if r["verified"] else "no")
        print(f"{r['role']:<11} {v:<9} {r['email']}  ({r['status']})")
    return 0


if __name__ == "__main__":
    raise SystemExit(asyncio.run(main()))
