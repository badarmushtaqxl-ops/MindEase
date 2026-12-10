from datetime import date, datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, Field

SMALL = "null = fewer than ADMIN_MIN_GROUP_SIZE (3) students (hidden to protect privacy)"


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


class Overview(BaseModel):
    """Dashboard cards. "week" = the last 7 days, "prev_week" = the 7 before."""

    students: int
    students_new_week: int
    students_new_prev_week: int
    active_today: int | None = Field(description=SMALL)
    active_yesterday: int | None = Field(description=SMALL)
    checkins_week: int | None = Field(description=SMALL)
    checkins_prev_week: int | None = Field(description=SMALL)
    content_active: int
    content_new_week: int
    counselors_waiting: int
    appointments_week: int = Field(description="booked in the last 7 days")
    appointments_prev_week: int
    min_group_size: int = Field(description="groups smaller than this are hidden (3; dev demo 1)")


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
    views: int | None = Field(description=SMALL + "; one per student, item and day")
    favourites: int | None = Field(description=SMALL)
    ratings: int | None = Field(description=SMALL)
    avg_before: float | None = Field(description="stress rating 1–10 before; null if few")
    avg_after: float | None = Field(description="stress rating 1–10 after; null if few")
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
    target_name: str | None = Field(
        default=None,
        description="account name (a student's email masked), content title or appointment time",
    )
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


class AdminUser(Account):
    """A row of the Users & roles page (no wellbeing data)."""

    last_sign_in_at: datetime | None = Field(description="null = never logged in")
    email_confirmed: bool
    has_data: bool = Field(description="has check-ins or appointments (role is then fixed)")


class UserPage(BaseModel):
    items: list[AdminUser]
    total: int


class UserEdit(BaseModel):
    full_name: str = Field(max_length=200)
    role: Literal["student", "counselor"]


class AuditItem(BaseModel):
    """One audit line: who, what, when. Never results, answers, diaries,
    chats, notes or IP addresses."""

    id: UUID
    created_at: datetime
    user_name: str | None
    user_email: str | None
    user_role: str | None
    action: str
    target: str | None
    details: dict


class AuditPage(BaseModel):
    items: list[AuditItem]
    total: int


class Sent(BaseModel):
    sent: bool = True
