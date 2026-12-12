r"""Sample students for the REAL Supabase project, so the admin dashboard shows
real-looking numbers with the privacy limit of 3.

    backend\.venv\Scripts\python scripts\seed_sample_students.py                 # the plan only
    backend\.venv\Scripts\python scripts\seed_sample_students.py --yes           # add them
    backend\.venv\Scripts\python scripts\seed_sample_students.py --remove --yes  # delete them all

Six students (Tayyab Ahmed, Umer Farooq, Hamza Ali, Saran Khan, Ali Raza,
Fatima Noor), plus-addresses
of the project Gmail, confirmed, ages 20–24, different departments. They can
sign in with ONE shared password asked with a hidden prompt (never printed
or saved). Marked in the database: auth.users.raw_app_meta_data
.mindease_sample = true (and in the sign-up metadata).

Over the last 14 days (Karachi days), scored by the real rules
(questionnaire_score → combine → explain; diary D from our text model,
topics from the keyword lists): check-ins on most days, some "take it
again", short diaries in English / Roman Urdu, habits, content views,
favourites and before / after ratings, breathing ratings; 4 appointments
with counselor1 / counselor2 (completed, confirmed, pending, cancelled) with
consent where they met; audit log lines for sign-up, email confirmed and
logins on the right days.

Safe to run again: existing sample accounts are reused, rows already there
are skipped. Real accounts are never touched.

All or nothing (one transaction). Prints no password or diary text.
"""
# ruff: noqa: S311  (made-up sample data, not security)

import argparse
import asyncio
import getpass
import json
import random
import re
import sys
import uuid
from dataclasses import dataclass, field
from datetime import UTC, date, datetime, timedelta
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "backend"))
sys.path.insert(0, str(ROOT / "scripts"))

from app.ai import safety, topics  # noqa: E402
from app.ml import text_guard, text_model  # noqa: E402
from app.scoring.combine import combine  # noqa: E402
from app.scoring.constants import (  # noqa: E402
    AREAS,
    QUESTIONNAIRE_SCORING_VERSION,
    RESULT_SCORING_VERSION,
    SHAP_REFERENCE,
)
from app.scoring.habits import h_score, habit_parts  # noqa: E402
from app.scoring.pss10 import questionnaire_score  # noqa: E402
from app.scoring.shap_explain import diary_words_summary, explain  # noqa: E402

FLAG = "mindease_sample"
DAYS = 14
GMAIL = "mindease.cuiwah"
COUNSELORS = ("counselor1@mindease-test.com", "counselor2@mindease-test.com")
MEETING_LINK = "https://meet.jit.si/mindease-session"


@dataclass(frozen=True)
class Student:
    key: str
    name: str
    age: int
    dept: str
    joined: int  # days ago
    # wanted final score for the 14 days, oldest → newest (straight line)
    start: float
    end: float
    skip: float  # chance to skip a day
    roman: bool  # writes the diary in Roman Urdu


STUDENTS = (
    Student("tayyab", "Tayyab Ahmed", 22, "cs", 16, 58, 76, 0.15, False),  # exams coming: high
    Student("umer", "Umer Farooq", 21, "se", 15, 50, 52, 0.2, True),  # steady moderate
    Student("hamza", "Hamza Ali", 23, "ece", 15, 62, 44, 0.25, False),  # calming: moderate
    Student("saran", "Saran Khan", 20, "ms", 14, 40, 72, 0.2, True),  # rising: high
    Student("ali", "Ali Raza", 24, "me", 15, 64, 78, 0.15, True),  # assignments piling: high
    Student("fatima", "Fatima Noor", 21, "math", 14, 46, 50, 0.15, False),  # steady moderate
)

