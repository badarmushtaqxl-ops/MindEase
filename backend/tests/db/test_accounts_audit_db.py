"""Migration 0021 on the REAL local database (scripts/test_db.ps1): account
events, last login, disable = ban + sessions ended, the session check, role
changes, the users page and the audit log. Made-up data only."""

import time
import uuid

import jwt
import pytest

from tests.conftest import TEST_SECRET
from tests.db.conftest import needs_db
from tests.db.test_phase3_db import finished_checkin

pytestmark = needs_db


@pytest.fixture(autouse=True)
def fake_model(monkeypatch):
    from app.ml import text_model

    async def fake_score(_t):
        return (70.0, 0.7, "fake_v1")

    monkeypatch.setattr(text_model, "diary_score", fake_score)
    monkeypatch.setattr(text_model, "get_model", lambda: None)


def token(uid: uuid.UUID, session_id: uuid.UUID | None = None) -> dict:
    now = int(time.time())
    claims = {"sub": str(uid), "aud": "authenticated", "role": "authenticated",
              "iat": now, "exp": now + 3600}  # fmt: skip
    if session_id:
        claims["session_id"] = str(session_id)
    return {"Authorization": f"Bearer {jwt.encode(claims, TEST_SECRET, algorithm='HS256')}"}


async def actions(admin, uid) -> list[str]:
    rows = await admin.fetch(
        "select action from app.account_events where user_id = $1 order by created_at, action",
        uid,
    )
    return [r["action"] for r in rows]


async def test_sign_up_and_supabase_events_are_logged(admin, make_user):
    uid, _ = await make_user("student")
    assert await actions(admin, uid) == ["sign_up"]

    await admin.execute(
        "update auth.users set email_confirmed_at = now(), encrypted_password = 'h1' where id = $1",
        uid,
    )
    await admin.execute("update auth.users set last_sign_in_at = now() where id = $1", uid)
    await admin.execute("update auth.users set recovery_sent_at = now() where id = $1", uid)
    await admin.execute("update auth.users set encrypted_password = 'h2' where id = $1", uid)
    got = await actions(admin, uid)
    assert got.count("email_confirmed") == 1
    assert got.count("login") == 1
    assert got.count("password_reset_requested") == 1
    # the first password (sign-up) is not a change; the second one is
    assert got.count("password_changed") == 1


async def test_a_broken_log_never_blocks_a_login(admin, make_user):
    uid, _ = await make_user("student")
    await admin.execute(
        "alter table app.account_events add constraint t_block check (false) not valid"
    )
    try:
        await admin.execute("update auth.users set last_sign_in_at = now() where id = $1", uid)
        assert await admin.fetchval("select last_sign_in_at is not null from auth.users "
                                    "where id = $1", uid)  # fmt: skip
    finally:
        await admin.execute("alter table app.account_events drop constraint t_block")


async def test_disable_bans_ends_sessions_and_the_token_stops_working(api, admin, make_user):
    adm, ah = await make_user("admin")
    uid, _ = await make_user("student")
    sid = uuid.uuid4()
    await admin.execute("insert into auth.sessions (id, user_id) values ($1, $2)", sid, uid)
    h = token(uid, sid)
    assert (await api.get("/api/v1/me", headers=h)).status_code == 200

    r = await api.post(f"/api/v1/admin/users/{uid}/disable", headers=ah)
    assert r.status_code == 200, r.text
    assert r.json()["status"] == "suspended"
    # A real date (Supabase Auth fails with HTTP 500 on 'infinity').
    assert await admin.fetchval(
        "select banned_until > now() + interval '50 years' and banned_until <> 'infinity' "
        "from auth.users where id = $1",
        uid,
    )
    assert not await admin.fetchval("select count(*) from auth.sessions where user_id = $1", uid)
    assert (await api.get("/api/v1/me", headers=h)).status_code in (401, 403)

    r = await api.post(f"/api/v1/admin/users/{uid}/enable", headers=ah)
    assert r.json()["status"] == "active"
    assert await admin.fetchval("select banned_until from auth.users where id = $1", uid) is None
    # the open session ended → a "Logged out" row too (migration 0023)
    assert (await actions(admin, uid))[-3:] == ["account_disabled", "logout", "account_enabled"]

    # the admin cannot disable themself
    r = await api.post(f"/api/v1/admin/users/{adm}/disable", headers=ah)
    assert r.status_code == 409


