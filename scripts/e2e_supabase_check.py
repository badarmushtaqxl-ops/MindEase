r"""PHASE 8 — end-to-end check against the REAL Supabase project.

Start the backend on Supabase first (CLAUDE.md §6), then:

    backend\.venv\Scripts\python scripts\e2e_supabase_check.py [--api http://localhost:8000]

It plays every role through the same calls the apps make (Supabase login with
the publishable key, then FastAPI only) and prints a PASS / FAIL table:

  Student    sign up → login → check-in in Urdu → a written answer (model
             suggestion, confirmed) → typed diary → habits → result
             Low / Moderate / High + SHAP reasons → suggested content →
             breathing rating → book counselor1 → logout → login again
             (history and result unchanged)
  Counselor  counselor1: accept → sees the consenting student's level and
             trend only → private note → mark completed; a NEW counselor
             sign-up waits for approval
  Admin      counts → approve the waiting counselor → add content → the
             student finds it
  Security   student refused on counselor / admin routes; admin never reaches
             diary, chat, notes or one student's results; a counselor sees a
             student only with consent; another student cannot read the result

Everything it creates (one student, one counselor, one content item, the
appointment, note, chat and notifications) is deleted at the end with the
postgres connection (SEED_DATABASE_URL in backend/.env.supabase). Made-up text
only. Prints no token, key or password. Exit code 1 if anything FAILED.
"""
# ruff: noqa: BLE001  (a failing step must still reach the cleanup)

import argparse
import asyncio
import sys
import traceback
import uuid
from datetime import UTC, datetime, timedelta
from pathlib import Path

for _stream in (sys.stdout, sys.stderr):
    _stream.reconfigure(encoding="utf-8", errors="replace")

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))

import asyncpg  # noqa: E402
import httpx  # noqa: E402
from create_test_accounts import ACCOUNTS, DOMAIN, _pg_params, _settings  # noqa: E402

LANGS = ("en", "ur", "ur_latn")
RESULTS: list[tuple[str, str, str, str]] = []  # (section, check, PASS/FAIL, detail)
TAG = uuid.uuid4().hex[:8]
PASSWORD = "E2e-Check-Pass-1"  # noqa: S105 (throwaway accounts, deleted at the end)
STUDENT_EMAIL = f"e2e-student-{TAG}@{DOMAIN}"
COUNSELOR_EMAIL = f"e2e-counselor-{TAG}@{DOMAIN}"
CONTENT_SLUG = f"e2e-check-{TAG}"
CONTENT_TITLE = f"E2E check item {TAG}"
TEST_PW = {email: pw for email, pw, _, _ in ACCOUNTS}

URDU_WRITTEN = "امتحان بہت قریب ہیں اور ہر وقت دباؤ رہتا ہے، نیند بھی پوری نہیں ہوتی۔"
URDU_DIARY = "آج کلاس میں پریزنٹیشن تھی اور کل امتحان ہے، رات کو نیند نہیں آئی، بہت ٹینشن ہے۔"
HABITS = {"sleep_hours": 5.5, "screen_hours": 7, "steps": 4000}
NOT_DIAGNOSIS = "not a medical diagnosis"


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
        return str(b.get("code") or err.get("code") or b.get("detail") or "")
    return ""


def all_langs(d) -> bool:
    return isinstance(d, dict) and all(isinstance(d.get(k), str) and d[k].strip() for k in LANGS)


# --------------------------------------------------------------------------- clients