DIARY_EN = {
    "high": (
        "Final exams start next week and I have three assignments due. I slept only "
        "four hours and felt tense in class all day.",
        "The project deadline moved closer and my group did not reply. I could not "
        "focus and kept worrying about my grades.",
        "Too much pressure today. Quiz in the morning, lab report at night, no time to "
        "eat properly.",
    ),
    "moderate": (
        "Classes were long today but the lecture was fine. A bit worried about the "
        "midterm, I studied for two hours in the evening.",
        "Busy day with assignments. I went for a short walk with a friend and felt a "
        "little better.",
    ),
    "low": (
        "A calm day. I finished my reading early, played football in the evening and slept well.",
        "Good day with friends, the presentation went well and I felt relaxed.",
    ),
}
DIARY_ROMAN = {
    "high": (
        "Kal exam hai aur tayari bilkul nahi hui, raat ko neend bhi nahi aayi. Bohat tension hai.",
        "Assignment ki deadline aaj thi, saara din pressure mein guzra aur sar dard bhi raha.",
    ),
    "moderate": (
        "Aaj classes lambi thi, thori thakan hai. Quiz ki tayari kar raha hoon, umeed "
        "hai theek ho jaye ga.",
        "Din theek tha lekin assignment abhi baqi hai. Shaam ko thori walk ki.",
    ),
    "low": (
        "Aaj din acha guzra, doston ke sath chai pi aur raat ko achi neend aayi.",
        "Sukoon ka din tha, kaam waqt par khatam ho gaya.",
    ),
}
# (slug, ratings (before, after) by sample students 0..3, favourites by index)
CONTENT_USE = (
    ("breathing-478", ((8, 5), (7, 4), (6, 4), (8, 5)), (0, 1, 3)),
    ("recitation-ar-rahman", ((7, 4), (6, 3), (8, 5)), (1, 2, 3)),
    ("nature-sounds-20", ((6, 4), (7, 5), (6, 5)), (0, 2)),
    ("sleep-wind-down", ((7, 5), (8, 6), (6, 5), (7, 5)), (0, 3)),
    ("pomodoro-study", ((6, 5),), (0,)),
)
BREATHING = ((0, 8, 5), (1, 6, 4), (3, 7, 5))
# (student index, counselor index, hours from now, status, type, consent)
APPOINTMENTS = (
    (0, 0, -72, "completed", "video", True),
    (3, 1, 30, "confirmed", "chat", True),
    (2, 0, 54, "pending", "voice", False),
    (1, 1, -28, "cancelled", "video", False),
)


def email_of(s: Student) -> str:
    return f"{GMAIL}+{s.key}@gmail.com"


@dataclass
class Attempt:
    who: str  # email
    day: date
    attempt: int
    answers: dict[str, int]
    shown: str
    q_part: dict
    habits: dict | None
    parts: dict
    h: float | None
    diary: dict | None  # text, language, d, prob, version, topics, word_shap
    weights: dict
    final: float
    level: str
    explanation: dict = field(repr=False, default_factory=dict)


def _level_word(score: float) -> str:
    return "high" if score >= 67.5 else "moderate" if score >= 35 else "low"


def _habits(stress: float, rng: random.Random) -> dict:
    s = stress / 100
    return {
        "sleep_hours": round(min(9.5, max(4.0, 8.4 - 3.2 * s + rng.uniform(-0.5, 0.5))), 1),
        "screen_hours": None
        if rng.random() < 0.2
        else round(min(12.0, max(2.0, 3 + 6 * s + rng.uniform(-1, 1))), 1),
        "steps": None
        if rng.random() < 0.3
        else int(min(12000, max(1500, 9000 - 6000 * s + rng.uniform(-1000, 1000)))),
    }


def _pick_questions(bank: dict[str, str], rng: random.Random) -> list[str]:
    """One per area + 4 more, shuffled (like the real picker)."""
    by_area: dict[str, list[str]] = {}
    for qid, area in bank.items():
        by_area.setdefault(area, []).append(qid)
    picked = [rng.choice(by_area[a]) for a in AREAS]
    rest = [q for q in bank if q not in picked]
    picked += rng.sample(rest, 4)
    rng.shuffle(picked)
    return picked


