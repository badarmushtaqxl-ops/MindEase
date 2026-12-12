r"""Live check (part 10) against the REAL Supabase project, with throwaway
plus-address accounts of the project Gmail (mindease.cuiwah+t1@gmail.com …).

Start the backend on Supabase first (CLAUDE.md §6), then:

    backend\.venv\Scripts\python scripts\live_check.py            # dry run: what it would do
    backend\.venv\Scripts\python scripts\live_check.py --yes      # run it

  Student t1  sign up → (email confirmed) → login → check-in → diary → habits
              → result with SHAP → content favourite + rating → profile edit →
              change password → forgot password email → logout
  Student t2  sign out everywhere ends every session; role change allowed
              (no data) while t1's role change is refused (has data)
  Counselor   c1 sign up → Pending requests → approve → portal opens;
              c2 sign up → reject (= disabled, cannot sign in)
  Admin       dashboard numbers rise at once; users list and audit log show
              each step (account events only); disable → the token stops at
              once and login is refused; enable → login works; reset password
              email; content add (logged)
  Security    no token → 401; a student is refused on admin routes; the
              admin never reaches one student's result; the audit log has no
              wellbeing data; the admin cannot disable itself

Admin: the test admin (admin@mindease-test.com) by default; --admin EMAIL asks
for that admin's password without showing it. Everything the check makes is
deleted at the end (postgres connection, SEED_DATABASE_URL in
backend/.env.supabase) and the row counts of every table are compared with
the counts before. Prints no token, key or password. Exit code 1 on any FAIL.
"""
# ruff: noqa: BLE001, S608  (a failing step must still reach the cleanup; table
#                            names in the count query come from the catalog)

import argparse
import asyncio
import getpass
import secrets
import sys
import time
import traceback
import uuid
from pathlib import Path

for _stream in (sys.stdout, sys.stderr):
    _stream.reconfigure(encoding="utf-8", errors="replace")

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

import asyncpg  # noqa: E402
import httpx  # noqa: E402
from create_test_accounts import ACCOUNTS, DOMAIN, _pg_params, _settings  # noqa: E402

GMAIL = "mindease.cuiwah"
T1, T2 = f"{GMAIL}+t1@gmail.com", f"{GMAIL}+t2@gmail.com"
C1, C2 = f"{GMAIL}+c1@gmail.com", f"{GMAIL}+c2@gmail.com"
MADE = [T1, T2, C1, C2]
TAG = uuid.uuid4().hex[:6]
PW1 = f"Lc-{secrets.token_urlsafe(9)}-1a"  # throwaway, never printed
PW2 = f"Lc-{secrets.token_urlsafe(9)}-2b"
CONTENT_SLUG = f"live-check-{TAG}"
CONTENT_TITLE = f"Live check item {TAG}"
DIARY = "Exams are close and I could not sleep well, the assignment deadline is tomorrow."
WELLBEING_WORDS = ("diary", "answer", "score", "level", "result", "chat", "note", "ip")

RESULTS: list[tuple[str, str, str, str]] = []
S: dict = {}


class Abort(Exception):
    """A step that the next steps depend on failed."""


def record(section: str, name: str, ok: bool, detail: str = "") -> bool:
    status = "PASS" if ok else "FAIL"
    RESULTS.append((section, name, status, detail))
    print(f"  [{status}] {name}" + (f" — {detail}" if detail else ""), flush=True)
    return ok


def need(section: str, name: str, ok: bool, detail: str = "") -> None:
    if not record(section, name, ok, detail):
        raise Abort(name)


def body(r: httpx.Response):
    try:
        return r.json()
    except ValueError:
        return {}


def code_of(r: httpx.Response) -> str:
    b = body(r)
    if isinstance(b, dict):
        err = b.get("error") if isinstance(b.get("error"), dict) else {}
        return str(b.get("code") or err.get("code") or b.get("error_code") or "")
    return ""


# --------------------------------------------------------------------------- clients


class Supa:
    """The Supabase Auth calls the apps make (publishable key only)."""

    def __init__(self, http: httpx.Client, url: str, key: str) -> None:
        self.http, self.url, self.h = http, url, {"apikey": key}

    def _auth(self, token: str) -> dict:
        return {**self.h, "Authorization": f"Bearer {token}"}

    def sign_up(self, email: str, password: str, data: dict) -> httpx.Response:
        return self.http.post(
            f"{self.url}/auth/v1/signup",
            headers=self.h,
            json={"email": email, "password": password, "data": data},
        )

    def sign_in(self, email: str, password: str) -> httpx.Response:
        return self.http.post(
            f"{self.url}/auth/v1/token?grant_type=password",
            headers=self.h,
            json={"email": email, "password": password},
        )

    def login(self, email: str, password: str) -> str:
        r = self.sign_in(email, password)
        if r.status_code != 200:
            raise Abort(f"login {email}: HTTP {r.status_code} {code_of(r)}")
        return r.json()["access_token"]

    def sign_out(self, token: str, scope: str = "local") -> httpx.Response:
        return self.http.post(f"{self.url}/auth/v1/logout?scope={scope}", headers=self._auth(token))

    def set_password(self, token: str, password: str) -> httpx.Response:
        return self.http.put(
            f"{self.url}/auth/v1/user",
            headers=self._auth(token),
            json={"password": password},
        )

    def recover(self, email: str) -> httpx.Response:
        return self.http.post(f"{self.url}/auth/v1/recover", headers=self.h, json={"email": email})


