"""Checks the Supabase access token (MASTER-PLAN §8.3).

- If SUPABASE_JWT_SECRET is set: legacy HS256 project.
- Otherwise: JWT signing keys (ES256 / RS256) fetched from the project's JWKS URL.
Any problem → InvalidToken, which the dependency turns into 401.
"""

from dataclasses import dataclass
from functools import lru_cache
from uuid import UUID

import jwt

from app.core.config import get_settings

AUDIENCE = "authenticated"


class InvalidToken(Exception):
    """The token is missing, expired, badly signed or has the wrong audience."""


@dataclass(frozen=True)
class Claims:
    sub: UUID
    email: str | None = None
    # Supabase puts the login session's id in every access token. The backend
    # checks it still exists (sign out everywhere / disabled → refused at once).
    session_id: UUID | None = None


@lru_cache
def _jwks_client(url: str) -> jwt.PyJWKClient:
    return jwt.PyJWKClient(url, cache_keys=True, lifespan=3600)


def verify(token: str) -> Claims:
    settings = get_settings()
    try:
        if settings.supabase_jwt_secret:
            payload = jwt.decode(
                token,
                settings.supabase_jwt_secret,
                algorithms=["HS256"],
                audience=AUDIENCE,
            )
        else:
            if not settings.supabase_url:
                raise InvalidToken("SUPABASE_URL is not configured")
            key = _jwks_client(settings.jwks_url).get_signing_key_from_jwt(token).key
            payload = jwt.decode(
                token,
                key,
                algorithms=["ES256", "RS256"],
                audience=AUDIENCE,
                issuer=settings.jwt_issuer,
            )
        sid = payload.get("session_id")
        return Claims(
            sub=UUID(payload["sub"]),
            email=payload.get("email"),
            session_id=UUID(sid) if sid else None,
        )
    except InvalidToken:
        raise
    except (jwt.PyJWTError, KeyError, ValueError) as exc:
        raise InvalidToken(type(exc).__name__) from exc
