"""Load the 60-question bank and the answer options from the CSV files.

The CSV (supabase/seed/questions.csv) is the only file to edit. Run from the
repo root with the backend's virtual environment:

    backend\\.venv\\Scripts\\python scripts\\load_questions.py
        check the CSV and write supabase/seed.sql
    backend\\.venv\\Scripts\\python scripts\\load_questions.py --check
        fail if supabase/seed.sql is out of date
    backend\\.venv\\Scripts\\python scripts\\load_questions.py --apply
        also upsert into the database

--apply needs a connection that may WRITE app.question_bank (the postgres
user, not mindease_api): --database-url or SEED_DATABASE_URL in .env.
"""

import argparse
import asyncio
import os
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "backend"))

from app.modules.questionnaire.bank import (  # noqa: E402
    SEED_SQL,
    BankError,
    read_options,
    read_questions,
    seed_sql_from_csv,
)


def _seed_url_from_env_file() -> str:
    for env in (ROOT / ".env", ROOT / "backend" / ".env"):
        if env.exists():
            for line in env.read_text(encoding="utf-8").splitlines():
                if line.startswith("SEED_DATABASE_URL="):
                    return line.split("=", 1)[1].strip()
    return ""


async def _apply(url: str, sql: str) -> None:
    import asyncpg

    url = url.replace("postgresql+asyncpg://", "postgresql://")
    conn = await asyncpg.connect(url, statement_cache_size=0)
    try:
        await conn.execute(sql)
        n = await conn.fetchval("select count(*) from app.question_bank where active")
        print(f"Applied: {n} active questions in app.question_bank.")
    finally:
        await conn.close()


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("--check", action="store_true", help="only check seed.sql is current")
    parser.add_argument("--apply", action="store_true", help="also upsert into the database")
    parser.add_argument("--database-url", default="", help="default: SEED_DATABASE_URL")
    args = parser.parse_args()

    try:
        questions, options = read_questions(), read_options()
        sql = seed_sql_from_csv()
    except BankError as exc:
        print(f"CSV error: {exc}", file=sys.stderr)
        return 1

    by_area: dict[str, int] = {}
    for q in questions:
        if q.active:
            by_area[q.area] = by_area.get(q.area, 0) + 1
    print(f"CSV OK: {len(questions)} questions {by_area}, {len(options)} answer options.")

    current = SEED_SQL.read_text(encoding="utf-8") if SEED_SQL.exists() else ""
    if args.check:
        if current != sql:
            print("supabase/seed.sql is out of date: run load_questions.py", file=sys.stderr)
            return 1
        print("supabase/seed.sql is up to date.")
        return 0

    if current != sql:
        SEED_SQL.write_text(sql, encoding="utf-8", newline="\n")
        print(f"Wrote {SEED_SQL.relative_to(ROOT)}.")
    else:
        print("supabase/seed.sql already up to date.")

    if args.apply:
        url = args.database_url or os.environ.get("SEED_DATABASE_URL") or _seed_url_from_env_file()
        if not url:
            print("--apply needs --database-url or SEED_DATABASE_URL", file=sys.stderr)
            return 1
        asyncio.run(_apply(url, sql))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