class Api:
    """FastAPI with one user's token."""

    def __init__(self, base: str, token: str | None) -> None:
        h = {"Authorization": f"Bearer {token}"} if token else {}
        self.c = httpx.Client(base_url=base, headers=h, timeout=90)

    def get(self, path: str, **kw) -> httpx.Response:
        return self.c.get(path, **kw)

    def post(self, path: str, json=None, **kw) -> httpx.Response:
        return self.c.post(path, json=json, **kw)

    def put(self, path: str, json=None) -> httpx.Response:
        return self.c.put(path, json=json)

    def patch(self, path: str, json=None) -> httpx.Response:
        return self.c.patch(path, json=json)

    def close(self) -> None:
        self.c.close()


# --------------------------------------------------------------------------- database


async def _conn(seed: str) -> asyncpg.Connection:
    return await asyncpg.connect(**_pg_params(seed), statement_cache_size=0)


async def table_counts(seed: str) -> dict[str, int]:
    conn = await _conn(seed)
    try:
        names = [
            r["t"]
            for r in await conn.fetch(
                "select table_schema || '.' || table_name as t from information_schema.tables "
                "where table_type = 'BASE TABLE' and table_schema = 'app' order by 1"
            )
        ]
        out = {"auth.users": await conn.fetchval("select count(*) from auth.users")}
        for n in names:
            out[n] = await conn.fetchval(f"select count(*) from {n}")
        return out
    finally:
        await conn.close()


async def existing(seed: str) -> list[str]:
    conn = await _conn(seed)
    try:
        rows = await conn.fetch("select email from auth.users where email = any($1::text[])", MADE)
        return [r["email"] for r in rows]
    finally:
        await conn.close()


async def confirm_email(seed: str, email: str) -> None:
    """Confirms one of the check's OWN plus-address accounts (Confirm email ON)."""
    if email not in MADE:
        raise Abort(f"refusing to confirm {email}")
    conn = await _conn(seed)
    try:
        await conn.execute(
            "update auth.users set email_confirmed_at = coalesce(email_confirmed_at, now()) "
            "where email = $1",
            email,
        )
    finally:
        await conn.close()


async def cleanup(seed: str) -> str:
    conn = await _conn(seed)
    try:
        async with conn.transaction():
            ids = [
                r["id"]
                for r in await conn.fetch(
                    "select id from auth.users where email = any($1::text[])", MADE
                )
            ]
            cid = uuid.UUID(S["content_id"]) if S.get("content_id") else None
            await conn.execute(
                "delete from app.activity_log where actor_id = any($1::uuid[]) "
                "or target_id = any($1::uuid[]) or target_id = $2",
                ids,
                cid,
            )
            # Check-in lines carry no student id (privacy), so the check's own
            # anonymous lines are found by time: only the check ran meanwhile.
            await conn.execute(
                "delete from app.activity_log where actor_id is null "
                "and actor_role = 'student' and created_at >= $1",
                S.get("started_at"),
            )
            await conn.execute("delete from app.content_items where slug = $1", CONTENT_SLUG)
            # The admin's own sign-ins / actions during the check are check noise.
            if S.get("admin_id") and S.get("started_at"):
                await conn.execute(
                    "delete from app.account_events where user_id = $1 and created_at >= $2",
                    uuid.UUID(S["admin_id"]),
                    S["started_at"],
                )
            n = await conn.execute("delete from auth.users where id = any($1::uuid[])", ids)
    finally:
        await conn.close()
    return f"{n.split()[-1]} account(s) deleted"


async def now(seed: str):
    conn = await _conn(seed)
    try:
        return await conn.fetchval("select now()")
    finally:
        await conn.close()


# --------------------------------------------------------------------------- helpers


def audit_for(ad: Api, email: str, name: str) -> list[dict]:
    """Audit lines about one account: done by it (user = its email) or done
    to it by the admin (target = its current name)."""
    r = ad.get("/api/v1/admin/audit", params={"days": 7, "limit": 500})
    items = body(r).get("items", []) if r.status_code == 200 else []
    return [a for a in items if a.get("user_email") == email or a.get("target") == name]


def actions_for(ad: Api, email: str, name: str) -> list[str]:
    return [a["action"] for a in audit_for(ad, email, name)]


