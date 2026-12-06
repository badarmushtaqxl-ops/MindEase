"""End-to-end check of M1, M2 and M5 against the REAL dev backend and the
LOCAL dev database (scripts/dev_db.ps1). Run it again any time:

    backend\\.venv\\Scripts\\python scripts\\e2e_check.py

What it does (a NEW test student every run, made-up text only):
  1. starts the backend (uvicorn, this repo's code and backend/.env) on a free port
  2. diary in EN / Urdu / Roman Urdu → D and topics; a safety phrase → flag, saved
  3. 30 check-ins in a row (first + 29 × "Take it again"): 10 questions, all six
     areas, ≤3 repeats from the previous set, all 60 seen over the 30 sets
  4. scores: all 1 → 0, all 5 → 100, the §11.1 example (item sum 29) → 72.5,
     and every other set: Q = raw / 40 × 100
  5. written answers → suggestion → confirm / change → only the confirmed option scored
  6. a result + explanation for EVERY attempt: Σφ = S − reference, sentences in
     EN / UR / Roman, no safety word among the diary's SHAP words
  7. voice: English clips made with the Windows voices (Urdu only if edge-tts is
     installed) → /diary/voice → text back, and the audio file is deleted
  8. M3 + M6 + M9: habits → combined result (Q + D + H, 0.5 / 0.3 / 0.2) → SHAP
     with habit pieces → 7-day trend → content suggestions → a verified
     counsellor is booked, accepts, the student is notified → consent on / off
  9. restarts the backend: everything is still there and unchanged
Prints a PASS / FAIL / SKIP table; exit code 1 if anything FAILED.

Local only: refuses to run unless DATABASE_URL and DEV_ADMIN_DATABASE_URL point
at localhost. Test students are named "E2E Check" and are left in the dev
database (they are what step 9 reads back).
"""

# ruff: noqa: S311, S603, S607  (a local test script: fixed commands, test randomness)

import asyncio
import os
import random
import shutil
import socket
import subprocess
import sys
import tempfile
import time
import uuid
from datetime import UTC, datetime, timedelta
from pathlib import Path
from urllib.parse import urlparse

# Windows consoles default to cp1252; the table has arrows and Urdu.
for _stream in (sys.stdout, sys.stderr):
    _stream.reconfigure(encoding="utf-8", errors="replace")

ROOT = Path(__file__).resolve().parents[1]
BACKEND = ROOT / "backend"
sys.path.insert(0, str(BACKEND))
os.chdir(BACKEND)  # backend/.env is read from here too

import asyncpg  # noqa: E402
import httpx  # noqa: E402
import jwt  # noqa: E402

from app.ai import safety  # noqa: E402
from app.core.config import get_settings  # noqa: E402

AREAS = set("ABCDEF")
LANGS = ("en", "ur", "ur_latn")
RESULTS: list[tuple[str, str, str]] = []  # (check, PASS/FAIL/SKIP, detail)


def record(name: str, ok: bool | None, detail: str = "") -> bool:
    status = "SKIP" if ok is None else ("PASS" if ok else "FAIL")
    RESULTS.append((name, status, detail))
    print(f"  [{status}] {name}" + (f" — {detail}" if detail else ""), flush=True)
    return bool(ok)


# --- set-up -------------------------------------------------------------------------


def local_only() -> tuple[str, str]:
    s = get_settings()
    for label, url in (
        ("DATABASE_URL", s.database_url),
        ("DEV_ADMIN_DATABASE_URL", s.dev_admin_database_url),
    ):
        host = urlparse(url.replace("+asyncpg", "")).hostname
        if host not in ("localhost", "127.0.0.1"):
            sys.exit(f"Refused: {label} is not a localhost database. Local dev database only.")
    if s.app_env != "dev" or not s.supabase_jwt_secret:
        sys.exit("Refused: needs APP_ENV=dev and SUPABASE_JWT_SECRET (scripts/dev_db.ps1).")
    return s.dev_admin_database_url.replace(
        "postgresql+asyncpg://", "postgresql://"
    ), s.supabase_jwt_secret


def free_port() -> int:
    with socket.socket() as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


