from datetime import date

from fastapi import APIRouter, Depends, Query
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.deps import CurrentUser, db_session, require_role
from app.core.errors import AppError
from app.modules.habits import service
from app.modules.habits.schemas import HabitDay, HabitsIn

student = require_role("student")

# Student only. A counselor reads habits only with consent (counselor module).
router = APIRouter(prefix="/api/v1/habits", tags=["habits"], dependencies=[Depends(student)])


@router.get("", response_model=list[HabitDay])
async def recent(
    days: int = Query(default=7, ge=1, le=60),
    user: CurrentUser = Depends(student),
    session: AsyncSession = Depends(db_session),
) -> list[dict]:
    return await service.recent(session, user.id, days)


@router.put("/{log_date}", response_model=HabitDay)
async def save(
    log_date: date,
    body: HabitsIn,
    user: CurrentUser = Depends(student),
    session: AsyncSession = Depends(db_session),
) -> dict:
    """Save or edit one day's habits (today and the 6 days before)."""
    return await service.save(session, user, log_date, body)


@router.get("/{log_date}", response_model=HabitDay)
async def get_day(
    log_date: date,
    user: CurrentUser = Depends(student),
    session: AsyncSession = Depends(db_session),
) -> dict:
    day = await service.get(session, user.id, log_date)
    if day is None:
        raise AppError(404, "habits_not_found", "No habits saved for this day.")
    return day
