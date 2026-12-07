"""Speech to text with Whisper (M2 voice diary, MASTER-PLAN §9.2).

faster-whisper, model "small" (WHISPER_MODEL), CPU, int8. Runs only on the
backend (rule 8); the audio never leaves our server and is DELETED right after
transcribing — it is never stored in the database (§9.2 step 7).

The student always reads and corrects the text before it is analysed (FR2.3);
this module only returns the transcript.
"""

import asyncio
import contextlib
import logging
import os
import tempfile
from functools import lru_cache
from pathlib import Path

from app.core.config import get_settings
from app.ml.loading import LOAD_LOCK

log = logging.getLogger(__name__)

SAMPLE_RATE = 16_000
# The app's language chip → Whisper's language code. Roman Urdu is spoken Urdu,
# so Whisper writes Urdu script; the student may correct it (§9.2 step 5).
WHISPER_LANGUAGE = {"en": "en", "ur": "ur", "ur_latn": "ur", "auto": None}


class SpeechUnavailable(Exception):
    """Whisper is not installed, failed to load, failed or was too slow."""


class AudioTooLong(Exception):
    def __init__(self, seconds: float) -> None:
        super().__init__(f"{seconds:.0f} s")
        self.seconds = seconds


def stt_model_name() -> str:
    return f"faster-whisper-{get_settings().whisper_model}"


_lock = LOAD_LOCK  # shared with every model loader (app/ml/loading.py)


@lru_cache
def _load(model_size: str, compute_type: str):
    try:
        from faster_whisper import WhisperModel
    except ImportError as exc:
        raise SpeechUnavailable("faster-whisper is not installed") from exc
    # Downloads once into HF_HOME (on D:), then loads from there.
    return WhisperModel(model_size, device="cpu", compute_type=compute_type)


def get_model():
    s = get_settings()
    with _lock:
        try:
            return _load(s.whisper_model, s.whisper_compute_type)
        except SpeechUnavailable:
            raise
        except Exception as exc:
            raise SpeechUnavailable(type(exc).__name__) from exc


def decode(path: str):
    """Audio file → 16 kHz mono samples (any format the app records)."""
    try:
        from faster_whisper.audio import decode_audio
    except ImportError as exc:
        raise SpeechUnavailable("faster-whisper is not installed") from exc
    return decode_audio(path, sampling_rate=SAMPLE_RATE)


def audio_seconds(path: str) -> float:
    return len(decode(path)) / SAMPLE_RATE


def transcribe_file(path: str, language: str) -> dict:
    """Blocking. Checks the length, then transcribes with silence trimming."""
    audio = decode(path)
    seconds = len(audio) / SAMPLE_RATE
    if seconds > get_settings().audio_max_seconds:
        raise AudioTooLong(seconds)
    segments, info = get_model().transcribe(
        audio,
        language=WHISPER_LANGUAGE.get(language),
        vad_filter=True,  # trim silence (§9.2 step 3)
        beam_size=5,
    )
    text = " ".join(seg.text.strip() for seg in segments).strip()
    return {
        "text": text,
        "language_detected": info.language,
        "duration_seconds": round(seconds, 1),
        "stt_model": stt_model_name(),
    }


def _tmp_dir() -> Path:
    d = get_settings().audio_tmp_dir
    return Path(d) if d else Path(tempfile.gettempdir())


async def transcribe_upload(data: bytes, suffix: str, language: str) -> dict:
    """Write the upload to a temp file, transcribe it, ALWAYS delete it.
    Raises SpeechUnavailable / AudioTooLong."""
    fd, path = tempfile.mkstemp(prefix="mindease-voice-", suffix=suffix, dir=_tmp_dir())
    try:
        with os.fdopen(fd, "wb") as f:
            f.write(data)
        return await asyncio.wait_for(
            asyncio.to_thread(transcribe_file, path, language),
            timeout=get_settings().stt_timeout_seconds,
        )
    except (SpeechUnavailable, AudioTooLong):
        raise
    except Exception as exc:  # timeout, bad file, Whisper error
        log.warning("speech to text failed: %s", type(exc).__name__)  # never the audio
        raise SpeechUnavailable(type(exc).__name__) from exc
    finally:
        with contextlib.suppress(FileNotFoundError):
            os.remove(path)


def warm_up() -> None:
    """Load Whisper at start-up (no audio). Missing Whisper is not an error:
    the diary then works by typing only."""
    try:
        get_model()
    except SpeechUnavailable as exc:
        log.warning("voice diary off: %s", exc)


AUDIO_SUFFIXES = {".m4a", ".aac", ".mp4", ".wav", ".mp3", ".ogg", ".opus", ".webm", ".3gp", ".amr"}


async def transcribe_request(file, language: str, unavailable_message: str) -> dict:
    """One uploaded voice note → {"text", ...} for a route (diary and chat).
    Same checks everywhere: type, size, empty, length, Whisper down, no words.
    The audio is deleted right after (transcribe_upload). Raises AppError."""
    from app.core.errors import AppError

    name = file.filename or ""
    suffix = "." + name.rsplit(".", 1)[-1].lower() if "." in name else ""
    if suffix not in AUDIO_SUFFIXES:
        raise AppError(415, "audio_type", "Please send an audio file (for example .m4a or .wav).")
    limit = get_settings().audio_max_bytes
    data = await file.read(limit + 1)
    if len(data) > limit:
        raise AppError(
            413, "audio_too_large", "The voice note is too large. Please keep it under 2 minutes."
        )
    if not data:
        raise AppError(422, "audio_empty", "The voice note is empty. Please try again.")
    try:
        result = await transcribe_upload(data, suffix, language)
    except AudioTooLong:
        raise AppError(413, "audio_too_long", "Voice notes can be up to 2 minutes.") from None
    except SpeechUnavailable:
        raise AppError(503, "stt_unavailable", unavailable_message) from None
    if not result["text"]:
        raise AppError(
            422, "no_speech", "We could not hear any words. Please try again or type instead."
        )
    return result
