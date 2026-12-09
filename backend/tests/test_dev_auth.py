"""DEV ONLY login provider: sign-up, login, errors, and that it is OFF outside dev."""

import dataclasses
import uuid

import jwt
import pytest
from fastapi.testclient import TestClient

from app.core import auth, deps
from app.core.config import Settings, get_settings
from app.modules.dev_auth import router as dev_auth_router
from app.modules.dev_auth import service
from app.modules.dev_auth.router import DEV_PUBLIC_PATHS, dev_auth_enabled
from tests.conftest import TEST_SECRET

LOCAL = "postgresql+asyncpg://postgres:dev@localhost:54330/postgres"
GOOD = {
    "full_name": "Ayesha Khan",
    "email": "Ayesha@Students.CUIWah.edu.pk",
    "age": 21,
    "department": "cs",
    "password": "Long-enough-1",
    "consent": True,
}


class MemoryStore:
    """Same interface as DevAuthStore, in memory (no Postgres in a plain pytest run)."""

    def __init__(self):
        self.by_email: dict[str, service.Account] = {}
        self.departments: dict[str, str] = {}
        self.ages: dict[str, int] = {}
        self.counselors: dict[str, dict] = {}

    async def find(self, email):
        return self.by_email.get(email)

    async def create(self, *, email, full_name, age, department, password_hash):
        if email in self.by_email:
            raise service.EmailTaken
        acc = service.Account(uuid.uuid4(), email, full_name, "student", "active", password_hash)
        self.by_email[email] = acc
        self.departments[email] = department
        self.ages[email] = age
        return acc

    async def create_counselor(self, *, email, full_name, title, fee_pkr, password_hash):
        if email in self.by_email:
            raise service.EmailTaken
        acc = service.Account(uuid.uuid4(), email, full_name, "counselor", "active", password_hash)
        self.by_email[email] = acc
        self.counselors[email] = {"title": title, "fee_pkr": fee_pkr, "verified": False}
        return acc

    async def test_student(self):
        return service.Account(service.TEST_STUDENT_ID, "", "Dev Student", "student", "active", "")

    async def set_password(self, email, password_hash):
        self.by_email[email] = dataclasses.replace(
            self.by_email[email], password_hash=password_hash
        )


@pytest.fixture
def dev_app(monkeypatch):
    monkeypatch.setenv("APP_ENV", "dev")
    monkeypatch.setenv("DEV_ADMIN_DATABASE_URL", LOCAL)
    get_settings.cache_clear()
    from app.main import create_app

    app = create_app()
    store = MemoryStore()
    app.dependency_overrides[dev_auth_router.get_store] = lambda: store
    app.state.store = store
    return app


@pytest.fixture
def dev(dev_app):
    return TestClient(dev_app)


def test_signup_gives_a_token_the_normal_routes_accept(dev, dev_app, monkeypatch):
    r = dev.post("/api/v1/dev-auth/signup", json=GOOD)
    assert r.status_code == 201, r.text
    body = r.json()
    assert body["user"]["email"] == "ayesha@students.cuiwah.edu.pk"  # trimmed + lower case
    assert body["user"]["role"] == "student"
    claims = auth.verify(body["access_token"])
    assert str(claims.sub) == body["user"]["id"]

    stored = dev_app.state.store.by_email["ayesha@students.cuiwah.edu.pk"]
    assert stored.password_hash != GOOD["password"]
    assert stored.password_hash.startswith("$2")  # bcrypt
    assert dev_app.state.store.departments[stored.email] == "cs"
    assert dev_app.state.store.ages[stored.email] == 21

    # The same token works on an existing route, unchanged (GET /api/v1/me).
    async def _session():
        yield object()

    async def _load(_s, uid):
        return deps.CurrentUser(id=uid, role="student", status="active", preferred_language="en")

    dev_app.dependency_overrides[deps.db_session] = _session
    monkeypatch.setattr(deps, "load_user", _load)
    me = dev.get("/api/v1/me", headers={"Authorization": f"Bearer {body['access_token']}"})
    assert me.status_code == 200 and me.json()["id"] == body["user"]["id"]


