from uuid import UUID

from fastapi import APIRouter, Depends, Query, Response
from sqlalchemy import text
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.deps import CurrentUser, db_session, require_role, verified_counselor
from app.core.errors import AppError
from app.modules.appointments import service
from app.modules.appointments.schemas import (
    AcceptIn,
    Appointment,
    BookIn,
    Consent,
    ConsentIn,
    CounselorCard,
    CounselorProfile,
    CounselorProfileIn,
    Note,
    NoteEdit,
    NoteIn,
    Notification,
    SharedStudent,
)
from app.modules.results import service as results_service
from app.modules.results.schemas import CombinedResult

student = require_role("student")
counselor = require_role("counselor")
_party_role = require_role("student", "counselor")


async def party(
    user: CurrentUser = Depends(_party_role), session: AsyncSession = Depends(db_session)
) -> CurrentUser:
    """A student, or a VERIFIED counselor (rule 11)."""
    if user.role == "counselor":
        ok = (await session.execute(text("select app.is_verified_counselor()"))).scalar()
        if not ok:
            raise AppError(
                403, "counselor_not_verified", "Your counselor account is not verified yet."
            )
    return user


# ---------------------------------------------------------------- student side
counselors_router = APIRouter(
    prefix="/api/v1/counselors", tags=["appointments"], dependencies=[Depends(student)]
)


@counselors_router.get("", response_model=list[CounselorCard])
async def list_counselors(session: AsyncSession = Depends(db_session)) -> list[dict]:
    """Verified counselors with their fee (0 = free) and session types."""
    return await service.counselors(session)


consents_router = APIRouter(
    prefix="/api/v1/consents", tags=["consent"], dependencies=[Depends(student)]
)


@consents_router.get("", response_model=list[Consent])
async def my_consents(
    user: CurrentUser = Depends(student), session: AsyncSession = Depends(db_session)
) -> list[dict]:
    return await service.consents(session, user)


@consents_router.put("/{counselor_id}", response_model=Consent)
async def set_consent(
    counselor_id: UUID,
    body: ConsentIn,
    user: CurrentUser = Depends(student),
    session: AsyncSession = Depends(db_session),
) -> dict:
    """Share my results, habits and diary with this counselor (on) or stop at
    once (off). Rule 13."""
    return await service.set_consent(session, user, counselor_id, body.active)


# ---------------------------------------------------------------- both sides
appointments_router = APIRouter(
    prefix="/api/v1/appointments", tags=["appointments"], dependencies=[Depends(party)]
)


@appointments_router.post("", response_model=Appointment, status_code=201)
async def book(
    body: BookIn, user: CurrentUser = Depends(student), session: AsyncSession = Depends(db_session)
) -> dict:
    """Student books a verified counselor. Free → no payment; paid → payment
    status "unpaid" until M12 (Polar) confirms it."""
    return await service.book(session, user, body)


@appointments_router.get("", response_model=list[Appointment])
async def mine(
    user: CurrentUser = Depends(party), session: AsyncSession = Depends(db_session)
) -> list[dict]:
    return await service.mine(session, user)


@appointments_router.post("/{appointment_id}/cancel", response_model=Appointment)
async def cancel(
    appointment_id: UUID,
    user: CurrentUser = Depends(party),
    session: AsyncSession = Depends(db_session),
) -> dict:
    return await service.set_status(session, user, appointment_id, "cancelled")


@appointments_router.post("/{appointment_id}/accept", response_model=Appointment)
async def accept(
    appointment_id: UUID,
    body: AcceptIn | None = None,
    user: CurrentUser = Depends(verified_counselor),
    session: AsyncSession = Depends(db_session),
) -> dict:
    return await service.set_status(
        session, user, appointment_id, "confirmed", (body or AcceptIn()).meeting_link
    )


@appointments_router.post("/{appointment_id}/reject", response_model=Appointment)
async def reject(
    appointment_id: UUID,
    user: CurrentUser = Depends(verified_counselor),
    session: AsyncSession = Depends(db_session),
) -> dict:
    return await service.set_status(session, user, appointment_id, "rejected")


