"""Stress level from a 0–100 score by the fixed SRDS rules (FR3.5). AI and ML
never set the level (CLAUDE.md rule 5) — only this function does. Pure."""

from typing import Literal

from app.scoring.constants import LEVEL_HIGH_FROM, LEVEL_MODERATE_FROM

Level = Literal["low", "moderate", "high"]


def level_for(score: float) -> Level:
    if not 0 <= score <= 100:
        raise ValueError(f"score must be 0–100, got {score}")
    if score >= LEVEL_HIGH_FROM:
        return "high"
    if score >= LEVEL_MODERATE_FROM:
        return "moderate"
    return "low"
