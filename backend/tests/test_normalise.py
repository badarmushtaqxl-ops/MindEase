"""M2 text normaliser: short forms / chat spelling / misspellings → one
spelling, BEFORE the model, topics and safety check. The saved text is the
original (checked in tests/db/test_diary_db.py)."""

import pytest

from app.ai import safety
from app.ai.normalise import normalise_text, rules
from app.modules.diary import service as diary


@pytest.mark.parametrize(
    "written, expected",
    [
        ("bcz of exm", "because of exam"),
        ("coz I have an assgnmnt", "because i have an assignment"),
        ("b/c of my exm tmrw", "because of my exam tomorrow"),
        ("accessive work", "excessive work"),
        ("Too much PRESURE, I'm sooooo tierd", "too much pressure, i'm soo tired"),
        ("bht tnsn hai", "bohot tension hai"),
        ("bohat zyda kaam", "bohot zyada kaam"),
        ("neend nhi aayi", "neend nahi aayi"),
        ("mujhy ni pta", "mujhe nahi pata"),
        ("ghr ki fikar h", "ghar ki fikar hai"),
        ("کام بہوت زیادہ ہے", "کام بہت زیادہ ہے"),
    ],
)
def test_short_forms_and_misspellings_are_normalised(written, expected):
    assert normalise_text(written) == expected


def test_normalising_twice_changes_nothing_and_no_rule_feeds_another():
    table = rules()
    assert not set(table.values()) & set(table)
    text = "bcz bht tnsn hai, accessive work nhi"
    assert normalise_text(normalise_text(text)) == normalise_text(text)


def test_words_that_are_also_english_are_not_in_the_lists():
    table = rules()
    for word in ("me", "main", "so", "par", "v", "min", "kal", "bacha", "kiya", "kia", "نئی"):
        assert word not in table


@pytest.mark.parametrize(
    "text",
    [
        "i wanna die",  # only the normalised copy says "want to die"
        "I dont want to live anymore",
        "jeena nhi chahta",  # nhi → nahi
        "jeena ni chahti",
        "I want to kill myself",  # still caught as before
        "خودکشی کا سوچ رہا ہوں",
    ],
)
def test_safety_still_fires_after_normalising(text):
    assert safety.check(text).flag is True


@pytest.mark.parametrize("text", ["bcz of exm tmrw", "bht tnsn hai", "I wanna sleep"])
def test_short_forms_alone_do_not_fire_safety(text):
    assert safety.check(text).flag is False


async def test_diary_analysis_flags_danger_written_in_short_forms(monkeypatch):
    async def no_model(_):
        return None

    monkeypatch.setattr(diary.text_model, "diary_score", no_model)
    a = await diary._analyse("bcz of exm i wanna die")
    assert a["safety_flag"] is True
    assert "studies" in a["topics"]


def test_the_model_normalises_when_it_was_trained_on_normalised_text():
    from app.ml.text_model import StressTextModel

    class Spy:
        seen: list = []

        def predict_proba(self, x):
            self.seen.extend(x)
            return [[0.4, 0.6]]

    spy = Spy()
    new = StressTextModel({"version": "v", "kind": "tfidf_lr", "model": spy, "normalised": True})
    old = StressTextModel({"version": "v", "kind": "tfidf_lr", "model": spy})
    new.stress_probability("bcz of exm")
    old.stress_probability("bcz of exm")
    assert spy.seen == ["because of exam", "bcz of exm"]