async def test_a_signed_out_session_is_refused_at_once(api, admin, make_user):
    uid, _ = await make_user("student")
    sid = uuid.uuid4()
    await admin.execute("insert into auth.sessions (id, user_id) values ($1, $2)", sid, uid)
    h = token(uid, sid)
    assert (await api.get("/api/v1/me", headers=h)).status_code == 200
    await admin.execute("delete from auth.sessions where id = $1", sid)  # sign out everywhere
    r = await api.get("/api/v1/me", headers=h)
    assert r.status_code == 401
    assert r.json()["error"]["code"] == "session_ended"


async def test_someone_elses_session_id_does_not_count(api, admin, make_user):
    a, _ = await make_user("student")
    b, _ = await make_user("student")
    sid = uuid.uuid4()
    await admin.execute("insert into auth.sessions (id, user_id) values ($1, $2)", sid, b)
    assert (await api.get("/api/v1/me", headers=token(a, sid))).status_code == 401


async def test_role_change_only_without_data(api, admin, make_user):
    _, ah = await make_user("admin")
    fresh, _ = await make_user("student")
    r = await api.patch(
        f"/api/v1/admin/users/{fresh}", json={"full_name": "New Name", "role": "counselor"},
        headers=ah,
    )  # fmt: skip
    assert r.status_code == 200, r.text
    assert r.json()["role"] == "counselor"
    assert r.json()["full_name"] == "New Name"
    assert r.json()["counselor_verified"] is False
    assert {"role_changed", "profile_updated"} <= set(await actions(admin, fresh))

    used, uh = await make_user("student")
    await finished_checkin(api, uh)
    r = await api.patch(
        f"/api/v1/admin/users/{used}", json={"full_name": "Test user", "role": "counselor"},
        headers=ah,
    )  # fmt: skip
    assert r.status_code == 409
    assert r.json()["error"]["code"] == "role_has_data"

    r = await api.patch(
        f"/api/v1/admin/users/{used}", json={"full_name": "Bad 123", "role": "student"},
        headers=ah,
    )  # fmt: skip
    assert r.status_code == 422


async def test_reject_a_waiting_counselor_disables_it(api, admin, make_user):
    _, ah = await make_user("admin")
    c, _ = await make_user("counselor")
    await admin.execute(
        "insert into app.counselor_profiles (user_id, title, fee_pkr, verified) "
        "values ($1, 'Counselor', 0, false)",
        c,
    )
    page = (await api.get("/api/v1/admin/users?pending=true&limit=200", headers=ah)).json()
    assert c in {uuid.UUID(i["id"]) for i in page["items"]}

    r = await api.post(f"/api/v1/admin/users/{c}/reject", headers=ah)
    assert r.status_code == 200, r.text
    assert r.json()["status"] == "suspended"
    assert "counselor_rejected" in await actions(admin, c)
    page = (await api.get("/api/v1/admin/users?pending=true&limit=200", headers=ah)).json()
    assert c not in {uuid.UUID(i["id"]) for i in page["items"]}


async def test_users_page_shows_last_login_and_never(api, admin, make_user):
    _, ah = await make_user("admin")
    a, _ = await make_user("student")
    b, _ = await make_user("student")
    await admin.execute("update auth.users set last_sign_in_at = now() where id = $1", a)
    page = (await api.get("/api/v1/admin/users?limit=200&sort=last_login", headers=ah)).json()
    rows = {uuid.UUID(i["id"]): i for i in page["items"]}
    assert rows[a]["last_sign_in_at"] is not None
    assert rows[b]["last_sign_in_at"] is None
    assert page["total"] >= 3
    # no wellbeing fields at all
    assert set(rows[a]) == {
        "id", "full_name", "email", "role", "status", "created_at", "counselor_verified",
        "last_sign_in_at", "email_confirmed", "has_data",
    }  # fmt: skip


