r"""DEV ONLY: adds the two dev counselors to the LOCAL dev database.

    backend\.venv\Scripts\python scripts\seed_dev_accounts.py

dev_db.ps1 runs it on every start (safe to run again). Never the real project:
it only accepts a localhost database URL.

  counselor.verified@dev.mindease.edu  (verified, free)   password counselor-dev-1
  counselor.pending@dev.mindease.edu   (waiting for admin) password counselor-dev-1
"""

import argparse
import asyncio
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "backend"))

from app.modules.dev_auth.service import (  # noqa: E402
    DEV_COUNSELOR_PASSWORD,
    DEV_COUNSELORS,
    DevAuthStore,
)

DEFAULT_URL = "postgresql+asyncpg://postgres:dev@localhost:54330/postgres"


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--database-url", default=DEFAULT_URL)
    url = ap.parse_args().database_url
    if "@localhost:" not in url and "@127.0.0.1:" not in url:
        print("Refusing: dev accounts go only into a localhost database.")
        return 1
    asyncio.run(DevAuthStore(url).seed_dev_counselors())
    for c in DEV_COUNSELORS:
        state = "verified" if c.verified else "pending"
        print(f"dev counselor ({state}): {c.email} / {DEV_COUNSELOR_PASSWORD}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
