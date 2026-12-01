"""M2 voice diary route (MASTER-PLAN §9.2). Whisper itself is faked here; the
temp-file handling and the audio decoding are real."""

import io
import math
import os
import struct
import wave
from types import SimpleNamespace

import numpy as np
import pytest

from app.core.config import get_settings
from app.ml import speech

URL = "/api/v1/diary/voice"


def wav_bytes(seconds: float = 1.0, rate: int = 16_000) -> bytes:
    """A real WAV file (a quiet tone), made in memory."""
    buf = io.BytesIO()
    with wave.open(buf, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(rate)
        frames = b"".join(
            struct.pack("<h", int(3000 * math.sin(2 * math.pi * 440 * i / rate)))
            for i in range(int(seconds * rate))
        )
        w.writeframes(frames)
    return buf.getvalue()


def post(client, headers, data=None, name="note.wav", language="auto"):
    return client.post(
        URL,
        files={"file": (name, data if data is not None else wav_bytes(), "audio/wav")},
        data={"language": language},
        headers=headers,
    )


class FakeWhisper:
    def __init__(self, text="kal exam hai aur neend nahi aayi"):
        self.text = text
        self.calls = []

    def transcribe(self, audio, language=None, **_):
        self.calls.append((len(audio), language))
        return iter([SimpleNamespace(text=f" {self.text} ")]), SimpleNamespace(language="ur")


@pytest.fixture
def seen_paths(monkeypatch):
    """Record every temp file the route writes, and whether it existed then."""
    seen = []
    real = speech.transcribe_file

    def spy(path, language):
        seen.append((path, os.path.exists(path)))
        return real(path, language)

    monkeypatch.setattr(speech, "transcribe_file", spy)
    return seen


def test_transcribes_a_real_wav_and_deletes_it(client, as_user, monkeypatch, seen_paths):
    fake = FakeWhisper()
    monkeypatch.setattr(speech, "get_model", lambda: fake)
    r = post(client, as_user("student"), language="ur_latn")
    assert r.status_code == 200, r.text
    body = r.json()
    assert body["text"] == "kal exam hai aur neend nahi aayi"
    assert body["duration_seconds"] == 1.0
    assert body["stt_model"] == "faster-whisper-small"
    assert fake.calls == [(16_000, "ur")]  # Roman Urdu → Whisper "ur"; 1 s at 16 kHz
    ((path, existed),) = seen_paths
    assert existed and not os.path.exists(path), "audio must be deleted after use"


def test_audio_is_deleted_even_when_whisper_fails(client, as_user, monkeypatch, seen_paths):
    def boom():
        raise RuntimeError("model crashed")

    monkeypatch.setattr(speech, "get_model", boom)
    r = post(client, as_user("student"))
    assert r.status_code == 503
    ((path, existed),) = seen_paths
    assert existed and not os.path.exists(path)


def test_whisper_missing_gives_a_clear_type_instead_message(client, as_user, monkeypatch):
    def missing():
        raise speech.SpeechUnavailable("faster-whisper is not installed")

    monkeypatch.setattr(speech, "get_model", missing)
    r = post(client, as_user("student"))
    assert r.status_code == 503
    assert r.json()["error"] == {
        "code": "stt_unavailable",
        "message": "Voice is not available right now. Please type your diary instead.",
    }


def test_file_over_the_size_limit_is_rejected(client, as_user, monkeypatch, seen_paths):
    monkeypatch.setenv("AUDIO_MAX_BYTES", "1000")
    get_settings.cache_clear()
    r = post(client, as_user("student"), data=wav_bytes(1.0))  # ~32 KB
    assert r.status_code == 413
    assert r.json()["error"]["code"] == "audio_too_large"
    assert seen_paths == []  # never written to disk


def test_voice_note_over_two_minutes_is_rejected_and_deleted(
    client, as_user, monkeypatch, seen_paths
):
    monkeypatch.setattr(speech, "decode", lambda _path: np.zeros(16_000 * 121, dtype=np.float32))
    monkeypatch.setattr(speech, "get_model", lambda: FakeWhisper())
    r = post(client, as_user("student"))
    assert r.status_code == 413
    assert r.json()["error"]["code"] == "audio_too_long"
    ((path, _),) = seen_paths
    assert not os.path.exists(path)


def test_not_an_audio_file_and_empty_and_silence(client, as_user, monkeypatch):
    h = as_user("student")
    assert post(client, h, data=b"hello", name="notes.txt").status_code == 415
    assert post(client, h, data=b"").status_code == 422
    monkeypatch.setattr(speech, "get_model", lambda: FakeWhisper(text=""))
    r = post(client, h)
    assert (r.status_code, r.json()["error"]["code"]) == (422, "no_speech")


def test_only_students_and_only_logged_in(client, as_user):
    assert client.post(URL, files={"file": ("a.wav", wav_bytes(), "audio/wav")}).status_code == 401
    assert post(client, as_user("counselor")).status_code == 403
