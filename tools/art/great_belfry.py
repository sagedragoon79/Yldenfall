#!/usr/bin/env python3
"""Packs the great belfry, the landmark of the Sky Steps (design bible 12.251).

One PixelLab picture (art/pixellab/scenery/great_belfry/base.png), at the hero's 2x density, painted
on a flat green key. The key comes off, and the ruin goes on the master palette in two pictures, side
by side: the belfry in its own dark, and the firelight alone (the basket under the bell and the gold
it throws on the arch), which `GreatBelfry` flickers.

Usage: python3 tools/art/great_belfry.py [--sheet OUT.png]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from great_bud import onto, ramps

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art" / "pixellab" / "scenery" / "great_belfry" / "base.png"
OUT = ROOT / "assets" / "scenery" / "great_belfry.png"
BODY = ("night", "stone", "umber", "ochre")   # masonry, timber and bronze
GROWN = ("moss",)                            # the moss on its ledges and the bell's patina
LIGHT = ("gold", "bark")
BELL = (222, 135, 352, 275)                  # where the bell hangs, in the picture
GROUND = 5                                  # the picture's own strip of ground, along its foot
UNLIT = 0.5                                 # how bright what the fire falls on is without it


def greener(art):
    """By how much a pixel is greener than it is anything else."""
    r, g, b = (art[..., i].astype(int) for i in range(3))
    return g - np.maximum(r, b)


def keyed(art):
    """Where the green key is not. The bell's patina is green too, so the key is held to pure green there."""
    x0, y0, x1, y1 = BELL
    key = greener(art) > 12
    key[y0:y1, x0:x1] = greener(art)[y0:y1, x0:x1] > 48
    return (art[..., 3] > 127) & ~key


def shines(rgb):
    """Which colors are the fire or its light: warm and bright, past what bronze and timber reach."""
    r, g, b = rgb.T
    return (r > 190) & (r - b > 70) & (g > 70)


def sheet():
    art = np.array(Image.open(SRC).convert("RGBA"))
    solid = keyed(art)
    solid[-GROUND:] = False
    rows, cols = np.nonzero(solid)
    top, foot = rows.min(), rows.max() + 1
    left, right = cols.min(), cols.max() + 1
    right += (right - left) % 2
    art, solid = art[top:foot, left:right], solid[top:foot, left:right]
    rgb = art[solid][:, :3].astype(float)
    lit = shines(rgb)
    dark, light = np.zeros_like(art), np.zeros_like(art)
    grey = rgb.mean(1, keepdims=True) * UNLIT * np.array([1.0, 0.94, 1.16])
    body = onto(np.where(lit[:, None], grey, rgb), ramps(BODY))
    r, g, b = rgb.T
    green = ~lit & (g > r - 8) & (g - b > 14)
    body[green] = onto(rgb[green], ramps(GROWN))
    # The bell is bronze where it isn't grown over: it came out as grey as the stone.
    at = np.argwhere(solid)
    x0, y0, x1, y1 = BELL
    bell = (at[:, 0] >= y0) & (at[:, 0] < y1) & (at[:, 1] >= x0) & (at[:, 1] < x1) & (g >= b - 4) & ~lit
    clean = bell & (g - np.maximum(r, b) < 16)
    warm = rgb.mean(1, keepdims=True) * np.array([1.18, 0.98, 0.6])
    body[clean] = onto(warm[clean], ramps(("ochre",)))
    glow = np.zeros((len(rgb), 4), np.uint8)
    glow[lit, :3] = onto(rgb[lit], ramps(LIGHT))
    glow[lit, 3] = 255
    dark[solid] = np.concatenate([body, np.full((len(rgb), 1), 255)], 1).astype(np.uint8)
    light[solid] = glow
    return Image.fromarray(np.concatenate([dark, light], 1))


def main():
    out = sheet()
    if "--sheet" in sys.argv:
        w = out.width // 2
        look = Image.new("RGBA", (w * 2, out.height), (40, 26, 30, 255))
        for i in range(2):
            look.alpha_composite(out.crop((0, 0, w, out.height)), (w * i, 0))
        look.alpha_composite(out.crop((w, 0, w * 2, out.height)), (0, 0))
        look.save(sys.argv[sys.argv.index("--sheet") + 1])
        return
    out.save(OUT, optimize=True)
    print(OUT, out.size)


if __name__ == "__main__":
    main()
