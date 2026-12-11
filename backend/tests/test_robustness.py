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
    [
        "not stressed",
        "no tension",
        "koi pareshani nahi",
        "tension nahi hai",
        "پریشانی نہیں",
        "I wasn't worried at all",
    ],
)
def test_negation_caps_p(text):
    assert text_guard.adjust(0.9, text) == (text_guard.CALM_CAP, "negation")


def test_koi_alone_is_not_negation():
    assert text_guard.adjust(0.3, "koi tension hai")[0] == text_guard.STRESS_FLOOR


def test_unnegated_stress_word_lifts_p_only_when_low():
    assert text_guard.adjust(0.2, "bohat dabao hai")[1] == "stress_words"
    assert text_guard.adjust(0.9, "so stressed") == (0.9, None)
    assert text_guard.adjust(0.5, "went to class") == (0.5, None)


@pytest.mark.parametrize(
    ("p", "text", "ok"),
    [
        (0.2, "ok", False),
        (0.2, "hmm ok", False),
        (0.3, "no tension", True),  # a stress word counts even if short
        (0.5, "went to class today", False),  # short and unsure
        (0.3, "went to class today", True),
        (0.5, "one two three four five six seven eight", True),  # long enough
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
