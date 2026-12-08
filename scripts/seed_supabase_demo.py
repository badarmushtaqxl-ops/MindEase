r"""Fill the REAL Supabase project with clearly marked DEMO data (made-up only).

The admin dashboard hides every group smaller than 5 (rule 14), so with only
the 5 test students it shows almost nothing. This adds 50 made-up students so
every chart shows numbers under the real rule:

  * 50 students "<name> (demo)", emails demo01..demo50@demo.mindease.edu,
    marked `raw_app_meta_data.mindease_demo = true`, NO password (nobody can
    log in with them); each has an age (18–26) and a department, and joins
    through the real sign-up trigger (which only accepts letters, so it gets
    "Ali H Demo" and the shown name becomes "Ali H. (demo)" right after)
  * varied use: some check in nearly every day, some every other day, a few
    joined only days ago; score shapes steady / calming / wavy / exams
  * 30 days of check-ins (latest result: 17 low, 18 moderate, 15 high), each
    scored by the REAL rules (`app/scoring`: habit curves + combine + levels;
    no diary, so the weights are re-balanced over Q and H — rule 21)
  * habits (sleep, screen time, steps; some days skipped)
  * content views, favourites and before → after ratings (5+ per top item),
    a few breathing ratings
  * 6 appointments with counselor1@mindease-test.com (completed, confirmed,
    pending, cancelled) and sharing consent from the students who met them

No diary text, chat, notes or real person anywhere.

    backend\.venv\Scripts\python scripts\seed_supabase_demo.py            # show the plan only
    backend\.venv\Scripts\python scripts\seed_supabase_demo.py --yes      # write it
    backend\.venv\Scripts\python scripts\seed_supabase_demo.py --remove --yes

Safe to run again (it only adds what is missing; a later day adds that day's
check-ins). --remove deletes every demo student; all their rows go with them
(foreign keys cascade). Reads SEED_DATABASE_URL from backend/.env.supabase.
Prints no password or key.
"""

import argparse
import asyncio
import json
import math
import random
import sys
import uuid
from dataclasses import dataclass, field
from datetime import UTC, date, datetime, timedelta
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "backend"))
sys.path.insert(0, str(ROOT / "scripts"))

from app.scoring.combine import combine  # noqa: E402
from app.scoring.constants import AREAS, RAW_MAX, RESULT_SCORING_VERSION  # noqa: E402
from app.scoring.habits import h_score, habit_parts  # noqa: E402

DEMO_DOMAIN = "demo.mindease.edu"
DEMO_FLAG = "mindease_demo"
DEMO_TAG = "demo-seed"  # in scoring_version, so a demo row is visible as such
DEMO_DAYS = 30
COUNSELOR_EMAIL = "counselor1@mindease-test.com"

# Made-up first names + surname initials (no real person). 50 students.
_FIRST = (
    "Ali Amna Danish Fatima Hamza Iqra Junaid Kinza Mahnoor Noman "
    "Omer Rabia Saad Sana Taha Urooj Waleed Yusra Zain Areeba "
    "Bilal Hira Faizan Laiba Usman Aiman Haris Maryam Talha Zoya "
    "Ahmed Noor Fahad Eman Shayan Anam Rayyan Hafsa Moiz Ayesha "
    "Hassan Mehwish Arham Sidra Huzaifa Alishba Shahzaib Javeria Imran Komal"
).split()
_INITIALS = "HFKZNSAMRJBTWLQPDCGEVYXOI"
# latest level per student: 17 low, 18 moderate, 15 high (all groups >= 5)
_LEVELS = ("low",) * 17 + ("moderate",) * 18 + ("high",) * 15
_PATTERNS = ("steady", "calming", "wavy", "exams", "steady", "wavy", "calming")
_DEPARTMENTS = ("cs", "se", "ece", "me", "ce", "ms", "math", "phy", "hum", "other")
# how often a student skips a day (0 = every day): varied habits of use
_SKIP = (0.05, 0.15, 0.25, 0.35, 0.5)


