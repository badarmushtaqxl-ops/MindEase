"""Turn a Postgres error into the right API answer. RLS refusals, the
appointment guard trigger and unique keys raise inside the database; the
route then answers 403 / 409 instead of 500. The whole request transaction is
rolled back either way (one transaction per request)."""

from sqlalchemy.exc import DBAPIError

UNIQUE_VIOLATION = "23505"
INSUFFICIENT_PRIVILEGE = "42501"  # RLS "new row violates…" and our guard trigger
CHECK_VIOLATION = "23514"
FOREIGN_KEY_VIOLATION = "23503"
NO_DATA_FOUND = "P0002"
INVALID_PARAMETER = "22023"


def sqlstate(exc: DBAPIError) -> str | None:
    orig = getattr(exc, "orig", None)
    for obj in (orig, getattr(orig, "__cause__", None)):
        code = getattr(obj, "sqlstate", None) or getattr(obj, "pgcode", None)
        if code:
            return str(code)
    return None