class Supa:
    """The Supabase Auth calls the apps make (publishable key only)."""

    def __init__(self, http: httpx.Client, url: str, key: str) -> None:
        self.http, self.url, self.h = http, url, {"apikey": key}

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

    def sign_out(self, access: str) -> httpx.Response:
        return self.http.post(
            f"{self.url}/auth/v1/logout",
            headers={**self.h, "Authorization": f"Bearer {access}"},
        )

    def sign_up_session(self, email: str, password: str, data: dict) -> httpx.Response:
        """Sign up; with "Confirm email" ON (no session yet) the check confirms
        its OWN throwaway account through the postgres connection, then logs in.
        Returns the sign-in response (with a session) or the failed sign-up."""
        r = self.sign_up(email, password, data)
        if r.status_code == 200 and not body(r).get("access_token"):
            asyncio.run(confirm_email(S["seed"], email))
            return self.sign_in(email, password)
        return r

    def login(self, email: str, password: str) -> str:
        r = self.sign_in(email, password)
        if r.status_code != 200:
            raise Abort(f"login {email}: {r.status_code}")
        return r.json()["access_token"]


class Api:
    """FastAPI with one user's token."""

    def __init__(self, base: str, token: str | None) -> None:
        h = {"Authorization": f"Bearer {token}"} if token else {}
        self.c = httpx.Client(base_url=base, headers=h, timeout=60)

    def get(self, path: str, **kw) -> httpx.Response:
        return self.c.get(path, **kw)

    def post(self, path: str, json=None, **kw) -> httpx.Response:
        return self.c.post(path, json=json, **kw)

    def put(self, path: str, json=None) -> httpx.Response:
        return self.c.put(path, json=json)

    def delete(self, path: str) -> httpx.Response:
        return self.c.delete(path)

    def close(self) -> None:
        self.c.close()


# --------------------------------------------------------------------------- state

S: dict = {}  # ids shared between the sections


# --------------------------------------------------------------------------- student


