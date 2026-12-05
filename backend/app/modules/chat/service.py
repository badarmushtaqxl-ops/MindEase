"""M7 AI chatbot (MASTER-PLAN §15 M7, §9.4–9.6; CLAUDE.md rules 3, 5–7).

Order for every student message:
  1. safety keywords FIRST. If they fire: save the message, show the help
     message, and do NOT send the text to the AI (no AI call at all).
  2. daily limit (only messages that would go to the AI count).
  3. context: last N messages of this session (never safety-flagged ones) so
     the assistant remembers the chat, the language of THIS message (the reply
     uses the same language and script), and the latest level + top reason
     names ONLY if the student consented.
  4. redact (email, phone, ID numbers, the student's own name) → chat() with a
     10-second limit. Failure → 503 "busy"; nothing is saved, the app keeps the text.
  5. reply check (diagnosis / medicine words → safe general reply).
  6. save both messages.
"""

import asyncio
import logging
import time
from uuid import UUID

from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from app.ai import language as lang_detect
from app.ai import prompts, reply_check, safety
from app.ai.provider import AIUnavailable, Msg, get_provider
from app.ai.redaction import redact
from app.core.config import get_settings
from app.core.deps import CurrentUser
from app.core.errors import AppError
from app.modules.explain import service as explain_service
from app.modules.questionnaire.service import local_today

log = logging.getLogger(__name__)

BUSY = "The assistant is busy, please try again in a minute."
TITLE_CHARS = 40

_SESSION_COLS = "id, title, use_result, created_at, updated_at"
_MSG_COLS = "id, role, content, source, safety_flag, created_at"


def _msg(row) -> dict:
    d = dict(row)
    d["ai_generated"] = d["role"] == "assistant"
    return d


def _not_found() -> AppError:
    return AppError(404, "chat_not_found", "Chat not found.")


async def create_session(session: AsyncSession, user: CurrentUser, use_result: bool) -> dict:
    row = (
        (
            await session.execute(
                text(
                    "insert into app.chat_sessions (student_id, use_result) values (:sid, :u) "  # noqa: S608
                    f"returning {_SESSION_COLS}"
                ),
                {"sid": user.id, "u": use_result},
            )
        )
        .mappings()
        .one()
    )
    return dict(row)


async def list_sessions(session: AsyncSession, user: CurrentUser) -> list[dict]:
    rows = (
        await session.execute(
            text(
                f"select {_SESSION_COLS} from app.chat_sessions where student_id = :sid "  # noqa: S608
                "order by updated_at desc"
            ),
            {"sid": user.id},
        )
    ).mappings()
    return [dict(r) for r in rows]


async def _own_session(session: AsyncSession, user: CurrentUser, session_id: UUID) -> dict:
    # RLS already hides other students' chats; the student_id check is the first wall.
    row = (
        (
            await session.execute(
                text(
                    f"select {_SESSION_COLS} from app.chat_sessions "  # noqa: S608
                    "where id = :id and student_id = :sid"
                ),
                {"id": session_id, "sid": user.id},
            )
        )
        .mappings()
        .first()
    )
    if row is None:
        raise _not_found()
    return dict(row)


async def get_session(session: AsyncSession, user: CurrentUser, session_id: UUID) -> dict:
    chat = await _own_session(session, user, session_id)
    rows = (
        await session.execute(
            text(
                f"select {_MSG_COLS} from app.chat_messages where session_id = :id "  # noqa: S608
                "order by created_at, role desc"
            ),
            {"id": session_id},
        )
    ).mappings()
    return {**chat, "messages": [_msg(r) for r in rows]}


async def set_use_result(
    session: AsyncSession, user: CurrentUser, session_id: UUID, use_result: bool
) -> dict:
    await _own_session(session, user, session_id)
    row = (
        (
            await session.execute(
                text(
                    "update app.chat_sessions set use_result = :u where id = :id "  # noqa: S608
                    f"returning {_SESSION_COLS}"
                ),
                {"u": use_result, "id": session_id},
            )
        )
        .mappings()
        .one()
    )
    return dict(row)


async def delete_session(session: AsyncSession, user: CurrentUser, session_id: UUID) -> None:
    await _own_session(session, user, session_id)
    await session.execute(text("delete from app.chat_sessions where id = :id"), {"id": session_id})


async def sent_today(session: AsyncSession, user: CurrentUser) -> int:
    """Messages this student sent to the AI today (local day). Safety-flagged
    messages never reached the AI and do not count."""
    return (
        await session.execute(
            text(
                "select count(*) from app.chat_messages where student_id = :sid "
                "and role = 'user' and not safety_flag "
                "and (created_at at time zone :tz)::date = :today"
            ),
            {"sid": user.id, "tz": get_settings().app_timezone, "today": local_today()},
        )
    ).scalar_one()


