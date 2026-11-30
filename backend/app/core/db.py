"""Database sessions (MASTER-PLAN §8.5).

user_session(): one transaction per request, run as the Postgres role
`authenticated` with the student's JWT claims set, so RLS is the second wall.
SET LOCAL ends with the transaction, so it never leaks into the next request.
"""

import json
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager
from functools import lru_cache

from sqlalchemy import text
from sqlalchemy.ext.asyncio import (
    AsyncEngine,
    AsyncSession,
    async_sessionmaker,
    create_async_engine,
)
from sqlalchemy.pool import NullPool

from app.core.auth import Claims
from app.core.config import get_settings


@lru_cache
def get_engine() -> AsyncEngine:
    settings = get_settings()
    if not settings.database_url:
        raise RuntimeError("DATABASE_URL is not set in .env")
    extra = {}
    if settings.app_env == "test":
        # Tests run each case on its own event loop; pooled connections would
        # belong to an old loop.
        extra["poolclass"] = NullPool
    return create_async_engine(
        settings.database_url,
        pool_pre_ping=True,
        # Needed when connecting through Supabase's pooler (pgbouncer, port 6543).
        connect_args={"statement_cache_size": 0, "prepared_statement_cache_size": 0},
        **extra,
    )


@lru_cache
def _sessionmaker() -> async_sessionmaker[AsyncSession]:
    return async_sessionmaker(get_engine(), expire_on_commit=False)


@asynccontextmanager
async def user_session(claims: Claims) -> AsyncIterator[AsyncSession]:
    """Transaction for a logged-in user. Commits on success, rolls back on error."""
    async with _sessionmaker()() as session, session.begin():
        await session.execute(text("set local role authenticated"))
        await session.execute(
            text("select set_config('request.jwt.claims', :c, true)"),
            {"c": json.dumps({"sub": str(claims.sub), "role": "authenticated"})},
        )
        yield session


@asynccontextmanager
async def system_session() -> AsyncIterator[AsyncSession]:
    """Only for webhooks and background jobs — never for user routes."""
    async with _sessionmaker()() as session, session.begin():
        await session.execute(text("set local role mindease_system"))
        yield session