def test_duplicate_email_is_refused(dev):
    assert dev.post("/api/v1/dev-auth/signup", json=GOOD).status_code == 201
    again = dev.post(
        "/api/v1/dev-auth/signup", json={**GOOD, "email": "ayesha@students.cuiwah.edu.pk"}
    )
    assert again.status_code == 409
    assert again.json()["error"]["code"] == "email_taken"


@pytest.mark.parametrize(
    ("change", "code"),
    [
        ({"full_name": " "}, "invalid_name"),
        ({"full_name": "Ali2"}, "invalid_name"),
        ({"full_name": "M. Ali"}, "invalid_name"),
        ({"age": 14}, "age_out_of_range"),
        ({"age": 31}, "age_out_of_range"),
        ({"department": ""}, "unknown_department"),
        ({"department": "Computer Science"}, "unknown_department"),
    ],
)
def test_signup_validation(dev, change, code):
    """Never trust the app: the backend checks name, age and department again."""
    r = dev.post("/api/v1/dev-auth/signup", json={**GOOD, **change})
    assert r.status_code == 422
    assert r.json()["error"]["code"] == code


def test_signup_name_is_trimmed_and_urdu_is_fine(dev, dev_app):
    r = dev.post("/api/v1/dev-auth/signup", json={**GOOD, "full_name": "  محمد   ریحان "})
    assert r.status_code == 201
    assert r.json()["user"]["full_name"] == "محمد ریحان"


@pytest.mark.parametrize(
    "email",
    ["not-an-email", "a@b", "a@b.c", "a b@x.com", "a@@x.com", "@x.com", "a@x..com", "a@-.c0m"],
)
def test_signup_refuses_bad_emails(dev, email):
    r = dev.post("/api/v1/dev-auth/signup", json={**GOOD, "email": email})
    assert r.status_code == 422
    assert r.json()["error"]["code"] == "invalid_email"


def test_signup_allows_a_normal_email_and_saves_it_lower_case(dev, dev_app):
    r = dev.post("/api/v1/dev-auth/signup", json={**GOOD, "email": "  Ayesha.K@GMail.com "})
    assert r.status_code == 201
    assert r.json()["user"]["email"] == "ayesha.k@gmail.com"
    assert "ayesha.k@gmail.com" in dev_app.state.store.by_email


@pytest.mark.parametrize(
    ("password", "missing"),
    [
        ("Sh0rt!", "at least 8 characters"),
        ("nocapital-1", "one capital letter"),
        ("NOSMALL-1", "one small letter"),
        ("No-number-here", "one number"),
        ("NoSpecial123", "one special character"),
        ("x" * 73, "at least 8"),  # never reached: too long first
    ],
)
def test_signup_refuses_weak_passwords(dev, password, missing):
    r = dev.post("/api/v1/dev-auth/signup", json={**GOOD, "password": password})
    assert r.status_code == 422
    err = r.json()["error"]
    assert err["code"] == "weak_password"
    if password != "x" * 73:
        assert missing in err["message"]
    assert password not in err["message"]  # never echo the password


def test_signup_needs_consent(dev):
    r = dev.post("/api/v1/dev-auth/signup", json={**GOOD, "consent": False})
    assert r.status_code == 422
    assert r.json()["error"]["code"] == "consent_required"


def test_login_right_and_wrong_password_and_unknown_email(dev):
    dev.post("/api/v1/dev-auth/signup", json=GOOD)
    ok = dev.post(
        "/api/v1/dev-auth/login",
        json={"email": " AYESHA@students.cuiwah.edu.pk", "password": GOOD["password"]},
    )
    assert ok.status_code == 200 and ok.json()["access_token"]

    wrong = dev.post(
        "/api/v1/dev-auth/login", json={"email": GOOD["email"], "password": "not-the-password"}
    )
    assert wrong.status_code == 401
    assert wrong.json()["error"]["code"] == "wrong_password"

    unknown = dev.post(
        "/api/v1/dev-auth/login", json={"email": "nobody@cuiwah.edu.pk", "password": "whatever1"}
    )
    assert unknown.status_code == 401
    assert unknown.json()["error"]["code"] == "unknown_email"


