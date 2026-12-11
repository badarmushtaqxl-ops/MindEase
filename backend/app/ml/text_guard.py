"""Guards around the diary model (Model A) — pure functions, no model inside.

The model is a small TF-IDF + Logistic Regression trained on Dreaddit and our
own short Urdu / Roman Urdu set. Measured on robustness inputs (DECISIONS
2026-12-12, ml/MODEL_CARD.md "Limits") it

  * gives a confident-looking number for text with no meaning ("ok", "123",
    emoji only) — it must not guess there;
  * reads "not stressed", "tension nahi hai", "پریشانی نہیں" as stress
    (it sees the stress word, not the "not");
  * misses some clear stress in Urdu script (too few Urdu examples).

So, in this order:

1. ``real_words``: words with at least 2 letters (any script); digits, emoji,
   punctuation and one repeated letter do not count.
2. ``adjust``: a fixed list of stress words. If every stress word is negated
   ("not / no / never …" before it, "nahi / نہیں …" after it) the text is
   calm → p is capped at ``CALM_CAP``. If a stress word is NOT negated, p is
   at least ``STRESS_FLOOR``. No stress word → the model's p unchanged.
3. ``usable``: D is used only if the text has at least ``MIN_WORDS`` real
   words (or a stress word, e.g. "no tension"), and a short text
   (< ``SHORT_WORDS``) whose p is unsure (``UNSURE_LOW`` ≤ p < ``UNSURE_HIGH``)
   is not used either. Not used → D is left out and the weights are
   re-balanced over Q and H, exactly like a skipped diary (rule 21).

The level still comes only from the scoring rules (rule 5); this only decides
whether, and in which half, the model's number may be used.
"""

import re
import unicodedata

MIN_WORDS = 3
SHORT_WORDS = 8
UNSURE_LOW, UNSURE_HIGH = 0.40, 0.60
CALM_CAP = 0.30
STRESS_FLOOR = 0.62
WINDOW = 3  # a negation counts up to 3 words away from the stress word

_STRESS = {
    # English
    "stress", "stressed", "stressful", "tension", "tensed", "tense", "anxious",
    "anxiety", "worried", "worry", "worrying", "pressure", "overwhelmed",
    "panic", "panicking", "exhausted", "frustrated", "depressed", "upset",
    "nervous", "scared", "afraid", "burnout", "burnt",
    # Roman Urdu
    "pareshan", "pareshani", "preshan", "preshani", "fikar", "fikr", "ghabrahat",
    "ghabrana", "dabao", "dabaav", "tang", "takleef", "udaas",
    "udas", "tensn",
    # Urdu script
    "پریشان", "پریشانی", "ٹینشن", "دباؤ", "فکر", "گھبراہٹ", "تناؤ", "اداس",
    "تکلیف", "خوف", "بےچینی", "بے چینی",
}  # fmt: skip
# "not stressed", "no tension", "never anxious", "isn't stressful", "without stress"
_NEG_BEFORE = {
    "not", "no", "never", "without", "isnt", "wasnt", "dont", "didnt", "doesnt",
    "arent", "werent", "aint", "nor", "zero", "koi",
    "کوئی", "بغیر", "بنا",
}  # fmt: skip
# "tension nahi hai", "pareshani nahi", "پریشانی نہیں"
_NEG_AFTER = {"nahi", "nahin", "nai", "nhi", "nahe", "na", "nahee", "نہیں", "نہ", "نھیں"}
# "koi pareshani nahi": "koi" alone is not a negation, it needs "nahi" too
_NEEDS_AFTER = {"koi", "کوئی"}

_WORD = re.compile(r"[^\W\d_]+(?:['’][^\W\d_]+)?", re.UNICODE)
_URDU_JOIN = {"بے چینی": "بےچینی"}


def _letters(token: str) -> int:
    return sum(1 for ch in token if unicodedata.category(ch).startswith("L"))


def words(text: str) -> list[str]:
    """Lower-case words (letters of any script); "isn't" → "isnt"."""
    for a, b in _URDU_JOIN.items():
        text = text.replace(a, b)
    return [w.lower().replace("'", "").replace("’", "") for w in _WORD.findall(text)]


def real_words(text: str) -> int:
    """Words with at least 2 letters that are not one repeated letter."""
    return sum(1 for w in words(text) if _letters(w) >= 2 and len(set(w)) > 1)


def _negated(ws: list[str], i: int) -> bool:
    before = ws[max(0, i - WINDOW) : i]
    after = ws[i + 1 : i + 1 + WINDOW]
    if any(w in _NEG_AFTER for w in after):
        return True
    return any(w in _NEG_BEFORE and w not in _NEEDS_AFTER for w in before)


def stress_words(text: str) -> tuple[int, int]:
    """(stress words, of which negated)."""
    ws = words(text)
    hits = [i for i, w in enumerate(ws) if w in _STRESS]
    return len(hits), sum(1 for i in hits if _negated(ws, i))


def adjust(p: float, text: str) -> tuple[float, str | None]:
    """p after the negation / stress-word guard, and which guard acted."""
    hits, negated = stress_words(text)
    if hits and negated == hits:
        return (min(p, CALM_CAP), "negation") if p > CALM_CAP else (p, None)
    if hits and p < STRESS_FLOOR:
        return STRESS_FLOOR, "stress_words"
    return p, None


def usable(p: float, text: str) -> bool:
    """May this p become D? (False → D left out, like a skipped diary.)"""
    n = real_words(text)
    has_stress_word = stress_words(text)[0] > 0
    if n < MIN_WORDS and not has_stress_word:
        return False
    return not (n < SHORT_WORDS and UNSURE_LOW <= p < UNSURE_HIGH)


def apply(scored: tuple[float, float, str] | None, text: str) -> dict | None:
    """The model's (D, p, version) after the guards. None = model unavailable.

    d is None when the text cannot be used ("too short"); p is the guarded p
    (kept for the record), guard says which guard acted (or None)."""
    if scored is None:
        return None
    _, p, version = scored
    p, guard = adjust(p, text)
    ok = usable(p, text)
    return {
        "d": round(100 * min(max(p, 0.0), 1.0), 1) if ok else None,
        "p": round(p, 5),
        "version": version,
        "usable": ok,
        "guard": guard,
    }
