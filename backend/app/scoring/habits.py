"""Habit sub-scores and H (Module 3). Pure: no database, no network (rule 18).

The curves are Umayya's (DECISIONS 2026-12-06): 0 = no stress signal,
100 = strongest. Numbers live in app/scoring/constants.py.
"""

from collections.abc import Mapping

from app.scoring import constants as C

HABITS = ("sleep", "screen", "steps")


def _lerp(x: float, x0: float, x1: float, y0: float, y1: float) -> float:
    return y0 + (x - x0) / (x1 - x0) * (y1 - y0)


def sleep_score(hours: float) -> float:
    if not 0 <= hours <= C.SLEEP_HOURS_MAX:
        raise ValueError(f"sleep hours must be 0–{C.SLEEP_HOURS_MAX}, got {hours}")
    very_short, short, good, long_ = C.SLEEP_SCORES
    if hours <= C.SLEEP_VERY_SHORT:
        return very_short
    if hours <= C.SLEEP_SHORT:
        return _lerp(hours, C.SLEEP_VERY_SHORT, C.SLEEP_SHORT, very_short, short)
    if hours < C.SLEEP_GOOD_FROM:
        return _lerp(hours, C.SLEEP_SHORT, C.SLEEP_GOOD_FROM, short, good)
    if hours <= C.SLEEP_GOOD_TO:
        return good
    if hours <= C.SLEEP_LONG:
        return _lerp(hours, C.SLEEP_GOOD_TO, C.SLEEP_LONG, good, long_)
    return C.SLEEP_VERY_LONG_SCORE


def screen_score(hours: float) -> float:
    if not 0 <= hours <= C.SCREEN_HOURS_MAX:
        raise ValueError(f"screen hours must be 0–{C.SCREEN_HOURS_MAX}, got {hours}")
    if hours <= C.SCREEN_LOW_HOURS:
        return C.SCREEN_LOW_SCORE
    if hours >= C.SCREEN_HIGH_HOURS:
        return C.SCREEN_HIGH_SCORE
    return _lerp(
        hours, C.SCREEN_LOW_HOURS, C.SCREEN_HIGH_HOURS, C.SCREEN_LOW_SCORE, C.SCREEN_HIGH_SCORE
    )


def steps_score(steps: int) -> float:
    if not 0 <= steps <= C.STEPS_MAX:
        raise ValueError(f"steps must be 0–{C.STEPS_MAX}, got {steps}")
    if steps <= C.STEPS_LOW:
        return C.STEPS_LOW_SCORE
    if steps >= C.STEPS_HIGH:
        return C.STEPS_HIGH_SCORE
    return _lerp(steps, C.STEPS_LOW, C.STEPS_HIGH, C.STEPS_LOW_SCORE, C.STEPS_HIGH_SCORE)


def habit_parts(
    sleep_hours: float | None, screen_hours: float | None, steps: int | None
) -> dict[str, float]:
    """Sub-scores of the habits that were entered, rounded to 2 decimals.
    A skipped habit (None) is left out — never counted as 0 (FR3.4)."""
    parts: dict[str, float] = {}
    if sleep_hours is not None:
        parts["sleep"] = round(sleep_score(float(sleep_hours)), 2)
    if screen_hours is not None:
        parts["screen"] = round(screen_score(float(screen_hours)), 2)
    if steps is not None:
        parts["steps"] = round(steps_score(int(steps)), 2)
    return parts


def h_score(parts: Mapping[str, float]) -> float | None:
    """H = average of the present sub-scores; None if every habit was skipped."""
    present = [float(parts[k]) for k in HABITS if parts.get(k) is not None]
    return round(sum(present) / len(present), 2) if present else None
