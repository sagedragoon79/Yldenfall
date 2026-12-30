#!/usr/bin/env python3
"""Packs the Smelter's great crucible and great furnace (design bible 12.264).

Two PixelLab pictures (art/pixellab/scenery/great_crucible and great_furnace, base.png), at the hero's
2x density, painted on a flat magenta key over the blockouts in scene_paint.py. The key comes off, and
each goes on the master palette. Each sheet is two pictures side by side: the thing with its fire out,
and its fire and hot metal alone, which `Crucible` and `GreatFurnace` flicker. The furnace is built taller
than it was painted (`taller`): a second course of plinth lifts its spout over the pot, and its stack
and pipe go on up into the vault.

Usage: python3 tools/art/smelter_hall.py [--sheet OUT.png]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from broken_towers import specks
from great_bud import onto, ramps
from great_mill import keyed

ROOT = Path(__file__).resolve().parents[2]
NAMES = {                          # name: the ramps of its cold parts
    "great_crucible": ("night", "stone", "bark", "umber", "ash"),
    "great_furnace": ("night", "bark", "umber", "stone"),
}
FIRE = ("ember", "gold", "bark")
HOT = (165, 85)                    # a color is fire when its red is over the first, and stands this far over its blue
WHITE = 205                        # or when it is this pale: the white heart of a fire
UNLIT = 0.36                       # the value fire falls to in the cold picture


def source(name):
    return ROOT / "art" / "pixellab" / "scenery" / name / "base.png"


def shipped(name):
    return ROOT / "assets" / "scenery" / f"{name}.png"


PLINTH = 516                       # the furnace's rows from here down are laid twice
STACK = (24, 14)                   # and its first rows, this many, this many times more over the top


def taller(art):
    """The furnace with its plinth laid twice and its stack run on up."""
    return np.concatenate([art[:STACK[0]]] * STACK[1] + [art, art[PLINTH:]])


def sheet(name):
    art = np.array(Image.open(source(name)).convert("RGBA"))
    if name == "great_furnace":
        art = taller(art)
    solid = ~keyed(art)
    solid &= ~specks(solid)
    rgb = art[solid][:, :3].astype(float)
    r, _, b = rgb.T
    hot = (r > HOT[0]) & (r - b > HOT[1]) | (rgb.min(1) > WHITE)
    cold, fire = np.zeros_like(art), np.zeros_like(art)
    body = onto(np.where(hot[:, None], rgb * UNLIT, rgb), ramps(NAMES[name]))
    cold[solid] = np.concatenate([body, np.full((len(rgb), 1), 255)], 1).astype(np.uint8)
    glow = np.zeros((len(rgb), 4), np.uint8)
    glow[hot, :3] = onto(rgb[hot], ramps(FIRE))
    glow[hot, 3] = 255
    fire[solid] = glow
    return Image.fromarray(np.concatenate([cold, fire], 1))


def main():
    pics = {name: sheet(name) for name in NAMES}
    if "--sheet" in sys.argv:
        look = Image.new("RGBA", (sum(p.width + 8 for p in pics.values()), max(p.height for p in pics.values())), (47, 44, 58, 255))
        x = 0
        for p in pics.values():
            w = p.width // 2
            look.alpha_composite(p.crop((0, 0, w, p.height)), (x, 0))
            look.alpha_composite(p.crop((0, 0, w, p.height)), (x + w, 0))
            look.alpha_composite(p.crop((w, 0, w * 2, p.height)), (x + w, 0))
            x += p.width + 8
        look.save(sys.argv[sys.argv.index("--sheet") + 1])
        return
    for name, p in pics.items():
        p.save(shipped(name), optimize=True)
        print(shipped(name), p.size)


if __name__ == "__main__":
    main()
