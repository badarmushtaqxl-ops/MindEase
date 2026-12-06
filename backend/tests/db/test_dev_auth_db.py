"""DevAuthStore against the real local test database (scripts/test_db.ps1)."""

import uuid

import pytest

from app.modules.dev_auth import service
from app.modules.dev_auth.service import DevAuthStore, EmailTaken
from tests.db.conftest import ADMIN_URL, needs_db

pytestmark = needs_db


async def test_create_find_and_duplicate(admin):
    store = DevAuthStore(ADMIN_URL)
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
