from fastapi import APIRouter, Depends, Response
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.deps import CurrentUser, current_user, db_session
from app.modules.account import service
from app.modules.account.schemas import Account, AccountIn, EventIn

# Every role (student, counselor, admin): their OWN account only.
router = APIRouter(prefix="/api/v1/me", tags=["account"])


@router.get("/account", response_model=Account)
async def read(
    user: CurrentUser = Depends(current_user), session: AsyncSession = Depends(db_session)
) -> dict:
    return await service.get(session, user.id)


@router.patch("/account", response_model=Account)
async def rename(
    body: AccountIn,
    user: CurrentUser = Depends(current_user),
    session: AsyncSession = Depends(db_session),
) -> dict:
    """Change my name (letters only, 2-50). Logged as "profile updated"."""
    return await service.rename(session, user.id, body.full_name)


@router.post("/events", status_code=204)
async def event(
    body: EventIn,
    _user: CurrentUser = Depends(current_user),
    session: AsyncSession = Depends(db_session),
) -> Response:
    """The app says "I am signing out (here / everywhere)" for the audit log."""
    await service.log_event(session, body.action)
    return Response(status_code=204)
