"""Email and password rules (same as the app's credentials.dart)."""

import pytest

from app.core.credentials import (
    is_valid_email,
    normalize_email,
    password_missing,
    password_problem,
    password_strength,
)


def test_email_is_trimmed_and_lower_case():
    assert normalize_email("  Ali.Raza@GMAIL.Com ") == "ali.raza@gmail.com"


@pytest.mark.parametrize(
    "email",
    ["ali@gmail.com", "a.b+c@students.cuiwah.edu.pk", "X_Y-z@mail.co", " Ali@Gmail.com "],
)
def test_good_emails(email):
    assert is_valid_email(email)


@pytest.mark.parametrize(
    "email",
    ["", "ali", "ali@", "@gmail.com", "ali@gmail", "ali@gmail.c", "ali @gmail.com",
     "ali@@gmail.com", "ali@gmail..com", "ali..x@gmail.com", "ali@gmail.c0m",
     "a@" + "x" * 200 + ".com"],
)  # fmt: skip
def test_bad_emails(email):
    assert not is_valid_email(email)


@pytest.mark.parametrize(
    ("password", "missing"),
    [
        ("", ["length", "upper", "lower", "digit", "special"]),
        ("Ab1!", ["length"]),
        ("abcdefg1!", ["upper"]),
        ("ABCDEFG1!", ["lower"]),
        ("Abcdefgh!", ["digit"]),
        ("Abcdefgh1", ["special"]),
        ("Abcdefg1!", []),
        ("Pass word 1", []),  # a space counts as a special character
    ],
)
def test_each_password_rule(password, missing):
    assert password_missing(password) == missing


@pytest.mark.parametrize(
    ("password", "strength"),
    [("abc", "weak"), ("Abcdefg1", "weak"), ("Abcdefg1!", "medium"), ("Abcdefghij1!", "strong")],
)
def test_strength(password, strength):
    assert password_strength(password) == strength


def test_problem_text():
    assert password_problem("Abcdefg1!") is None
    assert password_problem("abc") == (
        "Weak password. It needs at least 8 characters, one capital letter, one number, "
        "one special character (for example ! @ # -)."
    )
    assert "too long" in password_problem("Aa1!" + "é" * 40)  # 84 bytes


# ── Profile rules (name, age, department), DECISIONS 2026-12-09 ───────────

import re  # noqa: E402
from pathlib import Path  # noqa: E402

from app.core.credentials import (  # noqa: E402
    AGE_MAX,
    AGE_MIN,
    DEPARTMENTS,
    NAME_LETTER_RANGES,
    is_valid_age,
    is_valid_department,
    is_valid_name,
    normalize_name,
    profile_problem,
)

GOOD_NAMES = [
    "Ali",
    "Muhammad Rehan Khalid",
    "  Umayya   Wahid  ",  # trimmed, spaces inside collapsed
    "محمد ریحان",
    "مُحمّد علی",  # Urdu vowel marks
    "Zoë Ann",
    "Al",
    "A" * 50,
]
BAD_NAMES = [
    "",
    "   ",
    "A",
    "A" * 51,
    "Ali2",
    "M. Ali",
    "Abdul-Rehman",
    "O'Neil",
    "Ali_Khan",
    "Ali@home",
    "علی۲",  # Urdu digit
    "علی۔",  # Urdu full stop
    "\u200c\u200c",
    "Ali\tKhan",
    "😀 Ali",
]


@pytest.mark.parametrize("name", GOOD_NAMES)
def test_good_names(name):
    assert is_valid_name(name)


@pytest.mark.parametrize("name", BAD_NAMES)
def test_bad_names(name):
    assert not is_valid_name(name)


def test_name_is_trimmed_and_spaces_collapsed():
    assert normalize_name("  Ali    Raza ") == "Ali Raza"


def test_age_range():
    assert (AGE_MIN, AGE_MAX) == (15, 30)
    assert is_valid_age(15) and is_valid_age(30)
    assert not is_valid_age(14) and not is_valid_age(31) and not is_valid_age(True)


def test_departments():
    assert list(DEPARTMENTS) == [
        "cs", "se", "ece", "me", "ce", "ms", "math", "phy", "hum", "other"
    ]  # fmt: skip
    assert is_valid_department("cs") and not is_valid_department("Computer Science")


def test_profile_problem_gives_the_first_problem():
    assert profile_problem("Ali Khan", 20, "cs") is None
    assert profile_problem("Ali2", 99, "x")[0] == "invalid_name"
    assert profile_problem("Ali", 99, "x")[0] == "age_out_of_range"
    assert profile_problem("Ali", None, "cs")[0] == "age_out_of_range"
    assert profile_problem("Ali", 20, "x")[0] == "unknown_department"


# The SAME rules live in the app and in the sign-up trigger: keep them in step.
ROOT = Path(__file__).resolve().parents[2]
DART = (ROOT / "app/lib/core/validation/credentials.dart").read_text(encoding="utf-8")
SQL = next((ROOT / "supabase/migrations").glob("*_profile_age_department.sql")).read_text(
    encoding="utf-8"
)


def _ranges_text() -> str:
    def one(lo: int, hi: int) -> str:
        if (lo, hi) == (0x41, 0x5A):
            return "A-Z"
        if (lo, hi) == (0x61, 0x7A):
            return "a-z"
        return f"\\u{lo:04X}" if lo == hi else f"\\u{lo:04X}-\\u{hi:04X}"

    parts = [one(lo, hi) for lo, hi in NAME_LETTER_RANGES]
    # Python splits 06EA-06FC around the Urdu digits; the regexes list the two halves.
    return "".join(parts).replace("\\u06EA-\\u06FC", "\\u06EA-\\u06EF\\u06FA-\\u06FC")


def test_app_has_the_same_rules():
    assert f"const ageMin = {AGE_MIN};" in DART and f"const ageMax = {AGE_MAX};" in DART
    dart_depts = re.search(r"const departments = \[(.*?)\];", DART, re.S).group(1)
    assert re.findall(r"'(\w+)'", dart_depts) == list(DEPARTMENTS)
    dart_regex = DART.split("_nameWordRe = RegExp(")[1].split(");")[0]
    dart_ranges = "".join(re.findall(r"r'(?:\^\[)?([^']*?)(?:\]\+\$)?'", dart_regex))
    assert dart_ranges == _ranges_text()
    assert "nameMin = 2" in DART and "nameMax = 50" in DART


def test_trigger_has_the_same_rules():
    assert f"between {AGE_MIN} and {AGE_MAX}" in SQL
    for code in DEPARTMENTS:
        assert f"'{code}'" in SQL
    assert f"^[{_ranges_text()}]+( [{_ranges_text()}]+)*$" in SQL
    assert "between 2 and 50" in SQL
