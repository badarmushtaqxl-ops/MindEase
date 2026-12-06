"""M9 booking, consent, counsellor portal and notifications (Umayya's screens).

The database is the second wall: RLS decides who sees a booking or a note,
the guard trigger decides which status change is allowed, the consent check
(app.has_active_share) decides what a counsellor may read (rule 13), and
notes are readable only by their author (rule 15)."""

import json
from datetime import UTC, datetime, timedelta
from uuid import UUID

from sqlalchemy import text
from sqlalchemy.exc import DBAPIError
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.dberrors import INSUFFICIENT_PRIVILEGE, UNIQUE_VIOLATION, sqlstate
from app.core.deps import CurrentUser
from app.core.errors import AppError

BOOK_AHEAD_DAYS = 60
SLOT_MINUTES = 15

_APPT = (
    "a.id, a.student_id, a.counselor_id, app.party_name(a.student_id) as student_name, "
    "app.party_name(a.counselor_id) as counselor_name, a.starts_at, a.duration_min, "
    "a.session_type, a.fee_pkr, a.payment_status, a.status, a.student_note, a.meeting_link, "
    "a.created_at"
)


async def _log(session: AsyncSession, action: str, category: str, kind=None, target=None) -> None:
    await session.execute(
        text("select app.log_activity(:a, :c, :k, :t)"),
        {"a": action, "c": category, "k": kind, "t": target},
    )


# ----------------------------------------------------------------- counsellors
async def counselors(session: AsyncSession) -> list[dict]:
    rows = (
        await session.execute(
            text(
                "select p.user_id, coalesce(app.party_name(p.user_id), '') as name, p.title, "
                "p.specialization, p.bio, p.fee_pkr, p.session_types, p.languages "
                "from app.counselor_profiles p where p.verified order by name"
            )
        )
    ).mappings()
    return [dict(r) for r in rows]


async def my_profile(session: AsyncSession, user: CurrentUser) -> dict:
    row = (
        (
            await session.execute(
                text(
                    "select user_id, title, specialization, bio, fee_pkr, session_types, "
                    "languages, verified from app.counselor_profiles where user_id = :u"
                ),
                {"u": user.id},
            )
        )
        .mappings()
        .first()
    )
    if row is None:
        raise AppError(404, "counselor_profile_missing", "Please fill in your counselor profile.")
    return dict(row)


async def save_profile(session: AsyncSession, user: CurrentUser, body) -> dict:
    await session.execute(
        text(
            """
            insert into app.counselor_profiles
              (user_id, title, specialization, bio, fee_pkr, session_types, languages)
            values (:u, :title, :spec, :bio, :fee, :types, :langs)
            on conflict (user_id) do update set
              title = excluded.title, specialization = excluded.specialization,
              bio = excluded.bio, fee_pkr = excluded.fee_pkr,
              session_types = excluded.session_types, languages = excluded.languages
            """
        ),
        {
            "u": user.id,
            "title": body.title,
            "spec": body.specialization,
            "bio": body.bio,
            "fee": body.fee_pkr,
            "types": list(dict.fromkeys(body.session_types)),
            "langs": list(dict.fromkeys(body.languages)),
        },
    )
    return await my_profile(session, user)


# ----------------------------------------------------------------- appointments
async def _get(session: AsyncSession, appointment_id: UUID) -> dict:
    row = (
        (
            await session.execute(
                text(f"select {_APPT} from app.appointments a where a.id = :id"),  # noqa: S608
                {"id": appointment_id},
            )
        )
        .mappings()
        .first()
    )
    if row is None:
        raise AppError(404, "appointment_not_found", "Appointment not found.")
    return dict(row)


def _check_time(starts_at: datetime) -> datetime:
    if starts_at.tzinfo is None:
        raise AppError(422, "time_zone_missing", "Send the time with its time zone.")
    t = starts_at.astimezone(UTC)
    now = datetime.now(UTC)
    if t <= now + timedelta(minutes=30):
        raise AppError(422, "time_too_soon", "Please choose a time at least 30 minutes from now.")
    if t > now + timedelta(days=BOOK_AHEAD_DAYS):
        raise AppError(422, "time_too_far", "You can book up to 60 days ahead.")
    if t.minute % SLOT_MINUTES or t.second or t.microsecond:
        raise AppError(422, "time_not_on_slot", "Please choose a time on the quarter hour.")
    return t


