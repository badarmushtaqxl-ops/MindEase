"""Thumbnail checks that need no database: the type comes from the bytes."""

import pytest

from app.core.errors import AppError
from app.modules.content import service


@pytest.mark.parametrize(
    "data, mime",
    [
        (b"\x89PNG\r\n\x1a\n" + b"\0" * 8, "image/png"),
        (b"\xff\xd8\xff\xe0" + b"\0" * 8, "image/jpeg"),
        (b"RIFF\x10\x00\x00\x00WEBPVP8 ", "image/webp"),
        (b"<svg xmlns='http://www.w3.org/2000/svg'/>", None),
        (b"GIF89a", None),
        (b"RIFF\x10\x00\x00\x00WAVEfmt ", None),
        (b"", None),
    ],
)
def test_sniff_image(data, mime):
    assert service.sniff_image(data) == mime


class NoDb:
    async def execute(self, *_a, **_k):  # the checks must come before the database
        raise AssertionError("database used before the checks")


@pytest.mark.parametrize(
    "data, status",
    [
        (b"", 422),
        (b"\x89PNG\r\n\x1a\n" + b"\0" * (service.THUMBNAIL_MAX_BYTES), 413),
        (b"<script>alert(1)</script>", 415),
    ],
)
async def test_bad_pictures_are_refused_before_the_database(data, status):
    with pytest.raises(AppError) as e:
        await service.set_thumbnail(NoDb(), None, data)
    assert e.value.status_code == status
