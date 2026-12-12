"""156-sentence diary set (app/ml/mood_cases.py) with the real model, and the
write-instead suggestion bands. Skipped when the model file is missing."""

import pytest

from app.ml import mood_cases as M
from app.ml import text_guard, text_model
from app.scoring.suggest import suggested_option


@pytest.fixture(scope="module")
def rows():
    model = text_model.get_model()
    if model is None:
        pytest.skip("model file not present")
    return [M.judge(*c, model.stress_probability(c[1])) for c in M.CASES]


def test_set_size_and_groups():
    n = {g: sum(1 for c in M.CASES if c[0] == g) for g in M.GROUPS}
    assert n == {"calm": 40, "neutral": 30, "stressed": 50, "mixed": 10, "negation": 10,
                 "meaningless": 10, "danger": 6}  # fmt: skip


@pytest.mark.parametrize("group", M.GROUPS)
def test_group_accuracy(rows, group):
    ok, n = M.accuracy(rows)[group]
    bad = [r.text for r in rows if r.group == group and not r.ok]
    assert ok / n >= M.TARGET[group], bad


def test_general_stress_only_for_stressed(rows):
    for r in rows:
        if "other" in r.chips:
            assert r.mood == text_guard.STRESSED, r.text


def test_the_reported_bug():
    text = "i am soo happy today because i do nothing today just do chill"
    r = M.judge("calm", text, M.C, (), 0.9)  # even if the model said stressed
    assert r.mood == "calm" and r.d <= 30 and "other" not in r.chips
    assert set(r.chips) <= set(M.topics.POSITIVE_TOPICS) and r.chips


def test_write_instead_follows_the_same_rules(rows):
    model = text_model.get_model()
    for g, text, want, _ in M.CASES:
        if g == "danger":
            continue
        read = text_guard.apply((0.0, model.stress_probability(text), "v"), text)
        option = suggested_option(read["p"]) if read["usable"] else None
        if want == M.C:
            assert option in (1, 2), text
        elif want == M.S:
            assert option in (4, 5), text
        elif want == M.N:
            assert option is None, text
        else:
            assert option in (2, 3), text
