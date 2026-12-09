from typing import Literal

from pydantic import BaseModel, Field


class Account(BaseModel):
    full_name: str
    email: str | None
    role: str


class AccountIn(BaseModel):
    """Only the name (same rules as sign-up). Email and role are not changed here."""

    full_name: str = Field(max_length=200)


class EventIn(BaseModel):
    """What the app reports just before it signs out (audit log)."""

    action: Literal["logout", "logout_everywhere"]
