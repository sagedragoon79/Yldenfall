#!/usr/bin/env python3
"""Thane Vorrund coming down, in gold, which stands where his leap will land (design bible 12.290):
assets/vfx/thane_landing.png, the king on top and the cracked king under him, eight steps of the tell across.
It is cut from a frame of his own leap, so rerun it after castgen.py changes his sheets.

Run from the repository's root: python3 tools/art/leap_ghost.py [--sheet OUT.png]   (2x, to look at)"""
import json
import sys

import numpy as np
from PIL import Image

from wavegen import GOLD, GOLD_DARK, GROWS, HOT, WAITING, near

OUT = "assets/vfx/thane_landing.png"
# The cracked king brings the axe down off his shoulder: over his head it is lost against his glass.
SHEETS = {"thane_vorrund": 4, "thane_vorrund_cracked": 0}
# The cell cut from a sheet's own, in its pixels (two a world pixel), and his middle and his foot in it.
WIDE, TALL, MIDDLE, FOOT = 208, 216, 100, 212
# How far up him the light climbs (sheet pixels): all of him, from his cape's hem to the axe.
CLIMB = 210
# His own drawing inside the line, in the tell's golds from dark to light, and how much of it shows.
TONES = np.array(((46, 26, 22), (92, 54, 30), (150, 98, 44), (206, 150, 66)))
BODY = 150


def pose(name, frame):
    meta = json.load(open(f"assets/sprites/{name}.json", encoding="utf-8"))
    im = Image.open(f"assets/sprites/{name}.png").convert("RGBA")
    (w, h), (ox, oy), a = meta["cell"], meta["origin"], meta["animations"]["leap"]
    x, y = frame * w + ox - MIDDLE, a["row"] * h + oy - FOOT
    return np.array(im.crop((x, y, x + WIDE, y + TALL))).astype(int)


def drawn(name, frame):
    """(the line round him, which of TONES each pixel of him is)."""
    px = pose(name, frame)
    solid = px[..., 3] > 127
    light = px[..., :3] @ np.array((0.3, 0.59, 0.11))
    tone = np.digitize(light, np.percentile(light[solid], (30, 62, 88)))
    return solid & ~shrink(solid, 2), solid, tone


def shrink(mask, by):
    for _ in range(by):
        mask = ~near(~mask)
    return mask


def ghost(him, g):
    """Him, `g` steps into the tell. All of him stands from the first step; the time gone burns up the line."""
    rim, solid, tone = him
    k = g / (GROWS - 1)
    up = FOOT - np.mgrid[0:TALL, 0:WIDE][0]
    burnt = up < 8 + k * CLIMB
    rgb, alpha = np.zeros(rim.shape + (3,)), np.zeros(rim.shape)
    rgb[solid], alpha[solid] = TONES[tone[solid]], BODY
    seam = near(rim) & ~solid
    rgb[seam], alpha[seam] = GOLD_DARK, 170
    rgb[rim], alpha[rim] = WAITING, 255
    rgb[rim & burnt] = GOLD + (HOT - GOLD) * k
    return np.dstack([rgb, alpha]).astype(np.uint8)


def sheet():
    rows = [drawn(n, f) for n, f in SHEETS.items()]
    return Image.fromarray(np.vstack([np.hstack([ghost(r, g) for g in range(GROWS)]) for r in rows]))


if __name__ == "__main__":
    s = sheet()
    s.save(OUT)
    if "--sheet" in sys.argv:
        look = Image.new("RGBA", (WIDE * 4, TALL * 2), (40, 42, 62, 255))
        for i in range(8):
            c = i % 4 * 2 + 1
            look.alpha_composite(s.crop((c * WIDE, i // 4 * TALL, c * WIDE + WIDE, i // 4 * TALL + TALL)), (i % 4 * WIDE, i // 4 * TALL))
        look.resize((look.width * 2, look.height * 2), 0).save(sys.argv[sys.argv.index("--sheet") + 1])
