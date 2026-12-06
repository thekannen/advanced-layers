"""Draws advanced-layers/icon.png, the mod's 64x64 icon: three stacked map
sheets with a road crossing them. Our own drawing, no Wonderdraft art.

    python tools/make_icon.py
"""
from pathlib import Path

from PIL import Image, ImageDraw

SIZE = 64
SCALE = 4  # drawn large, then scaled down for smooth edges
OUT = Path(__file__).resolve().parent.parent / "advanced-layers" / "icon.png"

EDGE = (80, 60, 42, 255)
SHEETS = [  # back to front, with their offsets
    ((199, 214, 190, 255), (14, 6)),
    ((222, 205, 168, 255), (8, 12)),
    ((238, 226, 196, 255), (2, 18)),
]
ROAD_EDGE = (92, 52, 36, 255)
ROAD = (206, 120, 70, 255)


def main():
    s = SCALE
    img = Image.new("RGBA", (SIZE * s, SIZE * s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for fill, (dx, dy) in SHEETS:
        box = (dx * s, dy * s, (dx + 40) * s, (dy + 40) * s)
        d.rounded_rectangle(box, radius=4 * s, fill=fill, outline=EDGE, width=2 * s)
    # A road winding across all three sheets.
    pts = [(4 * s, 56 * s), (22 * s, 46 * s), (34 * s, 34 * s), (46 * s, 22 * s), (60 * s, 10 * s)]
    d.line(pts, fill=ROAD_EDGE, width=9 * s, joint="curve")
    d.line(pts, fill=ROAD, width=5 * s, joint="curve")
    img = img.resize((SIZE, SIZE), Image.LANCZOS)
    img.save(OUT, optimize=True)
    print(f"wrote {OUT} ({OUT.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