def _students() -> tuple[tuple[str, str, str, int, int, str, float], ...]:
    """(shown name, latest level, score shape, joined days ago, age,
    department code, skip chance) for each made-up student. Every 7th
    student joined recently (a newcomer with a short history)."""
    rows = []
    for i, first in enumerate(_FIRST):
        level = _LEVELS[(i * 7) % 50]  # spread the levels over the list
        joined = 2 + (i * 3) % 18 if i % 7 == 6 else 35 + i % 12
        rows.append(
            (
                f"{first} {_INITIALS[i % len(_INITIALS)]}. (demo)",
                level,
                "exams" if level == "high" and i % 3 == 0 else _PATTERNS[i % len(_PATTERNS)],
                joined,
                18 + (i * 5) % 9,  # 18–26
                _DEPARTMENTS[i % len(_DEPARTMENTS)],
                _SKIP[i % len(_SKIP)],
            )
        )
    return tuple(rows)


# (shown name, latest level, shape, joined days ago, age, department, skip chance)
DEMO_STUDENTS = _students()
LEVEL_TARGET = {"low": 22.0, "moderate": 51.0, "high": 80.0}

# (slug, favourites, (before, after) ratings 1–10) — 5+ so the admin sees them
DEMO_CONTENT_USE = (
    ("breathing-478", 9, ((8, 5), (7, 4), (6, 4), (8, 6), (9, 6), (7, 5), (8, 5))),
    ("recitation-ar-rahman", 7, ((7, 3), (6, 3), (8, 4), (7, 4), (6, 4), (9, 5))),
    ("nature-sounds-20", 6, ((6, 4), (7, 5), (6, 5), (8, 5), (7, 6))),
    ("meditation-de-stress-5", 5, ((7, 5), (8, 6), (6, 4), (7, 4), (9, 7))),
    ("sleep-wind-down", 5, ((7, 5), (6, 5), (8, 6), (7, 6), (6, 4))),
    ("pomodoro-study", 3, ((6, 5), (5, 4))),
    ("music-weightless", 2, ()),
)
# breathing screen ratings (no content item): (student index, before, after)
DEMO_BREATHING = (
    (0, 6, 4),
    (7, 7, 5),
    (8, 8, 5),
    (14, 9, 6),
    (15, 8, 6),
    (16, 7, 6),
    (22, 8, 5),
    (31, 7, 4),
    (40, 6, 5),
    (45, 9, 7),
)

# (student index, hours from now, status, session type, consent given)
DEMO_APPOINTMENTS = (
    (14, -96, "completed", "video", True),
    (7, -50, "completed", "chat", True),
    (16, 26, "confirmed", "video", True),
    (19, 50, "pending", "chat", False),
    (17, 74, "pending", "voice", False),
    (10, -30, "cancelled", "video", False),
    (25, -120, "completed", "voice", True),
    (33, 100, "confirmed", "chat", True),
    (41, -10, "cancelled", "chat", False),
    (48, 30, "pending", "video", False),
)
MEETING_LINK = "https://meet.jit.si/mindease-demo-session"


def sign_up_name(shown: str) -> str:
    """'Ali H. (demo)' → 'Ali H Demo': what the sign-up name rule accepts."""
    first, initial, _ = shown.split(" ", 2)
    return f"{first} {initial.rstrip('.')} Demo"


def demo_email(i: int) -> str:
    return f"demo{i + 1:02d}@{DEMO_DOMAIN}"


@dataclass
class DemoCheckin:
    student: int
    day: date
    raw: int
    q: float
    areas: dict[str, float]
    habits: dict[str, float | int | None]
    parts: dict[str, float]
    h: float | None
    weights: dict[str, float]
    final: float
    level: str
    inputs: dict = field(default_factory=dict)


def _shape(pattern: str, t: float, back: int, target: float) -> float:
    """Final score for a day; t goes 0 → 1 over the 30 days, ending near target."""
    match pattern:
        case "exams":  # rising as exams come closer
            return target - 24 * (1 - t)
        case "calming":  # higher at first, calmer now
            return target + 26 * (1 - t)
        case "wavy":
            return target + 12 * math.sin(back / 3)
        case _:  # steady
            return target + 4 * math.sin(back / 2)


def _habits(stress: float, rng: random.Random) -> dict[str, float | int | None]:
    """Made-up habits that go with the day's stress (0–100); some skipped."""
    s = stress / 100
    sleep = round(min(10.0, max(3.5, 8.2 - 3.0 * s + rng.uniform(-0.6, 0.6))), 1)
    screen = round(min(14.0, max(1.5, 3.0 + 6.5 * s + rng.uniform(-1, 1))), 1)
    steps = int(min(14000, max(800, 9000 - 6500 * s + rng.uniform(-1200, 1200))))
    return {
        "sleep_hours": None if rng.random() < 0.1 else sleep,
        "screen_hours": None if rng.random() < 0.15 else screen,
        "steps": None if rng.random() < 0.2 else steps,
    }


