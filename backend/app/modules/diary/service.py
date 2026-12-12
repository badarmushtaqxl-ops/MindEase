"""M2 — typed diary (MASTER-PLAN §15 M2, §18; contract in docs/TWO-DAY-PLAN.md).

Order for every save (CLAUDE.md rule 3):
  1. safety keywords — plain Python, instant, never skipped; on the raw text
     AND the normalised copy (app/ai/normalise.py)
  2. ML diary score D — on the normalised copy, with a timeout; if it fails D
     is missing, entry still saved
  3. topics — keywords on the normalised copy, then embedding similarity when
     the embedder is loaded; ["other"] ("General stress") when nothing matches
  4. save (RLS: only the student's own row) — the text EXACTLY as written
The diary text is never logged.
"""

import asyncio
import json
import logging
import re
from datetime import date, timedelta
from uuid import UUID

from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from app.ai import safety, topics
from app.core.config import get_settings
from app.core.deps import CurrentUser
from app.core.errors import AppError
from app.ml import embedder, speech, text_guard, text_model
from app.modules.questionnaire.service import local_today

log = logging.getLogger(__name__)

_URDU_LETTER = re.compile(r"[؀-ۿ]")
_COLUMNS = (
    "id, checkin_date, text, language, topics, d_score, model_version, safety_flag, "
    "word_shap, created_at, updated_at"
)


def guess_language(diary_text: str) -> str:
    return "ur" if _URDU_LETTER.search(diary_text) else "en"


def _row_to_entry(row) -> dict:
    entry = dict(row)
    for col in ("topics", "word_shap"):
        if isinstance(entry.get(col), str):  # asyncpg returns jsonb as text
            entry[col] = json.loads(entry[col])
    entry["d_score"] = None if entry["d_score"] is None else float(entry["d_score"])
    # The model ran (version saved) but D is empty → the text was too short or
    # too unsure to use; the app says so in 3 languages.
    entry["d_note"] = (
        "too_short" if entry["d_score"] is None and entry.get("model_version") else None
    )
    entry["mood"] = mood_of(entry["d_score"], entry.get("topics") or [])
    return entry


def mood_of(d: float | None, found: list[str]) -> str | None:
    """calm / ordinary / stressed from the saved D and chips (text_guard bands):
    calm D <= 30, ordinary 35-55 with no chips, stressed D >= 62 or 70+."""
    if d is None:
        return None
    if d < text_guard.ORDINARY_LOW * 100 or any(t in topics.POSITIVE_TOPICS for t in found):
        return text_guard.CALM
    if not found:
        return text_guard.ORDINARY
    return text_guard.STRESSED


async def _analyse(diary_text: str) -> dict:
    flag = safety.check(diary_text).flag  # 1. always first
    if flag:
        log.info("safety_help_shown module=diary")  # never the text
    # 2. may be None; then the guards (too short / unsure → D not used,
    # negation → calm, clear stress words → upper half), DECISIONS 2026-12-12.
    read = text_guard.apply(await text_model.diary_score(diary_text), diary_text)
    plain = read is not None and read["usable"] and read["guard"] is None
    return {
        "safety_flag": flag,
        "d_score": read["d"] if read else None,
        "stress_prob": read["p"] if read else None,
        "model_version": read["version"] if read else None,
        # 3. chips by mood; without the model, the mood from the words alone
        "topics": await _topics(
            diary_text, read["mood"] if read else text_guard.read(0.5, diary_text)[1]
        ),
        # word reasons only when D is the model's own number (M5 §12.5)
        "word_shap": await _word_shap(diary_text) if plain else None,
    }


async def _topics(diary_text: str, mood: str | None) -> list[str]:
    """Chips by mood (topics.topics_for_mood). Stress topics use keywords +
    embeddings with the AI/ML timeout; keywords alone if the embedder is
    missing, fails or is too slow. Never raises."""
    if mood != text_guard.STRESSED:
        return topics.topics_for_mood(diary_text, mood)
    embed = embedder.get_embed()
    if embed is not None:
        try:
            return await asyncio.wait_for(
                asyncio.to_thread(topics.find_topics, diary_text, embed),
                timeout=get_settings().ai_timeout_seconds,
            )
        except Exception as exc:
            log.warning("topic embeddings skipped: %s", type(exc).__name__)
    return topics.find_topics(diary_text)


