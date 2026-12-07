"""scripts/content_thumbnails.py draws pictures the server accepts."""

import importlib.util
from pathlib import Path

import pytest

from app.modules.content.service import THUMBNAIL_MAX_BYTES, sniff_image

_spec = importlib.util.spec_from_file_location(
    "content_thumbnails", Path(__file__).resolve().parents[2] / "scripts" / "content_thumbnails.py"
)
art = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(art)


@pytest.mark.parametrize("kind", ["exercise", "article", "story", "music", "video", "recitation"])
def test_every_type_gets_a_valid_png(kind):
    data = art.thumbnail(f"test-{kind}", kind)
    assert sniff_image(data) == "image/png"
    assert 0 < len(data) <= THUMBNAIL_MAX_BYTES


def test_same_item_same_picture_and_items_differ():
    assert art.thumbnail("box-breathing", "exercise") == art.thumbnail("box-breathing", "exercise")
    assert art.thumbnail("box-breathing", "exercise") != art.thumbnail("breathing-478", "exercise")
