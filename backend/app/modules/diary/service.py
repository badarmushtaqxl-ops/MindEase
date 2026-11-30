"""M2 — typed diary (MASTER-PLAN §15 M2, §18; contract in docs/TWO-DAY-PLAN.md).

Order for every save (CLAUDE.md rule 3):
  1. safety keywords — plain Python, instant, never skipped
  2. ML diary score D — with a timeout; if it fails D is missing, entry still saved
  3. topics — keywords (+ embedding similarity when the model is loaded)
  4. save (RLS: only the student's own row)
The diary text is never logged.
"""

import json
import logging
import re
from datetime import date
from uuid import UUID

from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from app.ai import safety, topics
from app.core.deps import CurrentUser
from app.core.errors import AppError
from app.ml import text_model
from app.modules.questionnaire.service import local_today

log = logging.getLogger(__name__)

_URDU_LETTER = re.compile(r"[؀-ۿ]")
_COLUMNS = (
    "id, checkin_date, text, language, topics, d_score, model_version, safety_flag, "
    "created_at, updated_at"
)


def guess_language(diary_text: str) -> str:
    return "ur" if _URDU_LETTER.search(diary_text) else "en"


def _row_to_entry(row) -> dict:
    entry = dict(row)
    if isinstance(entry["topics"], str):  # asyncpg returns jsonb as text
        entry["topics"] = json.loads(entry["topics"])
    entry["d_score"] = None if entry["d_score"] is None else float(entry["d_score"])
    return entry


async def _analyse(diary_text: str) -> dict:
    flag = safety.check(diary_text).flag  # 1. always first
    if flag:
        log.info("safety_help_shown module=diary")  # never the text
    scored = await text_model.diary_score(diary_text)  # 2. may be None
    model = text_model.get_model() if scored else None
    embed = model.embed if model is not None and model.can_embed else None
    return {
        "safety_flag": flag,
        "d_score": scored[0] if scored else None,
        "stress_prob": scored[1] if scored else None,
        "model_version": scored[2] if scored else None,
        "topics": topics.find_topics(diary_text, embed),  # 3.
    }


async def _get_own(session: AsyncSession, entry_id: UUID):
    row = (
        (
            await session.execute(
                text(f"select {_COLUMNS} from app.journal_entries where id = :id"),  # noqa: S608
                {"id": entry_id},
            )
        )
        .mappings()
        .first()
    )
    if row is None:
        raise AppError(404, "diary_not_found", "Diary entry not found.")
    return row


async def create_today(
    session: AsyncSession, user: CurrentUser, diary_text: str, language: str | None
) -> dict:
    today = local_today()
    exists = (
        await session.execute(
            text(
                "select 1 from app.journal_entries where student_id = :sid and checkin_date = :d"
            ),
            {"sid": user.id, "d": today},
        )
    ).first()
    if exists:
        raise AppError(409, "diary_exists", "You already wrote today's diary. Edit it instead.")

    a = await _analyse(diary_text)
    row = (
        (
            await session.execute(
                text(
                    f"""
                    insert into app.journal_entries
                      (student_id, checkin_date, source, text, language, topics,
                       d_score, stress_prob, model_version, safety_flag)
                    values (:sid, :d, 'text', :text, :lang, cast(:topics as jsonb),
                            :d_score, :p, :mv, :flag)
                    returning {_COLUMNS}
                    """  # noqa: S608
                ),
                {
                    "sid": user.id,
                    "d": today,
                    "text": diary_text,
                    "lang": language or guess_language(diary_text),
                    "topics": json.dumps(a["topics"]),
                    "d_score": a["d_score"],
                    "p": a["stress_prob"],
                    "mv": a["model_version"],
                    "flag": a["safety_flag"],
                },
            )
        )
        .mappings()
        .one()
    )
    return _row_to_entry(row)


async def update(
    session: AsyncSession, entry_id: UUID, diary_text: str, language: str | None
) -> dict:
    current = await _get_own(session, entry_id)
    if current["checkin_date"] != local_today():
        raise AppError(409, "diary_locked", "Only today's diary can be edited.")
    a = await _analyse(diary_text)
    row = (
        (
            await session.execute(
                text(
                    f"""
                    update app.journal_entries set
                      text = :text, language = :lang, topics = cast(:topics as jsonb),
                      d_score = :d_score, stress_prob = :p, model_version = :mv,
                      safety_flag = :flag, word_shap = null
                    where id = :id
                    returning {_COLUMNS}
                    """  # noqa: S608
                ),
                {
                    "id": entry_id,
                    "text": diary_text,
                    "lang": language or guess_language(diary_text),
                    "topics": json.dumps(a["topics"]),
                    "d_score": a["d_score"],
                    "p": a["stress_prob"],
                    "mv": a["model_version"],
                    "flag": a["safety_flag"],
                },
            )
        )
        .mappings()
        .one()
    )
    return _row_to_entry(row)


async def delete(session: AsyncSession, entry_id: UUID) -> None:
    await _get_own(session, entry_id)
    await session.execute(
        text("delete from app.journal_entries where id = :id"), {"id": entry_id}
    )


async def for_day(session: AsyncSession, student_id: UUID, day: date) -> dict | None:
    row = (
        (
            await session.execute(
                text(
                    f"select {_COLUMNS} from app.journal_entries "  # noqa: S608
                    "where student_id = :sid and checkin_date = :d"
                ),
                {"sid": student_id, "d": day},
            )
        )
        .mappings()
        .first()
    )
    return _row_to_entry(row) if row else None


async def diary_for_day(session: AsyncSession, student_id: UUID, day: date) -> dict | None:
    """Contract (docs/TWO-DAY-PLAN.md) for M3 / M5:

        {"d_score": 70.0, "topics": ["exams", "sleep"], "safety_flag": False}
        or None if the diary was skipped.

    d_score is None when the entry exists but the ML model was unavailable —
    treat it like a skipped diary when combining (D is missing, not 0).
    """
    entry = await for_day(session, student_id, day)
    if entry is None:
        return None
    return {
        "d_score": entry["d_score"],
        "topics": entry["topics"],
        "safety_flag": entry["safety_flag"],
    }
