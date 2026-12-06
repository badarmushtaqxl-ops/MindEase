"""DEV ONLY login provider (until the Supabase project is connected).

Accounts live in the LOCAL dev database (scripts/dev_db.ps1): the user row in
app.users (+ the auth.users stub it references), and the bcrypt password hash
and department in a separate dev-only schema `dev_auth`, created on first use.
It is NOT a Supabase migration, so it can never reach the real project.

The token is signed with the local SUPABASE_JWT_SECRET in the same shape
Supabase uses (aud "authenticated", sub = user id), so every other route works
unchanged. Pure functions here; the database part is DevAuthStore.
"""

import time
import uuid
from dataclasses import dataclass

import bcrypt
import jwt
from sqlalchemy import text
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import create_async_engine
from sqlalchemy.pool import NullPool

# The fixed dev student made by scripts/dev_db.ps1 ("Continue as test student").
TEST_STUDENT_ID = uuid.UUID("d0000000-0000-4000-8000-000000000001")

# Two dev counselors (scripts/seed_dev_accounts.py, run by dev_db.ps1): one
# VERIFIED (uses the portal, can be booked), one PENDING (waiting screen).
DEV_COUNSELOR_PASSWORD = "counselor-dev-1"  # noqa: S105 (local dev database only)


@dataclass(frozen=True)
class DevCounselor:
    id: uuid.UUID
    email: str
    full_name: str
    title: str
    specialization: str
    fee_pkr: int
    verified: bool


DEV_COUNSELORS = (
    DevCounselor(
        uuid.UUID("d0000000-0000-4000-8000-000000000011"),
        "counselor.verified@dev.mindease.edu",
        "Dr. Sana Malik (dev)",
        "Clinical Psychologist",
        "Exam stress, sleep, study habits",
        0,
        True,
    ),
    DevCounselor(
        uuid.UUID("d0000000-0000-4000-8000-000000000012"),
        "counselor.pending@dev.mindease.edu",
        "Mr. Bilal Ahmed (dev)",
        "Student Counselor",
        "Time management",
        1500,
        False,
    ),
)
TOKEN_SECONDS = 30 * 24 * 3600  # dev only: the session survives app restarts for a month
UNIVERSITY_EMAIL_ENDINGS = (".edu.pk", ".edu")


@dataclass(frozen=True)
class Account:
    id: uuid.UUID
    email: str
    full_name: str
    role: str
    status: str
    password_hash: str


class EmailTaken(Exception):
    pass


def is_university_email(email: str) -> bool:
    return "@" in email and email.rsplit("@", 1)[1].endswith(UNIVERSITY_EMAIL_ENDINGS)


def hash_password(password: str) -> str:
    return bcrypt.hashpw(password.encode(), bcrypt.gensalt()).decode()


def check_password(password: str, password_hash: str) -> bool:
    return bcrypt.checkpw(password.encode(), password_hash.encode())


def make_token(user_id: uuid.UUID, email: str | None, secret: str, now: int | None = None) -> str:
    now = int(time.time()) if now is None else now
    payload = {
        "sub": str(user_id),
        "aud": "authenticated",
        "role": "authenticated",
        "iat": now,
        "exp": now + TOKEN_SECONDS,
    }
    if email:
        payload["email"] = email
    return jwt.encode(payload, secret, algorithm="HS256")


_SETUP = """
create schema if not exists dev_auth;
revoke all on schema dev_auth from public;
create table if not exists dev_auth.accounts (
  user_id       uuid primary key references app.users (id) on delete cascade,
  email         text not null unique,
  password_hash text not null,
  department    text not null default '',
  created_at    timestamptz not null default now()
)
"""