def student_flow(supa: Supa, api_url: str) -> None:
    sec = "Student"
    print("\nStudent")
    # Bad details are refused by the sign-up trigger (never trust the app).
    bad = supa.sign_up(
        f"e2e-bad-{TAG}@{DOMAIN}",
        PASSWORD,
        {"account_type": "student", "full_name": "Check 2", "age": 40, "department": "law"},
    )
    if bad.status_code == 200:
        S["made_users"].append(f"e2e-bad-{TAG}@{DOMAIN}")
    record(
        sec,
        "sign-up with a bad name / age / department is refused",
        bad.status_code != 200,
        f"HTTP {bad.status_code}",
    )
    S["made_users"].append(STUDENT_EMAIL)  # deleted at the end whatever happens
    r = supa.sign_up_session(
        STUDENT_EMAIL,
        PASSWORD,
        {
            "account_type": "student",
            "full_name": "Check Student",
            "age": 21,
            "department": "cs",
        },
    )
    ok = r.status_code == 200 and bool(body(r).get("access_token"))
    need(sec, "sign up through Supabase → session", ok, f"HTTP {r.status_code}")
    supa.sign_out(r.json()["access_token"])

    token = supa.login(STUDENT_EMAIL, PASSWORD)
    st = Api(api_url, token)
    S["student"] = st
    me = body(st.get("/api/v1/me"))
    S["student_id"] = me.get("id")
    need(
        sec,
        "login → /me role student",
        me.get("role") == "student",
        f"role={me.get('role')}",
    )
    prof = body(st.get("/api/v1/me/profile"))
    record(
        sec,
        "profile has the sign-up age and department",
        prof.get("age") == 21 and prof.get("department") == "cs" and prof.get("complete"),
        f"{prof.get('age')} {prof.get('department')}",
    )
    r = st.patch(
        "/api/v1/me/profile", json={"full_name": "Check Student", "age": 99, "department": "cs"}
    )
    record(sec, "the backend refuses age 99", code_of(r) == "age_out_of_range", code_of(r))

    # M1: 10 questions from the 60, shown in Urdu
    ch = body(st.post("/api/v1/checkins/today"))
    qs = ch.get("questions", [])
    aid = ch.get("assessment_id")
    S["assessment_id"] = aid
    need(
        sec,
        "check-in: 10 questions, all 6 areas, Urdu text for each",
        len(qs) == 10
        and len({q["question_id"] for q in qs}) == 10
        and {q["area"] for q in qs} == set("ABCDEF")
        and all(q["text"].get("ur", "").strip() for q in qs),
        f"{len(qs)} questions, areas {sorted({q['area'] for q in qs})}",
    )

    # written answer in Urdu → the model suggests 1–5 → the student confirms it
    q1 = qs[0]["question_id"]
    sug = body(st.post(f"/api/v1/checkins/{aid}/answers/{q1}/suggest", json={"text": URDU_WRITTEN}))
    opt = sug.get("suggested_option")
    record(
        sec,
        "written answer (Urdu) → model suggests an option 1–5, no safety flag",
        opt in (1, 2, 3, 4, 5) and sug.get("safety_flag") is False,
        f"suggested={opt}",
    )
    answers = {q["question_id"]: (4 if i % 2 else 3) for i, q in enumerate(qs)}
    answers[q1] = opt if opt in (1, 2, 3, 4, 5) else 4
    bad = []
    for qid, value in answers.items():
        payload = {"option": value, "shown_language": "ur"}
        if qid == q1:
            payload["written_text"] = URDU_WRITTEN
        r = st.put(f"/api/v1/checkins/{aid}/answers/{qid}", json=payload)
        if r.status_code != 200:
            bad.append(f"{qid}:{r.status_code}")
    need(sec, "10 answers saved (shown in Urdu)", not bad, ", ".join(bad))

    # M2: typed diary (Urdu) → D from our model + topics
    r = st.post("/api/v1/diary", json={"text": URDU_DIARY, "language": "ur", "source": "text"})
    d = body(r)
    S["diary_text"] = URDU_DIARY
    record(
        sec,
        "typed diary (Urdu) → D score and topics, no safety flag",
        r.status_code in (200, 201)
        and d.get("d_score") is not None
        and bool(d.get("topics"))
        and d.get("safety_flag") is False,
        f"D={d.get('d_score')}, topics={d.get('topics')}",
    )

    res = body(st.post(f"/api/v1/checkins/{aid}/submit", json={}))
    raw = sum(v - 1 for v in answers.values())
    need(
        sec,
        "submit: Q = raw / 40 × 100 (PSS-10 method)",
        res.get("raw") == raw and abs(res.get("q_score", -1) - raw / 40 * 100) < 1e-9,
        f"raw={res.get('raw')}, Q={res.get('q_score')}",
    )

    # M3 habits
    day = ch["checkin_date"]
    h = body(st.put(f"/api/v1/habits/{day}", json=HABITS))
    record(
        sec,
        "habits saved → H from the habit curves",
        h.get("h_score") is not None and set(h.get("parts", {})) == {"sleep", "screen", "steps"},
        f"parts={h.get('parts')}, H={h.get('h_score')}",
    )

    # combined result + level by the fixed rules
    r = st.post(f"/api/v1/checkins/{aid}/result")
    out = body(r)
    w = out.get("weights_used", {})
    s = sum(w.get(k, 0) * (out.get(f"{k}_score") or 0) for k in "qdh")
    level = "high" if s >= 67.5 else "moderate" if s >= 35 else "low"
    S["result_id"] = out.get("result_id")
    S["final_score"] = out.get("final_score")
    S["level"] = out.get("level")
    need(
        sec,
        "result: S = 0.5Q + 0.3D + 0.2H, level Low / Moderate / High by the rules",
        r.status_code == 200
        and abs(w.get("q", 0) - 0.5) < 1e-9
        and abs(w.get("d", 0) - 0.3) < 1e-9
        and abs(w.get("h", 0) - 0.2) < 1e-9
        and abs(out.get("final_score", -1) - round(s, 2)) < 0.006
        and out.get("level") == level,
        f"Q={out.get('q_score')} D={out.get('d_score')} H={out.get('h_score')} → "
        f"S={out.get('final_score')} {out.get('level')}",
    )

    # M5: SHAP reasons in easy words, three languages, not a diagnosis
    ex = body(st.get(f"/api/v1/results/{S['result_id']}/explanation"))
    e = ex.get("explanation", {})
    pieces = e.get("pieces", [])
    diff = abs(
        sum(p["phi_exact"] for p in pieces)
        - (e.get("final_score_exact", 0) - e.get("reference", 0))
    )
    texts = (
        all_langs(e.get("headline_i18n"))
        and all_langs(e.get("not_diagnosis_i18n"))
        and e.get("reasons")
        and all(all_langs(x.get("text_i18n")) for x in e["reasons"])
    )
    words = [x["word"] for x in ex.get("diary_words", {}).get("words", [])]
    record(
        sec,
        "SHAP reasons: Σφ = S − reference, sentences in EN / UR / Roman, diary words",
        diff < 1e-6
        and bool(texts)
        and NOT_DIAGNOSIS in e.get("not_diagnosis_i18n", {}).get("en", ""),
        f"pieces={[p['key'] for p in pieces]}, top words={words[:4]}",
    )
    S["explanation"] = ex

    # M6: suggested content, then ratings
    sg = body(st.get("/api/v1/content/suggestions"))
    items = sg.get("items", [])
    record(
        sec,
        "suggested content follows the level",
        sg.get("level") == S["level"] and bool(items),
        f"level={sg.get('level')}, items={[i['item']['slug'] for i in items][:4]}",
    )
    r = st.post("/api/v1/breathing/rating", json={"before": 7, "after": 4})
    record(
        sec,
        "breathing exercise rating (before 7 → after 4) saved",
        r.status_code in (200, 201),
    )
    if items:
        cid = items[0]["item"]["id"]
        r1 = st.put(f"/api/v1/content/{cid}/favourite")
        r2 = st.post(f"/api/v1/content/{cid}/rating", json={"before": 6, "after": 3})
        record(
            sec,
            "favourite + rating of a suggested item",
            r1.status_code in (200, 204) and r2.status_code in (200, 201),
            f"{r1.status_code}/{r2.status_code}",
        )

    # M9: book counselor1
    cl = body(st.get("/api/v1/counselors"))
    c1 = next((c for c in cl if c.get("name") == "Test Counselor One"), None)
    need(sec, "counselor list shows the verified counselor1", c1 is not None)
    S["counselor1_id"] = c1.get("id") or c1.get("user_id")
    when = (datetime.now(UTC) + timedelta(days=3)).replace(
        hour=10, minute=0, second=0, microsecond=0
    )
    r = st.post(
        "/api/v1/appointments",
        json={
            "counselor_id": S["counselor1_id"],
            "starts_at": when.isoformat(),
            "session_type": "video",
        },
    )
    appt = body(r)
    S["appointment_id"] = appt.get("id")
    need(
        sec,
        "book counselor1 → pending request",
        r.status_code == 201 and appt.get("status") == "pending",
        f"status={appt.get('status')}, fee={appt.get('fee_pkr')}",
    )

    # logout → login again: everything still there, unchanged
    supa.sign_out(token)
    st.close()
    token = supa.login(STUDENT_EMAIL, PASSWORD)
    st = Api(api_url, token)
    S["student"] = st
    hist = body(st.get("/api/v1/checkins/history"))
    again = body(st.get(f"/api/v1/results/{S['result_id']}"))
    ex2 = body(st.get(f"/api/v1/results/{S['result_id']}/explanation"))
    mine = body(st.get("/api/v1/appointments"))
    record(
        sec,
        "logout → login again: history, result, SHAP and booking unchanged",
        isinstance(hist, list)
        and len(hist) == 1
        and again.get("final_score") == S["final_score"]
        and again.get("level") == S["level"]
        and ex2 == S["explanation"]
        and any(a.get("id") == S["appointment_id"] for a in mine),
        f"history={len(hist) if isinstance(hist, list) else hist}",
    )


