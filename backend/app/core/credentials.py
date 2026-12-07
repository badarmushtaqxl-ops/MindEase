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
