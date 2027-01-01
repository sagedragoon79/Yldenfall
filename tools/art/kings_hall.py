#!/usr/bin/env python3
"""Vorrhallow's hall of the dwarf kings (bible 12.269 and 12.296): four pillars and a fallen lintel, two colossal
kings before them, the drowned city at their feet and what fell, and two broken pillars near at hand with stillglass
through them. Each is a PixelLab picture (`scene_paint.py` asks for them) at the canvas's own grain, and each plane
holds its own few tones; `tilegen.py` lays them in as the zone's ridge and mid layers.

Usage: python3 tools/art/kings_hall.py --sheet OUT.png   to look at them
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from bloom_inside import _lay, _quiet

SCENERY = Path(__file__).resolve().parents[2] / "art" / "pixellab" / "scenery"
WIDE, TALL = 1280, 960
WEIGH = np.array((0.299, 0.587, 0.114))
# A plane's tones, light last, and the painted value each starts at. The farther a plane, the narrower its range:
# no line on a king is darker than the city's walls, and none on the city is as dark as what lies before it.
PILLAR = ((0, "sky-1"), (84, "night-2"), (112, "sky-2"))
KING = ((0, "sky-1"), (84, "night-2"), (122, "sky-2"), (182, "slate-2"))
CITY = ((0, "sky-0"), (40, "night-1"), (70, "sky-1"))
FALLEN = ((0, "night-0"), (30, "sky-0"), (74, "night-1"), (104, "sky-1"))
STONE = ((0, "sky-0"), (62, "night-1"), (88, "sky-1"))
GLASS = ((0, "crystal-0"), (34, "crystal-1"), (62, "crystal-2"), (92, "crystal-3"), (130, "crystal-4"))
# (picture, its box there, turned over if its west is past its east, its tones, the column and row the box's corner is laid at), far to near. A picture runs on over the east end.
HALL = (("king_pillars", (336, 0, 180, 424), PILLAR, (37, 238)), ("king_pillars", (160, 0, 0, 424), PILLAR, (1119, 262)),
        ("king_lintel", (4, 4, 476, 108), PILLAR, (1194, 180)), ("king_pillars", (0, 0, 160, 424), PILLAR, (480, 152)),
        ("king_pillars", (180, 0, 336, 424), PILLAR, (758, 256)), ("king_whole", (0, 0, 384, 480), KING, (148, 246)),
        ("king_broken", (30, 0, 320, 336), KING, (866, 400)))
BROKEN = ((8, 452), (22, 446), (27, 433), (43, 428), (47, 417), (60, 413), (66, 399), (86, 392))   # the lintel's far end, which the picture cut level: at each row, the column it breaks at
CITY_AT = (("kings_city", 90), ("kings_city_b", 730))    # each laps 48 columns over the next
CITY_TOP, LAP = 560, 48
NEAR = (160, 52, 318)     # the near plane is what joins the picture's foot, this dark, under the first row; from the last it is whole
PANES = ((609, 614, 624, 647), (724, 721, 735, 743), (472, 746, 483, 768))    # the city's windows with a shard of stillglass grown up in them: boxes on the canvas
FAR_A = 236               # a touch see-through, as every zone's far plane is (tilegen.RIDGE_A)
# Each near pillar: its box in the picture, where its top left corner is laid on the canvas, and the rows of its shaft, from one
# joint to another, that repeat under the picture's foot without their glass, and the columns the stone stands in.
NEAR_AT = (((0, 0, 292, 448), (106, 382), (234, 367), (120, 284)), ((296, 0, 576, 440), (952, 382), (226, 384), (4, 134)))
NEAR_TIP = (490, 200, 540, 268)    # the key stained this shard's tip: it is glass, whatever it was painted
NEAR_ROOT = (432, 440, 1.5)        # the lowest shard ran on under the picture's foot: it narrows to its root at this column and row, on this slant
NEAR_PICTURE = "near_pillars"


def _tone(name):
    from tilegen import c
    return c(name)[:3]


def _open(name, green=False):
    """A picture off its key: (its paint, where it is solid)."""
    px = np.array(Image.open(SCENERY / name / "base.png").convert("RGB")).astype(int)
    r, g, b = (px[..., i] for i in range(3))
    return px, ((g - np.maximum(r, b)) if green else (np.minimum(r, b) - g)) <= 40


def _whole(solid, least=400):
    """`solid` without the specks that the key left round a picture."""
    from marsh_wood import _grown
    left, out = solid.copy(), np.zeros_like(solid)
    while left.any():
        seed = np.zeros_like(solid)
        seed.flat[left.argmax()] = True
        part = _grown(seed, left)
        if part.sum() >= least:
            out |= part
        left &= ~part
    return out


def held(px, solid, tones):
    """A picture on its plane's own tones, by its painted value."""
    value = px @ WEIGH
    out = np.zeros(px.shape[:2] + (4,), np.uint8)
    for least, tone in tones:
        out[solid & (value >= least), :3] = _tone(tone)
    out[solid, 3] = 255
    return out


