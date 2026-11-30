import time
import uuid

import jwt
import pytest
from cryptography.hazmat.primitives.asymmetric import ec
from fastapi import APIRouter, Depends

from app.core import auth
from app.core.config import get_settings
from app.core.deps import CurrentUser, require_role
from tests.conftest import make_token

# --- token check -----------------------------------------------------------


def test_no_token_gives_401(client):
    assert client.get("/api/v1/me").status_code == 401


def test_garbage_token_gives_401(client):
    r = client.get("/api/v1/me", headers={"Authorization": "Bearer not-a-jwt"})
    assert r.status_code == 401


def test_expired_token_gives_401(client):
    token = make_token(exp_in=-60)
    r = client.get("/api/v1/me", headers={"Authorization": f"Bearer {token}"})
    assert r.status_code == 401


def test_wrong_secret_gives_401(client):
    token = make_token(secret="another-secret-that-is-at-least-32-bytes")
    r = client.get("/api/v1/me", headers={"Authorization": f"Bearer {token}"})
    assert r.status_code == 401


def test_wrong_audience_gives_401(client):
    token = make_token(aud="anon")
    r = client.get("/api/v1/me", headers={"Authorization": f"Bearer {token}"})
    assert r.status_code == 401


def test_valid_token_returns_me(client, as_user):
    r = client.get("/api/v1/me", headers=as_user("student"))
    assert r.status_code == 200
    assert r.json()["role"] == "student"


def test_suspended_account_gives_403(client, as_user):
    r = client.get("/api/v1/me", headers=as_user("student", status="suspended"))
    assert r.status_code == 403


def test_jwks_path_es256(monkeypatch):
    """Projects with JWT signing keys: token is checked with the JWKS public key."""
    monkeypatch.setenv("SUPABASE_JWT_SECRET", "")
    get_settings.cache_clear()
    private_key = ec.generate_private_key(ec.SECP256R1())

    class _FakeJwks:
        def get_signing_key_from_jwt(self, _token):
            return type("K", (), {"key": private_key.public_key()})()

    monkeypatch.setattr(auth, "_jwks_client", lambda _url: _FakeJwks())
    uid = uuid.uuid4()
    now = int(time.time())
    token = jwt.encode(
        {
            "sub": str(uid),
            "aud": "authenticated",
            "iss": "https://example.supabase.co/auth/v1",
            "iat": now,
            "exp": now + 60,
        },
        private_key,
        algorithm="ES256",
    )
    assert auth.verify(token).sub == uid

    bad_issuer = jwt.encode(
        {
            "sub": str(uid),
            "aud": "authenticated",
            "iss": "https://evil.example/auth/v1",
            "iat": now,
            "exp": now + 60,
        },
        private_key,
        algorithm="ES256",
    )
    with pytest.raises(auth.InvalidToken):
        auth.verify(bad_issuer)


# --- role guard ------------------------------------------------------------


@pytest.fixture
def student_only_app(app):
    router = APIRouter(
        prefix="/api/v1/test-student", dependencies=[Depends(require_role("student"))]
    )

    @router.get("")
    async def only_students() -> dict:
        return {"ok": True}

    app.include_router(router)
    return app


@pytest.mark.parametrize("role,expected", [("student", 200), ("counselor", 403), ("admin", 403)])
def test_require_role_student(student_only_app, client, as_user, role, expected):
    r = client.get("/api/v1/test-student", headers=as_user(role))
    assert r.status_code == expected


def test_require_role_rejects_unknown_role():
    with pytest.raises(ValueError):
        require_role("superadmin")


def test_current_user_dataclass_is_frozen():
    u = CurrentUser(id=uuid.uuid4(), role="student", status="active", preferred_language="en")
    with pytest.raises(AttributeError):
        u.role = "admin"  # type: ignore[misc]


# --- error shape (MASTER-PLAN §19) -----------------------------------------


def test_errors_use_the_standard_shape(client, as_user):
    r = client.get("/api/v1/me")
    assert r.json() == {"error": {"code": "not_logged_in", "message": "Please log in."}}

    r = client.get("/api/v1/me", headers=as_user("student", status="suspended"))
    assert r.json()["error"]["code"] == "account_suspended"


def test_unknown_route_uses_the_standard_shape(client):
    r = client.get("/no-such-route")
    assert r.status_code == 404
    assert r.json()["error"]["code"] == "not_found"
