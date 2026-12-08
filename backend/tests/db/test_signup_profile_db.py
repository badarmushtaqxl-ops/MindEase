"""The sign-up trigger on auth.users (migrations 20261207000018 and
20261209000019: name, age and department are checked; bad sign-ups refused).

The test shim's auth.users has only an id, so each test adds the two columns
Supabase has (email, raw_user_meta_data) inside a transaction that is rolled
back: nothing stays behind in the throwaway database.
"""

import json
import uuid

import asyncpg
import pytest

from tests.db.conftest import needs_db

pytestmark = needs_db


async def _signup(admin, email, meta):
    uid = uuid.uuid4()
    await admin.execute(
        "insert into auth.users (id, email, raw_user_meta_data) values ($1, $2, $3::jsonb)",
        uid,
        email,
        json.dumps(meta) if meta is not None else None,
    )
    return uid


@pytest.fixture
async def tx(admin):
    t = admin.transaction()
    await t.start()
    await admin.execute(
        "alter table auth.users add column if not exists email text, "
        "add column if not exists raw_user_meta_data jsonb"
    )
    yield admin
    await t.rollback()


STUDENT = {"account_type": "student", "full_name": "Ali Raza", "age": 20, "department": "cs"}


async def test_student_by_default(tx):
    uid = await _signup(
        tx,
        " New.Student@Example.com ",
        {"full_name": "  Ali   Raza ", "age": 21, "department": "se"},
    )
    row = await tx.fetchrow(
        "select role, full_name, email, status, age, department from app.users where id = $1",
        uid,
    )
    assert dict(row) == {
        "role": "student",
        "full_name": "Ali Raza",
        "email": "new.student@example.com",
        "status": "active",
        "age": 21,
        "department": "se",
    }
    assert (
        await tx.fetchval("select count(*) from app.counselor_profiles where user_id = $1", uid)
        == 0
    )


async def test_no_metadata_is_refused(tx):
    """A student sign-up must bring a valid name, age and department."""
    with pytest.raises(asyncpg.InvalidParameterValueError, match="invalid_name"):
        await _signup(tx, "plain@example.com", None)


async def test_urdu_name_and_age_as_text(tx):
    uid = await _signup(tx, "urdu@example.com", {**STUDENT, "full_name": "محمد ریحان", "age": "19"})
    row = await tx.fetchrow("select full_name, age from app.users where id = $1", uid)
    assert dict(row) == {"full_name": "محمد ریحان", "age": 19}


@pytest.mark.parametrize(
    ("change", "code"),
    [
        ({"full_name": ""}, "invalid_name"),
        ({"full_name": "   "}, "invalid_name"),
        ({"full_name": "A"}, "invalid_name"),
        ({"full_name": "Ali2"}, "invalid_name"),
        ({"full_name": "M. Ali"}, "invalid_name"),
        ({"full_name": "Abdul-Rehman"}, "invalid_name"),
        ({"full_name": "علی۲"}, "invalid_name"),
        ({"full_name": "A" * 51}, "invalid_name"),
        ({"age": 14}, "age_out_of_range"),
        ({"age": 31}, "age_out_of_range"),
        ({"age": "twenty"}, "age_out_of_range"),
        ({"age": None}, "age_out_of_range"),
        ({"department": "Computer Science"}, "unknown_department"),
        ({"department": None}, "unknown_department"),
    ],
)
async def test_bad_student_sign_up_is_refused(tx, change, code):
    email = f"{uuid.uuid4().hex[:8]}@example.com"
    with pytest.raises(asyncpg.InvalidParameterValueError, match=code):
        await _signup(tx, email, {**STUDENT, **change})


async def test_age_and_department_constraints(tx):
    uid = await _signup(tx, "c1@example.com", STUDENT)
    for sql in (
        "update app.users set age = 40 where id = $1",
        "update app.users set department = 'law' where id = $1",
    ):
        with pytest.raises(asyncpg.CheckViolationError):
            async with tx.transaction():  # savepoint
                await tx.execute(sql, uid)


