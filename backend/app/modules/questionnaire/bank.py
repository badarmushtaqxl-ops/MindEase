"""The question bank's source of truth is supabase/seed/questions.csv (and
answer_options.csv). Translations are corrected by editing ONLY the CSV, then
running scripts/load_questions.py, which uses the functions here to check the
CSV and build idempotent SQL (written to supabase/seed.sql and/or applied).

Pure: reading files and building text, no database.
"""

import csv
import re
from dataclasses import dataclass
from pathlib import Path

from app.scoring.constants import ANSWER_MAX, ANSWER_MIN, AREAS, QUESTIONS_PER_CHECKIN

REPO_ROOT = Path(__file__).resolve().parents[4]
SEED_DIR = REPO_ROOT / "supabase" / "seed"
QUESTIONS_CSV = SEED_DIR / "questions.csv"
OPTIONS_CSV = SEED_DIR / "answer_options.csv"
SEED_SQL = REPO_ROOT / "supabase" / "seed.sql"

QUESTION_COLUMNS = ["id", "area", "text_en", "text_ur", "text_ur_latn", "source", "active"]
OPTION_COLUMNS = ["value", "label_en", "label_ur", "label_ur_latn"]

_ID = re.compile(r"^Q[1-9][0-9]*$")
_URDU_LETTER = re.compile(r"[؀-ۿ]")


class BankError(ValueError):
    """The CSV is wrong. The message names the row so it can be fixed."""


@dataclass(frozen=True)
class Question:
    id: str
    area: str
    text_en: str
    text_ur: str
    text_ur_latn: str
    source: str
    active: bool


@dataclass(frozen=True)
class AnswerOption:
    value: int
    label_en: str
    label_ur: str
    label_ur_latn: str


def _rows(path: Path, columns: list[str]) -> list[dict[str, str]]:
    # utf-8-sig: Excel adds a BOM when the CSV is saved from it.
    with path.open(encoding="utf-8-sig", newline="") as f:
        reader = csv.DictReader(f)
        if reader.fieldnames != columns:
            raise BankError(f"{path.name}: columns must be {columns}, got {reader.fieldnames}")
        rows = list(reader)
    for n, row in enumerate(rows, start=2):  # line 1 is the header
        if None in row or any(v is None for v in row.values()):
            raise BankError(f"{path.name} line {n}: wrong number of fields")
    return rows


def _check_urdu(where: str, text: str) -> None:
    if not _URDU_LETTER.search(text):
        raise BankError(f"{where}: Urdu text has no Urdu letters")


def read_questions(path: Path = QUESTIONS_CSV) -> list[Question]:
    questions: list[Question] = []
    seen: set[str] = set()
    for n, row in enumerate(_rows(path, QUESTION_COLUMNS), start=2):
        where = f"{path.name} line {n}"
        row = {k: v.strip() for k, v in row.items()}
        qid = row["id"]
        if not _ID.match(qid):
            raise BankError(f"{where}: id must look like Q1, Q2 …, got {qid!r}")
        if qid in seen:
            raise BankError(f"{where}: duplicate id {qid}")
        seen.add(qid)
        if row["area"] not in AREAS:
            raise BankError(f"{where}: area must be one of {AREAS}, got {row['area']!r}")
        for col in ("text_en", "text_ur", "text_ur_latn", "source"):
            if not row[col]:
                raise BankError(f"{where}: {col} is empty")
        _check_urdu(where, row["text_ur"])
        if row["active"].lower() not in ("true", "false"):
            raise BankError(f"{where}: active must be true or false")
        questions.append(
            Question(
                id=qid,
                area=row["area"],
                text_en=row["text_en"],
                text_ur=row["text_ur"],
                text_ur_latn=row["text_ur_latn"],
                source=row["source"],
                active=row["active"].lower() == "true",
            )
        )

    active = [q for q in questions if q.active]
    empty = [a for a in AREAS if not any(q.area == a for q in active)]
    if empty:
        raise BankError(f"{path.name}: no active question in area(s) {empty}")
    if len(active) < QUESTIONS_PER_CHECKIN:
        raise BankError(f"{path.name}: need at least {QUESTIONS_PER_CHECKIN} active questions")
    return sorted(questions, key=lambda q: int(q.id[1:]))


def read_options(path: Path = OPTIONS_CSV) -> list[AnswerOption]:
    options: list[AnswerOption] = []
    for n, row in enumerate(_rows(path, OPTION_COLUMNS), start=2):
        where = f"{path.name} line {n}"
        row = {k: v.strip() for k, v in row.items()}
        if any(not v for v in row.values()):
            raise BankError(f"{where}: empty field")
        _check_urdu(where, row["label_ur"])
        options.append(
            AnswerOption(
                value=int(row["value"]),
                label_en=row["label_en"],
                label_ur=row["label_ur"],
                label_ur_latn=row["label_ur_latn"],
            )
        )
    values = sorted(o.value for o in options)
    if values != list(range(ANSWER_MIN, ANSWER_MAX + 1)):
        raise BankError(f"{path.name}: values must be exactly {ANSWER_MIN}–{ANSWER_MAX}")
    return sorted(options, key=lambda o: o.value)


def _lit(value: str | int | bool) -> str:
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, int):
        return str(value)
    return "'" + value.replace("'", "''") + "'"


def build_seed_sql(questions: list[Question], options: list[AnswerOption]) -> str:
    """Idempotent SQL: insert or update every row; questions missing from the
    CSV are set inactive (never deleted — old check-ins point to them).
    A question's version goes up by one whenever its area or any text changes."""
    opt_rows = ",\n".join(
        f"  ({_lit(o.value)}, {_lit(o.label_en)}, {_lit(o.label_ur)}, {_lit(o.label_ur_latn)})"
        for o in options
    )
    q_rows = ",\n".join(
        f"  ({_lit(q.id)}, {_lit(q.area)}, {_lit(q.text_en)}, {_lit(q.text_ur)}, "
        f"{_lit(q.text_ur_latn)}, {_lit(q.source)}, {_lit(q.active)})"
        for q in questions
    )
    ids = ", ".join(_lit(q.id) for q in questions)
    # Every value goes through _lit() (quotes doubled) and comes from our own CSV.
    return f"""\
-- GENERATED by scripts/load_questions.py from supabase/seed/questions.csv and
-- supabase/seed/answer_options.csv. Do NOT edit this file: edit the CSV, then run
--   python scripts/load_questions.py
-- Safe to run more than once.

begin;

insert into app.answer_options (value, label_en, label_ur, label_ur_latn) values
{opt_rows}
on conflict (value) do update set
  label_en      = excluded.label_en,
  label_ur      = excluded.label_ur,
  label_ur_latn = excluded.label_ur_latn;

insert into app.question_bank (id, area, text_en, text_ur, text_ur_latn, source, active) values
{q_rows}
on conflict (id) do update set
  version = app.question_bank.version + case
    when (app.question_bank.area, app.question_bank.text_en, app.question_bank.text_ur,
          app.question_bank.text_ur_latn)
         is distinct from
         (excluded.area, excluded.text_en, excluded.text_ur, excluded.text_ur_latn)
    then 1 else 0 end,
  area         = excluded.area,
  text_en      = excluded.text_en,
  text_ur      = excluded.text_ur,
  text_ur_latn = excluded.text_ur_latn,
  source       = excluded.source,
  active       = excluded.active;

update app.question_bank set active = false
where id not in ({ids}) and active;

commit;
"""  # noqa: S608


def seed_sql_from_csv() -> str:
    return build_seed_sql(read_questions(), read_options())
