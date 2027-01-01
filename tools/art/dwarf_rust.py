#!/usr/bin/env python3
"""The Crystal Dwarf's warm paint (design bible 12.298). PixelLab painted his cloth in the flooded halls' own
teal and his steel in their gray blue, so nothing but his glass parted him from the water. This turns the cloth
to the red of rust and the steel, his arms and his beard to pale bronze. His outline, his glass, every line of
his drawing and every pixel's alpha are left as painted.

pixellab_sheets.py runs it on every frame as it packs his strips; the raw clips are not touched.
Look at it: python3 tools/art/dwarf_rust.py OUT.png   (every frame he uses, before over after)"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

LUMA = np.array([0.299, 0.587, 0.114])
# A tone each: a color whose luma is 1, so the turn alone moves no value; how far a pixel is turned toward it;
# and the gain on its value.
CLOTH = (np.array([1.72, 0.73, 0.50]), 0.95, 1.12)
METAL = (np.array([1.20, 0.97, 0.63]), 0.75, 1.12)
# The teal his cloth is painted in, and his glass, which is kept: a hue (degrees), the band's half width, and
# the least saturation.
DYE = (192, 24, 0.30)
GLASS = (305, 45, 0.30)
# A pixel darker than the first is his outline and is left; from the second on it is turned whole.
LINE = (0.10, 0.20)


def soft(lo, hi, x):
    t = np.clip((x - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def hsv(rgb):
    mx, mn = rgb.max(-1), rgb.min(-1)
    d = np.maximum(mx - mn, 1e-9)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    h = np.where(mx == r, ((g - b) / d) % 6, np.where(mx == g, (b - r) / d + 2, (r - g) / d + 4)) * 60
    return h, np.where(mx > 0, (mx - mn) / np.maximum(mx, 1e-9), 0), mx


def in_band(h, s, band):
    away = np.abs((h - band[0] + 180) % 360 - 180)
    return (1 - soft(band[1], band[1] + 12, away)) * soft(band[2], band[2] + 0.1, s)


def stepped(im, frame=None):
    """`im` in his warm paint. `frame` is (clip, number), as every paint of pixellab_sheets.py takes."""
    a = np.array(im.convert("RGBA"))
    rgb = a[..., :3] / 255.0
    h, s, v = hsv(rgb)
    dyed = in_band(h, s, DYE)[..., None]
    turn = ((1 - in_band(h, s, GLASS)) * soft(*LINE, v))[..., None]
    light = (rgb @ LUMA)[..., None]
    tone, by, gain = (CLOTH[i] * dyed + METAL[i] * (1 - dyed) for i in range(3))
    k = turn * by
    out = (rgb * (1 - k) + light * tone * k) * (1 + (gain - 1) * turn)
    a[..., :3] = (np.clip(out, 0, 1) * 255).round().astype(np.uint8)
    return Image.fromarray(a, "RGBA")


def contact(out):
    import pixellab_sheets
    rows = []
    for name, folder in pixellab_sheets.ENEMY_SHEETS["crystal_dwarf"].items():
        paths = pixellab_sheets.frames_of(folder)
        rows += [pixellab_sheets.pack(paths), pixellab_sheets.pack(paths, True, stepped)]
    sheet = Image.new("RGBA", (max(r.width for r in rows), sum(r.height for r in rows)), (24, 40, 56, 255))
    y = 0
    for r in rows:
        sheet.alpha_composite(r, (0, y))
        y += r.height
    Path(out).parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out)


if __name__ == "__main__":
    contact(sys.argv[1])
