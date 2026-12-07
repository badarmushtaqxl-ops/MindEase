"""The diary stress model (Model A, MASTER-PLAN §9.3): text → p(stress) → D.

Loads the winner saved by ml/train_compare.py (stress_text_v1.joblib, NOT in
git). If the file is missing the backend still works: D is simply missing
(the diary is saved, the check-in can finish) — never a made-up number.

Runs only in the backend (CLAUDE.md rule 8); the text never leaves the server.
"""

import asyncio
import logging
import re
from functools import lru_cache
from pathlib import Path

import numpy as np

from app.ai.normalise import normalise_text
from app.core.config import get_settings
from app.ml.loading import LOAD_LOCK

log = logging.getLogger(__name__)

DEFAULT_PATH = Path(__file__).resolve().parent / "models" / "stress_text_v1.joblib"

_WORD = re.compile(r"(?u)\b\w\w+\b")  # scikit-learn's default word pattern
_PUNCT = ".,!?;:\"'()[]{}…،۔؟“”‘’-—"
# Little words that should never be shown as "a reason" (EN / Roman / Urdu).
_STOPWORDS = {
    "the", "and", "to", "is", "am", "are", "a", "an", "of", "in", "on", "it", "my", "me",
    "was", "for", "with", "that", "this", "so", "but", "be", "at", "or",
    "hai", "hain", "aur", "ki", "ka", "ke", "ko", "se", "mein", "ne", "ho", "tha", "thi",
    "bhi", "ye", "yeh", "wo", "woh", "hun", "hoon", "kya",
    "ہے", "ہیں", "اور", "کی", "کا", "کے", "کو", "سے", "میں", "نے", "ہو", "تھا", "تھی",
    "بھی", "یہ", "وہ", "ہوں", "کیا",
}  # fmt: skip


class StressTextModel:
    def __init__(self, artifact: dict) -> None:
        self.version: str = artifact["version"]
        self.kind: str = artifact["kind"]
        self._model = artifact["model"]
        self._embedder_name: str | None = artifact.get("embedder")
        self._background = artifact.get("background_mean")
        # Trained on normalised text (ml/train_compare.py) → normalise here too.
        self.normalised: bool = bool(artifact.get("normalised", False))
        self._feature_names = None
        if not self.kind.startswith("emb_") and self._background is not None:
            # Built once at load (a few seconds), not inside a request.
            self._feature_names = self._model.steps[0][1].get_feature_names_out()
        self._embedder = None
        if self._embedder_name:
            from sentence_transformers import SentenceTransformer

            self._embedder = SentenceTransformer(self._embedder_name, device="cpu")

    @property
    def can_embed(self) -> bool:
        return self._embedder is not None

    def embed(self, texts: list[str]) -> np.ndarray:
        if self._embedder is None:
            raise RuntimeError("this model has no embedder")
        return self._embedder.encode(texts, normalize_embeddings=True)

    def prepare(self, text: str) -> str:
        return normalise_text(text) if self.normalised else text

    def stress_probability(self, text: str) -> float:
        text = self.prepare(text)
        x = self.embed([text]) if self.kind.startswith("emb_") else [text]
        return float(self._model.predict_proba(x)[0][1])

    @property
    def can_explain_words(self) -> bool:
        return not self.kind.startswith("emb_") and self._background is not None

    def word_contributions(self, text: str) -> list[tuple[str, float]]:
        """Exact linear SHAP (MASTER-PLAN §12.5) for a TF-IDF + linear model,
        in log-odds: φ_f = w_f × (x_f − mean_f). Each n-gram's φ is shared
        equally by the words it came from; returns (word, φ) for the words of
        THIS text, biggest |φ| first. Empty for embedding models (not yet)."""
        if not self.can_explain_words:
            return []
        text = self.prepare(text)  # the words shown are the normalised words
        features, clf = self._model.steps[0][1], self._model.steps[-1][1]
        x = features.transform([text])
        cols = x.nonzero()[1]
        coef = clf.coef_[0]
        tokens = text.split()  # same split as the char_wb analyzer
        lowered = [t.lower() for t in tokens]
        word_parts = [set(_WORD.findall(t)) for t in lowered]
        per_token = [0.0] * len(tokens)
        for j in cols:
            phi = float(coef[j] * (x[0, j] - self._background[j]))
            kind, feat = self._feature_names[j].split("__", 1)
            if kind == "char":
                owners = [i for i, t in enumerate(lowered) if feat in f" {t} "]
            else:  # word 1-2-grams
                owners = [i for part in feat.split() for i, w in enumerate(word_parts) if part in w]
            for i in owners:
                per_token[i] += phi / len(owners)
        merged: dict[str, float] = {}
        shown: dict[str, str] = {}
        for tok, phi in zip(tokens, per_token, strict=True):
            word = tok.strip(_PUNCT)
            key = word.lower()
            if len(key) < 2 or key in _STOPWORDS:
                continue
            merged[key] = merged.get(key, 0.0) + phi
            shown.setdefault(key, word)
        return sorted(((shown[k], v) for k, v in merged.items()), key=lambda kv: -abs(kv[1]))


_lock = LOAD_LOCK  # shared with every model loader (app/ml/loading.py)


@lru_cache
def _load(path: str) -> StressTextModel | None:
    p = Path(path)
    if not p.exists():
        log.warning("diary model file not found (%s): D will be missing", p.name)
        return None
    import joblib

    model = StressTextModel(joblib.load(p))
    log.info("diary model loaded: %s (%s)", model.version, model.kind)
    return model


def get_model() -> StressTextModel | None:
    """Thread-safe, loads once. Blocking — call it from a worker thread."""
    path = get_settings().stress_model_path or str(DEFAULT_PATH)
    with _lock:
        return _load(path)


def d_from_probability(p: float) -> float:
    """D = round(100 × p, 1)  (§9.3)."""
    return round(100 * min(max(p, 0.0), 1.0), 1)


async def diary_score(text: str) -> tuple[float, float, str] | None:
    """(D, p, model_version), or None if the model is missing, fails or takes
    longer than the AI/ML timeout (CLAUDE.md rule 7). Never raises."""

    def run() -> tuple[float, float, str] | None:
        model = get_model()
        if model is None:
            return None
        p = model.stress_probability(text)
        return d_from_probability(p), round(p, 5), model.version

    try:
        return await asyncio.wait_for(
            asyncio.to_thread(run), timeout=get_settings().ai_timeout_seconds
        )
    except Exception as exc:  # timeout or model error: D missing, diary still saved
        log.warning("diary model unavailable: %s", type(exc).__name__)
        return None


async def diary_words(text: str) -> list[tuple[str, float]]:
    """Word-level SHAP for a diary text, with the same timeout as the score.
    Empty if the model is missing / cannot explain / is too slow. Never raises."""

    def run() -> list[tuple[str, float]]:
        model = get_model()
        return model.word_contributions(text) if model is not None else []

    try:
        return await asyncio.wait_for(
            asyncio.to_thread(run), timeout=get_settings().ai_timeout_seconds
        )
    except Exception as exc:
        log.warning("diary word explanation unavailable: %s", type(exc).__name__)
        return []