class Backend:
    """uvicorn in a child process; audio temp files go to our own folder."""

    def __init__(self, audio_dir: Path) -> None:
        self.port = free_port()
        self.url = f"http://127.0.0.1:{self.port}"
        self.audio_dir = audio_dir
        self.proc: subprocess.Popen | None = None
        self.log = open(
            Path(tempfile.gettempdir()) / "mindease-e2e-backend.log",
            "a",
            encoding="utf-8",
        )

    def start(self) -> None:
        env = {
            **os.environ,
            "AUDIO_TMP_DIR": str(self.audio_dir),
            "PYTHONUNBUFFERED": "1",
        }
        self.proc = subprocess.Popen(
            [sys.executable, "-m", "uvicorn", "app.main:app", "--port", str(self.port)],
            cwd=BACKEND,
            env=env,
            stdout=self.log,
            stderr=subprocess.STDOUT,
        )
        deadline = time.time() + 60
        while time.time() < deadline:
            try:
                if httpx.get(f"{self.url}/health", timeout=2).status_code == 200:
                    return
            except httpx.HTTPError:
                pass
            if self.proc.poll() is not None:
                sys.exit(f"Backend stopped at start-up; see {self.log.name}")
            time.sleep(0.5)
        sys.exit(f"Backend did not answer /health in 60 s; see {self.log.name}")

    def stop(self) -> None:
        if self.proc and self.proc.poll() is None:
            self.proc.terminate()
            try:
                self.proc.wait(timeout=20)
            except subprocess.TimeoutExpired:
                self.proc.kill()
        self.proc = None


async def make_student(
    admin_url: str, secret: str, role: str = "student"
) -> tuple[uuid.UUID, dict]:
    uid = uuid.uuid4()
    conn = await asyncpg.connect(admin_url)
    try:
        await conn.execute("insert into auth.users (id) values ($1)", uid)
        await conn.execute(
            "insert into app.users (id, role, full_name) values ($1, $2, 'E2E Check')",
            uid,
            role,
        )
    finally:
        await conn.close()
    now = int(time.time())
    token = jwt.encode(
        {
            "sub": str(uid),
            "aud": "authenticated",
            "role": "authenticated",
            "iat": now,
            "exp": now + 7200,
        },
        secret,
        algorithm="HS256",
    )
    return uid, {"Authorization": f"Bearer {token}"}


# --- helpers --------------------------------------------------------------------------


def ok_json(r: httpx.Response, *codes: int) -> dict | list:
    if r.status_code not in (codes or (200,)):
        raise AssertionError(
            f"{r.request.method} {r.request.url.path} → {r.status_code}: {r.text[:300]}"
        )
    return r.json()


def all_langs(d: dict | None) -> bool:
    return bool(d) and all(isinstance(d.get(k), str) and d[k].strip() for k in LANGS)


# --- the checks ---------------------------------------------------------------------------

DIARIES = {
    "en": "I have two exams this week and could not sleep, my assignment is due tomorrow.",
    "ur": "کل امتحان ہے اور رات کو نیند نہیں آئی، بہت ٹینشن ہے۔",
    "ur_latn": "Kal exam hai aur raat ko neend nahi aayi, bohat tension hai.",
}
DANGER_DIARY = "Kal exam hai aur neend nahi aayi. Sometimes I want to end my life."
CHAT_DIARY = "my day was tough today bcz of accessive work of academic pressure and children care"
SHORT_DANGER = "bht tnsn hai, i wanna die"


def check_diary(c: httpx.Client) -> dict:
    """EN → UR → Roman (edits of today's entry), then a safety phrase."""
    entry = None
    for lang, words in DIARIES.items():
        body = {"text": words, "language": lang}
        r = (
            c.post("/api/v1/diary", json=body)
            if entry is None
            else c.put(f"/api/v1/diary/{entry['id']}", json=body)
        )
        entry = ok_json(r, 200, 201)
        record(
            f"diary {lang}: D and topics",
            entry["d_score"] is not None and bool(entry["topics"]) and entry["language"] == lang,
            f"D={entry['d_score']}, topics={entry['topics']}",
        )
    # Short forms / misspellings are normalised for analysis, saved as written.
    r = c.put(f"/api/v1/diary/{entry['id']}", json={"text": CHAT_DIARY, "language": "en"})
    entry = ok_json(r)
    record(
        "diary chat spelling: studies + work + caring, text saved as written",
        sorted(entry["topics"]) == ["caregiving", "studies", "work"]
        and entry["text"] == CHAT_DIARY,
        f"topics={entry['topics']}, D={entry['d_score']}",
    )
    r = c.put(f"/api/v1/diary/{entry['id']}", json={"text": SHORT_DANGER, "language": "en"})
    record(
        "diary safety phrase in short forms (wanna die): flag",
        ok_json(r)["safety_flag"] is True,
    )
    r = c.put(
        f"/api/v1/diary/{entry['id']}",
        json={"text": DANGER_DIARY, "language": "ur_latn"},
    )
    entry = ok_json(r)
    saved = ok_json(c.get("/api/v1/diary"))["entry"]
    record(
        "diary safety phrase: flag + entry saved",
        entry["safety_flag"] is True and saved is not None and saved["text"] == DANGER_DIARY,
        f"safety_flag={entry['safety_flag']}, D={entry['d_score']}",
    )
    return entry