def _answers(qids: list[str], want_q: float, rng: random.Random) -> dict[str, int]:
    """Answers 1–5 whose item average is close to want_q (0–100)."""
    avg = min(4.0, max(0.0, want_q / 25))
    out = {}
    for q in qids:
        v = avg + rng.uniform(-1.1, 1.1)
        out[q] = int(min(5, max(1, round(v) + 1)))
    return out


async def _diary(text: str, language: str) -> dict:
    # the same rules as the diary API (text_guard: too short / mood bands)
    read = text_guard.apply(await text_model.diary_score(text), text)
    scored = read if read and read["usable"] else None
    plain = scored is not None and read["guard"] is None
    words = await text_model.diary_words(text) if plain else []
    danger = safety.matched_terms(text)
    safe = [(w, v) for w, v in words if not safety.is_safety_word(w, danger)]
    mood = read["mood"] if read else text_guard.read(0.5, text)[1]
    return {
        "text": text,
        "language": language,
        "d": read["d"] if read else None,
        "prob": read["p"] if read else None,
        "version": read["version"] if read else None,
        "topics": topics.topics_for_mood(text, mood),
        "flag": safety.check(text).flag,
        "word_shap": {
            "up": [{"word": w, "value": round(v, 4)} for w, v in safe if v > 0][:5],
            "down": [{"word": w, "value": round(v, 4)} for w, v in safe if v < 0][:3],
        }
        if plain
        else None,
    }


def _attempt(who, day, n, bank, want, rng, diary) -> Attempt:
    qids = _pick_questions(bank, rng)
    habits = _habits(want, rng)
    parts = habit_parts(habits["sleep_hours"], habits["screen_hours"], habits["steps"])
    h = h_score(parts)
    h_exact = sum(parts.values()) / len(parts) if parts else None
    d = diary["d"] if diary else None
    # Q so that the real combine lands near the wanted score.
    w = {"q": 0.5, "d": 0.3 if d is not None else 0, "h": 0.2 if h_exact is not None else 0}
    rest = w["d"] * (d or 0) + w["h"] * (h_exact or 0)
    want_q = (want * sum(w.values()) - rest) / 0.5
    answers = _answers(qids, want_q, rng)
    q_part = questionnaire_score(answers, {q: bank[q] for q in qids})
    res = combine(float(q_part["q_score"]), d, h_exact)
    expl = explain(
        q_part,
        d,
        parts or None,
        res["weights_used"],
        SHAP_REFERENCE,
        diary_topics=(diary or {}).get("topics"),
    )
    return Attempt(
        who=who,
        day=day,
        attempt=n,
        answers=answers,
        shown="ur_latn" if diary and diary["language"] == "ur_latn" else "en",
        q_part=q_part,
        habits=habits,
        parts=parts,
        h=h,
        diary=diary,
        weights=res["weights_used"],
        final=res["final_score"],
        level=res["level"],
        explanation=expl,
    )


async def plan(today: date, bank: dict[str, str]) -> list[Attempt]:
    """Every attempt, oldest first per student. Same `today` → same plan."""
    rng = random.Random(1210)
    out: list[Attempt] = []
    for s in STUDENTS:
        for back in range(DAYS - 1, -1, -1):
            if back > 0 and rng.random() < s.skip:
                continue
            t = (DAYS - 1 - back) / (DAYS - 1)
            want = s.start + (s.end - s.start) * t + rng.uniform(-4, 4)
            diary = None
            if rng.random() < 0.65:
                pool = (DIARY_ROMAN if s.roman else DIARY_EN)[_level_word(want)]
                diary = await _diary(rng.choice(pool), "ur_latn" if s.roman else "en")
            day = today - timedelta(days=back)
            out.append(_attempt(email_of(s), day, 1, bank, want, rng, diary))
            if rng.random() < 0.15:  # "Take it again" the same day
                out.append(_attempt(email_of(s), day, 2, bank, want - 6, rng, diary))
    return out


