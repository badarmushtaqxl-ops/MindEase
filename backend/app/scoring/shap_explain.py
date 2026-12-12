"""Explainable result (Module 5, MASTER-PLAN §12.1–12.3). Pure: no database,
no network (CLAUDE.md rule 18). Same inputs → same values and same words.

The combined score is a weighted sum,  S = w'Q·Q + w'D·D + w'H·H  (weights
already re-balanced by M3 for the parts that exist). For a weighted sum SHAP
is EXACT — no sampling:

    φ_area(c)  = w'Q × (n_c / N) × (area_c − ref)     for the 6 questionnaire areas
    φ_diary    = w'D × (D − ref)
    φ_habit(j) = w'H × (1 / k)   × (habit_j − ref)    for each habit present
    Σ φ        = S − S_ref,   S_ref = Σ w' × ref

Contract (docs/TWO-DAY-PLAN.md):
    explain(q_part, d, h_parts, weights_used, reference=50) ->
      {"pieces": [{"key", "label", "phi"}, ...], "headline": "...",
       "reasons": [{"text", "action"}, ...], ...}
"headline", "label", "text" and "action" are English; the same fields with
"_i18n" hold {"en", "ur", "ur_latn"}.
"""

from collections.abc import Mapping

from app.scoring import explain_texts as T
from app.scoring.constants import AREAS
from app.scoring.levels import level_for

HABITS = ("sleep", "screen", "steps")
MAX_REASONS = 3
SUM_TOLERANCE = 1e-9


def _i18n(table: Mapping[str, str], **kw) -> dict[str, str]:
    return {
        lang: table[lang].format(
            **{k: (v[lang] if isinstance(v, dict) else v) for k, v in kw.items()}
        )
        for lang in T.LANGS
    }


def _cap(phrases: dict[str, str], langs: tuple[str, ...] = ("en",)) -> dict[str, str]:
    """Capital first letter for the languages where the phrase starts a sentence."""
    return {k: (v[:1].upper() + v[1:]) if k in langs else v for k, v in phrases.items()}


def _ref(reference: float | Mapping[str, float], key: str) -> float:
    if isinstance(reference, Mapping):
        return float(reference.get(key, reference.get("default", 50.0)))
    return float(reference)


def shap_pieces(
    q_part: Mapping,
    d: float | None,
    h_parts: Mapping[str, float] | None,
    weights_used: Mapping[str, float],
    reference: float | Mapping[str, float] = 50.0,
) -> tuple[list[dict], float, float]:
    """(pieces with exact φ, S, S_ref). Pieces of missing parts are left out."""
    wq = float(weights_used.get("q", 0.0))
    wd = float(weights_used.get("d", 0.0)) if d is not None else 0.0
    habits = {k: float(v) for k, v in (h_parts or {}).items() if k in HABITS and v is not None}
    wh = float(weights_used.get("h", 0.0)) if habits else 0.0

    q = float(q_part["q_score"])
    n_by_area = {a: int(n) for a, n in q_part["n_by_area"].items() if int(n) > 0}
    n_total = sum(n_by_area.values())
    area_scores = {a: float(q_part["area_scores"][a]) for a in n_by_area}
    # Area scores are saved rounded to 2 decimals; shift them by the tiny
    # rounding gap so the area pieces add up EXACTLY to the Q piece.
    gap = q - sum(n / n_total * area_scores[a] for a, n in n_by_area.items())

    pieces: list[dict] = []
    for a in AREAS:
        if a in n_by_area:
            phi = (
                wq
                * (n_by_area[a] / n_total)
                * (area_scores[a] + gap - _ref(reference, f"area_{a}"))
            )
            pieces.append(
                {
                    "key": f"area_{a}",
                    "value": area_scores[a],
                    "phi": phi,
                    "weight": wq * n_by_area[a] / n_total,
                }
            )
    if wd:
        pieces.append(
            {
                "key": "diary",
                "value": float(d),
                "phi": wd * (float(d) - _ref(reference, "diary")),
                "weight": wd,
            }
        )
    if wh:
        k = len(habits)
        for j in HABITS:
            if j in habits:
                pieces.append(
                    {
                        "key": j,
                        "value": habits[j],
                        "phi": wh / k * (habits[j] - _ref(reference, j)),
                        "weight": wh / k,
                    }
                )

    h = sum(habits.values()) / len(habits) if habits else 0.0
    s = wq * q + wd * (float(d) if wd else 0.0) + wh * h
    s_ref = sum(p["weight"] * _ref(reference, p["key"]) for p in pieces)
    return pieces, s, s_ref


def _diary_topics(topics: list[str]) -> dict[str, str]:
    names = [t for t in topics if t in T.TOPIC][:2]
    if not names:
        return dict(T.NO_TOPICS)
    return {
        lang: T.TOPICS_WRAP[lang].format(t=T.AND[lang].join(T.TOPIC[n][lang] for n in names))
        for lang in T.LANGS
    }


