"""Phase 3 routes without a database: every route refuses the wrong role
(students never reach counselor or admin routes; the admin never reaches a
student's records), and input is validated before anything is saved.
The database tests (tests/db/test_phase3_db.py) cover the allowed calls."""

import uuid

import pytest

Z = str(uuid.UUID(int=0))

# (method, path, roles allowed). Bodies are valid so only the role decides.
ROUTES = [
    ("GET", "/api/v1/habits", {"student"}),
    ("PUT", "/api/v1/habits/2026-12-06", {"student"}),
    ("GET", "/api/v1/habits/2026-12-06", {"student"}),
    ("POST", f"/api/v1/checkins/{Z}/result", {"student"}),
    ("GET", f"/api/v1/results/{Z}", {"student"}),
    ("GET", "/api/v1/trends", {"student"}),
    ("GET", "/api/v1/content", {"student"}),
    ("GET", "/api/v1/content/suggestions", {"student"}),
    ("GET", f"/api/v1/content/{Z}", {"student"}),
    ("PUT", f"/api/v1/content/{Z}/favourite", {"student"}),
    ("DELETE", f"/api/v1/content/{Z}/favourite", {"student"}),
    ("POST", f"/api/v1/content/{Z}/rating", {"student"}),
    ("POST", "/api/v1/breathing/rating", {"student"}),
    ("GET", "/api/v1/counselors", {"student"}),
    ("GET", "/api/v1/consents", {"student"}),
    ("PUT", f"/api/v1/consents/{Z}", {"student"}),
    ("GET", "/api/v1/appointments", {"student", "counselor"}),
    ("POST", "/api/v1/appointments", {"student", "counselor"}),
    ("POST", f"/api/v1/appointments/{Z}/cancel", {"student", "counselor"}),
    ("POST", f"/api/v1/appointments/{Z}/accept", {"student", "counselor"}),
    ("POST", f"/api/v1/appointments/{Z}/reject", {"student", "counselor"}),
    ("POST", f"/api/v1/appointments/{Z}/complete", {"student", "counselor"}),
    ("GET", "/api/v1/counselor/profile", {"counselor"}),
    ("PUT", "/api/v1/counselor/profile", {"counselor"}),
    ("GET", "/api/v1/counselor/students", {"counselor"}),
    ("GET", f"/api/v1/counselor/students/{Z}/results", {"counselor"}),
    ("GET", "/api/v1/counselor/notes", {"counselor"}),
    ("POST", "/api/v1/counselor/notes", {"counselor"}),
    ("PUT", f"/api/v1/counselor/notes/{Z}", {"counselor"}),
    ("DELETE", f"/api/v1/counselor/notes/{Z}", {"counselor"}),
    ("GET", "/api/v1/admin/counts", {"admin"}),
    ("GET", "/api/v1/admin/overview", {"admin"}),
    ("GET", "/api/v1/admin/level-totals", {"admin"}),
    ("GET", "/api/v1/admin/active-students", {"admin"}),
    ("GET", "/api/v1/admin/active-by-day", {"admin"}),
    ("GET", "/api/v1/admin/content-stats", {"admin"}),
    ("GET", "/api/v1/admin/appointments", {"admin"}),
    ("GET", "/api/v1/admin/appointment-counts", {"admin"}),
    ("PUT", f"/api/v1/admin/content/{Z}/thumbnail", {"admin"}),
    ("GET", f"/api/v1/admin/content/{Z}/thumbnail", {"admin"}),
    ("DELETE", f"/api/v1/admin/content/{Z}/thumbnail", {"admin"}),
    ("GET", "/api/v1/admin/accounts", {"admin"}),
    ("POST", f"/api/v1/admin/accounts/{Z}/approve", {"admin"}),
    ("POST", f"/api/v1/admin/accounts/{Z}/unapprove", {"admin"}),
    ("POST", f"/api/v1/admin/accounts/{Z}/deactivate", {"admin"}),
    ("POST", f"/api/v1/admin/accounts/{Z}/reactivate", {"admin"}),
    ("GET", "/api/v1/admin/content", {"admin"}),
    ("POST", "/api/v1/admin/content", {"admin"}),
    ("PUT", f"/api/v1/admin/content/{Z}", {"admin"}),
    ("DELETE", f"/api/v1/admin/content/{Z}", {"admin"}),
    ("GET", "/api/v1/admin/reports", {"admin"}),
    ("POST", f"/api/v1/admin/reports/post/{Z}/hide", {"admin"}),
    ("GET", "/api/v1/admin/activity-log", {"admin"}),
    ("GET", "/api/v1/admin/users", {"admin"}),
    ("GET", f"/api/v1/admin/users/{Z}", {"admin"}),
    ("PATCH", f"/api/v1/admin/users/{Z}", {"admin"}),
    ("POST", f"/api/v1/admin/users/{Z}/reset-password", {"admin"}),
    ("POST", f"/api/v1/admin/users/{Z}/disable", {"admin"}),
    ("POST", f"/api/v1/admin/users/{Z}/enable", {"admin"}),
    ("POST", f"/api/v1/admin/users/{Z}/approve", {"admin"}),
    ("POST", f"/api/v1/admin/users/{Z}/reject", {"admin"}),
    ("GET", "/api/v1/admin/audit", {"admin"}),
]

