"""Diary topics (MASTER-PLAN §15 M2). Stress can be about anything, so:

  1. keywords + synonyms in English, Roman Urdu and Urdu, matched on the
     NORMALISED text (app/ai/normalise.py: bcz → because, bachy → bachay, …)
  2. multilingual sentence-embedding similarity to example sentences per topic
     (paraphrase-multilingual-MiniLM-L12-v2, app/ml/embedder.py), so new
     wordings still match. Only when the embedder is loaded; never required.

Keyword topics come first (most hits first), then embedding topics (most
similar first); at most 3. If nothing matches the result is ["other"], shown
as "General stress". No AI provider is called here (CLAUDE.md rule 5).
"""

import logging
import re
from collections.abc import Callable

import numpy as np

from app.ai.normalise import normalise_text

TOPICS = (
    "studies",  # studies / exams
    "assignments",  # assignments / deadlines
    "work",  # work / job
    "family",
    "caregiving",  # caring for children or relatives
    "relationships",  # relationships / friends
    "money",
    "health",  # health / body
    "sleep",
    "future",  # future / career
    "loneliness",
)
OTHER = "other"  # nothing matched → "General stress" in the app
MAX_TOPICS = 3

# Latin keywords: whole words on the normalised (lower-case) text; a plural
# "s" / "es" is allowed after a single word. Urdu script: substrings.
KEYWORDS: dict[str, list[str]] = {
    "studies": [
        "study", "studies", "studying", "studied", "academic", "academics", "class", "lecture",
        "course", "coursework", "homework", "semester", "university", "college", "school",
        "teacher", "professor", "supervisor", "thesis", "fyp", "lab", "syllabus", "revision",
        "exam", "test", "quiz", "paper", "midterm", "final", "viva", "result", "grade",
        "marks", "gpa", "cgpa", "attendance", "parhai", "parhna", "kitab", "kitaab", "ustad",
        "imtihan", "class test",
        "پڑھائی", "کلاس", "لیکچر", "تھیسس", "استاد", "یونیورسٹی", "کالج", "لیب", "سپروائزر",
        "امتحان", "پیپر", "ٹیسٹ", "کوئز", "وائیوا", "نتیجہ", "نمبر", "مڈ ٹرم", "جی پی اے",
        "سمسٹر", "کتاب",
    ],
    "assignments": [
        "assignment", "deadline", "submission", "submit", "project", "report",
        "presentation", "lab report", "late submission", "task", "jama karwana",
        "اسائنمنٹ", "ڈیڈ لائن", "پراجیکٹ", "پروجیکٹ", "پریزنٹیشن", "رپورٹ", "جمع کروان",
    ],
    "work": [
        "work", "working", "job", "office", "shift", "boss", "manager", "overtime",
        "workload", "internship", "part time", "part-time", "duty", "salary", "colleague",
        "client", "naukri", "dafter", "daftar",
        "نوکری", "دفتر", "ملازمت", "ڈیوٹی", "باس", "شفٹ", "کام کی جگہ",
    ],
    "family": [
        "family", "mother", "father", "parents", "brother", "sister", "home", "husband",
        "wife", "in-laws", "cousin", "relatives", "uncle", "aunt", "ammi", "abbu", "walid",
        "walida", "waalidain", "walidain", "ghar", "ghar wale", "bhai", "behen", "behan",
        "nani", "dadi", "shohar", "biwi", "susral", "rishtedar",
        "امی", "ابو", "والدین", "والد", "والدہ", "گھر", "بھائی", "بہن", "خاندان", "نانی",
        "دادی", "شوہر", "بیوی", "سسرال", "رشتہ دار",
    ],
    "caregiving": [
        "children", "child", "kid", "baby", "babies", "toddler", "son", "daughter",
        "childcare", "child care", "children care", "taking care", "take care", "care of",
        "caring", "caregiver", "look after", "looking after", "looked after", "nursing",
        "elderly", "bedridden", "bachay", "bachi", "bachon", "bachchon", "bachche",
        "dekh bhaal", "dekhbhaal", "dekh bhal", "khayal rakh", "khayal rakhna", "sambhal",
        "بچے", "بچوں", "بچہ", "بچی", "دیکھ بھال", "خیال رکھ", "سنبھال", "تیمارداری",
    ],
    "relationships": [
        "friend", "friendship", "roommate", "classmate", "boyfriend", "girlfriend",
        "partner", "relationship", "breakup", "break up", "broke up", "crush", "fiance",
        "engagement", "marriage", "proposal", "betrayed", "dost", "doston", "dosti", "yaar",
        "rishta", "shadi", "shaadi", "mangni",
        "دوست", "دوستی", "روم میٹ", "رشتہ", "شادی", "منگنی",
    ],
    "money": [
        "money", "fee", "rent", "loan", "debt", "scholarship", "bill", "afford",
        "expense", "broke", "financial", "finances", "budget", "paise", "kharcha", "qarz",
        "udhaar", "udhar", "tankhwah", "fees", "kiraya",
        "پیسے", "فیس", "خرچ", "قرض", "کرایہ", "اسکالرشپ", "ادھار", "تنخواہ",
    ],
    "health": [
        "health", "sick", "ill", "illness", "fever", "headache", "pain", "doctor",
        "hospital", "medicine", "injury", "injured", "flu", "migraine", "stomach",
        "body", "weak", "dizzy", "appetite", "bukhar", "dard", "sar dard", "bimar",
        "tabiyat", "sehat", "chot", "kamzori",
        "بیمار", "بخار", "درد", "ڈاکٹر", "طبیعت", "صحت", "ہسپتال", "دوائی", "کمزوری",
    ],
    "sleep": [
        "sleep", "slept", "sleeping", "sleepless", "insomnia", "awake", "nap", "tired",
        "exhausted", "nightmare", "up all night", "neend", "soya", "soyi", "sona", "jaag",
        "jaagta", "jaagti", "thakan", "thaka", "thaki",
        "نیند", "سویا", "سوئی", "سونا", "جاگ", "تھکن", "تھکا", "تھکی",
    ],
    "future": [
        "future", "career", "graduation", "graduate", "after graduation", "degree",
        "placement", "interview", "job hunt", "job search", "unemployed", "what will i do",
        "uncertain", "mustaqbil", "aage kya",
        "مستقبل", "کیریئر", "ڈگری", "انٹرویو",
    ],
    "loneliness": [
        "lonely", "alone", "loneliness", "isolated", "no one", "nobody", "left out",
        "homesick", "miss home", "no friends", "akela", "akeli", "tanha", "tanhai",
        "koi nahi",
        "اکیلا", "اکیلی", "تنہا", "تنہائی", "کوئی نہیں",
    ],
}  # fmt: skip

