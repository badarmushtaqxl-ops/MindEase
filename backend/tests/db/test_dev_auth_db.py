"""DevAuthStore against the real local test database (scripts/test_db.ps1)."""

import uuid

import pytest

from app.modules.dev_auth import service
from app.modules.dev_auth.service import DevAuthStore, EmailTaken
from tests.db.conftest import ADMIN_URL, needs_db

pytestmark = needs_db

# DevAuthStore uses SQLAlchemy's async engine: it needs the asyncpg driver name.
STORE_URL = ADMIN_URL.replace("postgresql://", "postgresql+asyncpg://", 1)


async def test_create_find_and_duplicate(admin):
    store = DevAuthStore(STORE_URL)
    email = f"dev-{uuid.uuid4().hex[:8]}@cuiwah.edu.pk"
    acc = await store.create(
        email=email,
        full_name="Dev Test",
        age=20,
        department="cs",
        password_hash=service.hash_password("password1"),
    )
    row = await admin.fetchrow(
        "select role, email, age, department from app.users where id = $1", acc.id
    )
    assert row["role"] == "student" and row["email"] == email
    assert row["age"] == 20 and row["department"] == "cs"

    found = await store.find(email)
    assert found is not None and found.id == acc.id
    assert service.check_password("password1", found.password_hash)

    with pytest.raises(EmailTaken):
        await store.create(
            email=email, full_name="Again", age=20, department="cs", password_hash="x"
        )
    await admin.execute("delete from auth.users where id = $1", acc.id)


async def test_counselor_signup_is_unverified_with_title_and_fee(admin):
    store = DevAuthStore(STORE_URL)
    email = f"dev-c-{uuid.uuid4().hex[:8]}@example.com"
    acc = await store.create_counselor(
        email=email,
        full_name="Dev Counselor",
        title="Psychologist",
        fee_pkr=1200,
        password_hash=service.hash_password("password1"),
    )
    assert acc.role == "counselor"
    row = await admin.fetchrow(
        "select u.role, p.title, p.fee_pkr, p.verified from app.users u "
        "join app.counselor_profiles p on p.user_id = u.id where u.id = $1",
        acc.id,
    )
    assert dict(row) == {
        "role": "counselor",
        "title": "Psychologist",
        "fee_pkr": 1200,
        "verified": False,
    }
    with pytest.raises(EmailTaken):
        await store.create_counselor(
            email=email, full_name="Again", title="X1", fee_pkr=0, password_hash="x"
        )
    await admin.execute("delete from auth.users where id = $1", acc.id)


async def test_dev_counselor_seed_is_safe_to_run_twice(admin):
    store = DevAuthStore(STORE_URL)
    await store.seed_dev_counselors()
    await store.seed_dev_counselors()
    ids = [c.id for c in service.DEV_COUNSELORS]
    rows = await admin.fetch(
        "select p.user_id, p.verified, (p.verified_at is not null) as has_time "
        "from app.counselor_profiles p where p.user_id = any($1::uuid[]) order by p.user_id",
        ids,
    )
    assert [(r["verified"], r["has_time"]) for r in rows] == [(True, True), (False, False)]
    for c in service.DEV_COUNSELORS:
        found = await store.find(c.email)
        assert found is not None and found.role == "counselor"
        assert service.check_password(service.DEV_COUNSELOR_PASSWORD, found.password_hash)
    await admin.execute("delete from auth.users where id = any($1::uuid[])", ids)


async def test_dev_admin_and_demo_seed(admin, api, make_user, monkeypatch):
    from app.core.config import get_settings

    store = DevAuthStore(STORE_URL)
    await store.seed_dev_counselors()
    await store.seed_dev_admin_and_demo()
    await store.seed_dev_admin_and_demo()  # safe to run twice
    demo = [service.demo_student_id(i) for i in range(len(service.DEMO_STUDENTS))]
    try:
        found = await store.find(service.DEV_ADMIN_EMAIL)
        assert found is not None and found.role == "admin"
        assert service.check_password(service.DEV_ADMIN_PASSWORD, found.password_hash)
        days = await admin.fetchval(
            "select count(distinct checkin_date) from app.analysis_results "
            "where student_id = any($1::uuid[])",
            demo,
        )
        assert days == service.DEMO_DAYS
        today = await admin.fetchval(
            "select count(*) from app.analysis_results "
            "where student_id = any($1::uuid[]) and checkin_date = app.local_today()",
            demo,
        )
        assert today == 4  # one per student per day, not doubled; one skips today
        assert await admin.fetchval(
            "select count(*) from app.appointments where student_id = any($1::uuid[])", demo
        ) == len(service.DEMO_APPOINTMENTS)
        assert (
            await admin.fetchval(
                "select count(*) from app.activity_log where action = 'demo_data_loaded'"
            )
            >= 1
        )
        # Demo log lines name their target (content title, appointment, counselor).
        assert (
            await admin.fetchval(
                "select count(*) from app.activity_log where target_id is not null "
                "and action = any($1::text[])",
                list(service.DEMO_ACTIONS),
            )
            >= 5
        )
        # Old v1 demo students are gone.
        assert not await admin.fetchval(
            "select count(*) from app.users where id = $1", service.demo_student_id(17)
        )

        monkeypatch.setenv("ADMIN_MIN_GROUP_SIZE", "1")  # the dev demo setting
        get_settings.cache_clear()
        _, ah = await make_user("admin")
        o = (await api.get("/api/v1/admin/overview", headers=ah)).json()
        assert o["min_group_size"] == 1 and o["active_today"] >= 4
        totals = (await api.get("/api/v1/admin/level-totals?days=7", headers=ah)).json()
        assert totals["students"] >= 5
        reports = (await api.get("/api/v1/admin/reports", headers=ah)).json()
        assert {r["id"] for r in reports} >= {
            str(service.DEMO_POST_ID),
            str(service.DEMO_REPLY_ID),
        }
    finally:
        ids = [*demo, service.DEV_ADMIN_ID, *(c.id for c in service.DEV_COUNSELORS)]
        await admin.execute("delete from auth.users where id = any($1::uuid[])", ids)
        await admin.execute("delete from app.activity_log where action = 'demo_data_loaded'")
        await admin.execute("drop table if exists dev_auth.meta")
