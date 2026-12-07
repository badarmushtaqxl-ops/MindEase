"""Combined score S and level (Module 3 scoring, MASTER-PLAN §11.4). Pure.

    S = w'Q·Q + w'D·D + w'H·H,   w' = base weights re-balanced over the parts
    that exist (Q always; D and H may be skipped — FR3.4). Level by fixed rules
    (FR3.5, app/scoring/levels.py). AI / ML never set the level (rule 5).

Contract (docs/TWO-DAY-PLAN.md):
    combine(69.75…) -> {"final_score", "level", "weights_used": {"q", "d", "h"}}
"""

from app.scoring.constants import BASE_WEIGHTS
from app.scoring.levels import level_for


def _check(name: str, v: float | None) -> None:
    if v is not None and not 0 <= v <= 100:
        raise ValueError(f"{name} must be 0–100, got {v}")


def weights_for(d_present: bool, h_present: bool) -> dict[str, float]:
    present = {"q"} | ({"d"} if d_present else set()) | ({"h"} if h_present else set())
    total = sum(w for k, w in BASE_WEIGHTS.items() if k in present)
    return {k: (w / total if k in present else 0.0) for k, w in BASE_WEIGHTS.items()}


def combine(q: float, d: float | None, h: float | None) -> dict:
    _check("Q", q)
    _check("D", d)
    _check("H", h)
    w = weights_for(d is not None, h is not None)
    s = w["q"] * q + w["d"] * (d or 0.0) + w["h"] * (h or 0.0)
    final = round(s, 2)
    return {
        "final_score": final,
        "final_score_exact": s,
        "level": level_for(final),
        "weights_used": w,
    }
