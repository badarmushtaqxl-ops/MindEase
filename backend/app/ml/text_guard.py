"""Mood rules around the diary model (Model A) — pure functions, no model inside.

The model is a small TF-IDF + Logistic Regression trained on Dreaddit and our
own short Urdu / Roman Urdu set. Measured on made-up robustness inputs
(DECISIONS 2026-12-12, ml/MODEL_CARD.md "Limits") it gives numbers for text
with no meaning ("ok", "123"), reads negation as stress ("tension nahi hai"
0.93), reads happy Roman Urdu / chat English as stress ("i am soo happy
today …" → "General stress") and misses some Urdu-script stress.

So the backend reads the text's MOOD with fixed word lists (English, Roman
Urdu, Urdu script, emoji), after the normaliser (soo → so, gud → good):

* stress cues: stress words ("stressed", "pareshan", "دباؤ"), negative words
  ("sad", "thaka", "masla"), phrases ("could not sleep", "neend nahi") and a
  NEGATED good word ("not happy", "khush nahi");
* calm cues: good words ("happy", "khush", "sukoon", "chill", "maza"),
  phrases ("slept well", "maza aya") and a NEGATED stress word
  ("not stressed", "koi masla nahi", "پریشانی نہیں");
* a negation counts within 3 words, inside the same clause (a comma, "but",
  "lekin", "مگر" … ends it).

Mood → the number the model gave is kept inside the mood's band:

  stressed (more stress cues, or a tie)  p >= 0.62   → D >= 62
  calm     (more calm cues)              p <= 0.30   → D <= 30
  no cues, model sure (p >= 0.70)        stressed, p kept
  no cues otherwise                      ordinary day, 0.35 <= p <= 0.55

Too short → D is not used at all (weights re-balanced over Q and H, rule 21):
fewer than 3 real words (2+ letters, not one repeated letter) and no cue
word, or a text under 5 real words with no cue and 0.40 <= p < 0.60.

The level still comes only from the scoring rules (rule 5); these rules only
decide whether, and in which band, the model's number may be used.
"""

import re
import unicodedata

from app.ai.normalise import normalise_text

MIN_WORDS = 3
SHORT_WORDS = 5
UNSURE_LOW, UNSURE_HIGH = 0.40, 0.60
CALM_CAP = 0.30
ORDINARY_LOW, ORDINARY_HIGH = 0.35, 0.55
STRESS_FLOOR = 0.62
MODEL_SURE = 0.70
WINDOW = 3

CALM, ORDINARY, STRESSED = "calm", "ordinary", "stressed"

