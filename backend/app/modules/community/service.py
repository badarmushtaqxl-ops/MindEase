"""M11 Community (MASTER-PLAN §15 M11, CLAUDE.md rules 3, 5, 11, 12).

- Every post and reply shows the writer's anonymous alias; the real name is
  never read here, and author_id never leaves this module.
- The safety keywords run before anything is published. A match → the post or
  reply is saved as "held" (only the writer sees it) and the help message is
  shown. Community safety = these keywords + user reports (no AI checks).
- One report hides a post or reply at once (under_review) until the admin
  hides it for good (removed) or restores it. Max 5 reports per user per day.
- The admin functions at the bottom are the API for Umayya's moderation screen.
"""

import logging
import secrets
from uuid import UUID

from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from app.ai import safety
from app.core.config import get_settings
from app.core.deps import CurrentUser
from app.core.errors import AppError
from app.modules.questionnaire.service import local_today

log = logging.getLogger(__name__)

PAGE_SIZE = 20
REPORTS_PER_DAY = 5

ADJECTIVES = (
    "Calm", "Kind", "Brave", "Gentle", "Bright", "Quiet", "Hopeful", "Steady", "Warm",
    "Patient", "Cheerful", "Curious", "Thoughtful", "Sunny", "Peaceful", "Honest",
    "Clever", "Friendly", "Bold", "Graceful",
)  # fmt: skip
ANIMALS = (
    "Owl", "Falcon", "Sparrow", "Deer", "Panda", "Dolphin", "Koel", "Bulbul", "Tiger",
    "Fox", "Rabbit", "Turtle", "Heron", "Swan", "Lion", "Robin", "Otter", "Hawk",
    "Peacock", "Leopard",
)  # fmt: skip


def _new_alias() -> str:
    return f"{secrets.choice(ADJECTIVES)} {secrets.choice(ANIMALS)} {secrets.randbelow(90) + 10}"


async def my_alias(session: AsyncSession, user: CurrentUser) -> str:
    """The user's stable anonymous name, made on first use."""
    alias = (
        await session.execute(
            text("select alias from app.community_aliases where user_id = :id"), {"id": user.id}
        )
    ).scalar()
    if alias:
        return alias
    for _ in range(20):
        alias = (
            await session.execute(
                text(
                    "insert into app.community_aliases (user_id, alias) values (:id, :a) "
                    "on conflict (alias) do nothing returning alias"
                ),
                {"id": user.id, "a": _new_alias()},
            )
        ).scalar()
        if alias:
            return alias
    raise AppError(503, "alias_busy", "Please try again.")


def _not_found(what: str = "Post") -> AppError:
    return AppError(404, f"{what.lower()}_not_found", f"{what} not found.")


# --- reading -----------------------------------------------------------------------

_POST_SELECT = """
    select p.id, p.author_alias as alias, p.text, p.status, p.created_at,
           p.author_id = :me as mine,
           (select count(*) from app.post_replies r
             where r.post_id = p.id and r.status = 'published') as reply_count,
           exists (select 1 from app.post_reactions x
                    where x.post_id = p.id and x.user_id = :me) as i_support
    from app.community_posts p
"""

_REPLY_SELECT = """
    select r.id, r.post_id, r.author_alias as alias, r.text, r.status,
           r.is_counselor_reply as is_counselor, r.created_at, r.author_id = :me as mine
    from app.post_replies r
"""


async def _with_counts(session: AsyncSession, rows) -> list[dict]:
    posts = [dict(r) for r in rows]
    if not posts:
        return []
    counts = dict(
        (
            await session.execute(
                text("select post_id, n from app.support_counts(cast(:ids as uuid[]))"),
                {"ids": [p["id"] for p in posts]},
            )
        ).all()
    )
    for p in posts:
        p["support_count"] = counts.get(p["id"], 0)
    return posts


async def feed(session: AsyncSession, user: CurrentUser, page: int) -> list[dict]:
    rows = (
        await session.execute(
            text(
                _POST_SELECT
                + " where p.status = 'published' order by p.created_at desc limit :n offset :o"
            ),
            {"me": user.id, "n": PAGE_SIZE, "o": (page - 1) * PAGE_SIZE},
        )
    ).mappings()
    return await _with_counts(session, rows)


async def my_posts(session: AsyncSession, user: CurrentUser) -> list[dict]:
    """All of my posts, in every status (held / under review shown to me only)."""
    rows = (
        await session.execute(
            text(_POST_SELECT + " where p.author_id = :me order by p.created_at desc"),
            {"me": user.id},
        )
    ).mappings()
    return await _with_counts(session, rows)