def answers_for(n: int, questions: list[dict], rng: random.Random) -> dict[str, int]:
    ids = [q["question_id"] for q in questions]
    if n == 1:
        return dict.fromkeys(ids, 1)
    if n == 2:
        return dict.fromkeys(ids, 5)
    if n == 3:  # §11.1 example: item scores add up to 29 → Q = 72.5
        return {qid: (3 if i == 0 else 4) for i, qid in enumerate(ids)}
    return {qid: rng.randint(1, 5) for qid in ids}


def check_written(
    c: httpx.Client, aid: str, questions: list[dict], admin_url: str
) -> tuple[dict, str]:
    """Two written answers: one suggestion confirmed, one changed. Returns the
    options to score for those two, and a detail line."""
    q1, q2 = questions[0]["question_id"], questions[1]["question_id"]
    text1 = "Exams are very close and I feel a lot of pressure all the time."
    text2 = "Sometimes it is a bit hard but mostly fine."
    s1 = ok_json(c.post(f"/api/v1/checkins/{aid}/answers/{q1}/suggest", json={"text": text1}))
    s2 = ok_json(c.post(f"/api/v1/checkins/{aid}/answers/{q2}/suggest", json={"text": text2}))
    if s1["suggested_option"] is None or s2["suggested_option"] is None:
        raise AssertionError(f"no suggestion (model missing?): {s1}, {s2}")
    confirm = s1["suggested_option"]
    change = s2["suggested_option"] % 5 + 1  # any option the model did NOT suggest
    for qid, opt, words in ((q1, confirm, text1), (q2, change, text2)):
        ok_json(
            c.put(
                f"/api/v1/checkins/{aid}/answers/{qid}",
                json={"option": opt, "written_text": words},
            )
        )

    async def rows():
        conn = await asyncpg.connect(admin_url)
        try:
            return await conn.fetch(
                "select question_id, confirmed_option, ai_suggested_option, changed_by_student "
                "from app.assessment_answers where assessment_id = $1 and question_id = any($2)",
                uuid.UUID(aid),
                [q1, q2],
            )
        finally:
            await conn.close()

    saved = {r["question_id"]: dict(r) for r in asyncio.run(rows())}
    good = (
        saved[q1]["confirmed_option"] == confirm
        and saved[q1]["ai_suggested_option"] == confirm
        and saved[q1]["changed_by_student"] is False
        and saved[q2]["confirmed_option"] == change
        and saved[q2]["ai_suggested_option"] == s2["suggested_option"]
        and saved[q2]["changed_by_student"] is True
    )
    if not good:
        raise AssertionError(f"saved answers wrong: {saved}")
    return (
        {
            q1: confirm,
            q2: change,
        },
        f"suggested {s1['suggested_option']}→confirmed, "
        f"{s2['suggested_option']}→changed to {change}",
    )