COUNSELOR = {
    "full_name": "Sana Malik",
    "email": "Sana.Malik@gmail.com",  # counselors need not have a university email
    "title": "Clinical Psychologist",
    "fee_pkr": 1500,
    "password": "Long-enough-1",
    "consent": True,
}


def test_counselor_signup_is_a_counselor_and_never_verified(dev, dev_app):
    r = dev.post("/api/v1/dev-auth/signup-counselor", json=COUNSELOR)
    assert r.status_code == 201, r.text
    assert r.json()["user"]["role"] == "counselor"
    saved = dev_app.state.store.counselors["sana.malik@gmail.com"]
    assert saved == {"title": "Clinical Psychologist", "fee_pkr": 1500, "verified": False}
    # The phone cannot ask to be verified: an extra field is ignored.
    again = dev.post(
        "/api/v1/dev-auth/signup-counselor",
        json={**COUNSELOR, "email": "x@y.com", "verified": True},
    )
    assert again.status_code == 201
    assert dev_app.state.store.counselors["x@y.com"]["verified"] is False
    login = dev.post(
        "/api/v1/dev-auth/login",
        json={"email": COUNSELOR["email"], "password": COUNSELOR["password"]},
    )
    assert login.status_code == 200 and login.json()["user"]["role"] == "counselor"


@pytest.mark.parametrize(
    "change",
    [
        {"full_name": " "},
        {"title": ""},
        {"fee_pkr": -1},
        {"fee_pkr": 100001},
        {"email": "nope"},
        {"password": "Short7!"},
        {"password": "long-enough-1"},  # no capital
    ],
)
def test_counselor_signup_validation(dev, change):
    r = dev.post("/api/v1/dev-auth/signup-counselor", json={**COUNSELOR, **change})
    assert r.status_code == 422


def test_counselor_signup_needs_consent_and_a_new_email(dev):
    r = dev.post("/api/v1/dev-auth/signup-counselor", json={**COUNSELOR, "consent": False})
    assert r.json()["error"]["code"] == "consent_required"
    assert dev.post("/api/v1/dev-auth/signup", json=GOOD).status_code == 201
    taken = dev.post(
        "/api/v1/dev-auth/signup-counselor", json={**COUNSELOR, "email": GOOD["email"]}
    )
    assert taken.status_code == 409


def test_dev_counselors_one_verified_one_pending():
    assert [c.verified for c in service.DEV_COUNSELORS] == [True, False]
    assert len({c.id for c in service.DEV_COUNSELORS} | {service.TEST_STUDENT_ID}) == 3


def test_test_student_button(dev):
    r = dev.post("/api/v1/dev-auth/test-student")
    assert r.status_code == 200
    assert r.json()["user"]["id"] == str(service.TEST_STUDENT_ID)


def test_token_shape_matches_supabase():
    t = service.make_token(service.TEST_STUDENT_ID, "a@b.edu.pk", TEST_SECRET, now=1000)
    payload = jwt.decode(
        t,
        TEST_SECRET,
        algorithms=["HS256"],
        audience="authenticated",
        options={"verify_exp": False},
    )
    assert payload == {
        "sub": str(service.TEST_STUDENT_ID),
        "aud": "authenticated",
        "role": "authenticated",
        "iat": 1000,
        "exp": 1000 + service.TOKEN_SECONDS,
        "email": "a@b.edu.pk",
    }


# ── OFF outside dev ─────────────────────────────────────────────────────────


@pytest.mark.parametrize(
    "env, url, secret, enabled",
    [
        ("dev", LOCAL, "s", True),
        ("dev", LOCAL, "", False),  # no local secret → Supabase signs tokens
        ("dev", "", "s", False),
        ("test", LOCAL, "s", False),
        ("prod", LOCAL, "s", False),
        ("dev", "postgresql+asyncpg://postgres:x@db.abc.supabase.co:5432/postgres", "s", False),
    ],
)
def test_dev_auth_only_in_local_dev(env, url, secret, enabled):
    s = Settings(app_env=env, dev_admin_database_url=url, supabase_jwt_secret=secret)
    assert dev_auth_enabled(s) is enabled


