#!/usr/bin/env python3
"""Packs the Everbloom's heart (`EvilHeart`) and the Tree's root that holds it (`TreeRoot`), design bible 12.302.

The heart is the core torn loose, so its lids and its ball are the core's own (`core_eye.py`), and only
what was torn is made here, from the same approved pictures. Two canvas pixels to a world pixel, on the
master palette, into assets/bosses/everbloom_heart/:

  body.png   the frill and the claws, 8 frames with the vessels torn off to points, then 8 with them drawn in
  light.png  the light left in the torn vessels, in the core's RINGS pictures
  grip.png   the roots wound over it, GROWN pictures of them from the floor to their tips
  root.png   the root that lashes up for it, one tall picture that slides out of the floor

The roots are PixelLab's bark (art/pixellab/bosses/everbloom_heart/, from `heart_paint.py`) over the
blockouts drawn here, so where each root runs, and how it grows, is known from its curve.

Usage: python3 tools/art/heart_eye.py [--sheet OUT.png]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

import core_eye
from core_eye import BALL, EYE, SIZE, strip
from core_review import keyed
from great_bud import onto, ramps

HOME = Path(__file__).resolve().parents[2]
OUT = HOME / "assets" / "bosses" / "everbloom_heart"
PAINTED = HOME / "art" / "pixellab" / "bosses" / "everbloom_heart"
# The painter takes at most 256 px a side: the grip is cut to this box, and the tall root is painted as its two
# halves side by side, which lap over each other.
GRIP_BOX = (32, 0, 288, 240)
HALF = 252
HALVES_AT = (16, 144)
BARK_VALUE = 0.8                 # the bark against its paint: the room is dark
FRILL_ROUND = (94, 88)           # the oval the frill lies in: nothing inside it is torn
TORN = ((156, 110), (112, 97))   # how far the torn vessels reach, loose and drawn in, across and down
CLAWS = 172                      # the claws hang under this row, and are whole
FLOOR = 177                      # the floor's row, when a root holds it (EvilHeart.HELD_LIFT)
HELD_MID = (160, 121)            # the heart's own middle in the pictures while it is held
CLEAR = 104                      # held, nothing stands farther from it than this: the burst's edge is at 107 to 112
GROWN = 6
ROOT = (96, 480)                 # the lashing root's picture
LIGHT = (-0.55, -0.83)           # where the light falls from


def grid(w, h):
    y, x = np.mgrid[:h, :w]
    return x + 0.5, y + 0.5


def inner(solid):
    """How deep each pixel lies in the shape, in pixels, up to 16."""
    deep, now = np.zeros(solid.shape, int), solid.copy()
    for _ in range(16):
        deep += now
        pad = np.pad(now, 1, mode="edge")
        now = now & pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:]
    return deep


def widest(deep, by=9):
    """The depth of the thickest place near each pixel."""
    pad = np.pad(deep, by)
    out = np.zeros_like(deep)
    h, w = deep.shape
    for dy in range(-by, by + 1):
        for dx in range(-by, by + 1):
            out = np.maximum(out, pad[by + dy:by + dy + h, by + dx:by + dx + w])
    return out


def kept(solid, reach):
    """What is left of the vessels: each is drawn out to a point, no two at the same distance."""
    x, y = grid(*SIZE)
    dx, dy = x - EYE[0], y - EYE[1]
    turn = np.arctan2(dy, dx)
    out_at = np.hypot(dx / FRILL_ROUND[0], dy / FRILL_ROUND[1])
    far = np.hypot(dx / reach[0], dy / reach[1]) / (0.9 + 0.1 * np.sin(turn * 5 + 1.3) * np.sin(turn * 3))
    start = np.hypot(dx, dy) / np.maximum(out_at, 1e-6)          # the frill's edge on this line
    end = np.hypot(dx, dy) / np.maximum(far, 1e-6)
    t = np.clip((np.hypot(dx, dy) - start) / np.maximum(end - start, 1), 0, 2)
    deep = inner(np.pad(solid, 16, mode="edge"))[16:-16, 16:-16]
    share = deep / np.maximum(widest(deep), 1)
    return solid & ((out_at <= 1) | (y > CLAWS) & (abs(dx) < 70) | (share > t ** 1.6) & (t < 1))


def biggest(solid, seed):
    """Only what still hangs on the frill."""
    now = solid & seed
    while True:
        pad = np.pad(now, 1)
        more = solid & (now | pad[:-2, 1:-1] | pad[2:, 1:-1] | pad[1:-1, :-2] | pad[1:-1, 2:])
        if (more == now).all():
            return now
        now = more


def outlined(out, was):
    """What was cut off `was` leaves the outline every other edge has."""
    left = out[..., 3] > 0
    gone = np.pad((was[..., 3] > 0) & ~left, 1)
    edge = left & (gone[:-2, 1:-1] | gone[2:, 1:-1] | gone[1:-1, :-2] | gone[1:-1, 2:])
    out[edge, :3] = ramps(("night",))[0]
    return out


def within(px):
    """Held, it all stands inside the ring of its burst."""
    x, y = grid(*SIZE)
    far = np.hypot(x - HELD_MID[0], y - HELD_MID[1]) > CLEAR
    return outlined(np.where((far & (y < FLOOR))[..., None], 0, px).astype(np.uint8), px)


def torn(px, reach):
    solid = px[..., 3] > 0
    x, y = grid(*SIZE)
    frill = np.hypot((x - EYE[0]) / FRILL_ROUND[0], (y - EYE[1]) / FRILL_ROUND[1]) <= 1
    left = biggest(kept(solid, reach), frill)
    out = px.copy()
    out[~left] = 0
    return outlined(out, px)


def bodies():
    frames = core_eye.body()
    return [torn(f, TORN[0]) for f in frames] + [within(torn(f, TORN[1])) for f in frames]


def light(bodies_):
    return [np.where(b[..., 3:] > 0, f, 0).astype(np.uint8) for b in bodies_ for f in core_eye.light()]


# --- the Tree's roots ---------------------------------------------------------------------------

def curve(points, n=400):
    """A smooth line through `points` (Catmull-Rom), at even steps: x, y."""
    p = np.array([points[0], *points, points[-1]], float)
    out = []
    for i in range(1, len(p) - 2):
        t = np.linspace(0, 1, 80, endpoint=False)[:, None]
        a, b, c, d = p[i - 1:i + 3]
        out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    line = np.concatenate(out + [p[-1:]])
    run = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(line, axis=0).T))])
    at = np.linspace(0, run[-1], n)
    return np.stack([np.interp(at, run, line[:, 0]), np.interp(at, run, line[:, 1])], 1), run[-1]


def root(canvas, points, wide, tip, seed, upto=1.0):
    """Paints one root along `points`, `wide` across at its foot and `tip` at its end, grown to `upto`."""
    h, w = canvas.shape[:2]
    line, long = curve(points)
    line = line[:max(2, round(len(line) * upto))]
    x, y = grid(w, h)
    far = (x[..., None] - line[:, 0]) ** 2 + (y[..., None] - line[:, 1]) ** 2
    near = far.argmin(-1)
    s = near / 400.0
    way = np.gradient(line, axis=0)
    way /= np.maximum(np.hypot(way[:, 0], way[:, 1]), 1e-6)[:, None]
    nx, ny = -way[near, 1], way[near, 0]
    side = (x - line[near, 0]) * nx + (y - line[near, 1]) * ny
    rng = np.random.default_rng(seed)
    a, b, c = rng.uniform(0, 6.28, 3)
    along = s * long
    knots = 1 + 0.10 * np.sin(along / 11 + a) + 0.07 * np.sin(along / 5.3 + b)
    half = (wide + (tip - wide) * s ** 0.9) / 2 * knots
    half = half * np.clip((upto - s) * long / 14, 0, 1) ** 0.6     # it always ends in a point
    r = np.sqrt(far.min(-1))
    on = r <= half
    v = np.clip(side / np.maximum(half, 1e-6), -1, 1)
    # Round, lit from the upper left; then the grain: ridges that wander along it, and cracks between them.
    lit = (nx * LIGHT[0] + ny * LIGHT[1]) * v * 0.75 + np.sqrt(1 - v ** 2) * 0.5
    ridge = np.sin(v * 5.2 + 1.1 * np.sin(along / 17 + c) + along / 38)
    level = 1.7 + 1.9 * lit + 0.9 * ridge
    level[ridge < -0.86] -= 1.2
    tones = ramps(("bark",))
    step = np.clip(np.floor(level), 1, 5).astype(int)
    px = np.zeros_like(canvas)
    px[on, :3] = tones[step[on]]
    px[on, 3] = 255
    pad = np.pad(on, 1)
    edge = on & ~(pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:])
    px[edge, :3] = ramps(("night",))[0]
    canvas[on] = px[on]


# Each root that winds over it: where it comes out of the floor and where it goes, its width at the foot and
# the tip, and the share of the growth it starts after. None of them crosses the crystal.
GRIP = (
    (((54, 206), (58, 156), (70, 100), (104, 54), (160, 40), (212, 58)), 30, 9, 0.0),
    (((270, 206), (264, 162), (262, 122), (240, 88), (212, 72)), 26, 8, 0.1),
    (((84, 206), (108, 178), (150, 167), (196, 172), (230, 158)), 17, 5, 0.25),
    (((70, 100), (54, 80), (58, 52), (50, 30)), 11, 4, 0.45),
    (((262, 122), (278, 98), (274, 70)), 11, 4, 0.5),
)

# How far each of them is moved in from where it was painted: the burst's shell (EvilHeart.BURST_RADIUS)
# stands round all of it, and its edge has to be seen.
PULL = (20, -18, 0, 20, -18)


def grip_blockout():
    """All of the grip, full grown, for `heart_paint.py` to paint over."""
    canvas = np.zeros((SIZE[1], SIZE[0], 4), np.uint8)
    for n in (3, 4, 2, 1, 0):
        points, wide, tip, _ = GRIP[n]
        root(canvas, points, wide, tip, 40 + n)
    return Image.fromarray(canvas)


LASH = (
    (((40, ROOT[1] + 20), (30, 380), (58, 270), (36, 150), (54, 40), (50, 4)), 13, 4, 7),
    (((50, ROOT[1] + 20), (62, 360), (40, 240), (58, 120), (46, 2)), 34, 8, 5),
    (((58, 120), (72, 100), (70, 80)), 10, 3, 9),
    (((40, 240), (24, 214), (28, 190)), 11, 3, 11),
)


def lash_blockout():
    canvas = np.zeros((ROOT[1], ROOT[0], 4), np.uint8)
    for points, wide, tip, seed in LASH:
        root(canvas, points, wide, tip, seed)
    return Image.fromarray(canvas)


def bark(px):
    """A painted root off its key and on the master palette's two browns."""
    out = np.array(keyed(px))
    on = out[..., 3] > 127
    out[~on] = 0
    out[on, 3] = 255
    out[on, :3] = onto(out[on][:, :3] * BARK_VALUE, np.concatenate([ramps(("bark",))[:6], ramps(("umber",))[:3]]))
    return out


