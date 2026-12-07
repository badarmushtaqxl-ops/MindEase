"""M5 on the REAL local database with RLS (scripts/test_db.ps1)."""

import uuid
from datetime import date

import pytest
from sqlalchemy import text
from sqlalchemy.exc import DBAPIError

from app.core import db
from app.core.auth import Claims
from app.modules.explain import service as explain_service
from app.scoring.shap_explain import explain
from tests.db.conftest import needs_db
from tests.test_shap_explain import AYESHA_H, AYESHA_Q, BASE

pytestmark = needs_db


async def _save(uid, make_result) -> uuid.UUID:
    rid = await make_result(uid)
    expl = explain(AYESHA_Q, 70, AYESHA_H, BASE, 50, diary_topics=["exams"])
    async with db.user_session(Claims(sub=uid)) as s:
        await explain_service.save_explanation(
            s,
            result_id=rid,
            student_id=uid,
            assessment_id=None,
            checkin_date=date(2026, 12, 1),
            explanation=expl,
            word_shap={"up": [{"word": "exam", "value": 1.0}], "down": []},
        )
    return rid


async def test_saved_explanation_is_read_back_exactly(api, make_user, make_result):
    uid, h = await make_user()
    rid = await _save(uid, make_result)
    r = await api.get(f"/api/v1/results/{rid}/explanation", headers=h)
    assert r.status_code == 200, r.text
    body = r.json()
    e = body["explanation"]
    assert (e["final_score"], e["level"], e["sum_phi"]) == (69.75, "high", 19.75)
    assert e["headline_i18n"]["ur"].startswith("آج کا ذہنی دباؤ")
    assert body["diary_words"]["words"] == [{"word": "exam", "effect": "raised", "value": 1.0}]


async def test_other_student_counselor_and_admin_cannot_read_it(api, make_user, make_result):
    uid, _ = await make_user()
    rid = await _save(uid, make_result)
    other_id, other = await make_user()
    assert (await api.get(f"/api/v1/results/{rid}/explanation", headers=other)).status_code == 404
    for role in ("counselor", "admin"):
        cid, ch = await make_user(role)
        assert (await api.get(f"/api/v1/results/{rid}/explanation", headers=ch)).status_code == 403
        async with db.user_session(Claims(sub=cid)) as s:
            n = (await s.execute(text("select count(*) from app.result_explanations"))).scalar()
            assert n == 0, f"{role} sees explanations"
    async with db.user_session(Claims(sub=other_id)) as s:
        n = (await s.execute(text("select count(*) from app.result_explanations"))).scalar()
        assert n == 0


async def test_no_update_and_no_saving_for_another_student(make_user, make_result):
    """Rule 19: never changed in place. And nobody saves for someone else."""
    uid, _ = await make_user()
    rid = await _save(uid, make_result)
    other_id, _ = await make_user()
    with pytest.raises(DBAPIError):
        async with db.user_session(Claims(sub=uid)) as s:
            await s.execute(
                text("update app.result_explanations set checkin_date = '2020-01-01' "
                     "where result_id = :r"),
                {"r": rid},
            )  # fmt: skip
    with pytest.raises(DBAPIError):
        async with db.user_session(Claims(sub=other_id)) as s:
            await explain_service.save_explanation(
                s, result_id=uuid.uuid4(), student_id=uid, assessment_id=None,
                checkin_date=date(2026, 12, 1), explanation={}, word_shap=None,
            )  # fmt: skip