@pytest.mark.parametrize("env", ["test", "prod"])
def test_dev_auth_routes_are_not_mounted_outside_dev(monkeypatch, env):
    monkeypatch.setenv("APP_ENV", env)
    monkeypatch.setenv("DEV_ADMIN_DATABASE_URL", LOCAL)  # even with the dev database set
    get_settings.cache_clear()
    from app.main import create_app

    app = create_app()
    assert not any(p.startswith("/api/v1/dev-auth") for p in app.openapi()["paths"])
    assert TestClient(app).post("/api/v1/dev-auth/login", json={}).status_code == 404


def test_in_dev_only_the_dev_auth_routes_are_extra_open_doors(dev_app):
    """No-open-doors walk in dev mode: only the dev-auth routes answer without a token."""
    from app.main import PUBLIC_PATHS
    from tests.test_no_open_doors import HTTP_METHODS, _fill_path

    client = TestClient(dev_app)
    paths = dev_app.openapi()["paths"]
    assert DEV_PUBLIC_PATHS <= set(paths)
    for path, ops in paths.items():
        if path in PUBLIC_PATHS or path in DEV_PUBLIC_PATHS:
            continue
        for method in ops.keys() & HTTP_METHODS:
            r = client.request(method.upper(), _fill_path(path))
            assert r.status_code == 401, f"{method.upper()} {path} answered {r.status_code}"


def test_demo_checkins_are_fixed_and_have_shapes():
    import datetime as dt

    from app.modules.dev_auth.service import DEMO_DAYS, DEMO_STUDENTS, demo_checkins
    from app.scoring.levels import level_for

    today = dt.date(2026, 12, 7)
    rows = demo_checkins(today)
    assert rows == demo_checkins(today)  # same every run
    assert {i for i, *_ in rows} == set(range(len(DEMO_STUDENTS))) and len(DEMO_STUDENTS) == 5
    assert all(level_for(score) == lv for _, _, score, lv in rows)
    assert min(d for _, d, _, _ in rows) == today - dt.timedelta(days=DEMO_DAYS - 1)
    assert sum(1 for _, d, _, _ in rows if d == today) == 4  # one student skips today

    def avg(i, first):
        mine = [s for j, d, s, _ in rows if j == i]
        part = mine[:7] if first else mine[-7:]
        return sum(part) / len(part)

    assert avg(0, first=False) > avg(0, first=True) + 20  # exams: rising
    assert avg(1, first=False) < avg(1, first=True) - 20  # calming: falling
    assert {lv for *_, lv in rows} == {"low", "moderate", "high"}


def test_dev_passwords_meet_the_sign_up_rules():
    from app.core.credentials import password_problem

    for pw in (
        service.DEV_ADMIN_PASSWORD,
        service.DEV_COUNSELOR_PASSWORD,
        service.DEMO_STUDENT_PASSWORD,
    ):
        assert password_problem(pw) is None


def test_change_password_needs_the_current_one(dev):
    assert dev.post("/api/v1/dev-auth/signup", json=GOOD).status_code == 201
    email = "ayesha@students.cuiwah.edu.pk"
    url = "/api/v1/dev-auth/change-password"
    bad = {"email": email, "current_password": "Wrong-pass-1", "new_password": "Newer-pass-2"}
    assert dev.post(url, json=bad).status_code == 401
    weak = {"email": email, "current_password": GOOD["password"], "new_password": "short"}
    assert dev.post(url, json=weak).json()["error"]["code"] == "weak_password"
    ok = {"email": email, "current_password": GOOD["password"], "new_password": "Newer-pass-2"}
    assert dev.post(url, json=ok).status_code == 204
    old = dev.post("/api/v1/dev-auth/login", json={"email": email, "password": GOOD["password"]})
    assert old.status_code == 401
    new = dev.post("/api/v1/dev-auth/login", json={"email": email, "password": "Newer-pass-2"})
    assert new.status_code == 200