async def _as(tx, uid):
    await tx.execute("set local role authenticated")
    await tx.execute(
        "select set_config('request.jwt.claims', $1, true)",
        json.dumps({"sub": str(uid), "role": "authenticated"}),
    )


async def test_student_updates_only_own_profile_columns(tx):
    me = await _signup(tx, "me@example.com", STUDENT)
    other = await _signup(tx, "other@example.com", {**STUDENT, "full_name": "Sara Khan"})
    await _as(tx, me)
    await tx.execute("update app.users set age = 25, department = 'phy' where id = $1", me)
    # Another student's row: RLS hides it, nothing changes.
    await tx.execute("update app.users set age = 26 where id = $1", other)
    # Role / status / email stay out of reach (no column grant).
    for sql in (
        "update app.users set role = 'admin' where id = $1",
        "update app.users set status = 'deleted' where id = $1",
        "update app.users set email = 'x@x.com' where id = $1",
    ):
        with pytest.raises(asyncpg.InsufficientPrivilegeError):
            async with tx.transaction():  # savepoint: the error ends only this part
                await tx.execute(sql, me)
    await tx.execute("reset role")
    rows = await tx.fetch(
        "select id, role, age, department from app.users where id = any($1::uuid[])", [me, other]
    )
    by_id = {r["id"]: dict(r) for r in rows}
    assert by_id[me] == {"id": me, "role": "student", "age": 25, "department": "phy"}
    assert by_id[other]["age"] == 20


async def test_counselor_starts_unverified(tx):
    uid = await _signup(
        tx,
        "c@example.com",
        {
            "account_type": "counselor",
            "full_name": "Dr C",
            "title": "Psychologist",
            "fee_pkr": "1500",
        },
    )
    assert await tx.fetchval("select role from app.users where id = $1", uid) == "counselor"
    card = await tx.fetchrow(
        "select title, fee_pkr, verified from app.counselor_profiles where user_id = $1", uid
    )
    assert dict(card) == {"title": "Psychologist", "fee_pkr": 1500, "verified": False}


@pytest.mark.parametrize(
    "meta",
    [
        {**STUDENT, "account_type": "admin"},
        {**STUDENT, "role": "admin"},
        {
            "account_type": "counselor",
            "full_name": "Dr Sana",
            "verified": True,
            "role": "admin",
            "fee_pkr": "abc",
        },
    ],
)
async def test_never_admin_never_verified(tx, meta):
    uid = await _signup(tx, f"{uuid.uuid4().hex[:8]}@example.com", meta)
    role = await tx.fetchval("select role from app.users where id = $1", uid)
    assert role in ("student", "counselor")
    verified = await tx.fetchval(
        "select verified from app.counselor_profiles where user_id = $1", uid
    )
    assert verified in (None, False)
    if role == "counselor":
        assert (
            await tx.fetchval("select fee_pkr from app.counselor_profiles where user_id = $1", uid)
            == 0
        )


async def test_row_without_email_is_left_to_the_caller(tx):
    uid = await _signup(tx, None, None)
    assert await tx.fetchval("select count(*) from app.users where id = $1", uid) == 0


async def test_backfill_for_an_account_made_before_the_trigger(tx):
    # An auth row the trigger skipped (no email), then the backfill call the
    # migration runs once for every existing auth user.
    uid = await _signup(tx, None, None)
    rec = {
        "email": "Early@Example.com",
        "raw_user_meta_data": {"account_type": "counselor", "full_name": "Early Bird"},
    }
    await tx.execute("select app.make_profile_for_auth_user($1, $2::jsonb)", uid, json.dumps(rec))
    await tx.execute("select app.make_profile_for_auth_user($1, $2::jsonb)", uid, json.dumps(rec))
    assert await tx.fetchval("select role from app.users where id = $1", uid) == "counselor"
    assert (
        await tx.fetchval("select verified from app.counselor_profiles where user_id = $1", uid)
        is False
    )


async def test_students_cannot_call_the_profile_function(tx):
    await tx.execute("set local role authenticated")
    with pytest.raises(asyncpg.InsufficientPrivilegeError):
        await tx.execute("select app.make_profile_for_auth_user(gen_random_uuid(), '{}'::jsonb)")
