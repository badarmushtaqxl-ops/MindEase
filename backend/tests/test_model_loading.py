"""Start-up loads the ML models one after another (fix for the torch
"partially initialized module" crash when two threads imported it at once)."""

import asyncio
import threading
import time

from app.ml import embedder, loading, speech, text_model


def test_every_loader_uses_the_same_lock():
    assert text_model._lock is loading.LOAD_LOCK
    assert embedder._lock is loading.LOAD_LOCK
    assert speech._lock is loading.LOAD_LOCK


def test_warm_up_loads_models_one_after_another(monkeypatch):
    running = 0
    most_at_once = 0
    order: list[str] = []
    guard = threading.Lock()

    def fake(name, fail=False):
        def load():
            nonlocal running, most_at_once
            with guard:
                running += 1
                most_at_once = max(most_at_once, running)
            time.sleep(0.02)
            order.append(name)
            with guard:
                running -= 1
            if fail:
                raise RuntimeError("broken model")

        return load

    monkeypatch.setattr(text_model, "get_model", fake("text", fail=True))
    monkeypatch.setattr(embedder, "warm_up", fake("embedder"))
    monkeypatch.setattr(speech, "warm_up", fake("whisper"))

    loading.warm_up_all()  # a failing loader must not stop the others or raise

    assert order == ["whisper", "text", "embedder"]
    assert most_at_once == 1


def test_a_second_thread_waits_for_the_loading_lock():
    """While one model loads, another loader cannot start (no parallel import)."""
    entered = threading.Event()
    with loading.LOAD_LOCK:
        t = threading.Thread(
            target=lambda: (loading.LOAD_LOCK.acquire(), entered.set(), loading.LOAD_LOCK.release())
        )
        t.start()
        assert not entered.wait(0.1)
    t.join(1)
    assert entered.is_set()


def test_lifespan_starts_one_warm_up_job(monkeypatch):
    from app import main

    jobs = []

    class Settings:
        app_env = "dev"

    monkeypatch.setattr(main, "get_settings", lambda: Settings())

    async def run():
        loop = asyncio.get_running_loop()
        monkeypatch.setattr(loop, "run_in_executor", lambda _ex, fn, *a: jobs.append(fn))
        async with main.lifespan(None):
            pass

    asyncio.run(run())
    assert jobs == [loading.warm_up_all]
