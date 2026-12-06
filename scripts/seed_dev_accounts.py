r"""DEV ONLY: adds the dev counselors, the dev admin and made-up demo students
(with check-ins, favourites, ratings, appointments and two reported posts) to
the LOCAL dev database, so every screen has something to show and the admin
counts are not all hidden.

    backend\.venv\Scripts\python scripts\seed_dev_accounts.py

dev_db.ps1 runs it on every start (safe to run again; it only fills what is
missing). Never the real project: it only accepts a localhost database URL.

  counselor.verified@dev.mindease.edu  (verified, free)    password counselor-dev-1
  counselor.pending@dev.mindease.edu   (waiting for admin) password counselor-dev-1
  admin@dev.mindease.edu               (admin web portal)  password admin-dev-1
  student01..18@demo.mindease.edu      (made-up students)  password student-dev-1
"""

import argparse
import asyncio
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "backend"))

from app.modules.dev_auth.service import (  # noqa: E402
    DEMO_LEVELS,
    DEMO_STUDENT_PASSWORD,
    DEV_ADMIN_EMAIL,
    DEV_ADMIN_PASSWORD,
    DEV_COUNSELOR_PASSWORD,
    DEV_COUNSELORS,
    DevAuthStore,
)

DEFAULT_URL = "postgresql+asyncpg://postgres:dev@localhost:54330/postgres"


async def _seed(url: str) -> None:
    store = DevAuthStore(url)
    await store.seed_dev_counselors()
    await store.seed_dev_admin_and_demo()


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--database-url", default=DEFAULT_URL)
    url = ap.parse_args().database_url
    if "@localhost:" not in url and "@127.0.0.1:" not in url:
        print("Refusing: dev accounts go only into a localhost database.")
        return 1
    asyncio.run(_seed(url))
    for c in DEV_COUNSELORS:
        state = "verified" if c.verified else "pending"
        print(f"dev counselor ({state}): {c.email} / {DEV_COUNSELOR_PASSWORD}")
    print(f"dev admin: {DEV_ADMIN_EMAIL} / {DEV_ADMIN_PASSWORD}")
    print(
        f"{len(DEMO_LEVELS)} demo students: student01@demo.mindease.edu .. "
        f"/ {DEMO_STUDENT_PASSWORD}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
