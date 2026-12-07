"""M6 content library (Umayya): list / filter / detail, favourites, before /
after ratings, breathing ratings and suggestions by level and diary topics.
Suggestions use only the student's OWN latest level and topic CODES — never
diary text. Admin content management (M10) is in app/modules/admin."""

import json
from uuid import UUID

from sqlalchemy import text
from sqlalchemy.exc import DBAPIError
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.dberrors import UNIQUE_VIOLATION, sqlstate
from app.core.deps import CurrentUser
from app.core.errors import AppError
from app.modules.diary import service as diary_service
from app.modules.results import service as results_service

MAX_SUGGESTIONS = 5
THUMBNAIL_MAX_BYTES = 1024 * 1024
_COLS = (
    "c.id, c.slug, c.type, c.title, c.description, c.body, c.url, c.app_route, "
    "c.duration_minutes, c.tags, c.target_levels, c.topics, c.is_active"
)


def _json(v):
    return json.loads(v) if isinstance(v, str) else v


def _item(r) -> dict:
    d = dict(r)
    for k in ("title", "description", "body"):
        d[k] = _json(d[k]) or {}
    d["avg_improvement"] = None if d.get("avg_improvement") is None else float(d["avg_improvement"])
    d["is_favourite"] = bool(d.get("is_favourite"))
    return d


def _select(where: str = "") -> str:
    return f"""
        select {_COLS},
               (f.content_id is not null) as is_favourite,
               exists (select 1 from app.content_thumbnails t where t.content_id = c.id)
                 as has_thumbnail,
               i.avg_improvement
        from app.content_items c
        left join app.content_favourites f
               on f.content_id = c.id and f.student_id = :uid
        left join app.content_improvement() i on i.content_id = c.id
        {where}
    """  # noqa: S608


async def list_items(
    session: AsyncSession,
    user: CurrentUser,
    *,
    type_: str | None = None,
    level: str | None = None,
    topic: str | None = None,
    favourites: bool = False,
    q: str | None = None,
    include_inactive: bool = False,
) -> list[dict]:
    where = ["true"]
    params: dict = {"uid": user.id}
    if not include_inactive:
        where.append("c.is_active")
    if type_:
        where.append("c.type = :type")
        params["type"] = type_
    if level:
        where.append(":level = any(c.target_levels)")
        params["level"] = level
    if topic:
        where.append(":topic = any(c.topics)")
        params["topic"] = topic
    if favourites:
        where.append("f.content_id is not null")
    if q:
        where.append(
            "(c.title::text ilike :q or c.description::text ilike :q or :qt = any(c.tags))"
        )
        params["q"] = f"%{q.strip()[:60]}%"
        params["qt"] = q.strip().lower()[:60]
    sql = _select("where " + " and ".join(where)) + " order by c.type, c.slug"
    rows = (await session.execute(text(sql), params)).mappings()
    return [_item(r) for r in rows]


async def get_item(session: AsyncSession, user: CurrentUser, content_id: UUID) -> dict:
    row = (
        (
            await session.execute(
                text(_select("where c.id = :id")), {"uid": user.id, "id": content_id}
            )
        )
        .mappings()
        .first()
    )
    if row is None:
        raise AppError(404, "content_not_found", "This item is not available.")
    return _item(row)


async def record_view(session: AsyncSession, user: CurrentUser, content_id: UUID) -> None:
    """Counted once per student, item and day (admin sees totals only)."""
    await session.execute(
        text(
            "insert into app.content_views (content_id, student_id) values (:c, :u) "
            "on conflict do nothing"
        ),
        {"c": content_id, "u": user.id},
    )


async def set_favourite(
    session: AsyncSession, user: CurrentUser, content_id: UUID, on: bool
) -> dict:
    item = await get_item(session, user, content_id)
    if on:
        await session.execute(
            text(
                "insert into app.content_favourites (student_id, content_id) values (:u, :c) "
                "on conflict do nothing"
            ),
            {"u": user.id, "c": content_id},
        )
    else:
        await session.execute(
            text("delete from app.content_favourites where student_id = :u and content_id = :c"),
            {"u": user.id, "c": content_id},
        )
    return {**item, "is_favourite": on}


async def rate(
    session: AsyncSession, user: CurrentUser, content_id: UUID | None, before: int, after: int
) -> dict:
    if content_id is not None:
        await get_item(session, user, content_id)  # 404 if not available
    row = (
        (
            await session.execute(
                text(
                    "insert into app.activity_ratings "
                    "(student_id, kind, content_id, before_rating, after_rating) "
                    "values (:u, :k, :c, :b, :a) "
                    "returning id, before_rating as before, after_rating as after"
                ),
                {
                    "u": user.id,
                    "k": "content" if content_id else "breathing",
                    "c": content_id,
                    "b": before,
                    "a": after,
                },
            )
        )
        .mappings()
        .one()
    )
    return {**row, "improvement": row["before"] - row["after"]}


async def suggestions(session: AsyncSession, user: CurrentUser) -> dict:
    """Up to 5 active items: first those about the student's recent diary
    topics AND right for their level, then by topic, then by level. With no
    result and no diary yet: a few general calming items."""
    level = await results_service.latest_level(session, user.id)
    topics = await diary_service.recent_topics(session, user.id, days=7)
    items = await list_items(session, user)
    ranked = []
    for it in items:
        hit = next((t for t in topics if t in it["topics"]), None)
        fits = level is not None and level in it["target_levels"]
        score = (2 if hit else 0) + (1 if fits else 0)
        if score:
            ranked.append((score, topics.index(hit) if hit else 99, it["slug"], it, hit))
    ranked.sort(key=lambda x: (-x[0], x[1], x[2]))
    chosen = [
        {"item": it, "reason": "topic" if hit else "level", "topic": hit}
        for _, _, _, it, hit in ranked[:MAX_SUGGESTIONS]
    ]
    if not chosen:
        general = [it for it in items if it["type"] == "exercise"][:3]
        chosen = [{"item": it, "reason": "general", "topic": None} for it in general]
    return {"level": level, "topics": topics, "items": chosen}