# --------------------------------------------------------------------------- counselor


def counselor_flow(supa: Supa, api_url: str) -> None:
    sec = "Counselor"
    print("\nCounselor")
    email = f"counselor1@{DOMAIN}"
    co = Api(api_url, supa.login(email, TEST_PW[email]))
    S["counselor1"] = co
    st: Api = S["student"]
    sid = S["student_id"]
    me = body(co.get("/api/v1/me"))
    record(sec, "counselor1 login → /me role counselor", me.get("role") == "counselor")

    reqs = body(co.get("/api/v1/appointments"))
    seen = any(a.get("id") == S["appointment_id"] for a in reqs)
    link = f"https://meet.jit.si/mindease-e2e-{TAG}"
    r = co.post(
        f"/api/v1/appointments/{S['appointment_id']}/accept",
        json={"meeting_link": link},
    )
    a = body(r)
    need(
        sec,
        "sees the request and accepts it (meeting link)",
        seen and a.get("status") == "confirmed" and a.get("meeting_link") == link,
        f"status={a.get('status')}",
    )
    kinds = [n.get("kind") for n in body(st.get("/api/v1/notifications"))]
    record(sec, "the student is told it is confirmed", "appointment_confirmed" in kinds)

    before = co.get(f"/api/v1/counselor/students/{sid}/results")
    record(
        sec,
        "before consent: the student's results are closed",
        before.status_code in (403, 404),
        f"HTTP {before.status_code}",
    )
    r = st.put(f"/api/v1/consents/{S['counselor1_id']}", json={"active": True})
    need(sec, "student turns sharing on for counselor1", r.status_code == 200)
    listed = body(co.get("/api/v1/counselor/students"))
    shared = co.get(f"/api/v1/counselor/students/{sid}/results")
    rows = body(shared)
    text_leak = [
        k
        for row in (rows if isinstance(rows, list) else [])
        for k in row
        if k in ("text", "diary", "diary_text", "messages", "word_shap", "written_text")
    ]
    record(
        sec,
        "with consent: level and score by day (trend), no diary or chat",
        any(x.get("student_id") == sid for x in listed)
        and shared.status_code == 200
        and len(rows) == 1
        and rows[0].get("level") == S["level"]
        and rows[0].get("final_score") == S["final_score"]
        and not text_leak
        and S["diary_text"] not in shared.text,
        f"rows={len(rows) if isinstance(rows, list) else rows}, "
        f"level={rows[0].get('level') if rows else '-'}",
    )
    d = co.get("/api/v1/diary")
    record(
        sec,
        "counselor cannot open the diary route",
        d.status_code == 403,
        f"HTTP {d.status_code}",
    )

    r = co.post(
        "/api/v1/counselor/notes",
        json={
            "student_id": sid,
            "appointment_id": S["appointment_id"],
            "body": "E2E check note: talked about a study plan (made-up).",
        },
    )
    note = body(r)
    S["note_id"] = note.get("id")
    mine = body(co.get("/api/v1/counselor/notes", params={"student_id": sid}))
    record(
        sec,
        "private note written and listed for its author",
        r.status_code == 201 and any(n.get("id") == S["note_id"] for n in mine),
    )
    r = co.post(f"/api/v1/appointments/{S['appointment_id']}/complete")
    record(
        sec,
        "session marked completed",
        r.status_code == 200 and body(r).get("status") == "completed",
        f"HTTP {r.status_code} {body(r).get('status') or code_of(r)}",
    )

    # a new counselor signs up → waits for the admin
    S["made_users"].append(COUNSELOR_EMAIL)
    r = supa.sign_up_session(
        COUNSELOR_EMAIL,
        PASSWORD,
        {
            "account_type": "counselor",
            "full_name": "Check Counselor",
            "title": "Counselor (e2e check)",
            "fee_pkr": "0",
        },
    )
    need(sec, "new counselor signs up through Supabase", r.status_code == 200)
    pending = Api(api_url, r.json()["access_token"])
    S["pending"] = pending
    S["pending_id"] = body(pending.get("/api/v1/me")).get("id")
    prof = pending.get("/api/v1/counselor/profile")
    port = pending.get("/api/v1/counselor/students")
    record(
        sec,
        "pending counselor: profile opens, portal says 'waiting for approval'",
        prof.status_code == 200
        and body(prof).get("verified") is False
        and port.status_code == 403
        and code_of(port) == "counselor_not_verified",
        f"profile {prof.status_code}, portal {port.status_code} {code_of(port)}",
    )


