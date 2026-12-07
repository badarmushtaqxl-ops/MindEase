"""M5 — exact SHAP for the combined score (MASTER-PLAN §12). Pure tests."""

import random

import numpy as np
import pytest

from app.scoring import explain_texts as T
from app.scoring.shap_explain import diary_words_summary, explain, shap_pieces

AYESHA_Q = {
    "q_score": 72.5,
    "raw": 29,
    "area_scores": {"A": 87.5, "B": 75, "C": 75, "D": 75, "E": 50, "F": 62.5},
    "n_by_area": {"A": 2, "B": 2, "C": 2, "D": 1, "E": 1, "F": 2},
}
AYESHA_H = {"sleep": 50, "screen": 75, "steps": 62.5}
BASE = {"q": 0.5, "d": 0.3, "h": 0.2}


def rebalanced(present):  # §11.4 (M3's combine does this in the app)
    total = sum(w for k, w in BASE.items() if k in present)
    return {k: (w / total if k in present else 0.0) for k, w in BASE.items()}


def phi(e, key):
    return next(p["phi"] for p in e["pieces"] if p["key"] == key)


def test_master_plan_example_ayesha_adds_up_to_19_75():
    e = explain(AYESHA_Q, 70, AYESHA_H, BASE, 50, diary_topics=["exams", "sleep"])
    assert e["final_score"] == 69.75
    assert e["level"] == "high"
    assert e["reference"] == pytest.approx(50)
    assert e["sum_phi"] == pytest.approx(19.75)
    expected = {
        "area_A": 3.75, "area_B": 2.50, "area_C": 2.50, "area_D": 1.25, "area_E": 0.00,
        "area_F": 1.25, "diary": 6.00, "screen": 1.67, "steps": 0.83, "sleep": 0.00,
    }  # fmt: skip
    assert {p["key"]: p["phi"] for p in e["pieces"]} == expected
    # Sorted: biggest push up first; top reasons = diary, studies, mind & body.
    assert [r["key"] for r in e["reasons"]] == ["diary", "area_A", "area_B"]
    assert "exams and sleep" in e["reasons"][0]["text"]


@pytest.mark.parametrize(
    "d, h, present, s",
    [
        (None, AYESHA_H, {"q", "h"}, 69.64),  # no diary
        (70, None, {"q", "d"}, 71.56),  # no habits
        (None, None, {"q"}, 72.5),  # questionnaire only
    ],
)
def test_missing_parts_still_add_up(d, h, present, s):
    e = explain(AYESHA_Q, d, h, rebalanced(present), 50)
    assert e["final_score"] == s
    assert abs(sum(p["phi_exact"] for p in e["pieces"]) - (e["final_score"] - 50)) < 0.006
    # The SAVED result proves the SHAP sum exactly (rule 19): unrounded S is kept.
    assert sum(p["phi_exact"] for p in e["pieces"]) == pytest.approx(
        e["final_score_exact"] - e["reference"], abs=1e-9
    )
    assert round(e["final_score_exact"], 2) == e["final_score"]
    keys = {p["key"] for p in e["pieces"]}
    assert ("diary" in keys) == (d is not None)
    assert bool(keys & {"sleep", "screen", "steps"}) == (h is not None)


def _random_case(rng):
    n = [1] * 6
    for _ in range(4):
        n[rng.randrange(6)] += 1
    areas = {a: rng.choice([0, 12.5, 25, 37.5, 50, 62.5, 75, 87.5, 100]) for a in "ABCDEF"}
    q = round(sum(n[i] / 10 * areas[a] for i, a in enumerate("ABCDEF")), 2)
    q_part = {"q_score": q, "area_scores": areas, "n_by_area": dict(zip("ABCDEF", n, strict=True))}
    d = rng.choice([None, round(rng.uniform(0, 100), 1)])
    h = {
        k: round(rng.uniform(0, 100), 2) for k in ("sleep", "screen", "steps") if rng.random() < 0.7
    }
    present = {"q"} | ({"d"} if d is not None else set()) | ({"h"} if h else set())
    ref = rng.choice([50.0, round(rng.uniform(20, 80), 1)])
    return q_part, d, h or None, rebalanced(present), ref


def test_contributions_always_add_up_to_s_minus_reference():
    rng = random.Random(7)
    for _ in range(500):
        q_part, d, h, w, ref = _random_case(rng)
        pieces, s, s_ref = shap_pieces(q_part, d, h, w, ref)
        assert abs(sum(p["phi"] for p in pieces) - (s - s_ref)) < 1e-9


