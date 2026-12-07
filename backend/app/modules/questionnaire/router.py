from uuid import UUID

from fastapi import APIRouter, Depends, Path, Query
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.deps import CurrentUser, db_session, require_role
from app.modules.questionnaire import service
from app.modules.questionnaire.schemas import (
    AnswerIn,
    AnswerSaved,
    CheckinToday,
    HistoryItem,
    QuestionnaireView,
    SubmitIn,
    SubmitOut,
    SuggestIn,
    SuggestOut,
    TodayStatus,
)

student = require_role("student")

# Role check at router level: every route here is student-only by default.
router = APIRouter(prefix="/api/v1/checkins", tags=["checkins"], dependencies=[Depends(student)])

QuestionId = Path(pattern=r"^Q[1-9][0-9]*$", max_length=8)


@router.get("/today", response_model=TodayStatus)
async def today_status(
    user: CurrentUser = Depends(student),
    session: AsyncSession = Depends(db_session),
) -> dict:
    """Read-only status of today's check-in (creates nothing)."""
    return await service.today_status(session, user)


@router.get("/history", response_model=list[HistoryItem])
async def history(
    limit: int = Query(default=30, ge=1, le=200),
    user: CurrentUser = Depends(student),
    session: AsyncSession = Depends(db_session),
) -> list[dict]:
    """My past check-ins: every finished attempt, newest first."""
    return await service.history(session, user, limit)


@router.get("/{assessment_id}/questionnaire", response_model=QuestionnaireView)
async def questionnaire(
    assessment_id: UUID,
    session: AsyncSession = Depends(db_session),
) -> dict:
    """The saved questionnaire result of a submitted check-in."""
    return await service.questionnaire_view(session, assessment_id)


@router.post("/today", response_model=CheckinToday)
async def start_today(
    user: CurrentUser = Depends(student),
    session: AsyncSession = Depends(db_session),
) -> dict:
    """Start today's check-in (10 questions picked from all 60) or resume it."""
    return await service.start_today(session, user)


@router.post("/today/again", response_model=CheckinToday)
async def start_again(
    user: CurrentUser = Depends(student),
    session: AsyncSession = Depends(db_session),
) -> dict:
    """ "Take it again": a new attempt with a NEW set of 10 from all 60. All
    attempts are kept; the latest finished one counts for the day."""
    return await service.start_again(session, user)


@router.put("/{assessment_id}/answers/{question_id}", response_model=AnswerSaved)
async def save_answer(
    body: AnswerIn,
    assessment_id: UUID,
    question_id: str = QuestionId,
    user: CurrentUser = Depends(student),
    session: AsyncSession = Depends(db_session),
) -> dict:
    return await service.save_answer(
        session,
        user,
        assessment_id,
        question_id,
        body.option,
        body.shown_language,
        body.written_text,
    )


@router.post("/{assessment_id}/answers/{question_id}/suggest", response_model=SuggestOut)
async def suggest(
    body: SuggestIn,
    assessment_id: UUID,
    question_id: str = QuestionId,
    session: AsyncSession = Depends(db_session),
) -> dict:
    """Written answer → safety check first, then a SUGGESTED option (not saved)."""
    return await service.suggest(session, assessment_id, question_id, body.text.strip())


@router.post("/{assessment_id}/submit", response_model=SubmitOut)
async def submit(
    assessment_id: UUID,
    body: SubmitIn | None = None,
    session: AsyncSession = Depends(db_session),
) -> dict:
    return await service.submit(session, assessment_id, body.self_rating if body else None)
