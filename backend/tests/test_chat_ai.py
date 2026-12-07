"""M7 chatbot without a database: the AI adapter, prompts, redaction, the reply
check, and the order of steps in the service (safety first). Made-up text only."""

import json
import uuid
from datetime import UTC, datetime

import httpx
import pytest

from app.ai import prompts, reply_check
from app.ai.provider import (
    FAKE_REPLIES as FAKE_TEXT,
)
from app.ai.provider import (
    AIUnavailable,
    ChatReply,
    FakeProvider,
    GeminiProvider,
    Msg,
    get_provider,
    parse_reply,
)
from app.ai.redaction import redact
from app.core.deps import CurrentUser
from app.core.errors import AppError
from app.modules.chat import service

# --- fake provider ---------------------------------------------------------------


async def test_fake_provider_answers_in_the_asked_language_and_records_calls():
    fake = FakeProvider()
    for lang in ("en", "ur", "ur_latn"):
        r = await fake.chat(prompts.chat_system(lang, None), [], "kal exam hai")
        assert r.text == FAKE_TEXT[lang]
        assert r.suggest_counselor is False and r.safety_flag is False
    assert len(fake.calls) == 3 and fake.calls[0]["user_msg"] == "kal exam hai"


async def test_fake_provider_suggests_counselor_when_consented_level_is_high():
    system = prompts.chat_system("en", {"level": "high", "reasons": ["Diary"]})
    assert (await FakeProvider().chat(system, [], "hi")).suggest_counselor is True


def test_default_provider_is_fake(monkeypatch):
    assert get_provider().name == "fake"


# --- prompts ----------------------------------------------------------------------


def test_prompt_without_consent_has_no_result():
    p = prompts.chat_system("ur_latn", None)
    assert "LANGUAGE: ur_latn" in p and "Roman Urdu" in p
    assert "stress level:" not in p.lower() and "top reasons" not in p
    assert "Never diagnose" in p and "medicine" in p


def test_prompt_with_consent_has_only_level_and_reason_names():
    p = prompts.chat_system("en", {"level": "high", "reasons": ["Diary", "Academic workload"]})
    assert "latest stress level: High; top reasons: Diary, Academic workload" in p


# --- redaction --------------------------------------------------------------------


def test_redact_removes_email_phone_reg_no_and_own_name():
    text = (
        "I am Ayesha Khan, mail ayesha.k@example.com or call 0300-1234567 / +92 321 7654321, "
        "reg FA22-BCS-123. ayesha is tired"
    )
    out = redact(text, "Ayesha Khan")
    for leaked in ("Ayesha", "ayesha", "Khan", "example.com", "1234567", "7654321", "FA22"):
        assert leaked not in out, leaked
    assert "tired" in out and "[name]" in out and "[email]" in out and "[number]" in out


def test_redact_keeps_normal_text_and_short_name_parts():
    assert redact("I slept 6 hours before 2 exams", "Al Noor") == ("I slept 6 hours before 2 exams")


# --- reply check ------------------------------------------------------------------


@pytest.mark.parametrize(
    "reply",
    [
        "It sounds like you have depression.",
        "You might have an anxiety disorder.",
        "You are clinically depressed.",
        "You should take some medicine to sleep.",
        "Maybe ask about sertraline.",
        "Aap ko depression hai.",
        "Raat ko dawai lein.",
        "آپ کو ڈپریشن ہے",
    ],
)
def test_reply_check_catches_diagnosis_and_medicine(reply):
    assert reply_check.breaks_rules(reply)


@pytest.mark.parametrize(
    "reply",
    [
        "That sounds stressful. A short walk may help.",
        prompts.SAFE_REPLY["en"],
        prompts.SAFE_REPLY["ur"],
        prompts.SAFE_REPLY["ur_latn"],
        "Thora aaram karein aur paani piyein.",
    ],
)
def test_reply_check_lets_normal_replies_through(reply):
    assert not reply_check.breaks_rules(reply)


# --- reply parsing ----------------------------------------------------------------


def test_parse_reply_accepts_json_and_fenced_json():
    good = {"text": " Hi ", "suggest_counselor": True, "safety_flag": False}
    assert parse_reply(json.dumps(good)).text == "Hi"
    assert parse_reply("```json\n" + json.dumps(good) + "\n```").suggest_counselor is True


@pytest.mark.parametrize("raw", ["not json", "{}", '{"text": ""}', "[1,2]"])
def test_parse_reply_rejects_wrong_shapes(raw):
    with pytest.raises(AIUnavailable):
        parse_reply(raw)


# --- Gemini adapter (no network: MockTransport) -----------------------------------