# Example sentences (English, Roman Urdu, Urdu) for the embedding similarity.
EXAMPLES: dict[str, list[str]] = {
    "studies": [
        "I am worried about my exams and grades", "the semester courses are too hard",
        "exam ki tension hai", "parhai mein dil nahi lagta", "امتحان کی فکر ہے",
        "پڑھائی کا بوجھ بہت ہے",
    ],
    "assignments": [
        "I have so many assignments due this week", "I missed the deadline for my project",
        "assignment kal jama karwani hai", "deadline sar par hai", "کل اسائنمنٹ جمع کروانی ہے",
    ],
    "work": [
        "my job is exhausting and my boss is strict", "too many hours at the office",
        "office mein kaam bohot zyada hai", "naukri ki wajah se thak gaya",
        "دفتر میں کام بہت زیادہ ہے",
    ],
    "family": [
        "problems with my parents at home", "my family keeps arguing",
        "ghar walon se masla hai", "ammi abbu naraz hain", "گھر والوں کے ساتھ مسئلہ ہے",
    ],
    "caregiving": [
        "I have to look after my children all day", "taking care of my sick grandmother",
        "bachon ko sambhalna mushkil hai", "ammi ki dekh bhaal karni parti hai",
        "بچوں کی دیکھ بھال کرنی پڑتی ہے",
    ],
    "relationships": [
        "I had a fight with my best friend", "my relationship is falling apart",
        "dost se larai ho gayi", "rishte mein masla hai", "دوست سے لڑائی ہو گئی",
    ],
    "money": [
        "I cannot pay my fees, money problems", "I am short of money this month",
        "paison ki tangi hai", "fees ke paise nahi hain", "فیس کے پیسے نہیں ہیں",
    ],
    "health": [
        "I feel sick and have a headache", "my body hurts and I feel weak",
        "tabiyat kharab hai", "sar mein dard hai", "طبیعت خراب ہے",
    ],
    "sleep": [
        "I could not sleep last night", "I stayed awake all night",
        "neend nahi aayi", "raat bhar jaagta raha", "رات کو نیند نہیں آئی",
    ],
    "future": [
        "I am scared about my career after graduation", "I do not know what my future holds",
        "aage kya hoga pata nahi", "career ki fikar hai", "مستقبل کی فکر ہے",
    ],
    "loneliness": [
        "I feel lonely and nobody understands me", "I have no one to talk to",
        "main bilkul akela hun", "koi baat karne wala nahi", "میں بہت اکیلا محسوس کرتا ہوں",
    ],
}  # fmt: skip

