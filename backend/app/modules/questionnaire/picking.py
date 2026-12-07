"""Which 10 questions a student sees (MASTER-PLAN §11.1). Pure: the caller
passes the bank, the previous check-in's ids and the random generator.

    1 random question from each of the 6 areas             → 6
    4 more random questions from all the remaining items    → 10
    more than 3 repeats from the previous check-in → swap the repeats
        (extra ones first, then area ones within the same area)
    shuffle the order

Rotation (DECISIONS 2026-12-01): every random choice above is made first among
the questions the student has NOT seen yet in the current cycle (a cycle ends
when the student has seen all 60). So a student meets every question within a
few check-ins, and still gets a random, different mix each time.
"""

import random
from collections.abc import Collection, Iterable

from app.scoring.constants import (
    AREAS,
    EXTRA_QUESTIONS,
    MAX_REPEATS_FROM_PREVIOUS,
    QUESTIONS_PER_CHECKIN,
)


class BankTooSmall(ValueError):
    pass


def seen_in_cycle(history: Iterable[Collection[str]], bank_ids: Collection[str]) -> set[str]:
    """history: the question ids of the student's check-ins, NEWEST first.
    Returns the ids seen since the student last saw the whole bank."""
    bank = set(bank_ids)
    seen: set[str] = set()
    for ids in history:
        if (seen | (set(ids) & bank)) >= bank:
            break  # this check-in completed the previous cycle
        seen |= set(ids) & bank
    return seen


def _prefer(pool: list[str], seen: set[str]) -> list[str]:
    """The not-yet-seen part of pool, or the whole pool if all were seen."""
    unseen = [q for q in pool if q not in seen]
    return unseen or pool


def pick_questions(
    bank: Iterable[tuple[str, str]],
    previous: Collection[str],
    rng: random.Random,
    seen: Collection[str] = (),
) -> list[str]:
    """bank: (question id, area) of every ACTIVE question; previous: the ids of
    the student's last check-in; seen: ids seen in the current cycle
    (seen_in_cycle). Returns 10 ids in the order they are shown."""
    by_area: dict[str, list[str]] = {a: [] for a in AREAS}
    for qid, area in sorted(set(bank)):
        if area not in by_area:
            raise ValueError(f"unknown area {area!r} for {qid}")
        by_area[area].append(qid)

    missing = [a for a, ids in by_area.items() if not ids]
    if missing:
        raise BankTooSmall(f"no active question in area(s) {missing}")
    all_ids = [qid for ids in by_area.values() for qid in ids]
    if len(all_ids) < QUESTIONS_PER_CHECKIN:
        raise BankTooSmall(f"only {len(all_ids)} active questions")

    area_of = {qid: area for area, ids in by_area.items() for qid in ids}
    prev = set(previous)

    seen_set = set(seen)

    # 1 per area, then 4 extra from everything not chosen yet — unseen first.
    area_picks = [rng.choice(_prefer(by_area[a], seen_set)) for a in AREAS]
    rest = [qid for qid in all_ids if qid not in area_picks]
    unseen_rest = [q for q in rest if q not in seen_set]
    if len(unseen_rest) >= EXTRA_QUESTIONS:
        extra_picks = rng.sample(unseen_rest, EXTRA_QUESTIONS)
    else:
        others = [q for q in rest if q in seen_set]
        extra_picks = unseen_rest + rng.sample(others, EXTRA_QUESTIONS - len(unseen_rest))

    # Too many repeats → swap repeated ones for fresh ones. Extra picks may be
    # replaced by any fresh question; area picks only by one from the same
    # area, so all six areas stay covered.
    chosen = set(area_picks) | set(extra_picks)
    repeats = len(chosen & prev)
    slots = [("extra", i) for i in range(len(extra_picks))] + [
        ("area", i) for i in range(len(area_picks))
    ]
    for kind, i in slots:
        if repeats <= MAX_REPEATS_FROM_PREVIOUS:
            break
        current = extra_picks[i] if kind == "extra" else area_picks[i]
        if current not in prev:
            continue
        pool = all_ids if kind == "extra" else by_area[area_of[current]]
        fresh = [q for q in pool if q not in chosen and q not in prev]
        if not fresh:
            continue
        new = rng.choice(_prefer(fresh, seen_set))
        if kind == "extra":
            extra_picks[i] = new
        else:
            area_picks[i] = new
        chosen.discard(current)
        chosen.add(new)
        repeats -= 1

    picked = area_picks + extra_picks
    rng.shuffle(picked)
    return picked
