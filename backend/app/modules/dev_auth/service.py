"""DEV ONLY login provider (until the Supabase project is connected).

Accounts live in the LOCAL dev database (scripts/dev_db.ps1): the user row in
app.users (+ the auth.users stub it references), and the bcrypt password hash
and department in a separate dev-only schema `dev_auth`, created on first use.
It is NOT a Supabase migration, so it can never reach the real project.

The token is signed with the local SUPABASE_JWT_SECRET in the same shape
Supabase uses (aud "authenticated", sub = user id), so every other route works
unchanged. Pure functions here; the database part is DevAuthStore.
"""

import json
import random
import time
import uuid
from dataclasses import dataclass
from datetime import date, timedelta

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

    async def seed_dev_admin_and_demo(self) -> None:
        """The dev admin and DEMO_STUDENTS with made-up activity, so the admin
        counts are not all hidden (groups below 5 are). Safe to run again: it
        only fills what is missing, so a later run also adds the newest days."""
        await self._run(lambda conn: _seed_admin_and_demo(conn, hash_password(DEV_ADMIN_PASSWORD)))


# --- dev admin + made-up demo students (scripts/seed_dev_accounts.py) -------

DEV_ADMIN_ID = uuid.UUID("d0000000-0000-4000-8000-000000000021")
DEV_ADMIN_EMAIL = "admin@dev.mindease.edu"
DEV_ADMIN_PASSWORD = "admin-dev-1"  # noqa: S105 (local dev database only)
DEMO_STUDENT_PASSWORD = "student-dev-1"  # noqa: S105 (local dev database only)
DEMO_DAYS = 14
# Latest level per demo student: 6 low, 7 moderate, 5 high (each group >= 5).
DEMO_LEVELS = ("low",) * 6 + ("moderate",) * 7 + ("high",) * 5
DEMO_SCORE_BANDS = {"low": (12.0, 33.0), "moderate": (36.0, 66.0), "high": (68.0, 92.0)}
DEMO_POST_ID = uuid.UUID("d0000000-0000-4000-8000-000000000301")
DEMO_REPLY_ID = uuid.UUID("d0000000-0000-4000-8000-000000000302")


def demo_student_id(i: int) -> uuid.UUID:
    return uuid.UUID(f"d0000000-0000-4000-8000-{100 + i:012d}")


def demo_student_email(i: int) -> str:
    return f"student{i + 1:02d}@demo.mindease.edu"


def demo_checkins(today: date) -> list[tuple[int, date, float, str]]:
    """(student index, day, score, level) for every made-up check-in. Pure and
    fixed (same output every run). Each student checks in on most days; the
    LAST day is the student's DEMO_LEVELS group, so the totals are known."""
    rng = random.Random(2026)  # noqa: S311 (made-up demo data, not security)
    rows = []
    for i, final_level in enumerate(DEMO_LEVELS):
        for back in range(DEMO_DAYS - 1, -1, -1):
            day = today - timedelta(days=back)
            if back > 0 and rng.random() < 0.2:  # skipped days; today never skipped
                continue
            level = final_level if back == 0 else rng.choice(("low", "moderate", "high"))
            lo, hi = DEMO_SCORE_BANDS[level]
            rows.append((i, day, round(rng.uniform(lo, hi), 2), level))
    return rows


async def _seed_admin_and_demo(conn, password_hash: str) -> None:
    await _seed_admin(conn, password_hash)
    student_hash = hash_password(DEMO_STUDENT_PASSWORD)
    for i in range(len(DEMO_LEVELS)):
        p = {
            "id": demo_student_id(i),
            "e": demo_student_email(i),
            "n": f"Demo Student {i + 1:02d}",
            "h": student_hash,
        }
        await conn.execute(
            text("insert into auth.users (id) values (:id) on conflict do nothing"), p
        )
        await conn.execute(
            text(
                "insert into app.users (id, role, full_name, email) "
                "values (:id, 'student', :n, :e) on conflict (id) do nothing"
            ),
            p,
        )
        await conn.execute(
            text(
                "insert into dev_auth.accounts (user_id, email, password_hash, department) "
                "values (:id, :e, :h, 'Demo') on conflict do nothing"
            ),
            p,
        )
    today = (await conn.execute(text("select current_date"))).scalar_one()
    for i, day, score, level in demo_checkins(today):
        await _seed_checkin(conn, demo_student_id(i), day, score, level)
    await _seed_content_use(conn)
    await _seed_appointments(conn)
    await _seed_reports(conn)