# --------------------------------------------------------------------------- database


async def _connect(db_url: str | None = None):
    import asyncpg
    from create_test_accounts import _pg_params, _settings

    return await asyncpg.connect(**_pg_params(db_url or _settings()[2]), statement_cache_size=0)


def _at(day: date, hour: int) -> datetime:
    """A Karachi clock time on that day, in UTC (Karachi = UTC+5)."""
    return datetime.combine(day, datetime.min.time(), UTC) + timedelta(hours=hour - 5)


async def _event(conn, uid: uuid.UUID, action: str, when: datetime) -> None:
    """One audit line (skipped if the same line is already there)."""
    await conn.execute(
        "insert into app.account_events (user_id, actor_id, actor_role, action, created_at) "
        "select $1, $1, 'student', $2, $3 where not exists (select 1 from "
        "app.account_events where user_id = $1 and action = $2 and created_at = $3)",
        uid,
        action,
        when,
    )


async def _make_students(conn, password: str, today: date) -> dict[str, uuid.UUID]:
    """Make the sample accounts, or reuse them when they are already there."""
    ids = {}
    for s in STUDENTS:
        email = email_of(s)
        row = await conn.fetchrow(
            f"select id, raw_app_meta_data ->> '{FLAG}' as flag from auth.users "  # noqa: S608
            "where email = $1",
            email,
        )
        created = _at(today - timedelta(days=s.joined), 19)
        if row is not None:
            if row["flag"] != "true":
                raise SystemExit(f"{email} exists but is not a sample account: not touched")
            ids[email] = row["id"]
            continue
        uid = uuid.uuid4()
        await conn.execute(
            "insert into auth.users (instance_id, id, aud, role, email, encrypted_password, "
            "email_confirmed_at, last_sign_in_at, raw_app_meta_data, raw_user_meta_data, "
            "created_at, updated_at, confirmation_token, recovery_token, "
            "email_change_token_new, email_change) values "
            "('00000000-0000-0000-0000-000000000000', $1, 'authenticated', 'authenticated', "
            "$2, extensions.crypt($3, extensions.gen_salt('bf')), $4, $5, $6::jsonb, "
            "$7::jsonb, $4, $4, '', '', '', '')",
            uid,
            email,
            password,
            created,
            _at(today, 18),
            json.dumps({"provider": "email", "providers": ["email"], FLAG: True}),
            json.dumps(
                {
                    "full_name": s.name,
                    "account_type": "student",
                    "age": s.age,
                    "department": s.dept,
                    FLAG: True,
                }
            ),
        )
        await conn.execute(
            "insert into auth.identities (provider_id, user_id, identity_data, provider, "
            "last_sign_in_at, created_at, updated_at) values ($1, $2, $3::jsonb, 'email', "
            "$4, $5, $5)",
            str(uid),
            uid,
            json.dumps({"sub": str(uid), "email": email, "email_verified": True}),
            _at(today, 18),
            created,
        )
        if not await conn.fetchval("select 1 from app.users where id = $1", uid):
            raise SystemExit("the sign-up trigger did not make the app.users row")
        await conn.execute("update app.users set created_at = $2 where id = $1", uid, created)
        # The audit log at the right times (the triggers wrote "now").
        await conn.execute("delete from app.account_events where user_id = $1", uid)
        await _event(conn, uid, "sign_up", created)
        await _event(conn, uid, "email_confirmed", created + timedelta(minutes=3))
        await _event(conn, uid, "login", created + timedelta(minutes=4))
        ids[email] = uid
    return ids


