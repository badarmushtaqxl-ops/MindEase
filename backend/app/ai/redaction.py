"""redact(): removes identity details before any text leaves our server
(MASTER-PLAN §9.5, CLAUDE.md rule 6): email addresses, phone numbers, long
ID-like numbers (e.g. a university registration number) and the student's own
name. The student's id is never part of a prompt in the first place."""

import re

EMAIL = re.compile(r"[\w.+-]+@[\w-]+(\.[\w-]+)+")
# +92 300 1234567, 0300-1234567, 03001234567, (051) 1234567 …
PHONE = re.compile(r"(?<!\w)(\+?\d[\d\s().-]{7,}\d)(?!\w)")
# CIIT/FA22-BCS-123 style registration numbers
REG_NO = re.compile(r"\b[A-Za-z]{2,5}\d{2}-[A-Za-z]{2,4}-\d{2,4}\b")


def _name_parts(full_name: str | None) -> list[str]:
    # Parts of 3+ letters only, so "Ali" is removed but not short words like "Me".
    return sorted(
        {p for p in re.split(r"\s+", full_name or "") if len(p) >= 3}, key=len, reverse=True
    )


def redact(text: str, full_name: str | None = None) -> str:
    out = EMAIL.sub("[email]", text)
    out = REG_NO.sub("[id]", out)
    out = PHONE.sub("[number]", out)
    for part in _name_parts(full_name):
        out = re.sub(rf"(?<!\w){re.escape(part)}(?!\w)", "[name]", out, flags=re.IGNORECASE)
    return out
