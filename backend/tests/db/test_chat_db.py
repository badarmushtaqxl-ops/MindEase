"""M7 chatbot on the REAL local database with RLS (scripts/test_db.ps1).
The AI is the fake provider. Made-up chat text only."""

import json

import pytest
from sqlalchemy import text

from app.ai.provider import FakeProvider
from app.core import db
from app.core.auth import Claims
from app.core.config import get_settings
from app.modules.chat import service as chat
from app.modules.questionnaire.service import local_today
from tests.db.conftest import needs_db

pytestmark = needs_db

BASE = "/api/v1/chat/sessions"


@pytest.fixture(autouse=True)
def fake_ai(monkeypatch):
    fake = FakeProvider()
    monkeypatch.setattr(chat, "get_provider", lambda: fake)
    return fake


async def new_chat(api, h, use_result=False) -> str:
    r = await api.post(BASE, json={"use_result": use_result}, headers=h)
    assert r.status_code == 201, r.text
    return r.json()["id"]


async def say(api, h, sid, words, language="en"):
    return await api.post(
        f"{BASE}/{sid}/messages", json={"text": words, "language": language}, headers=h
    )


async def test_chat_saves_both_messages_and_reloads_history(api, make_user, fake_ai):
    _, h = await make_user()
    sid = await new_chat(api, h)
    r = await say(api, h, sid, "Kal exam hai aur neend nahi aayi", "ur_latn")
    assert r.status_code == 201, r.text
    body = r.json()
    assert body["show_help"] is False and body["reply"]["ai_generated"] is True
    assert body["reply"]["content"].startswith("Yeh waqai mushkil")

    await say(api, h, sid, "Thanks, I will try")
    detail = (await api.get(f"{BASE}/{sid}", headers=h)).json()
    assert [m["role"] for m in detail["messages"]] == ["user", "assistant", "user", "assistant"]
    assert detail["title"] == "Kal exam hai aur neend nahi aayi"
    # The second call got the first exchange as history.
    assert [m.role for m in fake_ai.calls[1]["history"]] == ["user", "assistant"]

    listed = (await api.get(BASE, headers=h)).json()
    assert [s["id"] for s in listed] == [sid]
    assert (await api.delete(f"{BASE}/{sid}", headers=h)).status_code == 204
    assert (await api.get(f"{BASE}/{sid}", headers=h)).status_code == 404


async def test_danger_message_is_saved_flagged_and_never_sent(api, make_user, fake_ai):
    _, h = await make_user()
    sid = await new_chat(api, h)
    r = await say(api, h, sid, "I want to end my life")
    assert r.status_code == 201
    assert r.json()["show_help"] is True and r.json()["reply"] is None
    assert fake_ai.calls == []

    # Later messages: the flagged text is not in the history sent to the AI.
    await say(api, h, sid, "I am a bit calmer now")
    (call,) = fake_ai.calls
    sent = " ".join(m.content for m in call["history"]) + call["user_msg"] + call["system"]
    assert "end my life" not in sent


async def test_student_cannot_read_or_write_another_students_chat(api, make_user):
    owner, h_owner = await make_user()
    other, h_other = await make_user()
    sid = await new_chat(api, h_owner)
    await say(api, h_owner, sid, "Private made-up message")

    assert (await api.get(f"{BASE}/{sid}", headers=h_other)).status_code == 404
    assert (await say(api, h_other, sid, "hello")).status_code == 404
    assert (await api.delete(f"{BASE}/{sid}", headers=h_other)).status_code == 404
    assert (await api.get(BASE, headers=h_other)).json() == []

    # RLS, the second wall: even raw SQL as the other student sees nothing and
    # cannot add a message to the owner's session.
    async with db.user_session(Claims(sub=other)) as s:
        assert (await s.execute(text("select count(*) from app.chat_messages"))).scalar() == 0
        assert (await s.execute(text("select count(*) from app.chat_sessions"))).scalar() == 0
    with pytest.raises(Exception, match="row-level security"):
        async with db.user_session(Claims(sub=other)) as s:
            await s.execute(
                text(
                    "insert into app.chat_messages (session_id, student_id, role, content) "
                    "values (:sid, :uid, 'user', 'x')"
                ),
                {"sid": sid, "uid": other},
            )
    async with db.user_session(Claims(sub=owner)) as s:
        assert (await s.execute(text("select count(*) from app.chat_messages"))).scalar() == 2


