"""M1 written answers on the REAL database (scripts/test_db.ps1). The text
model is a fake with a fixed p, so no model file is needed. Made-up text only."""

import pytest
from sqlalchemy import text

from app.core import db
from app.core.auth import Claims
from app.ml import text_model
from tests.db.conftest import needs_db

pytestmark = needs_db


@pytest.fixture
def model_p(monkeypatch):
    """Set the fake model's stress probability (None = model unavailable)."""
    state = {"p": 0.7}

    async def fake_score(_):
        p = state["p"]
        return None if p is None else (round(100 * p, 1), p, "fake_v1")

    monkeypatch.setattr(text_model, "diary_score", fake_score)
    return state


async def _start(api, h):
    c = (await api.post("/api/v1/checkins/today", headers=h)).json()
    return c["assessment_id"], [q["question_id"] for q in c["questions"]]


async def test_suggestion_is_shown_but_not_saved(api, make_user, model_p):
    _, h = await make_user()
    aid, qids = await _start(api, h)
    model_p["p"] = 0.7  # → 4 Often
    r = await api.post(
        f"/api/v1/checkins/{aid}/answers/{qids[0]}/suggest",
        json={"text": "Har waqt tension rehti hai"},
        headers=h,
    )
    assert r.status_code == 200, r.text
    assert r.json() == {
        "safety_flag": False, "suggested_option": 4, "model_version": "fake_v1",
        "limit_reached": False, "too_short": False,
    }  # fmt: skip
    today = (await api.post("/api/v1/checkins/today", headers=h)).json()
    assert today["answers"] == {}  # nothing saved until Confirm / Change


async def test_safety_words_flag_first_even_without_the_model(api, make_user, model_p):
    _, h = await make_user()
    aid, qids = await _start(api, h)
    model_p["p"] = None  # model unavailable
    r = await api.post(
        f"/api/v1/checkins/{aid}/answers/{qids[0]}/suggest",
        json={"text": "made-up: I want to end my life"},
        headers=h,
    )
    assert r.json() == {
        "safety_flag": True, "suggested_option": None, "model_version": None,
        "limit_reached": False, "too_short": False,
    }  # fmt: skip


async def test_score_uses_only_the_confirmed_option(api, make_user, model_p):
    uid, h = await make_user()
    aid, qids = await _start(api, h)
    model_p["p"] = 0.95  # suggests 5 Very Often
    # Q1: student CHANGES the suggestion to 1 Never; Q2: CONFIRMS 5; others tap 1.
    base = f"/api/v1/checkins/{aid}/answers"
    await api.put(f"{base}/{qids[0]}", json={"option": 1, "written_text": "kabhi kabhi thora sa"},
                  headers=h)  # fmt: skip
    await api.put(f"{base}/{qids[1]}", json={"option": 5, "written_text": "roz tension hoti hai"},
                  headers=h)  # fmt: skip
    for q in qids[2:]:
        await api.put(f"/api/v1/checkins/{aid}/answers/{q}", json={"option": 1}, headers=h)

    async with db.user_session(Claims(sub=uid)) as s:
        rows = (
            (
                await s.execute(
                    text(
                        "select question_id, answer_type, written_text, ai_suggested_option, "
                        "confirmed_option, changed_by_student from app.assessment_answers "
                        "where assessment_id = :a"
                    ),
                    {"a": aid},
                )
            )
            .mappings()
            .all()
        )
    by_q = {r["question_id"]: r for r in rows}
    assert (by_q[qids[0]]["answer_type"], by_q[qids[0]]["ai_suggested_option"],
            by_q[qids[0]]["confirmed_option"], by_q[qids[0]]["changed_by_student"]) == (
        "written", 5, 1, True)  # fmt: skip
    assert by_q[qids[0]]["written_text"] == "kabhi kabhi thora sa"
    assert (by_q[qids[1]]["confirmed_option"], by_q[qids[1]]["changed_by_student"]) == (5, False)
    assert by_q[qids[2]]["answer_type"] == "option" and by_q[qids[2]]["written_text"] is None

    # Resume shows the written words; the score counts only confirmed options:
    # items 0 + 4 + 8×0 = 4 → Q = 4 / 40 × 100 = 10 (the suggestion 5 of Q1 is ignored).
    today = (await api.post("/api/v1/checkins/today", headers=h)).json()
    assert today["written"][qids[1]] == "roz tension hoti hai"
    out = (await api.post(f"/api/v1/checkins/{aid}/submit", headers=h)).json()
    assert (out["raw"], out["q_score"]) == (4, 10)


async def test_model_missing_still_saves_the_chosen_option(api, make_user, model_p):
    uid, h = await make_user()
    aid, qids = await _start(api, h)
    model_p["p"] = None
    r = await api.put(f"/api/v1/checkins/{aid}/answers/{qids[0]}",
                      json={"option": 3, "written_text": "pata nahi"}, headers=h)  # fmt: skip
    assert r.status_code == 200
    async with db.user_session(Claims(sub=uid)) as s:
        row = (
            await s.execute(
                text("select ai_suggested_option, changed_by_student, confirmed_option "
                     "from app.assessment_answers where assessment_id = :a"),
                {"a": aid},
            )
        ).one()  # fmt: skip
    assert tuple(row) == (None, False, 3)


async def test_another_student_cannot_get_a_suggestion_on_my_checkin(api, make_user, model_p):
    _, a = await make_user()
    _, b = await make_user()
    aid, qids = await _start(api, a)
    r = await api.post(f"/api/v1/checkins/{aid}/answers/{qids[0]}/suggest",
                       json={"text": "x"}, headers=b)  # fmt: skip
    assert r.status_code == 404


async def test_twenty_suggestions_per_checkin_then_pick_an_option(api, make_user, model_p):
    _, h = await make_user()
    aid, qids = await _start(api, h)
    url = f"/api/v1/checkins/{aid}/answers/{qids[0]}/suggest"
    for _ in range(20):
        r = (await api.post(url, json={"text": "tension hai"}, headers=h)).json()
        assert (r["suggested_option"], r["limit_reached"]) == (4, False)
    r = (await api.post(url, json={"text": "tension hai"}, headers=h)).json()
    assert (r["suggested_option"], r["limit_reached"]) == (None, True)
    # The safety check still runs after the limit (rule 3).
    r = (await api.post(url, json={"text": "made-up: I want to end my life"}, headers=h)).json()
    assert (r["safety_flag"], r["limit_reached"]) == (True, True)
    # A limited check-in can still be answered by tapping an option.
    r = await api.put(f"/api/v1/checkins/{aid}/answers/{qids[0]}", json={"option": 3}, headers=h)
    assert r.status_code == 200


async def test_too_short_text_gets_no_suggestion(api, make_user, model_p):
    # DECISIONS 2026-12-12: fewer than 3 real words → the student picks.
    _, h = await make_user()
    aid, qids = await _start(api, h)
    model_p["p"] = 0.27
    r = (await api.post(f"/api/v1/checkins/{aid}/answers/{qids[0]}/suggest",
                        json={"text": "ok ok"}, headers=h)).json()  # fmt: skip
    assert (r["suggested_option"], r["too_short"]) == (None, True)