def city():
    """The whole way round the city, on two planes: the near one's pixels are marked by an alpha of 254."""
    from marsh_wood import _grown
    halves = []
    for name, _ in CITY_AT:
        px, solid = _open(name)
        solid = _whole(solid)
        value = np.where(solid, px @ WEIGH, 255.0)
        patch = sum(np.roll(np.roll(value, dy, 0), dx, 1) for dy in range(-4, 5) for dx in range(-4, 5)) / 81
        near = patch < NEAR[1]
        near[:NEAR[0]] = False
        near[NEAR[2]:] = True
        foot = np.zeros_like(near)
        foot[NEAR[2]:] = True
        near = np.maximum.accumulate(_grown(foot, near), 0) & solid
        art = held(px, solid, CITY)
        art[near] = held(px, solid, FALLEN)[near]
        art[near, 3] = 254          # marked, and made whole below
        halves.append(art)
    step = WIDE // 2
    out = np.concatenate([h[:, :step] for h in halves], 1)
    for i, half in enumerate(halves):
        over = halves[i - 1][:, step:step + LAP]
        for y, x in enumerate(_quiet(over, half[:, :LAP])):
            out[y, i * step:i * step + x] = over[y, :x]
    return np.roll(out, CITY_AT[0][1], 1)


def ridge():
    out = np.zeros((TALL, WIDE, 4), np.uint8)
    for name, (x0, y0, x1, y1), tones, at in HALL:
        px, solid = _open(name)
        if name == "king_lintel":
            solid &= np.arange(solid.shape[1]) < np.interp(np.arange(len(solid)), *zip(*BROKEN))[:, None]
        art = held(px, _whole(solid), tones)[y0:y1, min(x0, x1):max(x0, x1)]
        if x0 > x1:
            art = art[:, ::-1]
        _lay(out, art if name == "king_lintel" else _footed(art, CITY_TOP + 200 - at[1]), at)
    town = city()
    _lay(out, town, (0, CITY_TOP))
    near = np.zeros(out.shape[:2], bool)
    near[CITY_TOP:CITY_TOP + len(town)] = (town[..., 3] == 254)[:TALL - CITY_TOP]
    out[CITY_TOP + len(town) - 4:] = (*_tone("night-0"), 255)
    near[CITY_TOP + len(town) - 4:] = True
    for x0, y0, x1, y1 in PANES:
        y, x = np.mgrid[y0:y1, x0:x1]
        shard = (y - y0) > 2 + 3 * np.abs(x - (x0 + x1 - 1) / 2)
        out[y0:y1, x0:x1][shard, :3] = _tone("crystal-2")
    out[out[..., 3] > 0, 3] = FAR_A
    out[near, 3] = 255
    return Image.fromarray(out)


def _footed(art, foot):
    """A piece whose picture ends over the city's roofs, its last rows turned over under it down to row `foot`."""
    end = np.flatnonzero((art[..., 3] > 0).any(1))[-1] - 3
    if end + 1 >= foot:
        return art
    more = foot - end
    return np.concatenate([art[:end], art[end - more:end][::-1]])


def mid():
    """Nearer: two great broken pillars, stillglass grown through each."""
    px, solid = _open(NEAR_PICTURE, green=True)
    solid = _whole(solid)
    glass = solid & (px[..., 0] - px[..., 1] > 30)
    y, x = np.indices(solid.shape)
    gone = (x - NEAR_ROOT[0] > (NEAR_ROOT[1] - y) * NEAR_ROOT[2]) & (y > NEAR_ROOT[1] - 40)
    solid &= ~gone
    glass &= ~gone
    x0, y0, x1, y1 = NEAR_TIP
    tip = np.zeros_like(solid)
    tip[y0:y1, x0:x1] = solid[y0:y1, x0:x1] & ~glass[y0:y1, x0:x1]
    art = held(px, solid, STONE)
    art[glass] = held(px, glass, GLASS)[glass]
    art[tip, :3] = _tone("crystal-3")
    glass |= tip
    out = np.zeros((TALL, WIDE, 4), np.uint8)
    for (x0, y0, x1, y1), at, (top, foot), (west, east) in NEAR_AT:
        part = art[y0:y1, x0:x1]
        shaft = part[top:foot].copy()
        lost = glass[y0 + top:y0 + foot, x0:x1]
        shaft[lost, :3] = _tone("sky-0")
        shaft[:, :west] = shaft[:, east:] = 0
        more = TALL - at[1] - len(part)
        _lay(out, np.concatenate([part, np.tile(shaft, (more // len(shaft) + 1, 1, 1))[:more]]), at)
    return Image.fromarray(out)


if __name__ == "__main__":
    if "--sheet" not in sys.argv:
        sys.exit(__doc__)
    sheet = Image.new("RGBA", (WIDE * 2, TALL), (70, 84, 106, 255))
    for i, layer in enumerate((ridge(), mid())):
        sheet.alpha_composite(layer, (WIDE * i, 0))
    sheet.save(sys.argv[sys.argv.index("--sheet") + 1])
