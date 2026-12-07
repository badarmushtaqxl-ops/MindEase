from uuid import UUID

from fastapi import APIRouter, Depends, File, Form, Response, UploadFile
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.deps import CurrentUser, db_session, require_role
from app.ml import speech
from app.modules.chat import service
from app.modules.chat.schemas import (
    ChatSession,
    ChatSessionDetail,
    ChatTranscript,
    MessageIn,
    SendResult,
    SessionIn,
    SessionPatch,
    VoiceLanguage,
)

student = require_role("student")

# Student-only. A counselor reads chats only with consent, through M9; the
# admin never (rule 14).
router = APIRouter(prefix="/api/v1/chat", tags=["chat"], dependencies=[Depends(student)])


@router.post("/sessions", response_model=ChatSession, status_code=201)
async def create_session(
    body: SessionIn | None = None,
    user: CurrentUser = Depends(student),
    session: AsyncSession = Depends(db_session),
) -> dict:
    return await service.create_session(session, user, (body or SessionIn()).use_result)


@router.get("/sessions", response_model=list[ChatSession])
async def list_sessions(
    user: CurrentUser = Depends(student), session: AsyncSession = Depends(db_session)
) -> list[dict]:
    return await service.list_sessions(session, user)


@router.get("/sessions/{session_id}", response_model=ChatSessionDetail)
async def get_session(
    session_id: UUID,
    user: CurrentUser = Depends(student),
    session: AsyncSession = Depends(db_session),
) -> dict:
    return await service.get_session(session, user, session_id)


@router.patch("/sessions/{session_id}", response_model=ChatSession)
async def set_consent(
    session_id: UUID,
    body: SessionPatch,
    user: CurrentUser = Depends(student),
    session: AsyncSession = Depends(db_session),
) -> dict:
    """The consent switch at the top of the chat (use my latest result)."""
    return await service.set_use_result(session, user, session_id, body.use_result)


@router.post("/sessions/{session_id}/messages", response_model=SendResult, status_code=201)
async def send(
    session_id: UUID,
    body: MessageIn,
    user: CurrentUser = Depends(student),
    session: AsyncSession = Depends(db_session),
) -> dict:
    """Safety check first: if show_help is true the app shows the help message
    before anything else, and the text was NOT sent to the AI (reply is null).
    429 chat_limit after the daily limit; 503 ai_busy if the AI fails (keep the text)."""
    return await service.send(session, user, session_id, body.text, body.language, body.source)


@router.delete("/sessions/{session_id}", status_code=204)
async def delete_session(
    session_id: UUID,
    user: CurrentUser = Depends(student),
    session: AsyncSession = Depends(db_session),
) -> Response:
    await service.delete_session(session, user, session_id)
    return Response(status_code=204)


VOICE_DOWN = "Voice is not available right now. Please type your message instead."


@router.post("/voice", response_model=ChatTranscript)
async def voice(
    file: UploadFile = File(description="voice message, at most 2 minutes"),
    language: VoiceLanguage = Form(default="auto"),
) -> dict:
    """Voice message → text with Whisper (same as the diary). Nothing is saved
    and nothing goes to the AI: the student edits the text, then sends it as a
    normal message (source=voice), which gets the safety check first. The audio
    is deleted right after transcribing."""
    return await speech.transcribe_request(file, language, VOICE_DOWN)
