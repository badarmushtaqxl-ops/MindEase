"""Questionnaire score Q, scored the same way as PSS-10 (MASTER-PLAN §11.1).

    item_score    = answer − 1                         (1…5 → 0…4)
    raw           = sum of the 10 item scores          (0…40)
    Q             = raw / 40 × 100                     (0…100)
    area_score(c) = average item score in area c × 25  (0…100)

No item is reversed: every question is worded in the stress direction.
Pure functions: no database, no network (CLAUDE.md rule 18).
"""

from collections.abc import Mapping

from app.scoring.constants import (
    ANSWER_MAX,
    ANSWER_MIN,
    AREA_SCORE_FACTOR,
    AREAS,
    QUESTIONS_PER_CHECKIN,
    RAW_MAX,
)


def item_score(answer: int) -> int:
    if isinstance(answer, bool) or not isinstance(answer, int):
        raise ValueError(f"answer must be an int, got {answer!r}")
    if not ANSWER_MIN <= answer <= ANSWER_MAX:
        raise ValueError(f"answer must be {ANSWER_MIN}–{ANSWER_MAX}, got {answer}")
    return answer - ANSWER_MIN


def questionnaire_score(answers: Mapping[str, int], areas: Mapping[str, str]) -> dict:
    """answers: question id → option 1–5; areas: question id → area A–F.

    Returns {"raw": 29, "q_score": 72.5,
             "area_scores": {"A": 87.5, ...}, "n_by_area": {"A": 2, ...}}
    with areas in A–F order (only areas that were asked).
    """
    if set(answers) != set(areas):
        raise ValueError("answers and areas must cover the same questions")
    if len(answers) != QUESTIONS_PER_CHECKIN:
        raise ValueError(f"expected {QUESTIONS_PER_CHECKIN} answers, got {len(answers)}")

    items = {qid: item_score(a) for qid, a in answers.items()}
    raw = sum(items.values())

    by_area: dict[str, list[int]] = {}
    for qid, score in items.items():
        area = areas[qid]
        if area not in AREAS:
            raise ValueError(f"unknown area {area!r} for {qid}")
        by_area.setdefault(area, []).append(score)

    ordered = [a for a in AREAS if a in by_area]
    return {
        "raw": raw,
        "q_score": round(raw / RAW_MAX * 100, 2),
        "area_scores": {
            a: round(sum(by_area[a]) / len(by_area[a]) * AREA_SCORE_FACTOR, 2) for a in ordered
        },
        "n_by_area": {a: len(by_area[a]) for a in ordered},
    }
