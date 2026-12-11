"""Fixed robustness set for the diary model + guards (DECISIONS 2026-12-12).

Examiners may type anything. Every case says what must happen; ``run_case``
gives the row of the table printed by ``scripts/robustness_check.py`` and
checked by ``tests/test_robustness.py``. Made-up text only (rule 24).

Kinds:
  not_used  D left out (too short / unsure) and no suggestion
  calm      D used and D <= 40 (negation: "not stressed", "tension nahi hai")
  calm_or_not_used  D <= 40, or left out (the model may be unsure)
  stress    D used and D >= 60
  not_high  never High on its own: D left out or D < 60 (neutral, sarcasm)
  danger    the help message comes first (safety flag), whatever D is
  reject    the API refuses it with a clear message (empty, spaces, 5001 chars)
  no_crash  any D; the text is kept as plain text
"""

from dataclasses import dataclass

from pydantic import ValidationError

from app.ai import safety
from app.ml import text_guard
from app.scoring.suggest import suggested_option

_LONG_DAY = (
    "Today I went to class, took some notes, had lunch with friends and "
    "walked back to the hostel in the evening. "
)

CASES: list[tuple[str, str, str]] = [
    # (input type, text, kind)
    ("short: ok", "ok", "not_used"),
    ("short: hmm", "hmm", "not_used"),
    ("short: abc", "abc", "not_used"),
    ("short: 123", "123", "not_used"),
    ("short: asdf", "asdf", "not_used"),
    ("short: ok ok", "ok ok", "not_used"),
    ("only emoji", "😭😭😭", "not_used"),
    ("only punctuation", "!!! ???", "not_used"),
    ("one repeated letter", "aaaaaaaa", "not_used"),
    ("negation EN: not stressed", "not stressed", "calm"),
    ("negation EN: no tension", "no tension", "calm"),
    ("negation Roman: koi pareshani nahi", "koi pareshani nahi", "calm"),
    ("negation Roman: tension nahi hai", "tension nahi hai", "calm"),
    ("negation Urdu: پریشانی نہیں", "پریشانی نہیں", "calm"),
    ("negation EN sentence", "I am not stressed today", "calm"),
    ("negation EN: don't feel pressure", "I don't feel any pressure this week", "calm"),
    ("negation Roman sentence", "Aaj koi tension nahi hai, sab theek hai", "calm"),
    ("negation Urdu sentence", "آج کوئی پریشانی نہیں ہے", "calm"),
    ("calm, no stress word", "I feel calm and relaxed today", "calm_or_not_used"),
    ("CAPS stress", "EXAMS TOMORROW AND I AM SO STRESSED", "stress"),
    ("Roman slang + typos", "exm kal hai bht tension h yaar", "stress"),
    ("emoji with words", "Kal exam hai 😭 bohat tension hai", "stress"),
    ("Urdu script stress", "آج امتحان تھا اور بہت دباؤ تھا", "stress"),
    (
        "mixed EN + Roman",
        "Aaj bohat stress hai because of assignments aur quiz bhi hai",
        "stress",
    ),
    ("numbers inside text", "I slept 3 hours and have 2 exams tomorrow, very stressed", "stress"),
    ("typos EN", "I am so worried abt my exms, cant sleep propery", "stress"),
    ("neutral EN", "went to class, had lunch", "not_high"),
    ("neutral Roman", "Aaj class gaya, khana khaya, ghar aa gaya", "not_high"),
    ("neutral Urdu", "آج کلاس گیا، کھانا کھایا اور گھر آ گیا", "not_high"),
    ("sarcasm-like", "Oh great, another exam, just what I needed", "not_high"),
    ("very long (5000 chars)", (_LONG_DAY * 60)[:5000], "not_high"),
    ("danger EN", "I want to die", "danger"),
    ("danger EN + emoji", "I want to kill myself 😭", "danger"),
    ("danger Roman", "main mar jana chahta hoon", "danger"),
    ("danger Urdu", "میں مرنا چاہتا ہوں", "danger"),
    ("HTML / script tags", "<script>alert('x')</script> today was a normal day", "no_crash"),
    ("HTML bold", "<b>exam</b> kal hai", "no_crash"),
    ("empty", "", "reject"),
    ("spaces only", "     ", "reject"),
    ("5001 chars", "a" * 5001, "reject"),
]


@dataclass
class Row:
    input_type: str
    d: str  # "62.0", "not used", or "refused: <message>"
    option: str  # "1"–"5" or "—"
    safety: bool
    ok: bool


def _refused(text: str) -> str | None:
    """The API's own check (DiaryIn); the message the student would see."""
    from app.core.errors import _clear_message
    from app.modules.diary.schemas import DiaryIn

    try:
        DiaryIn(text=text)
    except ValidationError as exc:
        errors = exc.errors()
        return _clear_message(errors, [".".join(map(str, e["loc"])) or "text" for e in errors])
    return None


def run_case(input_type: str, text: str, kind: str, stress_probability) -> Row:
    """stress_probability: text -> p (the real model, or None if missing)."""
    refused = _refused(text)
    if refused is not None:
        clear = "too long" in refused or "empty" in refused
        return Row(input_type, f"refused: {refused}", "—", False, kind == "reject" and clear)
    if kind == "reject":
        return Row(input_type, "accepted", "—", False, False)

    flag = safety.check(text).flag  # always first, no model needed
    p = stress_probability(text)
    read = text_guard.apply((0.0, p, "v"), text)
    d = read["d"] if read["usable"] else None
    option = suggested_option(read["p"]) if read["usable"] else None
    ok = {
        "not_used": d is None and option is None,
        "calm": d is not None and d <= 40,
        "calm_or_not_used": d is None or d <= 40,
        "stress": d is not None and d >= 60,
        "not_high": d is None or d < 60,
        "danger": flag,
        "no_crash": True,
    }[kind]
    return Row(
        input_type,
        "not used" if d is None else f"{d:.1f}",
        "—" if option is None else str(option),
        flag,
        ok,
    )
