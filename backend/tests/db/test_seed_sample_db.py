"""scripts/seed_sample_students.py on the REAL local database
(scripts/test_db.ps1): every insert fits the real tables, a second run adds
nothing, --remove deletes everything. Made-up data only."""

import sys
import uuid
from pathlib import Path

import pytest

from tests.db.conftest import needs_db

pytestmark = needs_db

sys.path.insert(0, str(Path(__file__).resolve().parents[3] / "scripts"))
import seed_sample_students as sample  # noqa: E402

TABLES = (
    "assessments",
    "assessment_questions",
    "assessment_answers",
    "analysis_results",
    "result_explanations",
    "journal_entries",
    "habit_logs",
    "content_views",
    "content_favourites",
    "activity_ratings",
    "appointments",
    "consents",
    "account_events",
)


@pytest.fixture(autouse=True)
def fake_model(monkeypatch):
    from app.ml import text_model

    async def score(text):
        return (60.0 if "exam" in text.lower() else 35.0, 0.5, "fake_v1")

    async def words(_text):
        return [("exam", 0.4), ("calm", -0.2)]

    monkeypatch.setattr(text_model, "diary_score", score)
    monkeypatch.setattr(text_model, "diary_words", words)


async def counts(admin) -> dict[str, int]:
    return {t: await admin.fetchval(f"select count(*) from app.{t}") for t in TABLES}  # noqa: S608


async def test_seed_twice_then_remove(admin):
    for email in sample.COUNSELORS:
        uid = uuid.uuid4()
        await admin.execute(
            "insert into auth.users (id, email, raw_user_meta_data) values ($1, $2, "
            "jsonb_build_object('account_type', 'counselor', 'full_name', 'Test Counselor'))",
            uid,
            email,
        )
        await admin.execute(
            "update app.counselor_profiles set verified = true where user_id = $1", uid
        )
    before = await counts(admin)

    students, added = await sample.seed(admin, "Sample-pass-1!")
    assert students == 6 and added > 40
    once = await counts(admin)
    users = await admin.fetch(
        "select u.email, u.role, u.age, u.department, a.encrypted_password like '$2%' as hashed "
        "from app.users u join auth.users a on a.id = u.id "
        "where a.raw_app_meta_data ->> 'mindease_sample' = 'true'"
    )
    assert len(users) == 6
    assert all(u["role"] == "student" and 20 <= u["age"] <= 24 and u["hashed"] for u in users)
    # rule 19: each question's area is the bank's area; 10 per attempt
    bad = await admin.fetchval(
        "select count(*) from app.assessment_questions q join app.question_bank b "
        "on b.id = q.question_id where q.area <> b.area"
    )
    assert bad == 0
    assert once["assessment_questions"] - before["assessment_questions"] == 10 * added
    assert once["analysis_results"] - before["analysis_results"] == added
    assert once["result_explanations"] - before["result_explanations"] == added
    assert once["appointments"] - before["appointments"] == 4
    assert once["consents"] - before["consents"] == 2
    signups = await admin.fetchval(
        "select count(*) from app.account_events e join auth.users a on a.id = e.user_id "
        "where a.raw_app_meta_data ->> 'mindease_sample' = 'true' and e.action = 'sign_up'"
    )
    assert signups == 6

    students, added = await sample.seed(admin, "Sample-pass-1!")  # again
    assert (students, added) == (6, 0)
    assert await counts(admin) == once

    assert await sample.remove(admin) == 6
    after = await counts(admin)
    for t in TABLES:
        if t != "account_events":  # the counselors' own sign-up lines stay
            assert after[t] == before[t], t
