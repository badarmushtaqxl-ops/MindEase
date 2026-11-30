from datetime import date, datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, Field, field_validator

DiaryLanguage = Literal["en", "ur", "ur_latn"]


class DiaryIn(BaseModel):
    text: str = Field(min_length=1, max_length=5000)
    language: DiaryLanguage | None = Field(
        default=None, description="language chip in the app; guessed if missing"
    )

    @field_validator("text")
    @classmethod
    def not_blank(cls, v: str) -> str:
        v = v.strip()
        if not v:
            raise ValueError("empty")
        return v


class DiaryEntry(BaseModel):
    id: UUID
    checkin_date: date
    text: str
    language: str | None
    topics: list[str]
    d_score: float | None = Field(
        description="D = 100 × p(stress); null if the model was unavailable"
    )
    model_version: str | None
    safety_flag: bool = Field(description="true → the app shows the help message FIRST")
    created_at: datetime
    updated_at: datetime


class DiaryDay(BaseModel):
    checkin_date: date
    entry: DiaryEntry | None
