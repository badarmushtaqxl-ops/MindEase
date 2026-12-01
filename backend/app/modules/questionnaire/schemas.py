from datetime import date
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, Field

from app.scoring.constants import ANSWER_MAX, ANSWER_MIN, WRITTEN_ANSWER_MAX_CHARS

Language = Literal["en", "ur", "ur_latn"]


class Texts(BaseModel):
    en: str
    ur: str
    ur_latn: str


class CheckinQuestion(BaseModel):
    position: int
    question_id: str
    area: str
    text: Texts


class AnswerOptionOut(BaseModel):
    value: int
    label: Texts


class CheckinToday(BaseModel):
    assessment_id: UUID
    checkin_date: date
    status: Literal["draft"]
    language: Language
    questions: list[CheckinQuestion]
    answer_options: list[AnswerOptionOut]
    answers: dict[str, int] = Field(description="question id → option already chosen (resume)")
    written: dict[str, str] = Field(
        default_factory=dict, description="question id → the student's own words (resume)"
    )


class AnswerIn(BaseModel):
    option: int = Field(ge=ANSWER_MIN, le=ANSWER_MAX, description="the CONFIRMED option")
    shown_language: Language | None = Field(
        default=None, description="language the question was shown in; default: check-in language"
    )
    written_text: str | None = Field(
        default=None,
        max_length=WRITTEN_ANSWER_MAX_CHARS,
        description="the student's own words, if they wrote instead of tapping",
    )


class SuggestIn(BaseModel):
    text: str = Field(min_length=1, max_length=WRITTEN_ANSWER_MAX_CHARS)


class SuggestOut(BaseModel):
    safety_flag: bool = Field(description="true → show the help message FIRST")
    suggested_option: int | None = Field(
        description="1–5, or null when the model is unavailable → ask the student to pick"
    )
    model_version: str | None
    limit_reached: bool = Field(
        default=False, description="20 suggestions used in this check-in → pick an option"
    )


class AnswerSaved(BaseModel):
    assessment_id: UUID
    question_id: str
    option: int
    answered: int
    total: int


class SubmitIn(BaseModel):
    self_rating: int | None = Field(
        default=None, ge=0, le=10, description="optional 'how stressed do you feel' slider"
    )


class QuestionnaireResult(BaseModel):
    q_score: float
    raw: int
    area_scores: dict[str, float]
    n_by_area: dict[str, int]


Level = Literal["low", "moderate", "high"]


class SubmitOut(QuestionnaireResult):
    assessment_id: UUID
    status: Literal["submitted"]
    level: Level = Field(description="level from Q alone (placeholder until M3 combines)")


class TodayStatus(BaseModel):
    checkin_date: date
    status: Literal["not_started", "draft", "submitted"]
    assessment_id: UUID | None
    answered: int
    total: int


class QuestionnaireView(QuestionnaireResult):
    assessment_id: UUID
    level: Level = Field(description="level from Q alone (placeholder until M3 combines)")
