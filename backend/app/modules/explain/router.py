from datetime import date, datetime
from uuid import UUID

from fastapi import APIRouter, Depends
from pydantic import BaseModel
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.deps import db_session, require_role
from app.modules.explain import service

student = require_role("student")

# Student-only for now; a counselor reads through the counselor module with
# consent (M9). The admin never sees explanations (rule 14).
router = APIRouter(prefix="/api/v1/results", tags=["results"], dependencies=[Depends(student)])


class ExplanationOut(BaseModel):
    result_id: UUID
    checkin_date: date
    scoring_version: str
    created_at: datetime
    explanation: dict
    diary_words: dict


@router.get("/{result_id}/explanation", response_model=ExplanationOut)
async def get_explanation(result_id: UUID, session: AsyncSession = Depends(db_session)) -> dict:
    """ "Why this result?" and "Why this diary score?" in EN / UR / Roman Urdu."""
    return await service.get_explanation(session, result_id)