_STRESS = {
    # English
    "stress", "stressed", "stressful", "tension", "tensed", "tense", "anxious",
    "anxiety", "worried", "worry", "worrying", "worries", "pressure", "overwhelmed",
    "panic", "panicking", "exhausted", "frustrated", "frustrating", "depressed", "upset",
    "nervous", "scared", "afraid", "burnout", "burnt", "sad", "unhappy", "cry",
    "crying", "cried", "tears", "angry", "fight", "fought", "fighting", "argument",
    "fail", "failed", "failing", "failure", "hopeless", "helpless", "hate", "terrible",
    "awful", "horrible", "worst", "bad", "problem", "problems", "difficult", "struggle",
    "struggling", "tired", "drained", "sick", "ill", "pain", "headache", "fever",
    "lonely", "alone", "lost", "confused", "fear", "scary", "ruined", "behind",
    "trouble", "mess", "messed", "hurt", "hurts", "broke", "useless", "die", "dying",
    "suicide", "kill", "miserable", "irritated", "annoyed", "deadline", "deadlines",
    "overload", "overloaded", "restless", "insomnia", "sleepless", "annoying", "argue",
    "argued", "badly", "rejected", "shouted",
    # Roman Urdu
    "pareshan", "pareshani", "preshan", "preshani", "fikar", "fikr", "ghabrahat",
    "ghabrana", "ghabra", "dabao", "dabaav", "takleef", "udaas", "udas", "tensn",
    "thaka", "thaki", "thakan", "thakawat", "masla", "masle", "masail", "mushkil",
    "bura", "buri", "kharab", "rona", "roya", "royi", "gussa", "naraz", "larai",
    "jhagra", "dukhi", "dukh", "gham", "akela", "akeli", "tanha", "bimar", "bemar",
    "dard", "darr", "khauf", "pareshaan", "bechain", "bechaini", "mayoos", "maayoos",
    "khudkushi", "marna", "bojh", "tang",
    # Urdu script
    "پریشان", "پریشانی", "ٹینشن", "دباؤ", "فکر", "گھبراہٹ", "تناؤ", "اداس",
    "تکلیف", "خوف", "بےچینی", "تھکا", "تھکی", "تھکن", "تھکاوٹ", "مسئلہ", "مسائل",
    "مشکل", "برا", "بری", "خراب", "رونا", "رویا", "روئی", "غصہ", "ناراض", "لڑائی",
    "جھگڑا", "دکھی", "دکھ", "غم", "اکیلا", "اکیلی", "تنہا", "بیمار", "درد", "ڈر",
    "مایوس", "خودکشی", "مرنا", "بوجھ",
}  # fmt: skip
_GOOD = {
    # English
    "happy", "happier", "happiest", "glad", "great", "good", "nice", "amazing",
    "awesome", "fun", "enjoyed", "enjoy", "enjoying", "relaxed", "relaxing", "relax",
    "calm", "peaceful", "peace", "chill", "chilled", "chilling", "rested", "fresh",
    "refreshed", "grateful", "thankful", "blessed", "proud", "excited", "love",
    "loved", "lovely", "smile", "smiled", "smiling", "laughed", "laughing", "fine",
    "better", "wonderful", "fantastic", "cheerful", "satisfied", "productive",
    "positive", "joy", "joyful", "beautiful", "best", "relieved", "comfortable", "easy",
    # Roman Urdu
    "khush", "khushi", "maza", "mazaa", "mazay", "maze", "sukoon", "sakoon",
    "pursukoon", "acha", "achha", "achi", "achhi", "theek", "thik", "behtar",
    "shukar", "shukr", "alhamdulillah", "aram", "araam", "mazedar", "zabardast",
    "khushgawar", "hansi",
    # Urdu script
    "خوش", "خوشی", "مزہ", "مزے", "سکون", "پرسکون", "اچھا", "اچھی", "ٹھیک", "بہتر",
    "شکر", "الحمدللہ", "آرام", "زبردست", "خوشگوار", "ہنسی",
}  # fmt: skip
# Phrases on the normalised text (their words are not counted again).
_STRESS_PHRASES = (
    "could not sleep", "couldnt sleep", "cant sleep", "can not sleep", "cannot sleep",
    "did not sleep", "didnt sleep", "no sleep", "not slept", "neend nahi", "neend nahin",
    "so nahi saka", "so nahi saki", "so nahi paya", "dil nahi lag", "mann nahi lag",
    "samajh nahi aa", "kuch samajh nahi", "fail ho", "nahi ho raha", "nahi ho rahi",
    "feeling low", "too much", "can't focus", "cant focus", "not happy",
    "نیند نہیں", "سو نہیں", "دل نہیں لگ", "سمجھ نہیں",
)  # fmt: skip
_GOOD_PHRASES = (
    "slept well", "went well", "good day", "great day", "well rested", "all good",
    "feeling good", "feel good", "feeling better", "acha din", "achha din", "achi neend",
    "maza aya", "maza aaya", "mazay kiye", "sab theek", "sab thik", "sab acha",
    "dil khush", "اچھا دن", "اچھی نیند", "مزہ آیا", "سب ٹھیک", "دل خوش",
)  # fmt: skip
# "not stressed", "no tension", "never anxious", "nothing to worry about"
_NEG_BEFORE = {
    "not", "no", "never", "without", "isnt", "wasnt", "dont", "didnt", "doesnt",
    "arent", "werent", "aint", "nor", "zero", "nothing", "hardly", "koi", "bina",
    "baghair", "کوئی", "بغیر", "بنا",
}  # fmt: skip
# "tension nahi hai", "pareshani nahi", "پریشانی نہیں"
_NEG_AFTER = {"nahi", "nahin", "nai", "nhi", "nahe", "nahee", "نہیں", "نھیں"}
# "koi pareshani nahi": "koi" alone is not a negation, it needs "nahi" too
_NEEDS_AFTER = {"koi", "کوئی"}
# a negation does not reach past these
_BOUNDARY_WORDS = {
    "but", "however", "although", "though", "yet", "lekin", "magar", "phir",
    "مگر", "لیکن", "پھر",
}  # fmt: skip
_STRESS_EMOJI = set("😭😢😩😫😞😔😟😣😖😰😱😨😡😠🤯💔😓🥺😪🤒🤕")
_GOOD_EMOJI = set("😊😀😃😄😁🙂😌😍🥰❤💖💕🌸✨🎉😎🤩☺😇👍🥳")

_TOKEN = re.compile(r"[^\W\d_]+(?:['’][^\W\d_]+)?|[.,!?;:،۔؟\n]", re.UNICODE)
_URDU_JOIN = {"بے چینی": "بےچینی"}
_BREAK = "|"


