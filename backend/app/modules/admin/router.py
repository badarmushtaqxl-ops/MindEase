from typing import Literal
from uuid import UUID

from fastapi import APIRouter, Depends, File, Query, Response, UploadFile
from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import get_settings
from app.core.deps import CurrentUser, db_session, require_role
from app.core.errors import AppError
from app.modules.admin import service
from app.modules.admin.schemas import (
    Account,
    ActiveStudents,
    ActivityItem,
    AdminAppointment,
    AdminUser,
    AppointmentCounts,
    AuditPage,
    ContentStat,
    Counts,
    DayCount,
    LevelTotals,
    Overview,
    Sent,
    UserEdit,
    UserPage,
)
from app.modules.community import service as community_service
from app.modules.community.schemas import ModerationResult, ReportedItem
from app.modules.content import service as content_service
from app.modules.content.schemas import ContentItem, ContentWrite, Thumbnail

admin = require_role("admin")


async def min_group_size(session: AsyncSession = Depends(db_session)) -> None:
    """The smallest group the count functions show (ADMIN_MIN_GROUP_SIZE, 5;
    below 5 only in dev). Set for this request's transaction only."""
    await session.execute(
        text("select set_config('app.min_group_size', :n, true)"),
        {"n": str(get_settings().admin_min_group_size)},
    )


# Admin only. Counts and management — never a diary, a chat, a counselor note
# or one student's stress result (rule 14).
router = APIRouter(
    prefix="/api/v1/admin",
    tags=["admin"],
    dependencies=[Depends(admin), Depends(min_group_size)],
)

PERIODS = (3, 7, 14, 30, 90)


def period(days: int = Query(default=7, description="3, 7, 14, 30 or 90")) -> int:
    if days not in PERIODS:
        raise AppError(422, "period_days", "Choose 3, 7, 14, 30 or 90 days.")
    return days


@router.get("/overview", response_model=Overview)
async def overview(session: AsyncSession = Depends(db_session)) -> dict:
    """Dashboard cards: this week and the week before (for the trend arrows)."""
    return await service.overview(session)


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


@router.get("/appointment-counts", response_model=AppointmentCounts)
async def appointment_counts(session: AsyncSession = Depends(db_session)) -> dict:
    return await service.appointment_counts(session)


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


# ---------------------------------------------------------------- users & roles
@router.get("/users", response_model=UserPage)
async def users(
    q: str | None = Query(default=None, max_length=60, description="name or email"),
    role: Literal["student", "counselor", "admin"] | None = None,
    status: Literal["active", "suspended"] | None = None,
    pending: bool = Query(default=False, description="counselors waiting for approval"),
    sort: Literal["joined", "name", "last_login"] = "joined",
    limit: int = Query(default=25, ge=1, le=200),
    offset: int = Query(default=0, ge=0),
    session: AsyncSession = Depends(db_session),
) -> dict:
    """Name, email, role, status, last login, joined. Never wellbeing data."""
    return await service.users(
        session,
        q=q,
        role=role,
        status=status,
        pending=pending,
        sort=sort,
        limit=limit,
        offset=offset,
    )


@router.get("/users/{user_id}", response_model=AdminUser)
async def one_user(user_id: UUID, session: AsyncSession = Depends(db_session)) -> dict:
    return await service.user(session, user_id)


@router.patch("/users/{user_id}", response_model=AdminUser)
async def edit_user(
    user_id: UUID, body: UserEdit, session: AsyncSession = Depends(db_session)
) -> dict:
    """Name, and role student <-> counselor only while the account has no
    check-ins or appointments. Never makes an admin."""
    return await service.update_user(session, user_id, body.full_name, body.role)


@router.post("/users/{user_id}/reset-password", response_model=Sent)
async def reset_password(user_id: UUID, session: AsyncSession = Depends(db_session)) -> dict:
    """Sends Supabase's normal "Reset your MindEase password" email."""
    await service.send_reset(session, user_id)
    return {"sent": True}


@router.post("/users/{user_id}/disable", response_model=AdminUser)
async def disable(
    user_id: UUID, me: CurrentUser = Depends(admin), session: AsyncSession = Depends(db_session)
) -> dict:
    """Cannot log in any more (Supabase ban + sessions ended). Undo with enable."""
    await service.set_status(session, me, user_id, "suspended")
    return await service.user(session, user_id)


@router.post("/users/{user_id}/enable", response_model=AdminUser)
async def enable(
    user_id: UUID, me: CurrentUser = Depends(admin), session: AsyncSession = Depends(db_session)
) -> dict:
    await service.set_status(session, me, user_id, "active")
    return await service.user(session, user_id)


@router.post("/users/{user_id}/approve", response_model=AdminUser)
async def approve_user(user_id: UUID, session: AsyncSession = Depends(db_session)) -> dict:
    await service.verify_counselor(session, user_id, True)
    return await service.user(session, user_id)


@router.post("/users/{user_id}/reject", response_model=AdminUser)
async def reject_user(user_id: UUID, session: AsyncSession = Depends(db_session)) -> dict:
    """Reject a waiting counselor = disable the account (can be enabled again)."""
    return await service.reject_counselor(session, user_id)


# ---------------------------------------------------------------- audit log
AUDIT_DAYS = (7, 30, 90)


@router.get("/audit", response_model=AuditPage)
async def audit(
    action: str | None = Query(default=None, max_length=40, pattern="^[a-z_]+$"),
    q: str | None = Query(default=None, max_length=60, description="name or email"),
    days: int = Query(default=30, description="7, 30 or 90"),
    limit: int = Query(default=25, ge=1, le=500),
    offset: int = Query(default=0, ge=0),
    session: AsyncSession = Depends(db_session),
) -> dict:
    """Every account action: who, what, when (plus the admin's content
    actions). No results, answers, diaries, chats, notes or IP addresses."""
    if days not in AUDIT_DAYS:
        raise AppError(422, "period_days", "Choose 7, 30 or 90 days.")
    return await service.audit(session, action=action, q=q, days=days, limit=limit, offset=offset)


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


@router.put("/content/{content_id}/thumbnail", response_model=Thumbnail)
async def upload_thumbnail(
    content_id: UUID,
    file: UploadFile = File(description="PNG, JPEG or WebP, at most 1 MB"),
    session: AsyncSession = Depends(db_session),
) -> dict:
    # Read one byte more than allowed, so a too-big file is refused without
    # keeping all of it in memory.
    data = await file.read(content_service.THUMBNAIL_MAX_BYTES + 1)
    result = await content_service.set_thumbnail(session, content_id, data)
    await service.log(session, "content_thumbnail_set", "content", "content", content_id)
    return result


@router.get("/content/{content_id}/thumbnail")
async def thumbnail(content_id: UUID, session: AsyncSession = Depends(db_session)) -> Response:
    mime, data = await content_service.get_thumbnail(session, content_id)
    return Response(
        content=data,
        media_type=mime,
        headers={"X-Content-Type-Options": "nosniff", "Cache-Control": "private, max-age=60"},
    )


@router.delete("/content/{content_id}/thumbnail", status_code=204)
async def delete_thumbnail(
    content_id: UUID, session: AsyncSession = Depends(db_session)
) -> Response:
    await content_service.delete_thumbnail(session, content_id)
    await service.log(session, "content_thumbnail_removed", "content", "content", content_id)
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
