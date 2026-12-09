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
import math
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

from app.scoring.levels import level_for

# The fixed dev student made by scripts/dev_db.ps1 ("Continue as test student").
TEST_STUDENT_ID = uuid.UUID("d0000000-0000-4000-8000-000000000001")

# Two dev counselors (scripts/seed_dev_accounts.py, run by dev_db.ps1): one
# VERIFIED (uses the portal, can be booked), one PENDING (waiting screen).
DEV_COUNSELOR_PASSWORD = "Counselor-dev-1"  # noqa: S105 (local dev database only)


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

    async def set_password(self, email: str, password_hash: str) -> None:
        async def _q(conn):
            await conn.execute(
                text("update dev_auth.accounts set password_hash = :h where email = :e"),
                {"h": password_hash, "e": email},
            )

        await self._run(_q)

    async def create(
        self, *, email: str, full_name: str, age: int, department: str, password_hash: str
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
                    "insert into app.users (id, role, full_name, email, age, department) "
                    "values (:id, 'student', :n, :e, :a, :d)"
                ),
                {"id": uid, "n": full_name, "e": email, "a": age, "d": department},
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
                await _upsert_dev_login(conn, p)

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
        """The dev admin and a SMALL set of made-up demo students with a few
        weeks of activity (DEMO_STUDENTS). Safe to run again: it only fills
        what is missing, so a later run also adds the newest days."""
        await self._run(lambda conn: _seed_admin_and_demo(conn, hash_password(DEV_ADMIN_PASSWORD)))


# --- dev admin + made-up DEMO data (scripts/seed_dev_accounts.py) ----------
# Everything below is MADE-UP demo data for the local dev database only:
# names end in "(demo)", emails are @demo.mindease.edu. With so few students
# the dev .env sets ADMIN_MIN_GROUP_SIZE=1 so the dashboard has numbers
# (DECISIONS 2026-12-07); the real rule stays 5.

DEV_ADMIN_ID = uuid.UUID("d0000000-0000-4000-8000-000000000021")
DEV_ADMIN_EMAIL = "admin@dev.mindease.edu"
DEV_ADMIN_PASSWORD = "Admin-dev-1"  # noqa: S105 (local dev database only)
DEMO_STUDENT_PASSWORD = "Student-dev-1"  # noqa: S105 (local dev database only)
DEMO_SEED_VERSION = "3"  # v1 = 18 students; v3 = activity log entries name their target
DEMO_DAYS = 28
OLD_DEMO_STUDENTS = 18
# (name, the shape of the stress score over the four weeks)
DEMO_STUDENTS = (
    ("Ayesha K. (demo)", "exams"),  # rising as exams come closer
    ("Bilal R. (demo)", "calming"),  # high at first, then calmer
    ("Hira S. (demo)", "steady"),  # low and steady
    ("Usman T. (demo)", "wavy"),  # up and down around moderate
    ("Zainab M. (demo)", "high"),  # high, slowly improving
)
DEMO_POST_ID = uuid.UUID("d0000000-0000-4000-8000-000000000301")
DEMO_REPLY_ID = uuid.UUID("d0000000-0000-4000-8000-000000000302")


def demo_student_id(i: int) -> uuid.UUID:
    return uuid.UUID(f"d0000000-0000-4000-8000-{100 + i:012d}")


def demo_student_email(i: int) -> str:
    return f"student{i + 1}@demo.mindease.edu"


def _shape(pattern: str, t: float, back: int) -> float:
    """Score 0–100 for a day; t goes 0 → 1 from four weeks ago to today."""
    match pattern:
        case "exams":
            return 28 + 46 * t
        case "calming":
            return 76 - 44 * t
        case "steady":
            return 22 + 6 * math.sin(back / 2)
        case "wavy":
            return 50 + 20 * math.sin(back / 3)
        case _:
            return 84 - 16 * t