async def _save_attempts(
    conn, ids: dict[str, uuid.UUID], attempts: list[Attempt], bank: dict[str, str]
) -> int:
    added = 0
    for a in attempts:
        uid = ids[a.who]
        at = _at(a.day, 17 + a.attempt)
        if await conn.fetchval(
            "select 1 from app.assessments where student_id = $1 and checkin_date = $2 "
            "and attempt = $3",
            uid,
            a.day,
            a.attempt,
        ):
            continue  # already there from an earlier run
        added += 1
        await _event(conn, uid, "login", at - timedelta(minutes=20))
        dg = a.diary
        if dg:
            await conn.execute(
                "insert into app.journal_entries (student_id, checkin_date, source, text, "
                "language, topics, d_score, stress_prob, model_version, word_shap, "
                "safety_flag, created_at, updated_at) values ($1, $2, 'text', $3, $4, "
                "$5::jsonb, $6, $7, $8, $9::jsonb, $10, $11, $11) "
                "on conflict (student_id, checkin_date) do nothing",
                uid,
                a.day,
                dg["text"],
                dg["language"],
                json.dumps(dg["topics"]),
                dg["d"],
                dg["prob"],
                dg["version"],
                json.dumps(dg["word_shap"]),
                dg["flag"],
                at - timedelta(minutes=5),
            )
        inputs = {k: v for k, v in (a.habits or {}).items() if v is not None}
        if inputs:
            await conn.execute(
                "insert into app.habit_logs (student_id, log_date, sleep_hours, screen_hours, "
                "steps, created_at, updated_at) values ($1, $2, $3, $4, $5, $6, $6) "
                "on conflict (student_id, log_date) do nothing",
                uid,
                a.day,
                a.habits["sleep_hours"],
                a.habits["screen_hours"],
                a.habits["steps"],
                at - timedelta(minutes=2),
            )
        aid = uuid.uuid4()
        await conn.execute(
            "insert into app.assessments (id, student_id, checkin_date, attempt, language, raw, "
            "q_score, area_scores, status, submitted_at, scoring_version, created_at) values "
            "($1, $2, $3, $4, $5, $6, $7, $8::jsonb, 'submitted', $9, $10, $9)",
            aid,
            uid,
            a.day,
            a.attempt,
            a.shown,
            a.q_part["raw"],
            a.q_part["q_score"],
            json.dumps(a.q_part["area_scores"]),
            at,
            QUESTIONNAIRE_SCORING_VERSION,
        )
        for pos, (qid, value) in enumerate(a.answers.items(), start=1):
            await conn.execute(
                "insert into app.assessment_questions (assessment_id, student_id, position, "
                "question_id, area, created_at) values ($1, $2, $3, $4, $5, $6)",
                aid,
                uid,
                pos,
                qid,
                bank[qid],
                at,
            )
            await conn.execute(
                "insert into app.assessment_answers (assessment_id, student_id, question_id, "
                "shown_language, answer_type, confirmed_option, created_at, updated_at) "
                "values ($1, $2, $3, $4, 'option', $5, $6, $6)",
                aid,
                uid,
                qid,
                a.shown,
                value,
                at,
            )
        rid = await conn.fetchval(
            "insert into app.analysis_results (student_id, assessment_id, checkin_date, "
            "q_score, d_score, h_score, habit_parts, habit_inputs, weights_used, final_score, "
            "level, scoring_version, created_at) values ($1, $2, $3, $4, $5, $6, $7::jsonb, "
            "$8::jsonb, $9::jsonb, $10, $11, $12, $13) returning id",
            uid,
            aid,
            a.day,
            a.q_part["q_score"],
            dg["d"] if dg else None,
            a.h,
            json.dumps(a.parts),
            json.dumps(inputs),
            json.dumps(a.weights),
            a.final,
            a.level,
            RESULT_SCORING_VERSION,
            at,
        )
        await conn.execute(
            "insert into app.result_explanations (result_id, student_id, assessment_id, "
            "checkin_date, explanation, diary_words, scoring_version, created_at) values "
            "($1, $2, $3, $4, $5::jsonb, $6::jsonb, $7, $8)",
            rid,
            uid,
            aid,
            a.day,
            json.dumps(a.explanation, ensure_ascii=False),
            json.dumps(diary_words_summary((dg or {}).get("word_shap")), ensure_ascii=False),
            f"explain-v1+{QUESTIONNAIRE_SCORING_VERSION}",
            at,
        )
    return added


