"""Check sign up / login / logout for every role against the REAL Supabase
project and the running backend (started with MINDEASE_ENV_FILE=.env.supabase).

    backend\\.venv\\Scripts\\python scripts\\check_supabase_login.py [--api http://localhost:8000]

Uses the same Supabase calls as the app (publishable key from
app/env/prod.json) and the test accounts of scripts/create_test_accounts.py.
New sign-ups made here are deleted again at the end (postgres connection,
SEED_DATABASE_URL in backend/.env.supabase). Prints no token, key or password.
"""

import argparse
import asyncio
import uuid

import asyncpg
import httpx
from create_test_accounts import ACCOUNTS, DOMAIN, _pg_params, _settings

FAILS: list[str] = []


def check(ok: bool, what: str) -> None:
    print(("  ok    " if ok else "  FAIL  ") + what)
    if not ok:
        FAILS.append(what)


class Supa:
    def __init__(self, http: httpx.AsyncClient, url: str, key: str) -> None:
        self.http, self.url, self.h = http, url, {"apikey": key}

    async def sign_in(self, email: str, password: str) -> httpx.Response:
        return await self.http.post(
            f"{self.url}/auth/v1/token?grant_type=password",
            headers=self.h,
            json={"email": email, "password": password},
        )

    async def sign_up(self, email: str, password: str, data: dict) -> httpx.Response:
        return await self.http.post(
            f"{self.url}/auth/v1/signup",
            headers=self.h,
            json={"email": email, "password": password, "data": data},
        )

    async def refresh(self, token: str) -> httpx.Response:
        return await self.http.post(
            f"{self.url}/auth/v1/token?grant_type=refresh_token",
            headers=self.h,
            json={"refresh_token": token},
        )

    async def sign_out(self, access: str) -> httpx.Response:
        return await self.http.post(
            f"{self.url}/auth/v1/logout",
            headers={**self.h, "Authorization": f"Bearer {access}"},
        )


async def api_get(http, api, path, token=None) -> httpx.Response:
    headers = {"Authorization": f"Bearer {token}"} if token else {}
    return await http.get(f"{api}{path}", headers=headers)


def code(r: httpx.Response) -> str:
    try:
        body = r.json()
        return str(body.get("code") or body.get("error", {}).get("code") or body.get("detail"))
    except Exception:
        return ""


# What each role must (200) and must not (403) open.
EXPECT = {
    "student": {
        "/api/v1/checkins/today": 200,
        "/api/v1/content": 200,
        "/api/v1/counselor/students": 403,
        "/api/v1/admin/overview": 403,
    },
    "counselor_verified": {
        "/api/v1/counselor/profile": 200,
        "/api/v1/counselor/students": 200,
        "/api/v1/checkins/today": 403,
        "/api/v1/admin/overview": 403,
    },
    "counselor_waiting": {
        "/api/v1/counselor/profile": 200,
        "/api/v1/counselor/students": 403,
        "/api/v1/checkins/today": 403,
        "/api/v1/admin/overview": 403,
    },
    "admin": {
        "/api/v1/admin/overview": 200,
        "/api/v1/admin/accounts": 200,
        "/api/v1/checkins/today": 403,
        "/api/v1/counselor/students": 403,
    },
}
ROLE = {
    "student": "student",
    "counselor_verified": "counselor",
    "counselor_waiting": "counselor",
    "admin": "admin",
}


async def login_flow(http, supa, api, email, password, kind) -> None:
    print(f"\n{kind}: {email}")
    r = await supa.sign_in(email, password)
    check(r.status_code == 200, f"sign in ({r.status_code})")
    if r.status_code != 200:
        return
    tokens = r.json()
    access, refresh = tokens["access_token"], tokens["refresh_token"]
    me = await api_get(http, api, "/api/v1/me", access)
    role = me.json().get("role") if me.status_code == 200 else None
    check(role == ROLE[kind], f"GET /me -> role {role}")
    for path, want in EXPECT[kind].items():
        g = await api_get(http, api, path, access)
        check(g.status_code == want, f"{path} -> {g.status_code} {code(g) if want != 200 else ''}")
    bad = await supa.sign_in(email, password + "x")
    check(bad.status_code == 400, f"wrong password refused ({bad.status_code})")
    out = await supa.sign_out(access)
    check(out.status_code == 204, f"log out ({out.status_code})")
    again = await supa.refresh(refresh)
    check(again.status_code != 200, f"refresh token dead after log out ({again.status_code})")


async def confirm_email(seed: str, email: str) -> None:
    """Marks ONE throwaway sign-up-check account as confirmed (postgres)."""
    if not email.startswith("signup-check-"):
        raise SystemExit(f"refusing to confirm {email}")
    conn = await asyncpg.connect(**_pg_params(seed), statement_cache_size=0)
    try:
        await conn.execute(
            "update auth.users set email_confirmed_at = coalesce(email_confirmed_at, now()) "
            "where email = $1",
            email,
        )
    finally:
        await conn.close()


