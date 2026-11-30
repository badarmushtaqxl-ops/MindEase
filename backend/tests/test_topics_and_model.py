import asyncio
import time

import numpy as np
import pytest

from app.ai.topics import MAX_TOPICS, find_topics
from app.core.config import get_settings
from app.ml import text_model


@pytest.mark.parametrize(
    "text, topic",
    [
        ("My exam is tomorrow and I have not studied", "exams"),
        ("Kal paper hai aur neend nahi aayi", "exams"),
        ("رات بھر نیند نہیں آئی", "sleep"),
        ("Ammi abbu se larai hui", "family"),
        ("Fees ke paise nahi hain", "money"),
        ("دوست سے بات نہیں ہوئی", "friends"),
        ("Bukhar hai aur sar mein dard", "health"),
        ("Too many assignments and a lab report", "studies"),
    ],
)
def test_keyword_topics_in_three_languages(text, topic):
    assert topic in find_topics(text)


def test_at_most_three_topics_and_none_for_empty_text():
    many = "exam paper neend ghar dost fees bukhar assignment"
    assert len(find_topics(many)) == MAX_TOPICS
    assert find_topics("ok") == []


def test_embedding_similarity_adds_a_topic_without_keywords():
    # Fake embedder: the text lands right on the "sleep" examples.
    def embed(texts):
        return np.array([[1.0, 0.0] if ("sleep" in t or "neend" in t or "نیند" in t or
                                        t == "I lay awake all night") else [0.0, 1.0]
                         for t in texts])  # fmt: skip

    from app.ai import topics

    topics._example_vectors.clear()
    assert "sleep" in find_topics("I lay awake all night", embed)
    topics._example_vectors.clear()


def test_d_is_100_times_p_rounded():
    assert text_model.d_from_probability(0.7) == 70.0
    assert text_model.d_from_probability(0.12345) == 12.3
    assert text_model.d_from_probability(1.2) == 100.0


async def test_missing_model_file_means_d_missing_not_a_number(monkeypatch, tmp_path):
    monkeypatch.setenv("STRESS_MODEL_PATH", str(tmp_path / "nope.joblib"))
    get_settings.cache_clear()
    text_model._load.cache_clear()
    assert await text_model.diary_score("kal exam hai") is None
    text_model._load.cache_clear()


async def test_slow_model_times_out_and_returns_none(monkeypatch):
    class Slow:
        version = "slow"

        def stress_probability(self, _):
            time.sleep(0.5)
            return 0.9

    monkeypatch.setenv("AI_TIMEOUT_SECONDS", "0.05")
    get_settings.cache_clear()
    monkeypatch.setattr(text_model, "get_model", lambda: Slow())
    assert await text_model.diary_score("x") is None
    await asyncio.sleep(0.5)  # let the worker thread finish