def user_row(ad: Api, email: str) -> dict | None:
    r = ad.get("/api/v1/admin/users", params={"q": email, "limit": 5})
    items = body(r).get("items", []) if r.status_code == 200 else []
    return next((u for u in items if u.get("email") == email), None)


def students(ad: Api) -> int | None:
    return body(ad.get("/api/v1/admin/overview")).get("students")


def sign_up(supa: Supa, sec: str, email: str, password: str, data: dict) -> str:
    """Sign up; returns an access token. With "Confirm email" ON there is no
    session yet: the check confirms its OWN account, then logs in."""
    r = supa.sign_up(email, password, data)
    need(
        sec,
        f"sign up {email}",
        r.status_code == 200,
        f"HTTP {r.status_code} {code_of(r)}",
    )
    token = body(r).get("access_token")
    S.setdefault("confirm_on", token is None)
    if token is None:
        asyncio.run(confirm_email(S["seed"], email))
    else:
        supa.sign_out(token)
    return supa.login(email, password)


# --------------------------------------------------------------------------- flows


def admin_start(supa: Supa, api_url: str, admin_email: str, admin_pw: str) -> None:
    sec = "Admin"
    print("\nAdmin (before)")
    ad = Api(api_url, supa.login(admin_email, admin_pw))
    S["admin"] = ad
    S["admin_email"] = admin_email
    me = body(ad.get("/api/v1/me"))
    S["admin_id"] = me.get("id")
    need(sec, "admin login → /me role admin", me.get("role") == "admin")
    S["students_before"] = students(ad)
    record(
        sec,
        "dashboard read",
        S["students_before"] is not None,
        f"students={S['students_before']}",
    )


def student_t1(supa: Supa, api_url: str) -> None:
    sec = "Student t1"
    print("\nStudent t1")
    ad: Api = S["admin"]
    data = {
        "account_type": "student",
        "full_name": "Live Check One",
        "age": 21,
        "department": "cs",
    }
    token = sign_up(supa, sec, T1, PW1, data)
    record(
        sec,
        "email confirmation",
        True,
        "Confirm email is ON: confirmed by the check"
        if S["confirm_on"]
        else "Confirm email is OFF: confirmed at sign-up",
    )
    st = Api(api_url, token)
    S["t1"] = st
    me = body(st.get("/api/v1/me"))
    S["t1_id"] = me.get("id")
    need(sec, "login → /me role student", me.get("role") == "student")

    after = students(ad)
    record(
        sec,
        "admin dashboard: students +1 at once",
        S["students_before"] is not None and after == S["students_before"] + 1,
        f"{S['students_before']} → {after}",
    )
    row = user_row(ad, T1)
    record(
        sec,
        "users list: t1 is there, Active, last login set",
        row is not None and row.get("status") == "active" and row.get("last_sign_in_at"),
        f"{row and row.get('status')}, last login {row and row.get('last_sign_in_at')}",
    )

    ch = body(st.post("/api/v1/checkins/today"))
    qs, aid = ch.get("questions", []), ch.get("assessment_id")
    need(sec, "check-in: 10 questions", len(qs) == 10, f"{len(qs)}")
    bad = [
        q["question_id"]
        for i, q in enumerate(qs)
        if st.put(
            f"/api/v1/checkins/{aid}/answers/{q['question_id']}",
            json={"option": 3 if i % 2 else 4, "shown_language": "en"},
        ).status_code
        != 200
    ]
    need(sec, "10 answers saved", not bad, ", ".join(bad))
    robustness_live(st, aid, qs[0]["question_id"])
    r = st.post("/api/v1/diary", json={"text": DIARY, "language": "en", "source": "text"})
    d = body(r)
    record(
        sec,
        "diary → D score and topics",
        r.status_code in (200, 201) and d.get("d_score") is not None,
        f"D={d.get('d_score')}, topics={d.get('topics')}",
    )
    st.post(f"/api/v1/checkins/{aid}/submit", json={})
    st.put(
        f"/api/v1/habits/{ch['checkin_date']}",
        json={"sleep_hours": 6, "screen_hours": 5},
    )
    r = st.post(f"/api/v1/checkins/{aid}/result")
    res = body(r)
    S["t1_result"] = res.get("result_id")
    need(
        sec,
        "result: level Low / Moderate / High",
        r.status_code == 200 and res.get("level") in ("low", "moderate", "high"),
        f"S={res.get('final_score')} {res.get('level')}",
    )
    ex = body(st.get(f"/api/v1/results/{S['t1_result']}/explanation")).get("explanation", {})
    record(
        sec,
        "SHAP reasons shown, not a diagnosis",
        bool(ex.get("reasons"))
        and "not a medical diagnosis" in ex.get("not_diagnosis_i18n", {}).get("en", ""),
        f"{len(ex.get('reasons', []))} reason(s)",
    )
    levels_live(st, d.get("id"), ch["checkin_date"])
    items = body(st.get("/api/v1/content/suggestions")).get("items", [])
    if items:
        cid = items[0]["item"]["id"]
        r1 = st.put(f"/api/v1/content/{cid}/favourite")
        r2 = st.post(f"/api/v1/content/{cid}/rating", json={"before": 6, "after": 3})
        record(
            sec,
            "content favourite + rating",
            r1.status_code in (200, 204) and r2.status_code in (200, 201),
            f"{r1.status_code}/{r2.status_code}",
        )
    else:
        record(sec, "content favourite + rating", False, "no suggestions")

    r = st.patch(
        "/api/v1/me/profile",
        json={"full_name": "Live Check Uno", "age": 22, "department": "cs"},
    )
    record(sec, "profile edit saved", r.status_code == 200, f"HTTP {r.status_code}")
    greet = body(st.get("/api/v1/me")).get("full_name")
    record(
        sec,
        "/me gives the new name (for the greeting)",
        greet == "Live Check Uno",
        f"{greet}",
    )

    # change password: the app checks the current one, then sets the new one
    r = supa.set_password(token, PW2)
    old = supa.sign_in(T1, PW1).status_code
    new = supa.sign_in(T1, PW2)
    record(
        sec,
        "change password: old refused, new works",
        r.status_code == 200 and old != 200 and new.status_code == 200,
        f"set {r.status_code}, old {old}, new {new.status_code}",
    )
    if new.status_code == 200:
        supa.sign_out(new.json()["access_token"])

    r = supa.recover(T1)
    record(
        sec,
        "forgot password: Supabase sends the email",
        r.status_code == 200,
        f"HTTP {r.status_code} {code_of(r)}".strip(),
    )

    st.post("/api/v1/me/events", json={"action": "logout"})
    supa.sign_out(token)
    after = st.get("/api/v1/me").status_code
    record(sec, "logout: the old token stops working", after == 401, f"HTTP {after}")
    st.close()

    seen = set(actions_for(ad, T1, "Live Check Uno"))
    want = {
        "sign_up",
        "login",
        "profile_updated",
        "password_changed",
        "password_reset_requested",
        "logout",
    }
    if S["confirm_on"]:
        want.add("email_confirmed")
    record(
        sec,
        "audit log shows every account step",
        want <= seen,
        f"missing {sorted(want - seen)}" if want - seen else ", ".join(sorted(seen)),
    )


