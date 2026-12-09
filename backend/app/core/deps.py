"""FastAPI dependencies (MASTER-PLAN §8.4).

Attach them at ROUTER level so every new route is protected by default:

    router = APIRouter(prefix="/api/v1/checkins",
                       dependencies=[Depends(require_role("student"))])
"""

from collections.abc import AsyncIterator
from dataclasses import dataclass
from uuid import UUID

from fastapi import Depends
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.auth import Claims, InvalidToken, verify
from app.core.db import user_session
from app.core.errors import AppError

ROLES = ("student", "counselor", "admin")

_bearer = HTTPBearer(auto_error=False)


@dataclass(frozen=True)
class CurrentUser:
    id: UUID
    role: str
    status: str
    preferred_language: str
    full_name: str = ""


def _unauthorized(code: str, message: str) -> AppError:
    return AppError(401, code, message, headers={"WWW-Authenticate": "Bearer"})


async def get_claims(
    cred: HTTPAuthorizationCredentials | None = Depends(_bearer),
) -> Claims:
    if cred is None or cred.scheme.lower() != "bearer":
        raise _unauthorized("not_logged_in", "Please log in.")
    try:
        return verify(cred.credentials)
    except InvalidToken:
        raise _unauthorized(
            "invalid_token", "Your session has expired. Please log in again."
        ) from None


async def db_session(claims: Claims = Depends(get_claims)) -> AsyncIterator[AsyncSession]:
    """One RLS-scoped transaction per request (shared by all deps of that request)."""
    async with user_session(claims) as session:
        yield session


async def load_user(session: AsyncSession, user_id: UUID) -> CurrentUser | None:
    row = (
        (
            await session.execute(
                text(
                    "select id, role, status, preferred_language, full_name "
                    "from app.users where id = :id"
                ),
                {"id": user_id},
            )
        )
        .mappings()
        .first()
    )
    return CurrentUser(**row) if row else None


async def current_user(
    claims: Claims = Depends(get_claims),
    session: AsyncSession = Depends(db_session),
) -> CurrentUser:
    user = await load_user(session, claims.sub)
    if user is None:
        raise AppError(403, "profile_not_found", "Your profile is not set up yet.")
    if user.status != "active":
        raise AppError(403, "account_suspended", "This account is suspended.")
    if claims.session_id is not None and not await session_alive(session, claims.session_id):
        # Signed out everywhere, disabled, or the session was ended in Supabase.
        raise _unauthorized("session_ended", "You were signed out. Please log in again.")
    return user


async def session_alive(session: AsyncSession, session_id: UUID) -> bool:
    """Does the token's Supabase session still exist? (migration 0021)"""
    return bool(
        (await session.execute(text("select app.session_alive(:s)"), {"s": session_id})).scalar()
    )


def require_role(*roles: str):
    unknown = set(roles) - set(ROLES)
    if unknown:
        raise ValueError(f"unknown role(s): {unknown}")

    async def _check(user: CurrentUser = Depends(current_user)) -> CurrentUser:
        if user.role not in roles:
            raise AppError(403, "wrong_role", "This part of MindEase is not for your role.")
        return user

    return _check


async def verified_counselor(
    user: CurrentUser = Depends(require_role("counselor")),
    session: AsyncSession = Depends(db_session),
) -> CurrentUser:
    """A counselor must be VERIFIED by the admin before using the portal (rule 11)."""
    ok = (await session.execute(text("select app.is_verified_counselor()"))).scalar()
    if not ok:
        raise AppError(403, "counselor_not_verified", "Your counselor account is not verified yet.")
    return user