BODIES = {
    "/api/v1/habits/2026-12-06": {"sleep_hours": 7},
    f"/api/v1/content/{Z}/rating": {"before": 7, "after": 4},
    "/api/v1/breathing/rating": {"before": 7, "after": 4},
    f"/api/v1/consents/{Z}": {"active": True},
    "/api/v1/appointments": {
        "counselor_id": Z,
        "starts_at": "2030-01-01T10:00:00+05:00",
        "session_type": "video",
    },
    "/api/v1/counselor/profile": {"title": "Counselor"},
    "/api/v1/counselor/notes": {"student_id": Z, "body": "made-up note"},
    f"/api/v1/counselor/notes/{Z}": {"body": "made-up note"},
    "/api/v1/admin/content": {"slug": "x-item", "type": "article", "title": {"en": "X"}},
    f"/api/v1/admin/content/{Z}": {"slug": "x-item", "type": "article", "title": {"en": "X"}},
}

CASES = [
    (m, p, role)
    for m, p, allowed in ROUTES
    for role in ("student", "counselor", "admin")
    if role not in allowed
]


@pytest.mark.parametrize("method, path, role", CASES)
def test_wrong_role_is_refused(client, as_user, method, path, role):
    r = client.request(method, path, json=BODIES.get(path), headers=as_user(role))
    assert r.status_code == 403, f"{role} {method} {path} → {r.status_code}"
    assert r.json()["error"]["code"] == "wrong_role"


def test_every_phase3_route_is_in_the_table(app):
    """A new route must be added to ROUTES (so its roles are tested)."""
    prefixes = (
        "/api/v1/habits", "/api/v1/trends", "/api/v1/content", "/api/v1/breathing",
        "/api/v1/counselor", "/api/v1/consents", "/api/v1/appointments", "/api/v1/admin",
    )  # fmt: skip
    listed = {p for _, p, _ in ROUTES}
    for path in app.openapi()["paths"]:
        if path.startswith(prefixes) and not path.startswith("/api/v1/admin/community"):
            filled = path
            for key in ("{content_id}", "{appointment_id}", "{note_id}", "{student_id}",
                        "{user_id}", "{counselor_id}", "{item_id}", "{assessment_id}",
                        "{result_id}"):  # fmt: skip
                filled = filled.replace(key, Z)
            filled = filled.replace("{log_date}", "2026-12-06").replace("{kind}", "post")
            filled = filled.replace("{action}", "hide")
            assert filled in listed, f"{path} is not in ROUTES"


# ------------------------------------------------------------------ validation


@pytest.mark.parametrize(
    "body",
    [
        {},  # nothing entered
        {"sleep_hours": None, "screen_hours": None, "steps": None},
        {"sleep_hours": 25},
        {"screen_hours": -1},
        {"steps": 100001},
        {"sleep_hours": 7, "source": "guess"},
    ],
)
def test_habit_input_is_validated(client, as_user, body):
    r = client.put("/api/v1/habits/2026-12-06", json=body, headers=as_user("student"))
    assert r.status_code == 422


@pytest.mark.parametrize("body", [{"before": 0, "after": 5}, {"before": 5, "after": 11}, {}])
def test_rating_is_1_to_10(client, as_user, body):
    r = client.post("/api/v1/breathing/rating", json=body, headers=as_user("student"))
    assert r.status_code == 422


def test_trends_only_7_or_30_days(client, as_user):
    r = client.get("/api/v1/trends", params={"days": 14}, headers=as_user("student"))
    assert r.status_code == 422


def test_admin_periods_are_fixed(client, as_user):
    r = client.get("/api/v1/admin/level-totals", params={"days": 3}, headers=as_user("admin"))
    assert r.status_code == 422


@pytest.mark.parametrize(
    "body",
    [
        {"slug": "Bad Slug", "type": "article", "title": {"en": "X"}},
        {"slug": "ok-slug", "type": "podcast", "title": {"en": "X"}},
        {"slug": "ok-slug", "type": "article", "title": {"ur": "صرف اردو"}},
        {"slug": "ok-slug", "type": "article", "title": {"en": "X"}, "url": "http://x"},
        {"slug": "ok-slug", "type": "article", "title": {"en": "X", "fr": "Y"}},
        {"slug": "ok-slug", "type": "article", "title": {"en": "X"}, "target_levels": ["max"]},
    ],
)
def test_admin_content_is_validated(client, as_user, body):
    r = client.post("/api/v1/admin/content", json=body, headers=as_user("admin"))
    assert r.status_code == 422