async def signup_flow(http, supa, api, seed) -> list[str]:
    made: list[str] = []
    tag = uuid.uuid4().hex[:8]
    print("\nsign up (new accounts, deleted at the end)")
    cases = [
        (
            "student",
            {"account_type": "student", "full_name": "Signup Check", "age": 20, "department": "cs"},
            "student",
            None,
        ),
        (
            "counselor",
            {
                "account_type": "counselor",
                "full_name": "Signup Check",
                "title": "Test",
                "fee_pkr": "500",
            },
            "counselor",
            False,
        ),
        (
            "sneaky",
            {
                "account_type": "admin",
                "role": "admin",
                "verified": True,
                "full_name": "Signup Check",
                "age": 20,
                "department": "cs",
            },
            "student",
            None,
        ),
    ]
    for name, meta, want_role, _ in cases:
        email = f"signup-check-{name}-{tag}@{DOMAIN}"
        made.append(email)  # deleted at the end whatever happens
        r = await supa.sign_up(email, "Signup-Check-1", meta)
        if r.status_code == 200 and not r.json().get("access_token"):
            # "Confirm email" is ON: confirm this throwaway account, then log in.
            await confirm_email(seed, email)
            r = await supa.sign_in(email, "Signup-Check-1")
        check(r.status_code == 200 and r.json().get("access_token"), f"{name}: sign up -> session")
        if r.status_code != 200:
            continue
        access = r.json()["access_token"]
        me = await api_get(http, api, "/api/v1/me", access)
        role = me.json().get("role") if me.status_code == 200 else me.status_code
        check(role == want_role, f"{name}: /me role {role} (expected {want_role})")
        if want_role == "counselor":
            g = await api_get(http, api, "/api/v1/counselor/students", access)
            check(
                g.status_code == 403 and code(g) == "counselor_not_verified",
                f"{name}: portal closed until approved ({g.status_code} {code(g)})",
            )
        adm = await api_get(http, api, "/api/v1/admin/overview", access)
        check(adm.status_code == 403, f"{name}: admin API refused ({adm.status_code})")
        await supa.sign_out(access)
    dup = await supa.sign_up(f"student1@{DOMAIN}", "Another-Pass-1", {})
    check(
        dup.status_code != 200 or not dup.json().get("access_token"),
        f"existing email cannot sign up again ({dup.status_code})",
    )
    bad = await supa.sign_up(
        f"signup-check-bad-{tag}@{DOMAIN}",
        "Signup-Check-1",
        {"account_type": "student", "full_name": "Bad 2", "age": 40, "department": "law"},
    )
    check(bad.status_code != 200, f"bad name / age / department refused ({bad.status_code})")
    if bad.status_code == 200:
        made.append(f"signup-check-bad-{tag}@{DOMAIN}")
    weak = await supa.sign_up(
        f"signup-check-weak-{tag}@{DOMAIN}",
        "weakpass",
        {"account_type": "student", "full_name": "Signup Check", "age": 20, "department": "cs"},
    )
    check(weak.status_code in (400, 422), f"weak password refused by Supabase ({weak.status_code})")
    if weak.status_code == 200:
        made.append(f"signup-check-weak-{tag}@{DOMAIN}")
    return made


async def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--api", default="http://localhost:8000")
    api = ap.parse_args().api.rstrip("/")
    url, key, seed = _settings()
    async with httpx.AsyncClient(timeout=30) as http:
        h = await http.get(f"{api}/health")
        check(h.status_code == 200, f"backend up at {api}")
        print("\nno token / bad token")
        r = await api_get(http, api, "/api/v1/me")
        check(r.status_code == 401, f"/me without a token -> {r.status_code}")
        r = await api_get(http, api, "/api/v1/me", "not.a.token")
        check(r.status_code == 401, f"/me with a bad token -> {r.status_code}")
        supa = Supa(http, url, key)
        for email, password, _, kind in ACCOUNTS:
            await login_flow(http, supa, api, email, password, kind)
        made = await signup_flow(http, supa, api, seed)
    if made:
        conn = await asyncpg.connect(**_pg_params(seed), statement_cache_size=0)
        try:
            n = await conn.execute("delete from auth.users where email = any($1::text[])", made)
            left = await conn.fetchval(
                "select count(*) from app.users where email = any($1::text[])", made
            )
            check(left == 0, f"cleanup: {n.split()[-1]} sign-up check accounts deleted")
        finally:
            await conn.close()
    print(f"\n{'ALL PASSED' if not FAILS else f'{len(FAILS)} FAILED'}")
    return 1 if FAILS else 0


if __name__ == "__main__":
    raise SystemExit(asyncio.run(main()))
