from datetime import date
from uuid import UUID

from fastapi import APIRouter, Depends, File, Form, Query, Response, UploadFile
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.deps import CurrentUser, db_session, require_role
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


VOICE_DOWN = "Voice is not available right now. Please type your diary instead."


@router.post("/voice", response_model=Transcript)
async def voice(
    file: UploadFile = File(description="voice note, at most 2 minutes"),
    language: VoiceLanguage = Form(default="auto"),
) -> dict:
    """Voice note → text with Whisper. Nothing is saved: the student corrects
    the text, then saves the diary as usual (POST /diary with source=voice).
    The audio is deleted right after transcribing."""
    return await speech.transcribe_request(file, language, VOICE_DOWN)
