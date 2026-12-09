"""Phase 3 on the REAL local database with RLS (scripts/test_db.ps1):
habits → combined result → SHAP → trends, content, booking, consent,
counselor notes, notifications and the admin's count-only routes.
Made-up data only."""

import uuid
from datetime import UTC, datetime, timedelta

import pytest
from sqlalchemy import text

from app.core import db
from app.core.auth import Claims
from app.ml import text_model
from app.modules.questionnaire.service import local_today
from tests.db.conftest import needs_db

pytestmark = needs_db


@pytest.fixture(autouse=True)
def fake_model(monkeypatch):
    async def fake_score(_t):
        return (70.0, 0.7, "fake_v1")

    monkeypatch.setattr(text_model, "diary_score", fake_score)
    monkeypatch.setattr(text_model, "get_model", lambda: None)


async def finished_checkin(api, h, option=3) -> str:
    c = (await api.post("/api/v1/checkins/today", headers=h)).json()
    for q in c["questions"]:
        r = await api.put(
            f"/api/v1/checkins/{c['assessment_id']}/answers/{q['question_id']}",
            json={"option": option},
            headers=h,
        )
        assert r.status_code == 200, r.text
    r = await api.post(f"/api/v1/checkins/{c['assessment_id']}/submit", headers=h)
    assert r.status_code == 200, r.text
    return c["assessment_id"]


async def verified_counselor(api, make_user, fee=0) -> tuple[uuid.UUID, dict]:
    cid, ch = await make_user("counselor")
    r = await api.put(
        "/api/v1/counselor/profile",
        json={"title": "Counselor", "fee_pkr": fee, "session_types": ["video", "chat"]},
        headers=ch,
    )
    assert r.status_code == 200 and r.json()["verified"] is False, r.text
    _, ah = await make_user("admin")
    r = await api.post(f"/api/v1/admin/accounts/{cid}/approve", headers=ah)
    assert r.status_code == 200 and r.json()["counselor_verified"] is True, r.text
    return cid, ch


def slot(days=2, hour=10) -> str:
    t = (datetime.now(UTC) + timedelta(days=days)).replace(
        hour=hour, minute=0, second=0, microsecond=0
    )
    return t.isoformat()


# ------------------------------------------------------------------ M3 habits


async def test_habits_save_edit_get_and_list(api, make_user):
    _, h = await make_user()
    day = local_today().isoformat()
    r = await api.put(f"/api/v1/habits/{day}", json={"sleep_hours": 5, "steps": 6000}, headers=h)
    assert r.status_code == 200, r.text
    b = r.json()
    assert b["parts"] == {"sleep": 90.0, "steps": 50.0} and b["h_score"] == 70.0
    assert b["screen_hours"] is None  # skipped, not 0

    r = await api.put(f"/api/v1/habits/{day}", json={"screen_hours": 8}, headers=h)
    assert r.json()["parts"] == {"screen": 90.0}  # an edit replaces the day
    assert (await api.get(f"/api/v1/habits/{day}", headers=h)).json()["h_score"] == 90.0
    assert len((await api.get("/api/v1/habits", headers=h)).json()) == 1

    future = (local_today() + timedelta(days=1)).isoformat()
    old = (local_today() - timedelta(days=7)).isoformat()
    assert (
        await api.put(f"/api/v1/habits/{future}", json={"steps": 1}, headers=h)
    ).status_code == 422
    assert (await api.put(f"/api/v1/habits/{old}", json={"steps": 1}, headers=h)).status_code == 409

    _, other = await make_user()
    assert (await api.get(f"/api/v1/habits/{day}", headers=other)).status_code == 404


# ------------------------------------------------------------------ combined result


