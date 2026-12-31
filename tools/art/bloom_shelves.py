#!/usr/bin/env python3
"""Packs the Evercrown's shelves: four things a flower grows, each cut to every length a shelf is laid in
(design bible 12.281).

Two PixelLab pictures (art/pixellab/scenery/bloom_shelves and bloom_stands, asked for by `scene_paint.py`),
at the hero's 2x density on a green key, hold a petal, a calyx, a seed pod and a run of bud scales, each long
and short. The key comes off, each goes on the master palette with its tread the lightest thing on it, and it is
cut to 1 to 14 cells: a shorter copy loses columns from its middle, a longer one has some laid twice, where the
two sides of the cut are most alike. Beside them lies one straight stem, which `GrownShelf` bends into the arms
the shelves grow on. What the shelves stand on is cut out for `support_paint.py`.

Usage: python3 tools/art/bloom_shelves.py [--sheet OUT.png]
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from bloom_stalk import keyed
from great_bud import is_light, onto, ramps

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "scenery"
STANDS = ROOT / "art" / "pixellab" / "scenery" / "supports" / "evercrown" / "base.png"
CELL = 32                       # art px to a cell
LENGTHS = range(1, 15)          # the lengths a shelf is cut to, in cells
SHORT = 6                       # up to this many cells a shelf is cut from its short picture
# Each shelf: its picture, and the box (left, top, right, foot) of its long copy and its short one.
SHELVES = {
    "petal": ("bloom_shelves", (0, 0, 334, 66), (334, 0, 512, 66)),
    "calyx": ("bloom_shelves", (0, 246, 334, 374), (334, 246, 512, 374)),
    "pod": ("bloom_shelves", (0, 376, 334, 450), (334, 376, 512, 450)),
    "scales": ("bloom_stands", (0, 296, 346, 448), (346, 296, 512, 448)),
}
STAND_ROWS = 236                # the stands' half of their picture
STEM = (164, 250, 24, 196)      # the bowed stem in it: columns, then the rows the arms are made of
STEM_WIDE = 20                  # the straightened stem, art px across
TREAD = 5                       # rows of pale skin along a shelf's top
TREAD_TONES = ("night-7", "night-6", "night-6", "night-5", "night-4")
BODY_VALUE = 0.86               # under its tread a shelf is darker than it was painted
FOOT_VALUE = 0.5               # and darker still at its foot
FALL = 70.0                     # how far down that falls, art px
ROUND = 14                      # how far the scales draw in at their ends, art px
SEEDS = 9                       # the pod's seeds lie under this row


def tones(*names):
    """Master palette colors by name ("night-6")."""
    return np.array([ramps((n.rsplit("-", 1)[0],))[int(n.rsplit("-", 1)[1])] for n in names])


def biggest(solid):
    """`solid` without the specks the key left: pieces of 24 px or more."""
    from support_paint import whole
    keep = whole(solid)
    rows = np.flatnonzero(keep.sum(1) >= 3)
    keep[:rows[0]] = keep[rows[-1] + 1:] = False
    return keep


def shelf(name, short):
    """One shelf off its key, cropped to its tread: (rgb, solid). Row 0 is where feet stand."""
    picture, *boxes = SHELVES[name]
    x0, y0, x1, y1 = boxes[1 if short else 0]
    px = keyed(picture)[y0:y1, x0:x1]
    solid = biggest(px[..., 3] > 0)
    # The tread: the first row that runs most of the shelf's length.
    top = int(np.flatnonzero(solid.sum(1) > solid.any(0).sum() * 0.8)[0])
    cols = np.flatnonzero(solid[top:].any(0))
    box = slice(top, np.flatnonzero(solid.any(1))[-1] + 1), slice(cols[0], cols[-1] + 1)
    return px[box][..., :3].astype(float), solid[box]


def columns(rgb, solid, want):
    """Which columns a copy `want` long is made of: the cut falls near the middle, where its two sides agree."""
    have = solid.shape[1]
    lost = have - want
    if lost == 0:
        return np.arange(have)
    look = np.where(solid[..., None], rgb, -160.0)
    best, at = None, None
    low, high = int(want * 0.3), int(want * 0.7)
    for a in range(max(low, 2, 2 - lost), max(high, low + 1)):
        b = a + lost
        if not 2 <= b < have - 1:
            continue
        cost = np.abs(look[:, a - 2:a] - look[:, b - 2:b]).sum() + abs(a - want / 2) * 12
        if best is None or cost < best:
            best, at = cost, a
    if at is None:
        return np.floor(np.arange(want) * have / want).astype(int)
    return np.concatenate([np.arange(at), np.arange(at + lost, have)])


def dressed(rgb, solid, glows):
    """A shelf on the master palette: the pale tread, the body falling to dark, and its seeds."""
    h, w = solid.shape
    fall = np.clip(np.arange(h) / FALL, 0, 1)[:, None, None]
    lit = is_light(rgb.reshape(-1, 3)).reshape(h, w) & solid if glows else np.zeros_like(solid)
    out = np.zeros((h, w, 4), np.uint8)
    body = rgb * (BODY_VALUE + (FOOT_VALUE - BODY_VALUE) * fall)
    out[solid, :3] = onto(body[solid], ramps(("night",))[:5])
    lit[:SEEDS] = False
    if lit.any():
        # Dimmer than the veins' own light: a seed is nothing to cut.
        out[lit, :3] = onto(rgb[lit] * 0.55, tones("sky-1", "sky-2", "sky-3"))
    skin = tones(*TREAD_TONES)
    for row in range(TREAD):
        there = solid[row]
        out[row, there, :3] = skin[row]
    # The tread's ends round off, and its outline closes over them.
    out[solid, 3] = 255
    return out


def cut(name, cells):
    """`name` cut to `cells` cells, dressed."""
    rgb, solid = shelf(name, cells <= SHORT)
    cols = columns(rgb, solid, cells * CELL)
    rgb, solid = rgb[:, cols], solid[:, cols]
    if name == "scales":
        # Their picture ends in a ruled edge at the canvas's side: they draw in under the tread instead.
        for row in range(TREAD, len(solid)):
            back = min(ROUND, int(((row - TREAD) * 5) ** 0.5) + row % 7 // 5)
            solid[row, :back] = solid[row, solid.shape[1] - back:] = False
            there = np.flatnonzero(solid[row])
            if len(there):
                rgb[row, [there[0], there[-1]]] = 0
    return dressed(rgb, solid, name == "pod")


def stem():
    """The bowed stem pulled straight and laid along a row: its root to the left, its lit side up."""
    x0, x1, y0, y1 = STEM
    px = keyed("bloom_stands")[y0:y1, x0:x1]
    solid = biggest(px[..., 3] > 0)
    out = np.zeros((STEM_WIDE, len(px), 4), np.uint8)
    for i, row in enumerate(range(len(px) - 1, -1, -1)):
        there = np.flatnonzero(solid[row])
        at = np.linspace(there[0], there[-1], STEM_WIDE).round().astype(int)
        out[:, i, :3] = onto(px[row, at, :3] * np.linspace(0.9, 0.5, STEM_WIDE)[:, None], ramps(("night",))[:5])
    out[..., 3] = 255
    return out


def sheet():
    """Every cut in one picture, and where each lies: {name: {cells: [x, y, w, h]}}, with "stem" beside them."""
    made, at = [], {}
    y = 0
    for name in SHELVES:
        x = tall = 0
        for cells in LENGTHS:
            c = cut(name, cells)
            if x + c.shape[1] > 1024:
                x, y, tall = 0, y + tall + 2, 0
            made.append((x, y, c))
            at.setdefault(name, {})[str(cells)] = [x, y, c.shape[1], c.shape[0]]
            x, tall = x + c.shape[1] + 2, max(tall, len(c))
        y += tall + 2
    s = stem()
    made.append((0, y, s))
    at["stem"] = {"1": [0, y, s.shape[1], s.shape[0]]}
    out = np.zeros((y + len(s), 1024, 4), np.uint8)
    for x, top, c in made:
        out[top:top + len(c), x:x + c.shape[1]] = c
    return Image.fromarray(out), at


def main():
    picture, at = sheet()
    if "--sheet" in sys.argv:
        look = Image.new("RGBA", picture.size, (40, 26, 46, 255))
        look.alpha_composite(picture)
        look.save(sys.argv[sys.argv.index("--sheet") + 1])
        return
    picture.save(OUT / "bloom_shelves.png", optimize=True)
    (OUT / "bloom_shelves.json").write_text(json.dumps(at, indent=1) + "\n", encoding="utf8", newline="")
    base = Image.open(ROOT / "art" / "pixellab" / "scenery" / "bloom_stands" / "base.png").convert("RGB")
    base.crop((0, 0, base.width, STAND_ROWS)).save(STANDS, optimize=True)
    print(picture.size)


if __name__ == "__main__":
    main()
