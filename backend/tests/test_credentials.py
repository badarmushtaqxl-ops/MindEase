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