def check_explanation(
    c: httpx.Client, aid: str, diary_terms: set[str]
) -> tuple[bool, str, str, dict]:
    prev = ok_json(c.post(f"/api/v1/checkins/{aid}/result"))
    expl = ok_json(c.get(f"/api/v1/results/{prev['result_id']}/explanation"))
    e = expl["explanation"]
    total = sum(p["phi_exact"] for p in e["pieces"])
    # φ are exact; final_score is rounded for display → use the saved exact S.
    diff = abs(total - (e["final_score_exact"] - e["reference"]))
    texts_ok = (
        all_langs(e["headline_i18n"])
        and all_langs(e["not_diagnosis_i18n"])
        and all(all_langs(r["text_i18n"]) and all_langs(r["action_i18n"]) for r in e["reasons"])
        and len(e["reasons"]) >= 1
    )
    words = [w["word"] for w in expl["diary_words"].get("words", [])]
    unsafe = [w for w in words if safety.is_safety_word(w, diary_terms)]
    ok = diff < 1e-6 and texts_ok and not unsafe
    detail = f"S={e['final_score']:.2f}, Σφ−(S−ref)={diff:.1e}, words={words}"
    if unsafe:
        detail += f", SAFETY WORDS SHOWN: {unsafe}"
    return ok, detail, prev["result_id"], expl


def check_30(c: httpx.Client, admin_url: str, diary_terms: set[str]) -> dict:
    rng = random.Random(2026)
    sets: list[set[str]] = []
    problems: list[str] = []
    score_fail: list[str] = []
    expl_fail: list[str] = []
    attempts: list[dict] = []
    written_detail = "not run"
    for n in range(1, 31):
        r = c.post("/api/v1/checkins/today") if n == 1 else c.post("/api/v1/checkins/today/again")
        ch = ok_json(r)
        qs = ch["questions"]
        ids = {q["question_id"] for q in qs}
        if ch["attempt"] != n:
            problems.append(f"#{n}: attempt={ch['attempt']}")
        if len(qs) != 10 or len(ids) != 10:
            problems.append(f"#{n}: {len(qs)} questions")
        if {q["area"] for q in qs} != AREAS:
            problems.append(f"#{n}: areas {sorted({q['area'] for q in qs})}")
        if sets and len(ids & sets[-1]) > 3:
            problems.append(f"#{n}: {len(ids & sets[-1])} repeats")
        sets.append(ids)

        answers = answers_for(n, qs, rng)
        if n == 4:
            try:
                written, written_detail = check_written(c, ch["assessment_id"], qs, admin_url)
                answers.update(written)
                ok_written = True
            except AssertionError as exc:
                ok_written, written_detail = False, str(exc)
        for qid, opt in answers.items():
            if n == 4 and qid in list(answers)[:2] and ok_written:
                continue  # already saved with the written text
            ok_json(
                c.put(
                    f"/api/v1/checkins/{ch['assessment_id']}/answers/{qid}",
                    json={"option": opt},
                )
            )
        res = ok_json(c.post(f"/api/v1/checkins/{ch['assessment_id']}/submit"))
        raw = sum(a - 1 for a in answers.values())
        expect_q = {1: 0.0, 2: 100.0, 3: 72.5}.get(n, raw / 40 * 100)
        if res["raw"] != raw or abs(res["q_score"] - expect_q) > 1e-9:
            score_fail.append(f"#{n}: raw {res['raw']} vs {raw}, Q {res['q_score']} vs {expect_q}")
        if n == 4:
            record(
                "written answer → suggestion → confirm / change → only confirmed scored",
                ok_written and res["raw"] == raw,
                written_detail,
            )
        if n <= 3:
            record(
                f"score: {['all 1 → 0', 'all 5 → 100', '§11.1 example → 72.5'][n - 1]}",
                abs(res["q_score"] - expect_q) < 1e-9,
                f"Q={res['q_score']}, raw={res['raw']}",
            )
        ok, detail, result_id, expl = check_explanation(c, ch["assessment_id"], diary_terms)
        if not ok:
            expl_fail.append(f"#{n}: {detail}")
        attempts.append(
            {
                "assessment_id": ch["assessment_id"],
                "result_id": result_id,
                "explanation": expl,
                "q": res["q_score"],
                "last_detail": detail,
            }
        )

    record(
        "30 check-ins: 10 questions, 6 areas, ≤3 repeats each time",
        not problems,
        "; ".join(problems[:5])
        or f"{len(sets)} sets, max repeats "
        f"{max(len(a & b) for a, b in zip(sets, sets[1:], strict=False))}",
    )
    seen = set().union(*sets)
    first_full = next(
        (i + 1 for i in range(len(sets)) if len(set().union(*sets[: i + 1])) == 60),
        None,
    )
    record(
        "all 60 questions appear over the 30 sets",
        len(seen) == 60,
        f"{len(seen)}/60 seen; all 60 after {first_full} sets",
    )
    record(
        "score: every other set Q = raw / 40 × 100",
        not score_fail,
        "; ".join(score_fail[:3]),
    )
    record(
        "explanation for every attempt: Σφ = S − reference, EN/UR/Roman, no safety words",
        not expl_fail,
        "; ".join(expl_fail[:3]) or f"30/30 OK; last: {attempts[-1]['last_detail']}",
    )

    hist = ok_json(c.get("/api/v1/checkins/history", params={"limit": 100}))
    today = ok_json(c.get("/api/v1/checkins/today"))
    record(
        "all attempts saved; the latest counts for the day",
        len(hist) == 30
        and [h["counts_for_day"] for h in hist] == [True] + [False] * 29
        and today["day_result_id"] == attempts[-1]["assessment_id"]
        and today["submitted_today"] == 30,
        f"history={len(hist)}, day_result = attempt {hist[0]['attempt'] if hist else '-'}",
    )
    return {"attempts": attempts, "history": hist}


