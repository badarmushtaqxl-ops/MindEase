"""M1 — questionnaire check-in (MASTER-PLAN §11.1, contract in docs/TWO-DAY-PLAN.md).

Every function gets the request's RLS session (role `authenticated`, the
student's claims set), so the database itself only shows the student's own
rows — "not yours" and "does not exist" both come back as 404.
"""

import json
import logging
import random
from datetime import date, datetime
from uuid import UUID
from zoneinfo import ZoneInfo

from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from app.ai import safety
from app.core.config import get_settings
from app.core.deps import CurrentUser
from app.core.errors import AppError
from app.ml import text_model
from app.modules.questionnaire.picking import pick_questions
from app.scoring import pss10
from app.scoring.constants import (
    QUESTIONNAIRE_SCORING_VERSION,
    QUESTIONS_PER_CHECKIN,
    SUGGESTIONS_PER_CHECKIN,
)
from app.scoring.levels import level_for
from app.scoring.suggest import suggested_option

log = logging.getLogger(__name__)

_rng = random.SystemRandom()


def local_today() -> date:
    return datetime.now(ZoneInfo(get_settings().app_timezone)).date()


def _not_found() -> AppError:
    return AppError(404, "checkin_not_found", "Check-in not found.")


async def _assessment(session: AsyncSession, assessment_id: UUID):
    sql = "select id, status, language from app.assessments where id = :id"
    row = (await session.execute(text(sql), {"id": assessment_id})).mappings().first()
    if row is None:
        raise _not_found()
    return row


async def _previous_question_ids(session: AsyncSession, student_id: UUID, today: date) -> set[str]:
    rows = await session.execute(
        text(
            """
            select aq.question_id
            from app.assessment_questions aq
            where aq.assessment_id = (
              select a.id from app.assessments a
              where a.student_id = :sid and a.checkin_date < :today
              order by a.checkin_date desc
              limit 1
            )
            """
        ),
        {"sid": student_id, "today": today},
    )
    return {r[0] for r in rows}


async def _create_today(session: AsyncSession, user: CurrentUser, today: date) -> UUID:
    bank = [
        (r[0], r[1])
        for r in await session.execute(
            text("select id, area from app.question_bank where active order by id")
        )
    ]
    if not bank:
        raise AppError(503, "question_bank_empty", "Questions are not loaded yet.")
    previous = await _previous_question_ids(session, user.id, today)
    picked = pick_questions(bank, previous, _rng)
    area_of = dict(bank)

    new_id = (
        await session.execute(
            text(
                """
                insert into app.assessments (student_id, checkin_date, language)
                values (:sid, :today, :lang)
                on conflict (student_id, checkin_date) do nothing
                returning id
                """
            ),
            {"sid": user.id, "today": today, "lang": user.preferred_language},
        )
    ).scalar_one_or_none()
    if new_id is None:
        # Another request created today's check-in at the same moment: use that one.
        return (
            await session.execute(
                text(
                    "select id from app.assessments where student_id = :sid and checkin_date = :d"
                ),
                {"sid": user.id, "d": today},
            )
        ).scalar_one()

    await session.execute(
        text(
            """
            insert into app.assessment_questions
              (assessment_id, student_id, position, question_id, area)
            values (:aid, :sid, :pos, :qid, :area)
            """
        ),
        [
            {"aid": new_id, "sid": user.id, "pos": pos, "qid": qid, "area": area_of[qid]}
            for pos, qid in enumerate(picked, start=1)
        ],
    )
    return new_id


async def start_today(session: AsyncSession, user: CurrentUser) -> dict:
    """Today's check-in: created with 10 freshly picked questions, or the
    unfinished one resumed (same questions, answers kept)."""
    today = local_today()
    existing = (
        (
            await session.execute(
                text(
                    "select id, status from app.assessments "
                    "where student_id = :sid and checkin_date = :d"
                ),
                {"sid": user.id, "d": today},
            )
        )
        .mappings()
        .first()
    )
    if existing and existing["status"] == "submitted":
        raise AppError(409, "already_checked_in", "You have already checked in today.")
    assessment_id = existing["id"] if existing else await _create_today(session, user, today)

    head = await _assessment(session, assessment_id)
    questions = (
        await session.execute(
            text(
                """
                select aq.position, aq.question_id, aq.area,
                       qb.text_en, qb.text_ur, qb.text_ur_latn
                from app.assessment_questions aq
                join app.question_bank qb on qb.id = aq.question_id
                where aq.assessment_id = :aid
                order by aq.position
                """
            ),
            {"aid": assessment_id},
        )
    ).mappings()
    options = (
        await session.execute(
            text(
                "select value, label_en, label_ur, label_ur_latn "
                "from app.answer_options order by value"
            )
        )
    ).mappings()
    answers = (
        await session.execute(
            text(
                "select question_id, confirmed_option, written_text from app.assessment_answers "
                "where assessment_id = :aid"
            ),
            {"aid": assessment_id},
        )
    ).all()  # a list: it is read twice below
    return {
        "assessment_id": assessment_id,
        "checkin_date": today,
        "status": "draft",
        "language": head["language"],
        "questions": [
            {
                "position": q["position"],
                "question_id": q["question_id"],
                "area": q["area"],
                "text": {"en": q["text_en"], "ur": q["text_ur"], "ur_latn": q["text_ur_latn"]},
            }
            for q in questions
        ],
        "answer_options": [
            {
                "value": o["value"],
                "label": {"en": o["label_en"], "ur": o["label_ur"], "ur_latn": o["label_ur_latn"]},
            }
            for o in options
        ],
        "answers": {r[0]: r[1] for r in answers},
        "written": {r[0]: r[2] for r in answers if r[2]},
    }


