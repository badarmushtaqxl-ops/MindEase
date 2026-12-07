"""Multilingual sentence embedder for diary topics (M2, second step after keywords).

paraphrase-multilingual-MiniLM-L12-v2 (TOPIC_EMBEDDER; empty = off), CPU,
downloaded once into HF_HOME. Loaded in the background at start-up; until it
is ready — or if it is missing or fails — topics use the keywords alone.
Runs only on the backend (CLAUDE.md rule 8). The text never leaves the server.
"""

import logging
from collections.abc import Callable

import numpy as np

from app.core.config import get_settings
from app.ml.loading import LOAD_LOCK

log = logging.getLogger(__name__)

_lock = LOAD_LOCK  # shared with every model loader (app/ml/loading.py)
_model = None
_failed = False


def warm_up() -> None:
    """Blocking load (call from a worker thread). Never raises."""
    global _model, _failed
    name = get_settings().topic_embedder
    if not name:
        return
    with _lock:
        if _model is not None or _failed:
            return
        try:
            from sentence_transformers import SentenceTransformer

            _model = SentenceTransformer(name, device="cpu")
            log.info("topic embedder loaded: %s", name.rsplit("/", 1)[-1])
        except Exception as exc:  # not installed / not downloaded / broken
            _failed = True
            log.warning("topic embedder off: %s", type(exc).__name__)


def get_embed() -> Callable[[list[str]], np.ndarray] | None:
    """The embed function if the model is ALREADY loaded, else None (never
    waits for a load inside a request)."""
    model = _model
    if model is None:
        return None
    return lambda texts: model.encode(texts, normalize_embeddings=True)
