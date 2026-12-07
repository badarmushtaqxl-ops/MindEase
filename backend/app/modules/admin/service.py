"""M10 admin (Umayya). COUNTS ONLY (rule 14): every number about students'
wellbeing comes from app.admin_* SQL functions that hide groups smaller than
5. There is no route here — and no database policy — that returns a diary, a
chat, a counselor note or one student's stress result."""

from uuid import UUID

from sqlalchemy import text
from sqlalchemy.exc import DBAPIError
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.dberrors import INSUFFICIENT_PRIVILEGE, NO_DATA_FOUND, sqlstate
from app.core.deps import CurrentUser
from app.core.errors import AppError


async def _log(session, action, category, kind=None, target=None) -> None:
    await session.execute(
        text("select app.log_activity(:a, :c, :k, :t)"),
        {"a": action, "c": category, "k": kind, "t": target},
    )


async def overview(session: AsyncSession) -> dict:
    return dict(
        (await session.execute(text("select * from app.admin_overview()"))).mappings().one()
    )


async def counts(session: AsyncSession) -> dict:
    return dict((await session.execute(text("select * from app.admin_counts()"))).mappings().one())


async def level_totals(session: AsyncSession, days: int) -> dict:
    row = (
        (await session.execute(text("select * from app.admin_level_totals(:d)"), {"d": days}))
        .mappings()
        .one()
    )
    return {"days": days, **row}


async def active_students(session: AsyncSession, days: int) -> dict:
    n = (await session.execute(text("select app.admin_active_students(:d)"), {"d": days})).scalar()
    return {"days": days, "students": n}


async def active_by_day(session: AsyncSession, days: int) -> list[dict]:
    rows = (
        await session.execute(text("select * from app.admin_active_by_day(:d)"), {"d": days})
    ).mappings()
    return [dict(r) for r in rows]


async def content_stats(session: AsyncSession) -> list[dict]:
    rows = (await session.execute(text("select * from app.admin_content_stats()"))).mappings()
    decimals = ("avg_before", "avg_after", "avg_improvement")
    return [{**r, **{k: None if r[k] is None else float(r[k]) for k in decimals}} for r in rows]


async def accounts(
    session: AsyncSession, role: str | None, status: str | None, q: str | None
) -> list[dict]:
    rows = (
        await session.execute(
            text(
                """
                select u.id, u.full_name, u.email, u.role, u.status, u.created_at,
                       case when u.role = 'counselor' then coalesce(p.verified, false) end
                         as counselor_verified
                from app.users u
                left join app.counselor_profiles p on p.user_id = u.id
                where (cast(:role as text) is null or u.role = :role)
                  and (cast(:status as text) is null or u.status = :status)
                  and (cast(:q as text) is null or u.full_name ilike :q or u.email ilike :q)
                order by u.created_at desc
                limit 200
                """
            ),
            {"role": role, "status": status, "q": f"%{q.strip()[:60]}%" if q else None},
        )
    ).mappings()
    return [dict(r) for r in rows]


async def _account(session: AsyncSession, user_id: UUID) -> dict:
    found = [a for a in await accounts(session, None, None, None) if a["id"] == user_id]
    if not found:
        raise AppError(404, "account_not_found", "Account not found.")
    return found[0]


async def set_status(session: AsyncSession, admin: CurrentUser, user_id: UUID, status: str) -> dict:
    try:
        await session.execute(
            text("select app.admin_set_user_status(:u, :s)"), {"u": user_id, "s": status}
        )
    except DBAPIError as exc:
        code = sqlstate(exc)
        if code == NO_DATA_FOUND:
            raise AppError(404, "account_not_found", "Account not found.") from None
        if code == INSUFFICIENT_PRIVILEGE:
            raise AppError(409, "own_account", "You cannot change your own account.") from None
        raise
    await _log(
        session,
        "account_reactivated" if status == "active" else "account_deactivated",
        "account",
        "user",
        user_id,
    )
    return await _account(session, user_id)


async def verify_counselor(session: AsyncSession, user_id: UUID, verified: bool) -> dict:
    try:
        await session.execute(
            text("select app.admin_verify_counselor(:u, :v)"), {"u": user_id, "v": verified}
        )
    except DBAPIError as exc:
        if sqlstate(exc) == NO_DATA_FOUND:
            raise AppError(
                404, "counselor_profile_missing", "This counselor has not filled in a profile."
            ) from None
        raise
    await _log(
        session,
        "counselor_approved" if verified else "counselor_unapproved",
        "account",
        "user",
        user_id,
    )
    return await _account(session, user_id)


async def activity_log(session: AsyncSession, limit: int) -> list[dict]:
    # target_name (the "On" column): a counselor's / admin's name, a student's
    # MASKED email (students stay unnamed), the content title, or the
    # appointment's time and counselor. Never text from a post, diary or note.
    rows = (
        await session.execute(
            text(
                "select l.id, l.actor_role, "
                "case when l.actor_role <> 'student' then u.full_name end as actor_name, "
                "l.action, l.category, l.target_kind, l.target_id, l.created_at, "
                "case l.target_kind "
                "when 'user' then (select case when t.role = 'student' "
                r"  then coalesce(regexp_replace(t.email, '^(.)[^@]*', '\1***'), 'A student') "
                r"  else coalesce(t.full_name, regexp_replace(t.email, '^(.)[^@]*', '\1***'), "
                "  'An account') end from app.users t where t.id = l.target_id) "
                "when 'content' then (select c.title ->> 'en' from app.content_items c "
                "  where c.id = l.target_id) "
                "when 'appointment' then (select 'Appointment ' "
                "  || to_char(a.starts_at, 'DD Mon YYYY HH24:MI') "
                "  || coalesce(' with ' || app.party_name(a.counselor_id), '') "
                "  from app.appointments a where a.id = l.target_id) "
                "when 'post' then 'Reported post' "
                "when 'reply' then 'Reported reply' "
                "end as target_name "
                "from app.activity_log l left join app.users u on u.id = l.actor_id "
                "order by l.created_at desc limit :n"
            ),
            {"n": limit},
        )
    ).mappings()
    return [dict(r) for r in rows]


async def appointments_panel(session: AsyncSession, limit: int = 20) -> list[dict]:
    rows = (
        await session.execute(
            text(
                "select a.id, a.starts_at, app.party_name(a.counselor_id) as counselor_name, "
                "a.session_type, a.status from app.appointments a "
                "order by a.starts_at desc limit :n"
            ),
            {"n": limit},
        )
    ).mappings()
    return [dict(r) for r in rows]


async def appointment_counts(session: AsyncSession) -> dict:
    row = (
        (
            await session.execute(
                text(
                    """
                    select
                      count(*) filter (where status = 'pending') as pending,
                      count(*) filter (where status = 'confirmed') as confirmed,
                      count(*) filter (where status = 'completed') as completed,
                      count(*) filter (where status = 'rejected') as rejected,
                      count(*) filter (where status = 'cancelled') as cancelled,
                      count(*) filter (where status in ('pending', 'confirmed')
                                         and starts_at > now()) as upcoming,
                      count(*) filter (where payment_status = 'unpaid'
                                         and status in ('pending', 'confirmed')) as unpaid
                    from app.appointments
                    """
                )
            )
        )
        .mappings()
        .one()
    )
    return dict(row)


async def log(session: AsyncSession, action: str, category: str, kind=None, target=None) -> None:
    await _log(session, action, category, kind, target)