# Good things in a CALM diary (DECISIONS 2026-12-12): a topic word in a happy
# sentence ("exams went great", "slept well") is never shown as stress.
POSITIVE_TOPICS = ("good_mood", "rest", "social", "exercise", "faith")
POSITIVE_KEYWORDS: dict[str, list[str]] = {
    "good_mood": [
        "happy", "glad", "joy", "excited", "fun", "enjoyed", "enjoy", "laughed", "smile",
        "great", "amazing", "awesome", "proud", "good mood", "khush", "khushi", "maza",
        "mazay", "zabardast", "hansi", "mazedar",
        "خوش", "خوشی", "مزہ", "مزے", "زبردست",
    ],
    "rest": [
        "rest", "rested", "relax", "relaxed", "relaxing", "chill", "chilled", "chilling",
        "nap", "slept", "sleep", "holiday", "vacation", "weekend", "do nothing",
        "did nothing", "free day", "aram", "araam", "sukoon", "sakoon", "chutti",
        "so gaya", "so gayi", "neend",
        "آرام", "سکون", "چھٹی", "نیند",
    ],
    "social": [
        "friend", "friends", "family", "parents", "mother", "father", "mom", "dad",
        "cousin", "together", "hangout", "hang out", "outing", "ammi", "abbu", "dost",
        "doston", "ghar walon", "ghar wale", "bhai", "behen", "behan", "khandan",
        "دوست", "امی", "ابو", "گھر والوں", "خاندان", "بھائی", "بہن",
    ],
    "exercise": [
        "walk", "walked", "walking", "run", "ran", "running", "gym", "exercise",
        "workout", "jog", "jogging", "cricket", "football", "badminton", "swim",
        "swimming", "yoga", "cycling", "sports", "park", "outdoors", "hike", "sair",
        "khel", "khela", "ورزش", "سیر", "واک", "کرکٹ", "پارک",
    ],
    "faith": [
        "pray", "prayer", "prayed", "namaz", "namaaz", "salah", "quran", "masjid",
        "mosque", "dua", "allah", "alhamdulillah", "shukar", "zikr",
        "نماز", "قرآن", "مسجد", "دعا", "اللہ", "الحمدللہ", "شکر",
    ],
}  # fmt: skip

log = logging.getLogger(__name__)