async def _post(session: AsyncSession, user: CurrentUser, post_id: UUID) -> dict:
    # RLS shows: published posts, and my own in any status.
    row = (
        (
            await session.execute(
                text(_POST_SELECT + " where p.id = :id"), {"me": user.id, "id": post_id}
            )
        )
        .mappings()
        .first()
    )
    if row is None or (row["status"] != "published" and not row["mine"]):
        raise _not_found()
    return (await _with_counts(session, [row]))[0]


async def _reply(session: AsyncSession, user: CurrentUser, reply_id: UUID) -> dict:
    row = (
        (
            await session.execute(
                text(_REPLY_SELECT + " where r.id = :id"), {"me": user.id, "id": reply_id}
            )
        )
        .mappings()
        .first()
    )
    if row is None or (row["status"] != "published" and not row["mine"]):
        raise _not_found("Reply")
    return dict(row)


async def post_detail(session: AsyncSession, user: CurrentUser, post_id: UUID) -> dict:
    post = await _post(session, user, post_id)
    rows = (
        await session.execute(
            text(
                _REPLY_SELECT + " where r.post_id = :id "
                "and (r.status = 'published' or r.author_id = :me) order by r.created_at"
            ),
            {"me": user.id, "id": post_id},
        )
    ).mappings()
    return {**post, "replies": [dict(r) for r in rows]}


# --- writing -----------------------------------------------------------------------


def _status_for(words: str) -> tuple[str, bool]:
    """Safety keywords first (rule 3): a match holds the text back."""
    flagged = safety.check(words).flag
    if flagged:
        log.info("community safety check fired")  # never the text
    return ("held" if flagged else "published"), flagged


async def create_post(session: AsyncSession, user: CurrentUser, words: str) -> dict:
    status, flagged = _status_for(words)
    alias = await my_alias(session, user)
    post_id = (
        await session.execute(
            text(
                "insert into app.community_posts (author_id, author_alias, text, status) "
                "values (:me, :alias, :t, :s) returning id"
            ),
            {"me": user.id, "alias": alias, "t": words, "s": status},
        )
    ).scalar_one()
    return {"post": await _post(session, user, post_id), "show_help": flagged}


async def edit_post(session: AsyncSession, user: CurrentUser, post_id: UUID, words: str) -> dict:
    """Own, published posts only. A danger match keeps the old text and shows help."""
    post = await _post(session, user, post_id)
    if not post["mine"]:
        raise AppError(403, "not_your_post", "You can only change your own posts.")
    if post["status"] != "published":
        raise AppError(409, "post_not_editable", "This post cannot be changed now.")
    if _status_for(words)[1]:
        return {"post": post, "show_help": True}
    await session.execute(
        text("update app.community_posts set text = :t where id = :id and author_id = :me"),
        {"t": words, "id": post_id, "me": user.id},
    )
    return {"post": await _post(session, user, post_id), "show_help": False}


async def delete_post(session: AsyncSession, user: CurrentUser, post_id: UUID) -> None:
    post = await _post(session, user, post_id)
    if not post["mine"]:
        raise AppError(403, "not_your_post", "You can only delete your own posts.")
    await session.execute(
        text("delete from app.community_posts where id = :id and author_id = :me"),
        {"id": post_id, "me": user.id},
    )


async def create_reply(session: AsyncSession, user: CurrentUser, post_id: UUID, words: str) -> dict:
    post = await _post(session, user, post_id)
    if post["status"] != "published":
        raise AppError(409, "post_not_open", "You cannot reply to this post now.")
    status, flagged = _status_for(words)
    alias = await my_alias(session, user)
    reply_id = (
        await session.execute(
            text(
                "insert into app.post_replies "
                "(post_id, author_id, author_alias, text, status, is_counselor_reply) "
                "values (:p, :me, :alias, :t, :s, :c) returning id"
            ),
            {
                "p": post_id,
                "me": user.id,
                "alias": alias,
                "t": words,
                "s": status,
                "c": user.role == "counselor",
            },
        )
    ).scalar_one()
    return {"reply": await _reply(session, user, reply_id), "show_help": flagged}


async def edit_reply(session: AsyncSession, user: CurrentUser, reply_id: UUID, words: str) -> dict:
    reply = await _reply(session, user, reply_id)
    if not reply["mine"]:
        raise AppError(403, "not_your_reply", "You can only change your own replies.")
    if reply["status"] != "published":
        raise AppError(409, "reply_not_editable", "This reply cannot be changed now.")
    if _status_for(words)[1]:
        return {"reply": reply, "show_help": True}
    await session.execute(
        text("update app.post_replies set text = :t where id = :id and author_id = :me"),
        {"t": words, "id": reply_id, "me": user.id},
    )
    return {"reply": await _reply(session, user, reply_id), "show_help": False}