@appointments_router.post("/{appointment_id}/complete", response_model=Appointment)
async def complete(
    appointment_id: UUID,
    user: CurrentUser = Depends(verified_counselor),
    session: AsyncSession = Depends(db_session),
) -> dict:
    return await service.set_status(session, user, appointment_id, "completed")


# ---------------------------------------------------------------- counselor portal
counselor_router = APIRouter(
    prefix="/api/v1/counselor", tags=["counselor"], dependencies=[Depends(counselor)]
)


@counselor_router.get("/profile", response_model=CounselorProfile)
async def my_profile(
    user: CurrentUser = Depends(counselor), session: AsyncSession = Depends(db_session)
) -> dict:
    return await service.my_profile(session, user)


@counselor_router.put("/profile", response_model=CounselorProfile)
async def save_profile(
    body: CounselorProfileIn,
    user: CurrentUser = Depends(counselor),
    session: AsyncSession = Depends(db_session),
) -> dict:
    """Fill in before verification; only the admin sets "verified"."""
    return await service.save_profile(session, user, body)


@counselor_router.get("/students", response_model=list[SharedStudent])
async def shared_students(
    user: CurrentUser = Depends(verified_counselor), session: AsyncSession = Depends(db_session)
) -> list[dict]:
    """Students who share their records with me now (consent active)."""
    return await service.shared_students(session, user)


@counselor_router.get("/students/{student_id}/results", response_model=list[CombinedResult])
async def student_results(
    student_id: UUID,
    user: CurrentUser = Depends(verified_counselor),
    session: AsyncSession = Depends(db_session),
) -> list[dict]:
    """Only while that student's consent for me is active (rule 13)."""
    await service.require_share(session, student_id)
    return await results_service.shared_results(session, student_id)


@counselor_router.get("/notes", response_model=list[Note])
async def notes(
    student_id: UUID | None = Query(default=None),
    user: CurrentUser = Depends(verified_counselor),
    session: AsyncSession = Depends(db_session),
) -> list[dict]:
    """My own notes only (rule 15)."""
    return await service.notes(session, user, student_id)


@counselor_router.post("/notes", response_model=Note, status_code=201)
async def add_note(
    body: NoteIn,
    user: CurrentUser = Depends(verified_counselor),
    session: AsyncSession = Depends(db_session),
) -> dict:
    return await service.add_note(session, user, body)


@counselor_router.put("/notes/{note_id}", response_model=Note)
async def edit_note(
    note_id: UUID,
    body: NoteEdit,
    user: CurrentUser = Depends(verified_counselor),
    session: AsyncSession = Depends(db_session),
) -> dict:
    return await service.edit_note(session, note_id, body.body)


@counselor_router.delete("/notes/{note_id}", status_code=204)
async def delete_note(
    note_id: UUID,
    user: CurrentUser = Depends(verified_counselor),
    session: AsyncSession = Depends(db_session),
) -> Response:
    await service.delete_note(session, note_id)
    return Response(status_code=204)


# ---------------------------------------------------------------- notifications
_anyone = require_role("student", "counselor", "admin")
notifications_router = APIRouter(
    prefix="/api/v1/notifications", tags=["notifications"], dependencies=[Depends(_anyone)]
)


@notifications_router.get("", response_model=list[Notification])
async def notifications(
    user: CurrentUser = Depends(_anyone), session: AsyncSession = Depends(db_session)
) -> list[dict]:
    return await service.notifications(session, user)


@notifications_router.post("/read-all")
async def read_all(
    user: CurrentUser = Depends(_anyone), session: AsyncSession = Depends(db_session)
) -> dict:
    return {"marked": await service.mark_read(session, user, None)}


@notifications_router.post("/{notification_id}/read")
async def read_one(
    notification_id: UUID,
    user: CurrentUser = Depends(_anyone),
    session: AsyncSession = Depends(db_session),
) -> dict:
    return {"marked": await service.mark_read(session, user, notification_id)}
