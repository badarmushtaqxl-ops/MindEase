"""Word-level SHAP for the diary (MASTER-PLAN §12.5). A tiny model trained in
the test (no model file needed). Made-up sentences only."""

import asyncio

import numpy as np
import pytest
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.pipeline import FeatureUnion, make_pipeline

from app.ml import text_model
from app.ml.text_model import StressTextModel
from app.modules.diary import service as diary_service

STRESS = ["exam tension neend nahi", "paper kal tension", "deadline stress exam",
          "fees nahi tension", "exam paper neend kam"] * 4  # fmt: skip
CALM = ["acha din shukar", "dost ke saath chai acha", "shukar sab theek",
        "aaram kiya acha", "family dinner acha shukar"] * 4  # fmt: skip


@pytest.fixture(scope="module")
def toy():
    features = FeatureUnion(
        [
            ("word", TfidfVectorizer(ngram_range=(1, 2))),
            ("char", TfidfVectorizer(analyzer="char_wb", ngram_range=(2, 4))),
        ]
    )
    pipe = make_pipeline(features, LogisticRegression(C=5)).fit(
        STRESS + CALM, [1] * len(STRESS) + [0] * len(CALM)
    )
    bg = np.asarray(features.transform(STRESS + CALM).mean(axis=0)).ravel()
    return StressTextModel(
        {"version": "toy", "kind": "tfidf_lr", "model": pipe, "background_mean": bg}
    )


def test_stress_words_raise_and_calm_words_lower(toy):
    words = dict(toy.word_contributions("Exam tension, but acha din."))
    assert words["Exam"] > 0 and words["tension"] > 0
    assert words["acha"] < 0 and words["din."[:3]] < 0
    assert "but" not in words  # little words are never shown


def test_feature_values_are_exact_linear_shap(toy):
    """Σ over ALL features of w·(x − mean) = logit(x) − logit(mean), and each
    value equals shap.LinearExplainer's."""
    features, clf = toy._model.steps[0][1], toy._model.steps[-1][1]
    x = features.transform(["exam tension aur acha din"]).toarray()[0]
    phi = clf.coef_[0] * (x - toy._background)
    logit_x = clf.decision_function(features.transform(["exam tension aur acha din"]))[0]
    logit_bg = clf.coef_[0] @ toy._background + clf.intercept_[0]
    assert phi.sum() == pytest.approx(logit_x - logit_bg, abs=1e-9)

    shap = pytest.importorskip("shap")
    explainer = shap.LinearExplainer(
        (clf.coef_[0], clf.intercept_[0]),
        shap.maskers.Independent(toy._background.reshape(1, -1)),
    )
    np.testing.assert_allclose(explainer.shap_values(x.reshape(1, -1))[0], phi, atol=1e-9)


def test_embedding_models_explain_no_words():
    class Emb(StressTextModel):
        def __init__(self):
            self.kind, self._background = "emb_lr", None

    assert Emb().word_contributions("anything") == []


def test_safety_words_are_never_kept(monkeypatch):
    async def fake_words(_):
        return [("kill", 2.0), ("myself", 1.5), ("exam", 1.0), ("khudkushi", 0.9),
                ("shukar", -0.5)]  # fmt: skip

    monkeypatch.setattr(text_model, "diary_words", fake_words)
    ws = asyncio.run(diary_service._word_shap("made-up: exam, I want to kill myself, khudkushi"))
    shown = [w["word"] for w in ws["up"] + ws["down"]]
    assert shown == ["exam", "shukar"]
