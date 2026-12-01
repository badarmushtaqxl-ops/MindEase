from datetime import date
from uuid import UUID

from fastapi import APIRouter, Depends, File, Form, Query, Response, UploadFile
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import get_settings
from app.core.deps import CurrentUser, db_session, require_role
from app.core.errors import AppError
from app.ml import speech
from app.modules.diary import service
from app.modules.diary.schemas import DiaryDay, DiaryEntry, DiaryIn, Transcript, VoiceLanguage
from app.modules.questionnaire.service import local_today

student = require_role("student")

# Student-only. The diary is private: RLS returns only the student's own rows
# (a counselor reads only with active consent, through the counselor module).
router = APIRouter(prefix="/api/v1/diary", tags=["diary"], dependencies=[Depends(student)])


@router.get("", response_model=DiaryDay)
async def get_day(
    day: date | None = Query(default=None, alias="date", description="YYYY-MM-DD, default today"),
    user: CurrentUser = Depends(student),
    session: AsyncSession = Depends(db_session),
) -> dict:
    d = day or local_today()
    return {"checkin_date": d, "entry": await service.for_day(session, user.id, d)}


@router.post("", response_model=DiaryEntry, status_code=201)
async def create(
    body: DiaryIn,
    user: CurrentUser = Depends(student),
    session: AsyncSession = Depends(db_session),
) -> dict:
    """Today's diary. Safety check first; if safety_flag is true the app shows
    the help message before anything else. Saving is never blocked."""
    return await service.create_today(session, user, body.text, body.language, body.source)


@router.put("/{entry_id}", response_model=DiaryEntry)
async def update(
    entry_id: UUID,
    body: DiaryIn,
    session: AsyncSession = Depends(db_session),
) -> dict:
    return await service.update(session, entry_id, body.text, body.language, body.source)


@router.delete("/{entry_id}", status_code=204)
async def delete(entry_id: UUID, session: AsyncSession = Depends(db_session)) -> Response:
    await service.delete(session, entry_id)
    return Response(status_code=204)


AUDIO_SUFFIXES = {".m4a", ".aac", ".mp4", ".wav", ".mp3", ".ogg", ".opus", ".webm", ".3gp", ".amr"}
VOICE_DOWN = "Voice is not available right now. Please type your diary instead."


@router.post("/voice", response_model=Transcript)
async def voice(
    file: UploadFile = File(description="voice note, at most 2 minutes"),
    language: VoiceLanguage = Form(default="auto"),
) -> dict:
    """Voice note → text with Whisper. Nothing is saved: the student corrects
    the text, then saves the diary as usual (POST /diary with source=voice).
    The audio is deleted right after transcribing."""
    suffix = "." + (file.filename or "").rsplit(".", 1)[-1].lower() if file.filename else ""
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
        result = await speech.transcribe_upload(data, suffix, language)
    except speech.AudioTooLong:
        raise AppError(413, "audio_too_long", "Voice notes can be up to 2 minutes.") from None
    except speech.SpeechUnavailable:
        raise AppError(503, "stt_unavailable", VOICE_DOWN) from None
    if not result["text"]:
        raise AppError(
            422, "no_speech", "We could not hear any words. Please try again or type instead."
        )
    return result
