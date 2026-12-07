"""Written questionnaire answers (M1, MASTER-PLAN §9.3 "second use").
Pure. Only a SUGGESTION: the student confirms or changes it, and only the
confirmed option is scored (CLAUDE.md rule 5)."""

from bisect import bisect_right

from app.scoring.constants import ANSWER_MIN, SUGGEST_OPTION_BANDS


def suggested_option(p: float) -> int:
    """p (0–1) → option 1–5 by the bands in constants.py."""
    if not 0.0 <= p <= 1.0:
        raise ValueError(f"p must be 0–1, got {p}")
    return ANSWER_MIN + bisect_right(SUGGEST_OPTION_BANDS, p)
