"""The CSV is the source of truth for the 60 questions. These checks keep it in
line with MASTER-PLAN Appendix A and keep supabase/seed.sql generated from it."""

import re

import pytest

from app.modules.questionnaire.bank import (
    REPO_ROOT,
    SEED_SQL,
    AnswerOption,
    BankError,
    Question,
    build_seed_sql,
    read_options,
    read_questions,
    seed_sql_from_csv,
)

APPENDIX_RANGES = {"A": (1, 10), "B": (11, 22), "C": (23, 30), "D": (31, 40),
                   "E": (41, 49), "F": (50, 60)}  # fmt: skip


def _appendix_a() -> dict[str, str]:
    plan = (REPO_ROOT / "docs" / "MASTER-PLAN.md").read_text(encoding="utf-8")
    appendix = plan.split("## Appendix A", 1)[1]
    return dict(re.findall(r"^\| (Q\d+) \| (.+?) \|$", appendix, flags=re.M))


def test_sixty_questions_q1_to_q60_all_active():
    qs = read_questions()
    assert [q.id for q in qs] == [f"Q{i}" for i in range(1, 61)]
    assert all(q.active for q in qs)


def test_areas_match_appendix_a():
    for q in read_questions():
        lo, hi = APPENDIX_RANGES[q.area]
        assert lo <= int(q.id[1:]) <= hi, f"{q.id} is in area {q.area}"


def test_english_text_is_exactly_appendix_a():
    appendix = _appendix_a()
    assert len(appendix) == 60
    for q in read_questions():
        assert q.text_en == appendix[q.id], q.id


def test_translations_are_present_and_marked_draft():
    for q in read_questions():
        assert re.search(r"[؀-ۿ]", q.text_ur), q.id
        assert re.fullmatch(r"[A-Za-z0-9 ,.'?\-]+", q.text_ur_latn), q.id
        assert q.source == "draft translation"


def test_answer_options_1_to_5_in_three_languages():
    opts = read_options()
    assert [(o.value, o.label_en) for o in opts] == [
        (1, "Never"), (2, "Rarely"), (3, "Sometimes"), (4, "Often"), (5, "Very Often"),
    ]  # fmt: skip
    assert all(o.label_ur and o.label_ur_latn for o in opts)


def test_seed_sql_is_generated_from_the_csv():
    assert SEED_SQL.read_text(encoding="utf-8") == seed_sql_from_csv(), (
        "supabase/seed.sql is out of date: run  python scripts/load_questions.py"
    )


def test_seed_sql_escapes_quotes():
    q = Question("Q1", "A", "other people's", "اردو", "log", "x", True)
    o = AnswerOption(1, "Never", "کبھی نہیں", "Kabhi nahin")
    assert "'other people''s'" in build_seed_sql([q], [o])


@pytest.mark.parametrize(
    "line, message",
    [
        ('"Q1","G","t","اردو","r","s","true"', "area"),
        ('"X1","A","t","اردو","r","s","true"', "id"),
        ('"Q1","A","","اردو","r","s","true"', "text_en"),
        ('"Q1","A","t","urdu in latin","r","s","true"', "Urdu"),
        ('"Q1","A","t","اردو","r","s","yes"', "active"),
    ],
)
def test_bad_rows_are_refused_with_the_line(tmp_path, line, message):
    path = tmp_path / "questions.csv"
    header = '"id","area","text_en","text_ur","text_ur_latn","source","active"'
    path.write_text(header + "\n" + line + "\n", encoding="utf-8")
    with pytest.raises(BankError, match=message):
        read_questions(path)