def _letters(token: str) -> int:
    return sum(1 for ch in token if unicodedata.category(ch).startswith("L"))


def _prepared(text: str) -> str:
    text = normalise_text(text)
    for a, b in _URDU_JOIN.items():
        text = text.replace(a, b)
    return text


def _tokens(norm: str) -> list[str]:
    out = []
    for t in _TOKEN.findall(norm):
        t = t.replace("'", "").replace("’", "")
        out.append(_BREAK if (not _letters(t) or t in _BOUNDARY_WORDS) else t)
    return out


def words(text: str) -> list[str]:
    """Lower-case words of the normalised text (letters of any script)."""
    return [t for t in _tokens(_prepared(text)) if t != _BREAK]


def real_words(text: str) -> int:
    """Words with at least 2 letters that are not one repeated letter."""
    return sum(1 for w in words(text) if _letters(w) >= 2 and len(set(w)) > 1)


def _base(w: str) -> str:
    """'happyy' → 'happy' (a doubled last letter from chat spelling)."""
    return w[:-1] if len(w) > 3 and w[-1] == w[-2] else w


def _kind(w: str) -> str | None:
    for x in (w, _base(w)):
        if x in _STRESS:
            return "stress"
        if x in _GOOD:
            return "good"
    return None


def _negated(ts: list[str], i: int) -> bool:
    j, before = i - 1, []
    while j >= 0 and len(before) < WINDOW and ts[j] != _BREAK:
        before.append(ts[j])
        j -= 1
    j, after = i + 1, []
    while j < len(ts) and len(after) < WINDOW and ts[j] != _BREAK:
        after.append(ts[j])
        j += 1
    if any(w in _NEG_AFTER for w in after):
        return True
    return any(w in _NEG_BEFORE and w not in _NEEDS_AFTER for w in before)


def cues(text: str) -> dict:
    """Counts of stress / calm cues, and whether any came from a word."""
    norm = _prepared(text)
    stress = calm = 0
    for ph in _STRESS_PHRASES:
        if ph in norm:
            stress += 1
            norm = norm.replace(ph, " , ")
    for ph in _GOOD_PHRASES:
        if ph in norm:
            calm += 1
            norm = norm.replace(ph, " , ")
    word_cue = stress + calm > 0
    ts = _tokens(norm)
    for i, w in enumerate(ts):
        kind = _kind(w) if w != _BREAK else None
        if kind is None:
            continue
        word_cue = True
        if (kind == "stress") != _negated(ts, i):
            stress += 1
        else:
            calm += 1
    stress += sum(1 for ch in text if ch in _STRESS_EMOJI)
    calm += sum(1 for ch in text if ch in _GOOD_EMOJI)
    return {"stress": stress, "calm": calm, "word_cue": word_cue}


def read(p: float, text: str) -> tuple[float, str, str | None]:
    """(p kept in the mood's band, mood, which rule acted or None)."""
    c = cues(text)
    if c["stress"] and c["stress"] >= c["calm"]:
        return max(p, STRESS_FLOOR), STRESSED, ("stress_cues" if p < STRESS_FLOOR else None)
    if c["calm"] > c["stress"]:
        return min(p, CALM_CAP), CALM, ("calm_cues" if p > CALM_CAP else None)
    if p >= MODEL_SURE:
        return p, STRESSED, None
    q = min(max(p, ORDINARY_LOW), ORDINARY_HIGH)
    return q, ORDINARY, ("ordinary" if q != p else None)


def adjust(p: float, text: str) -> tuple[float, str | None]:
    """p after the mood rules, and which rule acted (or None)."""
    q, _, rule = read(p, text)
    return q, rule


def usable(p: float, text: str) -> bool:
    """May the model's p become D? (False → D left out, like a skipped diary.)"""
    n = real_words(text)
    c = cues(text)
    if n < MIN_WORDS and not c["word_cue"]:
        return False
    no_cue = c["stress"] == 0 and c["calm"] == 0
    return not (no_cue and n < SHORT_WORDS and UNSURE_LOW <= p < UNSURE_HIGH)


def apply(scored: tuple[float, float, str] | None, text: str) -> dict | None:
    """The model's (D, p, version) after the rules. None = model unavailable.

    d / mood are None when the text cannot be used ("too short"); p is the
    p after the rules (kept for the record); guard says which rule acted."""
    if scored is None:
        return None
    _, p, version = scored
    ok = usable(p, text)
    q, mood, rule = read(p, text)
    return {
        "d": round(100 * min(max(q, 0.0), 1.0), 1) if ok else None,
        "p": round(q, 5),
        "version": version,
        "usable": ok,
        "mood": mood if ok else None,
        "guard": rule,
    }