async def book(session: AsyncSession, user: CurrentUser, body) -> dict:
    starts = _check_time(body.starts_at)
    card = (
        (
            await session.execute(
                text(
                    "select fee_pkr, session_types from app.counselor_profiles "
                    "where user_id = :c and verified and app.counselor_fee(:c) is not null"
                ),
                {"c": body.counselor_id},
            )
        )
        .mappings()
        .first()
    )
    if card is None:
        raise AppError(404, "counselor_not_found", "This counselor is not available.")
    if body.session_type not in card["session_types"]:
        raise AppError(422, "session_type_not_offered", "This counselor does not offer that type.")
    try:
        new_id = (
            await session.execute(
                text(
                    """
                    insert into app.appointments
                      (student_id, counselor_id, starts_at, session_type, fee_pkr,
                       payment_status, student_note)
                    values (:s, :c, :t, :type, :fee, :pay, :note)
                    returning id
                    """
                ),
                {
                    "s": user.id,
                    "c": body.counselor_id,
                    "t": starts,
                    "type": body.session_type,
                    "fee": card["fee_pkr"],
                    "pay": "not_needed" if card["fee_pkr"] == 0 else "unpaid",
                    "note": (body.note or "").strip() or None,
                },
            )
        ).scalar_one()
    except DBAPIError as exc:
        if sqlstate(exc) == UNIQUE_VIOLATION:
            raise AppError(
                409, "slot_taken", "This time is already booked. Pick another."
            ) from None
        raise
    await session.execute(
        text("select app.notify_appointment(:id, 'appointment_booked')"), {"id": new_id}
    )
    await _log(session, "appointment_booked", "appointment")
    return await _get(session, new_id)


async def mine(session: AsyncSession, user: CurrentUser) -> list[dict]:
    rows = (
        await session.execute(
            text(
                f"select {_APPT} from app.appointments a "  # noqa: S608
                "where a.student_id = :u or a.counselor_id = :u order by a.starts_at desc limit 100"
            ),
            {"u": user.id},
        )
    ).mappings()
    return [dict(r) for r in rows]


_KIND = {
    "confirmed": "appointment_confirmed",
    "rejected": "appointment_rejected",
    "cancelled": "appointment_cancelled",
    "completed": "appointment_completed",
}


async def set_status(
    session: AsyncSession,
    user: CurrentUser,
    appointment_id: UUID,
    status: str,
    meeting_link: str | None = None,
) -> dict:
    await _get(session, appointment_id)  # 404 if not a party (RLS)
    try:
        found = (
            await session.execute(
                text(
                    "update app.appointments set status = :s, "
                    "meeting_link = coalesce(:link, meeting_link) where id = :id returning id"
                ),
                {"s": status, "link": meeting_link, "id": appointment_id},
            )
        ).scalar_one_or_none()
    except DBAPIError as exc:
        if sqlstate(exc) == INSUFFICIENT_PRIVILEGE:
            raise AppError(
                409, "status_change_not_allowed", "This appointment cannot be changed that way."
            ) from None
        raise
    if found is None:
        raise AppError(404, "appointment_not_found", "Appointment not found.")
    await session.execute(
        text("select app.notify_appointment(:id, :k)"), {"id": appointment_id, "k": _KIND[status]}
    )
    await _log(session, f"appointment_{status}", "appointment", "appointment", appointment_id)
    return await _get(session, appointment_id)


# ----------------------------------------------------------------- consent
async def consents(session: AsyncSession, user: CurrentUser) -> list[dict]:
    rows = (
        await session.execute(
            text(
                "select counselor_id, app.party_name(counselor_id) as counselor_name, active, "
                "granted_at, withdrawn_at from app.consents where student_id = :u "
                "order by granted_at desc"
            ),
            {"u": user.id},
        )
    ).mappings()
    return [dict(r) for r in rows]


