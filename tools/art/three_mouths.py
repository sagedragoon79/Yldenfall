#!/usr/bin/env python3
"""Packs the Three Mouths, the Fountain Plaza's back wall (design bible 12.263).

One PixelLab picture (art/pixellab/scenery/three_mouths/base.png), at the hero's 2x density, painted on
a flat magenta key over the blockout in scene_paint.py. The key comes off, the wall goes on the master
palette, and a sign is cut in each keystone. Beside it lie the parts that light up, each alone (`CELLS`):
`SpringWall` lights them as the springs return, the roots first, then the trunk, then the leaves.

Usage: python3 tools/art/three_mouths.py [--sheet OUT.png]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

from broken_towers import specks
from great_bud import onto, ramps
from great_mill import keyed
from hung_shard import pieces

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art" / "pixellab" / "scenery" / "three_mouths" / "base.png"
OUT = ROOT / "assets" / "scenery" / "three_mouths.png"
BOX = (21, 0, 425, 554)                      # the wall in the picture: its middle is the middle mouth
CELLS = ("wall", "lamps", "roots", "trunk", "leaves", "signs", "water")
FLAMES = ((40, 396, 56, 417), (392, 396, 408, 417))
MOUTHS = (106, 223, 340)                     # the middle of each niche
KEYSTONE = 301                               # the top row of a sign
SIGNS = (("....#....", "...###...", "..##.##..", ".##.#.##.", ".#..#..#.", ".##.#.##.", "..#####..", "....#....", "....#...."),
         (".........", ".##...##.", "#..#.#..#", "....#....", ".##...##.", "#..#.#..#", "....#....", ".##...##.", "#..#.#..#"),
         ("......##.", ".....##..", "....##...", "...##....", "..######.", "....##...", "...##....", "..##.....", ".##......"))
BASIN = ((68, 495), (380, 495), (392, 510), (55, 510))      # the bed of the trough
CROWN = (112, 46, 336, 194)
TRUNK = ((196, 118), (252, 118), (240, 180), (240, 215), (252, 240), (200, 240), (209, 210), (212, 180))
ROOTS = (((215, 238), (175, 250), (132, 261), (119, 275), (110, 285), (90, 294), (87, 307)),
         ((213, 243), (190, 257), (182, 272), (183, 292), (167, 316)),
         ((221, 235), (227, 252), (218, 270), (222, 287), (238, 312)),
         ((232, 232), (250, 252), (270, 262), (276, 277), (275, 292), (279, 319)),
         ((238, 230), (275, 250), (297, 261), (322, 266), (332, 282), (357, 297)))
CARVED = 132                                 # how bright the lit face of a leaf or a limb is, at least
SHADED = 104                                 # and of the trunk and the roots, whose right side is in shade
LIMB = 45                                    # a patch of it larger than this is wood, not a leaf
UNLIT = 0.42
LIME = 0.55                                  # the dry streaks are stone, not water


def stencil(size, draw):
    im = Image.new("1", size)
    draw(ImageDraw.Draw(im))
    return np.array(im)


def sheet():
    art = np.array(Image.open(SRC).convert("RGBA"))
    size = art.shape[1], art.shape[0]
    solid = ~keyed(art)
    solid &= ~specks(solid)
    rgb = art[..., :3].astype(float)
    r, g, b = (rgb[..., i] for i in range(3))
    bright = rgb @ (0.3, 0.59, 0.11)
    flame = stencil(size, lambda d: [d.rectangle(f, fill=1) for f in FLAMES]) & (r > 150) & (r - b > 60)
    green = ~flame & (g > r) & (g - b > 12)
    sign = np.zeros(solid.shape, bool)
    for cx, rows in zip(MOUTHS, SIGNS):
        sign[KEYSTONE:KEYSTONE + 9, cx - 4:cx + 5] = [[c == "#" for c in row] for row in rows]
    basin = stencil(size, lambda d: d.polygon(BASIN, fill=1)) & ~green
    lit, wood = (bright > CARVED) & ~green, (bright > SHADED) & ~green
    crown = stencil(size, lambda d: d.ellipse(CROWN, fill=1)) & lit
    limbs = np.any([p for p in pieces(crown) if p.sum() > LIMB], 0)
    trunk = (stencil(size, lambda d: d.polygon(TRUNK, fill=1)) & wood) | limbs
    roots = stencil(size, lambda d: [d.line(p, fill=1, width=9) for p in ROOTS]) & wood & ~trunk

    wall = onto(np.where(flame[..., None], rgb * UNLIT, rgb).reshape(-1, 3), np.concatenate([ramps(("umber", "stone")), ramps(("night",))[:2]])).reshape(rgb.shape)
    wall[green] = onto(rgb[green], ramps(("moss",)))
    lime = stencil(size, lambda d: [d.rectangle((x - 12, 384, x + 12, 440), fill=1) for x in MOUTHS]) & (r > 100) & (r - b > 30)
    wall[lime] = onto(rgb[lime] * LIME, ramps(("ash",)))
    wall[sign] = ramps(("umber",))[0]
    under = np.roll(sign, 1, 0) & ~sign
    wall[under] = ramps(("umber",))[5]

    def part(mask, names, gain=1.0):
        out = np.zeros_like(art)
        out[mask, :3] = onto(np.clip(rgb[mask] * gain, 0, 255), ramps(names)) if mask.any() else 0
        out[mask, 3] = 255
        return out

    def lifted(mask, name, low):
        """The part in the lit half of one ramp, by its own steps of value."""
        out = np.zeros_like(art)
        steps = np.digitize(bright[mask], np.quantile(bright[mask], (0.35, 0.75)))
        out[mask, :3] = ramps((name,))[low + steps]
        out[mask, 3] = 255
        return out

    cells = [np.dstack([wall, np.where(solid, 255, 0)]).astype(np.uint8) * solid[..., None],
             part(flame, ("gold",)), lifted(roots, "sky", 3), lifted(trunk, "sky", 3), lifted(crown & ~trunk, "leaf", 3),
             lifted(sign, "sky", 4), lifted(basin, "sky", 1)]
    x0, y0, x1, y1 = BOX
    return Image.fromarray(np.concatenate([c[y0:y1, x0:x1] for c in cells], 1))


def main():
    out = sheet()
    if "--sheet" in sys.argv:
        w = out.width // len(CELLS)
        look = Image.new("RGBA", (w * 2, out.height), (58, 38, 40, 255))
        for i in range(len(CELLS)):
            cell = out.crop((w * i, 0, w * (i + 1), out.height))
            if i < 2:
                look.alpha_composite(cell, (0, 0))
            look.alpha_composite(cell, (w, 0))
        look.save(sys.argv[sys.argv.index("--sheet") + 1])
        return
    out.save(OUT, optimize=True)
    print(OUT, out.size)


if __name__ == "__main__":
    main()
