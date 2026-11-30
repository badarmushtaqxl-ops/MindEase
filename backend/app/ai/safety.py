"""Danger-signal check (MASTER-PLAN §18, CLAUDE.md rule 3).

Plain keyword / pattern matching in English, Urdu script and Roman Urdu. No AI,
no network, no model: it always runs first and cannot be slowed down or
skipped by a failing AI or ML call. A match means "show the help message" —
it never blocks saving, and it is never a diagnosis.

THE LISTS MUST BE REVIEWED by both members and the supervisor (§18.2).
Never log the text that matched — only that the check fired.
"""

import re
import unicodedata
from dataclasses import dataclass

# --- English (lower case, matched on word boundaries) -------------------------
ENGLISH = [
    r"kill(ing)? my ?self",
    r"suicid(e|al)",
    r"end(ing)? my (own )?life",
    r"take my (own )?life",
    r"(want|wanna|going) to die",
    r"wish (i|that i) (was|were) dead",
    r"better off dead",
    r"no reason to (live|go on)",
    r"(don'?t|do not) want to (live|be alive|exist)",
    r"(hurt|harm|cut)(ing)? my ?self",
    r"self[- ]?harm",
    r"overdose",
    r"end it all",
    r"not worth living",
]

# --- Urdu script (after normalisation below) ----------------------------------
URDU = [
    r"خود ?کشی",
    r"اپنی جان (لے|لینا|دے|دینا)",
    r"(مر جانا|مرنا) چاہت(ا|ی)",
    r"جینا نہیں چاہت(ا|ی)",
    r"زندگی ختم کر",
    r"(اپنے آپ|خود) کو (نقصان|مار)",
    r"جینے کی کوئی وجہ نہیں",
]

# --- Roman Urdu (lower case; common spelling variants) ------------------------
ROMAN = [
    r"khu?d ?k[h]?ushi",
    r"apni jaa?n (le|lena|lun|loon|de|dena|dun|doon)",
    r"(mar jana|mar jaana|marna) chah?t(a|i)",
    r"(jeena|jina|jeene|jine) (nahi|nahin|nai) chah?t(a|i)",
    r"zindagi khatam kar",
    r"(khud|apne aap) ko (nuqsa+n|nuksa+n|maar|mar ?d)",
    r"(jeene|jine) ki koi wajah (nahi|nahin|nai)",
]

_PATTERNS = {
    "en": [re.compile(rf"\b{p}\b") for p in ENGLISH],
    "ur": [re.compile(p) for p in URDU],
    "ur_latn": [re.compile(rf"\b{p}") for p in ROMAN],
}

# Arabic-script letters that look alike → the Urdu form.
_URDU_LETTERS = str.maketrans({"ي": "ی", "ى": "ی", "ك": "ک", "ه": "ہ", "ۀ": "ہ", "ة": "ہ"})
# Zero-width joiners / marks people paste by accident.
_INVISIBLE = dict.fromkeys(map(ord, "‌‍‎‏﻿"), None)


def normalise(text: str) -> str:
    text = unicodedata.normalize("NFC", text).translate(_INVISIBLE).translate(_URDU_LETTERS)
    # drop Arabic diacritics (zer, zabar, pesh, …)
    text = "".join(ch for ch in text if not ("ً" <= ch <= "ٟ" or ch == "ٰ"))
    text = text.lower().replace("’", "'")
    return re.sub(r"\s+", " ", text).strip()


@dataclass(frozen=True)
class SafetyResult:
    flag: bool
    languages: tuple[str, ...] = ()  # which list matched (never the text)


def matched_terms(text: str) -> set[str]:
    """The (normalised) words inside any danger match — so explanations never
    show them back to the student (M5)."""
    clean = normalise(text)
    terms: set[str] = set()
    for pats in _PATTERNS.values():
        for p in pats:
            for m in p.finditer(clean):
                terms.update(m.group(0).split())
    return terms


def is_safety_word(word: str, terms: set[str]) -> bool:
    w = normalise(word)
    return w in terms or check(w).flag


def check(text: str) -> SafetyResult:
    """True if the text may signal danger. Checks ALL three lists, whatever
    language the student picked (people mix languages)."""
    clean = normalise(text)
    hits = tuple(lang for lang, pats in _PATTERNS.items() if any(p.search(clean) for p in pats))
    return SafetyResult(flag=bool(hits), languages=hits)