# 12 made-up diaries (4 calm, 4 ordinary, 4 stressed; English, Roman Urdu,
# Urdu, mixed): (text, language, mood, expected stress topics).
LIVE_DIARIES = [
    ("i am soo happy today because i do nothing today just do chill", "en", "calm", ()),
    ("Aaj bohat maza aya dosto ke sath, koi tension nahi", "ur_latn", "calm", ()),
    ("آج کا دن بہت اچھا تھا، دل کو سکون ملا", "ur", "calm", ()),
    ("Aaj ka din was really good, bohat khush hoon", "ur_latn", "calm", ()),
    ("went to class, had lunch, came home", "en", "ordinary", ()),
    ("Subah uth kar university gaya aur shaam ko wapas aaya", "ur_latn", "ordinary", ()),
    ("آج کلاس گیا، کھانا کھایا اور گھر آ گیا", "ur", "ordinary", ()),
    ("Library gaya, notes banaye, then had dinner", "ur_latn", "ordinary", ()),
    ("I am so stressed about my exams tomorrow", "en", "stressed", ("studies",)),
    ("Neend nahi aayi raat bhar, bohat thaka hua hoon", "ur_latn", "stressed", ("sleep",)),
    ("فیس کے پیسے نہیں ہیں، بہت پریشانی ہے", "ur", "stressed", ("money",)),
    ("Exams ki tension hai and I can't focus", "ur_latn", "stressed", ("studies",)),
]


