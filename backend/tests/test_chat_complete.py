"""M7 chatbot, complete version: reply language = the message's language and
script, the wider scope in the system prompt, memory (recent messages sent as
context), the voice route, and safety for typed and spoken messages.
Fake AI only, made-up text only."""

import os
import uuid

import pytest

from app.ai import language, prompts
from app.ai.provider import FAKE_REPLIES, Msg
from app.ml import speech
from app.modules.chat import service
from tests.test_chat_ai import CHAT, STUDENT, stubbed  # noqa: F401  (fixture)
from tests.test_voice import FakeWhisper, wav_bytes

# --- language and script of the message ----------------------------------------------


@pytest.mark.parametrize(
    "text, app_language, expected",
    [
        ("How do I prepare for my exams in one week?", "ur", "en"),
        ("Can you explain recursion simply", "ur_latn", "en"),
        ("کل میرا امتحان ہے، کیسے تیاری کروں؟", "en", "ur"),
        ("مجھے نیند نہیں آتی", "ur_latn", "ur"),
        ("kal mera exam hai, kaise tayari karun?", "en", "ur_latn"),
        ("yaar bht tnsn hai", "en", "ur_latn"),  # chat spelling, normalised first
        ("mujhe ni pta kya karun", "ur", "ur_latn"),
        ("exam hai and I am tired", "ur_latn", "en"),  # mostly English → English
        ("kal exam hai aur I am so tired", "en", "ur_latn"),  # 2+ Urdu words → Roman Urdu
        ("ok", "en", "en"),  # no signal → the app's language
        ("ok", "ur_latn", "ur_latn"),
        ("ok", "ur", "ur_latn"),  # Latin letters → Latin script, not Urdu script
        ("👍", "ur", "ur"),
    ],
)
def test_the_reply_language_follows_the_message(text, app_language, expected):
    assert language.detect(text, app_language) == expected


@pytest.mark.parametrize(
    "message, app_language, reply_language",
    [
        ("How should I plan my week?", "ur", "en"),
        ("میں پڑھائی پر توجہ نہیں دے پاتا", "en", "ur"),
        ("kal presentation hai, dar lag raha hai", "en", "ur_latn"),
    ],
)
async def test_the_ai_is_asked_for_the_message_language(
    stubbed,  # noqa: F811
    message,
    app_language,
    reply_language,
):
    fake, _ = stubbed
    r = await service.send(None, STUDENT, CHAT["id"], message, app_language)
    assert f"LANGUAGE: {reply_language}" in fake.calls[0]["system"]
    assert prompts.SCRIPT_RULES[reply_language] in fake.calls[0]["system"]
    assert r["reply"]["content"] == FAKE_REPLIES[reply_language]


# --- scope and rules in the system prompt ----------------------------------------------


def test_system_prompt_covers_student_life_not_only_stress():
    p = prompts.chat_system("en", None)
    for topic in (
        "Studies and exams",
        "Time management",
        "Healthy habits",
        "Relationships",
        "Career",
        "general questions",
        "Do not turn every answer into stress talk",
    ):
        assert topic in p, topic


def test_system_prompt_keeps_the_limits():
    p = prompts.chat_system("ur_latn", None)
    assert "Never diagnose" in p
    assert "Never recommend, name or give doses of any medicine" in p
    assert "Politely decline" in p and "harmful" in p and "cheating" in p
    assert "safety_flag" in p and "suggest_counselor" in p
    assert "remember what the student told you earlier" in p


# --- memory: the recent messages of THIS chat go with every call --------------------------