async def _seed_admin(conn, password_hash: str) -> None:
    p = {"id": DEV_ADMIN_ID, "e": DEV_ADMIN_EMAIL, "h": password_hash}
    await conn.execute(text("insert into auth.users (id) values (:id) on conflict do nothing"), p)
    await conn.execute(
        text(
            "insert into app.users (id, role, full_name, email) "
            "values (:id, 'admin', 'Dev Admin', :e) on conflict (id) do nothing"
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


async def _seed_checkin(conn, uid: uuid.UUID, day: date, score: float, level: str) -> None:
    done = await conn.execute(
        text(
            "select 1 from app.assessments where student_id = :u and checkin_date = :d "
            "and status = 'submitted'"
        ),
        {"u": uid, "d": day},
    )
    if done.first():
        return
    aid = uuid.uuid4()
    p = {
        "a": aid,
        "u": uid,
        "d": day,
        "raw": round(score * 40 / 100),
        "q": score,
        "s": score,
        "lv": level,
        "areas": json.dumps({"A": score}),
        "w": '{"q": 1}',
    }
    await conn.execute(
        text(
            "insert into app.assessments (id, student_id, checkin_date, attempt, raw, q_score, "
            "area_scores, status, submitted_at, scoring_version) values (:a, :u, :d, "
            "(select coalesce(max(attempt), 0) + 1 from app.assessments "
            "where student_id = :u and checkin_date = :d), "
            ":raw, :q, cast(:areas as jsonb), 'submitted', now(), 'dev-seed')"
        ),
        p,
    )
    await conn.execute(
        text(
            "insert into app.analysis_results (student_id, assessment_id, checkin_date, q_score, "
            "weights_used, final_score, level, scoring_version) values (:u, :a, :d, :q, "
            "cast(:w as jsonb), :s, :lv, 'dev-seed')"
        ),
        p,
    )


async def _seed_content_use(conn) -> None:
    """Favourites and ratings on the first three active items: 12, 7 and 3
    favourites (the last one stays hidden), 8 and 6 ratings."""
    items = (
        (
            await conn.execute(
                text("select id from app.content_items where is_active order by slug limit 3")
            )
        )
        .scalars()
        .all()
    )
    fav_counts, rating_counts = (12, 7, 3), (8, 6, 0)
    for item, favs, ratings in zip(items, fav_counts, rating_counts, strict=False):
        for i in range(favs):
            await conn.execute(
                text(
                    "insert into app.content_favourites (student_id, content_id) "
                    "values (:u, :c) on conflict do nothing"
                ),
                {"u": demo_student_id(i), "c": item},
            )
        for i in range(ratings):
            await conn.execute(
                text(
                    "insert into app.activity_ratings (student_id, kind, content_id, "
                    "before_rating, after_rating) select :u, 'content', :c, :b, :a "
                    "where not exists (select 1 from app.activity_ratings "
                    "where student_id = :u and content_id = :c)"
                ),
                {"u": demo_student_id(i), "c": item, "b": 7 - i % 3, "a": 4 - i % 2},
            )


# (student index, hours from now, status, session type)
DEMO_APPOINTMENTS = (
    (0, -120, "completed", "video"),
    (1, -96, "completed", "chat"),
    (2, -72, "completed", "voice"),
    (3, -48, "cancelled", "video"),
    (4, -30, "rejected", "chat"),
    (5, 26, "confirmed", "video"),
    (6, 50, "confirmed", "voice"),
    (7, 74, "pending", "video"),
    (8, 98, "pending", "chat"),
    (9, 122, "pending", "in_person"),
)


async def _seed_appointments(conn) -> None:
    counselor = DEV_COUNSELORS[0].id  # the verified dev counselor
    for i, hours, status, kind in DEMO_APPOINTMENTS:
        await conn.execute(
            text(
                "insert into app.appointments (student_id, counselor_id, starts_at, session_type, "
                "fee_pkr, status) select :u, :c, date_trunc('hour', now()) + make_interval("
                "hours => :h), :k, 0, :s where exists (select 1 from app.users where id = :c) "
                "and not exists (select 1 from app.appointments where student_id = :u "
                "and counselor_id = :c)"
            ),
            {"u": demo_student_id(i), "c": counselor, "h": hours, "k": kind, "s": status},
        )


async def _seed_reports(conn) -> None:
    """One reported post and one reported reply (made-up text), for the
    reported-posts screen; the community itself stays hidden."""
    author, other = demo_student_id(10), demo_student_id(11)
    await conn.execute(
        text(
            "insert into app.community_posts (id, author_id, author_alias, text, status) "
            "values (:id, :a, 'CalmRiver42', 'Exams next week and I cannot focus at all. "
            "Anyone else? (demo post)', 'under_review') on conflict do nothing"
        ),
        {"id": DEMO_POST_ID, "a": author},
    )
    await conn.execute(
        text(
            "insert into app.post_replies (id, post_id, author_id, author_alias, text, status) "
            "values (:id, :p, :a, 'QuietMaple7', 'Try short breaks every 25 minutes. "
            "(demo reply)', 'under_review') on conflict do nothing"
        ),
        {"id": DEMO_REPLY_ID, "p": DEMO_POST_ID, "a": other},
    )
    for i, reason in ((12, "unkind"), (13, "spam")):
        await conn.execute(
            text(
                "insert into app.post_reports (post_id, reporter_id, reason) "
                "select :p, :r, :why where not exists (select 1 from app.post_reports "
                "where post_id = :p and reporter_id = :r)"
            ),
            {"p": DEMO_POST_ID, "r": demo_student_id(i), "why": reason},
        )
    await conn.execute(
        text(
            "insert into app.post_reports (reply_id, reporter_id, reason) "
            "select :p, :r, 'harmful' where not exists (select 1 from app.post_reports "
            "where reply_id = :p and reporter_id = :r)"
        ),
        {"p": DEMO_REPLY_ID, "r": demo_student_id(14)},
    )
