import random
from collections import Counter

import pytest

from app.modules.questionnaire.bank import read_questions
from app.modules.questionnaire.picking import BankTooSmall, pick_questions, seen_in_cycle
from app.scoring.constants import AREAS

BANK = [(q.id, q.area) for q in read_questions() if q.active]
AREA_OF = dict(BANK)


def _check(picked, previous=()):
    assert len(picked) == 10
    assert len(set(picked)) == 10, "no question twice"
    assert {AREA_OF[q] for q in picked} == set(AREAS), "all six areas covered"
    assert len(set(picked) & set(previous)) <= 3, "at most 3 repeats"


def test_bank_is_the_full_60():
    assert len(BANK) == 60


@pytest.mark.parametrize("seed", range(300))
def test_rules_hold_for_first_checkin(seed):
    _check(pick_questions(BANK, set(), random.Random(seed)))


@pytest.mark.parametrize("seed", range(300))
def test_rules_hold_with_previous_checkin(seed):
    rng = random.Random(seed)
    previous = pick_questions(BANK, set(), rng)
    _check(pick_questions(BANK, previous, rng), previous)


def test_worst_case_previous_still_max_3_repeats():
    # previous holds every question of the small area C (8) + 2 more: the area
    # pick for C must be a repeat, the swaps must fix the rest.
    previous = [q for q, a in BANK if a == "C"] + ["Q1", "Q11"]
    for seed in range(300):
        _check(pick_questions(BANK, previous, random.Random(seed)), previous)


def test_every_question_can_be_picked_and_order_is_shuffled():
    rng = random.Random(1)
    seen = Counter()
    first_positions = Counter()
    for _ in range(2000):
        picked = pick_questions(BANK, set(), rng)
        seen.update(picked)
        first_positions[AREA_OF[picked[0]]] += 1
    assert set(seen) == set(AREA_OF), "all 60 questions get picked over time"
    # Without shuffling, position 1 would always be area A.
    assert len(first_positions) == 6


def test_same_seed_same_pick():
    assert pick_questions(BANK, set(), random.Random(7)) == pick_questions(
        list(reversed(BANK)), set(), random.Random(7)
    )


def test_bank_without_an_area_is_refused():
    no_f = [(q, a) for q, a in BANK if a != "F"]
    with pytest.raises(BankTooSmall):
        pick_questions(no_f, set(), random.Random(0))


def test_tiny_bank_is_refused():
    one_each = [(f"Q{i}", a) for i, a in enumerate(AREAS, start=1)]
    with pytest.raises(BankTooSmall):
        pick_questions(one_each, set(), random.Random(0))


def test_seen_in_cycle_stops_when_the_bank_was_completed():
    ids = [f"Q{i}" for i in range(1, 7)]
    assert seen_in_cycle([], ids) == set()
    assert seen_in_cycle([{"Q1", "Q2"}, {"Q3"}], ids) == {"Q1", "Q2", "Q3"}
    # newest first: {Q5,Q6} + {Q3,Q4} + {Q1,Q2} would complete the bank → that
    # oldest set belongs to the previous cycle.
    assert seen_in_cycle([{"Q5", "Q6"}, {"Q3", "Q4"}, {"Q1", "Q2"}], ids) == {
        "Q3",
        "Q4",
        "Q5",
        "Q6",
    }


@pytest.mark.parametrize("seed", range(200))
def test_rotation_shows_all_questions_within_7_checkins(seed):
    rng = random.Random(seed)
    ids = [qid for qid, _ in BANK]
    history: list[set[str]] = []
    shown: set[str] = set()
    for _ in range(7):
        previous = history[0] if history else set()
        picked = pick_questions(BANK, previous, rng, seen_in_cycle(history, ids))
        _check(picked, previous)
        history.insert(0, set(picked))
        shown |= set(picked)
    assert shown == set(ids)


def test_unseen_questions_are_preferred():
    seen = {qid for qid, _ in BANK} - {"Q1", "Q11", "Q23", "Q31", "Q41", "Q50"}
    picked = pick_questions(BANK, set(), random.Random(3), seen)
    assert {"Q1", "Q11", "Q23", "Q31", "Q41", "Q50"} <= set(picked)