def demo_plan(today: date) -> list[DemoCheckin]:
    """Every made-up check-in, oldest first per student. Pure and fixed (same
    `today` → same rows). Scores come from the real scoring functions."""
    rng = random.Random(2026)  # noqa: S311 (made-up demo data, not security)
    rows: list[DemoCheckin] = []
    for i, (_, level, pattern, joined, _age, _dept, skip_chance) in enumerate(DEMO_STUDENTS):
        first_back = min(DEMO_DAYS - 1, joined - 1)
        for back in range(first_back, -1, -1):
            skip = rng.random() < skip_chance
            if back > 1 and skip:  # everyone checks in today and yesterday
                continue
            t = (DEMO_DAYS - 1 - back) / (DEMO_DAYS - 1)
            target = LEVEL_TARGET[level]
            want = _shape(pattern, t, back, target) + (
                rng.uniform(-3, 3) if back <= 1 else rng.uniform(-6, 6)
            )
            want = min(95.0, max(5.0, want))
            habits = _habits(want, rng)
            parts = habit_parts(habits["sleep_hours"], habits["screen_hours"], habits["steps"])
            h = h_score(parts)
            # Q such that the real combine lands near the wanted score.
            if h is None:
                q_want = want
            else:
                q_want = (want * 0.7 - 0.2 * h) / 0.5
            raw = int(min(RAW_MAX, max(0, round(q_want * RAW_MAX / 100))))
            q = round(raw / RAW_MAX * 100, 2)
            res = combine(q, None, h)
            areas = {a: round(min(100.0, max(0.0, q + rng.uniform(-15, 15))), 2) for a in AREAS}
            rows.append(
                DemoCheckin(
                    student=i,
                    day=today - timedelta(days=back),
                    raw=raw,
                    q=q,
                    areas=areas,
                    habits=habits,
                    parts=parts,
                    h=h,
                    weights=res["weights_used"],
                    final=res["final_score"],
                    level=res["level"],
                    inputs={k: v for k, v in habits.items() if v is not None},
                )
            )
    return rows


# --------------------------------------------------------------------------
# Database (only with --yes)
# --------------------------------------------------------------------------


def _seed_url() -> str:
    import re

    env = (ROOT / "backend/.env.supabase").read_text(encoding="utf-8")
    m = re.search(r"^SEED_DATABASE_URL=(.*)$", env, re.M)
    if not m or not m.group(1).strip():
        sys.exit("SEED_DATABASE_URL is missing in backend/.env.supabase")
    return m.group(1).strip()


async def _connect():
    import asyncpg
    from create_test_accounts import _pg_params

    return await asyncpg.connect(**_pg_params(_seed_url()), statement_cache_size=0)


async def _student_ids(conn) -> dict[int, uuid.UUID]:
    """Make the demo auth users (the sign-up trigger makes their app.users
    row as a student) and return {index: id}."""
    ids: dict[int, uuid.UUID] = {}
    now = datetime.now(UTC)
    for i, (name, _, _, joined, age, dept, _skip) in enumerate(DEMO_STUDENTS):
        email = demo_email(i)
        uid = await conn.fetchval("select id from auth.users where email = $1", email)
        if uid is None:
            uid = uuid.uuid4()
            created = now - timedelta(days=joined)
            await conn.execute(
                "insert into auth.users (instance_id, id, aud, role, email, encrypted_password, "
                "email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, "
                "updated_at, confirmation_token, recovery_token, email_change_token_new, "
                "email_change) values ('00000000-0000-0000-0000-000000000000', $1, "
                "'authenticated', 'authenticated', $2, '', $3, $4::jsonb, $5::jsonb, $3, $3, "
                "'', '', '', '')",
                uid,
                email,
                created,
                json.dumps({"provider": "email", "providers": ["email"], DEMO_FLAG: True}),
                # The sign-up trigger accepts letters only, so it gets the name
                # without "(demo)"; the shown name is set right after.
                json.dumps(
                    {
                        "full_name": sign_up_name(name),
                        "account_type": "student",
                        "age": age,
                        "department": dept,
                        DEMO_FLAG: True,
                    }
                ),
            )
            await conn.execute(
                "update app.users set created_at = $2, full_name = $3 where id = $1",
                uid,
                created,
                name,
            )
        ids[i] = uid
    return ids