async def set_consent(
    session: AsyncSession, user: CurrentUser, counselor_id: UUID, active: bool
) -> dict:
    if active:
        ok = (
            await session.execute(text("select app.counselor_fee(:c)"), {"c": counselor_id})
        ).scalar_one_or_none()
        if ok is None:
            raise AppError(404, "counselor_not_found", "This counselor is not available.")
    else:
        exists = (
            await session.execute(
                text("select 1 from app.consents where student_id = :u and counselor_id = :c"),
                {"u": user.id, "c": counselor_id},
            )
        ).first()
        if exists is None:
            raise AppError(404, "consent_not_found", "No sharing to stop.")
    await session.execute(
        text(
            """
                insert into app.consents (student_id, counselor_id, active)
                values (:u, :c, :a)
                on conflict (student_id, counselor_id, scope) do update set
                  active = excluded.active,
                  granted_at = case when excluded.active and not app.consents.active
                                    then now() else app.consents.granted_at end,
                  withdrawn_at = case when excluded.active then null else now() end
                """
        ),
        {"u": user.id, "c": counselor_id, "a": active},
    )
    await session.execute(
        text("select app.notify_consent(:c, :a)"), {"c": counselor_id, "a": active}
    )
    await _log(session, "consent_given" if active else "consent_withdrawn", "account")
    return next(c for c in await consents(session, user) if c["counselor_id"] == counselor_id)


# ----------------------------------------------------------------- counsellor portal
async def shared_students(session: AsyncSession, user: CurrentUser) -> list[dict]:
    rows = (
        await session.execute(
            text(
                "select c.student_id, u.full_name as name, c.granted_at as sharing_since "
                "from app.consents c join app.users u on u.id = c.student_id "
                "where c.counselor_id = :me and c.active order by u.full_name"
            ),
            {"me": user.id},
        )
    ).mappings()
    return [dict(r) for r in rows]


async def require_share(session: AsyncSession, student_id: UUID) -> None:
    ok = (
        await session.execute(text("select app.has_active_share(:s)"), {"s": student_id})
    ).scalar()
    if not ok:
        raise AppError(404, "no_consent", "This student is not sharing records with you.")


_NOTE = "id, student_id, appointment_id, body, created_at, updated_at"


async def notes(session: AsyncSession, user: CurrentUser, student_id: UUID | None) -> list[dict]:
    rows = (
        await session.execute(
            text(
                f"select {_NOTE} from app.counselor_notes where counselor_id = :me "  # noqa: S608
                "and (cast(:s as uuid) is null or student_id = :s) order by created_at desc"
            ),
            {"me": user.id, "s": student_id},
        )
    ).mappings()
    return [dict(r) for r in rows]


async def add_note(session: AsyncSession, user: CurrentUser, body) -> dict:
    try:
        row = (
            (
                await session.execute(
                    text(
                        "insert into app.counselor_notes (counselor_id, student_id, "  # noqa: S608
                        f"appointment_id, body) values (:me, :s, :a, :b) returning {_NOTE}"
                    ),
                    {"me": user.id, "s": body.student_id, "a": body.appointment_id, "b": body.body},
                )
            )
            .mappings()
            .one()
        )
    except DBAPIError as exc:
        if sqlstate(exc) in (INSUFFICIENT_PRIVILEGE,):
            raise AppError(
                403, "not_your_student", "Notes are only for students with a confirmed session."
            ) from None
        raise
    return dict(row)


async def edit_note(session: AsyncSession, note_id: UUID, body: str) -> dict:
    row = (
        (
            await session.execute(
                text(f"update app.counselor_notes set body = :b where id = :id returning {_NOTE}"),  # noqa: S608
                {"b": body, "id": note_id},
            )
        )
        .mappings()
        .first()
    )
    if row is None:
        raise AppError(404, "note_not_found", "Note not found.")
    return dict(row)


async def delete_note(session: AsyncSession, note_id: UUID) -> None:
    found = (
        await session.execute(
            text("delete from app.counselor_notes where id = :id returning id"), {"id": note_id}
        )
    ).scalar_one_or_none()
    if found is None:
        raise AppError(404, "note_not_found", "Note not found.")


# ----------------------------------------------------------------- notifications
async def notifications(session: AsyncSession, user: CurrentUser) -> list[dict]:
    rows = (
        await session.execute(
            text(
                "select id, kind, data, is_read, created_at from app.notifications "
                "where user_id = :u order by created_at desc limit 50"
            ),
            {"u": user.id},
        )
    ).mappings()
    out = []
    for r in rows:
        d = dict(r)
        if isinstance(d["data"], str):
            d["data"] = json.loads(d["data"])
        out.append(d)
    return out


async def mark_read(session: AsyncSession, user: CurrentUser, note_id: UUID | None) -> int:
    res = await session.execute(
        text(
            "update app.notifications set is_read = true where user_id = :u and not is_read "
            "and (cast(:id as uuid) is null or id = :id)"
        ),
        {"u": user.id, "id": note_id},
    )
    return res.rowcount
