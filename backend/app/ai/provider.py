"""The ONE adapter for the hosted language model (MASTER-PLAN §9.4, CLAUDE.md
rules 5–8). Used for chatbot replies only. Backend only: no key ever reaches
the app.

.env:  AI_PROVIDER = fake | gemini,  AI_API_KEY,  AI_MODEL  (never hard-coded)

- fake   : canned replies, no network. For dev and every test.
- gemini : Google AI Studio (Gemini API), which has a free tier. NOTE: on the
           free tier Google may use prompts to improve its products — check the
           terms (Phase 0 spike) before real students use it (rules 6 and 24).

Every provider returns a validated ChatReply or raises AIUnavailable. The
caller adds the 10-second limit and the friendly fallback.
"""

import json
import logging
import re
from abc import ABC, abstractmethod
from dataclasses import dataclass
from functools import lru_cache
from typing import Literal

import httpx
from pydantic import BaseModel, Field, ValidationError

from app.core.config import get_settings

log = logging.getLogger(__name__)


@dataclass(frozen=True)
class Msg:
    role: Literal["user", "assistant"]
    content: str


class ChatReply(BaseModel):
    text: str = Field(min_length=1, max_length=4000)  # = the database limit
    suggest_counselor: bool = False
    safety_flag: bool = False


class AIUnavailable(Exception):
    """Not configured, network error, bad reply shape, or refused."""


class AIProvider(ABC):
    name: str

    @abstractmethod
    async def chat(self, system: str, history: list[Msg], user_msg: str) -> ChatReply: ...


def parse_reply(raw: str) -> ChatReply:
    """The model is asked for JSON only; accept it with or without ``` fences.
    Anything else is rejected (→ fallback), never shown half-parsed."""
    s = raw.strip()
    fenced = re.match(r"^```(?:json)?\s*(.*?)\s*```$", s, re.DOTALL)
    if fenced:
        s = fenced.group(1)
    try:
        reply = ChatReply.model_validate(json.loads(s))
    except (json.JSONDecodeError, ValidationError, TypeError) as exc:
        raise AIUnavailable("reply has the wrong shape") from exc
    return reply.model_copy(update={"text": reply.text.strip()})


# --- fake ----------------------------------------------------------------------

FAKE_REPLIES = {
    "en": "That sounds like a lot to carry. A short break and a small first step can help. "
    "What feels hardest right now?",
    "ur": "یہ واقعی مشکل لگ رہا ہے۔ تھوڑا وقفہ اور ایک چھوٹا سا پہلا قدم مدد کر سکتا ہے۔ "
    "اس وقت سب سے مشکل کیا لگ رہا ہے؟",
    "ur_latn": "Yeh waqai mushkil lag raha hai. Thora waqfa aur ek chhota pehla qadam madad "
    "kar sakta hai. Is waqt sab se mushkil kya lag raha hai?",
}


class FakeProvider(AIProvider):
    """Canned replies in the language the system prompt asks for. Records every
    call so tests can check exactly what would have left the server."""

    name = "fake"

    def __init__(self) -> None:
        self.calls: list[dict] = []

    async def chat(self, system: str, history: list[Msg], user_msg: str) -> ChatReply:
        self.calls.append({"system": system, "history": list(history), "user_msg": user_msg})
        m = re.search(r"LANGUAGE: (en|ur_latn|ur)\b", system)
        lang = m.group(1) if m else "en"
        high = "latest stress level: high" in system.lower()
        return ChatReply(text=FAKE_REPLIES[lang], suggest_counselor=high)


# --- Gemini (free tier) ----------------------------------------------------------

GEMINI_URL = "https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent"


class GeminiProvider(AIProvider):
    name = "gemini"

    def __init__(
        self,
        api_key: str,
        model: str,
        timeout: float,
        transport: httpx.AsyncBaseTransport | None = None,
    ) -> None:
        self.api_key = api_key
        self.model = model
        self.timeout = timeout
        self._transport = transport  # tests pass a MockTransport

    def body(self, system: str, history: list[Msg], user_msg: str) -> dict:
        contents = [
            {"role": "model" if m.role == "assistant" else "user", "parts": [{"text": m.content}]}
            for m in history
        ]
        contents.append({"role": "user", "parts": [{"text": user_msg}]})
        return {
            "system_instruction": {"parts": [{"text": system}]},
            "contents": contents,
            "generationConfig": {
                "responseMimeType": "application/json",
                "temperature": 0.6,
                "maxOutputTokens": 1024,
            },
        }

    async def chat(self, system: str, history: list[Msg], user_msg: str) -> ChatReply:
        if not (self.api_key and self.model):
            raise AIUnavailable("AI_API_KEY / AI_MODEL not set")
        url = GEMINI_URL.format(model=self.model)
        body = self.body(system, history, user_msg)
        async with httpx.AsyncClient(timeout=self.timeout, transport=self._transport) as client:
            for attempt in (1, 2):  # one retry, for network errors only
                try:
                    r = await client.post(url, json=body, headers={"x-goog-api-key": self.api_key})
                    break
                except (httpx.ConnectError, httpx.ReadError, httpx.RemoteProtocolError) as exc:
                    if attempt == 2:
                        raise AIUnavailable(type(exc).__name__) from exc
                except httpx.HTTPError as exc:  # timeouts etc.: no retry
                    raise AIUnavailable(type(exc).__name__) from exc
        if r.status_code != 200:
            # status only — never the prompt or the reply (rule 17)
            log.warning("gemini answered %s", r.status_code)
            raise AIUnavailable(f"status {r.status_code}")
        try:
            raw = r.json()["candidates"][0]["content"]["parts"][0]["text"]
        except (KeyError, IndexError, TypeError, ValueError) as exc:
            raise AIUnavailable("no reply text (blocked or empty)") from exc
        return parse_reply(raw)


@lru_cache
def _build(name: str, key: str, model: str, timeout: float) -> AIProvider:
    if name == "fake":
        return FakeProvider()
    if name == "gemini":
        return GeminiProvider(key, model, timeout)
    raise ValueError(f"unknown AI_PROVIDER {name!r}")


def get_provider() -> AIProvider:
    s = get_settings()
    return _build(s.ai_provider, s.ai_api_key, s.ai_model, s.ai_timeout_seconds)