# ----------------------------------------------------------------- admin (M10)
async def admin_create(session: AsyncSession, user: CurrentUser, body) -> dict:
    try:
        row = (
            await session.execute(
                text(
                    """
                        insert into app.content_items
                          (slug, type, title, description, body, url, app_route,
                           duration_minutes, tags, target_levels, topics, is_active, created_by)
                        values (:slug, :type, cast(:title as jsonb), cast(:description as jsonb),
                                cast(:body as jsonb), :url, :app_route, :duration_minutes,
                                :tags, :target_levels, :topics, :is_active, :uid)
                        returning id
                        """
                ),
                _write_params(body) | {"uid": user.id},
            )
        ).scalar_one()
    except DBAPIError as exc:
        if sqlstate(exc) == UNIQUE_VIOLATION:
            raise AppError(
                409, "content_slug_taken", "An item with this short name exists."
            ) from None
        raise
    return await get_item(session, user, row)


async def admin_update(session: AsyncSession, user: CurrentUser, content_id: UUID, body) -> dict:
    try:
        found = (
            await session.execute(
                text(
                    """
                    update app.content_items set
                      slug = :slug, type = :type, title = cast(:title as jsonb),
                      description = cast(:description as jsonb), body = cast(:body as jsonb),
                      url = :url, app_route = :app_route, duration_minutes = :duration_minutes,
                      tags = :tags, target_levels = :target_levels, topics = :topics,
                      is_active = :is_active
                    where id = :id
                    returning id
                    """
                ),
                _write_params(body) | {"id": content_id},
            )
        ).scalar_one_or_none()
    except DBAPIError as exc:
        if sqlstate(exc) == UNIQUE_VIOLATION:
            raise AppError(
                409, "content_slug_taken", "An item with this short name exists."
            ) from None
        raise
    if found is None:
        raise AppError(404, "content_not_found", "This item is not available.")
    return await get_item(session, user, content_id)


async def admin_deactivate(session: AsyncSession, content_id: UUID) -> None:
    """Soft delete: ratings and favourites keep their item (no hard delete)."""
    found = (
        await session.execute(
            text("update app.content_items set is_active = false where id = :id returning id"),
            {"id": content_id},
        )
    ).scalar_one_or_none()
    if found is None:
        raise AppError(404, "content_not_found", "This item is not available.")


def sniff_image(data: bytes) -> str | None:
    """The picture type from the file's first bytes — never from the file
    name or the type the browser claims. None = not a PNG / JPEG / WebP."""
    if data.startswith(b"\x89PNG\r\n\x1a\n"):
        return "image/png"
    if data.startswith(b"\xff\xd8\xff"):
        return "image/jpeg"
    if len(data) >= 12 and data[:4] == b"RIFF" and data[8:12] == b"WEBP":
        return "image/webp"
    return None


async def set_thumbnail(session: AsyncSession, content_id: UUID, data: bytes) -> dict:
    if not data:
        raise AppError(422, "thumbnail_empty", "The picture file is empty.")
    if len(data) > THUMBNAIL_MAX_BYTES:
        raise AppError(413, "thumbnail_too_big", "The picture must be 1 MB or smaller.")
    mime = sniff_image(data)
    if mime is None:
        raise AppError(415, "thumbnail_type", "Use a PNG, JPEG or WebP picture.")
    exists = (
        await session.execute(
            text("select 1 from app.content_items where id = :id"), {"id": content_id}
        )
    ).first()
    if exists is None:
        raise AppError(404, "content_not_found", "This item is not available.")
    await session.execute(
        text(
            """
            insert into app.content_thumbnails (content_id, mime, bytes)
            values (:id, :mime, :bytes)
            on conflict (content_id) do update set
              mime = excluded.mime, bytes = excluded.bytes, updated_at = now()
            """
        ),
        {"id": content_id, "mime": mime, "bytes": data},
    )
    return {"content_id": content_id, "mime": mime, "size": len(data)}


async def get_thumbnail(session: AsyncSession, content_id: UUID) -> tuple[str, bytes]:
    row = (
        await session.execute(
            text("select mime, bytes from app.content_thumbnails where content_id = :id"),
            {"id": content_id},
        )
    ).first()
    if row is None:
        raise AppError(404, "thumbnail_not_found", "This item has no picture.")
    return row[0], bytes(row[1])


async def delete_thumbnail(session: AsyncSession, content_id: UUID) -> None:
    found = (
        await session.execute(
            text("delete from app.content_thumbnails where content_id = :id returning content_id"),
            {"id": content_id},
        )
    ).scalar_one_or_none()
    if found is None:
        raise AppError(404, "thumbnail_not_found", "This item has no picture.")


def _write_params(body) -> dict:
    return {
        "slug": body.slug,
        "type": body.type,
        "title": json.dumps(body.title, ensure_ascii=False),
        "description": json.dumps(body.description, ensure_ascii=False),
        "body": json.dumps(body.body, ensure_ascii=False),
        "url": body.url,
        "app_route": body.app_route,
        "duration_minutes": body.duration_minutes,
        "tags": [t.strip().lower() for t in body.tags if t.strip()][:20],
        "target_levels": list(dict.fromkeys(body.target_levels)),
        "topics": [t.strip() for t in body.topics if t.strip()][:12],
        "is_active": body.is_active,
    }