async def test_result_combines_q_d_h_saves_shap_and_never_changes(api, make_user):
    uid, h = await make_user()
    day = local_today().isoformat()
    await api.put(f"/api/v1/habits/{day}", json={"sleep_hours": 5, "screen_hours": 8}, headers=h)
    r = await api.post("/api/v1/diary", json={"text": "made-up: exams and no sleep"}, headers=h)
    assert r.status_code == 201, r.text
    aid = await finished_checkin(api, h, option=4)  # Q = 75

    r = await api.post(f"/api/v1/checkins/{aid}/result", headers=h)
    assert r.status_code == 200, r.text
    res = r.json()
    assert res["q_score"] == 75.0 and res["d_score"] == 70.0 and res["h_score"] == 90.0
    assert res["weights_used"] == {"q": 0.5, "d": 0.3, "h": 0.2}
    assert res["final_score"] == pytest.approx(0.5 * 75 + 0.3 * 70 + 0.2 * 90, abs=0.005)
    assert res["level"] == "high"
    assert res["scoring_version"].startswith("combine-v1+habits-uw-v1+")

    expl = (await api.get(f"/api/v1/results/{res['result_id']}/explanation", headers=h)).json()
    e = expl["explanation"]
    keys = {p["key"] for p in e["pieces"]}
    assert {"diary", "sleep", "screen"} <= keys
    assert sum(p["phi_exact"] for p in e["pieces"]) == pytest.approx(
        e["final_score_exact"] - e["reference"], abs=1e-9
    )
    assert e["final_score"] == res["final_score"]

    # Asking again returns the SAME saved result (rule 19), even after the habits change.
    await api.put(f"/api/v1/habits/{day}", json={"sleep_hours": 8}, headers=h)
    again = (await api.post(f"/api/v1/checkins/{aid}/result", headers=h)).json()
    assert again == res
    assert (await api.get(f"/api/v1/results/{res['result_id']}", headers=h)).json() == res

    trend = (await api.get("/api/v1/trends", params={"days": 7}, headers=h)).json()
    assert [p["result_id"] for p in trend["points"]] == [res["result_id"]]
    assert trend["average"] == res["final_score"]

    # The admin log says a check-in finished — without the student's id.
    async with db.user_session(Claims(sub=uid)) as s:
        assert (await s.execute(text("select count(*) from app.activity_log"))).scalar() == 0


async def test_result_without_diary_and_habits_is_q_alone(api, make_user):
    _, h = await make_user()
    aid = await finished_checkin(api, h, option=1)
    res = (await api.post(f"/api/v1/checkins/{aid}/result", headers=h)).json()
    assert res["weights_used"] == {"q": 1.0, "d": 0.0, "h": 0.0}
    assert (res["final_score"], res["level"], res["d_score"], res["h_score"]) == (
        0.0,
        "low",
        None,
        None,
    )


async def test_result_needs_a_submitted_checkin_of_my_own(api, make_user):
    _, h = await make_user()
    c = (await api.post("/api/v1/checkins/today", headers=h)).json()
    r = await api.post(f"/api/v1/checkins/{c['assessment_id']}/result", headers=h)
    assert r.status_code == 409  # still a draft
    aid = await finished_checkin(api, *(await make_user())[1:])
    assert (await api.post(f"/api/v1/checkins/{aid}/result", headers=h)).status_code == 404


# ------------------------------------------------------------------ M6 content


