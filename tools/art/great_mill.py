#!/usr/bin/env python3
"""Packs the great mill, the landmark of the Windward Climb (design bible 12.262).

One PixelLab picture (art/pixellab/scenery/great_mill/base.png), at the hero's 2x density, painted on
a flat magenta key over the blockout in scene_paint.py. The key comes off, and the mill goes on the
master palette. A few of its rows are dropped and a few laid twice (`ROWS`), so each painted beam lies under
one of the room's own floors to the pixel and its roots reach under the grass. Two pictures, side by
side: the mill in its own dark, and the light of its window alone, which `GreatMill` flickers.

Usage: python3 tools/art/great_mill.py [--sheet OUT.png]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from broken_towers import specks
from great_bud import onto, ramps

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art" / "pixellab" / "scenery" / "great_mill" / "base.png"
OUT = ROOT / "assets" / "scenery" / "great_mill.png"
KEY = 26                                     # how far red and blue both stand over green in the key
BODY = ("umber", "bark", "ochre", "stone")   # trunk, spars and leaf-silk
PANE = (210, 295, 265, 372)                  # where the lit window is, in the picture
UNLIT = 0.42
# (from row, to row, rows more or fewer): the beams are painted at rows 70, 271 and 402.
ROWS = ((90, 262, -9), (290, 395, -3), (425, 540, 12))


def keyed(art):
    """Where the magenta key is, its soft edge too."""
    r, g, b = (art[..., i].astype(int) for i in range(3))
    return (np.minimum(r, b) - g > KEY) | (art[..., 3] < 128)


def fitted(art):
    """`art` with the rows of ROWS taken out or laid twice, evenly over each stretch."""
    at = np.arange(len(art))
    keep = np.ones(len(art), int)
    for first, last, more in ROWS:
        picks = np.linspace(first, last, abs(more) + 2)[1:-1].astype(int)
        keep[picks] += 1 if more > 0 else -1
    return art[np.repeat(at, keep)]


def sheet():
    art = fitted(np.array(Image.open(SRC).convert("RGBA")))
    solid = ~keyed(art)
    solid &= ~specks(solid)
    rgb = art[solid][:, :3].astype(float)
    at = np.argwhere(solid)
    r, g, b = rgb.T
    x0, y0, x1, y1 = PANE
    lit = (at[:, 0] >= y0) & (at[:, 0] < y1) & (at[:, 1] >= x0) & (at[:, 1] < x1) & (r > 150) & (r - b > 70)
    body = onto(np.where(lit[:, None], rgb * UNLIT, rgb), np.concatenate([ramps(BODY), ramps(("night",))[:2]]))
    green = ~lit & (g > r) & (g - b > 12)
    body[green] = onto(rgb[green], ramps(("moss",)))
    dark, light = np.zeros_like(art), np.zeros_like(art)
    dark[solid] = np.concatenate([body, np.full((len(rgb), 1), 255)], 1).astype(np.uint8)
    glow = np.zeros((len(rgb), 4), np.uint8)
    glow[lit, :3] = onto(rgb[lit], ramps(("gold", "bark")))
    glow[lit, 3] = 255
    light[solid] = glow
    return Image.fromarray(np.concatenate([dark, light], 1))


def main():
    out = sheet()
    if "--sheet" in sys.argv:
        w = out.width // 2
        look = Image.new("RGBA", (w * 2, out.height), (116, 141, 130, 255))
        for i in range(2):
            look.alpha_composite(out.crop((0, 0, w, out.height)), (w * i, 0))
        look.alpha_composite(out.crop((w, 0, w * 2, out.height)), (0, 0))
        look.save(sys.argv[sys.argv.index("--sheet") + 1])
        return
    out.save(OUT, optimize=True)
    print(OUT, out.size)


if __name__ == "__main__":
    main()
