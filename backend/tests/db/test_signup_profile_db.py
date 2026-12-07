"""The sign-up trigger on auth.users (migration 20261207000018).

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


async def test_student_by_default(tx):
    uid = await _signup(tx, " New.Student@Example.com ", {"full_name": " Ali ", "department": "CS"})
    row = await tx.fetchrow(
        "select role, full_name, email, status from app.users where id = $1", uid
    )
    assert dict(row) == {
        "role": "student",
        "full_name": "Ali",
        "email": "new.student@example.com",
        "status": "active",
    }
    assert (
        await tx.fetchval("select count(*) from app.counselor_profiles where user_id = $1", uid)
        == 0
    )


async def test_no_metadata_is_a_student(tx):
    uid = await _signup(tx, "plain@example.com", None)
    assert await tx.fetchval("select role from app.users where id = $1", uid) == "student"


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
        {"account_type": "admin"},
        {"role": "admin"},
        {"account_type": "counselor", "verified": True, "role": "admin", "fee_pkr": "abc"},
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
    rec = {"email": "Early@Example.com", "raw_user_meta_data": {"account_type": "counselor"}}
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
