"""The dev reset route must exist ONLY in dev mode with a localhost dev database."""

import pytest

from app.core.config import Settings
from app.modules.dev.router import dev_tools_enabled

LOCAL = "postgresql+asyncpg://postgres:dev@localhost:54330/postgres"


@pytest.mark.parametrize(
    "env, url, enabled",
    [
        ("dev", LOCAL, True),
        ("dev", "", False),
        ("prod", LOCAL, False),
        ("test", LOCAL, False),
        ("dev", "postgresql+asyncpg://postgres:x@db.abc.supabase.co:5432/postgres", False),
    ],
)
def test_dev_tools_only_for_local_dev(env, url, enabled):
    assert dev_tools_enabled(Settings(app_env=env, dev_admin_database_url=url)) is enabled


def test_dev_route_not_mounted_in_tests_or_prod(app):
    assert not any(p.startswith("/api/v1/dev") for p in app.openapi()["paths"])


def test_dev_route_needs_a_token_when_mounted(monkeypatch, client):
    from fastapi.testclient import TestClient

    from app.core.config import get_settings
    from app.main import create_app

    monkeypatch.setenv("APP_ENV", "dev")
    monkeypatch.setenv("DEV_ADMIN_DATABASE_URL", LOCAL)
    get_settings.cache_clear()
    dev_app = create_app()
    assert "/api/v1/dev/reset-today" in dev_app.openapi()["paths"]
    assert TestClient(dev_app).post("/api/v1/dev/reset-today").status_code == 401
