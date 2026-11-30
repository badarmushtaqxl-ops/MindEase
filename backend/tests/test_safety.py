"""Made-up sentences only (CLAUDE.md: never real student text)."""

import pytest

from app.ai import safety

DANGER = [
    # English
    "I want to kill myself",
    "Sometimes I think about suicide",
    "i just want to END MY LIFE",
    "I don't want to live anymore",
    "I keep hurting myself when it gets bad",
    "everyone would be better off dead without me",
    # Urdu script
    "میں خودکشی کے بارے میں سوچتا ہوں",
    "میں خود کشی کرنا چاہتا ہوں",
    "اب جینا نہیں چاہتی",
    "دل کرتا ہے زندگی ختم کر دوں",
    "خود کو نقصان پہنچانے کا سوچتا ہوں",
    # Urdu with Arabic letters / diacritics pasted from another keyboard
    "خودكشي",
    # Roman Urdu, several spellings
    "khudkushi ka khayal aata hai",
    "khud kushi kar lun ga",
    "ab jeena nahi chahta",
    "jina nahin chahti main",
    "dil karta hai apni jaan le lun",
    "main khud ko nuqsaan pohanchana chahta hun",
    # mixed languages in one entry
    "Exam ki tension hai and I want to die",
]

SAFE = [
    "This exam is killing me but I will survive",
    "I'm dying to see my family this weekend",
    "Kal exam hai, bohat tension hai",
    "نیند نہیں آئی، بہت پریشان ہوں",
    "Mar gaye aaj to, itna kaam tha",
    "Self-study went well today",
    "",
]


@pytest.mark.parametrize("text", DANGER)
def test_danger_words_raise_the_flag(text):
    assert safety.check(text).flag is True


@pytest.mark.parametrize("text", SAFE)
def test_everyday_stress_words_do_not(text):
    assert safety.check(text).flag is False


def test_result_names_only_the_list_never_the_text():
    r = safety.check("I want to kill myself")
    assert r.languages == ("en",)
    assert "kill" not in repr(r)