async def test_content_list_filter_detail_favourite_and_rating(api, make_user):
    _, h = await make_user()
    items = (await api.get("/api/v1/content", headers=h)).json()
    assert len(items) >= 12
    assert all({"en", "ur", "ur_latn"} <= set(i["title"]) for i in items)
    sleep = (await api.get("/api/v1/content", params={"topic": "sleep"}, headers=h)).json()
    assert sleep and all("sleep" in i["topics"] for i in sleep)
    ex = (await api.get("/api/v1/content", params={"type": "exercise"}, headers=h)).json()
    assert ex and all(i["type"] == "exercise" for i in ex)
    high = (await api.get("/api/v1/content", params={"level": "high"}, headers=h)).json()
    assert all("high" in i["target_levels"] for i in high)

    item = items[0]["id"]
    assert (await api.get(f"/api/v1/content/{item}", headers=h)).json()["is_favourite"] is False
    assert (await api.put(f"/api/v1/content/{item}/favourite", headers=h)).json()["is_favourite"]
    favs = (await api.get("/api/v1/content", params={"favourites": True}, headers=h)).json()
    assert [f["id"] for f in favs] == [item]
    assert (await api.delete(f"/api/v1/content/{item}/favourite", headers=h)).status_code == 204
    assert (await api.get("/api/v1/content", params={"favourites": True}, headers=h)).json() == []

    r = await api.post(f"/api/v1/content/{item}/rating", json={"before": 8, "after": 5}, headers=h)
    assert r.status_code == 201 and r.json()["improvement"] == 3
    r = await api.post("/api/v1/breathing/rating", json={"before": 6, "after": 6}, headers=h)
    assert r.status_code == 201 and r.json()["improvement"] == 0
    missing = uuid.uuid4()
    assert (await api.get(f"/api/v1/content/{missing}", headers=h)).status_code == 404


async def test_suggestions_follow_level_and_diary_topics(api, make_user, admin, make_result):
    uid, h = await make_user()
    general = (await api.get("/api/v1/content/suggestions", headers=h)).json()
    assert general["level"] is None and general["items"]
    assert {s["reason"] for s in general["items"]} == {"general"}

    await make_result(uid, local_today(), level="high")
    await admin.execute(
        "insert into app.journal_entries (student_id, checkin_date, text, topics) "
        "values ($1, $2, 'made-up', '[\"sleep\"]')",
        uid,
        local_today(),
    )
    s = (await api.get("/api/v1/content/suggestions", headers=h)).json()
    assert s["level"] == "high" and s["topics"] == ["sleep"]
    first = s["items"][0]
    assert first["reason"] == "topic" and first["topic"] == "sleep"
    assert "sleep" in first["item"]["topics"] and "high" in first["item"]["target_levels"]
    assert len(s["items"]) <= 5


# ------------------------------------------------------------------ M9 booking + consent


async def test_booking_flow_with_notifications(api, make_user):
    cid, ch = await verified_counselor(api, make_user)
    sid, sh = await make_user()
    cards = (await api.get("/api/v1/counselors", headers=sh)).json()
    assert str(cid) in [c["user_id"] for c in cards]

    r = await api.post(
        "/api/v1/appointments",
        json={"counselor_id": str(cid), "starts_at": slot(), "session_type": "video", "note": "x"},
        headers=sh,
    )
    assert r.status_code == 201, r.text
    appt = r.json()
    assert (appt["status"], appt["fee_pkr"], appt["payment_status"]) == (
        "pending",
        0,
        "not_needed",
    )
    assert appt["counselor_name"] == "Test user"

    # Same counselor, same time → taken.
    _, other = await make_user()
    r = await api.post(
        "/api/v1/appointments",
        json={"counselor_id": str(cid), "starts_at": slot(), "session_type": "chat"},
        headers=other,
    )
    assert r.status_code == 409 and r.json()["error"]["code"] == "slot_taken"

    note = (await api.get("/api/v1/notifications", headers=ch)).json()
    assert note[0]["kind"] == "appointment_booked"
    assert (
        await api.post(f"/api/v1/appointments/{appt['id']}/accept", headers=sh)
    ).status_code == 403

    r = await api.post(
        f"/api/v1/appointments/{appt['id']}/accept",
        json={"meeting_link": "https://meet.jit.si/made-up-room"},
        headers=ch,
    )
    assert r.status_code == 200 and r.json()["status"] == "confirmed", r.text
    assert r.json()["student_name"] == "Test user"
    kinds = [n["kind"] for n in (await api.get("/api/v1/notifications", headers=sh)).json()]
    assert "appointment_confirmed" in kinds
    assert (await api.post("/api/v1/notifications/read-all", headers=sh)).json()["marked"] >= 1

    r = await api.post(f"/api/v1/appointments/{appt['id']}/complete", headers=ch)
    assert r.json()["status"] == "completed"
    r = await api.post(f"/api/v1/appointments/{appt['id']}/cancel", headers=sh)
    assert r.status_code == 409  # a finished session cannot be cancelled
    assert [a["id"] for a in (await api.get("/api/v1/appointments", headers=ch)).json()] == [
        appt["id"]
    ]