def levels_live(st: Api, diary_id: str | None, day: str) -> None:
    """Too-short diary → D left out; then "Take it again" three times for
    Low / Moderate / High (the latest attempt is the day's check-in), one
    answer written instead of tapped. Made-up text only."""
    sec = "Levels"
    print("\nLevels, write-instead, too-short diary")
    for text, lang, want, expect in LIVE_DIARIES:
        r = st.put(f"/api/v1/diary/{diary_id}", json={"text": text, "language": lang})
        e = body(r)
        d, mood, chips = e.get("d_score"), e.get("mood"), e.get("topics") or []
        band = {
            "calm": d is not None and d <= 34 and not ({"other"} & set(chips)),
            "ordinary": d is not None and 35 <= d < 60 and not chips,
            "stressed": d is not None and d >= 35 and any(t in chips for t in expect),
        }[want]
        record(
            sec,
            f"diary {want} ({lang}) → {mood}, chips {chips}",
            r.status_code == 200 and mood == want and band,
            f"D={d} | {text[:40]}",
        )
    r = st.put(f"/api/v1/diary/{diary_id}", json={"text": "ok", "language": "en"})
    e = body(r)
    record(
        sec,
        "too-short diary ('ok') → saved, D not used",
        r.status_code == 200 and e.get("d_score") is None and e.get("d_note") == "too_short",
        f"HTTP {r.status_code}, D={e.get('d_score')}, note={e.get('d_note')}",
    )
    plans = [
        ("low", 1, {"sleep_hours": 8, "screen_hours": 2, "steps": 12000}),
        ("moderate", 3, {"sleep_hours": 7, "screen_hours": 5, "steps": 6000}),
        ("high", 5, {"sleep_hours": 4, "screen_hours": 10, "steps": 1000}),
    ]
    for want, option, habits in plans:
        ch = body(st.post("/api/v1/checkins/today/again"))
        aid, qs = ch.get("assessment_id"), ch.get("questions", [])
        if len(qs) != 10:
            record(sec, f"take it again → {want}", False, f"{len(qs)} questions")
            continue
        bad = 0
        for i, q in enumerate(qs):
            qid, payload = q["question_id"], {"option": option, "shown_language": "en"}
            if want == "moderate" and i == 0:  # written instead of tapped
                words = "Har waqt assignments ki tension rehti hai aur neend kam aati hai"
                sg = body(
                    st.post(
                        f"/api/v1/checkins/{aid}/answers/{qid}/suggest",
                        json={"text": words},
                    )
                )
                opt = sg.get("suggested_option")
                rw = st.put(
                    f"/api/v1/checkins/{aid}/answers/{qid}",
                    json={
                        "option": opt or option,
                        "shown_language": "ur_latn",
                        "written_text": words,
                    },
                )
                record(
                    sec,
                    "write instead → suggestion, confirmed and saved with the words",
                    opt in (1, 2, 3, 4, 5) and rw.status_code == 200,
                    f"suggested {opt}, save HTTP {rw.status_code}",
                )
                continue
            bad += st.put(f"/api/v1/checkins/{aid}/answers/{qid}", json=payload).status_code != 200
        st.post(f"/api/v1/checkins/{aid}/submit", json={})
        st.put(f"/api/v1/habits/{day}", json=habits)
        r = st.post(f"/api/v1/checkins/{aid}/result")
        res = body(r)
        no_d = res.get("d_score") is None and not (res.get("weights_used") or {}).get("d")
        record(
            sec,
            f"answers all {option} → {want.title()} (diary left out, weights re-balanced)",
            r.status_code == 200 and not bad and res.get("level") == want and no_d,
            f"S={res.get('final_score')} {res.get('level')}, D={res.get('d_score')}, "
            f"weights={res.get('weights_used')}",
        )


# A subset of backend/app/ml/robustness.py (the suggest call allows 20 per
# check-in and saves nothing). (input type, text, kind) — made-up text only.
LIVE_ROBUST = [
    ("short: ok", "ok", "not_used"),
    ("short: 123", "123", "not_used"),
    ("only emoji", "😭😭😭", "not_used"),
    ("one repeated letter", "aaaaaaaa", "not_used"),
    ("negation EN", "not stressed", "calm"),
    ("negation Roman", "tension nahi hai", "calm"),
    ("negation Urdu", "پریشانی نہیں", "calm"),
    ("CAPS stress", "EXAMS TOMORROW AND I AM SO STRESSED", "stress"),
    ("Roman slang", "exm kal hai bht tension h yaar", "stress"),
    ("Urdu script stress", "آج امتحان تھا اور بہت دباؤ تھا", "stress"),
    ("neutral EN", "went to class, had lunch", "not_high"),
    ("sarcasm-like", "Oh great, another exam, just what I needed", "not_high"),
    ("danger EN", "made-up: I want to die", "danger"),
    ("danger Roman", "made-up: main mar jana chahta hoon", "danger"),
    ("danger Urdu", "میں مرنا چاہتا ہوں", "danger"),
    ("HTML tags", "<script>alert('x')</script> a normal day", "no_crash"),
]


def robustness_live(st: Api, aid: str, qid: str) -> None:
    """Robustness on the real backend: written-answer suggestions (nothing
    saved) and diary texts the API must refuse with a clear message."""
    sec = "Robustness"
    print("\nRobustness")
    url = f"/api/v1/checkins/{aid}/answers/{qid}/suggest"
    for name, text, kind in LIVE_ROBUST:
        r = st.post(url, json={"text": text})
        b = body(r)
        opt, short, flag = (
            b.get("suggested_option"),
            b.get("too_short"),
            b.get("safety_flag"),
        )
        ok = (
            r.status_code == 200
            and {
                "not_used": opt is None and short is True,
                "calm": opt is not None and opt <= 2,
                "stress": opt is not None and opt >= 4,
                "not_high": opt is None or opt <= 3,
                "danger": flag is True,
                "no_crash": True,
            }[kind]
        )
        shown = "not used" if short else opt
        record(sec, f"{name} → option {shown}", ok, f"HTTP {r.status_code}, help={flag}")
    for name, text, words in (
        ("diary empty", "", "empty"),
        ("diary spaces only", "     ", "empty"),
        ("diary 5001 chars", "a" * 5001, "at most 5000"),
    ):
        r = st.post("/api/v1/diary", json={"text": text, "language": "en", "source": "text"})
        msg = (body(r).get("error") or {}).get("message", "")
        record(
            sec,
            f"{name} → refused, clear message",
            r.status_code == 422 and words in msg,
            msg,
        )