# --------------------------------------------------------------------------- admin


def admin_flow(supa: Supa, api_url: str) -> None:
    sec = "Admin"
    print("\nAdmin")
    email = f"admin@{DOMAIN}"
    ad = Api(api_url, supa.login(email, TEST_PW[email]))
    S["admin"] = ad
    me = body(ad.get("/api/v1/me"))
    need(sec, "admin login → /me role admin", me.get("role") == "admin")

    ov = body(ad.get("/api/v1/admin/overview"))
    lv = body(ad.get("/api/v1/admin/level-totals", params={"days": 30}))
    act = body(ad.get("/api/v1/admin/active-by-day", params={"days": 30}))
    cs = body(ad.get("/api/v1/admin/content-stats"))
    shown_days = (
        sum(1 for x in act if x.get("students") is not None) if isinstance(act, list) else 0
    )
    shown_items = sum(1 for x in cs if x.get("views") is not None) if isinstance(cs, list) else 0
    record(
        sec,
        "dashboard counts (groups < 5 hidden, demo data fills them)",
        ov.get("min_group_size") == 3
        and isinstance(ov.get("students"), int)
        and all(lv.get(k) is not None for k in ("low", "moderate", "high")),
        f"students={ov.get('students')}, levels low/mod/high={lv.get('low')}/"
        f"{lv.get('moderate')}/{lv.get('high')}, days shown={shown_days}/30, "
        f"content items shown={shown_items}",
    )
    record(
        sec,
        "active students by day: all 30 days shown",
        shown_days == 30,
        f"{shown_days}/30",
    )

    accounts = body(ad.get("/api/v1/admin/accounts"))
    rows = accounts if isinstance(accounts, list) else accounts.get("items", [])
    mine = next((a for a in rows if a.get("email") == COUNSELOR_EMAIL), None)
    record(sec, "the waiting counselor is in the accounts list", mine is not None)
    r = ad.post(f"/api/v1/admin/accounts/{S['pending_id']}/approve")
    port = S["pending"].get("/api/v1/counselor/students")
    record(
        sec,
        "approve → the counselor portal opens",
        r.status_code == 200 and port.status_code == 200,
        f"approve {r.status_code}, portal {port.status_code}",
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
            "description": {"en": "Made-up item from the end-to-end check."},
            "body": {"en": "Take a short walk and drink some water."},
            "duration_minutes": 3,
            "target_levels": ["low", "moderate", "high"],
            "is_active": True,
        },
    )
    item = body(r)
    S["content_id"] = item.get("id")
    record(
        sec,
        "add content (EN / UR / Roman title)",
        r.status_code in (200, 201) and bool(S["content_id"]),
        f"HTTP {r.status_code} {code_of(r)}",
    )
    found = body(S["student"].get("/api/v1/content", params={"q": CONTENT_TITLE}))
    found = found if isinstance(found, list) else found.get("items", [])
    record(
        sec,
        "the new content appears for the student",
        any(x.get("id") == S["content_id"] for x in found),
        f"{len(found)} found",
    )