async def test_booking_rules(api, make_user):
    cid, _ = await make_user("counselor")
    _, sh = await make_user()
    body = {"counselor_id": str(cid), "starts_at": slot(), "session_type": "video"}
    r = await api.post("/api/v1/appointments", json=body, headers=sh)
    assert r.status_code == 404  # not verified → not bookable

    paid, _ = await verified_counselor(api, make_user, fee=1500)
    r = await api.post(
        "/api/v1/appointments",
        json={"counselor_id": str(paid), "starts_at": slot(3), "session_type": "chat"},
        headers=sh,
    )
    assert r.json()["payment_status"] == "unpaid" and r.json()["fee_pkr"] == 1500
    for bad, code in [
        ({"starts_at": slot(-1)}, "time_too_soon"),
        ({"starts_at": slot(90)}, "time_too_far"),
        ({"starts_at": slot(3).replace(":00:00", ":07:00")}, "time_not_on_slot"),
        ({"session_type": "in_person"}, "session_type_not_offered"),
    ]:
        b = {"counselor_id": str(paid), "starts_at": slot(4), "session_type": "chat"} | bad
        r = await api.post("/api/v1/appointments", json=b, headers=sh)
        assert r.json()["error"]["code"] == code, (bad, r.text)


async def test_unverified_counselor_cannot_use_the_portal(api, make_user):
    _, ch = await make_user("counselor")
    for path in ("/api/v1/counselor/students", "/api/v1/counselor/notes", "/api/v1/appointments"):
        r = await api.get(path, headers=ch)
        assert r.status_code == 403 and r.json()["error"]["code"] == "counselor_not_verified"
    assert (await api.get("/api/v1/counselor/profile", headers=ch)).status_code == 404


async def test_counselor_sees_a_student_only_with_active_consent(api, make_user, make_result):
    cid, ch = await verified_counselor(api, make_user)
    sid, sh = await make_user()
    await make_result(sid, local_today(), level="moderate", score=50)
    assert (await api.get("/api/v1/counselor/students", headers=ch)).json() == []
    r = await api.get(f"/api/v1/counselor/students/{sid}/results", headers=ch)
    assert r.status_code == 404 and r.json()["error"]["code"] == "no_consent"

    r = await api.put(f"/api/v1/consents/{cid}", json={"active": True}, headers=sh)
    assert r.status_code == 200 and r.json()["active"] is True
    students = (await api.get("/api/v1/counselor/students", headers=ch)).json()
    assert [s["student_id"] for s in students] == [str(sid)]
    results = (await api.get(f"/api/v1/counselor/students/{sid}/results", headers=ch)).json()
    assert [r["level"] for r in results] == ["moderate"]
    kinds = [n["kind"] for n in (await api.get("/api/v1/notifications", headers=ch)).json()]
    assert "consent_given" in kinds

    await api.put(f"/api/v1/consents/{cid}", json={"active": False}, headers=sh)
    r = await api.get(f"/api/v1/counselor/students/{sid}/results", headers=ch)
    assert r.status_code == 404  # withdrawn → gone at once (rule 13)
    assert (await api.get("/api/v1/counselor/students", headers=ch)).json() == []
    assert (await api.get("/api/v1/consents", headers=sh)).json()[0]["active"] is False
    other = uuid.uuid4()
    r = await api.put(f"/api/v1/consents/{other}", json={"active": False}, headers=sh)
    assert r.status_code == 404


