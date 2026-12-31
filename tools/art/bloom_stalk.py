#!/usr/bin/env python3
"""Packs the Veins' stalk, the landmark of the last climb (design bible 12.276).

Four PixelLab pictures (art/pixellab/scenery/stalk_*/base.png, asked for by `scene_paint.py`) at the
hero's 2x density: the root, the middle and the crown, laid one on the next, and two clumps of roots
that lie over the two joins. Together they are put on the master palette and parted in two pictures,
side by side: the stalk with no light in it, and the light in its six wounds alone, which `BloomStalk`
puts out one by one.

Usage: python3 tools/art/bloom_stalk.py [--sheet OUT.png]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from great_bud import is_light, onto, ramps

ROOT = Path(__file__).resolve().parents[2]
SCENERY = ROOT / "art" / "pixellab" / "scenery"
OUT = ROOT / "assets" / "scenery" / "bloom_stalk.png"
WIDE, TALL = 384, 1984
AT = (("stalk_middle", 648), ("stalk_root", 1296), ("stalk_crown", 0))     # the row each picture starts at; each laps 40 over the next
JOINS = (668, 1316)
CLUMP_ROWS = (106, 290)
CLUMPS = ((8, 302, "east"), (388, 662, "west"))      # the columns of each clump in their picture, and which end is cut
TUCK = 14
WANDER = 24
WOUNDED = (184, 1840)                    # the rows the six wounds lie in: nothing else on it is lit
SIDES = 330                              # the crown's limbs may touch its picture's sides over this row
FLESH_VALUE = 0.7                        # the stalk stands behind the shelves: darker than they are
FLESH_LIGHTEST = 125                     # no channel of its flesh reaches this
LIGHT_STEPS = slice(2, 5)                # the wounds burn in sky-2 to sky-4: the veins' own crystals stay brighter


def keyed(name):
    """A picture off its green key. What the key only stained (a soft tip, an edge) keeps its shape and loses the green."""
    px = np.array(Image.open(SCENERY / name / "base.png").convert("RGBA"))
    r, g, b = (px[..., i].astype(int) for i in range(3))
    over = g - np.maximum(r, b)
    glass = b - r > 40
    out = over > 45
    for _ in range(2):
        near = np.pad(out, 1)
        near = near[:-2, 1:-1] | near[2:, 1:-1] | near[1:-1, :-2] | near[1:-1, 2:]
        out |= near & (over > 25) & ~glass
    stain = ~out & ~glass & (g > np.minimum(r, b))
    px[..., 1] = np.where(stain, np.minimum(r, b) * 3 // 4, g)
    px[out] = 0
    px[~out, 3] = 255
    return px


def _grown_sides(out):
    """The crown's limbs run off their picture's two sides: there they turn up into the vault instead,
    on an edge that wanders, in shadow, with an outline."""
    y = np.arange(SIDES)
    wave = 5 + 4 * np.sin(y / 19.0) + 3 * np.sin(y / 7.3 + 1)
    for flip, turn in ((out, 0), (out[:, ::-1], 2.1)):
        for row in y:
            edge = int(round(wave[row] + 2 * np.sin(row / 11.0 + turn)))
            if not flip[row, edge + 2, 3]:
                continue
            flip[row, :edge] = 0
            flip[row, edge:edge + 2, :3] = (14, 10, 20)
            shade = flip[row, edge + 2:edge + 12, :3]
            shade[:] = (shade * np.linspace(0.45, 0.9, len(shade))[:, None]).astype(np.uint8)


def whole():
    """The three lengths, one on the next, and a clump of roots over each join: it comes round from
    behind the trunk, so its cut end stops at the trunk's own edge."""
    out = np.zeros((TALL, WIDE, 4), np.uint8)
    for name, row in AT:
        px = keyed(name)
        there = out[row:row + len(px)]
        there[px[..., 3] > 0] = px[px[..., 3] > 0]
    _grown_sides(out)
    clumps = keyed("stalk_collars")[CLUMP_ROWS[0]:CLUMP_ROWS[1]]
    trunk = out[..., 3] > 0
    for (x0, x1, cut), join in zip(CLUMPS, JOINS):
        clump = clumps[:, x0:x1]
        top = join - len(clump) // 2
        rows = np.flatnonzero(trunk[top:top + len(clump)].any(0))
        # The cut end lies TUCK px past the trunk's edge, and what is past the edge is behind it.
        left = rows[-1] + 1 + TUCK - clump.shape[1] if cut == "east" else rows[0] - TUCK
        for y in range(len(clump)):
            # The widest the trunk is near this row: its two lengths meet in a step.
            edge = np.flatnonzero(trunk[top + y - WANDER:top + y + WANDER + 1].any(0))
            for x in range(clump.shape[1]):
                at = left + x
                behind = at > edge[-1] if cut == "east" else at < edge[0]
                if clump[y, x, 3] and 0 <= at < WIDE and not behind:
                    out[top + y, at] = clump[y, x]
    return out


def sheet():
    art = whole()
    solid = art[..., 3] > 0
    rgb = art[solid][:, :3].astype(float)
    tones, back = np.unique(rgb, axis=0, return_inverse=True)
    back = back.reshape(-1)
    lit = is_light(tones)
    shades = ramps(("night", "crystal"))
    flesh = onto(tones * FLESH_VALUE, shades[shades.max(1) < FLESH_LIGHTEST])
    sky, night = ramps(("sky",))[LIGHT_STEPS], ramps(("night",))
    level = tones.mean(1)
    # Unlit, the glass keeps its facets, in two steps of the night.
    flesh[lit] = night[np.where(level[lit] > np.quantile(level[lit], 0.6), 2, 1)]
    glow = np.zeros((len(tones), 4), np.uint8)
    glow[lit, :3] = sky[np.digitize(level[lit], np.quantile(level[lit], (0.3, 0.7)))]
    glow[lit, 3] = 255
    dark, light = np.zeros_like(art), np.zeros_like(art)
    dark[solid] = np.concatenate([flesh, np.full((len(tones), 1), 255)], 1).astype(np.uint8)[back]
    light[solid] = glow[back]
    light[:WOUNDED[0]] = light[WOUNDED[1]:] = 0
    return Image.fromarray(np.concatenate([dark, light], 1))


def main():
    out = sheet()
    if "--sheet" in sys.argv:
        look = Image.new("RGBA", (WIDE * 2, TALL), (44, 28, 48, 255))
        for i in range(2):
            look.alpha_composite(out.crop((0, 0, WIDE, TALL)), (WIDE * i, 0))
        look.alpha_composite(out.crop((WIDE, 0, WIDE * 2, TALL)), (0, 0))
        look.save(sys.argv[sys.argv.index("--sheet") + 1])
        return
    out.save(OUT, optimize=True)
    print(OUT, out.size)


if __name__ == "__main__":
    main()
