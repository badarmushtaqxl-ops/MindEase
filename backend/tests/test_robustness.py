"""Robustness set (DECISIONS 2026-12-12): guards alone, then with the real model."""

import pytest

from app.ml import robustness, text_guard, text_model


@pytest.mark.parametrize(
    ("text", "n"),
    [("ok", 1), ("123", 0), ("😭😭", 0), ("aaaa", 0), ("I am fine", 2), ("آج کوئی بات", 3)],
)
def test_real_words(text, n):
    assert text_guard.real_words(text) == n


@pytest.mark.parametrize(
    "text",
    ["not stressed", "no tension", "koi pareshani nahi", "tension nahi hai", "پریشانی نہیں",
     "I wasn't worried at all", "i am soo happy today because i do nothing today just do chill"],
)  # fmt: skip
def test_calm_cues_cap_p(text):
    assert text_guard.read(0.9, text)[:2] == (text_guard.CALM_CAP, text_guard.CALM)


@pytest.mark.parametrize("text", ["koi tension hai", "not happy at all", "khush nahi hoon"])
def test_stress_cues_lift_p(text):
    assert text_guard.read(0.2, text)[:2] == (text_guard.STRESS_FLOOR, text_guard.STRESSED)


def test_negation_stops_at_a_clause_boundary():
    # "not" belongs to the first clause; "stressed" is real stress
    assert text_guard.read(0.2, "not today, but I am stressed")[1] == text_guard.STRESSED


def test_no_cues_is_an_ordinary_day_unless_the_model_is_sure():
    assert text_guard.read(0.2, "went to class and had lunch")[:2] == (0.35, text_guard.ORDINARY)
    assert text_guard.read(0.5, "went to class and had lunch")[:2] == (0.5, text_guard.ORDINARY)
    assert text_guard.read(0.8, "went to class and had lunch")[1] == text_guard.STRESSED


@pytest.mark.parametrize(
    ("p", "text", "ok"),
    [
        (0.2, "ok", False),
        (0.2, "hmm ok", False),
        (0.3, "no tension", True),  # a cue word counts even if short
        (0.3, "happy", True),
        (0.5, "went to class", False),  # short, no cue, unsure
        (0.3, "went to class", True),
        (0.5, "went to class and had lunch", True),  # 5 words: an ordinary day
        (0.3, "😭😭😭", False),  # emoji alone are not words
    ],
)
def test_usable(p, text, ok):
    assert text_guard.usable(p, text) is ok


def test_apply_none_when_model_missing():
    assert text_guard.apply(None, "anything") is None


def test_apply_leaves_d_out_for_short_text():
    out = text_guard.apply((27.0, 0.27, "v1"), "123")
    assert out["d"] is None and out["usable"] is False and out["version"] == "v1"


def test_rejects_have_clear_messages():
    rows = [robustness.run_case(*c, lambda _t: 0.5) for c in robustness.CASES if c[2] == "reject"]
    assert rows and all(r.ok for r in rows)


@pytest.mark.parametrize("case", robustness.CASES, ids=[c[0] for c in robustness.CASES])
def test_real_model_robustness(case):
    model = text_model.get_model()
    if model is None:
        pytest.skip("model file not present")
    row = robustness.run_case(*case, model.stress_probability)
    assert row.ok, row


def test_clear_message_for_too_long_and_empty():
    from app.core.errors import _clear_message

    long = [{"type": "string_too_long", "loc": ("body", "text"), "ctx": {"max_length": 5000}}]
    assert _clear_message(long, ["body.text"]) == "The text is too long: at most 5000 characters."
    empty = [{"type": "string_too_short", "loc": ("body", "text"), "ctx": {"min_length": 1}}]
    assert "empty" in _clear_message(empty, ["body.text"])
    two = long + empty
    assert _clear_message(two, ["body.text", "body.x"]).startswith("Invalid fields")