def grip():
    """The painted roots, GROWN pictures of them: each pixel shows once its root has grown as far as it."""
    full = np.zeros((SIZE[1], SIZE[0], 4), np.uint8)
    x0, y0, x1, y1 = GRIP_BOX
    full[y0:y1, x0:x1] = bark(Image.open(PAINTED / "grip" / "1" / "00.png"))
    x, y = grid(*SIZE)
    near, when, whose = np.full(x.shape, np.inf), np.zeros(x.shape), np.zeros(x.shape, int)
    for n, (points, wide, tip, after) in enumerate(GRIP):
        line, long = curve(points)
        far = np.hypot(x[..., None] - line[:, 0], y[..., None] - line[:, 1])
        at = far.argmin(-1)
        r = far.min(-1) / (wide + (tip - wide) * at / 400.0)
        # The middle of a root is ahead of its sides, so it ends in a point all the way.
        s = np.minimum(at / 400.0 + np.minimum(far.min(-1), 12) * 0.9 / long, 1.0)
        mine = r < near
        near = np.where(mine, r, near)
        when = np.where(mine, after + s * (1 - after), when)
        whose = np.where(mine, n, whose)
    out = []
    for i in range(1, GROWN + 1):
        now = np.zeros_like(full)
        for n in (2, 4, 1, 3, 0):
            part = np.roll(np.where(((when <= i / GROWN) & (whose == n))[..., None], full, 0), PULL[n], 1)
            now = np.where(part[..., 3:] > 0, part, now)
        out.append(within(now.astype(np.uint8)))
    return out


