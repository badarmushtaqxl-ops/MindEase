from typing import Literal
from uuid import UUID

from fastapi import APIRouter, Depends, Query, Response
from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.deps import CurrentUser, db_session, require_role
from app.core.errors import AppError
from app.modules.community import service
from app.modules.community.schemas import (
    Me,
    ModerationResult,
    Post,
    PostDetail,
    PostIn,
    PostWrite,
    ReplyIn,
    ReplyWrite,
    ReportedItem,
    ReportIn,
    Support,
)

_member_role = require_role("student", "counselor")


async def member(
    user: CurrentUser = Depends(_member_role), session: AsyncSession = Depends(db_session)
) -> CurrentUser:
    """Students, and counselors only once verified (CLAUDE.md rule 11)."""
    if user.role == "counselor":
        verified = (await session.execute(text("select app.is_verified_counselor()"))).scalar()
        if not verified:
            raise AppError(
                403, "counselor_not_verified", "Your counselor account is not verified yet."
            )
    return user


student = require_role("student")
admin = require_role("admin")

router = APIRouter(prefix="/api/v1/community", tags=["community"], dependencies=[Depends(member)])


@router.get("/me", response_model=Me)
async def me(user: CurrentUser = Depends(member), session: AsyncSession = Depends(db_session)):
    """My anonymous name (shown on the compose screen)."""
    return {"alias": await service.my_alias(session, user)}


@router.get("/posts", response_model=list[Post])
async def feed(
    page: int = Query(default=1, ge=1, le=500),
    user: CurrentUser = Depends(member),
    session: AsyncSession = Depends(db_session),
) -> list[dict]:
    return await service.feed(session, user, page)


@router.get("/posts/mine", response_model=list[Post])
async def my_posts(
    user: CurrentUser = Depends(member), session: AsyncSession = Depends(db_session)
) -> list[dict]:
    return await service.my_posts(session, user)


@router.post("/posts", response_model=PostWrite, status_code=201)
async def create_post(
    body: PostIn, user: CurrentUser = Depends(student), session: AsyncSession = Depends(db_session)
) -> dict:
    """Safety keywords first: if show_help is true, show the help message before
    anything else; the post is held (not published)."""
    return await service.create_post(session, user, body.text)


@router.get("/posts/{post_id}", response_model=PostDetail)
async def post_detail(
    post_id: UUID, user: CurrentUser = Depends(member), session: AsyncSession = Depends(db_session)
) -> dict:
    return await service.post_detail(session, user, post_id)


@router.put("/posts/{post_id}", response_model=PostWrite)
async def edit_post(
    post_id: UUID,
    body: PostIn,
    user: CurrentUser = Depends(member),
    session: AsyncSession = Depends(db_session),
) -> dict:
    return await service.edit_post(session, user, post_id, body.text)


@router.delete("/posts/{post_id}", status_code=204)
async def delete_post(
    post_id: UUID, user: CurrentUser = Depends(member), session: AsyncSession = Depends(db_session)
) -> Response:
    await service.delete_post(session, user, post_id)
    return Response(status_code=204)


@router.put("/posts/{post_id}/reaction", response_model=Support)
async def support(
    post_id: UUID, user: CurrentUser = Depends(member), session: AsyncSession = Depends(db_session)
) -> dict:
    return await service.set_support(session, user, post_id, True)


@router.delete("/posts/{post_id}/reaction", response_model=Support)
async def unsupport(
    post_id: UUID, user: CurrentUser = Depends(member), session: AsyncSession = Depends(db_session)
) -> dict:
    return await service.set_support(session, user, post_id, False)


@router.post("/posts/{post_id}/report", status_code=204)
async def report_post(
    post_id: UUID,
    body: ReportIn,
    user: CurrentUser = Depends(member),
    session: AsyncSession = Depends(db_session),
) -> Response:
    """Hidden from every feed at once (under review) until the admin decides."""
    await service.report(session, user, body.reason, post_id=post_id)
    return Response(status_code=204)


@router.post("/posts/{post_id}/replies", response_model=ReplyWrite, status_code=201)
async def create_reply(
    post_id: UUID,
    body: ReplyIn,
    user: CurrentUser = Depends(member),
    session: AsyncSession = Depends(db_session),
) -> dict:
    return await service.create_reply(session, user, post_id, body.text)


@router.put("/replies/{reply_id}", response_model=ReplyWrite)
async def edit_reply(
    reply_id: UUID,
    body: ReplyIn,
    user: CurrentUser = Depends(member),
    session: AsyncSession = Depends(db_session),
) -> dict:
    return await service.edit_reply(session, user, reply_id, body.text)


@router.delete("/replies/{reply_id}", status_code=204)
async def delete_reply(
    reply_id: UUID, user: CurrentUser = Depends(member), session: AsyncSession = Depends(db_session)
) -> Response:
    await service.delete_reply(session, user, reply_id)
    return Response(status_code=204)


@router.post("/replies/{reply_id}/report", status_code=204)
async def report_reply(
    reply_id: UUID,
    body: ReportIn,
    user: CurrentUser = Depends(member),
    session: AsyncSession = Depends(db_session),
) -> Response:
    await service.report(session, user, body.reason, reply_id=reply_id)
    return Response(status_code=204)


# --- admin: the moderation queue (Umayya's M10 screen) --------------------------------

admin_router = APIRouter(
    prefix="/api/v1/admin/community", tags=["admin: community"], dependencies=[Depends(admin)]
)

Kind = Literal["posts", "replies"]
_KIND = {"posts": "post", "replies": "reply"}


@admin_router.get("/reports", response_model=list[ReportedItem])
async def list_reported(
    status: Literal["open", "closed"] = "open", session: AsyncSession = Depends(db_session)
) -> list[dict]:
    """Reported posts and replies with report counts and reasons. No author or
    reporter identity, ever."""
    return await service.list_reported(session, status)


@admin_router.post("/{kind}/{item_id}/hide", response_model=ModerationResult)
async def hide(kind: Kind, item_id: UUID, session: AsyncSession = Depends(db_session)) -> dict:
    return await service.moderate(session, _KIND[kind], item_id, "hide")


@admin_router.post("/{kind}/{item_id}/restore", response_model=ModerationResult)
async def restore(kind: Kind, item_id: UUID, session: AsyncSession = Depends(db_session)) -> dict:
    return await service.moderate(session, _KIND[kind], item_id, "restore")