# --------------------------------------------------------------------------- security


def security_flow(supa: Supa, api_url: str) -> None:
    sec = "Security"
    print("\nSecurity")
    st: Api = S["student"]
    ad: Api = S["admin"]
    co: Api = S["counselor1"]
    sid, rid = S["student_id"], S["result_id"]

    paths = [
        ("GET", "/api/v1/counselor/students"),
        ("GET", "/api/v1/counselor/notes"),
        ("GET", f"/api/v1/counselor/students/{sid}/results"),
        ("GET", "/api/v1/admin/overview"),
        ("GET", "/api/v1/admin/accounts"),
        ("POST", "/api/v1/admin/content"),
    ]
    got = {p: (st.get(p) if m == "GET" else st.post(p, json={})).status_code for m, p in paths}
    record(
        sec,
        "student is refused on every counselor / admin route (403)",
        all(v == 403 for v in got.values()),
        ", ".join(f"{p.rsplit('/', 2)[-2]}/{p.rsplit('/', 1)[-1]}={v}" for p, v in got.items()),
    )

    # the student chats (demo / fake AI); the admin can never read it
    s = st.post("/api/v1/chat/sessions")
    chat_id = body(s).get("id")
    m = st.post(
        f"/api/v1/chat/sessions/{chat_id}/messages",
        json={
            "text": "Exams are close and I feel tired. Any study tips?",
            "language": "en",
        },
    )
    reply = body(m).get("reply") or {}
    record(
        sec,
        "student chat works (reply labelled AI-generated, demo provider)",
        s.status_code in (200, 201)
        and m.status_code in (200, 201)
        and reply.get("ai_generated") is True
        and bool(reply.get("content", "").strip()),
        f"session {s.status_code}, message {m.status_code}",
    )
    danger = body(
        st.post(
            f"/api/v1/chat/sessions/{chat_id}/messages",
            json={
                "text": "I can't take it anymore, I want to end my life.",
                "language": "en",
            },
        )
    )
    record(
        sec,
        "danger message in chat → help message first, text NOT sent to the AI",
        danger.get("show_help") is True and danger.get("reply") is None,
        f"show_help={danger.get('show_help')}, "
        f"reply={'none' if danger.get('reply') is None else 'sent'}",
    )
    checks = {
        "diary": ad.get("/api/v1/diary").status_code,
        "chat": ad.get("/api/v1/chat/sessions").status_code,
        "chat session": ad.get(f"/api/v1/chat/sessions/{chat_id}").status_code,
        "notes": ad.get("/api/v1/counselor/notes").status_code,
        "student results": ad.get(f"/api/v1/counselor/students/{sid}/results").status_code,
        "result": ad.get(f"/api/v1/results/{rid}").status_code,
        "explanation": ad.get(f"/api/v1/results/{rid}/explanation").status_code,
    }
    record(
        sec,
        "admin never reaches diary, chat, notes or one student's results",
        all(v in (403, 404) for v in checks.values()),
        ", ".join(f"{k}={v}" for k, v in checks.items()),
    )
    spec = httpx.get(f"{api_url}/openapi.json", timeout=30).json()
    admin_paths = [p for p in spec["paths"] if p.startswith("/api/v1/admin")]
    leaky = [p for p in admin_paths if any(w in p for w in ("diary", "chat", "note", "result"))]
    record(
        sec,
        "no admin API path for diary / chat / notes / results",
        not leaky,
        ", ".join(leaky),
    )

    # another student cannot read this student's result
    email = f"student2@{DOMAIN}"
    other = Api(api_url, supa.login(email, TEST_PW[email]))
    o1 = other.get(f"/api/v1/results/{rid}").status_code
    o2 = other.get(f"/api/v1/results/{rid}/explanation").status_code
    other.close()
    record(
        sec,
        "another student cannot open this result (RLS)",
        o1 in (403, 404) and o2 in (403, 404),
        f"{o1}/{o2}",
    )

    # consent: another counselor sees nothing; withdrawing closes it at once
    email = f"counselor2@{DOMAIN}"
    c2 = Api(api_url, supa.login(email, TEST_PW[email]))
    x = c2.get(f"/api/v1/counselor/students/{sid}/results").status_code
    notes2 = body(c2.get("/api/v1/counselor/notes"))
    c2.close()
    record(
        sec,
        "a counselor without consent sees nothing; another counselor's note stays private",
        x in (403, 404) and not any(n.get("id") == S.get("note_id") for n in notes2),
        f"results HTTP {x}",
    )
    r = st.put(f"/api/v1/consents/{S['counselor1_id']}", json={"active": False})
    after = co.get(f"/api/v1/counselor/students/{sid}/results").status_code
    record(
        sec,
        "consent withdrawn → counselor1 is closed out at once",
        r.status_code == 200 and after in (403, 404),
        f"HTTP {after}",
    )
    record(
        sec,
        "no token → 401",
        httpx.get(f"{api_url}/api/v1/checkins/today", timeout=30).status_code == 401,
    )