async def _seed_checkins(conn, ids: dict[int, uuid.UUID], today: date) -> int:
    added = 0
    for c in demo_plan(today):
        uid = ids[c.student]
        exists = await conn.fetchval(
            "select 1 from app.assessments where student_id = $1 and checkin_date = $2 "
            "and status = 'submitted'",
            uid,
            c.day,
        )
        if exists:
            continue
        aid = uuid.uuid4()
        at = datetime.combine(c.day, datetime.min.time(), UTC) + timedelta(hours=14)
        await conn.execute(
            "insert into app.assessments (id, student_id, checkin_date, attempt, raw, q_score, "
            "area_scores, status, submitted_at, scoring_version, created_at) values "
            "($1, $2, $3, 1, $4, $5, $6::jsonb, 'submitted', $7, $8, $7)",
            aid,
            uid,
            c.day,
            c.raw,
            c.q,
            json.dumps(c.areas),
            at,
            f"{DEMO_TAG}/q-pss10-v1",
        )
        if c.inputs:
            await conn.execute(
                "insert into app.habit_logs (student_id, log_date, sleep_hours, screen_hours, "
                "steps) values ($1, $2, $3, $4, $5) on conflict (student_id, log_date) "
                "do nothing",
                uid,
                c.day,
                c.habits["sleep_hours"],
                c.habits["screen_hours"],
                c.habits["steps"],
            )
        await conn.execute(
            "insert into app.analysis_results (student_id, assessment_id, checkin_date, q_score, "
            "d_score, h_score, habit_parts, habit_inputs, weights_used, final_score, level, "
            "scoring_version, created_at) values ($1, $2, $3, $4, null, $5, $6::jsonb, "
            "$7::jsonb, $8::jsonb, $9, $10, $11, $12)",
            uid,
            aid,
            c.day,
            c.q,
            c.h,
            json.dumps(c.parts),
            json.dumps(c.inputs),
            json.dumps(c.weights),
            c.final,
            c.level,
            f"{DEMO_TAG}/{RESULT_SCORING_VERSION}",
            at,
        )
        added += 1
    return added


async def _seed_content_use(conn, ids: dict[int, uuid.UUID], today: date) -> None:
    n = len(DEMO_STUDENTS)
    for k, (slug, favs, ratings) in enumerate(DEMO_CONTENT_USE):
        cid = await conn.fetchval("select id from app.content_items where slug = $1", slug)
        if cid is None:
            print(f"  (content {slug} not found — skipped)")
            continue
        for j in range(n):
            i = (j + 3 * k) % n  # a different group of students per item
            uid = ids[i]
            if j < favs:
                await conn.execute(
                    "insert into app.content_favourites (student_id, content_id) "
                    "values ($1, $2) on conflict do nothing",
                    uid,
                    cid,
                )
            if j < len(ratings):
                await conn.execute(
                    "insert into app.activity_ratings (student_id, kind, content_id, "
                    "before_rating, after_rating) select $1, 'content', $2, $3, $4 "
                    "where not exists (select 1 from app.activity_ratings "
                    "where student_id = $1 and content_id = $2)",
                    uid,
                    cid,
                    ratings[j][0],
                    ratings[j][1],
                )
            if j < favs + 6:
                for back in range(j % 3, 28, 4 + k):
                    await conn.execute(
                        "insert into app.content_views (content_id, student_id, viewed_on) "
                        "values ($1, $2, $3) on conflict do nothing",
                        cid,
                        uid,
                        today - timedelta(days=back),
                    )
    for i, before, after in DEMO_BREATHING:
        await conn.execute(
            "insert into app.activity_ratings (student_id, kind, before_rating, after_rating) "
            "select $1, 'breathing', $2, $3 where not exists (select 1 from "
            "app.activity_ratings where student_id = $1 and kind = 'breathing')",
            ids[i],
            before,
            after,
        )


