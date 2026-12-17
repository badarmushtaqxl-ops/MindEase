"""DEV ONLY tools for testing on the emulator before Supabase is ready.

Mounted only when dev_tools_enabled() is true: APP_ENV=dev AND a
DEV_ADMIN_DATABASE_URL on localhost (the throwaway dev database from
scripts/dev_db.ps1). It never exists on Supabase or in production, and the
normal schema has no delete rights for students — this uses its own local
admin connection.
"""

from datetime import date
from urllib.parse import urlparse

from fastapi import APIRouter, Depends
from sqlalchemy import text
from sqlalchemy.ext.asyncio import create_async_engine
from sqlalchemy.pool import NullPool

from app.core.config import Settings, get_settings
from app.core.deps import CurrentUser, require_role
from app.modules.questionnaire.service import local_today

student = require_role("student")


def dev_tools_enabled(settings: Settings) -> bool:
    if settings.app_env != "dev" or not settings.dev_admin_database_url:
        return False
    host = urlparse(settings.dev_admin_database_url.replace("+asyncpg", "")).hostname
    return host in ("localhost", "127.0.0.1", "host.docker.internal")


router = APIRouter(prefix="/api/v1/dev", tags=["dev"], dependencies=[Depends(student)])


async def _delete_checkin(url: str, student_id, day: date) -> dict:
    engine = create_async_engine(url, poolclass=NullPool)
    params = {"sid": student_id, "d": day}
    try:
        async with engine.begin() as conn:
            checkins = await conn.execute(
                text("delete from app.assessments where student_id = :sid and checkin_date = :d"),
                params,
            )
            await conn.execute(
                text(
                    "delete from app.result_explanations "
                    "where student_id = :sid and checkin_date = :d"
                ),
                params,
            )
            diaries = await conn.execute(
                text(
                    "delete from app.journal_entries where student_id = :sid and checkin_date = :d"
                ),
                params,
            )
            return {"deleted": checkins.rowcount, "diary_deleted": diaries.rowcount}
    finally:
        await engine.dispose()


@router.post("/reset-today")
async def reset_today(user: CurrentUser = Depends(student)) -> dict:
    """Delete the CALLER's check-in and diary for today (answers go with it)."""
    return await _delete_checkin(get_settings().dev_admin_database_url, user.id, local_today())