async def save_answer(
    session: AsyncSession,
    user: CurrentUser,
    assessment_id: UUID,
    question_id: str,
    option: int,
    shown_language: str | None,
    written_text: str | None = None,
) -> dict:
    head = await _assessment(session, assessment_id)
    if head["status"] != "draft":
        raise AppError(409, "already_submitted", "This check-in is already submitted.")
    picked = (
        await session.execute(
            text(
                "select 1 from app.assessment_questions "
                "where assessment_id = :aid and question_id = :qid"
            ),
            {"aid": assessment_id, "qid": question_id},
        )
    ).first()
    if picked is None:
        raise AppError(
            404, "question_not_in_checkin", "This question is not part of this check-in."
        )

    written = (written_text or "").strip() or None
    suggested = None
    if written:
        # The suggestion is worked out again HERE, not taken from the app, so
        # "how often students change it" (§15 M1) cannot be faked.
        if safety.check(written).flag:
            log.info("safety_help_shown module=questionnaire")  # never the text
        suggested = await suggest_for(written)
    await session.execute(
        text(
            """
            insert into app.assessment_answers
              (assessment_id, student_id, question_id, shown_language, answer_type,
               written_text, ai_suggested_option, confirmed_option, changed_by_student)
            values (:aid, :sid, :qid, :lang, :type, :written, :suggested, :opt, :changed)
            on conflict (assessment_id, question_id) do update set
              shown_language      = excluded.shown_language,
              answer_type         = excluded.answer_type,
              written_text        = excluded.written_text,
              ai_suggested_option = excluded.ai_suggested_option,
              confirmed_option    = excluded.confirmed_option,
              changed_by_student  = excluded.changed_by_student
            """
        ),
        {
            "aid": assessment_id,
            "sid": user.id,
            "qid": question_id,
            "lang": shown_language or head["language"],
            "type": "written" if written else "option",
            "written": written,
            "suggested": suggested,
            "opt": option,
            "changed": suggested is not None and suggested != option,
        },
    )
    answered = (
        await session.execute(
            text("select count(*) from app.assessment_answers where assessment_id = :aid"),
            {"aid": assessment_id},
        )
    ).scalar_one()
    return {
        "assessment_id": assessment_id,
        "question_id": question_id,
        "option": option,
        "answered": answered,
        "total": QUESTIONS_PER_CHECKIN,
    }


async def suggest_for(written: str) -> int | None:
    """Option 1–5 from our trained text model, or None if it is unavailable."""
    scored = await text_model.diary_score(written)  # (D, p, version) with timeout
    return suggested_option(scored[1]) if scored else None


async def suggest(
    session: AsyncSession, assessment_id: UUID, question_id: str, written: str
) -> dict:
    """Safety keywords FIRST (rule 3), then the suggestion. Saves nothing: the
    student must Confirm or Change, then PUT …/answers/{qid} saves it."""
    head = await _assessment(session, assessment_id)
    if head["status"] != "draft":
        raise AppError(409, "already_submitted", "This check-in is already submitted.")
    flag = safety.check(written).flag  # always, even after the limit
    if flag:
        log.info("safety_help_shown module=questionnaire")
    # Rate limit (§9.6): count this suggestion, atomically, up to the maximum.
    counted = (
        await session.execute(
            text(
                "update app.assessments set suggestions_used = suggestions_used + 1 "
                "where id = :id and suggestions_used < :max returning suggestions_used"
            ),
            {"id": assessment_id, "max": SUGGESTIONS_PER_CHECKIN},
        )
    ).first()
    if counted is None:
        return {
            "safety_flag": flag,
            "suggested_option": None,
            "model_version": None,
            "limit_reached": True,
        }
    scored = await text_model.diary_score(written)
    return {
        "safety_flag": flag,
        "suggested_option": suggested_option(scored[1]) if scored else None,
        "model_version": scored[2] if scored else None,
        "limit_reached": False,
    }