def demo_checkins(today: date) -> list[tuple[int, date, float, str]]:
    """(student index, day, score, level) for every made-up check-in, oldest
    first per student. Pure and fixed. Some days are skipped; the last
    student skips today, so "active today" is 4 of 5."""
    rng = random.Random(2026)  # noqa: S311 (made-up demo data, not security)
    rows = []
    for i, (_, pattern) in enumerate(DEMO_STUDENTS):
        for back in range(DEMO_DAYS - 1, -1, -1):
            skip = rng.random() < 0.18
            if (back == 0 and i == len(DEMO_STUDENTS) - 1) or (back > 0 and skip):
                continue
            t = (DEMO_DAYS - 1 - back) / (DEMO_DAYS - 1)
            score = _shape(pattern, t, back) + rng.uniform(-6, 6)
            score = round(min(95.0, max(5.0, score)), 2)
            rows.append((i, today - timedelta(days=back), score, level_for(score)))
    return rows


async def _upsert_dev_login(conn, p: dict) -> None:
    """The dev login row; the password is reset to the documented one."""
    await conn.execute(
        text(
            "insert into dev_auth.accounts (user_id, email, password_hash) values (:id, :e, :h) "
            "on conflict (user_id) do update set password_hash = excluded.password_hash"
        ),
        p,
    )


async def _seed_admin_and_demo(conn, password_hash: str) -> None:
    await _seed_admin(conn, password_hash)
    await conn.execute(
        text("create table if not exists dev_auth.meta (key text primary key, value text)")
    )
    version = (
        await conn.execute(text("select value from dev_auth.meta where key = 'demo_seed'"))
    ).scalar()
    fresh = version != DEMO_SEED_VERSION
    if fresh:  # an older demo set: remove it (made-up rows only), then start again
        old = [demo_student_id(i) for i in range(OLD_DEMO_STUDENTS)]
        await conn.execute(text("delete from auth.users where id = any(:ids)"), {"ids": old})
        await conn.execute(
            text(
                "insert into dev_auth.meta values ('demo_seed', :v) "
                "on conflict (key) do update set value = excluded.value"
            ),
            {"v": DEMO_SEED_VERSION},
        )
    student_hash = hash_password(DEMO_STUDENT_PASSWORD)
    for i, (name, _) in enumerate(DEMO_STUDENTS):
        p = {"id": demo_student_id(i), "e": demo_student_email(i), "n": name, "h": student_hash}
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
        await _upsert_dev_login(conn, p)
    today = (await conn.execute(text("select app.local_today()"))).scalar_one()
    for i, day, score, level in demo_checkins(today):
        await _seed_checkin(conn, demo_student_id(i), day, score, level)
    await _seed_content_use(conn, today)
    await _seed_reports(conn)
    if fresh:
        await _seed_appointments(conn)
        await _seed_activity(conn)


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
    await _upsert_dev_login(conn, p)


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


# (content slug, students who favourite it, (before, after) rating per student)
DEMO_CONTENT_USE = (
    ("breathing-478", 4, ((8, 5), (7, 4), (6, 4), (8, 6), (9, 6))),
    ("recitation-ar-rahman", 3, ((7, 3), (6, 3), (8, 4))),
    ("nature-sounds-20", 2, ((6, 4), (7, 5))),
    ("sleep-wind-down", 2, ((7, 5),)),
    ("music-weightless", 1, ()),
)


async def _seed_content_use(conn, today: date) -> None:
    """Favourites, before → after ratings and views (one per student, item and
    day) for a few library items, if those items exist."""
    for k, (slug, favs, ratings) in enumerate(DEMO_CONTENT_USE):
        cid = (
            await conn.execute(
                text("select id from app.content_items where slug = :s"), {"s": slug}
            )
        ).scalar()
        if cid is None:
            continue
        for i in range(len(DEMO_STUDENTS)):
            u = demo_student_id(i)
            if i < favs:
                await conn.execute(
                    text(
                        "insert into app.content_favourites (student_id, content_id) "
                        "values (:u, :c) on conflict do nothing"
                    ),
                    {"u": u, "c": cid},
                )
            if i < len(ratings):
                await conn.execute(
                    text(
                        "insert into app.activity_ratings (student_id, kind, content_id, "
                        "before_rating, after_rating) select :u, 'content', :c, :b, :a "
                        "where not exists (select 1 from app.activity_ratings "
                        "where student_id = :u and content_id = :c)"
                    ),
                    {"u": u, "c": cid, "b": ratings[i][0], "a": ratings[i][1]},
                )
            for back in range(0, 21, 3 + k + i % 2):
                await conn.execute(
                    text(
                        "insert into app.content_views (content_id, student_id, viewed_on) "
                        "values (:c, :u, :d) on conflict do nothing"
                    ),
                    {"c": cid, "u": u, "d": today - timedelta(days=back)},
                )


