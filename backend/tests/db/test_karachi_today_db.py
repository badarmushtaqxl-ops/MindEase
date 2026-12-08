"""Migration 0020: the admin's "today" is the Karachi day, at any hour.

The clock is faked with `app.fake_now`, so these tests give the same answer
whenever they run (they used to fail between 00:00 and 05:00 Karachi time,
when the UTC date is still yesterday). Made-up data only; every change is
rolled back."""

import json
import uuid
from datetime import date

import asyncpg
import pytest

from tests.db.conftest import ADMIN_URL, needs_db

pytestmark = needs_db

# 02:30 in Karachi = 21:30 UTC of the day before. Far-off dates: no other
# test writes check-ins on them.
NIGHT = "2031-03-15 02:30:00+05"
KARACHI_DAY = date(2031, 3, 15)
UTC_DAY = date(2031, 3, 14)


@pytest.fixture
async def tx():
    conn = await asyncpg.connect(ADMIN_URL.replace("postgresql+asyncpg://", "postgresql://"))
    t = conn.transaction()
    await t.start()
    try:
        yield conn
    finally:
        await t.rollback()
        await conn.close()


async def _user(tx, role: str) -> uuid.UUID:
    uid = uuid.uuid4()
    await tx.execute("insert into auth.users (id) values ($1)", uid)
    await tx.execute(
        "insert into app.users (id, role, full_name) values ($1, $2, 'Test user')", uid, role
    )
    return uid


async def _checkin(tx, uid: uuid.UUID, day: date, level: str = "low") -> None:
    aid = uuid.uuid4()
    await tx.execute(
        "insert into app.assessments (id, student_id, checkin_date, attempt, raw, q_score, "
        "area_scores, status, submitted_at, scoring_version) values "
        "($1, $2, $3, 1, 20, 50, '{\"A\": 50}', 'submitted', now(), 'test')",
        aid,
        uid,
        day,
    )
    await tx.execute(
        "insert into app.analysis_results (student_id, assessment_id, checkin_date, q_score, "
        "weights_used, final_score, level, scoring_version) values "
        "($1, $2, $3, 50, '{\"q\": 1}', 20, $4, 'test')",
        uid,
        aid,
        day,
        level,
    )


async def _as_admin(tx, uid: uuid.UUID) -> None:
    await tx.execute("select set_config('app.min_group_size', '1', true)")
    await tx.execute("set local role authenticated")
    await tx.execute(
        "select set_config('request.jwt.claims', $1, true)",
        json.dumps({"sub": str(uid), "role": "authenticated"}),
    )


async def test_local_today_is_the_karachi_date(tx):
    await tx.execute(f"set local app.fake_now = '{NIGHT}'")
    assert await tx.fetchval("select app.local_today()") == KARACHI_DAY
    assert await tx.fetchval("select (app.local_now() at time zone 'UTC')::date") == UTC_DAY
    # Without a fake clock it is the real Karachi day.
    await tx.execute("set local app.fake_now = ''")
    assert await tx.fetchval("select app.local_today() = (now() at time zone 'Asia/Karachi')::date")


async def test_active_today_at_half_past_two_at_night(tx):
    await tx.execute(f"set local app.fake_now = '{NIGHT}'")
    today_student = await _user(tx, "student")
    yesterday_student = await _user(tx, "student")
    await _checkin(tx, today_student, KARACHI_DAY, "high")
    await _checkin(tx, yesterday_student, UTC_DAY, "low")
    admin = await _user(tx, "admin")
    await _as_admin(tx, admin)

    o = await tx.fetchrow("select * from app.admin_overview()")
    assert o["active_today"] == 1  # the student who checked in "today" in Karachi
    assert o["active_yesterday"] == 1

    by_day = await tx.fetch("select day, students from app.admin_active_by_day(2)")
    assert [(r["day"], r["students"]) for r in by_day] == [(UTC_DAY, 1), (KARACHI_DAY, 1)]
    assert await tx.fetchval("select app.admin_active_students(1)") == 1

    # Only the latest result in the last 1 day: the Karachi-today student.
    totals = await tx.fetchrow("select * from app.admin_level_totals(1)")
    assert (totals["high"], totals["students"]) == (1, 1)


async def test_a_content_view_counts_for_the_karachi_day(tx):
    await tx.execute(f"set local app.fake_now = '{NIGHT}'")
    student = await _user(tx, "student")
    cid = await tx.fetchval(
        "insert into app.content_items (slug, type, title) values ($1, 'article', "
        '\'{"en": "Night view"}\') returning id',
        f"night-{uuid.uuid4().hex[:8]}",
    )
    await tx.execute(
        "insert into app.content_views (content_id, student_id) values ($1, $2)", cid, student
    )
    assert (
        await tx.fetchval("select viewed_on from app.content_views where content_id = $1", cid)
        == KARACHI_DAY
    )
