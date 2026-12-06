from datetime import date

from pydantic import BaseModel, Field, model_validator

from app.scoring import constants as C


class HabitsIn(BaseModel):
    """A skipped habit is null (never 0). At least one habit is needed;
    to skip all habits, simply do not call this route."""

    sleep_hours: float | None = Field(default=None, ge=0, le=C.SLEEP_HOURS_MAX)
    screen_hours: float | None = Field(default=None, ge=0, le=C.SCREEN_HOURS_MAX)
    steps: int | None = Field(default=None, ge=0, le=C.STEPS_MAX)
    source: str = Field(default="manual", pattern="^(manual|device)$")

    @model_validator(mode="after")
    def _one_at_least(self):
        if self.sleep_hours is None and self.screen_hours is None and self.steps is None:
            raise ValueError("enter at least one habit")
        return self


class HabitDay(BaseModel):
    log_date: date
    sleep_hours: float | None
    screen_hours: float | None
    steps: int | None
    source: str
    parts: dict[str, float] = Field(description="sub-scores 0–100 of the habits entered")
    h_score: float | None = Field(description="average of the parts; null if none")