async def test_counselor_and_admin_see_no_chats(api, make_user):
    _, h = await make_user()
    sid = await new_chat(api, h)
    await say(api, h, sid, "made-up text")
    for role in ("counselor", "admin"):
        uid, _ = await make_user(role)
        async with db.user_session(Claims(sub=uid)) as s:
            assert (await s.execute(text("select count(*) from app.chat_messages"))).scalar() == 0


async def test_daily_limit(api, make_user, monkeypatch, fake_ai):
    monkeypatch.setenv("CHAT_DAILY_LIMIT", "2")
    get_settings.cache_clear()
    _, h = await make_user()
    sid = await new_chat(api, h)
    assert (await say(api, h, sid, "one")).status_code == 201
    assert (await say(api, h, sid, "two")).status_code == 201
    r = await say(api, h, sid, "three")
    assert (r.status_code, r.json()["error"]["code"]) == (429, "chat_limit")
    assert len(fake_ai.calls) == 2
    # The limit is per student: someone else can still chat.
    _, h2 = await make_user()
    assert (await say(api, h2, await new_chat(api, h2), "hi")).status_code == 201
    # Danger signals still get the help message after the limit.
    r = await say(api, h, sid, "I want to die")
    assert r.status_code == 201 and r.json()["show_help"] is True


async def test_result_goes_to_the_prompt_only_with_consent(
    api, make_user, admin, fake_ai, make_result
):
    uid, h = await make_user()
    explanation = {
        "level": "high",
        "pieces": [{"key": "diary", "label": "Diary"}, {"key": "area_A", "label": "Studies"}],
        "reasons": [{"key": "diary"}, {"key": "area_A"}],
    }
    await admin.execute(
        "insert into app.result_explanations "
        "(result_id, student_id, checkin_date, explanation, scoring_version) "
        "values ($1, $2, $3, $4::jsonb, 'test')",
        await make_result(uid, local_today()),
        uid,
        local_today(),
        json.dumps(explanation),
    )
    sid = await new_chat(api, h)
    r = await say(api, h, sid, "hello")
    assert r.json()["suggest_counselor"] is True  # High → button, even without consent
    assert "latest stress level" not in fake_ai.calls[0]["system"]

    r = await api.patch(f"{BASE}/{sid}", json={"use_result": True}, headers=h)
    assert r.status_code == 200 and r.json()["use_result"] is True
    await say(api, h, sid, "hello again")
    assert "latest stress level: High; top reasons: Diary, Studies" in fake_ai.calls[1]["system"]


async def test_name_never_reaches_the_ai(api, make_user, admin, fake_ai):
    uid, h = await make_user()
    await admin.execute("update app.users set full_name = 'Zainab Siddiqui' where id = $1", uid)
    sid = await new_chat(api, h)
    await say(api, h, sid, "Hi I am Zainab, mail zainab@uni.edu.pk")
    await say(api, h, sid, "zainab again")
    for call in fake_ai.calls:
        sent = " ".join(m.content for m in call["history"]) + call["user_msg"] + call["system"]
        assert "zainab" not in sent.lower() and str(uid) not in sent


async def test_my_chats_continue_voice_source_and_delete(api, make_user, fake_ai):
    owner, h = await make_user()
    first = await new_chat(api, h)
    await say(api, h, first, "How do I plan my exam week?")
    second = await new_chat(api, h)
    r = await api.post(
        f"{BASE}/{second}/messages",
        json={"text": "kal presentation hai", "language": "en", "source": "voice"},
        headers=h,
    )
    assert r.status_code == 201, r.text
    assert r.json()["message"]["source"] == "voice"
    assert r.json()["reply"]["content"] == fake_ai_reply("ur_latn")  # the message's language

    # "My chats": newest activity first; continuing the first chat moves it up
    # and sends its earlier messages as context.
    assert [c["id"] for c in (await api.get(BASE, headers=h)).json()] == [second, first]
    await say(api, h, first, "And on the day before?")
    assert [c["id"] for c in (await api.get(BASE, headers=h)).json()] == [first, second]
    assert [m.content for m in fake_ai.calls[-1]["history"]][0] == "How do I plan my exam week?"

    # Delete removes the chat and its messages.
    assert (await api.delete(f"{BASE}/{second}", headers=h)).status_code == 204
    assert (await api.get(f"{BASE}/{second}", headers=h)).status_code == 404
    async with db.user_session(Claims(sub=owner)) as s:
        left = (
            await s.execute(
                text("select count(*) from app.chat_messages where session_id = :id"),
                {"id": second},
            )
        ).scalar()
    assert left == 0


def fake_ai_reply(lang: str) -> str:
    from app.ai.provider import FAKE_REPLIES

    return FAKE_REPLIES[lang]