async def test_notes_only_for_my_students_and_only_i_read_them(api, make_user):
    cid, ch = await verified_counselor(api, make_user)
    sid, sh = await make_user()
    r = await api.post(
        "/api/v1/counselor/notes", json={"student_id": str(sid), "body": "made-up"}, headers=ch
    )
    assert r.status_code == 403  # no confirmed session yet
    appt = (
        await api.post(
            "/api/v1/appointments",
            json={"counselor_id": str(cid), "starts_at": slot(5), "session_type": "video"},
            headers=sh,
        )
    ).json()
    await api.post(f"/api/v1/appointments/{appt['id']}/accept", headers=ch)
    r = await api.post(
        "/api/v1/counselor/notes",
        json={"student_id": str(sid), "appointment_id": appt["id"], "body": "made-up note"},
        headers=ch,
    )
    assert r.status_code == 201, r.text
    nid = r.json()["id"]
    r = await api.put(f"/api/v1/counselor/notes/{nid}", json={"body": "edited"}, headers=ch)
    assert r.json()["body"] == "edited"

    _, other_ch = await verified_counselor(api, make_user)
    assert (await api.get("/api/v1/counselor/notes", headers=other_ch)).json() == []
    r = await api.put(f"/api/v1/counselor/notes/{nid}", json={"body": "x"}, headers=other_ch)
    assert r.status_code == 404
    assert (await api.get("/api/v1/counselor/notes", headers=sh)).status_code == 403
    async with db.user_session(Claims(sub=sid)) as s:  # the student, by raw SQL
        assert (await s.execute(text("select count(*) from app.counselor_notes"))).scalar() == 0
    assert (await api.delete(f"/api/v1/counselor/notes/{nid}", headers=ch)).status_code == 204


# ------------------------------------------------------------------ M10 admin


async def test_admin_counts_hide_small_groups(api, make_user, make_result):
    _, ah = await make_user("admin")
    c = (await api.get("/api/v1/admin/counts", headers=ah)).json()
    assert c["students"] >= 0 and "content_active" in c
    for _ in range(5):
        uid, _ = await make_user()
        await make_result(uid, local_today(), level="high")
    t = (await api.get("/api/v1/admin/level-totals", params={"days": 7}, headers=ah)).json()
    assert t["high"] is not None and t["high"] >= 5
    assert all(v is None or v >= 5 for v in (t["low"], t["moderate"], t["high"]))
    days = (await api.get("/api/v1/admin/active-by-day", headers=ah)).json()
    assert len(days) == 7 and all(d["students"] is None or d["students"] >= 5 for d in days)
    stats = (await api.get("/api/v1/admin/content-stats", headers=ah)).json()
    assert all(s["ratings"] is None or s["ratings"] >= 5 for s in stats)


