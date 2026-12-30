#!/usr/bin/env python3
"""The Haar's drowned wood, whole (bible 12.272): the chapel's stretch as PixelLab painted it, and past
it one ground and one bank of reeds, with a fallen oak, a twisted oak, graves and far trees cut out
of the other pictures. `tilegen.py` lays it on the palette as the Haar's ridge layer.

`scene_paint.py` asks for the pictures. Two are from blockouts it no longer holds: `marsh_wood_b`,
whose reeds end the bank, and `marsh_oak`, the twisted oak.

Usage: python3 tools/art/marsh_wood.py --sheet OUT.png   to look at it
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

SCENERY = Path(__file__).resolve().parents[2] / "art" / "pixellab" / "scenery"
WIDE, TALL = 1280, 512
FAR, MIDDLE, LOW = (135, 154, 165), (102, 116, 124), (82, 91, 100)   # the chapel stretch's own grounds
EDGES = ((303, 303), (346, 336), (380, 378))   # the row each ground starts at: at the chapel's east end, and back at its west one
CLOUD = (184, 194)      # over this green and blue it is a cloud bank nobody asked for: open sky
MUD = (410, 41)         # the reed bank starts under this row, where the value first falls to this
REEDS = ((34, 37, 49), (44, 44, 58), (32, 34, 45))   # what grows out of it is one of these, in an ink outline
HUT = ((150, 330, 214, 374), (262, 330, 280, 374), (292, 330, 330, 374))   # and none of it is in the hut's own shade
INK = 16                # the outline's value, at most
REEDS_FROM = 330        # no reed reaches over this row
HALF_TREE = 495         # the chapel's stretch ends in half a far tree, from this column on
GRASS = 5               # how ragged a ground's edge is, px
# What is cut out: its picture, its box there, a point on it, the value it lies under (or over, for the
# pale far trees), and the column and row its box's corner is laid at. Far to near.
CUTS = (
    ("marsh_fallen", (326, 0, 430, 286), (384, 150), None, (560, 22)),
    ("marsh_graves", (346, 90, 414, 264), (390, 200), None, (770, 8)),
    ("marsh_fallen", (92, 0, 194, 164), (143, 100), None, (862, 126)),
    ("marsh_graves", (436, 60, 500, 306), (474, 200), None, (1176, 4)),
    ("marsh_oak", (176, 82, 496, 410), (350, 300), 112, (884, -4)),
    ("marsh_fallen", (84, 160, 452, 374), (300, 340), 100, (530, 14)),
    ("marsh_graves", (270, 262, 366, 396), (320, 330), 126, (1092, -6)),
    ("marsh_graves", (366, 262, 424, 376), (395, 330), 126, (1212, 6)),
)


def _open(name):
    px = np.array(Image.open(SCENERY / name / "base.png").convert("RGBA"))
    r, g, b = (px[..., i].astype(int) for i in range(3))
    px[(np.minimum(r, b) - g > 40) | ((g > CLOUD[0]) & (b > CLOUD[1]))] = 0
    return px


def _value(px):
    return np.where(px[..., 3] > 0, px[..., :3].mean(-1), 255.0)


def _wider(on):
    wide = np.pad(on, 1)
    wide = wide[1:-1] | wide[:-2] | wide[2:]
    return wide[:, 1:-1] | wide[:, :-2] | wide[:, 2:]


def _grown(seed, room):
    """All of `room` that joins `seed`, corner to corner."""
    seed = seed & room
    while True:
        more = seed.copy()
        for _ in range(12):
            wide = np.pad(more, 1)
            wide = wide[1:-1, 1:-1] | wide[:-2, 1:-1] | wide[2:, 1:-1]
            wide = np.pad(wide, 1)
            more = (wide[1:-1, 1:-1] | wide[1:-1, :-2] | wide[1:-1, 2:]) & room
        if (more == seed).all():
            return seed
        seed = more


def cut(name, box, point, under):
    """One thing out of a picture, whole: what joins `point`, and everything it closes in."""
    x0, y0, x1, y1 = box
    px = _open(name)[y0:y1, x0:x1]
    on = px[..., 3] > 0 if under is None else _value(px) < under
    seed = np.zeros(on.shape, bool)
    seed[point[1] - y0 - 6:point[1] - y0 + 7, point[0] - x0 - 6:point[0] - x0 + 7] = True
    on = _grown(seed, on)
    rim = np.ones(on.shape, bool)
    rim[1:-1, 1:-1] = False
    out = px.copy()
    out[_grown(rim, ~on) | (px[..., 3] == 0)] = 0
    return out


def _bank(px):
    """The mud of a stretch and the reeds that grow out of it."""
    value = _value(px)
    mud = value < MUD[1]
    mud[:MUD[0]] = False
    mud = np.maximum.accumulate(mud, 0) & (px[..., 3] > 0)
    # The hut's boards are inked like the reeds before it, so the reeds are followed by their own
    # paint, across an ink line at most, and take their outline last.
    ink = (value < INK) & (px[..., 3] > 0)
    leaf = np.zeros(mud.shape, bool)
    for tone in REEDS:
        leaf |= np.abs(px[..., :3].astype(int) - tone).max(-1) <= 5
    for x0, y0, x1, y1 in HUT:
        ink[y0:y1, x0:x1] = leaf[y0:y1, x0:x1] = False
    ink[:REEDS_FROM] = leaf[:REEDS_FROM] = False
    grown = mud
    for _ in range(3):
        grown = _grown(grown | (_wider(grown) & ink), leaf | grown | (_wider(grown) & ink))
        grown = _grown(_wider(grown) & leaf | grown, leaf | grown)
    return mud, grown | (_wider(grown) & ink)


def bank():
    """The whole width's reed bank: (the paint, where the mud is, where the mud and the reeds are)."""
    west = _open("marsh_chapel")
    # Its own mirror image follows it, so they meet; then a stretch of the other bank, back to its start.
    pics = (west, west[:, ::-1], _open("marsh_wood_b")[:, :WIDE - 1024])
    first = _bank(west)
    parts = [first, [m[:, ::-1] for m in first], _bank(pics[2])]
    return np.concatenate(pics, 1), np.concatenate([m for m, _ in parts], 1), np.concatenate([g for _, g in parts], 1)