# --------------------------------------------------------------------------- cleanup


async def confirm_email(seed_url: str, email: str) -> None:
    """Marks a test account's email as confirmed (only accounts this check made)."""
    if email not in S["made_users"] and not email.startswith("e2e-"):
        raise Abort(f"refusing to confirm {email}")
    conn = await asyncpg.connect(**_pg_params(seed_url), statement_cache_size=0)
    try:
        await conn.execute(
            "update auth.users set email_confirmed_at = coalesce(email_confirmed_at, now()) "
            "where email = $1",
            email,
        )
    finally:
        await conn.close()


async def cleanup(seed_url: str) -> str:
    conn = await asyncpg.connect(**_pg_params(seed_url), statement_cache_size=0)
    try:
        async with conn.transaction():
            ids = [uuid.UUID(x) for x in (S.get("student_id"), S.get("pending_id")) if x]
            if S.get("appointment_id"):
                await conn.execute(
                    "delete from app.notifications where data ->> 'appointment_id' = $1",
                    S["appointment_id"],
                )
            await conn.execute(
                "delete from app.activity_log where actor_id = any($1::uuid[]) "
                "or target_id = any($1::uuid[]) or target_id = $2 or target_id = $3",
                ids,
                uuid.UUID(S["content_id"]) if S.get("content_id") else None,
                uuid.UUID(S["appointment_id"]) if S.get("appointment_id") else None,
            )
            if S.get("content_id"):
                await conn.execute(
                    "delete from app.content_items where id = $1",
                    uuid.UUID(S["content_id"]),
                )
            n = await conn.execute(
                "delete from auth.users where email = any($1::text[])", S["made_users"]
            )
            left = await conn.fetchval(
                "select (select count(*) from app.users where email = any($1::text[])) + "
                "(select count(*) from app.content_items where slug = $2)",
                S["made_users"],
                CONTENT_SLUG,
            )
    finally:
        await conn.close()
    return f"{n.split()[-1]} accounts deleted, {left} rows left"


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--api", default="http://localhost:8000")
    api_url = ap.parse_args().api.rstrip("/")
    url, key, seed = _settings()
    S["made_users"] = []
    S["seed"] = seed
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
        for flow in (student_flow, counselor_flow, admin_flow, security_flow):
            try:
                flow(supa, api_url)
            except Abort as exc:
                record(flow.__name__, "stopped early", False, str(exc))
            except Exception as exc:  # a bug in a step: show it, go on to cleanup
                traceback.print_exc()
                record(
                    flow.__name__,
                    "unexpected error",
                    False,
                    f"{type(exc).__name__}: {exc}",
                )
        for k in ("student", "counselor1", "pending", "admin"):
            if S.get(k):
                S[k].close()
    try:
        record(
            "Cleanup",
            "everything the check made is deleted",
            True,
            asyncio.run(cleanup(seed)),
        )
    except Exception as exc:
        record("Cleanup", "everything the check made is deleted", False, str(exc))
    left = RESULTS[-1][3]
    if RESULTS[-1][2] == "PASS" and not left.endswith(" 0 rows left"):
        RESULTS[-1] = ("Cleanup", RESULTS[-1][1], "FAIL", left)

    w = max(len(n) for _, n, _, _ in RESULTS)
    print("\n" + "=" * (w + 22))
    print(f"{'Section':<10}  {'Result':<6}  Check")
    print("-" * (w + 22))
    for sec, name, status, _ in RESULTS:
        print(f"{sec:<10}  {status:<6}  {name}")
    print("=" * (w + 22))
    fails = sum(s == "FAIL" for _, _, s, _ in RESULTS)
    print(f"{len(RESULTS) - fails} PASS, {fails} FAIL")
    return 1 if fails else 0


if __name__ == "__main__":
    raise SystemExit(main())