async def submit(session: AsyncSession, assessment_id: UUID, self_rating: int | None) -> dict:
    """Score and lock the check-in, all in the request's one transaction."""
    head = await _assessment(session, assessment_id)
    if head["status"] != "draft":
        raise AppError(409, "already_submitted", "This check-in is already submitted.")
    # Lock it so two submits at once cannot both score it. FOR UPDATE follows
    # the update policy (drafts only): if the other submit won, the row is gone.
    locked = (
        await session.execute(
            text("select 1 from app.assessments where id = :id and status = 'draft' for update"),
            {"id": assessment_id},
        )
    ).first()
    if locked is None:
        raise AppError(409, "already_submitted", "This check-in is already submitted.")

    rows = (
        (
            await session.execute(
                text(
                    """
                select aq.question_id, aq.area, aa.confirmed_option
                from app.assessment_questions aq
                left join app.assessment_answers aa
                  on aa.assessment_id = aq.assessment_id and aa.question_id = aq.question_id
                where aq.assessment_id = :aid
                """
                ),
                {"aid": assessment_id},
            )
        )
        .mappings()
        .all()
    )
    missing = [r["question_id"] for r in rows if r["confirmed_option"] is None]
    if missing or len(rows) != QUESTIONS_PER_CHECKIN:
        raise AppError(
            400,
            "answers_missing",
            f"Please answer all {QUESTIONS_PER_CHECKIN} questions ({len(missing)} left).",
        )

    score = pss10.questionnaire_score(
        {r["question_id"]: r["confirmed_option"] for r in rows},
        {r["question_id"]: r["area"] for r in rows},
    )
    await session.execute(
        text(
            """
            update app.assessments set
              status = 'submitted',
              raw = :raw,
              q_score = :q,
              area_scores = cast(:areas as jsonb),
              self_rating = :self_rating,
              scoring_version = :version,
              submitted_at = now()
            where id = :aid
            """
        ),
        {
            "aid": assessment_id,
            "raw": score["raw"],
            "q": score["q_score"],
            "areas": json.dumps(score["area_scores"]),
            "self_rating": self_rating,
            "version": QUESTIONNAIRE_SCORING_VERSION,
        },
    )
    return {
        "assessment_id": assessment_id,
        "status": "submitted",
        "level": level_for(score["q_score"]),
        **score,
    }


async def today_status(session: AsyncSession, user: CurrentUser) -> dict:
    """Read-only: has the student started / finished today's check-in?
    Creates nothing (the start screen calls this on every open)."""
    today = local_today()
    row = (
        (
            await session.execute(
                text(
                    """
                    select a.id, a.status,
                           (select count(*) from app.assessment_answers aa
                            where aa.assessment_id = a.id) as answered
                    from app.assessments a
                    where a.student_id = :sid and a.checkin_date = :d
                    """
                ),
                {"sid": user.id, "d": today},
            )
        )
        .mappings()
        .first()
    )
    return {
        "checkin_date": today,
        "status": row["status"] if row else "not_started",
        "assessment_id": row["id"] if row else None,
        "answered": int(row["answered"]) if row else 0,
        "total": QUESTIONS_PER_CHECKIN,
    }


async def questionnaire_view(session: AsyncSession, assessment_id: UUID) -> dict:
    """The saved questionnaire result plus the level its Q alone would give.
    Only for the placeholder result screen until M3's combined result exists."""
    result = await questionnaire_result(session, assessment_id)
    return {"assessment_id": assessment_id, "level": level_for(result["q_score"]), **result}


async def questionnaire_result(session: AsyncSession, assessment_id: UUID) -> dict:
    """The saved questionnaire part of a submitted check-in (contract, TWO-DAY-PLAN):

        {"q_score": 72.5, "raw": 29,
         "area_scores": {"A": 87.5, "B": 75, ...},
         "n_by_area":   {"A": 2, "B": 2, ...}}

    Read exactly as saved — never recalculated (CLAUDE.md rule 19).
    Raises AppError 404 if not found / not the student's, 409 if not submitted.
    """
    row = (
        (
            await session.execute(
                text(
                    "select status, raw, q_score, area_scores from app.assessments where id = :id"
                ),
                {"id": assessment_id},
            )
        )
        .mappings()
        .first()
    )
    if row is None:
        raise _not_found()
    if row["status"] != "submitted":
        raise AppError(409, "checkin_not_submitted", "This check-in is not submitted yet.")

    counts = await session.execute(
        text(
            "select area, count(*) from app.assessment_questions "
            "where assessment_id = :aid group by area order by area"
        ),
        {"aid": assessment_id},
    )
    areas = row["area_scores"]
    if isinstance(areas, str):  # asyncpg returns jsonb as text
        areas = json.loads(areas)
    return {
        "q_score": float(row["q_score"]),
        "raw": int(row["raw"]),
        "area_scores": {k: float(v) for k, v in areas.items()},
        "n_by_area": {r[0]: int(r[1]) for r in counts},
    }