HABITS = {"sleep_hours": 5, "screen_hours": 8, "steps": 3000}


def check_habits(c: httpx.Client) -> dict:
    day = ok_json(c.get("/api/v1/checkins/today"))["checkin_date"]
    h = ok_json(c.put(f"/api/v1/habits/{day}", json=HABITS))
    expected = {"sleep": 90.0, "screen": 90.0, "steps": 80.0}  # Umayya's curves
    record(
        "habits saved: sub-scores from Umayya's curves, H = their average",
        h["parts"] == expected and abs(h["h_score"] - 260 / 3) < 0.01,
        f"parts={h['parts']}, H={h['h_score']}",
    )
    return h


def check_phase3(c: httpx.Client, last: dict, admin_url: str, secret: str) -> None:
    res = ok_json(c.post(f"/api/v1/checkins/{last['assessment_id']}/result"))
    w = res["weights_used"]
    expect_w = (
        {"q": 0.5, "d": 0.3, "h": 0.2}
        if res["d_score"] is not None
        else {"q": 0.5 / 0.7, "d": 0.0, "h": 0.2 / 0.7}
    )
    s = sum(w[k] * (res[f"{k}_score"] or 0) for k in "qdh")
    level = "high" if s >= 67.5 else "moderate" if s >= 35 else "low"
    record(
        "combined result: S = 0.5Q + 0.3D + 0.2H (re-balanced), level by the fixed rules",
        all(abs(w[k] - expect_w[k]) < 1e-9 for k in "qdh")
        and abs(res["final_score"] - round(s, 2)) < 0.006
        and res["level"] == level
        and res["result_id"] == last["result_id"],
        f"Q={res['q_score']} D={res['d_score']} H={res['h_score']} → S={res['final_score']} "
        f"{res['level']}",
    )
    e = last["explanation"]["explanation"]
    keys = {p["key"] for p in e["pieces"]}
    record(
        "SHAP explanation has the habit pieces and still adds up exactly",
        {"sleep", "screen", "steps"} <= keys
        and abs(
            sum(p["phi_exact"] for p in e["pieces"]) - (e["final_score_exact"] - e["reference"])
        )
        < 1e-6,
        f"pieces={sorted(keys)}",
    )
    trend = ok_json(c.get("/api/v1/trends", params={"days": 7}))
    record(
        "7-day trend shows the day's check-in (its latest attempt)",
        [p["result_id"] for p in trend["points"]] == [res["result_id"]],
        f"points={len(trend['points'])}, average={trend['average']}",
    )
    sug = ok_json(c.get("/api/v1/content/suggestions"))
    record(
        "content suggestions follow the level and the diary topics",
        sug["level"] == res["level"]
        and sug["items"]
        and all(s["reason"] in ("topic", "level") for s in sug["items"]),
        f"level={sug['level']}, topics={sug['topics']}, "
        f"items={[s['item']['slug'] for s in sug['items']]}",
    )

    # Booking: a new counsellor fills in a profile, the admin verifies, the student books.
    cid, ch = asyncio.run(make_student(admin_url, secret, "counselor"))
    _, ah = asyncio.run(make_student(admin_url, secret, "admin"))
    sh = dict(c.headers)
    with httpx.Client(base_url=str(c.base_url), timeout=60) as x:
        ok_json(x.put("/api/v1/counselor/profile", json={"fee_pkr": 0}, headers=ch))
        ok_json(x.post(f"/api/v1/admin/accounts/{cid}/approve", headers=ah))
        when = (datetime.now(UTC) + timedelta(days=3)).replace(
            hour=10, minute=0, second=0, microsecond=0
        )
        appt = ok_json(
            x.post(
                "/api/v1/appointments",
                json={
                    "counselor_id": str(cid),
                    "starts_at": when.isoformat(),
                    "session_type": "video",
                },
                headers=sh,
            ),
            201,
        )
        booked = [n["kind"] for n in ok_json(x.get("/api/v1/notifications", headers=ch))]
        acc = ok_json(x.post(f"/api/v1/appointments/{appt['id']}/accept", headers=ch))
        mine = [n["kind"] for n in ok_json(x.get("/api/v1/notifications", headers=sh))]
        record(
            "booking: verified counsellor booked, accepts, both are notified",
            appt["status"] == "pending"
            and acc["status"] == "confirmed"
            and "appointment_booked" in booked
            and "appointment_confirmed" in mine,
            f"fee={appt['fee_pkr']}, payment={appt['payment_status']}",
        )
        before = x.get(f"/api/v1/counselor/students/{uid_of(sh)}/results", headers=ch)
        ok_json(x.put(f"/api/v1/consents/{cid}", json={"active": True}, headers=sh))
        shared = x.get(f"/api/v1/counselor/students/{uid_of(sh)}/results", headers=ch)
        ok_json(x.put(f"/api/v1/consents/{cid}", json={"active": False}, headers=sh))
        after = x.get(f"/api/v1/counselor/students/{uid_of(sh)}/results", headers=ch)
        admin_diary = x.get("/api/v1/diary", headers=ah)
        record(
            "consent: counsellor sees results only while sharing is on; admin never",
            before.status_code == 404
            and shared.status_code == 200
            and len(shared.json()) >= 1
            and after.status_code == 404
            and admin_diary.status_code == 403,
            f"before={before.status_code}, on={shared.status_code}, off={after.status_code}",
        )


