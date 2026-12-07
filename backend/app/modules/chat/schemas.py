from datetime import datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, Field, field_validator

ChatLanguage = Literal["en", "ur", "ur_latn"]
VoiceLanguage = Literal["auto", "en", "ur", "ur_latn"]


class SessionIn(BaseModel):
    use_result: bool = Field(
        default=False,
        description="consent: the chatbot may see the latest level and top reasons",
    )


class SessionPatch(BaseModel):
    use_result: bool


class MessageIn(BaseModel):
    text: str = Field(min_length=1, max_length=2000)
    language: ChatLanguage = Field(
        default="en",
        description="the app's language; the reply follows the language and script the "
        "message is written in, this is only the fallback",
    )
    source: Literal["text", "voice"] = "text"

    @field_validator("text")
    @classmethod
    def _not_blank(cls, v: str) -> str:
        v = v.strip()
        if not v:
            raise ValueError("empty")
        return v


class ChatTranscript(BaseModel):
    text: str = Field(description="editable: the student corrects it, then sends it")
    language_detected: str | None
    duration_seconds: float
    stt_model: str


class ChatMessage(BaseModel):
    id: UUID
    role: Literal["user", "assistant"]
    content: str
    source: str
    safety_flag: bool
    ai_generated: bool = Field(description="true for every chatbot reply (label it in the app)")
    created_at: datetime


class ChatSession(BaseModel):
    id: UUID
    title: str
    use_result: bool
    created_at: datetime
    updated_at: datetime


class ChatSessionDetail(ChatSession):
    messages: list[ChatMessage]


class SendResult(BaseModel):
    message: ChatMessage
    reply: ChatMessage | None = Field(
        description="null when the safety check fired: the text was NOT sent to the AI"
    )
    show_help: bool = Field(description="show the help message BEFORE anything else")
    suggest_counselor: bool
