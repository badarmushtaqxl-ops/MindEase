"""Shared fixtures for tests against the REAL local Postgres (scripts/test_db.ps1).

Skipped in a plain `pytest` run, because they need:
  TEST_DATABASE_URL        the backend's login (mindease_api) → RLS applies
  TEST_ADMIN_DATABASE_URL  superuser, only to create test users / old rows
Never point these at the real Supabase project.
"""

import os
import uuid

import asyncpg
import httpx
import pytest

from app.core import db
from app.core.config import get_settings
from tests.conftest import make_token

DB_URL = os.environ.get("TEST_DATABASE_URL", "")
ADMIN_URL = os.environ.get("TEST_ADMIN_DATABASE_URL", "")

needs_db = pytest.mark.skipif(
    not (DB_URL and ADMIN_URL), reason="needs the local test database (scripts/test_db.ps1)"
)


@pytest.fixture(autouse=True)
def _real_db(_test_settings, monkeypatch):
    monkeypatch.setenv("DATABASE_URL", DB_URL)
    get_settings.cache_clear()
    db.get_engine.cache_clear()
    db._sessionmaker.cache_clear()
    yield
    db.get_engine.cache_clear()
    db._sessionmaker.cache_clear()


@pytest.fixture
async def admin():
    conn = await asyncpg.connect(ADMIN_URL.replace("postgresql+asyncpg://", "postgresql://"))
    yield conn
    await conn.close()


@pytest.fixture
def make_user(admin):
    async def _make(role: str = "student") -> tuple[uuid.UUID, dict]:
        uid = uuid.uuid4()
        await admin.execute("insert into auth.users (id) values ($1)", uid)
        await admin.execute(
            "insert into app.users (id, role, full_name) values ($1, $2, 'Test user')", uid, role
        )
        return uid, {"Authorization": f"Bearer {make_token(uid)}"}

    return _make


@pytest.fixture
async def api():
    from app.main import create_app

    transport = httpx.ASGITransport(app=create_app())
    async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
        yield client


@pytest.fixture
def make_result(admin):
    """A submitted check-in + its combined result for `uid`, written as the
    database owner (for tests that need an existing analysis_results row)."""

    async def _make(uid: uuid.UUID, day=None, level: str = "high", score: float = 69.75):
        import datetime as dt

        day = day or dt.date(2026, 12, 1)
        aid, rid = uuid.uuid4(), uuid.uuid4()
        attempt = await admin.fetchval(
            "select coalesce(max(attempt), 0) + 1 from app.assessments "
            "where student_id = $1 and checkin_date = $2",
            uid,
            day,
        )
        await admin.execute(
            "insert into app.assessments (id, student_id, checkin_date, attempt, raw, q_score, "
            "area_scores, status, submitted_at, scoring_version) "
            "values ($1, $2, $3, $4, 20, 50, '{\"A\": 50}', 'submitted', now(), 'test')",
            aid,
            uid,
            day,
            attempt,
        )
        await admin.execute(
            "insert into app.analysis_results (id, student_id, assessment_id, checkin_date, "
            "q_score, weights_used, final_score, level, scoring_version) "
            "values ($1, $2, $3, $4, 50, '{\"q\": 1}', $5, $6, 'test')",
            rid,
            uid,
            aid,
            day,
            score,
            level,
        )
        return rid

    return _make
