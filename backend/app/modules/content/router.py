from uuid import UUID

from fastapi import APIRouter, Depends, Query, Response
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.deps import CurrentUser, db_session, require_role
from app.modules.content import service
from app.modules.content.schemas import (
    ContentItem,
    ContentType,
    LevelName,
    RatingIn,
    RatingOut,
    Suggestions,
)

student = require_role("student")

# Student only (the admin manages content through /api/v1/admin/content).
router = APIRouter(prefix="/api/v1/content", tags=["content"], dependencies=[Depends(student)])
breathing_router = APIRouter(
    prefix="/api/v1/breathing", tags=["content"], dependencies=[Depends(student)]
)


@router.get("", response_model=list[ContentItem])
async def list_items(
    type: ContentType | None = None,  # noqa: A002 (query name in the API)
    level: LevelName | None = None,
    topic: str | None = Query(default=None, max_length=30),
    favourites: bool = False,
    q: str | None = Query(default=None, max_length=60),
    user: CurrentUser = Depends(student),
    session: AsyncSession = Depends(db_session),
) -> list[dict]:
    return await service.list_items(
        session, user, type_=type, level=level, topic=topic, favourites=favourites, q=q
    )


@router.get("/suggestions", response_model=Suggestions)
async def suggestions(
    user: CurrentUser = Depends(student), session: AsyncSession = Depends(db_session)
) -> dict:
    """Suggested for you: by the latest level and the last week's diary topics."""
    return await service.suggestions(session, user)


@router.get("/{content_id}", response_model=ContentItem)
async def get_item(
    content_id: UUID,
    user: CurrentUser = Depends(student),
    session: AsyncSession = Depends(db_session),
) -> dict:
    item = await service.get_item(session, user, content_id)
    await service.record_view(session, user, content_id)
    return item


@router.put("/{content_id}/favourite", response_model=ContentItem)
async def add_favourite(
    content_id: UUID,
    user: CurrentUser = Depends(student),
    session: AsyncSession = Depends(db_session),
) -> dict:
    return await service.set_favourite(session, user, content_id, True)


@router.delete("/{content_id}/favourite", status_code=204)
async def remove_favourite(
    content_id: UUID,
    user: CurrentUser = Depends(student),
    session: AsyncSession = Depends(db_session),
) -> Response:
    await service.set_favourite(session, user, content_id, False)
    return Response(status_code=204)


@router.post("/{content_id}/rating", response_model=RatingOut, status_code=201)
async def rate(
    content_id: UUID,
    body: RatingIn,
    user: CurrentUser = Depends(student),
    session: AsyncSession = Depends(db_session),
) -> dict:
    """How stressed before and after (1–10)."""
    return await service.rate(session, user, content_id, body.before, body.after)


@breathing_router.post("/rating", response_model=RatingOut, status_code=201)
async def rate_breathing(
    body: RatingIn,
    user: CurrentUser = Depends(student),
    session: AsyncSession = Depends(db_session),
) -> dict:
    """The 4-7-8 breathing screen: how stressed before and after (1–10)."""
    return await service.rate(session, user, None, body.before, body.after)