WORDS_UP, WORDS_DOWN = 5, 3


async def _word_shap(diary_text: str) -> dict | None:
    """Words that raised / lowered D (exact linear SHAP, log-odds). Words from
    a danger phrase are NEVER kept, so they are never shown back."""
    words = await text_model.diary_words(diary_text)
    if not words:
        return None
    danger = safety.matched_terms(diary_text)
    safe = [(w, v) for w, v in words if not safety.is_safety_word(w, danger)]
    up = [{"word": w, "value": round(v, 4)} for w, v in safe if v > 0][:WORDS_UP]
    down = [{"word": w, "value": round(v, 4)} for w, v in safe if v < 0][:WORDS_DOWN]
    return {"up": up, "down": down}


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
    session: AsyncSession,
    user: CurrentUser,
    diary_text: str,
    language: str | None,
    source: str = "text",
) -> dict:
    today = local_today()
    exists = (
        await session.execute(
            text("select 1 from app.journal_entries where student_id = :sid and checkin_date = :d"),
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
                      (student_id, checkin_date, source, stt_model, text, language,
                       topics, d_score, stress_prob, model_version, safety_flag, word_shap)
                    values (:sid, :d, :source, :stt, :text, :lang, cast(:topics as jsonb),
                            :d_score, :p, :mv, :flag, cast(:ws as jsonb))
                    returning {_COLUMNS}
                    """  # noqa: S608
                ),
                {
                    "sid": user.id,
                    "d": today,
                    "source": source,
                    "stt": speech.stt_model_name() if source == "voice" else None,
                    "text": diary_text,
                    "lang": language or guess_language(diary_text),
                    "topics": json.dumps(a["topics"]),
                    "d_score": a["d_score"],
                    "p": a["stress_prob"],
                    "mv": a["model_version"],
                    "flag": a["safety_flag"],
                    "ws": json.dumps(a["word_shap"], ensure_ascii=False),
                },
            )
        )
        .mappings()
        .one()
    )
    return _row_to_entry(row)


async def update(
    session: AsyncSession,
    entry_id: UUID,
    diary_text: str,
    language: str | None,
    source: str = "text",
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
                      safety_flag = :flag, word_shap = cast(:ws as jsonb),
                      source = :source, stt_model = :stt
                    where id = :id
                    returning {_COLUMNS}
                    """  # noqa: S608
                ),
                {
                    "id": entry_id,
                    "source": source,
                    "stt": speech.stt_model_name() if source == "voice" else None,
                    "text": diary_text,
                    "lang": language or guess_language(diary_text),
                    "topics": json.dumps(a["topics"]),
                    "d_score": a["d_score"],
                    "p": a["stress_prob"],
                    "mv": a["model_version"],
                    "flag": a["safety_flag"],
                    "ws": json.dumps(a["word_shap"], ensure_ascii=False),
                },
            )
        )
        .mappings()
        .one()
    )
    return _row_to_entry(row)


async def delete(session: AsyncSession, entry_id: UUID) -> None:
    await _get_own(session, entry_id)
    await session.execute(text("delete from app.journal_entries where id = :id"), {"id": entry_id})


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
    The words for "Why this diary score?" are in for_day(...)["word_shap"].
    """
    entry = await for_day(session, student_id, day)
    if entry is None:
        return None
    return {
        "d_score": entry["d_score"],
        "topics": entry["topics"],
        "safety_flag": entry["safety_flag"],
    }


async def recent_topics(session: AsyncSession, student_id: UUID, days: int = 7) -> list[str]:
    """Topic codes of the student's diaries in the last `days` days, most
    frequent first (for content suggestions, M6). Codes only, never text."""
    rows = (
        await session.execute(
            text(
                "select t, count(*) from app.journal_entries, "
                "jsonb_array_elements_text(topics) t "
                "where student_id = :sid and checkin_date > :since and t <> 'other' "
                "group by t order by count(*) desc, t"
            ),
            {"sid": student_id, "since": local_today() - timedelta(days=days)},
        )
    ).all()
    return [r[0] for r in rows]