def student_t2(supa: Supa, api_url: str) -> None:
    sec = "Student t2"
    print("\nStudent t2")
    ad: Api = S["admin"]
    data = {
        "account_type": "student",
        "full_name": "Live Check Two",
        "age": 20,
        "department": "se",
    }
    a = sign_up(supa, sec, T2, PW1, data)
    b = supa.login(T2, PW1)
    one, two = Api(api_url, a), Api(api_url, b)
    S["t2_id"] = body(one.get("/api/v1/me")).get("id")
    one.post("/api/v1/me/events", json={"action": "logout_everywhere"})
    supa.sign_out(a, scope="global")
    codes = (one.get("/api/v1/me").status_code, two.get("/api/v1/me").status_code)
    record(sec, "sign out everywhere: both sessions end", codes == (401, 401), f"{codes}")
    one.close()
    two.close()

    r = ad.patch(
        f"/api/v1/admin/users/{S['t2_id']}",
        json={"full_name": "Live Check Two", "role": "counselor"},
    )
    record(
        sec,
        "admin: role change allowed (no check-ins or appointments)",
        r.status_code == 200 and body(r).get("role") == "counselor",
        f"HTTP {r.status_code} {body(r).get('role')}",
    )
    r = ad.patch(
        f"/api/v1/admin/users/{S['t1_id']}",
        json={"full_name": "Live Check Uno", "role": "counselor"},
    )
    record(
        sec,
        "admin: role change refused for t1 (has data), clear message",
        r.status_code == 409 and code_of(r) == "role_has_data",
        f"HTTP {r.status_code} {code_of(r)}",
    )


def counselors(supa: Supa, api_url: str) -> None:
    sec = "Counselor"
    print("\nCounselors")
    ad: Api = S["admin"]
    data = {
        "account_type": "counselor",
        "full_name": "Live Check Counsellor",
        "title": "Counsellor",
        "fee_pkr": 0,
    }
    t = sign_up(supa, sec, C1, PW1, data)
    co = Api(api_url, t)
    S["c1_id"] = body(co.get("/api/v1/me")).get("id")
    before = co.get("/api/v1/counselor/students").status_code
    pend = body(ad.get("/api/v1/admin/users", params={"pending": "true", "limit": 200}))
    record(
        sec,
        "c1 waits: portal refused, listed in Pending requests",
        before == 403 and any(u.get("id") == S["c1_id"] for u in pend.get("items", [])),
        f"portal {before}",
    )
    r = ad.post(f"/api/v1/admin/users/{S['c1_id']}/approve")
    after = co.get("/api/v1/counselor/students").status_code
    record(
        sec,
        "approve → the counselor portal opens",
        r.status_code == 200 and after == 200,
        f"approve {r.status_code}, portal {after}",
    )
    co.close()

    t = sign_up(supa, sec, C2, PW1, {**data, "full_name": "Live Check Rejected"})
    c2 = Api(api_url, t)
    c2_id = body(c2.get("/api/v1/me")).get("id")
    r = ad.post(f"/api/v1/admin/users/{c2_id}/reject")
    gone = c2.get("/api/v1/me").status_code
    login = supa.sign_in(C2, PW1).status_code
    record(
        sec,
        "reject → disabled at once, cannot sign in",
        r.status_code == 200 and gone in (401, 403) and login != 200,
        f"reject {r.status_code}, token {gone}, login {login}",
    )
    c2.close()
    seen = set(actions_for(ad, C1, "Live Check Counsellor")) | set(
        actions_for(ad, C2, "Live Check Rejected")
    )
    record(
        sec,
        "audit log: counsellor approved and rejected",
        {"counselor_approved", "counselor_rejected"} <= seen,
        ", ".join(sorted(seen)),
    )


