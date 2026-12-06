from typing import Literal
from uuid import UUID

from fastapi import APIRouter, Depends, Query, Response
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.deps import CurrentUser, db_session, require_role
from app.core.errors import AppError
from app.modules.admin import service
from app.modules.admin.schemas import (
    Account,
    ActiveStudents,
    ActivityItem,
    AdminAppointment,
    ContentStat,
    Counts,
    DayCount,
    LevelTotals,
)
from app.modules.community import service as community_service
from app.modules.community.schemas import ModerationResult, ReportedItem
from app.modules.content import service as content_service
from app.modules.content.schemas import ContentItem, ContentWrite

admin = require_role("admin")

# Admin only. Counts and management — never a diary, a chat, a counselor note
# or one student's stress result (rule 14).
router = APIRouter(prefix="/api/v1/admin", tags=["admin"], dependencies=[Depends(admin)])


def period(days: int = Query(default=7, description="7, 30 or 90")) -> int:
    if days not in (7, 30, 90):
        raise AppError(422, "period_days", "Choose 7, 30 or 90 days.")
    return days


@router.get("/counts", response_model=Counts)
async def counts(session: AsyncSession = Depends(db_session)) -> dict:
    return await service.counts(session)


@router.get("/level-totals", response_model=LevelTotals)
async def level_totals(
    days: int = Depends(period), session: AsyncSession = Depends(db_session)
) -> dict:
    """Low / Moderate / High: each student's latest result in the period."""
    return await service.level_totals(session, days)


@router.get("/active-students", response_model=ActiveStudents)
async def active_students(
    days: int = Depends(period), session: AsyncSession = Depends(db_session)
) -> dict:
    return await service.active_students(session, days)


@router.get("/active-by-day", response_model=list[DayCount])
async def active_by_day(
    days: int = Depends(period), session: AsyncSession = Depends(db_session)
) -> list[dict]:
    return await service.active_by_day(session, days)


@router.get("/content-stats", response_model=list[ContentStat])
async def content_stats(session: AsyncSession = Depends(db_session)) -> list[dict]:
    return await service.content_stats(session)


@router.get("/appointments", response_model=list[AdminAppointment])
async def appointments(session: AsyncSession = Depends(db_session)) -> list[dict]:
    return await service.appointments_panel(session)


# ---------------------------------------------------------------- accounts
@router.get("/accounts", response_model=list[Account])
async def accounts(
    role: Literal["student", "counselor", "admin"] | None = None,
    status: Literal["active", "suspended", "deleted"] | None = None,
    q: str | None = Query(default=None, max_length=60),
    session: AsyncSession = Depends(db_session),
) -> list[dict]:
    return await service.accounts(session, role, status, q)


@router.post("/accounts/{user_id}/approve", response_model=Account)
async def approve(user_id: UUID, session: AsyncSession = Depends(db_session)) -> dict:
    """Verify a counselor (they can then use the portal and be booked)."""
    return await service.verify_counselor(session, user_id, True)


@router.post("/accounts/{user_id}/unapprove", response_model=Account)
async def unapprove(user_id: UUID, session: AsyncSession = Depends(db_session)) -> dict:
    return await service.verify_counselor(session, user_id, False)


@router.post("/accounts/{user_id}/deactivate", response_model=Account)
async def deactivate(
    user_id: UUID, me: CurrentUser = Depends(admin), session: AsyncSession = Depends(db_session)
) -> dict:
    return await service.set_status(session, me, user_id, "suspended")


@router.post("/accounts/{user_id}/reactivate", response_model=Account)
async def reactivate(
    user_id: UUID, me: CurrentUser = Depends(admin), session: AsyncSession = Depends(db_session)
) -> dict:
    return await service.set_status(session, me, user_id, "active")


# ---------------------------------------------------------------- content (M6 data)
@router.get("/content", response_model=list[ContentItem])
async def all_content(
    me: CurrentUser = Depends(admin), session: AsyncSession = Depends(db_session)
) -> list[dict]:
    return await content_service.list_items(session, me, include_inactive=True)


@router.post("/content", response_model=ContentItem, status_code=201)
async def create_content(
    body: ContentWrite,
    me: CurrentUser = Depends(admin),
    session: AsyncSession = Depends(db_session),
) -> dict:
    item = await content_service.admin_create(session, me, body)
    await service.log(session, "content_created", "content", "content", item["id"])
    return item


@router.put("/content/{content_id}", response_model=ContentItem)
async def update_content(
    content_id: UUID,
    body: ContentWrite,
    me: CurrentUser = Depends(admin),
    session: AsyncSession = Depends(db_session),
) -> dict:
    item = await content_service.admin_update(session, me, content_id, body)
    await service.log(session, "content_updated", "content", "content", content_id)
    return item


@router.delete("/content/{content_id}", status_code=204)
async def deactivate_content(
    content_id: UUID, session: AsyncSession = Depends(db_session)
) -> Response:
    """Soft delete (ratings and favourites keep their item)."""
    await content_service.admin_deactivate(session, content_id)
    await service.log(session, "content_deactivated", "content", "content", content_id)
    return Response(status_code=204)


# ---------------------------------------------------------------- reports + log
@router.get("/reports", response_model=list[ReportedItem])
async def reports(
    status: Literal["open", "closed"] = "open", session: AsyncSession = Depends(db_session)
) -> list[dict]:
    """Reported community posts and replies (M11 is hidden for now; the list
    is then simply empty). No author or reporter identity."""
    return await community_service.list_reported(session, status)


@router.post("/reports/{kind}/{item_id}/{action}", response_model=ModerationResult)
async def moderate(
    kind: Literal["post", "reply"],
    item_id: UUID,
    action: Literal["hide", "restore"],
    session: AsyncSession = Depends(db_session),
) -> dict:
    result = await community_service.moderate(session, kind, item_id, action)
    await service.log(session, f"report_{action}", "moderation", kind, item_id)
    return result


@router.get("/activity-log", response_model=list[ActivityItem])
async def activity_log(
    limit: int = Query(default=50, ge=1, le=200), session: AsyncSession = Depends(db_session)
) -> list[dict]:
    return await service.activity_log(session, limit)