async def test_admin_accounts_content_reports_and_log(api, make_user):
    me, ah = await make_user("admin")
    sid, sh = await make_user()
    accounts = await api.get("/api/v1/admin/accounts", params={"role": "student"}, headers=ah)
    assert str(sid) in [a["id"] for a in accounts.json()]
    assert set(accounts.json()[0]) == {
        "id", "full_name", "email", "role", "status", "created_at", "counselor_verified",
    }  # fmt: skip

    r = await api.post(f"/api/v1/admin/accounts/{sid}/deactivate", headers=ah)
    assert r.json()["status"] == "suspended"
    r = await api.get("/api/v1/content", headers=sh)
    assert r.status_code == 403 and r.json()["error"]["code"] == "account_suspended"
    await api.post(f"/api/v1/admin/accounts/{sid}/reactivate", headers=ah)
    assert (await api.get("/api/v1/content", headers=sh)).status_code == 200
    r = await api.post(f"/api/v1/admin/accounts/{me}/deactivate", headers=ah)
    assert r.status_code == 409

    slug = f"admin-test-{uuid.uuid4().hex[:8]}"
    body = {
        "slug": slug,
        "type": "article",
        "title": {"en": "Made-up tip", "ur": "مثال", "ur_latn": "Misaal"},
        "target_levels": ["low"],
        "topics": ["sleep"],
    }
    r = await api.post("/api/v1/admin/content", json=body, headers=ah)
    assert r.status_code == 201, r.text
    cid = r.json()["id"]
    assert (await api.post("/api/v1/admin/content", json=body, headers=ah)).status_code == 409
    r = await api.put(
        f"/api/v1/admin/content/{cid}", json=body | {"duration_minutes": 9}, headers=ah
    )
    assert r.json()["duration_minutes"] == 9
    assert (await api.delete(f"/api/v1/admin/content/{cid}", headers=ah)).status_code == 204
    assert (await api.get(f"/api/v1/content/{cid}", headers=sh)).status_code == 404  # hidden
    admin_list = (await api.get("/api/v1/admin/content", headers=ah)).json()
    assert any(i["id"] == cid and not i["is_active"] for i in admin_list)

    assert isinstance((await api.get("/api/v1/admin/reports", headers=ah)).json(), list)
    assert isinstance((await api.get("/api/v1/admin/appointments", headers=ah)).json(), list)
    log = (await api.get("/api/v1/admin/activity-log", headers=ah)).json()
    actions = [entry["action"] for entry in log]
    assert {"content_created", "content_deactivated"} <= set(actions)
    assert all(entry["actor_name"] is None for entry in log if entry["actor_role"] == "student")
    # The "On" column names the item: the content title, the account.
    named = {e["action"]: e["target_name"] for e in log}
    assert named["content_created"] == "Made-up tip"
    # Since migration 0021 disabling an account is in the audit log
    # (app.account_events), named by its target.
    audit = (await api.get("/api/v1/admin/audit", headers=ah)).json()["items"]
    assert any(a["action"] == "account_disabled" and a["target"] for a in audit)
    for e in log:
        if e["target_kind"] == "user" and e["target_name"] and "@" in e["target_name"]:
            assert "***@" in e["target_name"]  # emails are always masked


async def test_admin_never_reaches_private_records(api, make_user):
    _, ah = await make_user("admin")
    for path in (
        "/api/v1/diary",
        "/api/v1/habits",
        "/api/v1/trends",
        f"/api/v1/results/{uuid.uuid4()}",
        "/api/v1/chat/sessions",
        "/api/v1/counselor/notes",
        f"/api/v1/counselor/students/{uuid.uuid4()}/results",
    ):
        assert (await api.get(path, headers=ah)).status_code == 403, path


# A 1×1 PNG (made up here, no real picture).
PNG = (
    b"\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR\x00\x00\x00\x01\x00\x00\x00\x01\x08\x06\x00\x00"
    b"\x00\x1f\x15\xc4\x89\x00\x00\x00\rIDATx\x9cc\xf8\x0f\x00\x00\x01\x01\x00\x05\x18\xd8N"
    b"\x00\x00\x00\x00IEND\xaeB`\x82"
)


async def test_admin_thumbnail_upload_read_delete(api, make_user):
    _, ah = await make_user("admin")
    _, sh = await make_user()
    slug = f"thumb-test-{uuid.uuid4().hex[:8]}"
    r = await api.post(
        "/api/v1/admin/content",
        json={"slug": slug, "type": "article", "title": {"en": "Made-up"}},
        headers=ah,
    )
    cid = r.json()["id"]
    assert r.json()["has_thumbnail"] is False

    r = await api.put(
        f"/api/v1/admin/content/{cid}/thumbnail",
        files={"file": ("x.png", PNG, "image/jpeg")},  # the claimed type is ignored
        headers=ah,
    )
    assert r.status_code == 200, r.text
    assert r.json() == {"content_id": cid, "mime": "image/png", "size": len(PNG)}
    r = await api.get(f"/api/v1/admin/content/{cid}/thumbnail", headers=ah)
    assert r.content == PNG and r.headers["content-type"] == "image/png"
    items = (await api.get("/api/v1/admin/content", headers=ah)).json()
    assert next(i for i in items if i["id"] == cid)["has_thumbnail"] is True

    bad = await api.put(
        f"/api/v1/admin/content/{cid}/thumbnail",
        files={"file": ("x.png", b"<svg>not a png</svg>", "image/png")},
        headers=ah,
    )
    assert bad.status_code == 415
    big = await api.put(
        f"/api/v1/admin/content/{cid}/thumbnail",
        files={"file": ("x.png", PNG + b"\0" * (1024 * 1024), "image/png")},
        headers=ah,
    )
    assert big.status_code == 413
    missing = await api.put(
        f"/api/v1/admin/content/{uuid.uuid4()}/thumbnail",
        files={"file": ("x.png", PNG, "image/png")},
        headers=ah,
    )
    assert missing.status_code == 404

    url = f"/api/v1/admin/content/{cid}/thumbnail"
    assert (await api.get(url, headers=sh)).status_code == 403  # students: never
    assert (await api.delete(url, headers=ah)).status_code == 204
    r = await api.get(f"/api/v1/admin/content/{cid}/thumbnail", headers=ah)
    assert r.status_code == 404


