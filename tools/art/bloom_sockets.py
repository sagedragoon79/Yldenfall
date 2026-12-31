#!/usr/bin/env python3
"""Packs the buds that hold the springs' stolen light over the Everbloom's heart (design bible 12.282).

One PixelLab picture (art/pixellab/scenery/bloom_sockets/base.png, asked for by `scene_paint.py`) at the hero's 2x
density on a green key: three withered buds, and under each the same bud open. The key comes off, each goes on the
master palette, and it is hung in its cell by its stem, so a bud opens where it hangs. `HeartLight` paints the light.

Usage: python3 tools/art/bloom_sockets.py [--sheet OUT.png]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from bloom_shelves import biggest
from bloom_stalk import keyed
from great_bud import onto, ramps

OUT = Path(__file__).resolve().parents[2] / "assets" / "scenery" / "bloom_sockets.png"
CELL = (144, 192)                                   # art px, one bud's cell
ROWS = (17, 215, 436)                                # shut, then open; the picture came back with a white border
COLS = ((20, 180), (186, 346), (350, 508))           # the three buds' columns
VALUE = (0.62, 0.86)                                # a withered bud is darker than an open one
STEM_ROWS = 6


def bud(which, opened):
    """One bud off its key, on the palette, hung by its stem in the middle of its cell's top edge."""
    x0, x1 = COLS[which]
    px = keyed("bloom_sockets")[ROWS[opened]:ROWS[opened + 1], x0:x1]
    solid = biggest(px[..., 3] > 0)
    top = int(np.flatnonzero(solid.any(1))[0])
    px, solid = px[top:], solid[top:]
    stem = np.flatnonzero(solid[:STEM_ROWS].any(0))
    left = CELL[0] // 2 - (stem[0] + stem[-1] + 1) // 2
    out = np.zeros((CELL[1], CELL[0], 4), np.uint8)
    ys, xs = np.nonzero(solid)
    ink = onto(px[ys, xs, :3].astype(float) * VALUE[opened], ramps(("night",)))
    keep = (ys < CELL[1]) & (xs + left >= 0) & (xs + left < CELL[0])
    out[ys[keep], xs[keep] + left, :3] = ink[keep]
    out[ys[keep], xs[keep] + left, 3] = 255
    return out


def sheet():
    return Image.fromarray(np.vstack([np.hstack([bud(i, o) for i in range(3)]) for o in range(2)]))


def main():
    picture = sheet()
    if "--sheet" in sys.argv:
        look = Image.new("RGBA", picture.size, (40, 26, 46, 255))
        look.alpha_composite(picture)
        look.resize((look.width * 2, look.height * 2), Image.NEAREST).save(sys.argv[sys.argv.index("--sheet") + 1])
        return
    picture.save(OUT, optimize=True)
    print(picture.size)


if __name__ == "__main__":
    main()