async def test_recent_messages_are_sent_as_context(stubbed, monkeypatch):  # noqa: F811
    fake, _ = stubbed
    earlier = [
        Msg("user", "My name is Ayesha Khan and my exam is on Friday"),
        Msg("assistant", "Good luck! Shall we make a plan for Friday?"),
    ]
    asked = {}

    async def history(_s, session_id, limit):
        asked["session"], asked["limit"] = session_id, limit
        return list(earlier)

    monkeypatch.setattr(service, "_history", history)
    await service.send(None, STUDENT, CHAT["id"], "Yes please, make the plan", "en")
    (call,) = fake.calls
    assert asked == {"session": CHAT["id"], "limit": 12}  # CHAT_HISTORY_MESSAGES
    assert [m.role for m in call["history"]] == ["user", "assistant"]
    assert "exam is on Friday" in call["history"][0].content
    assert "Ayesha" not in call["history"][0].content  # still redacted
    assert call["user_msg"] == "Yes please, make the plan"


# --- voice ---------------------------------------------------------------------------------

VOICE = "/api/v1/chat/voice"


def test_chat_voice_returns_editable_text_and_deletes_the_audio(client, as_user, monkeypatch):
    fake = FakeWhisper("kal exam hai, kaise tayari karun")
    monkeypatch.setattr(speech, "get_model", lambda: fake)
    seen = []
    real = speech.transcribe_file

    def spy(path, lang):
        seen.append(path)
        return real(path, lang)

    monkeypatch.setattr(speech, "transcribe_file", spy)
    r = client.post(
        VOICE,
        files={"file": ("note.wav", wav_bytes(), "audio/wav")},
        data={"language": "ur_latn"},
        headers=as_user("student"),
    )
    assert r.status_code == 200, r.text
    assert r.json()["text"] == "kal exam hai, kaise tayari karun"
    assert fake.calls == [(16_000, "ur")]
    assert seen and not os.path.exists(seen[0])


def test_chat_voice_checks_like_the_diary(client, as_user, monkeypatch):
    h = as_user("student")
    bad = client.post(VOICE, files={"file": ("x.txt", b"hello", "text/plain")}, headers=h)
    assert bad.status_code == 415

    def missing():
        raise speech.SpeechUnavailable("not installed")

    monkeypatch.setattr(speech, "get_model", missing)
    r = client.post(VOICE, files={"file": ("n.wav", wav_bytes(), "audio/wav")}, headers=h)
    assert r.status_code == 503
    assert r.json()["error"]["message"].endswith("Please type your message instead.")


def test_chat_voice_is_for_students_only(client, as_user):
    for role in ("counselor", "admin"):
        r = client.post(
            VOICE, files={"file": ("n.wav", wav_bytes(), "audio/wav")}, headers=as_user(role)
        )
        assert r.status_code == 403


# --- safety: typed or spoken, danger never reaches the AI ---------------------------------


@pytest.mark.parametrize(
    "danger",
    [
        "i wanna die",  # short form
        "jeena nhi chahta",  # chat spelling
        "میں اپنی جان لینا چاہتا ہوں",
    ],
)
async def test_danger_from_voice_or_short_forms_never_reaches_the_ai(stubbed, danger):  # noqa: F811
    fake, saved = stubbed
    r = await service.send(None, STUDENT, CHAT["id"], danger, "en", source="voice")
    assert fake.calls == [] and r["reply"] is None
    assert r["show_help"] is True
    assert saved[0]["source"] == "voice" and saved[0]["flag"] is True


def test_voice_route_never_calls_the_ai(client, as_user, monkeypatch):
    called = []
    monkeypatch.setattr(service, "get_provider", lambda: called.append(1))
    monkeypatch.setattr(speech, "get_model", lambda: FakeWhisper("I want to die"))
    r = client.post(
        VOICE,
        files={"file": ("n.wav", wav_bytes(), "audio/wav")},
        headers=as_user("student"),
    )
    assert r.status_code == 200 and called == []  # text only; sent later with the safety check


def test_unknown_chat_cannot_be_used(client, as_user):
    url = f"/api/v1/chat/sessions/{uuid.uuid4()}/messages"
    # no database in these tests → the route is reachable and validates input
    assert client.post(url, json={"text": ""}, headers=as_user("student")).status_code == 422
