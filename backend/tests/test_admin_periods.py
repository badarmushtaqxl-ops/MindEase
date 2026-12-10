"""The admin dashboard periods: 3, 7, 14, 30 (and 90 for the API)."""

import pytest

from app.core.errors import AppError
from app.modules.admin.router import PERIODS, period


@pytest.mark.parametrize("days", [3, 7, 14, 30, 90])
def test_allowed_periods(days):
    assert period(days) == days


@pytest.mark.parametrize("days", [0, 1, 2, 365])
def test_other_periods_refused(days):
    with pytest.raises(AppError) as e:
        period(days)
    assert e.value.code == "period_days"


def test_three_days_comes_first():
    assert PERIODS[0] == 3
