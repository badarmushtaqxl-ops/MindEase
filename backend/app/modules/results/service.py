"""The combined check-in result (M3 scoring + M5, contract in docs/TWO-DAY-PLAN.md).

POST /api/v1/checkins/{id}/result, in ONE transaction (rule 20):
  1. questionnaire_result()  (M1)  → Q and the area parts
  2. diary_for_day()         (M2)  → D (or missing)
  3. habits_for_day()        (M3)  → H and the habit parts (or missing)
  4. combine()                     → S, level, weights re-balanced (pure, rule 5)
  5. explain()               (M5)  → exact SHAP pieces and easy sentences (pure)
  6. save app.analysis_results + app.result_explanations — written once and
     never recalculated (rule 19). Asking again returns the saved result.
"""

import json
from datetime import timedelta
from uuid import UUID

from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.deps import CurrentUser
from app.core.errors import AppError
from app.modules.diary import service as diary_service
from app.modules.explain import service as explain_service
from app.modules.habits import service as habits_service
from app.modules.questionnaire import service as questionnaire_service
from app.modules.questionnaire.service import local_today
from app.scoring.combine import combine
from app.scoring.constants import RESULT_SCORING_VERSION, SHAP_REFERENCE
from app.scoring.shap_explain import explain

_COLS = (
    "id as result_id, assessment_id, checkin_date, q_score, d_score, h_score, habit_parts, "
    "weights_used, final_score, level, scoring_version, created_at"
)


def _json(v):
    return json.loads(v) if isinstance(v, str) else v


def _out(row) -> dict:
    d = dict(row)
    for k in ("q_score", "d_score", "h_score", "final_score"):
        d[k] = None if d[k] is None else float(d[k])
    d["habit_parts"] = {k: float(v) for k, v in _json(d["habit_parts"]).items()}
    d["weights_used"] = {k: float(v) for k, v in _json(d["weights_used"]).items()}
    return d


async def _existing(session: AsyncSession, assessment_id: UUID) -> dict | None:
    row = (
        (
            await session.execute(
                text(f"select {_COLS} from app.analysis_results where assessment_id = :a"),  # noqa: S608
                {"a": assessment_id},
            )
        )
        .mappings()
        .first()
    )
    return _out(row) if row else None


async def create_result(session: AsyncSession, user: CurrentUser, assessment_id: UUID) -> dict:
    saved = await _existing(session, assessment_id)
    if saved is not None:
        return saved  # never recalculated in place (rule 19)

    day = await questionnaire_service.checkin_date_of(session, assessment_id)
    q_part = await questionnaire_service.questionnaire_result(
        session, assessment_id
    )  # 409 if draft
    diary = await diary_service.diary_for_day(session, user.id, day)
    d = diary["d_score"] if diary else None
    habits = await habits_service.habits_for_day(session, user.id, day)
    parts = habits["parts"] if habits else {}
    # H exactly as explain() sees it (the mean of the saved sub-scores).
    h_exact = sum(parts.values()) / len(parts) if parts else None

    combined = combine(float(q_part["q_score"]), d, h_exact)
    expl = explain(
        q_part,
        d,
        parts or None,
        combined["weights_used"],
        SHAP_REFERENCE,
        diary_topics=(diary or {}).get("topics"),
    )
    if abs(expl["final_score_exact"] - combined["final_score_exact"]) > 1e-9:
        raise ArithmeticError("combine() and explain() disagree")  # a bug, never shown as a result

    row = (
        (
            await session.execute(
                text(
                    f"""
                    insert into app.analysis_results
                      (student_id, assessment_id, checkin_date, q_score, d_score, h_score,
                       habit_parts, habit_inputs, weights_used, final_score, level,
                       scoring_version)
                    values (:sid, :aid, :d, :q, :ds, :hs, cast(:hp as jsonb),
                            cast(:hi as jsonb), cast(:w as jsonb), :s, :lvl, :v)
                    returning {_COLS}
                    """  # noqa: S608
                ),
                {
                    "sid": user.id,
                    "aid": assessment_id,
                    "d": day,
                    "q": q_part["q_score"],
                    "ds": d,
                    "hs": habits["h_score"] if habits else None,
                    "hp": json.dumps(parts),
                    "hi": json.dumps(habits["inputs"] if habits else {}),
                    "w": json.dumps(combined["weights_used"]),
                    "s": combined["final_score"],
                    "lvl": combined["level"],
                    "v": RESULT_SCORING_VERSION,
                },
            )
        )
        .mappings()
        .one()
    )
    entry = await diary_service.for_day(session, user.id, day) if diary else None
    await explain_service.save_explanation(
        session,
        result_id=row["result_id"],
        student_id=user.id,
        assessment_id=assessment_id,
        checkin_date=day,
        explanation=expl,
        word_shap=(entry or {}).get("word_shap"),
    )
    # The admin log says only that a check-in finished — no id, no level (rule 14).
    await session.execute(text("select app.log_activity('checkin_finished', 'checkin')"))
    return _out(row)


async def get_result(session: AsyncSession, result_id: UUID) -> dict:
    row = (
        (
            await session.execute(
                text(f"select {_COLS} from app.analysis_results where id = :id"),  # noqa: S608
                {"id": result_id},
            )
        )
        .mappings()
        .first()
    )
    if row is None:
        raise AppError(404, "result_not_found", "Result not found.")
    return _out(row)


async def trends(session: AsyncSession, student_id: UUID, days: int) -> dict:
    """M4 (her 7 / 30-day chart): one point per day = the day's check-in
    (its latest submitted attempt, rule 21b) that has a combined result."""
    rows = (
        await session.execute(
            text(
                """
                select d.checkin_date, r.id as result_id, r.final_score, r.level
                from app.daily_checkins d
                join app.analysis_results r on r.assessment_id = d.assessment_id
                where d.student_id = :sid and d.checkin_date > :since
                order by d.checkin_date
                """
            ),
            {"sid": student_id, "since": local_today() - timedelta(days=days)},
        )
    ).mappings()
    points = [{**r, "final_score": float(r["final_score"])} for r in rows]
    avg = round(sum(p["final_score"] for p in points) / len(points), 2) if points else None
    return {"days": days, "points": points, "average": avg}


async def latest_level(session: AsyncSession, student_id: UUID) -> str | None:
    """The level of the student's latest combined result (for M6 suggestions)."""
    return (
        await session.execute(
            text(
                "select level from app.analysis_results where student_id = :sid "
                "order by checkin_date desc, created_at desc limit 1"
            ),
            {"sid": student_id},
        )
    ).scalar_one_or_none()


async def shared_results(session: AsyncSession, student_id: UUID, limit: int = 30) -> list[dict]:
    """For a counselor: rows are visible ONLY with the student's active consent (RLS)."""
    rows = (
        await session.execute(
            text(
                f"select {_COLS} from app.analysis_results where student_id = :sid "  # noqa: S608
                "order by checkin_date desc, created_at desc limit :n"
            ),
            {"sid": student_id, "n": limit},
        )
    ).mappings()
    return [_out(r) for r in rows]
