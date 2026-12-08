"""PATCH / GET /api/v1/me/profile: the student's own name, age and department
(DECISIONS 2026-12-09). The database is a fake; RLS is tested in tests/db."""

import pytest

from app.modules.profile import service


class _Result:
    def __init__(self, row):
        self._row = row

    def mappings(self):
        return self

    def first(self):
        return self._row


class FakeSession:
    def __init__(self):
        self.row = {"full_name": "Old Name", "email": "a@x.com", "age": None, "department": None}
        self.calls = []

    async def execute(self, stmt, params):
        self.calls.append((str(stmt), params))
        if str(stmt).startswith("update"):
            self.row = {**self.row, "full_name": params["n"], "age": params["a"],
                        "department": params["d"]}  # fmt: skip
        return _Result(self.row)


@pytest.fixture
def session(app, as_user):
    from app.core import deps

    fake = FakeSession()

    async def _s():
        yield fake

    app.dependency_overrides[deps.db_session] = _s
    return fake


def test_get_shows_an_incomplete_old_profile(client, as_user, session):
    r = client.get("/api/v1/me/profile", headers=as_user("student"))
    assert r.status_code == 200
    assert r.json()["complete"] is False


def test_patch_saves_the_clean_values(client, as_user, session):
    r = client.patch(
        "/api/v1/me/profile",
        headers=as_user("student"),
        json={"full_name": "  Ayesha   Khan ", "age": 20, "department": "se"},
    )
    assert r.status_code == 200, r.text
    assert r.json() == {
        "full_name": "Ayesha Khan",
        "email": "a@x.com",
        "age": 20,
        "department": "se",
        "complete": True,
    }


@pytest.mark.parametrize(
    ("body", "code"),
    [
        ({"full_name": "Ali 2", "age": 20, "department": "cs"}, "invalid_name"),
        ({"full_name": "   ", "age": 20, "department": "cs"}, "invalid_name"),
        ({"full_name": "Ali", "age": 14, "department": "cs"}, "age_out_of_range"),
        ({"full_name": "Ali", "age": 31, "department": "cs"}, "age_out_of_range"),
        ({"full_name": "Ali", "age": 20, "department": "Physics"}, "unknown_department"),
    ],
)
def test_patch_refuses_bad_values(client, as_user, session, body, code):
    r = client.patch("/api/v1/me/profile", headers=as_user("student"), json=body)
    assert r.status_code == 422
    assert r.json()["error"]["code"] == code
    assert not any(c[0].startswith("update") for c in session.calls)


@pytest.mark.parametrize("role", ["counselor", "admin"])
def test_only_students_have_this_profile(client, as_user, session, role):
    r = client.patch(
        "/api/v1/me/profile",
        headers=as_user(role),
        json={"full_name": "Ali", "age": 20, "department": "cs"},
    )
    assert r.status_code == 403


def test_complete_needs_all_three():
    assert service._out({"full_name": "Ali", "email": None, "age": 20, "department": "cs"})[
        "complete"
    ]
    assert not service._out({"full_name": "Ali", "email": None, "age": 20, "department": None})[
        "complete"
    ]
