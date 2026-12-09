r"""Remove MADE-UP accounts from the REAL Supabase project (only real data stays).

    backend\.venv\Scripts\python scripts\cleanup_made_up.py                 # show only
    backend\.venv\Scripts\python scripts\cleanup_made_up.py --yes           # delete
    backend\.venv\Scripts\python scripts\cleanup_made_up.py --also a@b.com --yes

What it deletes:
  * the 50 demo students (demoNN@demo.mindease.edu, flag mindease_demo)
  * the test students student1..5@mindease-test.com
  * every extra address given with --also (a real account the owner chose)

The test admin and the test counselors are NEVER touched here.
Deleting the auth.users row removes the app.users row and every row that
belongs to it (foreign keys cascade), all in ONE transaction.

Without --yes nothing is written: it prints the real student accounts (so the
owner can choose) and, per table, how many rows would go and how many stay.
Reads SEED_DATABASE_URL from backend/.env.supabase. Prints no password or key.
"""

import argparse
import asyncio
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

from seed_supabase_demo import DEMO_DOMAIN, DEMO_FLAG, _connect  # noqa: E402

TEST_STUDENTS = [f"student{i}@mindease-test.com" for i in range(1, 6)]
MADE_UP_DOMAINS = (DEMO_DOMAIN, "mindease-test.com")

# Tables (and the column naming the owner) whose rows go with a student.
OWNED = (
    ("assessments", "student_id"),
    ("assessment_questions", "student_id"),
    ("assessment_answers", "student_id"),
    ("analysis_results", "student_id"),
    ("result_explanations", "student_id"),
    ("journal_entries", "student_id"),
    ("habit_logs", "student_id"),
    ("content_views", "student_id"),
    ("content_favourites", "student_id"),
    ("activity_ratings", "student_id"),
    ("appointments", "student_id"),
    ("consents", "student_id"),
    ("chat_sessions", "student_id"),
)

_TARGETS = """
    select a.id from auth.users a
    where (a.email like '%@' || $1 and a.raw_app_meta_data ->> $2 = 'true')
       or a.email = any($3::text[])
"""


def targets_args(also: list[str]) -> tuple:
    return (DEMO_DOMAIN, DEMO_FLAG, TEST_STUDENTS + [e.strip().lower() for e in also])


async def show_real_students(conn) -> None:
    rows = await conn.fetch(
        """
        select u.email, u.full_name, u.created_at, a.last_sign_in_at,
               (select count(*) from app.assessments s
                 where s.student_id = u.id and s.status = 'submitted') as checkins,
               (select count(distinct s.checkin_date) from app.assessments s
                 where s.student_id = u.id and s.status = 'submitted') as days
        from app.users u join auth.users a on a.id = u.id
        where u.role = 'student'
          and split_part(u.email, '@', 2) <> all($1::text[])
        order by u.created_at
        """,
        list(MADE_UP_DOMAINS),
    )
    print(f"REAL student accounts ({len(rows)}):")
    print(f"  {'email':<34} {'name':<22} {'created':<17} {'last login':<17} check-ins")
    for r in rows:
        last = r["last_sign_in_at"].strftime("%Y-%m-%d %H:%M") if r["last_sign_in_at"] else "Never"
        print(
            f"  {r['email']:<34} {(r['full_name'] or '')[:22]:<22} "
            f"{r['created_at']:%Y-%m-%d %H:%M} {last:<17} {r['checkins']} ({r['days']} days)"
        )


async def counts(conn, also: list[str]) -> list[tuple[str, int, int]]:
    args = targets_args(also)
    out = []
    # Table and column names below are constants from this file (no input).
    sel = f"select count(*) filter (where x.{{col}} in ({_TARGETS})), count(*) from {{table}} x"  # noqa: S608
    tables = [("auth.users", "id"), ("app.users", "id")]
    tables += [(f"app.{t}", c) for t, c in OWNED]
    for table, col in tables:
        gone, total = await conn.fetchrow(sel.format(col=col, table=table), *args)
        out.append((table, gone, total - gone))
    return out


def print_counts(rows: list[tuple[str, int, int]], title: str) -> None:
    print(title)
    print(f"  {'table':<26} {'deleted':>8} {'left':>8}")
    for t, gone, left in rows:
        print(f"  {t:<26} {gone:>8} {left:>8}")


async def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--also", action="append", default=[], help="a real account to remove too")
    ap.add_argument("--yes", action="store_true", help="really delete")
    args = ap.parse_args()
    for e in args.also:
        if e.strip().lower().startswith(("admin@", "counselor")):
            sys.exit(f"refused: {e} (admin and counselor accounts are not removed here)")

    conn = await _connect()
    try:
        tr = conn.transaction(readonly=not args.yes)
        await tr.start()
        try:
            if not args.yes:
                await show_real_students(conn)
                print()
            rows = await counts(conn, args.also)
            if not args.yes:
                print_counts(rows, "WOULD DELETE (nothing written; add --yes):")
                await tr.rollback()
                return 0
            ids = await conn.fetch(_TARGETS, *targets_args(args.also))
            roles = await conn.fetch(
                "select distinct role from app.users where id = any($1::uuid[])",
                [r["id"] for r in ids],
            )
            if any(r["role"] != "student" for r in roles):
                raise SystemExit("refused: the set holds a non-student account")
            await conn.execute(
                "delete from auth.users where id = any($1::uuid[])", [r["id"] for r in ids]
            )
            await tr.commit()
        except BaseException:
            if not tr._done:  # noqa: SLF001
                await tr.rollback()
            raise
        print_counts(rows, f"DELETED {len(ids)} accounts:")
        after = await counts(conn, args.also)
        if any(g for _, g, _ in after):
            raise SystemExit("check FAILED: some made-up rows are still there")
        print("check: no made-up student rows left")
    finally:
        await conn.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(asyncio.run(main()))
