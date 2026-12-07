"""M3 habits sub-scores (Umayya's curves) and the combined score (SRDS §11.4).
Pure functions (rule 18): same inputs → same numbers, no database."""

import random

import pytest

from app.scoring import constants as C
from app.scoring.combine import combine, weights_for
from app.scoring.habits import h_score, habit_parts, screen_score, sleep_score, steps_score
from app.scoring.shap_explain import explain
from tests.test_shap_explain import AYESHA_Q


@pytest.mark.parametrize(
    "hours, score",
    [
        (0, 100), (2, 100), (3, 100), (4, 95), (5, 90), (6, 50), (6.5, 30),
        (7, 10), (7.5, 10), (8, 10), (9, 20), (10, 30), (10.5, 35), (24, 35),
    ],
)  # fmt: skip
def test_sleep_curve(hours, score):
    assert sleep_score(hours) == pytest.approx(score)


@pytest.mark.parametrize("hours, score", [(0, 10), (2.5, 10), (5.25, 50), (8, 90), (12, 90)])
def test_screen_curve(hours, score):
    assert screen_score(hours) == pytest.approx(score)


@pytest.mark.parametrize(
    "steps, score", [(0, 90), (2000, 90), (6000, 50), (10000, 10), (25000, 10)]
)
def test_steps_curve(steps, score):
    assert steps_score(steps) == pytest.approx(score)


def test_curves_match_umayyas_dart_version_at_her_test_points():
    # legacy/umayya-flutter/lib/config/scoring_config.dart rounds to whole
    # numbers; ours keeps 2 decimals. Same curve, same whole-number result.
    for h in (3.5, 4.2, 5.5, 6.8, 8.6, 9.9):
        dart = round(
            100 if h <= 3 else
            min(100, max(90, 90 + (5 - h) / 2 * 10)) if h < 5 else
            90 - (h - 5) / 2 * 80 if h < 7 else
            10 if h <= 8 else
            10 + (h - 8) / 2 * 20
        )  # fmt: skip
        assert round(sleep_score(h)) == dart


@pytest.mark.parametrize(
    "fn, bad", [(sleep_score, -1), (sleep_score, 25), (screen_score, 30), (steps_score, -5)]
)
def test_out_of_range_inputs_are_refused(fn, bad):
    with pytest.raises(ValueError):
        fn(bad)


def test_skipped_habits_are_left_out_never_zero():
    assert habit_parts(None, None, None) == {}
    assert h_score({}) is None
    parts = habit_parts(5, None, 6000)
    assert parts == {"sleep": 90.0, "steps": 50.0}
    assert h_score(parts) == 70.0  # average of the two present, not of three


def test_all_three_habits_average():
    parts = habit_parts(7.5, 5.25, 2000)
    assert parts == {"sleep": 10.0, "screen": 50.0, "steps": 90.0}
    assert h_score(parts) == 50.0


# ------------------------------------------------------------------ combine


def test_base_weights_are_the_srds_values():
    assert C.BASE_WEIGHTS == {"q": 0.5, "d": 0.3, "h": 0.2}


@pytest.mark.parametrize(
    "q, d, h, final, weights",
    [
        (72.5, 70, 62.5, 69.75, (0.5, 0.3, 0.2)),  # master plan §11.4, Ayesha
        (72.5, None, 62.5, 69.64, (0.5 / 0.7, 0, 0.2 / 0.7)),
        (72.5, 70, None, 71.56, (0.625, 0.375, 0)),
        (72.5, None, None, 72.5, (1, 0, 0)),
    ],
)
def test_rebalancing_table_from_the_master_plan(q, d, h, final, weights):
    r = combine(q, d, h)
    assert r["final_score"] == final
    assert r["weights_used"] == pytest.approx(dict(zip("qdh", weights, strict=True)))
    assert sum(r["weights_used"].values()) == pytest.approx(1.0)


@pytest.mark.parametrize(
    "score, level",
    [(0, "low"), (34.99, "low"), (35.0, "moderate"), (67.49, "moderate"), (67.5, "high"),
     (100, "high")],
)  # fmt: skip
def test_level_edges(score, level):
    assert combine(score, None, None)["level"] == level


def test_missing_parts_never_count_as_zero():
    with_d = combine(40, 90, None)["final_score"]
    assert with_d == pytest.approx(0.625 * 40 + 0.375 * 90, abs=0.005)
    assert combine(40, None, None)["final_score"] == 40  # not 0.5 × 40


@pytest.mark.parametrize("bad", [(-1, None, None), (50, 101, None), (50, None, -0.1)])
def test_combine_refuses_out_of_range(bad):
    with pytest.raises(ValueError):
        combine(*bad)


def test_weights_for_every_combination_sum_to_one():
    for d in (True, False):
        for h in (True, False):
            assert sum(weights_for(d, h).values()) == pytest.approx(1.0)


def test_combine_and_explain_give_the_same_score_on_random_cases():
    """The result route saves combine()'s S and explain()'s φ: they must agree."""
    rng = random.Random(7)
    for _ in range(300):
        d = rng.choice([None, round(rng.uniform(0, 100), 1)])
        parts = habit_parts(
            rng.choice([None, round(rng.uniform(0, 14), 1)]),
            rng.choice([None, round(rng.uniform(0, 14), 2)]),
            rng.choice([None, rng.randint(0, 20000)]),
        )
        h = sum(parts.values()) / len(parts) if parts else None
        c = combine(AYESHA_Q["q_score"], d, h)
        e = explain(AYESHA_Q, d, parts or None, c["weights_used"], C.SHAP_REFERENCE)
        assert e["final_score_exact"] == pytest.approx(c["final_score_exact"], abs=1e-9)
        assert e["level"] == c["level"]
        assert sum(p["phi_exact"] for p in e["pieces"]) == pytest.approx(
            c["final_score_exact"] - e["reference"], abs=1e-9
        )
