"""M11 without a database: no identity field can ever be in a response, and
aliases look anonymous. The full behaviour is in tests/db/test_community_db.py."""

import re

import pytest

from app.modules.community import schemas, service

IDENTITY = {"author_id", "user_id", "reporter_id", "full_name", "name", "email", "decided_by"}


@pytest.fixture(autouse=True)
def _community_on(monkeypatch):
    """M11 is hidden by default (FEATURE_COMMUNITY=false); these tests turn it on."""
    from app.core.config import get_settings

    monkeypatch.setenv("FEATURE_COMMUNITY", "true")
    get_settings.cache_clear()


@pytest.mark.parametrize(
    "model",
    [schemas.Post, schemas.Reply, schemas.PostDetail, schemas.ReportedItem, schemas.Me],
)
def test_response_models_have_no_identity_fields(model):
    assert not IDENTITY & set(model.model_fields)


def test_alias_is_adjective_animal_number():
    for _ in range(50):
        assert re.fullmatch(r"[A-Z][a-z]+ [A-Z][a-z]+ [1-9]\d", service._new_alias())


def test_routes_by_role(client, as_user):
    assert client.get("/api/v1/community/posts", headers=as_user("admin")).status_code == 403
    r = client.get("/api/v1/admin/community/reports", headers=as_user("student"))
    assert r.status_code == 403
    r = client.post(
        "/api/v1/community/posts/00000000-0000-0000-0000-000000000000/report",
        json={"reason": "because"},
        headers=as_user("student"),
    )
    assert r.status_code == 422


def test_community_is_hidden_when_the_flag_is_off(monkeypatch, as_user):
    from fastapi.testclient import TestClient

    from app.core.config import get_settings
    from app.main import create_app

    monkeypatch.setenv("FEATURE_COMMUNITY", "false")
    get_settings.cache_clear()
    c = TestClient(create_app())
    assert c.get("/api/v1/community/posts", headers=as_user("student")).status_code == 404
    assert c.get("/api/v1/admin/community/reports", headers=as_user("admin")).status_code == 404