def gemini_reply(payload: dict, status: int = 200) -> httpx.Response:
    body = {"candidates": [{"content": {"parts": [{"text": json.dumps(payload)}]}}]}
    return httpx.Response(status, json=body)


async def test_gemini_sends_system_history_and_key_header_only():
    seen = []

    def handler(request: httpx.Request) -> httpx.Response:
        seen.append(request)
        return gemini_reply({"text": "OK", "suggest_counselor": False, "safety_flag": False})

    g = GeminiProvider("k-123", "some-model", 10, transport=httpx.MockTransport(handler))
    r = await g.chat("SYS", [Msg("user", "a"), Msg("assistant", "b")], "c")
    assert r == ChatReply(text="OK")
    (req,) = seen
    assert req.headers["x-goog-api-key"] == "k-123"
    assert "some-model:generateContent" in str(req.url) and "k-123" not in str(req.url)
    body = json.loads(req.content)
    assert body["system_instruction"]["parts"][0]["text"] == "SYS"
    assert [c["role"] for c in body["contents"]] == ["user", "model", "user"]
    assert body["generationConfig"]["responseMimeType"] == "application/json"


async def test_gemini_retries_once_on_network_error_then_gives_up():
    calls = []

    def flaky(request):
        calls.append(1)
        if len(calls) == 1:
            raise httpx.ConnectError("down")
        return gemini_reply({"text": "back"})

    g = GeminiProvider("k", "m", 10, transport=httpx.MockTransport(flaky))
    assert (await g.chat("S", [], "u")).text == "back" and len(calls) == 2

    def always_down(request):
        raise httpx.ConnectError("down")

    g = GeminiProvider("k", "m", 10, transport=httpx.MockTransport(always_down))
    with pytest.raises(AIUnavailable):
        await g.chat("S", [], "u")


@pytest.mark.parametrize(
    "response",
    [
        httpx.Response(429, json={"error": "quota"}),
        httpx.Response(200, json={"candidates": []}),  # blocked
        httpx.Response(200, json={"candidates": [{"content": {"parts": [{"text": "hello"}]}}]}),
    ],
)
async def test_gemini_errors_become_unavailable(response):
    g = GeminiProvider("k", "m", 10, transport=httpx.MockTransport(lambda _r: response))
    with pytest.raises(AIUnavailable):
        await g.chat("S", [], "u")


async def test_gemini_without_key_is_unavailable():
    with pytest.raises(AIUnavailable):
        await GeminiProvider("", "m", 10).chat("S", [], "u")


# --- service order, with the database parts stubbed --------------------------------

STUDENT = CurrentUser(id=uuid.uuid4(), role="student", status="active", preferred_language="en")
CHAT = {
    "id": uuid.uuid4(),
    "title": "",
    "use_result": False,
    "created_at": datetime.now(UTC),
    "updated_at": datetime.now(UTC),
}


@pytest.fixture
def stubbed(monkeypatch):
    """Service with its database helpers replaced; returns (fake AI, saved rows)."""
    fake = FakeProvider()
    saved: list[dict] = []

    async def own(_s, _u, _id):
        return dict(CHAT)

    async def insert(_s, _cid, _u, **m):
        saved.append(m)
        return {
            "id": uuid.uuid4(),
            "role": m["role"],
            "content": m["content"],
            "source": m.get("source", "text"),
            "safety_flag": m.get("flag", False),
            "ai_generated": m["role"] == "assistant",
            "created_at": datetime.now(UTC),
        }

    async def nothing(*_a, **_k):
        return None

    async def zero(*_a, **_k):
        return 0

    async def no_history(*_a, **_k):
        return []

    async def name(*_a, **_k):
        return "Ayesha Khan"

    monkeypatch.setattr(service, "_own_session", own)
    monkeypatch.setattr(service, "_insert", insert)
    monkeypatch.setattr(service, "_touch", nothing)
    monkeypatch.setattr(service, "sent_today", zero)
    monkeypatch.setattr(service, "_history", no_history)
    monkeypatch.setattr(service, "_full_name", name)
    monkeypatch.setattr(service.explain_service, "latest_summary", nothing)
    monkeypatch.setattr(service, "get_provider", lambda: fake)
    return fake, saved


@pytest.mark.parametrize(
    "danger",
    ["I want to end my life", "mujhe khudkushi ke khayal aate hain", "میں خود کشی کا سوچ رہا ہوں"],
)
async def test_safety_words_never_reach_the_api(stubbed, danger):
    fake, saved = stubbed
    r = await service.send(None, STUDENT, CHAT["id"], danger, "en")
    assert fake.calls == []  # the AI was never called
    assert r["show_help"] is True and r["suggest_counselor"] is True and r["reply"] is None
    assert saved == [{"role": "user", "content": danger, "source": "text", "flag": True}]


