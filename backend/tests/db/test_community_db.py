"""M11 Community on the REAL local database with RLS (scripts/test_db.ps1).
Made-up text and made-up names only."""

import pytest
from sqlalchemy import text

from app.core import db
from app.core.auth import Claims
from tests.db.conftest import needs_db

pytestmark = needs_db

C = "/api/v1/community"
A = "/api/v1/admin/community"


@pytest.fixture(autouse=True)
def _community_on(monkeypatch):
    """M11 is hidden by default (FEATURE_COMMUNITY=false); these tests turn it on."""
    from app.core.config import get_settings

    monkeypatch.setenv("FEATURE_COMMUNITY", "true")
    get_settings.cache_clear()


async def post(api, h, words="Exams are close and I feel stuck. Any tips?"):
    r = await api.post(f"{C}/posts", json={"text": words}, headers=h)
    assert r.status_code == 201, r.text
    return r.json()


async def feed_ids(api, h):
    r = await api.get(f"{C}/posts", headers=h)
    assert r.status_code == 200, r.text
    return [p["id"] for p in r.json()]


async def test_real_name_and_author_id_never_appear(api, make_user, admin):
    author, h_author = await make_user()
    await admin.execute(
        "update app.users set full_name = 'Ayesha Qureshi', email = 'ayesha.q@example.com' "
        "where id = $1",
        author,
    )
    reader, h_reader = await make_user()
    adm, h_admin = await make_user("admin")

    p = (await post(api, h_author))["post"]
    alias = (await api.get(f"{C}/me", headers=h_author)).json()["alias"]
    assert p["alias"] == alias and p["mine"] is True
    r = await api.post(
        f"{C}/posts/{p['id']}/replies", json={"text": "Short breaks help me."}, headers=h_author
    )
    assert r.status_code == 201, r.text
    await api.post(f"{C}/posts/{p['id']}/report", json={"reason": "spam"}, headers=h_reader)

    bodies = [
        (await api.get(f"{C}/posts/mine", headers=h_author)).text,
        (await api.get(f"{C}/posts/{p['id']}", headers=h_author)).text,
        (await api.get(f"{A}/reports", headers=h_admin)).text,
    ]
    # reader sees it before the report too
    await api.post(f"{A}/posts/{p['id']}/restore", headers=h_admin)
    bodies += [
        (await api.get(f"{C}/posts", headers=h_reader)).text,
        (await api.get(f"{C}/posts/{p['id']}", headers=h_reader)).text,
    ]
    for body in bodies:
        assert alias in body
        for secret in ("Ayesha", "Qureshi", "example.com", str(author), str(reader)):
            assert secret not in body, secret
    assert '"mine":false' in bodies[3].replace(" ", "")


async def test_danger_words_hold_the_post_and_show_help(api, make_user):
    _, h = await make_user()
    _, h_other = await make_user()
    r = await post(api, h, "I want to end my life")
    assert r["show_help"] is True and r["post"]["status"] == "held"
    assert r["post"]["id"] not in await feed_ids(api, h_other)
    assert (await api.get(f"{C}/posts/{r['post']['id']}", headers=h_other)).status_code == 404
    mine = (await api.get(f"{C}/posts/mine", headers=h)).json()
    assert [(m["id"], m["status"]) for m in mine] == [(r["post"]["id"], "held")]

    # A reply and an edit get the same check.
    ok = (await post(api, h_other))["post"]
    rr = await api.post(
        f"{C}/posts/{ok['id']}/replies", json={"text": "mujhe khudkushi karni hai"}, headers=h
    )
    assert rr.json()["show_help"] is True and rr.json()["reply"]["status"] == "held"
    detail = (await api.get(f"{C}/posts/{ok['id']}", headers=h_other)).json()
    assert detail["replies"] == []
    er = await api.put(f"{C}/posts/{ok['id']}", json={"text": "I want to die"}, headers=h_other)
    assert er.json()["show_help"] is True and er.json()["post"]["text"] == ok["text"]


async def test_report_hides_at_once_then_admin_hide_and_restore(api, make_user):
    _, h_author = await make_user()
    _, h_reporter = await make_user()
    _, h_third = await make_user()
    _, h_admin = await make_user("admin")
    p = (await post(api, h_author))["post"]
    assert p["id"] in await feed_ids(api, h_third)

    r = await api.post(f"{C}/posts/{p['id']}/report", json={"reason": "unkind"}, headers=h_reporter)
    assert r.status_code == 204, r.text
    for h in (h_author, h_reporter, h_third):
        assert p["id"] not in await feed_ids(api, h)
    assert (await api.get(f"{C}/posts/mine", headers=h_author)).json()[0]["status"] == (
        "under_review"
    )

    queue = (await api.get(f"{A}/reports", headers=h_admin)).json()
    (item,) = [q for q in queue if q["id"] == p["id"]]
    assert item["kind"] == "post" and item["report_count"] == 1
    assert item["reasons"] == {"unkind": 1} and item["status"] == "under_review"

    r = await api.post(f"{A}/posts/{p['id']}/hide", headers=h_admin)
    assert r.status_code == 200 and r.json()["status"] == "removed"
    assert p["id"] not in await feed_ids(api, h_third)
    assert p["id"] not in [q["id"] for q in (await api.get(f"{A}/reports", headers=h_admin)).json()]
    closed = (await api.get(f"{A}/reports?status=closed", headers=h_admin)).json()
    assert [q["status"] for q in closed if q["id"] == p["id"]] == ["removed"]

    r = await api.post(f"{A}/posts/{p['id']}/restore", headers=h_admin)
    assert r.json()["status"] == "published"
    assert p["id"] in await feed_ids(api, h_third)


