from datetime import date, datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, Field

SMALL = "null = fewer than 5 (hidden to protect privacy)"


class Counts(BaseModel):
    students: int
    counselors: int
    counselors_verified: int
    counselors_waiting: int
    admins: int
    suspended: int
    open_reports: int
    upcoming_appointments: int
    content_active: int


class LevelTotals(BaseModel):
    days: int
    low: int | None = Field(description=SMALL)
    moderate: int | None = Field(description=SMALL)
    high: int | None = Field(description=SMALL)
    students: int | None = Field(description=SMALL)


class ActiveStudents(BaseModel):
    days: int
    students: int | None = Field(description=SMALL)


class DayCount(BaseModel):
    day: date
    students: int | None = Field(description=SMALL)


class ContentStat(BaseModel):
    content_id: UUID
    slug: str
    favourites: int | None = Field(description=SMALL)
    ratings: int | None = Field(description=SMALL)
    avg_improvement: float | None


class Account(BaseModel):
    """Name, email, role, status, joined — never results, diaries, chats or notes."""

    id: UUID
    full_name: str
    email: str | None
    role: Literal["student", "counselor", "admin"]
    status: str
    created_at: datetime
    counselor_verified: bool | None = Field(description="counselors only")


class ActivityItem(BaseModel):
    id: UUID
    actor_role: str
    actor_name: str | None = Field(description="admins and counselors only; students stay unnamed")
    action: str
    category: str
    target_kind: str | None
    target_id: UUID | None
    created_at: datetime


class AppointmentCounts(BaseModel):
    """How many bookings are in each state (no names, no notes)."""

    pending: int
    confirmed: int
    completed: int
    rejected: int
    cancelled: int
    upcoming: int = Field(description="pending or confirmed, still in the future")
    unpaid: int = Field(description="paid sessions still waiting for payment")


class AdminAppointment(BaseModel):
    """The appointments panel (§17.1): no student name, no notes, no results."""

    id: UUID
    starts_at: datetime
    counselor_name: str | None
    session_type: str
    status: str
