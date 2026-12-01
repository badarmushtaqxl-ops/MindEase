"""M1 against a REAL local Postgres with our migrations, the seed and RLS on.

Run by scripts/test_db.ps1 (throwaway Docker container); fixtures in conftest.py.
"""

import uuid
from datetime import timedelta

import pytest

from app.core import db
from app.core.auth import Claims
from app.core.errors import AppError
from app.modules.questionnaire import service
from tests.db.conftest import needs_db

pytestmark = needs_db


async def _start(api, headers) -> dict:
    r = await api.post("/api/v1/checkins/today", headers=headers)
    assert r.status_code == 200, r.text
    return r.json()


async def _answer_all(api, headers, checkin, option) -> None:
    for q in checkin["questions"]:
        r = await api.put(
            f"/api/v1/checkins/{checkin['assessment_id']}/answers/{q['question_id']}",
            json={"option": option, "shown_language": "ur"},
            headers=headers,
        )
        assert r.status_code == 200, r.text


async def test_seed_is_loaded_and_readable_through_rls(make_user):
    uid, _ = await make_user()
    async with db.user_session(Claims(sub=uid)) as s:
        from sqlalchemy import text

        n = (await s.execute(text("select count(*) from app.question_bank where active"))).scalar()
        assert n == 60
        assert (await s.execute(text("select count(*) from app.answer_options"))).scalar() == 5


async def test_start_gives_10_questions_from_6_areas_in_3_languages(api, make_user):
    _, h = await make_user()
    c = await _start(api, h)
    assert c["status"] == "draft"
    assert len(c["questions"]) == 10
    assert [q["position"] for q in c["questions"]] == list(range(1, 11))
    assert {q["area"] for q in c["questions"]} == set("ABCDEF")
    for q in c["questions"]:
        assert q["text"]["en"].startswith(("How often", "Overall"))
        assert q["text"]["ur"] and q["text"]["ur_latn"]
    assert [o["label"]["en"] for o in c["answer_options"]] == [
        "Never", "Rarely", "Sometimes", "Often", "Very Often",
    ]  # fmt: skip
    assert c["answers"] == {}


async def test_resume_keeps_the_same_questions_and_answers(api, make_user):
    _, h = await make_user()
    first = await _start(api, h)
    q1 = first["questions"][0]["question_id"]
    r = await api.put(
        f"/api/v1/checkins/{first['assessment_id']}/answers/{q1}", json={"option": 4}, headers=h
    )
    assert r.json()["answered"] == 1
    again = await _start(api, h)
    assert again["assessment_id"] == first["assessment_id"]
    assert again["questions"] == first["questions"]
    assert again["answers"] == {q1: 4}


async def test_all_5s_give_100_and_result_is_saved(api, make_user):
    uid, h = await make_user()
    c = await _start(api, h)
    await _answer_all(api, h, c, 5)
    r = await api.post(f"/api/v1/checkins/{c['assessment_id']}/submit",
                       json={"self_rating": 8}, headers=h)  # fmt: skip
    assert r.status_code == 200, r.text
    out = r.json()
    assert out["status"] == "submitted"
    assert (out["raw"], out["q_score"]) == (40, 100)
    assert set(out["area_scores"].values()) == {100}

    # The contract function used by M3 / M5 reads back exactly what was saved.
    async with db.user_session(Claims(sub=uid)) as s:
        saved = await service.questionnaire_result(s, uuid.UUID(c["assessment_id"]))
    assert saved == {k: out[k] for k in ("q_score", "raw", "area_scores", "n_by_area")}
    assert sum(saved["n_by_area"].values()) == 10

    # One check-in per day; a submitted one is locked.
    assert (await api.post("/api/v1/checkins/today", headers=h)).status_code == 409
    q1 = c["questions"][0]["question_id"]
    r = await api.put(f"/api/v1/checkins/{c['assessment_id']}/answers/{q1}",
                      json={"option": 1}, headers=h)  # fmt: skip
    assert r.status_code == 409
    r = await api.post(f"/api/v1/checkins/{c['assessment_id']}/submit", headers=h)
    assert r.status_code == 409


async def test_all_1s_give_0(api, make_user):
    _, h = await make_user()
    c = await _start(api, h)
    await _answer_all(api, h, c, 1)
    out = (await api.post(f"/api/v1/checkins/{c['assessment_id']}/submit", headers=h)).json()
    assert (out["raw"], out["q_score"]) == (0, 0)