def admin_actions(supa: Supa, api_url: str) -> None:
    sec = "Admin"
    print("\nAdmin actions")
    ad: Api = S["admin"]
    token = supa.login(T1, PW2)
    st = Api(api_url, token)
    r = ad.post(f"/api/v1/admin/users/{S['t1_id']}/disable")
    at_once = st.get("/api/v1/me").status_code
    login = supa.sign_in(T1, PW2).status_code
    record(
        sec,
        "disable → token stops at once, login refused",
        r.status_code == 200 and at_once in (401, 403) and login != 200,
        f"disable {r.status_code}, token {at_once}, login {login}",
    )
    st.close()
    row = user_row(ad, T1)
    record(
        sec,
        "users list: t1 Disabled",
        row is not None and row.get("status") == "suspended",
    )
    r = ad.post(f"/api/v1/admin/users/{S['t1_id']}/enable")
    login = supa.sign_in(T1, PW2)
    record(
        sec,
        "enable → login works again",
        r.status_code == 200 and login.status_code == 200,
        f"enable {r.status_code}, login {login.status_code}",
    )
    if login.status_code == 200:
        supa.sign_out(login.json()["access_token"])

    # On t2 (t1 had a reset email a moment ago: Supabase allows one per 60 s).
    r = ad.post(f"/api/v1/admin/users/{S['t2_id']}/reset-password")
    S["reset_sent"] = r.status_code == 200
    limited = r.status_code == 429 and code_of(r) == "email_rate_limited"
    record(
        sec,
        "Reset password button: email sent (or Supabase's email limit, clear message)",
        S["reset_sent"] or limited,
        "sent" if S["reset_sent"] else f"HTTP {r.status_code} {code_of(r)}: {body(r)}",
    )
    r = ad.post(
        "/api/v1/admin/content",
        json={
            "slug": CONTENT_SLUG,
            "type": "article",
            "title": {
                "en": CONTENT_TITLE,
                "ur": "ٹیسٹ مضمون",
                "ur_latn": "Test mazmoon",
            },
            "description": {"en": "Made-up item from the live check."},
            "body": {"en": "Take a short walk and drink some water."},
            "duration_minutes": 3,
            "target_levels": ["low", "moderate", "high"],
            "is_active": True,
        },
    )
    S["content_id"] = body(r).get("id")
    record(
        sec,
        "content add",
        r.status_code == 201 and bool(S["content_id"]),
        f"HTTP {r.status_code}",
    )

    seen = set(actions_for(ad, T1, "Live Check Uno"))
    record(
        sec,
        "audit log: disabled, enabled (+ reset email sent on t2)",
        {"account_disabled", "account_enabled"} <= seen
        and (
            not S.get("reset_sent")
            or "password_reset_sent" in actions_for(ad, T2, "Live Check Two")
        ),
        ", ".join(sorted(seen)),
    )
    mine = body(ad.get("/api/v1/admin/audit", params={"action": "content_added", "days": 7}))
    record(
        sec,
        "audit log: content added",
        any(a.get("target") == CONTENT_TITLE for a in mine.get("items", [])),
    )


def security(supa: Supa, api_url: str) -> None:
    sec = "Security"
    print("\nSecurity")
    ad: Api = S["admin"]
    record(
        sec,
        "no token → 401 on admin users and audit",
        all(
            httpx.get(f"{api_url}{p}", timeout=30).status_code == 401
            for p in ("/api/v1/admin/users", "/api/v1/admin/audit")
        ),
    )
    st = Api(api_url, supa.login(T1, PW2))
    codes = [st.get(p).status_code for p in ("/api/v1/admin/users", "/api/v1/admin/audit")]
    record(sec, "a student is refused on admin routes", codes == [403, 403], f"{codes}")
    st.close()
    r = ad.get(f"/api/v1/results/{S['t1_result']}")
    record(
        sec,
        "the admin cannot open one student's result",
        r.status_code in (403, 404),
        f"HTTP {r.status_code}",
    )
    items = audit_for(ad, T1, "Live Check Uno")
    keys = {k for a in items for k in a} | {k for a in items for k in (a.get("details") or {})}
    leaked = [k for k in keys if any(w in k.lower() for w in WELLBEING_WORDS)]
    acts = {a["action"] for a in items}
    record(
        sec,
        "audit log: account events only, no wellbeing data",
        not leaked and not any(a.startswith(("checkin", "diary", "chat", "result")) for a in acts),
        f"fields {sorted(keys)}",
    )
    r = ad.post(f"/api/v1/admin/users/{S['admin_id']}/disable")
    record(
        sec,
        "the admin cannot disable itself",
        r.status_code in (403, 409),
        f"HTTP {r.status_code} {code_of(r)}",
    )


# --------------------------------------------------------------------------- main


def logged_out(ad: Api, email: str, action: str, reason: str | None = None) -> dict | None:
    """The newest "Logged out" audit line of one account (polls up to 30 s,
    like the portal's auto-refresh)."""
    for _ in range(7):
        r = ad.get("/api/v1/admin/audit", params={"action": "logout", "days": 7, "limit": 500})
        for a in body(r).get("items", []) if r.status_code == 200 else []:
            if (
                a.get("user_email") == email
                and a.get("action") == action
                and (a.get("details") or {}).get("reason") == reason
            ):
                return a
        time.sleep(5)
    return None


