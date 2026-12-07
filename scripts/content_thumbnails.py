r"""Our own thumbnail pictures for the content library (no copied images).

Draws a calm picture per content type in the MindEase colours (pure Python,
PNG via zlib — no extra package) and saves it for every item that has no
thumbnail yet. Safe to run again; a picture the admin uploaded is kept.

    backend\.venv\Scripts\python scripts\content_thumbnails.py
    backend\.venv\Scripts\python scripts\content_thumbnails.py --out thumbs\   # files only

dev_db.ps1 runs it after seed_content.sql. Only a localhost database unless
--allow-remote is given (e.g. the real project in Phase 7, on purpose).
"""

import argparse
import asyncio
import math
import struct
import zlib
from pathlib import Path

W, H = 320, 200

# MindEase palette (app/lib/core/theme/app_colors.dart).
CREAM = (250, 245, 236)
GREEN_BG = (234, 241, 232)
TEAL = (49, 95, 86)
TEAL_LIGHT = (168, 197, 174)
PURPLE_BG = (238, 232, 242)
PURPLE = (127, 107, 143)
BLUE_BG = (220, 233, 244)
BLUE = (85, 128, 160)
GOLD = (248, 199, 127)
SAND = (246, 232, 220)

STYLE = {  # type → (top colour, bottom colour, motif colour, motif)
    "exercise": (GREEN_BG, CREAM, TEAL, "rings"),
    "video": (BLUE_BG, GREEN_BG, TEAL, "hills"),
    "recitation": (TEAL, (38, 74, 67), GOLD, "moon"),
    "music": (PURPLE_BG, CREAM, PURPLE, "waves"),
    "article": (SAND, CREAM, TEAL, "page"),
    "story": (PURPLE_BG, BLUE_BG, BLUE, "hills"),
}


def _mix(a, b, t):
    t = max(0.0, min(1.0, t))
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


def _cover(d):
    """Edge softness: 1 inside (d <= -0.5), 0 outside (d >= 0.5)."""
    return max(0.0, min(1.0, 0.5 - d))


def _seed(slug: str) -> float:
    return (zlib.crc32(slug.encode()) % 1000) / 1000


def draw(slug: str, kind: str) -> list[list[tuple[int, int, int]]]:
    top, bottom, ink, motif = STYLE.get(kind, STYLE["article"])
    s = _seed(slug)
    img = [[_mix(top, bottom, y / (H - 1)) for _ in range(W)] for y in range(H)]

    def paint(alpha_at, colour, strength=1.0):
        for y in range(H):
            row = img[y]
            for x in range(W):
                a = alpha_at(x + 0.5, y + 0.5) * strength
                if a > 0:
                    row[x] = _mix(row[x], colour, a)

    if motif == "rings":  # slow breathing circles
        cx, cy = W * (0.35 + 0.3 * s), H * 0.5
        for i, r in enumerate((70, 52, 34, 16)):
            paint(
                lambda x, y, r=r: _cover(abs(math.hypot(x - cx, y - cy) - r) - 2.5),
                ink,
                0.25 + 0.18 * i,
            )
    elif motif == "hills":  # sun over two soft hills
        sx = W * (0.25 + 0.5 * s)
        paint(lambda x, y: _cover(math.hypot(x - sx, y - 70) - 26), GOLD, 0.9)
        for k, (base, amp, colour) in enumerate(((150, 22, TEAL_LIGHT), (172, 16, ink))):
            paint(
                lambda x, y, base=base, amp=amp, k=k: _cover(
                    base - amp * math.sin(x / W * math.pi * (1.4 + k) + s * 6) - y
                ),
                colour,
                0.85,
            )
    elif motif == "moon":  # crescent and small stars
        cx, cy = W * 0.5, H * 0.48
        paint(
            lambda x, y: min(
                _cover(math.hypot(x - cx, y - cy) - 46),
                1 - _cover(math.hypot(x - cx - 20, y - cy + 12) - 42),
            ),
            ink,
        )
        for i in range(7):
            px = (
                W * (0.1 + 0.8 * ((s * 7 + i * 0.37) % 1)),
                H * (0.12 + 0.2 * (i % 3)),
            )
            paint(
                lambda x, y, px=px: _cover(math.hypot(x - px[0], y - px[1]) - 2.2),
                CREAM,
            )
    elif motif == "waves":  # three sound waves
        for i in range(3):
            yc = H * (0.32 + 0.18 * i)
            paint(
                lambda x, y, yc=yc, i=i: _cover(
                    abs(y - yc - 14 * math.sin(x / W * math.pi * (3 + i) + s * 6 + i)) - 3
                ),
                ink,
                0.45 + 0.2 * i,
            )
    else:  # page with lines
        x0, y0, x1, y1 = W * 0.32, H * 0.16, W * 0.68, H * 0.84
        paint(
            lambda x, y: _cover(max(x0 - x, x - x1, y0 - y, y - y1)),
            (255, 255, 255),
        )
        for i in range(5):
            ly = y0 + 22 + i * 22
            lx1 = x1 - 14 - (30 if i == 4 else 0)
            paint(
                lambda x, y, ly=ly, lx1=lx1: _cover(max(x0 + 14 - x, x - lx1, abs(y - ly) - 2.5)),
                ink,
                0.55,
            )
    return img


def png(img) -> bytes:
    raw = b"".join(b"\x00" + bytes(c for px in row for c in px) for row in img)

    def chunk(tag: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data))

    header = struct.pack(">IIBBBBB", len(img[0]), len(img), 8, 2, 0, 0, 0)
    return (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", header)
        + chunk(b"IDAT", zlib.compress(raw, 9))
        + chunk(b"IEND", b"")
    )


def thumbnail(slug: str, kind: str) -> bytes:
    return png(draw(slug, kind))


async def _seed_db(url: str) -> int:
    import asyncpg

    conn = await asyncpg.connect(url.replace("postgresql+asyncpg://", "postgresql://"))
    try:
        rows = await conn.fetch(
            "select c.id, c.slug, c.type from app.content_items c "
            "where not exists (select 1 from app.content_thumbnails t where t.content_id = c.id)"
        )
        for r in rows:
            await conn.execute(
                "insert into app.content_thumbnails (content_id, mime, bytes) "
                "values ($1, 'image/png', $2) on conflict do nothing",
                r["id"],
                thumbnail(r["slug"], r["type"]),
            )
        return len(rows)
    finally:
        await conn.close()


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--database-url", default="postgresql://postgres:dev@localhost:54330/postgres")
    ap.add_argument("--allow-remote", action="store_true")
    ap.add_argument("--out", help="write PNG files for every type here instead")
    args = ap.parse_args()
    if args.out:
        out = Path(args.out)
        out.mkdir(parents=True, exist_ok=True)
        for kind in STYLE:
            (out / f"{kind}.png").write_bytes(thumbnail(f"sample-{kind}", kind))
        print(f"wrote {len(STYLE)} sample pictures to {out}")
        return 0
    local = "@localhost:" in args.database_url or "@127.0.0.1:" in args.database_url
    if not (local or args.allow_remote):
        print("Refusing: not a localhost database (add --allow-remote on purpose).")
        return 1
    n = asyncio.run(_seed_db(args.database_url))
    print(f"content thumbnails drawn: {n}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