async def test_submit_needs_all_ten_answers(api, make_user):
    _, h = await make_user()
    c = await _start(api, h)
    q1 = c["questions"][0]["question_id"]
    await api.put(f"/api/v1/checkins/{c['assessment_id']}/answers/{q1}",
                  json={"option": 3}, headers=h)  # fmt: skip
    r = await api.post(f"/api/v1/checkins/{c['assessment_id']}/submit", headers=h)
    assert r.status_code == 400
    assert r.json()["error"]["code"] == "answers_missing"


async def test_answer_must_be_a_picked_question_and_1_to_5(api, make_user):
    _, h = await make_user()
    c = await _start(api, h)
    picked = {q["question_id"] for q in c["questions"]}
    other = next(f"Q{i}" for i in range(1, 61) if f"Q{i}" not in picked)
    base = f"/api/v1/checkins/{c['assessment_id']}/answers"
    r = await api.put(f"{base}/{other}", json={"option": 3}, headers=h)
    assert r.status_code == 404
    assert r.json()["error"]["code"] == "question_not_in_checkin"
    some = next(iter(picked))
    assert (await api.put(f"{base}/{some}", json={"option": 6}, headers=h)).status_code == 422
    assert (await api.put(f"{base}/{some}", json={"option": 0}, headers=h)).status_code == 422


async def test_student_cannot_read_or_change_another_students_checkin(api, make_user):
    a_id, a = await make_user()
    b_id, b = await make_user()
    ca = await _start(api, a)
    aid = ca["assessment_id"]
    q1 = ca["questions"][0]["question_id"]

    # B tries A's check-in through every route: always 404, nothing changes.
    r = await api.put(f"/api/v1/checkins/{aid}/answers/{q1}", json={"option": 5}, headers=b)
    assert r.status_code == 404
    assert r.json()["error"]["code"] == "checkin_not_found"
    assert (await api.post(f"/api/v1/checkins/{aid}/submit", headers=b)).status_code == 404

    await _answer_all(api, a, ca, 3)
    assert (await api.post(f"/api/v1/checkins/{aid}/submit", headers=a)).status_code == 200

    # Even code that asks the database directly (RLS, the second wall) sees nothing.
    async with db.user_session(Claims(sub=b_id)) as s:
        with pytest.raises(AppError) as err:
            await service.questionnaire_result(s, uuid.UUID(aid))
        assert err.value.status_code == 404
        from sqlalchemy import text

        for table in ("assessments", "assessment_questions", "assessment_answers"):
            n = (await s.execute(text(f"select count(*) from app.{table}"))).scalar()  # noqa: S608
            assert n == 0, f"B sees rows in {table}"

    # B's own check-in is separate and gets its own questions.
    cb = await _start(api, b)
    assert cb["assessment_id"] != aid


async def test_previous_checkin_gives_at_most_3_repeats(api, make_user, admin):
    uid, h = await make_user()
    yesterday = service.local_today() - timedelta(days=1)
    prev_id = await admin.fetchval(
        "insert into app.assessments (student_id, checkin_date) values ($1, $2) returning id",
        uid, yesterday,
    )  # fmt: skip
    previous = ["Q1", "Q2", "Q11", "Q12", "Q23", "Q24", "Q31", "Q41", "Q50", "Q51"]
    for pos, qid in enumerate(previous, start=1):
        area = await admin.fetchval("select area from app.question_bank where id = $1", qid)
        await admin.execute(
            "insert into app.assessment_questions "
            "(assessment_id, student_id, position, question_id, area) values ($1,$2,$3,$4,$5)",
            prev_id, uid, pos, qid, area,
        )  # fmt: skip
    c = await _start(api, h)
    today_ids = {q["question_id"] for q in c["questions"]}
    assert len(today_ids & set(previous)) <= 3


async def test_counselor_and_admin_cannot_use_checkins(api, make_user):
    for role in ("counselor", "admin"):
        _, h = await make_user(role)
        r = await api.post("/api/v1/checkins/today", headers=h)
        assert r.status_code == 403
        assert r.json()["error"]["code"] == "wrong_role"


