from datetime import date, datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, Field, field_validator

DiaryLanguage = Literal["en", "ur", "ur_latn"]
VoiceLanguage = Literal["auto", "en", "ur", "ur_latn"]


class DiaryIn(BaseModel):
    text: str = Field(min_length=1, max_length=5000)
    language: DiaryLanguage | None = Field(
        default=None, description="language chip in the app; guessed if missing"
    )
    source: Literal["text", "voice"] = Field(
        default="text", description="voice = the text came from a voice note (then edited)"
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
    d_note: Literal["too_short"] | None = Field(
        default=None,
        description="too_short → the text was too short or unclear to use; D is left out "
        "and the weights are re-balanced over Q and H",
    )
    mood: Literal["calm", "ordinary", "stressed"] | None = Field(
        default=None,
        description="calm → green chip, ordinary → grey chip, stressed → topic chips; "
        "null when too short or the model was unavailable",
    )
    safety_flag: bool = Field(description="true → the app shows the help message FIRST")
    created_at: datetime
    updated_at: datetime


class Transcript(BaseModel):
    text: str = Field(description="editable: the student corrects it, then saves the diary")
    language_detected: str | None
    duration_seconds: float
    stt_model: str


class DiaryDay(BaseModel):
    checkin_date: date
    entry: DiaryEntry | None