async def _history(session: AsyncSession, session_id: UUID, limit: int) -> list[Msg]:
    rows = (
        await session.execute(
            text(
                "select role, content from app.chat_messages "
                "where session_id = :id and not safety_flag "
                "order by created_at desc, role limit :n"
            ),
            {"id": session_id, "n": limit},
        )
    ).all()
    return [Msg(role=r[0], content=r[1]) for r in reversed(rows)]


async def _full_name(session: AsyncSession, user: CurrentUser) -> str:
    v = (
        await session.execute(
            text("select full_name from app.users where id = :id"), {"id": user.id}
        )
    ).scalar()
    return v or ""


async def _insert(session: AsyncSession, chat_id: UUID, user: CurrentUser, **m) -> dict:
    row = (
        (
            await session.execute(
                text(
                    f"""
                insert into app.chat_messages
                  (session_id, student_id, role, content, source, safety_flag, provider,
                   latency_ms, created_at)
                values (:sid, :uid, :role, :content, :source, :flag, :provider, :latency,
                        clock_timestamp())
                returning {_MSG_COLS}
                """  # noqa: S608
                ),
                {
                    "sid": chat_id,
                    "uid": user.id,
                    "source": "text",
                    "flag": False,
                    "provider": None,
                    "latency": None,
                    **m,
                },
            )
        )
        .mappings()
        .one()
    )
    return _msg(row)


async def _touch(session: AsyncSession, chat: dict, first_text: str) -> None:
    title = chat["title"] or first_text[:TITLE_CHARS].strip()
    await session.execute(
        text("update app.chat_sessions set title = :t, updated_at = now() where id = :id"),
        {"t": title, "id": chat["id"]},
    )


async def send(
    session: AsyncSession,
    user: CurrentUser,
    session_id: UUID,
    msg_text: str,
    language: str,
    source: str = "text",
) -> dict:
    chat = await _own_session(session, user, session_id)

    # 1. Danger signals win: keywords first, and the text never goes to the AI.
    if safety.check(msg_text).flag:
        log.info("chat safety check fired")  # never the text
        saved = await _insert(
            session, chat["id"], user, role="user", content=msg_text, source=source, flag=True
        )
        await _touch(session, chat, "")
        return {"message": saved, "reply": None, "show_help": True, "suggest_counselor": True}

    # 2. Daily limit.
    settings = get_settings()
    if await sent_today(session, user) >= settings.chat_daily_limit:
        raise AppError(
            429,
            "chat_limit",
            "You have reached today's chat limit. Please come back tomorrow, "
            "or talk to a counselor.",
        )

    # 3. Context. The latest result is read for the counselor button either way,
    #    but it goes into the prompt ONLY with consent (§9.5).
    latest = await explain_service.latest_summary(session, user.id)
    name = await _full_name(session, user)
    history = [
        Msg(m.role, redact(m.content, name))
        for m in await _history(session, chat["id"], settings.chat_history_messages)
    ]
    reply_language = lang_detect.detect(msg_text, fallback=language)
    system = prompts.chat_system(reply_language, latest if chat["use_result"] else None)

    # 4. The AI call, with the 10-second limit (rule 7).
    provider = get_provider()
    started = time.perf_counter()
    try:
        reply = await asyncio.wait_for(
            provider.chat(system, history, redact(msg_text, name)),
            timeout=settings.ai_timeout_seconds,
        )
    except (AIUnavailable, TimeoutError, ValueError) as exc:
        log.warning("chatbot unavailable: %s", type(exc).__name__)
        raise AppError(503, "ai_busy", BUSY) from None
    latency_ms = int((time.perf_counter() - started) * 1000)

    # 5. Reply check (rule 1).
    reply_text = reply.text
    if reply_check.breaks_rules(reply_text):
        log.warning("chat reply replaced by the safe reply")  # never the text
        reply_text = prompts.SAFE_REPLY[reply_language]

    # 6. Save both.
    saved = await _insert(session, chat["id"], user, role="user", content=msg_text, source=source)
    answer = await _insert(
        session,
        chat["id"],
        user,
        role="assistant",
        content=reply_text,
        flag=reply.safety_flag,
        provider=provider.name,
        latency=latency_ms,
    )
    await _touch(session, chat, msg_text)
    high = bool(latest and latest.get("level") == "high")
    return {
        "message": saved,
        "reply": answer,
        "show_help": reply.safety_flag,
        "suggest_counselor": reply.suggest_counselor or reply.safety_flag or high,
    }
