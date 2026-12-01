from datetime import datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, Field, field_validator

Status = Literal["published", "held", "under_review", "removed"]
Reason = Literal["unkind", "harmful", "spam", "private_info", "other"]


def _strip(v: str) -> str:
    v = v.strip()
    if not v:
        raise ValueError("empty")
    return v


class PostIn(BaseModel):
    text: str = Field(min_length=1, max_length=2000)

    @field_validator("text")
    @classmethod
    def _not_blank(cls, v: str) -> str:
        return _strip(v)


class ReplyIn(BaseModel):
    text: str = Field(min_length=1, max_length=1000)

    @field_validator("text")
    @classmethod
    def _not_blank(cls, v: str) -> str:
        return _strip(v)


class ReportIn(BaseModel):
    reason: Reason


# NOTE: no author_id, no real name, no reporter ids in ANY response model.


class Post(BaseModel):
    id: UUID
    alias: str = Field(description="the writer's anonymous name, never the real name")
    text: str
    status: Status
    created_at: datetime
    mine: bool
    support_count: int
    i_support: bool
    reply_count: int


class Reply(BaseModel):
    id: UUID
    post_id: UUID
    alias: str
    text: str
    status: Status
    is_counselor: bool = Field(description="show the Counselor label")
    created_at: datetime
    mine: bool


class PostDetail(Post):
    replies: list[Reply]


class PostWrite(BaseModel):
    post: Post
    show_help: bool = Field(
        description="the safety check fired: show the help message first; the post is held"
    )


class ReplyWrite(BaseModel):
    reply: Reply
    show_help: bool


class Support(BaseModel):
    support_count: int
    i_support: bool


class Me(BaseModel):
    alias: str


# --- admin (M10 moderation screen, Umayya) ---------------------------------------


class ReportedItem(BaseModel):
    kind: Literal["post", "reply"]
    id: UUID
    post_id: UUID = Field(description="the post itself, or the post a reply belongs to")
    alias: str
    text: str
    status: Status
    report_count: int
    reasons: dict[str, int]
    first_reported_at: datetime
    last_reported_at: datetime


class ModerationResult(BaseModel):
    kind: Literal["post", "reply"]
    id: UUID
    status: Status
