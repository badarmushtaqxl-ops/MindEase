"""M5 — save and read the explanation of a result (MASTER-PLAN §12).

M3's result route (Umayya) computes the result, then in THE SAME transaction:

    expl = shap_explain.explain(q_part, d, h_parts, weights_used, reference,
                                diary_topics=diary["topics"])
    await explain_service.save_explanation(session, result_id=..., student_id=...,
        assessment_id=..., checkin_date=..., explanation=expl,
        word_shap=diary_service.for_day(...)["word_shap"] or None)

Until M3 is merged, the dev-only preview route (app/modules/dev) does this.
"""

import json
from datetime import date
from uuid import UUID

from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.errors import AppError
from app.scoring.constants import QUESTIONNAIRE_SCORING_VERSION
from app.scoring.shap_explain import diary_words_summary

EXPLAIN_VERSION = f"explain-v1+{QUESTIONNAIRE_SCORING_VERSION}"


async def save_explanation(
    session: AsyncSession,
    *,
    result_id: UUID,
    student_id: UUID,
    assessment_id: UUID | None,
    checkin_date: date,
    explanation: dict,
    word_shap: dict | None,
) -> None:
    await session.execute(
        text(
            """
            insert into app.result_explanations
              (result_id, student_id, assessment_id, checkin_date, explanation,
               diary_words, scoring_version)
            values (:rid, :sid, :aid, :d, cast(:e as jsonb), cast(:w as jsonb), :v)
            """
        ),
        {
            "rid": result_id,
            "sid": student_id,
            "aid": assessment_id,
            "d": checkin_date,
            "e": json.dumps(explanation, ensure_ascii=False),
            "w": json.dumps(diary_words_summary(word_shap), ensure_ascii=False),
            "v": EXPLAIN_VERSION,
        },
    )


def _json(v):
    return json.loads(v) if isinstance(v, str) else v


async def get_explanation(session: AsyncSession, result_id: UUID) -> dict:
    """Exactly as saved — never recalculated (rule 19). 404 if not found or not
    the caller's (RLS)."""
    row = (
        (
            await session.execute(
                text(
                    "select result_id, checkin_date, explanation, diary_words, scoring_version, "
                    "created_at from app.result_explanations where result_id = :rid"
                ),
                {"rid": result_id},
            )
        )
        .mappings()
        .first()
    )
    if row is None:
        raise AppError(404, "explanation_not_found", "Explanation not found.")
    return {
        "result_id": row["result_id"],
        "checkin_date": row["checkin_date"],
        "scoring_version": row["scoring_version"],
        "created_at": row["created_at"],
        "explanation": _json(row["explanation"]),
        "diary_words": _json(row["diary_words"]),
    }


async def latest_summary(session: AsyncSession, student_id: UUID) -> dict | None:
    """The student's latest saved level and the names of the top reasons, for
    the chatbot (M7). Only level + reason names — never diary text or scores.
    The caller sends it to the AI only with the student's consent (§9.5)."""
    row = (
        await session.execute(
            text(
                "select explanation from app.result_explanations where student_id = :sid "
                "order by checkin_date desc, created_at desc limit 1"
            ),
            {"sid": student_id},
        )
    ).first()
    if row is None:
        return None
    e = _json(row[0])
    labels = {p["key"]: p.get("label", p["key"]) for p in e.get("pieces", [])}
    return {
        "level": e.get("level"),
        "reasons": [labels.get(r["key"], r["key"]) for r in e.get("reasons", [])],
    }