async def _content_and_care(conn, ids: list[uuid.UUID], today: date) -> None:
    for slug, ratings, favs in CONTENT_USE:
        cid = await conn.fetchval("select id from app.content_items where slug = $1", slug)
        if cid is None:
            print(f"  (content {slug} not found — skipped)")
            continue
        for i, uid in enumerate(ids):
            for back in range(i % 3, DAYS, 3 + i):
                await conn.execute(
                    "insert into app.content_views (content_id, student_id, viewed_on) "
                    "values ($1, $2, $3) on conflict do nothing",
                    cid,
                    uid,
                    today - timedelta(days=back),
                )
        for i in favs:
            await conn.execute(
                "insert into app.content_favourites (student_id, content_id, created_at) "
                "values ($1, $2, $3) on conflict do nothing",
                ids[i],
                cid,
                _at(today - timedelta(days=2 + i), 20),
            )
        for i, (before, after) in enumerate(ratings):
            await conn.execute(
                "insert into app.activity_ratings (student_id, kind, content_id, before_rating, "
                "after_rating, created_at) select $1, 'content', $2, $3, $4, $5 where not "
                "exists (select 1 from app.activity_ratings where student_id = $1 and "
                "content_id = $2)",
                ids[i],
                cid,
                before,
                after,
                _at(today - timedelta(days=1 + i), 21),
            )
    for i, before, after in BREATHING:
        await conn.execute(
            "insert into app.activity_ratings (student_id, kind, before_rating, after_rating, "
            "created_at) select $1, 'breathing', $2, $3, $4 where not exists (select 1 from "
            "app.activity_ratings where student_id = $1 and kind = 'breathing')",
            ids[i],
            before,
            after,
            _at(today - timedelta(days=3 + i), 22),
        )
    counselors = []
    for email in COUNSELORS:
        row = await conn.fetchrow(
            "select u.id, coalesce(p.fee_pkr, 0) as fee from app.users u join "
            "app.counselor_profiles p on p.user_id = u.id where u.email = $1 and p.verified",
            email,
        )
        if row is None:
            raise SystemExit(f"{email} is missing or not approved")
        counselors.append(row)
    for i, c, hours, status, kind, consent in APPOINTMENTS:
        await conn.execute(
            "insert into app.appointments (student_id, counselor_id, starts_at, session_type, "
            "fee_pkr, payment_status, status, meeting_link, created_at) select $1, $2, "
            "date_trunc('hour', now()) + make_interval(hours => $3), $4, $5, 'not_needed', "
            "$6, $7, now() - interval '5 days' where not exists (select 1 from "
            "app.appointments where student_id = $1 and counselor_id = $2)",
            ids[i],
            counselors[c]["id"],
            hours,
            kind,
            counselors[c]["fee"],
            status,
            MEETING_LINK if status in ("confirmed", "completed") else None,
        )
        if consent:
            await conn.execute(
                "insert into app.consents (student_id, counselor_id) values ($1, $2) "
                "on conflict (student_id, counselor_id, scope) do nothing",
                ids[i],
                counselors[c]["id"],
            )


async def bank_of(conn) -> dict[str, str]:
    rows = await conn.fetch("select id, area from app.question_bank where active order by id")
    return {r["id"]: r["area"].strip() for r in rows}