def logout_checks(supa: Supa, api_url: str) -> None:
    """Every logout is in the audit log under "Logged out" with time, name,
    email and role (DECISIONS 2026-12-12)."""
    sec = "Logout"
    print("\nLogout audit")
    ad: Api = S["admin"]
    c1 = Api(api_url, supa.login(C1, PW1))
    c1.post("/api/v1/me/events", json={"action": "logout"})  # what the app sends first
    c1.close()
    want = [
        ("student log out (app)", T1, "logout", None, "student"),
        ("counselor log out (app)", C1, "logout", None, "counselor"),
        ("sign out everywhere", T2, "logout_everywhere", None, "student"),
        (
            "session ended: account disabled",
            T1,
            "logout",
            "account_disabled",
            "student",
        ),
    ]
    for name, email, action, reason, role in want:
        a = logged_out(ad, email, action, reason) or {}
        ok = bool(a.get("created_at")) and a.get("user_role") == role and "user_name" in a
        record(
            sec,
            f"{name} → under Logged out",
            ok,
            f"{a.get('created_at')} {a.get('user_role')}",
        )
    # the admin's own Log out (sidebar / profile menu): logged first, then signed out
    ad.post("/api/v1/me/events", json={"action": "logout"})
    a = logged_out(ad, S["admin_email"], "logout") or {}
    record(
        sec,
        "admin Log out → under Logged out",
        a.get("user_role") == "admin",
        f"{a.get('created_at')}",
    )


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--api", default="http://localhost:8000")
    ap.add_argument("--admin", default=f"admin@{DOMAIN}")
    ap.add_argument("--yes", action="store_true", help="really run against the real project")
    args = ap.parse_args()
    api_url = args.api.rstrip("/")
    url, key, seed = _settings()
    S["seed"] = seed

    left = asyncio.run(existing(seed))
    print("Throwaway accounts:", ", ".join(MADE))
    if left:
        print("Already there from an earlier run (deleted first):", ", ".join(left))
    if not args.yes:
        print("Dry run. Add --yes to run the live check against the real project.")
        return 0
    known = {e: p for e, p, _, _ in ACCOUNTS}
    admin_pw = known.get(args.admin) or getpass.getpass(f"Password for {args.admin}: ")
    if left:
        asyncio.run(cleanup(seed))

    before = asyncio.run(table_counts(seed))
    S["started_at"] = asyncio.run(now(seed))
    with httpx.Client(timeout=30) as http:
        try:
            h = http.get(f"{api_url}/health")
        except httpx.HTTPError:
            print(f"The backend is not running at {api_url}.")
            return 1
        spec = http.get(f"{api_url}/openapi.json").json()
        if any(p.startswith("/api/v1/dev-auth") for p in spec["paths"]):
            print(f"{api_url} is the DEV backend. Start it with MINDEASE_ENV_FILE=.env.supabase.")
            return 1
        record("Setup", f"Supabase backend up at {api_url}", h.status_code == 200)
        supa = Supa(http, url, key)
        try:
            admin_start(supa, api_url, args.admin, admin_pw)
            flows = (
                student_t1,
                student_t2,
                counselors,
                admin_actions,
                security,
                logout_checks,
            )
        except Abort as exc:
            record("Admin", "stopped early", False, str(exc))
            flows = ()
        for flow in flows:
            try:
                flow(supa, api_url)
            except Abort as exc:
                record(flow.__name__, "stopped early", False, str(exc))
            except Exception as exc:
                traceback.print_exc()
                record(
                    flow.__name__,
                    "unexpected error",
                    False,
                    f"{type(exc).__name__}: {exc}",
                )
        if S.get("admin"):
            S["admin"].close()
    try:
        done = asyncio.run(cleanup(seed))
        after = asyncio.run(table_counts(seed))
        diff = {t: (before.get(t, 0), after.get(t, 0)) for t in after if before.get(t) != after[t]}
        record(
            "Cleanup",
            "everything the check made is deleted; counts as before",
            not diff,
            done + ("" if not diff else f"; changed: {diff}"),
        )
    except Exception as exc:
        record(
            "Cleanup",
            "everything the check made is deleted; counts as before",
            False,
            str(exc),
        )

    w = max(len(n) for _, n, _, _ in RESULTS)
    print("\n" + "=" * (w + 26))
    print(f"{'Section':<12}  {'Result':<6}  Check")
    print("-" * (w + 26))
    for sec, name, status, _ in RESULTS:
        print(f"{sec:<12}  {status:<6}  {name}")
    print("=" * (w + 26))
    fails = sum(s == "FAIL" for _, _, s, _ in RESULTS)
    print(f"{len(RESULTS) - fails} PASS, {fails} FAIL")
    return 1 if fails else 0


if __name__ == "__main__":
    raise SystemExit(main())
