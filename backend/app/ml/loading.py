"""One door for loading ML models (text model, topic embedder, Whisper).

Python imports are not safe when two threads import the same big package for
the first time: loading the diary model and the topic embedder together made
both threads import `torch` at once and start-up failed with "partially
initialized module 'torch' has no attribute 'Tensor' (circular import)".

So every loader takes the SAME lock (`LOAD_LOCK`), and start-up loads the
models one after another in a single worker thread (`warm_up_all`). A request
that needs a model while the warm-up runs simply waits for the lock.
"""

import logging
import threading

log = logging.getLogger(__name__)

# Re-entrant: a loader may call another loader (the text model can build its
# own embedder) without blocking itself.
LOAD_LOCK = threading.RLock()


def warm_up_all() -> None:
    """Load every model, one after another. Blocking — run it in ONE worker
    thread. Never raises: a missing model only turns its feature off."""
    from app.ml import embedder, speech, text_model

    # Whisper first: on a laptop with little free RAM its one big buffer
    # (mkl_malloc) failed when torch had already taken memory.
    steps = (
        ("whisper", speech.warm_up),
        ("diary model", text_model.get_model),
        ("topic embedder", embedder.warm_up),
    )
    for name, load in steps:
        try:
            load()
        except Exception as exc:  # each loader already logs its own reason
            log.warning("%s not loaded: %s", name, type(exc).__name__)
