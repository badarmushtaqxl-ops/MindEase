"""M2 diary on the REAL local database with RLS (scripts/test_db.ps1).
The ML model is replaced by a fake so these tests do not need the model file.
Made-up diary text only."""

import uuid
from datetime import timedelta

import pytest
from sqlalchemy import text

from app.core import db
from app.core.auth import Claims
from app.ml import text_model
from app.modules.diary import service as diary
from app.modules.questionnaire.service import local_today
from tests.db.conftest import needs_db

pytestmark = needs_db


@pytest.fixture(autouse=True)
def fake_model(monkeypatch):
    calls = []

    async def fake_score(t):
        calls.append(t)
        return (70.0, 0.7, "fake_v1")

    monkeypatch.setattr(text_model, "diary_score", fake_score)
    monkeypatch.setattr(text_model, "get_model", lambda: None)
    return calls


async def test_diary_for_day_is_none_without_an_entry(make_user):
    uid, _ = await make_user()
    async with db.user_session(Claims(sub=uid)) as s:
        assert await diary.diary_for_day(s, uid, local_today()) is None


async def test_write_read_edit_delete_own_diary(api, make_user):
    uid, h = await make_user()
    r = await api.post(
        "/api/v1/diary",
        json={"text": "Kal exam hai aur neend nahi aayi", "language": "ur_latn"},
        headers=h,
    )
    assert r.status_code == 201, r.text
    e = r.json()
    assert (e["d_score"], e["model_version"], e["safety_flag"]) == (70.0, "fake_v1", False)
    assert "studies" in e["topics"] and "sleep" in e["topics"]

    # The contract function for M3 / M5.
    async with db.user_session(Claims(sub=uid)) as s:
        day = await diary.diary_for_day(s, uid, local_today())
    assert day == {"d_score": 70.0, "topics": e["topics"], "safety_flag": False}

    # One per day: a second POST is refused; editing works.
    assert (await api.post("/api/v1/diary", json={"text": "again"}, headers=h)).status_code == 409
    r = await api.put(f"/api/v1/diary/{e['id']}", json={"text": "Aaj acha din tha"}, headers=h)
    assert r.status_code == 200 and r.json()["text"] == "Aaj acha din tha"
    assert (await api.get("/api/v1/diary", headers=h)).json()["entry"]["id"] == e["id"]

    assert (await api.delete(f"/api/v1/diary/{e['id']}", headers=h)).status_code == 204
    assert (await api.get("/api/v1/diary", headers=h)).json()["entry"] is None


async def test_danger_words_flag_and_still_save_even_without_the_model(api, make_user, monkeypatch):
    async def model_down(_):
        return None

    monkeypatch.setattr(text_model, "diary_score", model_down)
    _, h = await make_user()
    r = await api.post("/api/v1/diary", json={"text": "I want to end my life"}, headers=h)
    assert r.status_code == 201
    e = r.json()
    assert e["safety_flag"] is True
    assert e["d_score"] is None  # missing, never invented


async def test_student_cannot_read_or_change_another_students_diary(api, make_user, admin):
    a_id, a = await make_user()
    b_id, b = await make_user()
    e = (await api.post("/api/v1/diary", json={"text": "made-up private diary"}, headers=a)).json()

    assert (
        await api.put(f"/api/v1/diary/{e['id']}", json={"text": "x"}, headers=b)
    ).status_code == 404
    assert (await api.delete(f"/api/v1/diary/{e['id']}", headers=b)).status_code == 404
    assert (await api.get("/api/v1/diary", headers=b)).json()["entry"] is None

    # RLS, the second wall: even a direct query by B sees nothing.
    async with db.user_session(Claims(sub=b_id)) as s:
        n = (await s.execute(text("select count(*) from app.journal_entries"))).scalar()
        assert n == 0
        assert await diary.diary_for_day(s, a_id, local_today()) is None
    # A's entry is untouched.
    still = await admin.fetchval(
        "select text from app.journal_entries where id = $1", uuid.UUID(e["id"])
    )
    assert still == "made-up private diary"


async def test_counselor_and_admin_see_no_diary_without_consent(api, make_user):
    a_id, a = await make_user()
    await api.post("/api/v1/diary", json={"text": "made-up diary"}, headers=a)
    for role in ("counselor", "admin"):
        uid, h = await make_user(role)
        assert (await api.get("/api/v1/diary", headers=h)).status_code == 403
        async with db.user_session(Claims(sub=uid)) as s:
            n = (await s.execute(text("select count(*) from app.journal_entries"))).scalar()
            assert n == 0, f"{role} sees diaries"


async def test_only_todays_diary_can_be_edited(api, make_user, admin):
    uid, h = await make_user()
    old_id = await admin.fetchval(
        "insert into app.journal_entries (student_id, checkin_date, text) "
        "values ($1, $2, 'old made-up entry') returning id",
        uid, local_today() - timedelta(days=1),
    )  # fmt: skip
    r = await api.put(f"/api/v1/diary/{old_id}", json={"text": "changed"}, headers=h)
    assert r.status_code == 409
    yesterday = (local_today() - timedelta(days=1)).isoformat()
    got = (await api.get(f"/api/v1/diary?date={yesterday}", headers=h)).json()
    assert got["entry"]["text"] == "old made-up entry"


async def test_too_short_diary_is_saved_without_d(api, make_user):
    # DECISIONS 2026-12-12: "ok" is saved, but D is left out of the score.
    _, h = await make_user()
    r = await api.post("/api/v1/diary", json={"text": "ok"}, headers=h)
    assert r.status_code == 201, r.text
    e = r.json()
    assert (e["d_score"], e["d_note"], e["model_version"]) == (None, "too_short", "fake_v1")


async def test_too_long_diary_has_a_clear_message(api, make_user):
    _, h = await make_user()
    r = await api.post("/api/v1/diary", json={"text": "a" * 5001}, headers=h)
    assert r.status_code == 422
    assert "at most 5000 characters" in r.json()["error"]["message"]
