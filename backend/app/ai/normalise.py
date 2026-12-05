"""Text normaliser for the diary (M2) — runs BEFORE the ML model, the topics
and (in addition to the raw text) the safety check. The student's text is
always SAVED exactly as written; only the analysis sees the normalised copy.

Steps (plain Python, no network, never raises):
  1. clean(): Unicode NFC, invisible marks removed, Arabic-script letters
     unified (ي→ی, ك→ک, ه→ہ), Urdu diacritics dropped, lower case, one space
  2. letters repeated 3+ times cut to 2 ("soooo" → "soo", "tiredddd" → "tiredd"
     is then left alone unless listed)
  3. whole-word replacements from the word lists, one editable file per
     language in app/ai/wordlists/ (en.txt, ur_latn.txt, ur.txt):
     short forms and chat spelling (bcz → because, bht → bohot,
     tnsn → tension, nhi → nahi) and common misspellings (accessive → excessive).
All three lists are applied to every text: students mix languages.
"""

import logging
import re
import unicodedata
from functools import lru_cache
from pathlib import Path

log = logging.getLogger(__name__)

WORDLISTS = Path(__file__).resolve().parent / "wordlists"
LANGUAGES = ("en", "ur_latn", "ur")

# Arabic-script letters that look alike → the Urdu form.
_URDU_LETTERS = str.maketrans({"ي": "ی", "ى": "ی", "ك": "ک", "ه": "ہ", "ۀ": "ہ", "ة": "ہ"})
# Zero-width joiners / marks people paste by accident.
_INVISIBLE = dict.fromkeys(map(ord, "‌‍‎‏﻿"), None)
_REPEATS = re.compile(r"(\w)\1{2,}")
# A "word" keeps / and ' inside it so b/c, w/o and don't stay one token.
_TOKEN = re.compile(r"[^\s.,!?;:\"()\[\]{}…،۔؟“”‘—-]+")


def clean(text: str) -> str:
    """Spelling-neutral cleaning (also used by the safety check)."""
    text = unicodedata.normalize("NFC", text).translate(_INVISIBLE).translate(_URDU_LETTERS)
    # drop Arabic diacritics (zer, zabar, pesh, …)
    text = "".join(ch for ch in text if not ("ً" <= ch <= "ٟ" or ch == "ٰ"))
    text = text.lower().replace("’", "'")
    return re.sub(r"\s+", " ", text).strip()


def _read(path: Path) -> dict[str, str]:
    rules: dict[str, str] = {}
    for n, line in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        line = line.split("#", 1)[0].strip()
        if not line:
            continue
        written, sep, replacement = line.partition("=")
        written, replacement = clean(written), clean(replacement)
        if not sep or not written or not replacement or " " in written:
            log.warning("word list %s line %d ignored", path.name, n)
            continue
        if written != replacement:
            rules[written] = replacement
    return rules


@lru_cache
def rules() -> dict[str, str]:
    """All replacements (en, then Roman Urdu, then Urdu). A missing or broken
    file only means fewer replacements — never an error."""
    merged: dict[str, str] = {}
    for lang in LANGUAGES:
        path = WORDLISTS / f"{lang}.txt"
        try:
            merged.update(_read(path))
        except OSError:
            log.warning("word list missing: %s", path.name)
    return merged


def normalise_text(text: str) -> str:
    """The copy of the text used for analysis. Idempotent."""
    table = rules()
    text = _REPEATS.sub(r"\1\1", clean(text))

    def swap(m: re.Match) -> str:
        word = m.group(0)
        core = word.strip("'")
        if core in table:
            return word.replace(core, table[core], 1)
        return word

    return _TOKEN.sub(swap, text)