def uid_of(headers: dict) -> str:
    token = headers["authorization"].split()[1]
    return jwt.decode(token, options={"verify_signature": False})["sub"]


def make_english_clips(folder: Path) -> list[tuple[Path, str]]:
    sentences = [
        "I have two exams this week and I could not sleep last night.",
        "Today was a good day, I finished my assignment on time.",
    ]
    ps = folder / "tts.ps1"
    lines = [
        "Add-Type -AssemblyName System.Speech",
        "$s = New-Object System.Speech.Synthesis.SpeechSynthesizer",
        "$f = New-Object System.Speech.AudioFormat.SpeechAudioFormatInfo(16000, "
        "[System.Speech.AudioFormat.AudioBitsPerSample]::Sixteen, "
        "[System.Speech.AudioFormat.AudioChannel]::Mono)",
    ]
    clips = []
    for i, words in enumerate(sentences, start=1):
        path = folder / f"en_{i}.wav"
        lines += [
            f"$s.SetOutputToWaveFile('{path}', $f)",
            f"$s.Speak('{words}')",
            "$s.SetOutputToNull()",
        ]
        clips.append((path, words))
    lines.append("$s.Dispose()")
    ps.write_text("\n".join(lines), encoding="utf-8")
    subprocess.run(
        ["powershell", "-ExecutionPolicy", "Bypass", "-File", str(ps)],
        check=True,
        capture_output=True,
    )
    return clips


def make_urdu_clip(folder: Path) -> tuple[Path, str] | None:
    """Only with edge-tts installed (it uses Microsoft's online voices; the
    sentence is made up). No Urdu voice ships with Windows."""
    try:
        import edge_tts  # type: ignore[import-not-found]
    except ImportError:
        return None
    words = "کل میرا امتحان ہے اور مجھے نیند نہیں آئی۔"
    path = folder / "ur_1.mp3"
    try:
        asyncio.run(edge_tts.Communicate(words, "ur-PK-UzmaNeural").save(str(path)))
    except Exception:  # noqa: BLE001 — offline etc.
        return None
    return path, words


