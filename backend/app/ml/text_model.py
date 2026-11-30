"""The diary stress model (Model A, MASTER-PLAN §9.3): text → p(stress) → D.

Loads the winner saved by ml/train_compare.py (stress_text_v1.joblib, NOT in
git). If the file is missing the backend still works: D is simply missing
(the diary is saved, the check-in can finish) — never a made-up number.

Runs only in the backend (CLAUDE.md rule 8); the text never leaves the server.
"""

import asyncio
import logging
import threading
from functools import lru_cache
from pathlib import Path

import numpy as np

from app.core.config import get_settings

log = logging.getLogger(__name__)

DEFAULT_PATH = Path(__file__).resolve().parent / "models" / "stress_text_v1.joblib"


class StressTextModel:
    def __init__(self, artifact: dict) -> None:
        self.version: str = artifact["version"]
        self.kind: str = artifact["kind"]
        self._model = artifact["model"]
        self._embedder_name: str | None = artifact.get("embedder")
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

    def stress_probability(self, text: str) -> float:
        x = self.embed([text]) if self.kind.startswith("emb_") else [text]
        return float(self._model.predict_proba(x)[0][1])


_lock = threading.Lock()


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
