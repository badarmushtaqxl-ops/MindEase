import pytest

from app.scoring.pss10 import item_score, questionnaire_score

AREAS_10 = {  # one per area + 4 extra, like a real check-in
    "Q1": "A", "Q2": "A", "Q11": "B", "Q12": "B", "Q23": "C",
    "Q31": "D", "Q32": "D", "Q41": "E", "Q50": "F", "Q51": "F",
}  # fmt: skip


def test_item_score_is_answer_minus_one():
    assert [item_score(a) for a in (1, 2, 3, 4, 5)] == [0, 1, 2, 3, 4]


@pytest.mark.parametrize("bad", [0, 6, -1, 2.5, "3", None, True])
def test_item_score_rejects_anything_outside_1_to_5(bad):
    with pytest.raises(ValueError):
        item_score(bad)


def test_all_answers_1_give_q_0():
    r = questionnaire_score(dict.fromkeys(AREAS_10, 1), AREAS_10)
    assert r["raw"] == 0
    assert r["q_score"] == 0
    assert set(r["area_scores"].values()) == {0}


def test_all_answers_5_give_q_100():
    r = questionnaire_score(dict.fromkeys(AREAS_10, 5), AREAS_10)
    assert r["raw"] == 40
    assert r["q_score"] == 100
    assert set(r["area_scores"].values()) == {100}


def test_master_plan_example_ayesha_72_5():
    # §11.1: item scores add up to 29 → Q = 72.5; her two area-A items
    # scored 3 and 4 → area A = 87.5.
    answers = {
        "Q1": 4, "Q2": 5,               # A: items 3 + 4
        "Q11": 4, "Q12": 4,             # B: 3 + 3
        "Q23": 4,                       # C: 3
        "Q31": 4, "Q32": 4,             # D: 3 + 3
        "Q41": 4,                       # E: 3
        "Q50": 3, "Q51": 3,             # F: 2 + 2
    }  # fmt: skip
    r = questionnaire_score(answers, AREAS_10)
    assert r["raw"] == 29
    assert r["q_score"] == 72.5
    assert r["area_scores"] == {"A": 87.5, "B": 75, "C": 75, "D": 75, "E": 75, "F": 50}
    assert r["n_by_area"] == {"A": 2, "B": 2, "C": 1, "D": 2, "E": 1, "F": 2}


def test_area_score_is_average_item_times_25():
    areas = dict(AREAS_10)
    answers = dict.fromkeys(areas, 1)
    answers.update({"Q1": 2, "Q2": 3})  # A items 1 and 2 → avg 1.5 → 37.5
    assert questionnaire_score(answers, areas)["area_scores"]["A"] == 37.5


def test_same_inputs_same_score():
    answers = {q: (i % 5) + 1 for i, q in enumerate(AREAS_10)}
    assert questionnaire_score(answers, AREAS_10) == questionnaire_score(answers, AREAS_10)


def test_needs_exactly_ten_answers_matching_the_areas():
    with pytest.raises(ValueError):
        questionnaire_score({"Q1": 3}, {"Q1": "A"})
    missing_one = dict.fromkeys(list(AREAS_10)[:9], 3)
    with pytest.raises(ValueError):
        questionnaire_score(missing_one, AREAS_10)
