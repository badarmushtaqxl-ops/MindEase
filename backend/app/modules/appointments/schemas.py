from datetime import datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, Field

SessionType = Literal["video", "voice", "chat", "in_person"]
Status = Literal["pending", "confirmed", "rejected", "cancelled", "completed"]


class CounselorCard(BaseModel):
    user_id: UUID
    name: str
    title: str
    specialization: str
    bio: str
    fee_pkr: int = Field(description="0 = free")
    session_types: list[SessionType]
    languages: list[str]


class CounselorProfileIn(BaseModel):
    title: str = Field(default="", max_length=120)
    specialization: str = Field(default="", max_length=200)
    bio: str = Field(default="", max_length=1000)
    fee_pkr: int = Field(default=0, ge=0, le=100000)
    session_types: list[SessionType] = Field(default=["video", "chat"], min_length=1)
    languages: list[Literal["en", "ur", "ur_latn"]] = Field(default=["en", "ur"], min_length=1)


class CounselorProfile(CounselorProfileIn):
    user_id: UUID
    verified: bool


class BookIn(BaseModel):
    counselor_id: UUID
    starts_at: datetime = Field(description="with a time zone; on a 15-minute step")
    session_type: SessionType
    note: str | None = Field(default=None, max_length=500)


class Appointment(BaseModel):
    id: UUID
    student_id: UUID
    counselor_id: UUID
    student_name: str | None = Field(description="shown to the counselor of this booking")
    counselor_name: str | None
    starts_at: datetime
    duration_min: int
    session_type: SessionType
    fee_pkr: int
    payment_status: str
    status: Status
    student_note: str | None
    meeting_link: str | None
    created_at: datetime


class AcceptIn(BaseModel):
    meeting_link: str | None = Field(default=None, pattern=r"^https://", max_length=300)


class ConsentIn(BaseModel):
    active: bool


class Consent(BaseModel):
    counselor_id: UUID
    counselor_name: str | None
    active: bool
    granted_at: datetime
    withdrawn_at: datetime | None


class SharedStudent(BaseModel):
    student_id: UUID
    name: str
    sharing_since: datetime


class NoteIn(BaseModel):
    student_id: UUID
    appointment_id: UUID | None = None
    body: str = Field(min_length=1, max_length=5000)


class NoteEdit(BaseModel):
    body: str = Field(min_length=1, max_length=5000)


class Note(BaseModel):
    id: UUID
    student_id: UUID
    appointment_id: UUID | None
    body: str
    created_at: datetime
    updated_at: datetime


class Notification(BaseModel):
    id: UUID
    kind: str
    data: dict
    is_read: bool
    created_at: datetime