def lash():
    """The two painted halves as one root. They meet on the row of their lap where they differ least."""
    px = bark(Image.open(PAINTED / "root" / "1" / "00.png"))
    top, low = (px[:, at:at + ROOT[0]] for at in HALVES_AT)
    lap = HALF * 2 - ROOT[1]
    apart = [np.abs(top[HALF - lap + i].astype(int) - low[i].astype(int)).sum() for i in range(2, lap - 2)]
    cut = 2 + int(np.argmin(apart))
    return Image.fromarray(np.concatenate([top[:HALF - lap + cut], low[cut:]]))


def build():
    b = bodies()
    return {"body": strip(b, 4), "light": strip(light((b[0], b[8])), 4), "grip": strip(grip(), 3), "root": lash()}


def main():
    parts = build()
    if "--sheet" in sys.argv:
        core = core_eye.build()
        look = Image.new("RGBA", (SIZE[0] * 3 + ROOT[0], SIZE[1] * 2), (44, 34, 62, 255))

        def cell(im, i, w, h):
            cols = im.width // w
            return im.crop((i % cols * w, i // cols * h, i % cols * w + w, i // cols * h + h))
        for i, (body, lid, grown) in enumerate(((0, 2, 0), (4, 1, 0), (2, 3, 0), (8, 2, 2), (9, 2, 4), (12, 1, 6))):
            at = (i % 3 * SIZE[0], i // 3 * SIZE[1])
            one = Image.new("RGBA", SIZE)
            one.alpha_composite(cell(core["ball"], 0, BALL, BALL), (EYE[0] - BALL // 2, EYE[1] - BALL // 2))
            px = np.array(one)
            px[~core_eye.oval()] = 0
            one = Image.fromarray(px)
            one.alpha_composite(cell(core["lids"], lid, *SIZE))
            one.alpha_composite(cell(parts["body"], body, *SIZE))
            if grown:
                one.alpha_composite(cell(parts["grip"], grown - 1, *SIZE))
                one.paste((20, 15, 25, 255), (0, FLOOR, SIZE[0], SIZE[1]))
            look.alpha_composite(one, at)
        look.alpha_composite(parts["root"], (SIZE[0] * 3, 0))
        look.resize((look.width * 2, look.height * 2), Image.NEAREST).save(sys.argv[sys.argv.index("--sheet") + 1])
        return
    OUT.mkdir(parents=True, exist_ok=True)
    for name, im in parts.items():
        im.save(OUT / f"{name}.png", optimize=True)
        print(name, im.size)


if __name__ == "__main__":
    main()