# (student index, hours from now, status, session type) — 4 appointments
DEMO_APPOINTMENTS = (
    (0, -72, "completed", "video"),
    (1, 26, "confirmed", "video"),
    (2, 50, "pending", "chat"),
    (3, -30, "cancelled", "voice"),
)


async def _seed_appointments(conn) -> None:
    counselor = DEV_COUNSELORS[0].id  # the verified dev counselor
    for i, hours, status, kind in DEMO_APPOINTMENTS:
        await conn.execute(
            text(
                "insert into app.appointments (student_id, counselor_id, starts_at, session_type, "
                "fee_pkr, status, created_at) select :u, :c, date_trunc('hour', now()) + "
                "make_interval(hours => :h), :k, 0, :s, now() - make_interval(days => :ago) "
                "where exists (select 1 from app.users where id = :c) "
                "and not exists (select 1 from app.appointments where student_id = :u "
                "and counselor_id = :c)"
            ),
            {
                "u": demo_student_id(i),
                "c": counselor,
                "h": hours,
                "k": kind,
                "s": status,
                "ago": 2 + i * 3,
            },
        )


# (actor: admin / counselor / student / system, action, category, target kind,
#  target: content slug / demo student index of the appointment / "counselor", days ago)
DEMO_ACTIVITY = (
    ("system", "demo_data_loaded", "system", None, None, 0),
    ("student", "checkin_finished", "checkin", None, None, 0),
    ("student", "appointment_booked", "appointment", "appointment", 2, 1),
    ("counselor", "appointment_confirmed", "appointment", "appointment", 1, 1),
    ("admin", "content_thumbnail_set", "content", "content", "breathing-478", 2),
    ("counselor", "appointment_completed", "appointment", "appointment", 0, 3),
    ("admin", "content_updated", "content", "content", "meditation-de-stress-5", 4),
    ("admin", "counselor_approved", "account", "user", "counselor", 6),
)
DEMO_ACTIONS = tuple(a[1] for a in DEMO_ACTIVITY)


async def _demo_target(conn, kind, ref):
    if kind == "content":
        q, p = "select id from app.content_items where slug = :r", {"r": ref}
    elif kind == "appointment":
        q, p = (
            "select id from app.appointments where student_id = :r limit 1",
            {"r": demo_student_id(ref)},
        )
    elif kind == "user":
        return DEV_COUNSELORS[0].id
    else:
        return None
    return (await conn.execute(text(q), p)).scalar()


async def _seed_activity(conn) -> None:
    actors = {"admin": DEV_ADMIN_ID, "counselor": DEV_COUNSELORS[0].id}
    # Older demo lines (without a target) go; real lines stay.
    await conn.execute(
        text(
            "delete from app.activity_log where target_id is null and action = any(:a) "
            "and (actor_id is null or actor_id = any(:ids))"
        ),
        {"a": list(DEMO_ACTIONS), "ids": list(actors.values())},
    )
    for role, action, category, kind, ref, ago in DEMO_ACTIVITY:
        actor = actors.get(role)
        if (
            actor is not None
            and (
                await conn.execute(text("select 1 from app.users where id = :id"), {"id": actor})
            ).first()
            is None
        ):
            continue
        await conn.execute(
            text(
                "insert into app.activity_log (actor_id, actor_role, action, category, "
                "target_kind, target_id, created_at) values (:a, :r, :act, :cat, :k, :t, "
                "now() - make_interval(days => :ago, hours => :h))"
            ),
            {
                "a": actor,
                "r": role,
                "act": action,
                "cat": category,
                "k": kind,
                "t": await _demo_target(conn, kind, ref),
                "ago": ago,
                "h": 2,
            },
        )


async def _seed_reports(conn) -> None:
    """One reported post and one reported reply (made-up text), for the
    reported-posts page; the community itself stays hidden."""
    author, other = demo_student_id(3), demo_student_id(4)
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
    for i, reason in ((0, "unkind"), (1, "spam")):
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
        {"p": DEMO_REPLY_ID, "r": demo_student_id(2)},
    )
