#!/usr/bin/env python3
"""Packs the standing stone in its cradle of roots, the landmark of the Root Shrine (design bible 12.245).

One PixelLab picture (art/pixellab/scenery/root_cradle/base.png), at the hero's 2x density, is put on
the master palette and parted in two pictures, side by side: the stone and the roots in their own
dark, and the light alone (the rune and the rims it throws on the roots), which `RootCradle` breathes.

Usage: python3 tools/art/root_cradle.py [--sheet OUT.png]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from great_bud import onto, ramps

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art" / "pixellab" / "scenery" / "root_cradle" / "base.png"
OUT = ROOT / "assets" / "scenery" / "root_cradle.png"
BODY = ("night", "stone", "bark", "umber", "moss", "slate")
GREY = ("slate", "stone")                    # the standing stone and the stones at its foot
LIGHT = ("sky", "leaf", "moss", "slate")
SHINES = ("588074", "9bdbc9", "b1fdf1")     # the picture's own colors of the rune and its rims
STONE = ("97a99f", "bbd8cb", "6c847f", "49534d")   # the stone's own, a step down so the rune outshines it
STONE_DOWN = 0.7
UNLIT = 0.5                                 # how bright what the light falls on is without it


def among(rgb, names):
    """Which of the colors `rgb` are one of `names`."""
    named = [[int(h[i:i + 2], 16) for i in (0, 2, 4)] for h in names]
    return (rgb[:, None] == np.array(named, float)[None]).all(-1).any(1)


def sheet():
    art = np.array(Image.open(SRC).convert("RGBA"))
    solid = art[..., 3] > 127
    rows, cols = np.nonzero(solid)
    top, foot = rows.min(), rows.max() - 1  # less the drawn ground line: it stands on the room's own
    mid = art.shape[1] // 2
    half = max(mid - cols.min(), cols.max() + 1 - mid) + 1
    half += half % 2
    art, solid = art[top:foot, mid - half:mid + half], solid[top:foot, mid - half:mid + half]
    rgb = art[solid][:, :3].astype(float)
    lit, stone = among(rgb, SHINES), among(rgb, STONE)
    dark, light = np.zeros_like(art), np.zeros_like(art)
    body = onto(rgb * np.select([lit, stone], [UNLIT, STONE_DOWN], 1.0)[:, None], ramps(BODY))
    body[stone] = onto(rgb[stone] * STONE_DOWN, ramps(GREY))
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
        look = Image.new("RGBA", (w * 2, out.height), (38, 52, 48, 255))
        for i in range(2):
            look.alpha_composite(out.crop((0, 0, w, out.height)), (w * i, 0))
        look.alpha_composite(out.crop((w, 0, w * 2, out.height)), (0, 0))
        look.save(sys.argv[sys.argv.index("--sheet") + 1])
        return
    out.save(OUT, optimize=True)
    print(OUT, out.size)


if __name__ == "__main__":
    main()