async def seed(conn, password: str) -> tuple[int, int]:
    """Everything in one transaction. Safe to run again: existing sample
    accounts are reused and rows already there are skipped."""
    today = await conn.fetchval("select app.local_today()")
    bank = await bank_of(conn)
    attempts = await plan(today, bank)
    async with conn.transaction():  # all or nothing
        ids = await _make_students(conn, password, today)
        added = await _save_attempts(conn, ids, attempts, bank)
        await _content_and_care(conn, [ids[email_of(s)] for s in STUDENTS], today)
    return len(ids), added


async def remove(conn) -> int:
    async with conn.transaction():
        n = await conn.execute(
            f"delete from auth.users where raw_app_meta_data ->> '{FLAG}' = 'true'"  # noqa: S608
        )
    return int(n.split()[-1])


def _print_plan(attempts: list[Attempt], today: date) -> None:
    print(f"Plan for the 14 days up to {today} (Karachi):")
    for s in STUDENTS:
        mine = [a for a in attempts if a.who == email_of(s)]
        days = sorted({a.day for a in mine})
        latest = max(mine, key=lambda a: (a.day, a.attempt))
        diaries = len({a.day for a in mine if a.diary})
        print(
            f"  {s.name:<13} {email_of(s):<34} age {s.age} {s.dept:<4} "
            f"{len(days):>2} days, {len(mine) - len(days)} retake(s), {diaries} diaries, "
            f"latest {latest.level} ({latest.final})"
        )
    latest: dict[str, Attempt] = {}
    for a in attempts:
        if a.day > today - timedelta(days=7):
            latest[a.who] = a
    levels: dict[str, int] = {}
    for a in latest.values():
        levels[a.level] = levels.get(a.level, 0) + 1
    print(f"  stress donut (7 days, latest per student): {levels}")
    active: dict[date, set] = {}
    for a in attempts:
        active.setdefault(a.day, set()).add(a.who)
    shown = sum(1 for v in active.values() if len(v) >= 3)
    print(f"  days with 3+ active students: {shown} of {DAYS}")
    print(f"  content: {[c[0] for c in CONTENT_USE]}; breathing ratings {len(BREATHING)}")
    print(f"  appointments: {[(a[3], COUNSELORS[a[1]].split('@')[0]) for a in APPOINTMENTS]}")


def _ask_password() -> str | None:
    password = getpass.getpass("Shared password for the sample students: ")
    if password != getpass.getpass("Again: "):
        print("The two passwords differ.")
        return None
    if not (
        len(password) >= 8
        and re.search(r"[A-Z]", password)
        and re.search(r"[a-z]", password)
        and re.search(r"\d", password)
        and re.search(r"[^A-Za-z0-9]", password)
    ):
        print("Password: 8+ characters with a capital, a small letter, a number, a symbol.")
        return None
    return password


async def main_async(args) -> int:
    conn = await _connect()
    try:
        if args.remove:
            rows = await conn.fetch(
                f"select email from auth.users where raw_app_meta_data ->> '{FLAG}' = 'true'"  # noqa: S608
            )
            print("Sample accounts:", ", ".join(r["email"] for r in rows) or "none")
            if not args.yes:
                print("Dry run. Add --yes to delete them (their rows go with them).")
                return 0
            print(f"deleted: {await remove(conn)} account(s)")
            return 0
        today = await conn.fetchval("select app.local_today()")
        _print_plan(await plan(today, await bank_of(conn)), today)
        if not args.yes:
            print("Plan only. Add --yes to write it to the real project.")
            return 0
        password = _ask_password()
        if password is None:
            return 1
        students, added = await seed(conn, password)
        print(f"sample students: {students}, new check-ins: {added}")
        return 0
    finally:
        await conn.close()


def main() -> int:
    for stream in (sys.stdout, sys.stderr):
        stream.reconfigure(encoding="utf-8", errors="replace")
    ap = argparse.ArgumentParser()
    ap.add_argument("--yes", action="store_true")
    ap.add_argument("--remove", action="store_true")
    return asyncio.run(main_async(ap.parse_args()))


if __name__ == "__main__":
    raise SystemExit(main())