class DevAuthStore:
    """Reads and writes dev accounts with the local superuser connection."""

    def __init__(self, admin_url: str) -> None:
        self._url = admin_url

    async def _run(self, fn):
        engine = create_async_engine(self._url, poolclass=NullPool)
        try:
            async with engine.begin() as conn:
                for stmt in _SETUP.split(";"):
                    if stmt.strip():
                        await conn.execute(text(stmt))
                return await fn(conn)
        finally:
            await engine.dispose()

    async def find(self, email: str) -> Account | None:
        async def _q(conn):
            row = (
                await conn.execute(
                    text(
                        "select u.id, a.email, u.full_name, u.role, u.status, a.password_hash "
                        "from dev_auth.accounts a join app.users u on u.id = a.user_id "
                        "where a.email = :e"
                    ),
                    {"e": email},
                )
            ).first()
            return Account(*row) if row else None

        return await self._run(_q)

    async def create(
        self, *, email: str, full_name: str, department: str, password_hash: str
    ) -> Account:
        uid = uuid.uuid4()

        async def _q(conn):
            taken = await conn.execute(
                text("select 1 from dev_auth.accounts where email = :e"), {"e": email}
            )
            if taken.first():
                raise EmailTaken
            await conn.execute(text("insert into auth.users (id) values (:id)"), {"id": uid})
            await conn.execute(
                text(
                    "insert into app.users (id, role, full_name, email) "
                    "values (:id, 'student', :n, :e)"
                ),
                {"id": uid, "n": full_name, "e": email},
            )
            await conn.execute(
                text(
                    "insert into dev_auth.accounts (user_id, email, password_hash, department) "
                    "values (:id, :e, :h, :d)"
                ),
                {"id": uid, "e": email, "h": password_hash, "d": department},
            )
            return Account(uid, email, full_name, "student", "active", password_hash)

        try:
            return await self._run(_q)
        except IntegrityError as exc:  # two sign-ups with one email at the same moment
            raise EmailTaken from exc

    async def create_counselor(
        self, *, email: str, full_name: str, title: str, fee_pkr: int, password_hash: str
    ) -> Account:
        """A NEW counselor is never verified: only the admin verifies (rule 11)."""
        uid = uuid.uuid4()

        async def _q(conn):
            taken = await conn.execute(
                text("select 1 from dev_auth.accounts where email = :e"), {"e": email}
            )
            if taken.first():
                raise EmailTaken
            await conn.execute(text("insert into auth.users (id) values (:id)"), {"id": uid})
            await conn.execute(
                text(
                    "insert into app.users (id, role, full_name, email) "
                    "values (:id, 'counselor', :n, :e)"
                ),
                {"id": uid, "n": full_name, "e": email},
            )
            await conn.execute(
                text(
                    "insert into app.counselor_profiles (user_id, title, fee_pkr, verified) "
                    "values (:id, :t, :f, false)"
                ),
                {"id": uid, "t": title, "f": fee_pkr},
            )
            await conn.execute(
                text(
                    "insert into dev_auth.accounts (user_id, email, password_hash) "
                    "values (:id, :e, :h)"
                ),
                {"id": uid, "e": email, "h": password_hash},
            )
            return Account(uid, email, full_name, "counselor", "active", password_hash)

        try:
            return await self._run(_q)
        except IntegrityError as exc:
            raise EmailTaken from exc

    async def seed_dev_counselors(self) -> None:
        """Creates the two DEV_COUNSELORS if missing (safe to run again)."""
        password_hash = hash_password(DEV_COUNSELOR_PASSWORD)

        async def _q(conn):
            for c in DEV_COUNSELORS:
                p = {
                    "id": c.id,
                    "e": c.email,
                    "n": c.full_name,
                    "t": c.title,
                    "s": c.specialization,
                    "f": c.fee_pkr,
                    "v": c.verified,
                    "h": password_hash,
                }
                await conn.execute(
                    text("insert into auth.users (id) values (:id) on conflict do nothing"), p
                )
                await conn.execute(
                    text(
                        "insert into app.users (id, role, full_name, email) "
                        "values (:id, 'counselor', :n, :e) on conflict (id) do nothing"
                    ),
                    p,
                )
                await conn.execute(
                    text(
                        "insert into app.counselor_profiles (user_id, title, specialization, "
                        "fee_pkr, verified, verified_at) values (:id, :t, :s, :f, :v, "
                        "case when :v then now() end) on conflict (user_id) do nothing"
                    ),
                    p,
                )
                await conn.execute(
                    text(
                        "insert into dev_auth.accounts (user_id, email, password_hash) "
                        "values (:id, :e, :h) on conflict do nothing"
                    ),
                    p,
                )

        await self._run(_q)

    async def test_student(self) -> Account | None:
        async def _q(conn):
            row = (
                await conn.execute(
                    text(
                        "select id, coalesce(email, ''), full_name, role, status "
                        "from app.users where id = :id"
                    ),
                    {"id": TEST_STUDENT_ID},
                )
            ).first()
            return Account(*row, password_hash="") if row else None

        return await self._run(_q)