# Cosine similarity of the text to the best example of a topic. A topic is
# added only if it is high (SIMILARITY_MIN) AND clearly above the text's
# average over all topics (SIMILARITY_MARGIN): Roman Urdu text is close to
# every Roman example by style alone (0.75-0.85 to all topics); on our made-up
# samples true topics were >= +0.22 above the average, wrong ones <= +0.19.
# Set by hand on the real model, 2026-12-06 (a small check, not a measurement).
SIMILARITY_MIN = 0.50
SIMILARITY_MARGIN = 0.20

_SUFFIX = r"(?:s|es)?"
_LATIN = {
    t: [
        re.compile(rf"\b{re.escape(k)}{_SUFFIX if ' ' not in k else ''}\b")
        for k in ks
        if k.isascii()
    ]
    for t, ks in KEYWORDS.items()
}
_URDU = {t: [k for k in ks if not k.isascii()] for t, ks in KEYWORDS.items()}

Embed = Callable[[list[str]], np.ndarray]
_example_vectors: dict[str, np.ndarray] = {}


def _keyword_scores(text: str) -> dict[str, int]:
    return {
        t: sum(1 for p in _LATIN[t] if p.search(text)) + sum(1 for k in _URDU[t] if k in text)
        for t in TOPICS
    }


def _similarity_scores(text: str, embed: Embed) -> dict[str, float]:
    if not _example_vectors:
        for t in TOPICS:
            vecs = np.asarray(embed(EXAMPLES[t]), dtype=np.float32)
            _example_vectors[t] = vecs / np.linalg.norm(vecs, axis=1, keepdims=True)
    v = np.asarray(embed([text])[0], dtype=np.float32)
    v = v / np.linalg.norm(v)
    return {t: float((_example_vectors[t] @ v).max()) for t in TOPICS}


def find_topics(text: str, embed: Embed | None = None) -> list[str]:
    """Top 1–3 topic codes, or ["other"] when nothing matches."""
    norm = normalise_text(text)
    if not norm:
        return [OTHER]
    hits = _keyword_scores(norm)
    found = [t for t in sorted(TOPICS, key=lambda t: (-hits[t], TOPICS.index(t))) if hits[t]]
    if embed is not None and len(found) < MAX_TOPICS:
        try:
            sims = _similarity_scores(norm, embed)
            floor = max(SIMILARITY_MIN, float(np.mean(list(sims.values()))) + SIMILARITY_MARGIN)
            extra = sorted(
                (t for t in TOPICS if t not in found and sims[t] >= floor),
                key=lambda t: -sims[t],
            )
            found += extra
        except Exception as exc:  # embedder trouble → keywords alone
            log.warning("topic similarity skipped: %s", type(exc).__name__)
    return found[:MAX_TOPICS] or [OTHER]


_POS_LATIN = {
    t: [
        re.compile(rf"\b{re.escape(k)}{_SUFFIX if ' ' not in k else ''}\b")
        for k in ks
        if k.isascii()
    ]
    for t, ks in POSITIVE_KEYWORDS.items()
}
_POS_URDU = {t: [k for k in ks if not k.isascii()] for t, ks in POSITIVE_KEYWORDS.items()}


def positive_topics(text: str) -> list[str]:
    """Good things named in a calm diary (keywords only), most hits first."""
    norm = normalise_text(text)
    hits = {
        t: sum(1 for p in _POS_LATIN[t] if p.search(norm))
        + sum(1 for k in _POS_URDU[t] if k in norm)
        for t in POSITIVE_TOPICS
    }
    ranked = sorted(POSITIVE_TOPICS, key=lambda t: (-hits[t], POSITIVE_TOPICS.index(t)))
    return [t for t in ranked if hits[t]][:MAX_TOPICS]


def topics_for_mood(text: str, mood: str | None, embed: Embed | None = None) -> list[str]:
    """The diary's chips by mood: calm → good things (or none), ordinary day →
    none, stressed → stress topics ("other" = "General stress" only here),
    too short (mood None) → none."""
    if mood == "calm":
        return positive_topics(text)
    if mood == "stressed":
        return find_topics(text, embed)
    return []
