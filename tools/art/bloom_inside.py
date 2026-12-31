#!/usr/bin/env python3
"""The inside of the Everbloom, behind every room of the Evercrown (bible 12.276): great stamens, an
arch of vessels and a poppy's seed head over a drift of fallen petals, and nearer, vessels that hang and one that
rises. Each is a PixelLab picture (`scene_paint.py` asks for them) at the canvas's own grain;
`tilegen.py` lays them on the palette as the zone's ridge and mid layers.

Usage: python3 tools/art/bloom_inside.py --sheet OUT.png   to look at them
"""
import sys

import numpy as np
from PIL import Image

from bloom_stalk import SCENERY, keyed
from great_bud import is_light, onto, ramps

WIDE, TALL = 1280, 960
# (picture, the column and row its corner is laid at, its value), far to near. A picture runs on over the east end.
RIDGE = (("bloom_stamens", (10, 150), 0.95), ("bloom_seedhead", (820, 170), 0.95), ("bloom_arch", (440, 20), 0.8))
BED_AT, BED_VALUE = 576, 0.72
BEDS = ("bloom_bed", "bloom_bed_b")
LAP = 48                            # each bed laps this far over the next, and they meet along the quietest line there
MID = (("bloom_hanging", (90, 0), 0.62), ("bloom_rising", (770, 290), 0.7))
LIGHTEST = {"ridge": 110, "mid": 84}        # no channel of the flesh reaches this
GLASS = slice(1, 3)                 # the far glass burns in sky-1 and sky-2, far under the veins' own
FAR_A = 236                         # a touch see-through, as every zone's far plane is (tilegen.RIDGE_A)
NEAR = (190, 26, 300)               # the drift's nearest plane is opaque: from this row on, where the value falls to this, and all of it from here


def painted(px, value, lightest):
    """A keyed picture on the master palette: flesh on the night and the crystal, glass on the sky."""
    solid = px[..., 3] > 0
    tones, back = np.unique(px[solid][:, :3], axis=0, return_inverse=True)
    shades = ramps(("night", "crystal"))
    held = onto(tones.astype(float) * value, shades[shades.max(1) < lightest])
    lit = is_light(tones.astype(float))
    if lit.any():
        level = tones[lit].mean(1)
        held[lit] = ramps(("sky",))[GLASS][(level > np.quantile(level, 0.4)).astype(int)]
    out = np.zeros_like(px)
    out[solid, :3] = held[back.reshape(-1)]
    out[solid, 3] = 255
    return out


def whole(name):
    """A near picture, its tips made good: PixelLab let the lowest of them fade into the key, so where its
    blockout has flesh and the picture only a stain, it is solid shadow."""
    import scene_paint
    px = keyed(name)
    raw = np.array(Image.open(SCENERY / name / "base.png").convert("RGB")).astype(int)
    shape = np.array(scene_paint.SPECS[name][0]())[..., 1] < 128
    stained = (raw[..., 1] < 235) & (raw[..., 1] < raw[..., 0] + 90)
    px[shape & stained & (px[..., 3] == 0)] = (30, 18, 34, 255)
    return px


def _lay(out, px, at):
    x, y = at
    tall = min(len(px), TALL - y)
    cols = (np.arange(px.shape[1]) + x) % WIDE
    on = px[:tall, :, 3] > 0
    there = out[y:y + tall][:, cols]
    there[on] = px[:tall][on]
    out[np.arange(y, y + tall)[:, None], cols[None]] = there


def _quiet(a, b):
    """For each row of two overlapping strips, the column to pass from `a` to `b` at: a line that wanders
    at most a pixel a row, where the two differ least."""
    cost = np.abs(a.astype(int) - b.astype(int)).sum(-1).astype(float)
    best = cost.copy()
    for y in range(1, len(cost)):
        above = np.pad(best[y - 1], 1, constant_values=np.inf)
        best[y] += np.minimum(np.minimum(above[:-2], above[1:-1]), above[2:])
    at = [int(best[-1].argmin())]
    for y in range(len(cost) - 2, -1, -1):
        lo = max(0, at[-1] - 1)
        at.append(lo + int(best[y, lo:at[-1] + 2].argmin()))
    return at[::-1]


def bed():
    """The drift of petals, the whole way round: two pictures in turn."""
    pics = [painted(keyed(n), BED_VALUE, LIGHTEST["ridge"]) for n in BEDS]
    step = WIDE // len(pics)
    out = np.concatenate([p[:, :step] for p in pics], 1)
    for i, pic in enumerate(pics):
        over = pics[i - 1][:, step:step + LAP]          # the one before runs on over this one's west end
        for y, x in enumerate(_quiet(over, pic[:, :LAP])):
            out[y, i * step:i * step + x] = over[y, :x]
    return out


def ridge():
    out = np.zeros((TALL, WIDE, 4), np.uint8)
    for name, at, value in RIDGE:
        _lay(out, painted(keyed(name), value, LIGHTEST["ridge"]), at)
    drift = bed()
    _lay(out, drift, (0, BED_AT))
    out[out[..., 3] > 0, 3] = FAR_A
    value = np.where(drift[..., 3] > 0, drift[..., :3].mean(-1), 255.0)
    patch = sum(np.roll(np.roll(value, dy, 0), dx, 1) for dy in range(-4, 5) for dx in range(-4, 5)) / 81
    dark = patch < NEAR[1]
    dark[:NEAR[0]] = False
    dark[NEAR[2]:] = True
    out[BED_AT:][np.maximum.accumulate(dark, 0), 3] = 255
    return Image.fromarray(out)


def mid():
    out = np.zeros((TALL, WIDE, 4), np.uint8)
    for name, at, value in MID:
        _lay(out, painted(whole(name), value, LIGHTEST["mid"]), at)
    return Image.fromarray(out)


if __name__ == "__main__":
    if "--sheet" not in sys.argv:
        sys.exit(__doc__)
    sheet = Image.new("RGBA", (WIDE * 2, TALL), (58, 32, 62, 255))
    for i, layer in enumerate((ridge(), mid())):
        sheet.alpha_composite(layer, (WIDE * i, 0))
    sheet.save(sys.argv[sys.argv.index("--sheet") + 1])
