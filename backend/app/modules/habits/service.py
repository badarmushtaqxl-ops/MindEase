"""M3 habits (Umayya): save / read one day's sleep, screen time and steps.
Sub-scores and H come from app/scoring/habits.py (pure)."""

from datetime import date, timedelta
from uuid import UUID

from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.deps import CurrentUser
from app.core.errors import AppError
from app.modules.questionnaire.service import local_today
from app.scoring.habits import h_score, habit_parts

EDIT_DAYS = 7  # habits can be entered for today and the 6 days before
_COLS = "log_date, sleep_hours, screen_hours, steps, source"


def _row(r) -> dict:
    d = dict(r)
    for k in ("sleep_hours", "screen_hours"):
        d[k] = None if d[k] is None else float(d[k])
    parts = habit_parts(d["sleep_hours"], d["screen_hours"], d["steps"])
    return {**d, "parts": parts, "h_score": h_score(parts)}


def _check_day(day: date) -> None:
    today = local_today()
    if day > today:
        raise AppError(422, "habit_future_day", "Habits cannot be entered for a future day.")
    if day <= today - timedelta(days=EDIT_DAYS):
        raise AppError(409, "habit_day_locked", "Habits can be changed for the last 7 days only.")


async def save(session: AsyncSession, user: CurrentUser, day: date, body) -> dict:
    _check_day(day)
    row = (
        (
            await session.execute(
                text(
                    f"""
                    insert into app.habit_logs
                      (student_id, log_date, sleep_hours, screen_hours, steps, source)
                    values (:sid, :d, :sleep, :screen, :steps, :source)
                    on conflict (student_id, log_date) do update set
                      sleep_hours = excluded.sleep_hours, screen_hours = excluded.screen_hours,
                      steps = excluded.steps, source = excluded.source
                    returning {_COLS}
                    """  # noqa: S608
                ),
                {
                    "sid": user.id,
                    "d": day,
                    "sleep": body.sleep_hours,
                    "screen": body.screen_hours,
                    "steps": body.steps,
                    "source": body.source,
                },
            )
        )
        .mappings()
        .one()
    )
    return _row(row)


async def get(session: AsyncSession, student_id: UUID, day: date) -> dict | None:
    row = (
        (
            await session.execute(
                text(
                    f"select {_COLS} from app.habit_logs "  # noqa: S608
                    "where student_id = :sid and log_date = :d"
                ),
                {"sid": student_id, "d": day},
            )
        )
        .mappings()
        .first()
    )
    return _row(row) if row else None


async def recent(session: AsyncSession, student_id: UUID, days: int) -> list[dict]:
    rows = (
        await session.execute(
            text(
                f"select {_COLS} from app.habit_logs "  # noqa: S608
                "where student_id = :sid and log_date > :since order by log_date desc"
            ),
            {"sid": student_id, "since": local_today() - timedelta(days=days)},
        )
    ).mappings()
    return [_row(r) for r in rows]


async def habits_for_day(session: AsyncSession, student_id: UUID, day: date) -> dict | None:
    """Contract (docs/TWO-DAY-PLAN.md) for the combined result:

    {"h_score": 62.5, "parts": {"sleep": 50, "screen": 75, "steps": 62.5},
     "inputs": {"sleep_hours": 5.0, "screen_hours": 8.0, "steps": 3000}}
    or None if no habit was entered that day.
    """
    day_row = await get(session, student_id, day)
    if day_row is None or not day_row["parts"]:
        return None
    return {
        "h_score": day_row["h_score"],
        "parts": day_row["parts"],
        "inputs": {k: day_row[k] for k in ("sleep_hours", "screen_hours", "steps")},
    }