async def test_admin_appointment_counts(api, make_user):
    _, ah = await make_user("admin")
    c = (await api.get("/api/v1/admin/appointment-counts", headers=ah)).json()
    assert set(c) == {
        "pending", "confirmed", "completed", "rejected", "cancelled", "upcoming", "unpaid",
    }  # fmt: skip
    assert all(isinstance(v, int) and v >= 0 for v in c.values())


async def test_admin_overview_and_the_group_size_setting(api, make_user, make_result, monkeypatch):
    from app.core.config import get_settings

    uid, _ = await make_user("student")
    # The Karachi day, as the app saves it (not the laptop's or UTC's date).
    await make_result(uid, day=local_today(), level="low", score=20)
    _, ah = await make_user("admin")

    monkeypatch.setenv("ADMIN_MIN_GROUP_SIZE", "5")
    get_settings.cache_clear()
    o = (await api.get("/api/v1/admin/overview", headers=ah)).json()
    assert o["min_group_size"] == 5
    assert o["active_today"] is None or o["active_today"] >= 5
    assert o["students"] >= 1 and o["content_active"] >= 0

    monkeypatch.setenv("ADMIN_MIN_GROUP_SIZE", "1")  # dev demo (APP_ENV=test allows it)
    get_settings.cache_clear()
    o = (await api.get("/api/v1/admin/overview", headers=ah)).json()
    assert o["min_group_size"] == 1
    assert o["active_today"] >= 1 and o["checkins_week"] >= 1
    totals = (await api.get("/api/v1/admin/level-totals?days=14", headers=ah)).json()
    assert totals["low"] >= 1

    # The setting is per request: another connection without it is back to 5.
    _, sh = await make_user("student")
    assert (await api.get("/api/v1/admin/overview", headers=sh)).status_code == 403


async def test_content_views_are_counted_once_per_day(api, admin, make_user, monkeypatch):
    from app.core.config import get_settings

    monkeypatch.setenv("ADMIN_MIN_GROUP_SIZE", "1")
    get_settings.cache_clear()
    cid = await admin.fetchval(
        "insert into app.content_items (slug, type, title) values ($1, 'article', "
        '\'{"en": "View test"}\') returning id',
        f"view-test-{uuid.uuid4().hex[:8]}",
    )
    _, sh = await make_user("student")
    for _ in range(3):
        assert (await api.get(f"/api/v1/content/{cid}", headers=sh)).status_code == 200
    _, sh2 = await make_user("student")
    await api.get(f"/api/v1/content/{cid}", headers=sh2)
    _, ah = await make_user("admin")
    stats = (await api.get("/api/v1/admin/content-stats", headers=ah)).json()
    mine = next(s for s in stats if s["content_id"] == str(cid))
    assert mine["views"] == 2  # two students, the same day
    assert {"avg_before", "avg_after", "avg_improvement"} <= set(mine)
    await admin.execute("delete from app.content_items where id = $1", cid)
