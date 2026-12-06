from uuid import UUID

from fastapi import APIRouter, Depends, Query
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.deps import CurrentUser, db_session, require_role
from app.core.errors import AppError
from app.modules.results import service
from app.modules.results.schemas import CombinedResult, Trends

student = require_role("student")

# Student only. Counselors read results through /api/v1/counselor (consent);
# the admin never sees one student's result (rule 14).
router = APIRouter(prefix="/api/v1", tags=["results"], dependencies=[Depends(student)])


@router.post("/checkins/{assessment_id}/result", response_model=CombinedResult)
async def create_result(
    assessment_id: UUID,
    user: CurrentUser = Depends(student),
    session: AsyncSession = Depends(db_session),
) -> dict:
    """The combined result of a SUBMITTED check-in: Q + D + H → S → level, with
    the SHAP explanation, saved in one transaction. Calling it again returns
    the saved result unchanged. 409 if the check-in is not submitted."""
    return await service.create_result(session, user, assessment_id)


@router.get("/results/{result_id}", response_model=CombinedResult)
async def get_result(result_id: UUID, session: AsyncSession = Depends(db_session)) -> dict:
    return await service.get_result(session, result_id)


@router.get("/trends", response_model=Trends)
async def trends(
    days: int = Query(default=7),
    user: CurrentUser = Depends(student),
    session: AsyncSession = Depends(db_session),
) -> dict:
    """7-day or 30-day stress trend (M4 chart)."""
    if days not in (7, 30):
        raise AppError(422, "trend_days", "Choose 7 or 30 days.")
    return await service.trends(session, user.id, days)