def test_same_inputs_same_explanation():
    a = explain(AYESHA_Q, 70, AYESHA_H, BASE, 50)
    b = explain(AYESHA_Q, 70, AYESHA_H, BASE, 50)
    assert a == b


def test_matches_the_shap_library():
    """§12.4: our φ equal shap.LinearExplainer's on the same linear function."""
    shap = pytest.importorskip("shap")
    rng = random.Random(3)
    for _ in range(100):
        q_part, d, h, w, ref = _random_case(rng)
        pieces, _, _ = shap_pieces(q_part, d, h, w, ref)
        coef = np.array([p["weight"] for p in pieces])
        x = np.array([[p["value"] for p in pieces]])
        background = np.full((1, len(pieces)), ref)
        explainer = shap.LinearExplainer((coef, 0.0), shap.maskers.Independent(background))
        theirs = explainer.shap_values(x)[0]
        ours = np.array([p["phi"] for p in pieces])
        np.testing.assert_allclose(ours, theirs, atol=0.003)  # 0.003 = rounding of area scores


FORBIDDEN = [
    "diagnos", "depress", "anxiety disorder", "disorder", "illness", "medicine", "medication",
    "caused", "because", "تشخیص", "ڈپریشن", "بیماری", "دوا", "tashkhees", "bimari", "dawa",
]  # fmt: skip


def _all_texts(e):
    out = [e["headline_i18n"], e["helped_i18n"] or {}, e["reference_note_i18n"]]
    out += [r["text_i18n"] for r in e["reasons"]] + [r["action_i18n"] for r in e["reasons"]]
    out += [p["label_i18n"] for p in e["pieces"]]
    return [t for d in out for t in d.values()]


def test_sentences_are_plain_and_never_medical_in_all_languages():
    rng = random.Random(11)
    for _ in range(300):
        e = explain(*_random_case(rng), diary_topics=["exams", "family"])
        for text in _all_texts(e):
            low = text.lower()
            assert not any(word in low for word in FORBIDDEN), text
            assert "{" not in text, text  # every placeholder filled


def test_headlines_per_level():
    high = explain(AYESHA_Q, 70, AYESHA_H, BASE, 50)
    assert high["headline"].startswith("Today's stress is High.")
    assert high["headline_i18n"]["ur"].startswith("آج کا ذہنی دباؤ زیادہ ہے")
    assert high["headline_i18n"]["ur_latn"].startswith("Aaj ka zehni dabao zyada hai")

    calm_q = {"q_score": 10, "area_scores": dict.fromkeys("ABCDEF", 10),
              "n_by_area": {"A": 2, "B": 2, "C": 2, "D": 2, "E": 1, "F": 1}}  # fmt: skip
    low = explain(calm_q, 20, {"sleep": 0}, BASE, 50)
    assert low["level"] == "low"
    assert "helped the most" in low["headline"]
    assert low["reasons"] == []  # nothing added stress

    mixed = explain(AYESHA_Q, 70, {"sleep": 0}, BASE, 50)
    assert mixed["helped"] == "Your sleep helped keep your stress lower today."
    assert mixed["helped_i18n"]["ur_latn"].startswith("Aap ki neend ne")


def test_diary_words_at_most_five_biggest_effect_first():
    ws = {
        "up": [{"word": w, "value": v} for w, v in [("exam", 1.2), ("tension", 0.9), ("neend", 0.5),
                                                     ("paper", 0.4), ("nahi", 0.3)]],
        "down": [{"word": "shukar", "value": -1.0}, {"word": "acha", "value": -0.2}],
    }  # fmt: skip
    out = diary_words_summary(ws)
    assert [w["word"] for w in out["words"]] == ["exam", "shukar", "tension", "neend", "paper"]
    assert out["raised_line_i18n"]["en"] == (
        "Words like 'exam', 'tension', 'neend' made the diary sound more stressed."
    )
    assert out["lowered_line_i18n"]["en"] == "Words like 'shukar' made it sound calmer."
    assert diary_words_summary(None)["words"] == []


def test_every_piece_has_text_in_three_languages():
    for table in (T.LABEL, T.SHORT):
        for key, texts in table.items():
            assert set(texts) == set(T.LANGS), key
    for key, (sentence, action) in T.REASON.items():
        assert set(sentence) == set(action) == set(T.LANGS), key
