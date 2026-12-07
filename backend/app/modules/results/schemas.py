from datetime import date, datetime
from uuid import UUID

from pydantic import BaseModel, Field

from app.scoring.levels import Level


class CombinedResult(BaseModel):
    result_id: UUID
    assessment_id: UUID
    checkin_date: date
    q_score: float
    d_score: float | None = Field(description="null when the diary was skipped or not scored")
    h_score: float | None = Field(description="null when every habit was skipped")
    habit_parts: dict[str, float]
    weights_used: dict[str, float]
    final_score: float
    level: Level
    scoring_version: str
    created_at: datetime


class TrendPoint(BaseModel):
    checkin_date: date
    result_id: UUID
    final_score: float
    level: Level


class Trends(BaseModel):
    days: int
    points: list[TrendPoint] = Field(description="one per day: the day's check-in (latest attempt)")
    average: float | None
