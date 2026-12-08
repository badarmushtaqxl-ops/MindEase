from fastapi import APIRouter, Depends
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.deps import CurrentUser, db_session, require_role
from app.modules.profile import service
from app.modules.profile.schemas import Profile, ProfileIn

student = require_role("student")

# Student only: age and department belong to the student profile.
router = APIRouter(prefix="/api/v1/me/profile", tags=["profile"], dependencies=[Depends(student)])


@router.get("", response_model=Profile)
async def read(
    user: CurrentUser = Depends(student), session: AsyncSession = Depends(db_session)
) -> dict:
    return await service.get(session, user.id)


@router.patch("", response_model=Profile)
async def update(
    body: ProfileIn,
    user: CurrentUser = Depends(student),
    session: AsyncSession = Depends(db_session),
) -> dict:
    """Name (letters only), age (AGE_MIN-AGE_MAX) and department (one of the list)."""
    return await service.save(session, user.id, body)