async def _seed_appointments(conn, ids: dict[int, uuid.UUID]) -> int:
    counselor = await conn.fetchrow(
        "select u.id, coalesce(p.fee_pkr, 0) as fee from app.users u "
        "join app.counselor_profiles p on p.user_id = u.id "
        "where u.email = $1 and p.verified",
        COUNSELOR_EMAIL,
    )
    if counselor is None:
        print(f"  ({COUNSELOR_EMAIL} missing or not verified — no appointments)")
        return 0
    added = 0
    for i, hours, status, kind, consent in DEMO_APPOINTMENTS:
        uid = ids[i]
        done = await conn.execute(
            "insert into app.appointments (student_id, counselor_id, starts_at, session_type, "
            "fee_pkr, payment_status, status, meeting_link, created_at) "
            "select $1, $2, date_trunc('hour', now()) + make_interval(hours => $3), $4, $5, "
            "'not_needed', $6, $7, now() - make_interval(days => $8) "
            "where not exists (select 1 from app.appointments where student_id = $1 "
            "and counselor_id = $2)",
            uid,
            counselor["id"],
            hours,
            kind,
            counselor["fee"],
            status,
            MEETING_LINK if status in ("confirmed", "completed") else None,
            3 + i % 5,
        )
        added += done.endswith("1")
        if consent:
            await conn.execute(
                "insert into app.consents (student_id, counselor_id) values ($1, $2) "
                "on conflict (student_id, counselor_id, scope) do nothing",
                uid,
                counselor["id"],
            )
    return added


async def seed() -> int:
    conn = await _connect()
    try:
        async with conn.transaction():  # all or nothing
            # The admin counts use the Karachi day (app.local_today, migration 0020).
            today = await conn.fetchval("select app.local_today()")
            ids = await _student_ids(conn)
            added = await _seed_checkins(conn, ids, today)
            await _seed_content_use(conn, ids, today)
            appts = await _seed_appointments(conn, ids)
        print(f"demo students: {len(ids)}  new check-ins: {added}  new appointments: {appts}")
        await _print_summary(conn)
    finally:
        await conn.close()
    return 0


async def remove() -> int:
    conn = await _connect()
    try:
        async with conn.transaction():
            gone = await conn.fetchval(
                "with d as (delete from auth.users where email like $1 "
                "and raw_app_meta_data ->> $2 = 'true' returning 1) select count(*) from d",
                f"%@{DEMO_DOMAIN}",
                DEMO_FLAG,
            )
        print(f"removed {gone} demo students and all their rows")
        await _print_summary(conn)
    finally:
        await conn.close()
    return 0


async def _print_summary(conn) -> None:
    r = await conn.fetchrow(
        "select (select count(*) from app.users u where u.email like $1) as students, "
        "(select count(*) from app.analysis_results r join app.users u on u.id = r.student_id "
        " where u.email like $1) as results, "
        "(select count(*) from app.appointments a join app.users u on u.id = a.student_id "
        " where u.email like $1) as appointments",
        f"%@{DEMO_DOMAIN}",
    )
    print(
        f"now in the project: {r['students']} demo students, {r['results']} demo results, "
        f"{r['appointments']} demo appointments"
    )


def show_plan() -> None:
    plan = demo_plan(date.today())
    latest: dict[int, str] = {}
    for c in plan:
        latest[c.student] = c.level
    per_day: dict[date, int] = {}
    for c in plan:
        per_day[c.day] = per_day.get(c.day, 0) + 1
    levels = {lv: list(latest.values()).count(lv) for lv in ("low", "moderate", "high")}
    print(f"{len(DEMO_STUDENTS)} demo students, {len(plan)} check-ins over {DEMO_DAYS} days")
    print(f"latest level: {levels}")
    print(f"students per day: min {min(per_day.values())}, max {max(per_day.values())}")
    print(f"{len(DEMO_APPOINTMENTS)} appointments with {COUNSELOR_EMAIL}")
    print("Nothing written. Add --yes to write this into the Supabase project.")


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--remove", action="store_true", help="delete every demo student")
    ap.add_argument("--yes", action="store_true", help="really write to the Supabase project")
    args = ap.parse_args()
    if not args.yes:
        if args.remove:
            print("Would delete every demo student. Add --yes to do it.")
        else:
            show_plan()
        return 0
    return asyncio.run(remove() if args.remove else seed())


if __name__ == "__main__":
    raise SystemExit(main())
