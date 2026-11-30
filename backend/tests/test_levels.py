import pytest

from app.scoring.levels import level_for


@pytest.mark.parametrize(
    "score, level",
    [(0, "low"), (34.99, "low"), (35, "moderate"), (67.49, "moderate"),
     (67.5, "high"), (72.5, "high"), (100, "high")],
)  # fmt: skip
def test_srds_level_boundaries(score, level):
    assert level_for(score) == level


@pytest.mark.parametrize("bad", [-1, 100.01])
def test_score_outside_0_100_is_refused(bad):
    with pytest.raises(ValueError):
        level_for(bad)
