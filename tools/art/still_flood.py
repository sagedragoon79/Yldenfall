#!/usr/bin/env python3
"""Packs the two pieces that stand in Thane Vorrund's hall (design bible 12.252).

The great window with the flood stopped in it (art/pixellab/scenery/still_flood/window/base.png) is parted
in two pictures, side by side: the window dry, and the water alone, which `StillFlood` lights and lets fall.
The king's empty throne (.../throne/base.png) is parted in the throne in its own dark and the light of the
stillglass grown through it, which `KingsThrone` breathes. Both are PixelLab pictures at the hero's 2x
density, painted on a flat key, and go on the master palette.

Usage: python3 tools/art/still_flood.py [--sheet OUT.png]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

from great_bud import onto, ramps

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art" / "pixellab" / "scenery" / "still_flood"
OUT = {n: ROOT / "assets" / "scenery" / f"{f}.png" for n, f in (("window", "still_flood"), ("throne", "kings_throne"))}
STONE = ("night", "stone")
WEED = ("sky",)
WATER = ("sky",)
GLASS = ("crystal",)
OPENING = (52, 60, 396, 556)      # the inside of the arch, where the water is
SILL = 556                        # the row its sill starts on
RUBBLE = 516                      # fallen stone lies over their feet from this row down
MULLIONS = ((112, 138), (312, 336))   # the two posts the splash hides the feet of
LIP = (152, 298)                  # where the torrent comes over the rail
POST_FROM = (330, 428)            # the rows of a post that are laid again under the splash
WINDOW_DIM = 0.78                 # the wall stands behind the fight: its stone and its water are held down
WATER_DIM = 0.80
# Its splash is foam with little light on it: from this row to this one the water sinks to this share of its value
# (12.297), or its white tips stand behind the king's feet and every mark on the floor.
SPLASH, FOAM_LIGHT = (380, 520), (1.0, 0.52)
BEHIND = np.array([0.7, 1.0, 1.15])  # the dark water past the window: blue, a step over black
UNLIT = 0.5
THRONE_DIM = 0.86                 # so is the throne, which he stands before when he is warded
CUSHION = 0.62                    # rotted: it was the reddest thing in the hall


def keyed(art, high, low):
    """Where the key is not: the key's channels stand far over the others."""
    a = art.astype(int)
    over = np.min([a[..., i] for i in high], 0) - np.max([a[..., i] for i in low], 0)
    return over <= 60


def parted(solid, one, two):
    """Two pictures side by side, on one canvas trimmed to what is `solid`."""
    rows, cols = np.nonzero(solid)
    top, foot, left, right = rows.min(), rows.max() + 1, cols.min(), cols.max() + 1
    right += (right - left) % 2
    cut = [np.pad(p, ((0, 0), (0, 1), (0, 0)))[top:foot, left:right] for p in (one, two)]
    return Image.fromarray(np.concatenate(cut, 1))


def laid(where, rgb, names):
    out = np.zeros(where.shape + (4,), np.uint8)
    out[where, :3] = onto(rgb, ramps(names))
    out[where, 3] = 255
    return out


def window():
    art = np.array(Image.open(SRC / "window" / "base.png").convert("RGBA"))
    solid = keyed(art[..., :3], (0, 2), (1,))
    rgb = art[..., :3].astype(float)
    r, g, b = (rgb[..., i] for i in range(3))
    x0, y0, x1, y1 = OPENING
    # The torrent: teal and lit, inside the opening, with the dark lines between its strands closed.
    wet = (g - r > 34) & (g > 78)
    body = np.zeros(wet.shape, bool)
    body[204:y1, 60:388] = wet[204:y1, 60:388]
    body[:262, :LIP[0]] = body[:262, LIP[1]:] = False     # the rail's own lit edge is no water
    for a, z in MULLIONS:                                 # nor is a post's, over the splash
        body[:438, a - 2:z + 2] = False
        body[438:464, (a - 2 if a < 200 else 324):(126 if a < 200 else z + 2)] = False
    pic = Image.fromarray((body * 255).astype(np.uint8))
    shut = np.array(pic.filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.MinFilter(7))) > 0
    water = body | (shut & (g - r > 6))
    dry = rgb.copy()
    # What it hid: the dark behind the window, the feet of the two posts, and the sill.
    night = np.median(rgb[300:420, 66:104].reshape(-1, 3), 0)
    dry[water] = night
    grown = np.array(Image.fromarray((water * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5))) > 0
    dry[grown & (np.arange(len(dry))[:, None] < SILL - 24)] = night
    a0, a1 = POST_FROM
    for a, z in MULLIONS:
        for y in range(a1, SILL):
            hid = water[y, a - 4:z + 4] | grown[y, a - 4:z + 4] | (y < RUBBLE)
            dry[y, a - 4:z + 4][hid] = rgb[a0 + (y - a1) % (a1 - a0), a - 4:z + 4][hid]
    low = water & (np.arange(len(dry))[:, None] >= SILL - 8)
    ys, xs = np.nonzero(low)
    dry[ys, xs] = rgb[np.minimum(SILL + 8 + ys % 12, len(rgb) - 1), xs]
    behind = np.abs(dry - night).max(-1) < 14
    weed = (dry[..., 1] - dry[..., 0] > 18)
    pic = laid(solid, dry[solid] * WINDOW_DIM, STONE)
    pic[weed & solid] = laid(weed & solid, dry[weed & solid] * WINDOW_DIM, WEED)[weed & solid]
    pic[behind & solid] = laid(behind & solid, dry[behind & solid] * BEHIND, WEED)[behind & solid]
    wet = rgb * np.interp(np.arange(len(rgb)), SPLASH, FOAM_LIGHT)[:, None, None]
    return parted(solid, pic, laid(water & solid, wet[water & solid] * WATER_DIM, WATER))


def throne():
    art = np.array(Image.open(SRC / "throne" / "base.png").convert("RGBA"))
    solid = keyed(art[..., :3], (1,), (0, 2))
    rgb = art[..., :3].astype(float)
    r, g, b = (rgb[..., i] for i in range(3))
    lit = solid & (r - g > 60) & (b - g > 50)
    grey = rgb.mean(-1, keepdims=True) * UNLIT * np.array([1.0, 0.94, 1.16])
    red = (r - g > 40) & (b < 90)
    rgb = np.where(red[..., None], rgb * CUSHION, rgb * THRONE_DIM)
    dark = laid(solid, np.where(lit[..., None], grey, rgb)[solid], ("night", "stone"))
    for where, names in (((r - b > 40) & (g > 60), ("umber", "ochre")), (red, ("bark",)), (g - r > 18, WEED)):
        at = where & solid & ~lit
        if at.any():
            dark[at] = laid(at, rgb[at], names)[at]
    return parted(solid, dark, laid(lit, rgb[lit], GLASS))


PICTURES = {"window": window, "throne": throne}


def main():
    made = {n: f() for n, f in PICTURES.items()}
    if "--sheet" in sys.argv:
        look = Image.new("RGBA", (sum(p.width // 2 * 3 for p in made.values()), max(p.height for p in made.values())), (27, 30, 44, 255))
        x = 0
        for p in made.values():
            w = p.width // 2
            for i, parts in enumerate(((0,), (1,), (0, 1))):
                for k in parts:
                    look.alpha_composite(p.crop((k * w, 0, k * w + w, p.height)), (x + i * w, look.height - p.height))
            x += w * 3
        look.save(sys.argv[sys.argv.index("--sheet") + 1])
        return
    for n, p in made.items():
        p.save(OUT[n], optimize=True)
        print(OUT[n], p.size)


if __name__ == "__main__":
    main()