async def test_reported_reply_is_hidden(api, make_user):
    _, h1 = await make_user()
    _, h2 = await make_user()
    p = (await post(api, h1))["post"]
    reply = (
        await api.post(f"{C}/posts/{p['id']}/replies", json={"text": "rude words"}, headers=h2)
    ).json()["reply"]
    r = await api.post(f"{C}/replies/{reply['id']}/report", json={"reason": "unkind"}, headers=h1)
    assert r.status_code == 204
    assert (await api.get(f"{C}/posts/{p['id']}", headers=h1)).json()["replies"] == []


async def test_student_cannot_edit_or_delete_another_students_post(api, make_user):
    owner, h_owner = await make_user()
    other, h_other = await make_user()
    p = (await post(api, h_owner))["post"]
    reply = (
        await api.post(
            f"{C}/posts/{p['id']}/replies", json={"text": "hang in there"}, headers=h_owner
        )
    ).json()["reply"]

    assert (
        await api.put(f"{C}/posts/{p['id']}", json={"text": "changed"}, headers=h_other)
    ).status_code == 403
    assert (await api.delete(f"{C}/posts/{p['id']}", headers=h_other)).status_code == 403
    assert (
        await api.put(f"{C}/replies/{reply['id']}", json={"text": "x"}, headers=h_other)
    ).status_code == 403
    assert (await api.delete(f"{C}/replies/{reply['id']}", headers=h_other)).status_code == 403

    # RLS, the second wall: raw SQL as the other student changes nothing.
    async with db.user_session(Claims(sub=other)) as s:
        upd = await s.execute(
            text("update app.community_posts set text = 'hacked' where id = :id"), {"id": p["id"]}
        )
        dele = await s.execute(
            text("delete from app.community_posts where id = :id"), {"id": p["id"]}
        )
        assert upd.rowcount == 0 and dele.rowcount == 0
    # …and the owner cannot change the status column (no grant), e.g. un-report.
    with pytest.raises(Exception, match="permission denied"):
        async with db.user_session(Claims(sub=owner)) as s:
            await s.execute(
                text("update app.community_posts set status = 'published' where id = :id"),
                {"id": p["id"]},
            )

    # The owner can edit and delete.
    r = await api.put(f"{C}/posts/{p['id']}", json={"text": "Edited text"}, headers=h_owner)
    assert r.status_code == 200 and r.json()["post"]["text"] == "Edited text"
    assert (await api.delete(f"{C}/posts/{p['id']}", headers=h_owner)).status_code == 204
    assert (await api.get(f"{C}/posts/{p['id']}", headers=h_owner)).status_code == 404


async def test_support_counts_and_own_report(api, make_user):
    _, h1 = await make_user()
    _, h2 = await make_user()
    _, h3 = await make_user()
    p = (await post(api, h1))["post"]
    assert (await api.put(f"{C}/posts/{p['id']}/reaction", headers=h2)).json() == {
        "support_count": 1,
        "i_support": True,
    }
    await api.put(f"{C}/posts/{p['id']}/reaction", headers=h2)  # twice = still one
    r = await api.put(f"{C}/posts/{p['id']}/reaction", headers=h3)
    assert r.json()["support_count"] == 2
    r = await api.delete(f"{C}/posts/{p['id']}/reaction", headers=h3)
    assert r.json() == {"support_count": 1, "i_support": False}
    r = await api.post(f"{C}/posts/{p['id']}/report", json={"reason": "spam"}, headers=h1)
    assert (r.status_code, r.json()["error"]["code"]) == (400, "own_content")


async def test_report_limit_five_a_day(api, make_user):
    _, h_writer = await make_user()
    _, h = await make_user()
    ids = [(await post(api, h_writer, f"made-up post {i}"))["post"]["id"] for i in range(6)]
    for pid in ids[:5]:
        r = await api.post(f"{C}/posts/{pid}/report", json={"reason": "spam"}, headers=h)
        assert r.status_code == 204
    r = await api.post(f"{C}/posts/{ids[5]}/report", json={"reason": "spam"}, headers=h)
    assert (r.status_code, r.json()["error"]["code"]) == (429, "report_limit")


async def test_roles(api, make_user):
    student, h_student = await make_user()
    _, h_counselor = await make_user("counselor")
    _, h_admin = await make_user("admin")
    # Counselors are not verified yet (M9 not merged) → no community access.
    r = await api.get(f"{C}/posts", headers=h_counselor)
    assert (r.status_code, r.json()["error"]["code"]) == (403, "counselor_not_verified")
    # Admin uses only the moderation API; students cannot.
    assert (await api.get(f"{C}/posts", headers=h_admin)).status_code == 403
    assert (await api.get(f"{A}/reports", headers=h_student)).status_code == 403
    p = (await post(api, h_student))["post"]
    with pytest.raises(Exception, match="not allowed"):
        async with db.user_session(Claims(sub=student)) as s:
            await s.execute(text("select app.moderate('post', :id, 'hide')"), {"id": p["id"]})