async def delete_reply(session: AsyncSession, user: CurrentUser, reply_id: UUID) -> None:
    reply = await _reply(session, user, reply_id)
    if not reply["mine"]:
        raise AppError(403, "not_your_reply", "You can only delete your own replies.")
    await session.execute(
        text("delete from app.post_replies where id = :id and author_id = :me"),
        {"id": reply_id, "me": user.id},
    )


async def set_support(session: AsyncSession, user: CurrentUser, post_id: UUID, on: bool) -> dict:
    post = await _post(session, user, post_id)
    if post["status"] != "published":
        raise _not_found()
    if on:
        await session.execute(
            text(
                "insert into app.post_reactions (post_id, user_id) values (:p, :me) "
                "on conflict do nothing"
            ),
            {"p": post_id, "me": user.id},
        )
    else:
        await session.execute(
            text("delete from app.post_reactions where post_id = :p and user_id = :me"),
            {"p": post_id, "me": user.id},
        )
    post = await _post(session, user, post_id)
    return {"support_count": post["support_count"], "i_support": post["i_support"]}


async def _reports_today(session: AsyncSession, user: CurrentUser) -> int:
    return (
        await session.execute(
            text(
                "select count(*) from app.post_reports where reporter_id = :me "
                "and (created_at at time zone :tz)::date = :today"
            ),
            {"me": user.id, "tz": get_settings().app_timezone, "today": local_today()},
        )
    ).scalar_one()


async def report(
    session: AsyncSession,
    user: CurrentUser,
    reason: str,
    post_id: UUID | None = None,
    reply_id: UUID | None = None,
) -> None:
    """One report hides the post / reply at once until the admin decides."""
    item = (
        await _post(session, user, post_id) if post_id else await _reply(session, user, reply_id)  # type: ignore[arg-type]
    )
    if item["mine"]:
        raise AppError(400, "own_content", "You cannot report your own post.")
    if item["status"] != "published":
        raise _not_found("Post" if post_id else "Reply")
    if await _reports_today(session, user) >= REPORTS_PER_DAY:
        raise AppError(429, "report_limit", "You can report up to 5 times a day.")
    await session.execute(
        text("select app.report_content(:p, :r, :reason)"),
        {"p": post_id, "r": reply_id, "reason": reason},
    )


# --- admin (Umayya's M10 moderation screen) ------------------------------------------


async def list_reported(session: AsyncSession, status: str = "open") -> list[dict]:
    """Reported posts and replies, grouped, newest report first. Shows the alias
    and the text (community content is public) — never who wrote or reported it."""
    rows = (
        await session.execute(
            text(
                """
                with g as (
                  select coalesce(post_id, reply_id) as target_id,
                         case when post_id is null then 'reply' else 'post' end as kind,
                         count(*) as report_count,
                         min(created_at) as first_reported_at,
                         max(created_at) as last_reported_at
                  from app.post_reports where status = :status
                  group by 1, 2
                ),
                reasons as (
                  select coalesce(post_id, reply_id) as target_id,
                         jsonb_object_agg(reason, n) as reasons
                  from (select post_id, reply_id, reason, count(*) as n
                        from app.post_reports where status = :status
                        group by 1, 2, 3) x
                  group by 1
                )
                select g.kind, g.target_id as id,
                       coalesce(p.id, r.post_id) as post_id,
                       coalesce(p.author_alias, r.author_alias) as alias,
                       coalesce(p.text, r.text) as text,
                       coalesce(p.status, r.status) as status,
                       g.report_count, reasons.reasons,
                       g.first_reported_at, g.last_reported_at
                from g
                join reasons using (target_id)
                left join app.community_posts p on g.kind = 'post' and p.id = g.target_id
                left join app.post_replies r on g.kind = 'reply' and r.id = g.target_id
                where coalesce(p.id, r.id) is not null
                order by g.last_reported_at desc
                """
            ),
            {"status": status},
        )
    ).mappings()
    return [dict(r) for r in rows]


async def moderate(session: AsyncSession, kind: str, item_id: UUID, action: str) -> dict:
    """action: 'hide' (→ removed) or 'restore' (→ published). Closes its open reports."""
    table = "app.community_posts" if kind == "post" else "app.post_replies"
    exists = (
        await session.execute(
            text(f"select 1 from {table} where id = :id and status <> 'held'"),  # noqa: S608
            {"id": item_id},
        )
    ).first()
    if exists is None:
        raise _not_found("Post" if kind == "post" else "Reply")
    status = (
        await session.execute(
            text("select app.moderate(:k, :id, :a)"), {"k": kind, "id": item_id, "a": action}
        )
    ).scalar_one()
    return {"kind": kind, "id": item_id, "status": status}
