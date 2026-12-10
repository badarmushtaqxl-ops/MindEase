"""ADMIN_MIN_GROUP_SIZE: 3 by default; below 3 only in dev (made-up demo data)."""

import pytest
from pydantic import ValidationError

from app.core.config import Settings


def test_default_is_three():
    assert Settings(_env_file=None, app_env="prod").admin_min_group_size == 3


def test_three_and_five_are_allowed_in_prod():
    for n in (3, 5):
        assert (
            Settings(_env_file=None, app_env="prod", admin_min_group_size=n).admin_min_group_size
            == n
        )


def test_dev_may_show_small_groups():
    assert Settings(_env_file=None, app_env="dev", admin_min_group_size=1).admin_min_group_size == 1


@pytest.mark.parametrize("env", ["prod", "staging", ""])
def test_outside_dev_small_groups_are_refused(env):
    with pytest.raises(ValidationError, match="only allowed with APP_ENV=dev"):
        Settings(_env_file=None, app_env=env, admin_min_group_size=2)


def test_never_below_one():
    with pytest.raises(ValidationError):
        Settings(_env_file=None, app_env="dev", admin_min_group_size=0)


def test_bigger_groups_are_fine_everywhere():
    assert (
        Settings(_env_file=None, app_env="prod", admin_min_group_size=10).admin_min_group_size == 10
    )
