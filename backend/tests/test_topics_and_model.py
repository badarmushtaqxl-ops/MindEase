import asyncio
import time

import numpy as np
import pytest

from app.ai.topics import MAX_TOPICS, find_topics
from app.core.config import get_settings
from app.ml import text_model

THE_REPORTED_SENTENCE = (
    "my day was tough today because of accessive work of academic pressure and children care"
)


def test_the_reported_sentence_finds_studies_work_and_caregiving():
    assert sorted(find_topics(THE_REPORTED_SENTENCE)) == ["caregiving", "studies", "work"]


@pytest.mark.parametrize(
    "text, expected",
    [
        # English (with short forms)
        ("My exam is tomorrow and I have not studied", {"studies"}),
        ("Too many assignments and a lab report", {"assignments", "studies"}),
        ("bcz of my exm tmrw i cant slep", {"studies", "sleep"}),
        ("My boss gave me overtime again", {"work"}),
        ("I can't afford the rent this month", {"money"}),
        ("I am scared about my career after graduation", {"future"}),
        ("I feel so lonely, nobody talks to me", {"loneliness"}),
        ("Had a breakup with my girlfriend", {"relationships"}),
        ("Headache and fever all day", {"health"}),
        # Roman Urdu (with chat spelling)
        ("Kal paper hai aur neend nahi aayi", {"studies", "sleep"}),
        ("bachy sara din tang karte rahe aur office ka kaam bhi tha", {"caregiving", "work"}),
        ("ammi ki dekh bhaal aur ghr ka kaam", {"caregiving", "family"}),
        ("fees ke paisay nahi hain", {"money"}),
        ("bht akela mehsoos hota hai", {"loneliness"}),
        ("dost se larai ho gayi", {"relationships"}),
        ("tbiyat kharab hai, bukhar hai", {"health"}),
        ("naukri nahi mil rahi, mustaqbil ki fikar", {"work", "future"}),
        # Urdu script
        ("رات بھر نیند نہیں آئی", {"sleep"}),
        ("امتحان کی وجہ سے بہوت ٹینشن ہے", {"studies"}),
        ("دفتر میں بہت کام تھا اور بچوں کی دیکھ بھال بھی", {"work", "caregiving"}),
        ("دوست سے بات نہیں ہوئی", {"relationships"}),
        ("میں بہت تنہا ہوں", {"loneliness"}),
        ("فیس کے پیسے نہیں ہیں", {"money"}),
    ],
)
def test_keyword_topics_in_three_languages(text, expected):
    assert set(find_topics(text)) == expected


def test_at_most_three_topics_and_general_stress_when_nothing_matches():
    many = "exam assignment neend ghar dost fees bukhar office"
    assert len(find_topics(many)) == MAX_TOPICS
    assert find_topics("ok") == ["other"]
    assert find_topics("today was a long day") == ["other"]
    assert find_topics("") == ["other"]


def test_ambiguous_words_do_not_pick_a_topic():
    # "due to" is not a deadline; Roman "bacha" = "left over" is not a child.
    assert find_topics("it was due to the weather") == ["other"]
    assert find_topics("kuch nahi bacha") == ["other"]


def _fake_embed(texts):
    """Fake embedder: texts about lying awake land on the sleep examples."""
    sleepy = ("sleep", "awake", "eyes", "neend", "jaag", "نیند")
    return np.array([[1.0, 0.0] if any(w in t for w in sleepy) else [0.0, 1.0] for t in texts])


def test_embedding_similarity_adds_a_topic_without_keywords():
    from app.ai import topics

    topics._example_vectors.clear()
    assert find_topics("my eyes stayed open until 4 am", _fake_embed) == ["sleep"]
    topics._example_vectors.clear()


def test_embedding_adds_nothing_when_all_topics_are_equally_close():
    from app.ai import topics

    topics._example_vectors.clear()
    same = lambda texts: np.ones((len(texts), 2))  # noqa: E731
    assert find_topics("just a long day", same) == ["other"]
    topics._example_vectors.clear()


def test_a_broken_embedder_falls_back_to_keywords():
    def broken(_):
        raise RuntimeError("no model")

    from app.ai import topics

    topics._example_vectors.clear()
    assert find_topics("exam tomorrow", broken) == ["studies"]


@pytest.fixture(scope="module")
def real_embed():
    """The real multilingual embedder, only if it is already downloaded (no
    network in tests). Skipped otherwise."""
    import os

    os.environ.setdefault("HF_HUB_OFFLINE", "1")
    try:
        from sentence_transformers import SentenceTransformer

        m = SentenceTransformer(
            "sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2", device="cpu"
        )
    except Exception:
        pytest.skip("multilingual embedder not downloaded")
    from app.ai import topics

    topics._example_vectors.clear()
    yield lambda texts: m.encode(texts, normalize_embeddings=True)
    topics._example_vectors.clear()


@pytest.mark.parametrize(
    "text, expected",
    [
        # No keyword in these: only the embedding step can find the topic.
        ("I stayed up until 4 am staring at the ceiling", ["sleep"]),
        ("I could not close my eyes all night", ["sleep"]),
        ("I keep fighting with my roomie", ["relationships"]),
        # Nothing to find: stays General stress (no forced topic).
        ("I ate pizza and watched a movie", ["other"]),
        ("aaj mera mood bilkul off tha", ["other"]),
        ("today was fine, I just felt a bit off", ["other"]),
    ],
)
def test_real_embedder_finds_new_wordings_and_nothing_else(real_embed, text, expected):
    assert find_topics(text, real_embed) == expected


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
