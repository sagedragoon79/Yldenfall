#!/usr/bin/env python3
"""Packs the great scale, the landmark of the Drowned Market (design bible 12.248).

One PixelLab picture (art/pixellab/scenery/great_scale/base.png), at the hero's 2x density, is put on
the master palette and parted in two pictures, side by side: the scale in its own dark, and the light
alone (the stillglass in the low pan, and the glow it throws up the column), which `GreatScale` breathes.

Usage: python3 tools/art/great_scale.py [--sheet OUT.png]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from great_bud import onto, ramps

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art" / "pixellab" / "scenery" / "great_scale" / "base.png"
OUT = ROOT / "assets" / "scenery" / "great_scale.png"
BODY = ("night", "stone", "umber", "ochre", "sky", "slate")   # masonry, tarnished bronze and waterweed
LIGHT = ("crystal",)
UNLIT = 0.42                                # how bright what the light falls on is without it


def shines(rgb):
    """Which colors are the stillglass or its light: magenta, far from the grey-violet of the stone."""
    r, g, b = rgb.T
    return (r > 90) & (r - g > 60) & (b - g > 60)


def sheet():
    art = np.array(Image.open(SRC).convert("RGBA"))
    solid = art[..., 3] > 127
    rows, cols = np.nonzero(solid)
    top, foot = rows.min(), rows.max() + 1
    mid = art.shape[1] // 2
    half = max(mid - cols.min(), cols.max() + 1 - mid) + 1
    half += half % 2
    art, solid = art[top:foot, mid - half:mid + half], solid[top:foot, mid - half:mid + half]
    rgb = art[solid][:, :3].astype(float)
    lit = shines(rgb)
    dark, light = np.zeros_like(art), np.zeros_like(art)
    # Without its light the glass and the stone under it keep their shapes, in the stone's grey.
    grey = rgb.mean(1, keepdims=True) * UNLIT * np.array([1.0, 0.94, 1.16])
    body = onto(np.where(lit[:, None], grey, rgb), ramps(BODY))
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
        look = Image.new("RGBA", (w * 2, out.height), (27, 30, 44, 255))
        for i in range(2):
            look.alpha_composite(out.crop((0, 0, w, out.height)), (w * i, 0))
        look.alpha_composite(out.crop((w, 0, w * 2, out.height)), (0, 0))
        look.save(sys.argv[sys.argv.index("--sheet") + 1])
        return
    out.save(OUT, optimize=True)
    print(OUT, out.size)


if __name__ == "__main__":
    main()
