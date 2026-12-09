"""The student's own profile: name, age, department (DECISIONS 2026-12-09).

The rules are those of app/core/credentials.py (the same as the app and the
sign-up trigger). RLS lets a user update only their own row and only these
three columns (migration 0019)."""

from uuid import UUID

from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.credentials import (
    is_valid_age,
    is_valid_department,
    is_valid_name,
    normalize_name,
    profile_problem,
)
from app.core.errors import AppError
from app.modules.profile.schemas import ProfileIn


def _out(row) -> dict:
    d = dict(row)
    d["complete"] = (
        is_valid_name(d["full_name"] or "")
        and d["age"] is not None
        and is_valid_age(d["age"])
        and d["department"] is not None
        and is_valid_department(d["department"])
    )
    return d


async def get(session: AsyncSession, user_id: UUID) -> dict:
    row = (
        (
            await session.execute(
                text("select full_name, email, age, department from app.users where id = :id"),
                {"id": user_id},
            )
        )
        .mappings()
        .first()
    )
    if row is None:
        raise AppError(403, "profile_not_found", "Your profile is not set up yet.")
    return _out(row)


def check(body: ProfileIn) -> tuple[str, int, str]:
    """Never trust the app: the same rules again. Returns the clean values."""
    name = normalize_name(body.full_name)
    department = body.department.strip()
    problem = profile_problem(name, body.age, department)
    if problem:
        raise AppError(422, problem[0], problem[1])
    return name, body.age, department


async def save(session: AsyncSession, user_id: UUID, body: ProfileIn) -> dict:
    name, age, department = check(body)
    before = await get(session, user_id)
    row = (
        (
            await session.execute(
                text(
                    "update app.users set full_name = :n, age = :a, department = :d "
                    "where id = :id returning full_name, email, age, department"
                ),
                {"n": name, "a": age, "d": department, "id": user_id},
            )
        )
        .mappings()
        .first()
    )
    if row is None:
        raise AppError(403, "profile_not_found", "Your profile is not set up yet.")
    changed = [k for k in ("full_name", "age", "department") if before[k] != row[k]]
    if changed:
        # Audit log: WHICH fields changed, never their values.
        await session.execute(
            text("select app.log_my_account_event('profile_updated', cast(:f as text[]))"),
            {"f": changed},
        )
    return _out(row)
