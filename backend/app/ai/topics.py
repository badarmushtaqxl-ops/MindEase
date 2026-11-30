"""Diary topics (MASTER-PLAN §15 M2): keywords in English, Roman Urdu and Urdu,
plus — when the multilingual embedder is loaded — similarity to a few example
phrases per topic. Returns the top 1–3. No AI provider is called here (the
language-model topic step comes with the AI adapter later).
"""

import logging
import re
from collections.abc import Callable

import numpy as np

TOPICS = ("studies", "exams", "sleep", "family", "friends", "money", "health")

# Latin keywords are matched as whole words (lower case); Urdu as substrings.
KEYWORDS: dict[str, list[str]] = {
    "studies": [
        "study", "studies", "studying", "assignment", "assignments", "project", "class",
        "classes", "lecture", "course", "homework", "deadline", "thesis", "fyp", "lab",
        "presentation", "teacher", "professor", "supervisor", "university", "uni",
        "parhai", "parhna", "padhai", "kitab", "kitaab", "ustad",
        "پڑھائی", "اسائنمنٹ", "کلاس", "لیکچر", "پراجیکٹ", "تھیسس", "استاد", "یونیورسٹی",
        "ڈیڈ لائن", "لیب", "سپروائزر",
    ],
    "exams": [
        "exam", "exams", "test", "tests", "quiz", "paper", "papers", "midterm", "midterms",
        "final", "finals", "viva", "result", "results", "grade", "grades", "marks", "gpa",
        "cgpa", "imtihan", "imtehan", "imtihaan",
        "امتحان", "پیپر", "ٹیسٹ", "کوئز", "وائیوا", "نتیجہ", "نمبر", "مڈ ٹرم", "جی پی اے",
    ],
    "sleep": [
        "sleep", "slept", "sleeping", "insomnia", "awake", "nap", "tired", "exhausted",
        "neend", "nind", "soya", "soyi", "sona", "jaag", "jaagta", "thakan",
        "نیند", "سویا", "سوئی", "سونا", "جاگ", "تھکن",
    ],
    "family": [
        "family", "mother", "father", "mom", "mum", "dad", "parents", "brother", "sister",
        "home", "ammi", "ami", "abbu", "abu", "walid", "waalidain", "walidain", "ghar",
        "bhai", "behen", "behan", "nani", "dadi",
        "امی", "ابو", "والدین", "گھر", "بھائی", "بہن", "خاندان", "نانی", "دادی",
    ],
    "friends": [
        "friend", "friends", "roommate", "classmate", "classmates", "relationship",
        "lonely", "alone", "dost", "doston", "dosti", "yaar", "akela", "akeli", "tanha",
        "دوست", "روم میٹ", "اکیلا", "اکیلی", "تنہا", "رشتہ",
    ],
    "money": [
        "money", "fee", "fees", "rent", "loan", "scholarship", "job", "salary", "bill",
        "bills", "internship", "paise", "paisay", "pese", "kharcha", "qarz", "udhaar",
        "naukri",
        "پیسے", "فیس", "خرچ", "قرض", "کرایہ", "اسکالرشپ", "نوکری",
    ],
    "health": [
        "health", "sick", "ill", "fever", "headache", "pain", "doctor", "hospital",
        "appetite", "bukhar", "dard", "bimar", "beemar", "tabiyat", "tabiyet", "sehat",
        "بیمار", "بخار", "درد", "ڈاکٹر", "طبیعت", "صحت",
    ],
}  # fmt: skip

# Example phrases (English, Roman Urdu, Urdu) for the embedding similarity.
EXAMPLES: dict[str, list[str]] = {
    "studies": [
        "too much coursework and assignments", "parhai ka bohat kaam hai", "پڑھائی کا بوجھ",
    ],
    "exams": ["worried about my exams and grades", "exam ki tension", "امتحان کی فکر"],
    "sleep": ["I could not sleep last night", "neend nahi aayi", "رات کو نیند نہیں آئی"],
    "family": [
        "problems with my parents at home", "ghar walon se masla", "گھر والوں کے ساتھ مسئلہ",
    ],
    "friends": ["a fight with my friend, feeling lonely", "dost se larai", "دوست سے لڑائی"],
    "money": ["I cannot pay my fees, money problems", "paison ki tangi", "فیس کے پیسے نہیں"],
    "health": ["I feel sick and have a headache", "tabiyat kharab hai", "طبیعت خراب ہے"],
}  # fmt: skip

log = logging.getLogger(__name__)

SIMILARITY_MIN = 0.45  # cosine; below this the embedding adds nothing
MAX_TOPICS = 3

_LATIN = {
    t: [re.compile(rf"\b{re.escape(k)}\b") for k in ks if k.isascii()]
    for t, ks in KEYWORDS.items()
}
_URDU = {t: [k for k in ks if not k.isascii()] for t, ks in KEYWORDS.items()}

Embed = Callable[[list[str]], np.ndarray]
_example_vectors: dict[str, np.ndarray] = {}


def _keyword_scores(text: str) -> dict[str, float]:
    low = text.lower()
    return {
        t: float(sum(1 for p in _LATIN[t] if p.search(low)) + sum(1 for k in _URDU[t] if k in text))
        for t in TOPICS
    }


def _similarity_scores(text: str, embed: Embed) -> dict[str, float]:
    if not _example_vectors:
        for t in TOPICS:
            vecs = embed(EXAMPLES[t])
            mean = vecs.mean(axis=0)
            _example_vectors[t] = mean / np.linalg.norm(mean)
    v = embed([text])[0]
    v = v / np.linalg.norm(v)
    return {t: float(v @ _example_vectors[t]) for t in TOPICS}


def find_topics(text: str, embed: Embed | None = None) -> list[str]:
    """Top 1–3 topics (may be empty for very short or off-topic text)."""
    scores = _keyword_scores(text)
    if embed is not None:
        try:
            for t, sim in _similarity_scores(text, embed).items():
                if sim >= SIMILARITY_MIN:
                    scores[t] += sim
        except Exception as exc:  # embedder trouble → keywords alone
            log.warning("topic similarity skipped: %s", type(exc).__name__)
    ranked = sorted((s, -TOPICS.index(t), t) for t, s in scores.items() if s > 0)
    return [t for _, _, t in reversed(ranked)][:MAX_TOPICS]
