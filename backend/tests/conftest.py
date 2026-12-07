"""Shared test setup. Tests never touch the real Supabase project: the database
session is replaced by a fake and load_user is stubbed per test."""

import time
import uuid

import jwt
import pytest
from fastapi.testclient import TestClient

from app.core import deps
from app.core.config import get_settings
from app.modules.admin import router as admin_router

TEST_SECRET = "test-secret-that-is-at-least-32-bytes-long"


@pytest.fixture(autouse=True)
def _test_settings(monkeypatch):
    monkeypatch.setenv("APP_ENV", "test")
    monkeypatch.setenv("SUPABASE_URL", "https://example.supabase.co")
    monkeypatch.setenv("SUPABASE_JWT_SECRET", TEST_SECRET)
    monkeypatch.setenv("DATABASE_URL", "")
    # The real privacy rule, whatever the local .env says for the demo.
    monkeypatch.setenv("ADMIN_MIN_GROUP_SIZE", "5")
    get_settings.cache_clear()
    yield
    get_settings.cache_clear()


@pytest.fixture
def app():
    from app.main import create_app

    return create_app()


@pytest.fixture
def client(app):
    return TestClient(app)


def make_token(
    sub: uuid.UUID | None = None,
    *,
    exp_in: int = 3600,
    aud="authenticated",
    secret: str = TEST_SECRET,
) -> str:
    now = int(time.time())
    payload = {
        "sub": str(sub or uuid.uuid4()),
        "aud": aud,
        "role": "authenticated",
        "iat": now,
        "exp": now + exp_in,
    }
    return jwt.encode(payload, secret, algorithm="HS256")


@pytest.fixture
def fake_db(app):
    """Replace the RLS database session with a dummy (no Postgres needed)."""

    async def _fake_session():
        yield object()

    async def _no_group_size():
        return None

    app.dependency_overrides[deps.db_session] = _fake_session
    # The admin routes set the group size on the session; nothing to set here.
    app.dependency_overrides[admin_router.min_group_size] = _no_group_size
    yield
    app.dependency_overrides.clear()


@pytest.fixture
def as_user(monkeypatch, fake_db):
    """as_user("student") → Authorization header for a logged-in user with that role."""

    def _make(role: str = "student", status: str = "active") -> dict:
        uid = uuid.uuid4()

        async def _load(_session, user_id):
            return deps.CurrentUser(id=user_id, role=role, status=status, preferred_language="en")

        monkeypatch.setattr(deps, "load_user", _load)
        return {"Authorization": f"Bearer {make_token(uid)}"}

    return _make
