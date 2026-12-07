from typing import Literal
from uuid import UUID

from pydantic import BaseModel, Field, field_validator

ContentType = Literal["exercise", "article", "story", "music", "video", "recitation"]
LevelName = Literal["low", "moderate", "high"]


class ContentItem(BaseModel):
    id: UUID
    slug: str
    type: ContentType
    title: dict[str, str] = Field(description='{"en", "ur", "ur_latn"} (en always present)')
    description: dict[str, str]
    body: dict[str, str]
    url: str | None
    app_route: str | None = Field(description="an in-app screen, e.g. breathing-478")
    duration_minutes: int
    tags: list[str]
    target_levels: list[LevelName]
    topics: list[str]
    is_active: bool
    has_thumbnail: bool = False
    is_favourite: bool = False
    avg_improvement: float | None = Field(
        default=None, description="average before − after rating; null below 5 ratings"
    )


class Suggestion(BaseModel):
    item: ContentItem
    reason: Literal["level", "topic", "general"]
    topic: str | None = None


class Suggestions(BaseModel):
    level: LevelName | None = Field(description="latest combined result level, if any")
    topics: list[str] = Field(description="topics of the last 7 days of diary")
    items: list[Suggestion]


class RatingIn(BaseModel):
    before: int = Field(ge=1, le=10, description="how stressed before (1 calm … 10 very)")
    after: int = Field(ge=1, le=10)


class RatingOut(BaseModel):
    id: UUID
    before: int
    after: int
    improvement: int


class Thumbnail(BaseModel):
    content_id: UUID
    mime: Literal["image/png", "image/jpeg", "image/webp"]
    size: int


class ContentWrite(BaseModel):
    """Admin: add / edit an item (M10)."""

    slug: str = Field(pattern=r"^[a-z0-9-]{3,60}$")
    type: ContentType
    title: dict[str, str]
    description: dict[str, str] = {}
    body: dict[str, str] = {}
    url: str | None = Field(default=None, pattern=r"^https://")
    app_route: str | None = Field(default=None, pattern=r"^[a-z0-9-]{3,60}$")
    duration_minutes: int = Field(default=5, ge=1, le=180)
    tags: list[str] = []
    target_levels: list[LevelName] = []
    topics: list[str] = []
    is_active: bool = True

    @field_validator("title", "description", "body")
    @classmethod
    def _langs(cls, v: dict[str, str]) -> dict[str, str]:
        bad = set(v) - {"en", "ur", "ur_latn"}
        if bad:
            raise ValueError(f"unknown languages {sorted(bad)}")
        if any(len(t) > 5000 for t in v.values()):
            raise ValueError("text too long")
        return {k: t.strip() for k, t in v.items() if t.strip()}

    @field_validator("title")
    @classmethod
    def _title_en(cls, v: dict[str, str]) -> dict[str, str]:
        if not v.get("en"):
            raise ValueError("an English title is needed")
        return v
