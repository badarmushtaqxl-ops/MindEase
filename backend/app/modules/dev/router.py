"""DEV ONLY tools for testing on the emulator before Supabase is ready.

Mounted only when dev_tools_enabled() is true: APP_ENV=dev AND a
DEV_ADMIN_DATABASE_URL on localhost (the throwaway dev database from
scripts/dev_db.ps1). It never exists on Supabase or in production, and the
normal schema has no delete rights for students — this uses its own local
admin connection.
"""

import uuid
from datetime import date
from urllib.parse import urlparse

from fastapi import APIRouter, Depends
from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession, create_async_engine
from sqlalchemy.pool import NullPool

from app.core.config import Settings, get_settings
from app.core.deps import CurrentUser, db_session, require_role
from app.core.errors import AppError
from app.modules.diary import service as diary_service
from app.modules.explain import service as explain_service
from app.modules.questionnaire import service as questionnaire_service
from app.modules.questionnaire.service import local_today
from app.scoring.shap_explain import explain

student = require_role("student")


def dev_tools_enabled(settings: Settings) -> bool:
    if settings.app_env != "dev" or not settings.dev_admin_database_url:
        return False
    host = urlparse(settings.dev_admin_database_url.replace("+asyncpg", "")).hostname
    return host in ("localhost", "127.0.0.1")


router = APIRouter(prefix="/api/v1/dev", tags=["dev"], dependencies=[Depends(student)])


async def _delete_checkin(url: str, student_id, day: date) -> dict:
    engine = create_async_engine(url, poolclass=NullPool)
    params = {"sid": student_id, "d": day}
    try:
        async with engine.begin() as conn:
            checkins = await conn.execute(
                text("delete from app.assessments where student_id = :sid and checkin_date = :d"),
                params,
            )
            await conn.execute(
                text(
                    "delete from app.result_explanations "
                    "where student_id = :sid and checkin_date = :d"
                ),
                params,
            )
            diaries = await conn.execute(
                text(
                    "delete from app.journal_entries where student_id = :sid and checkin_date = :d"
                ),
                params,
            )
            return {"deleted": checkins.rowcount, "diary_deleted": diaries.rowcount}
    finally:
        await engine.dispose()


@router.post("/reset-today")
async def reset_today(user: CurrentUser = Depends(student)) -> dict:
    """Delete the CALLER's check-in and diary for today (answers go with it)."""
    return await _delete_checkin(get_settings().dev_admin_database_url, user.id, local_today())


# --------------------------------------------------------------------------
# STUB until Umayya's M3 (combine + analysis_results + POST /checkins/{id}/result)
# is merged: build a preview result from the REAL Q and D so the explanation
# can be tried on the emulator. Habits are left MISSING (not invented); the
# weights are re-balanced like MASTER-PLAN §11.4. Delete this when M3 lands.
# --------------------------------------------------------------------------
_BASE_WEIGHTS = {"q": 0.5, "d": 0.3, "h": 0.2}  # §11.4 starting values (M3 owns them)


def _rebalanced(present: set[str]) -> dict[str, float]:
    total = sum(w for k, w in _BASE_WEIGHTS.items() if k in present)
    return {k: (w / total if k in present else 0.0) for k, w in _BASE_WEIGHTS.items()}


@router.post("/checkins/{assessment_id}/result-preview")
async def result_preview(
    assessment_id: uuid.UUID,
    user: CurrentUser = Depends(student),
    session: AsyncSession = Depends(db_session),
) -> dict:
    day = (
        await session.execute(
            text("select checkin_date from app.assessments where id = :id"), {"id": assessment_id}
        )
    ).scalar_one_or_none()
    if day is None:
        raise AppError(404, "checkin_not_found", "Check-in not found.")
    q_part = await questionnaire_service.questionnaire_result(session, assessment_id)
    diary = await diary_service.diary_for_day(session, user.id, day)
    entry = await diary_service.for_day(session, user.id, day) if diary else None
    d = diary["d_score"] if diary else None
    weights = _rebalanced({"q"} | ({"d"} if d is not None else set()))
    expl = explain(q_part, d, None, weights, 50.0, diary_topics=(diary or {}).get("topics"))
    result_id = uuid.uuid4()
    await explain_service.save_explanation(
        session,
        result_id=result_id,
        student_id=user.id,
        assessment_id=assessment_id,
        checkin_date=day,
        explanation=expl,
        word_shap=(entry or {}).get("word_shap"),
    )
    return {
        "result_id": str(result_id),
        "final_score": expl["final_score"],
        "level": expl["level"],
        "weights_used": weights,
        "stub": "dev preview until M3 is merged (habits missing)",
    }
