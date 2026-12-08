"""scripts/seed_supabase_demo.py: the made-up demo set fills every admin chart
under the real "groups of 5" rule, and is scored by the real rules."""

import importlib.util
from datetime import date, timedelta
from pathlib import Path

import pytest

from app.core.credentials import DEPARTMENTS, profile_problem
from app.scoring.combine import combine
from app.scoring.habits import h_score, habit_parts

_spec = importlib.util.spec_from_file_location(
    "seed_supabase_demo",
    Path(__file__).resolve().parents[2] / "scripts" / "seed_supabase_demo.py",
)
demo = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(demo)

TODAY = date(2026, 12, 7)
MIN_GROUP = 5


@pytest.fixture(scope="module")
def plan():
    return demo.demo_plan(TODAY)


N = 50


def test_every_student_is_marked_demo():
    assert len(demo.DEMO_STUDENTS) == N
    for i, (name, *_rest) in enumerate(demo.DEMO_STUDENTS):
        assert name.endswith("(demo)")
        assert demo.demo_email(i).endswith("@demo.mindease.edu")
    assert len({demo.demo_email(i) for i in range(N)}) == N
    assert len({s[0] for s in demo.DEMO_STUDENTS}) == N


def test_sign_up_details_pass_the_real_rules():
    # The sign-up trigger refuses bad names, ages and departments.
    for name, _lv, _shape, _joined, age, dept, skip in demo.DEMO_STUDENTS:
        assert profile_problem(demo.sign_up_name(name), age, dept) is None, name
        assert 0 <= skip < 1
    assert demo.sign_up_name("Ali H. (demo)") == "Ali H Demo"
    assert len({s[5] for s in demo.DEMO_STUDENTS}) == len(DEPARTMENTS)


def test_use_is_varied():
    joined = [s[3] for s in demo.DEMO_STUDENTS]
    assert sum(j < 30 for j in joined) >= 5  # newcomers
    assert len({s[6] for s in demo.DEMO_STUDENTS}) >= 4  # how often they skip
    assert {s[2] for s in demo.DEMO_STUDENTS} == {"steady", "calming", "wavy", "exams"}


def test_plan_is_fixed(plan):
    assert plan == demo.demo_plan(TODAY)


def test_latest_levels_each_show_under_the_group_rule(plan):
    latest = {}
    for c in plan:
        latest[c.student] = c
    assert len(latest) == N
    assert all(c.day == TODAY for c in latest.values())
    counts = {lv: sum(c.level == lv for c in latest.values()) for lv in ("low", "moderate", "high")}
    assert all(n >= MIN_GROUP for n in counts.values()), counts
    for i, (_, level, *_rest) in enumerate(demo.DEMO_STUDENTS):
        assert latest[i].level == level


def test_every_day_of_the_30_day_chart_has_enough_students(plan):
    for back in range(30):
        day = TODAY - timedelta(days=back)
        n = len({c.student for c in plan if c.day == day})
        assert n >= MIN_GROUP, (day, n)


def test_scores_come_from_the_real_rules(plan):
    for c in plan:
        assert 0 <= c.raw <= 40 and c.q == round(c.raw / 40 * 100, 2)
        parts = habit_parts(c.habits["sleep_hours"], c.habits["screen_hours"], c.habits["steps"])
        assert parts == c.parts and h_score(parts) == c.h
        res = combine(c.q, None, c.h)
        assert (c.final, c.level, c.weights) == (
            res["final_score"],
            res["level"],
            res["weights_used"],
        )
        assert c.weights["d"] == 0.0  # no diary in the demo: weights re-balanced


def test_top_content_has_enough_favourites_and_ratings():
    shown = [x for x in demo.DEMO_CONTENT_USE if x[1] >= MIN_GROUP and len(x[2]) >= MIN_GROUP]
    assert len(shown) >= 5
    for _slug, _favs, ratings in demo.DEMO_CONTENT_USE:
        assert all(1 <= b <= 10 and 1 <= a <= 10 for b, a in ratings)


def test_appointments_use_known_students_and_statuses():
    statuses = {a[2] for a in demo.DEMO_APPOINTMENTS}
    assert statuses == {"completed", "confirmed", "pending", "cancelled"}
    assert len({a[0] for a in demo.DEMO_APPOINTMENTS}) == len(demo.DEMO_APPOINTMENTS)
    assert all(0 <= a[0] < N for a in demo.DEMO_APPOINTMENTS)
    assert all(0 <= b[0] < N for b in demo.DEMO_BREATHING)
