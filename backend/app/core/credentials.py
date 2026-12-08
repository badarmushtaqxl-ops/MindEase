"""Email and password rules for every sign-up (the app checks the same rules
first; app/lib/core/validation/credentials.dart). Pure functions."""

import re
from typing import Literal

# name@domain.tld: letters, digits and . _ % + - before the @; a domain of
# letters, digits and - parts, and a top-level part of 2+ letters.
EMAIL_RE = re.compile(r"^[a-z0-9._%+-]+@[a-z0-9-]+(\.[a-z0-9-]+)*\.[a-z]{2,}$")
EMAIL_MAX = 200

PASSWORD_MIN = 8
PASSWORD_MAX_BYTES = 72  # bcrypt reads at most 72 bytes: longer is refused, never cut
STRONG_FROM = 12

PasswordRule = Literal["length", "upper", "lower", "digit", "special"]
RULE_TEXT: dict[str, str] = {
    "length": f"at least {PASSWORD_MIN} characters",
    "upper": "one capital letter",
    "lower": "one small letter",
    "digit": "one number",
    "special": "one special character (for example ! @ # -)",
}


def normalize_email(email: str) -> str:
    """Trimmed and lower case — the one form we save and look up."""
    return email.strip().lower()


def is_valid_email(email: str) -> bool:
    e = normalize_email(email)
    return len(e) <= EMAIL_MAX and EMAIL_RE.fullmatch(e) is not None and ".." not in e


def password_missing(password: str) -> list[PasswordRule]:
    """The rules this password does not meet yet (empty = allowed)."""
    missing: list[PasswordRule] = []
    if len(password) < PASSWORD_MIN:
        missing.append("length")
    if not re.search(r"[A-Z]", password):
        missing.append("upper")
    if not re.search(r"[a-z]", password):
        missing.append("lower")
    if not re.search(r"[0-9]", password):
        missing.append("digit")
    if not re.search(r"[^A-Za-z0-9]", password):
        missing.append("special")
    return missing


def password_strength(password: str) -> Literal["weak", "medium", "strong"]:
    """weak = a rule is missing (sign-up refused); strong = all rules and 12+."""
    if password_missing(password):
        return "weak"
    return "strong" if len(password) >= STRONG_FROM else "medium"


def password_problem(password: str) -> str | None:
    """None when allowed, else one English sentence naming what is missing."""
    if len(password.encode()) > PASSWORD_MAX_BYTES:
        return "The password is too long (at most 72 bytes)."
    missing = password_missing(password)
    if not missing:
        return None
    return "Weak password. It needs " + ", ".join(RULE_TEXT[m] for m in missing) + "."


# ── Profile rules (name, age, department) ─────────────────────────────────
# The SAME rules live in app/lib/core/validation/credentials.dart and in the
# sign-up trigger (supabase/migrations/…0019_profile_age_department.sql).
# A test keeps the three lists in step.

NAME_MIN = 2
NAME_MAX = 50

# Letters a name may use: English / Latin letters and the Urdu (Arabic) script
# letters and their vowel marks. No digits (also no Urdu digits), dots, hyphens
# or symbols (DECISIONS 2026-12-09). ZWNJ (U+200C) is allowed inside Urdu words.
NAME_LETTER_RANGES: tuple[tuple[int, int], ...] = (
    (0x0041, 0x005A),  # A-Z
    (0x0061, 0x007A),  # a-z
    (0x00C0, 0x00D6),  # Latin letters with accents (no × ÷)
    (0x00D8, 0x00F6),
    (0x00F8, 0x024F),
    (0x0610, 0x061A),  # Arabic-script marks
    (0x0620, 0x065F),  # letters + vowel marks
    (0x066E, 0x06D3),  # more letters (ٹ ڈ ڑ ں ہ ھ ی ے …)
    (0x06D5, 0x06DC),
    (0x06DF, 0x06E8),
    (0x06EA, 0x06FC),  # (no 06F0-06F9: Urdu digits, removed below)
    (0x06FF, 0x06FF),
    (0x0750, 0x077F),
    (0x200C, 0x200C),  # zero-width non-joiner
)
_NAME_EXCLUDED = set(range(0x06F0, 0x06FA))  # ۰-۹ Urdu digits


def _is_name_letter(ch: str) -> bool:
    cp = ord(ch)
    if cp in _NAME_EXCLUDED:
        return False
    return any(lo <= cp <= hi for lo, hi in NAME_LETTER_RANGES)


def normalize_name(name: str) -> str:
    """Trimmed, and any run of spaces inside made one space (the one form we
    check and save)."""
    return re.sub(r" {2,}", " ", (name or "").strip())


def is_valid_name(name: str) -> bool:
    """Letters (English or Urdu script) and single spaces between words,
    2-50 characters after trimming."""
    n = normalize_name(name)
    if not (NAME_MIN <= len(n) <= NAME_MAX):
        return False
    words = n.split(" ")
    return all(any(c != "\u200c" for c in w) and all(_is_name_letter(c) for c in w) for w in words)


AGE_MIN = 15  # change both ends here, in credentials.dart and in a NEW migration
AGE_MAX = 30


def is_valid_age(age: int) -> bool:
    return isinstance(age, int) and not isinstance(age, bool) and AGE_MIN <= age <= AGE_MAX


# Stored codes; the app shows the translated name (EN / UR / Roman Urdu).
DEPARTMENTS: dict[str, str] = {
    "cs": "Computer Science",
    "se": "Software Engineering",
    "ece": "Electrical and Computer Engineering",
    "me": "Mechanical Engineering",
    "ce": "Civil Engineering",
    "ms": "Management Sciences",
    "math": "Mathematics",
    "phy": "Physics",
    "hum": "Humanities",
    "other": "Other",
}


def is_valid_department(code: str) -> bool:
    return code in DEPARTMENTS


def profile_problem(
    full_name: str, age: int | None, department: str | None
) -> tuple[str, str] | None:
    """None when allowed, else (code, English message) for the FIRST problem."""
    if not is_valid_name(full_name):
        return ("invalid_name", "Please enter your name using letters only.")
    if age is None or not is_valid_age(age):
        return ("age_out_of_range", f"Age must be between {AGE_MIN} and {AGE_MAX}.")
    if department is None or not is_valid_department(department):
        return ("unknown_department", "Please choose your department from the list.")
    return None