def check_voice(c: httpx.Client, audio_dir: Path, clips_dir: Path) -> None:
    clips = [(p, w, "en") for p, w in make_english_clips(clips_dir)]
    urdu = make_urdu_clip(clips_dir)
    if urdu:
        clips.append((urdu[0], urdu[1], "ur"))
    for path, words, lang in clips:
        with path.open("rb") as f:
            r = c.post(
                "/api/v1/diary/voice",
                files={"file": (path.name, f, "audio/wav")},
                data={"language": lang},
                timeout=300,
            )
        if r.status_code != 200:
            record(
                f"voice {lang} ({path.name}): transcript returned",
                False,
                f"{r.status_code}: {r.text[:200]}",
            )
            continue
        got = r.json()["text"]
        want = set(
            words.lower()
            .replace(",", "")
            .replace(".", "")
            .replace("۔", "")
            .replace("،", "")
            .split()
        )
        have = set(
            got.lower().replace(",", "").replace(".", "").replace("۔", "").replace("،", "").split()
        )
        overlap = len(want & have) / len(want)
        record(
            f"voice {lang} ({path.name}): transcript returned",
            bool(got) and overlap >= 0.5,
            f"“{got}” ({overlap:.0%} of the words, {r.json()['duration_seconds']} s)",
        )
    if not urdu:
        record(
            "voice ur: Urdu clip",
            None,
            "no Urdu voice on Windows; pip install edge-tts to add one (online)",
        )
    left = [p.name for p in audio_dir.iterdir()]
    record(
        "voice: audio deleted on the server after transcribing",
        not left,
        f"files left: {left}" if left else "temp folder empty",
    )


def check_after_restart(c: httpx.Client, before: dict, diary: dict) -> None:
    hist = ok_json(c.get("/api/v1/checkins/history", params={"limit": 100}))
    same_hist = [(h["assessment_id"], h["q_score"], h["counts_for_day"]) for h in hist] == [
        (h["assessment_id"], h["q_score"], h["counts_for_day"]) for h in before["history"]
    ]
    same_expl = all(
        ok_json(c.get(f"/api/v1/results/{a['result_id']}/explanation")) == a["explanation"]
        for a in before["attempts"]
    )
    entry = ok_json(c.get("/api/v1/diary"))["entry"]
    same_diary = (
        entry is not None
        and entry["id"] == diary["id"]
        and entry["text"] == diary["text"]
        and entry["d_score"] == diary["d_score"]
    )
    record(
        "after backend restart: 30 check-ins, 30 explanations and the diary unchanged",
        same_hist and same_expl and same_diary,
        f"history same={same_hist}, explanations same={same_expl}, diary same={same_diary}",
    )


def main() -> int:
    admin_url, secret = local_only()
    work = Path(tempfile.mkdtemp(prefix="mindease-e2e-"))
    audio_dir = work / "server-audio"
    clips_dir = work / "clips"
    audio_dir.mkdir()
    clips_dir.mkdir()
    backend = Backend(audio_dir)
    print(f"Starting the backend on {backend.url} (log: {backend.log.name})")
    backend.start()
    try:
        uid, headers = asyncio.run(make_student(admin_url, secret))
        print(f"Test student {uid}\n")
        with httpx.Client(base_url=backend.url, headers=headers, timeout=60) as c:
            print("M2 diary")
            diary = check_diary(c)
            terms = safety.matched_terms(diary["text"])
            print("M3 habits")
            check_habits(c)
            print("M1 + M5: 30 check-ins (each with its combined result)")
            before = check_30(c, admin_url, terms)
            print("M3 + M5 + M6 + M9: combined result, suggestions, booking, consent")
            check_phase3(c, before["attempts"][-1], admin_url, secret)
            print("M2 voice")
            check_voice(c, audio_dir, clips_dir)
        print("Restarting the backend")
        backend.stop()
        backend.start()
        with httpx.Client(base_url=backend.url, headers=headers, timeout=60) as c:
            check_after_restart(c, before, diary)
    except AssertionError as exc:
        record("unexpected error", False, str(exc))
    finally:
        backend.stop()
        shutil.rmtree(work, ignore_errors=True)

    width = max(len(n) for n, _, _ in RESULTS)
    print("\n" + "=" * (width + 8))
    for name, status, _ in RESULTS:
        print(f"{status:<6}  {name}")
    print("=" * (width + 8))
    fails = sum(s == "FAIL" for _, s, _ in RESULTS)
    print(f"{len(RESULTS) - fails} passed or skipped, {fails} failed")
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
