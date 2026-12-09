"""Every role's own account: name (view / edit) and the logout events for the
audit log (migration 0021). Email and role are never changed here."""

from uuid import UUID

from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.credentials import is_valid_name, normalize_name
from app.core.errors import AppError


async def get(session: AsyncSession, user_id: UUID) -> dict:
    row = (
        (
            await session.execute(
                text("select full_name, email, role from app.users where id = :id"),
                {"id": user_id},
            )
        )
        .mappings()
        .first()
    )
    if row is None:
        raise AppError(403, "profile_not_found", "Your profile is not set up yet.")
    return dict(row)


async def rename(session: AsyncSession, user_id: UUID, full_name: str) -> dict:
    name = normalize_name(full_name)
    if not is_valid_name(name):
        raise AppError(422, "invalid_name", "Please enter your name using letters only.")
    before = await get(session, user_id)
    if before["full_name"] == name:
        return before
    await session.execute(
        text("update app.users set full_name = :n where id = :id"), {"n": name, "id": user_id}
    )
    await log_event(session, "profile_updated", ["full_name"])
    return {**before, "full_name": name}


async def log_event(session: AsyncSession, action: str, fields: list[str] | None = None) -> None:
    await session.execute(
        text("select app.log_my_account_event(:a, cast(:f as text[]))"),
        {"a": action, "f": fields},
    )