async def test_normal_message_goes_to_the_fake_ai_without_name(stubbed):
    fake, saved = stubbed
    r = await service.send(None, STUDENT, CHAT["id"], "Ayesha here, exams tomorrow", "ur_latn")
    (call,) = fake.calls
    assert "Ayesha" not in call["user_msg"] and "Ayesha" not in call["system"]
    assert str(STUDENT.id) not in call["system"] + call["user_msg"]
    assert r["reply"]["content"] == FAKE_TEXT["ur_latn"] and r["reply"]["ai_generated"]
    assert [m["role"] for m in saved] == ["user", "assistant"]
    assert saved[0]["content"] == "Ayesha here, exams tomorrow"  # stored as written


async def test_daily_limit_blocks_before_the_ai(stubbed, monkeypatch):
    fake, saved = stubbed

    async def full(*_a):
        return 50

    monkeypatch.setattr(service, "sent_today", full)
    with pytest.raises(AppError) as e:
        await service.send(None, STUDENT, CHAT["id"], "hello", "en")
    assert (e.value.status_code, e.value.code) == (429, "chat_limit")
    assert fake.calls == [] and saved == []
    # …but danger signals still win over the limit
    r = await service.send(None, STUDENT, CHAT["id"], "I want to die", "en")
    assert r["show_help"] is True


async def test_ai_failure_saves_nothing_and_says_busy(stubbed, monkeypatch):
    _, saved = stubbed

    class Down(FakeProvider):
        async def chat(self, *a):
            raise AIUnavailable("down")

    monkeypatch.setattr(service, "get_provider", lambda: Down())
    with pytest.raises(AppError) as e:
        await service.send(None, STUDENT, CHAT["id"], "hello", "en")
    assert (e.value.status_code, e.value.code) == (503, "ai_busy")
    assert saved == []


async def test_slow_ai_hits_the_timeout(stubbed, monkeypatch):
    import asyncio

    class Slow(FakeProvider):
        async def chat(self, *a):
            await asyncio.sleep(5)

    monkeypatch.setenv("AI_TIMEOUT_SECONDS", "0.05")
    service.get_settings.cache_clear()
    monkeypatch.setattr(service, "get_provider", lambda: Slow())
    with pytest.raises(AppError) as e:
        await service.send(None, STUDENT, CHAT["id"], "hello", "en")
    assert e.value.code == "ai_busy"


async def test_diagnosis_reply_is_replaced(stubbed, monkeypatch):
    class Bad(FakeProvider):
        async def chat(self, *a):
            return ChatReply(text="You have depression, take some pills.")

    monkeypatch.setattr(service, "get_provider", lambda: Bad())
    r = await service.send(None, STUDENT, CHAT["id"], "مجھے کیا ہوا ہے؟", "en")
    assert r["reply"]["content"] == prompts.SAFE_REPLY["ur"]  # the message's language


async def test_ai_safety_flag_shows_help_and_counselor(stubbed, monkeypatch):
    class Flag(FakeProvider):
        async def chat(self, *a):
            return ChatReply(text="Please reach out to someone now.", safety_flag=True)

    monkeypatch.setattr(service, "get_provider", lambda: Flag())
    r = await service.send(None, STUDENT, CHAT["id"], "everything is too much", "en")
    assert r["show_help"] and r["suggest_counselor"] and r["reply"]["safety_flag"]


async def test_high_level_suggests_counselor_even_without_consent(stubbed, monkeypatch):
    fake, _ = stubbed

    async def high(*_a):
        return {"level": "high", "reasons": ["Diary"]}

    monkeypatch.setattr(service.explain_service, "latest_summary", high)
    r = await service.send(None, STUDENT, CHAT["id"], "hello", "en")
    assert r["suggest_counselor"] is True
    assert "latest stress level" not in fake.calls[0]["system"].lower()  # no consent → not sent


# --- routes ------------------------------------------------------------------------


def test_chat_routes_are_for_students_only(client, as_user):
    h = as_user("counselor")
    assert client.post("/api/v1/chat/sessions", headers=h).status_code == 403
    assert client.get("/api/v1/chat/sessions", headers=as_user("admin")).status_code == 403


def test_message_validation(client, as_user):
    h = as_user("student")
    url = f"/api/v1/chat/sessions/{uuid.uuid4()}/messages"
    assert client.post(url, json={"text": "   "}, headers=h).status_code == 422
    assert client.post(url, json={"text": "x" * 2001}, headers=h).status_code == 422
    assert client.post(url, json={"text": "hi", "language": "fr"}, headers=h).status_code == 422
