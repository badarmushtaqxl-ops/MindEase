import pytest

from app.scoring.suggest import suggested_option


@pytest.mark.parametrize(
    "p, option",
    [
        (0.0, 1), (0.1999, 1),     # < 0.2  Never
        (0.2, 2), (0.3999, 2),     # < 0.4  Rarely
        (0.4, 3), (0.5999, 3),     # < 0.6  Sometimes
        (0.6, 4), (0.7999, 4),     # < 0.8  Often
        (0.8, 5), (1.0, 5),        # else   Very Often
    ],
)  # fmt: skip
def test_p_maps_to_the_suggested_option(p, option):
    assert suggested_option(p) == option


@pytest.mark.parametrize("bad", [-0.01, 1.01])
def test_p_outside_0_1_is_refused(bad):
    with pytest.raises(ValueError):
        suggested_option(bad)