async def test_today_status_and_saved_result_with_level(api, make_user):
    _, h = await make_user()
    _, other = await make_user()
    r = await api.get("/api/v1/checkins/today", headers=h)
    assert r.json()["status"] == "not_started"
    assert r.json()["assessment_id"] is None

    c = await _start(api, h)
    aid = c["assessment_id"]
    q1 = c["questions"][0]["question_id"]
    await api.put(f"/api/v1/checkins/{aid}/answers/{q1}", json={"option": 2}, headers=h)
    st = (await api.get("/api/v1/checkins/today", headers=h)).json()
    assert (st["status"], st["assessment_id"], st["answered"]) == ("draft", aid, 1)

    # Not submitted yet → no result.
    r = await api.get(f"/api/v1/checkins/{aid}/questionnaire", headers=h)
    assert r.status_code == 409

    await _answer_all(api, h, c, 4)  # every item 3 → Q 75 → high
    sub = (await api.post(f"/api/v1/checkins/{aid}/submit", headers=h)).json()
    assert (sub["q_score"], sub["level"]) == (75, "high")

    st = (await api.get("/api/v1/checkins/today", headers=h)).json()
    assert (st["status"], st["answered"]) == ("submitted", 10)
    view = (await api.get(f"/api/v1/checkins/{aid}/questionnaire", headers=h)).json()
    assert (view["q_score"], view["raw"], view["level"]) == (75, 30, "high")

    # Another student: 404, and their own status is untouched.
    r = await api.get(f"/api/v1/checkins/{aid}/questionnaire", headers=other)
    assert r.status_code == 404
    assert (await api.get("/api/v1/checkins/today", headers=other)).json()["status"] == (
        "not_started"
    )


async def _submit(api, h, c, option=3) -> dict:
    await _answer_all(api, h, c, option)
    r = await api.post(f"/api/v1/checkins/{c['assessment_id']}/submit", headers=h)
    assert r.status_code == 200, r.text
    return r.json()


async def test_take_it_again_new_set_all_saved_latest_counts(api, make_user):
    uid, h = await make_user()
    first = await _start(api, h)
    assert first["attempt"] == 1
    await _submit(api, h, first, 1)  # Q = 0

    # Plain start after finishing: still "already checked in".
    r = await api.post("/api/v1/checkins/today", headers=h)
    assert (r.status_code, r.json()["error"]["code"]) == (409, "already_checked_in")

    second = (await api.post("/api/v1/checkins/today/again", headers=h)).json()
    assert second["attempt"] == 2 and second["assessment_id"] != first["assessment_id"]
    assert len(second["questions"]) == 10
    assert {q["area"] for q in second["questions"]} == set("ABCDEF")
    ids1 = {q["question_id"] for q in first["questions"]}
    ids2 = {q["question_id"] for q in second["questions"]}
    assert len(ids1 & ids2) <= 3

    # "Again" while an attempt is open resumes it, never a second draft.
    again = (await api.post("/api/v1/checkins/today/again", headers=h)).json()
    assert again["assessment_id"] == second["assessment_id"]
    status = (await api.get("/api/v1/checkins/today", headers=h)).json()
    assert (status["status"], status["attempt"], status["submitted_today"]) == ("draft", 2, 1)
    assert status["day_result_id"] == first["assessment_id"]  # until #2 is finished

    await _submit(api, h, second, 5)  # Q = 100
    status = (await api.get("/api/v1/checkins/today", headers=h)).json()
    assert (status["status"], status["submitted_today"]) == ("submitted", 2)
    assert status["day_result_id"] == second["assessment_id"]

    hist = (await api.get("/api/v1/checkins/history", headers=h)).json()
    assert [(x["attempt"], x["q_score"], x["counts_for_day"]) for x in hist] == [
        (2, 100.0, True),
        (1, 0.0, False),
    ]
    async with db.user_session(Claims(sub=uid)) as s:
        latest = await service.latest_for_day(s, uid, service.local_today())
        assert str(latest) == second["assessment_id"]
        from sqlalchemy import text

        n = (await s.execute(text("select count(*) from app.daily_checkins"))).scalar()
        assert n == 1


async def test_history_is_only_mine(api, make_user):
    _, h1 = await make_user()
    _, h2 = await make_user()
    await _submit(api, h1, await _start(api, h1))
    assert (await api.get("/api/v1/checkins/history", headers=h2)).json() == []
    assert len((await api.get("/api/v1/checkins/history", headers=h1)).json()) == 1