def whole():
    """The wood on an open sky, 1280 by 512, its two ends matched."""
    from crag import noise
    out = np.zeros((TALL, WIDE, 4), np.uint8)
    y = np.arange(TALL)[:, None]
    x = np.arange(WIDE)
    along = np.clip((x - 512) / (WIDE - 512), 0, 1)
    calm = np.sin(np.pi * along)          # the swells die out at either end
    for i, (tone, (a, b)) in enumerate(zip((FAR, MIDDLE, LOW), EDGES)):
        edge = a + (b - a) * along + calm * (9 * np.sin(along * 9 + i * 2) + 5 * np.sin(along * 23 + i))
        ragged = GRASS * (noise(WIDE, 1, 5, 4, 60 + i)[0] - 0.5) * min(1, i)
        out[y[:, 0][:, None] >= (edge + ragged)[None]] = tone + (255,)
    for name, box, point, under, (dx, dy) in CUTS:
        thing = cut(name, box, point, under)
        top = box[1] + dy
        if under is None:
            # A far tree stands on the far ground, wherever that lies.
            foot = np.flatnonzero((thing[..., 3] > 0).any(1))[-1]
            top = int(EDGES[0][0]) + 4 - foot
        there = out[top:top + len(thing), dx:dx + thing.shape[1]]
        on = thing[..., 3] > 0
        there[on] = thing[on]
    first = _open("marsh_chapel")
    # The picture's edge cuts a far tree in half: it goes.
    first[:EDGES[0][0], HALF_TREE:] = 0
    out[:, :512] = first
    paint, _, grown = bank()
    out[:, 512:][grown[:, 512:]] = paint[:, 512:][grown[:, 512:]]
    return out


if __name__ == "__main__":
    if "--sheet" not in sys.argv:
        sys.exit(__doc__)
    sheet = Image.new("RGBA", (WIDE * 3 // 2, TALL), (214, 226, 232, 255))
    art = Image.fromarray(whole())
    sheet.alpha_composite(art)
    sheet.alpha_composite(art.crop((0, 0, WIDE // 2, TALL)), (WIDE, 0))
    sheet.save(sys.argv[sys.argv.index("--sheet") + 1])