def explain(
    q_part: Mapping,
    d: float | None,
    h_parts: Mapping[str, float] | None,
    weights_used: Mapping[str, float],
    reference: float | Mapping[str, float] = 50.0,
    *,
    diary_topics: list[str] | None = None,
    reference_kind: str = "middle",
) -> dict:
    pieces, s, s_ref = shap_pieces(q_part, d, h_parts, weights_used, reference)
    total = sum(p["phi"] for p in pieces)
    if abs(total - (s - s_ref)) > SUM_TOLERANCE:  # SHAP efficiency: must hold exactly
        raise ArithmeticError(f"SHAP pieces add up to {total}, expected {s - s_ref}")

    final = round(s, 2)
    level = level_for(final)
    lvl = T.LEVEL[level]
    ranked = sorted(pieces, key=lambda p: p["phi"], reverse=True)
    up = [p for p in ranked if p["phi"] > 0]
    down = sorted((p for p in ranked if p["phi"] < 0), key=lambda p: p["phi"])

    # Headline (§12.3): what added the most; for Low, what helped the most.
    if level == "low" and down:
        headline = _i18n(T.HEADLINE_LOW_HELPED, level=lvl, a=_cap(T.SHORT[down[0]["key"]]))
    elif len(up) >= 2:
        headline = _i18n(
            T.HEADLINE_TOP2, level=lvl, a=_cap(T.SHORT[up[0]["key"]]), b=T.SHORT[up[1]["key"]]
        )
    elif up:
        headline = _i18n(T.HEADLINE_TOP1, level=lvl, a=_cap(T.SHORT[up[0]["key"]]))
    else:
        headline = _i18n(T.HEADLINE_PLAIN, level=lvl)

    reasons = []
    for p in up[:MAX_REASONS]:
        sentence, action = T.REASON[p["key"]]
        extra = {"topics": _diary_topics(diary_topics or [])} if p["key"] == "diary" else {}
        text = _i18n(sentence, **extra)
        reasons.append(
            {
                "key": p["key"],
                "text": text["en"],
                "action": T.REASON[p["key"]][1]["en"],
                "text_i18n": text,
                "action_i18n": dict(action),
            }
        )
    helped = (
        _i18n(T.HELPED, a=_cap(T.SHORT[down[0]["key"]], ("en", "ur_latn")))
        if down and level != "low"
        else None
    )

    diary = next((p for p in pieces if p["key"] == "diary"), None)
    diary_line = None
    if diary is not None:
        # calm diary (D below the reference) → lowered; stressed → raised;
        # within 2 points either way → "an ordinary day" (changed it very little)
        table = (
            T.DIARY_NEUTRAL
            if abs(diary["phi"]) < 2.0
            else (T.DIARY_LOWERED if diary["phi"] < 0 else T.DIARY_RAISED)
        )
        diary_line = dict(table)

    return {
        "final_score": final,
        "final_score_exact": s,  # Σ phi_exact = final_score_exact − reference, exactly
        "level": level,
        "reference": s_ref,
        "reference_kind": reference_kind,
        "reference_note_i18n": _i18n(T.REFERENCE_NOTE[reference_kind], ref=round(s_ref, 2)),
        "sum_phi": round(total, 4),
        "pieces": [
            {
                "key": p["key"],
                "label": T.LABEL[p["key"]]["en"],
                "label_i18n": dict(T.LABEL[p["key"]]),
                "phi": round(p["phi"], 2),
                "phi_exact": p["phi"],
                "value": round(p["value"], 2),
                "weight": round(p["weight"], 4),
            }
            for p in ranked
        ],
        "headline": headline["en"],
        "headline_i18n": headline,
        "reasons": reasons,
        "helped": helped["en"] if helped else None,
        "helped_i18n": helped,
        "not_diagnosis_i18n": dict(T.NOT_DIAGNOSIS),
        "diary_effect_i18n": diary_line,
    }


def diary_words_summary(word_shap: Mapping | None, max_words: int = 5) -> dict:
    """ "Why this diary score?" — the words saved with the diary entry (already
    free of safety words), at most max_words, biggest effect first."""
    up = list((word_shap or {}).get("up", []))
    down = list((word_shap or {}).get("down", []))
    picked = sorted(
        [{"word": w["word"], "effect": "raised", "value": w["value"]} for w in up]
        + [{"word": w["word"], "effect": "lowered", "value": w["value"]} for w in down],
        key=lambda w: -abs(w["value"]),
    )[:max_words]

    def line(table, effect):
        words = [w["word"] for w in picked if w["effect"] == effect][:3]
        if not words:
            return None
        quoted = {
            lang: "، ".join(f"“{w}”" for w in words)
            if lang == "ur"
            else ", ".join(f"'{w}'" for w in words)
            for lang in T.LANGS
        }
        return _i18n(table, w=quoted)

    return {
        "words": picked,
        "raised_line_i18n": line(T.DIARY_WORDS_UP, "raised"),
        "lowered_line_i18n": line(T.DIARY_WORDS_DOWN, "lowered"),
    }
