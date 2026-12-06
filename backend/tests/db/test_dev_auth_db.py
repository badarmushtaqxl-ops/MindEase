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
        department="CS",
        password_hash=service.hash_password("password1"),
    )
    row = await admin.fetchrow("select role, email from app.users where id = $1", acc.id)
    assert row["role"] == "student" and row["email"] == email

    found = await store.find(email)
    assert found is not None and found.id == acc.id
    assert service.check_password("password1", found.password_hash)

    with pytest.raises(EmailTaken):
        await store.create(email=email, full_name="Again", department="CS", password_hash="x")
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


async def test_dev_admin_and_demo_seed_fill_the_admin_counts(admin, api, make_user):
    store = DevAuthStore(STORE_URL)
    await store.seed_dev_counselors()
    await store.seed_dev_admin_and_demo()
    await store.seed_dev_admin_and_demo()  # safe to run twice
    demo = [service.demo_student_id(i) for i in range(len(service.DEMO_LEVELS))]
    try:
        found = await store.find(service.DEV_ADMIN_EMAIL)
        assert found is not None and found.role == "admin"
        assert service.check_password(service.DEV_ADMIN_PASSWORD, found.password_hash)
        today_rows = await admin.fetchval(
            "select count(*) from app.analysis_results "
            "where student_id = any($1::uuid[]) and checkin_date = current_date",
            demo,
        )
        assert today_rows == len(demo)  # one per student per day, not doubled
        assert await admin.fetchval(
            "select count(*) from app.appointments where student_id = any($1::uuid[])", demo
        ) == len(service.DEMO_APPOINTMENTS)

        _, ah = await make_user("admin")
        totals = (await api.get("/api/v1/admin/level-totals?days=7", headers=ah)).json()
        assert all(totals[k] is not None and totals[k] >= 5 for k in ("low", "moderate", "high"))
        active = (await api.get("/api/v1/admin/active-students", headers=ah)).json()
        assert all(v is None or v >= 5 for v in active.values())
        reports = (await api.get("/api/v1/admin/reports", headers=ah)).json()
        assert {r["id"] for r in reports} >= {
            str(service.DEMO_POST_ID),
            str(service.DEMO_REPLY_ID),
        }
    finally:
        ids = [*demo, service.DEV_ADMIN_ID, *(c.id for c in service.DEV_COUNSELORS)]
        await admin.execute("delete from auth.users where id = any($1::uuid[])", ids)