async def test_own_account_events_and_name(api, admin, make_user):
    uid, h = await make_user("counselor")
    r = await api.patch("/api/v1/me/account", json={"full_name": "  Sara   Ali "}, headers=h)
    assert r.status_code == 200, r.text
    assert r.json()["full_name"] == "Sara Ali"
    assert (
        await api.post("/api/v1/me/events", json={"action": "logout"}, headers=h)
    ).status_code == 204
    assert (
        await api.post("/api/v1/me/events", json={"action": "login"}, headers=h)
    ).status_code == 422  # only logout events may be reported by the app
    got = await actions(admin, uid)
    assert "profile_updated" in got and "logout" in got


async def test_audit_log_names_account_events_but_never_checkins(api, admin, make_user):
    _, ah = await make_user("admin")
    uid, h = await make_user("student")
    await admin.execute("update app.users set email = $2 where id = $1", uid, f"{uid}@x.test")
    await finished_checkin(api, h)
    await admin.execute("update auth.users set last_sign_in_at = now() where id = $1", uid)

    r = await api.get(f"/api/v1/admin/audit?q={uid}&days=7&limit=100", headers=ah)
    assert r.status_code == 200, r.text
    items = r.json()["items"]
    assert {i["action"] for i in items} == {"sign_up", "login"}
    assert all(i["user_email"] == f"{uid}@x.test" for i in items)
    for i in items:
        assert "ip" not in str(i).lower().replace("ip_", "")  # no IP anywhere

    r = await api.get("/api/v1/admin/audit?action=login&days=7&limit=500", headers=ah)
    assert {i["action"] for i in r.json()["items"]} == {"login"}
    assert (await api.get("/api/v1/admin/audit?days=5", headers=ah)).status_code == 422


async def test_audit_log_is_admin_only(api, make_user):
    _, sh = await make_user("student")
    assert (await api.get("/api/v1/admin/audit", headers=sh)).status_code == 403
    assert (await api.get("/api/v1/admin/users", headers=sh)).status_code == 403


async def test_reset_password_needs_the_supabase_login(api, make_user):
    _, ah = await make_user("admin")
    uid, _ = await make_user("student")
    r = await api.post(f"/api/v1/admin/users/{uid}/reset-password", headers=ah)
    # tests run without a publishable key: a clear refusal, never a crash
    assert r.status_code == 409
    assert r.json()["error"]["code"] == "reset_not_available"


async def test_every_logout_is_under_logged_out(api, admin, make_user):
    # DECISIONS 2026-12-12: sign out, sign out everywhere, and a session ended
    # by a disable all show under the "Logged out" filter, with name, email, role.
    _, ah = await make_user("admin")
    a, ha = await make_user("student")
    b, hb = await make_user("counselor")
    c, _ = await make_user("student")
    for uid in (a, b, c):
        await admin.execute("update app.users set email = $2 where id = $1", uid, f"{uid}@x.test")
    assert (
        await api.post("/api/v1/me/events", json={"action": "logout"}, headers=ha)
    ).status_code == 204
    r = await api.post("/api/v1/me/events", json={"action": "logout_everywhere"}, headers=hb)
    assert r.status_code == 204
    await admin.execute("insert into auth.sessions (id, user_id) values ($1, $2)", uuid.uuid4(), c)
    assert (await api.post(f"/api/v1/admin/users/{c}/disable", headers=ah)).status_code == 200

    r = await api.get("/api/v1/admin/audit?action=logout&days=7&limit=500", headers=ah)
    assert r.status_code == 200, r.text
    items = r.json()["items"]
    assert {i["action"] for i in items} <= {"logout", "logout_everywhere"}
    mine = {
        i["user_email"]: i for i in items if i["user_email"] in {f"{u}@x.test" for u in (a, b, c)}
    }
    assert mine[f"{a}@x.test"]["action"] == "logout"
    assert mine[f"{a}@x.test"]["user_role"] == "student"
    assert mine[f"{b}@x.test"]["action"] == "logout_everywhere"
    assert mine[f"{b}@x.test"]["user_role"] == "counselor"
    ended = mine[f"{c}@x.test"]
    assert ended["details"] == {"reason": "account_disabled"} and ended["user_role"] == "student"
    assert all(i["created_at"] and "user_name" in i for i in mine.values())
