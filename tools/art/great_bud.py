#!/usr/bin/env python3
"""Packs the great bud, the landmark of the Threshold (design bible 12.244).

One PixelLab picture (art/pixellab/scenery/great_bud/base.png), at the hero's 2x density,
is put on the master palette and parted in two pictures, side by side: the bud with no light
in it, and the light alone (the split, the veins and the beads), which `GreatBud` beats and
puts out once the Everbloom is cut.

Usage: python3 tools/art/great_bud.py [--sheet OUT.png]
"""
import colorsys
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art" / "pixellab" / "scenery" / "great_bud" / "base.png"
OUT = ROOT / "assets" / "scenery" / "great_bud.png"
BODY = ("night", "crystal")     # the flesh and its wine edges: no red, which is for what hurts (12.48)
LIGHT = ("sky",)                         # the stillglass
GLASS = ("night",)                       # the stillglass with no light in it


def ramps(names):
    """The master palette's colors in the ramps `names`."""
    from palette import RAMPS
    colors = json.loads((ROOT / "art" / "palette" / "master.json").read_text(encoding="utf8"))["colors"]
    at = [r[0] for r in RAMPS]
    picked = [h.lstrip("#") for n in names for h in colors[at.index(n) * 8:at.index(n) * 8 + 8]]
    return np.array([[int(h[i:i + 2], 16) for i in (0, 2, 4)] for h in picked], float)


def onto(rgb, palette):
    """Each color of `rgb` as the nearest of `palette`, light and dark weighed as the eye does."""
    weigh = np.array([0.55, 0.8, 0.45])
    far = (((rgb[:, None] - palette[None]) * weigh) ** 2).sum(-1)
    return palette[far.argmin(1)]


def is_light(rgb):
    """Which colors are the stillglass's own light: cyan, and not in shadow."""
    out = []
    for r, g, b in rgb / 255:
        h, s, v = colorsys.rgb_to_hsv(r, g, b)
        out.append(0.42 < h < 0.62 and s > 0.12 and v > 0.34 or min(g, b) > 0.75)
    return np.array(out)


def sheet():
    return parted(Image.open(SRC))


def parted(picture):
    """`picture` on the master palette, cropped to its foot, in two: with no light in it, and its light alone."""
    art = np.array(picture.convert("RGBA"))
    solid = art[..., 3] > 127
    rows, cols = np.nonzero(solid)
    mid = art.shape[1] // 2
    half = max(mid - cols.min(), cols.max() + 1 - mid) + 2
    half += half % 2
    foot = rows.max() + 1
    art, solid = art[:foot, mid - half:mid + half], solid[:foot, mid - half:mid + half]
    rgb = art[solid][:, :3].astype(float)
    lit = is_light(rgb)
    dark, light = np.zeros_like(art), np.zeros_like(art)
    flesh = onto(rgb, ramps(BODY))
    # Unlit, the glass keeps its facets, in two steps of the night.
    if lit.any():
        level = rgb[lit].mean(1)
        steps = np.digitize(level, np.quantile(level, (0.35, 0.8)))
        flesh[lit] = ramps(GLASS)[[1, 1, 2]][steps]
    glow = np.zeros((len(rgb), 4), np.uint8)
    glow[lit, :3] = onto(rgb[lit], ramps(LIGHT))
    glow[lit, 3] = 255
    dark[solid] = np.concatenate([flesh, np.full((len(rgb), 1), 255)], 1).astype(np.uint8)
    light[solid] = glow
    return Image.fromarray(np.concatenate([dark, light], 1))


def main():
    out = sheet()
    if "--sheet" in sys.argv:
        w = out.width // 2
        look = Image.new("RGBA", (w * 2, out.height), (44, 28, 48, 255))
        for i in range(2):
            look.alpha_composite(out.crop((0, 0, w, out.height)), (w * i, 0))
        look.alpha_composite(out.crop((w, 0, w * 2, out.height)), (0, 0))
        look.save(sys.argv[sys.argv.index("--sheet") + 1])
        return
    out.save(OUT, optimize=True)
    print(OUT, out.size)


if __name__ == "__main__":
    main()
