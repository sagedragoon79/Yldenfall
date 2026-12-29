#!/usr/bin/env python3
"""Packs the two broken towers behind the Sky Steps' ledges (design bible 12.251).

Two PixelLab pictures (art/pixellab/scenery/broken_towers/<name>/base.png), at the hero's 2x density,
each painted on a flat green key. The key comes off, inside the windows too, and what is left goes on
the master palette, uncropped, so `BrokenTower` can set its painted beams under the room's own floors.

Usage: python3 tools/art/broken_towers.py [--sheet OUT.png]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from great_belfry import greener
from great_bud import onto, ramps

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art" / "pixellab" / "scenery" / "broken_towers"
OUT = ROOT / "assets" / "scenery"
NAMES = ("west", "east")
KEY = 8                                      # how much greener than anything else the key is
SPECK = 40                                   # a loose piece smaller than this is the key's own dirt


def body():
    """Masonry, its beams, and the dark of the night and the rock: no violet brighter than the stone."""
    return np.concatenate([ramps(("stone", "umber")), ramps(("night",))[:3], ramps(("crystal",))[:2]])


def picture(name):
    art = np.array(Image.open(SRC / name / "base.png").convert("RGBA"))
    solid = greener(art) <= KEY
    solid &= ~specks(solid)
    out = np.zeros_like(art)
    rgb = art[solid][:, :3].astype(float)
    tones = onto(rgb, body())
    r, g, b = rgb.T
    moss = (g > r - 26) & (g - b > 20)
    tones[moss] = onto(rgb[moss], ramps(("moss",)))
    out[solid, :3] = tones
    out[solid, 3] = 255
    return Image.fromarray(out)


def specks(solid):
    """The pieces of `solid` too small to be stone."""
    from hung_shard import pieces
    out = np.zeros_like(solid)
    for part in pieces(solid):
        if part.sum() < SPECK:
            out |= part
    return out


def main():
    pics = {n: picture(n) for n in NAMES}
    if "--sheet" in sys.argv:
        look = Image.new("RGBA", (sum(p.width for p in pics.values()), max(p.height for p in pics.values())), (40, 26, 30, 255))
        x = 0
        for p in pics.values():
            look.alpha_composite(p, (x, 0))
            x += p.width
        look.save(sys.argv[sys.argv.index("--sheet") + 1])
        return
    for n, p in pics.items():
        p.save(OUT / f"broken_tower_{n}.png", optimize=True)
        print(n, p.size)


if __name__ == "__main__":
    main()
