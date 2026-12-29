#!/usr/bin/env python3
"""The inside of the Heartwood, as one large drawing (design bible 12.259).

The Heartwood's walls were one 32 px tile of short strands, set out like brickwork over masses
thirty tiles wide. This is the drawing `StoneWall` lays over them, in the layout of
`wallgen.py`: a seamless `WALL_W` by `WALL_H` world px of grown-together roots with the light
on them, the same roots calm under it, and a strip of three hollows for the game to set where
the whole of one fits.

The Boughs show a tree's bark, in plates (`barkgen.py`). This is the wood under it: roots that
have grown into one another. Each tapers to both its ends, and the great ones pass over the
small. They all lie along one grain, which wanders across the wall and parts round a few burls.

Usage: python3 tools/art/heartgen.py [--sheet OUT.png]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import tilegen as tg  # noqa: E402
import barkgen  # noqa: E402
from barkgen import H, W, lattice, middles, sample, wrap  # noqa: E402
from wallgen import ARCH_H, ARCH_W, D  # noqa: E402

SEED = 836
# The roots by size, smallest first, as the great ones lie on top: (half width from, to,
# half length from, to, how many).
SIZES = ((9, 13, 60, 100, 330), (16, 23, 130, 190, 85), (28, 37, 200, 260, 26), (46, 58, 260, 310, 9))
STEP = 12             # px between two points of a root's middle line
BURLS = ((210, 190, 46), (770, 560, 58), (1080, 250, 38))    # x, y and half width
# A step under the edge tiles' wood, so the line you walk on stays the brightest.
TONES = ("bark-0", "bark-0", "bark-1", "bark-2", "bark-3")
VOID, CREASE, SHADE, BODY, LIT = range(5)


def grain(rng):
    """The way the wood runs at each px, as an angle: mostly upright, leaning in long swings
    and short ones, so no root's side is a ruled line, and parting round the burls."""
    y, x = np.mgrid[0:H, 0:W].astype(float)
    ang = np.pi / 2 + (sample(lattice(rng, 256, 320), y, x, 256, 320) - 0.5) * 2.6 \
        + (sample(lattice(rng, 96, 128), y, x, 96, 128) - 0.5) * 0.9 \
        + (sample(lattice(rng, 48, 64), y, x, 48, 64) - 0.5) * 1.3
    for bx, by, r in BURLS:
        dx, dy = wrap(x - bx, W), wrap(y - by, H)
        near = np.clip(1.9 - np.hypot(dx, dy / 1.3) / (r * 1.25), 0, 1)
        round_ = np.arctan2(dy, dx) + np.pi / 2
        # The nearer of the two ways round it.
        turn = (round_ - ang + np.pi / 2) % np.pi - np.pi / 2
        ang = ang + turn * near
    return ang


def line(ang, x, y, half):
    """A root's middle line through (x, y), `half` px to each side, not wrapped."""
    sides = []
    for way in (1, -1):
        px, py, last, out = x, y, None, []
        for _ in range(int(half / STEP)):
            a = ang[int(py) % H, int(px) % W]
            dx, dy = np.cos(a) * way, np.sin(a) * way
            if last is not None and dx * last[0] + dy * last[1] < 0:
                dx, dy = -dx, -dy
            last = (dx, dy)
            px, py = px + dx * STEP, py + dy * STEP
            out.append((px, py))
        sides.append(out)
    return np.array(sides[1][::-1] + [(x, y)] + sides[0])


def places(rng, count, apart):
    """`count` spots spread over the sheet: each the farthest of a few throws from the rest."""
    out = []
    for _ in range(count):
        throws = [(rng.random() * W, rng.random() * H) for _ in range(12)]
        out.append(max(throws, key=lambda p: min([np.hypot(wrap(p[0] - a, W), wrap(p[1] - b, H)) for a, b in out] or [apart])))
    return out


class Wall:
    """The sheet as it is painted, root over root."""

    def __init__(self, rng):
        y, x = np.mgrid[0:H, 0:W].astype(float)
        self.rng = rng
        self.top = np.full((H, W), CREASE)
        self.calm = np.full((H, W), CREASE)
        self.own = np.full((H, W), -1)
        self.count = 0
        self.much = sample(lattice(rng, 96, 80), y, x, 96, 80)
        self.fine = sample(lattice(rng, 8, 8), y, x, 8, 8)
        self.long = sample(lattice(rng, 64, 64), y, x, 64, 64)

    def box(self, x0, y0, x1, y1):
        """The px of a box that may run over the sheet's ends, and their unwrapped places."""
        xs, ys = np.arange(int(x0), int(x1)), np.arange(int(y0), int(y1))
        return np.ix_(ys % H, xs % W), xs[None, :].astype(float), ys[:, None].astype(float)

    def put(self, at, on, top, calm):
        self.top[at] = np.where(on, top, self.top[at])
        self.calm[at] = np.where(on, calm, self.calm[at])

    def root(self, pts, half):
        pad = half + 12
        at, x, y = self.box(pts[:, 0].min() - pad, pts[:, 1].min() - pad, pts[:, 0].max() + pad, pts[:, 1].max() + pad)
        near = np.full((y.size, x.size), 1e9)
        side, way, nx, ny = (np.zeros_like(near) for _ in range(4))
        n = len(pts) - 1
        for i in range(n):
            (ax, ay), (bx, by) = pts[i], pts[i + 1]
            dx, dy = (bx - ax) / STEP, (by - ay) / STEP
            t = np.clip((x - ax) * dx + (y - ay) * dy, 0, STEP)
            ex, ey = x - ax - t * dx, y - ay - t * dy
            d = np.hypot(ex, ey)
            less = d < near
            near = np.where(less, d, near)
            side = np.where(less, ex * -dy + ey * dx, side)
            way = np.where(less, (i + t / STEP) / n * 2 - 1, way)
            nx, ny = np.where(less, -dy, nx), np.where(less, dx, ny)
        fine, much, long_ = self.fine[at], self.much[at], self.long[at]
        # Wide along most of its length, drawn out thin at both ends, its sides uneven.
        wide = half * (1 - np.abs(way) ** 1.8) * (0.8 + 0.4 * long_)
        inner = wide - near
        on = inner > 0
        up = -(nx * 0.6 + ny * 0.8) * np.sign(side)            # 1 toward the light
        over = np.clip(near / np.maximum(wide, 1), 0, 1)
        # It throws a thin shade on what it lies over.
        cast = (inner > -(1.5 + half * 0.1)) & ~on & (up < -0.1)
        self.put(at, cast, CREASE, CREASE)
        s = np.full(near.shape, BODY)
        s = np.where((up < 0) & (over > 0.62 + fine * 0.22), SHADE, s)
        # Its own grain, in long broken strands from end to end.
        strands = max(1, int(half / 8))
        ray = side / np.maximum(wide, 1)
        strand = np.abs((ray * strands + 0.5) % 1.0 - 0.5) * wide / strands < 0.9
        s = np.where(strand & (long_ + fine * 0.2 > 0.62) & (over < 0.8), SHADE, s)
        rim = (up > 0.1) & (inner < 1.2 + half * 0.05) & (much > 0.36)
        s = np.where(rim, LIT, s)
        edge = inner < 1.6
        s = np.where(edge & ~(rim & (half > 14)), CREASE, s)
        s = np.where(edge & (up < -0.3) & (half > 24) & (much > 0.45), VOID, s)
        calm = np.where(edge & (half > 13), SHADE, BODY)
        calm = np.where((up < 0) & (inner < 2 + half * 0.16) & (half > 13), SHADE, calm)
        self.put(at, on, s, calm)
        self.own[at] = np.where(on, self.count, self.own[at])
        self.count += 1

    def burl(self, bx, by, r):
        """A round growth: a swelling whose rings are drawn out of true, with no dark eye."""
        at, x, y = self.box(bx - r * 1.9, by - r * 2.1, bx + r * 1.9, by + r * 2.1)
        dx, dy = x - bx, (y - by) / 1.25
        a = np.arctan2(dy, dx)
        q = np.hypot(dx, dy) / r + 0.13 * np.sin(a * 2 + bx) + 0.08 * np.sin(a * 3 + by) + (self.fine[at] - 0.5) * 0.04
        up = -(np.cos(a) * 0.6 + np.sin(a) * 0.8)
        # The rings close toward a point low on its right.
        inner = np.hypot(dx - r * 0.2 * (1 - q), dy - r * 0.25 * (1 - q)) / r + 0.05 * np.sin(a * 3 + bx)
        ring = np.abs((inner * 5) % 1.0 - 0.5) < 0.09
        s = np.where(ring & (self.long[at] > 0.35), SHADE, BODY)
        s = np.where((up < -0.2) & (q > 0.8), SHADE, s)
        s = np.where((up > 0.25) & (q > 0.9), LIT, s)
        s = np.where(q > 0.965, CREASE, s)
        self.put(at, (q < 1.09) & (up < 0), CREASE, CREASE)
        self.put(at, q < 1, s, np.where(q > 0.95, SHADE, BODY))
        self.own[at] = np.where(q < 1, self.count, self.own[at])
        self.count += 1


def paint():
    """The lit face, the calm one, and the way to the middle of each pixel's root."""
    rng = np.random.default_rng(SEED)
    ang = grain(rng)
    wall = Wall(rng)
    for low, high, short, far, count in SIZES:
        for x, y in places(rng, count, 1.0):
            wall.root(line(ang, x, y, short + rng.random() * (far - short)), low + rng.random() * (high - low))
    for b in BURLS:
        wall.burl(*b)
    y, x = np.mgrid[0:H, 0:W].astype(float)
    # What no root covers is a gap of its own; the shade takes it with whatever is beside it.
    own = wall.own
    while (own < 0).any():
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            own = np.where(own < 0, np.roll(own, (dy, dx), (0, 1)), own)
    pal = np.array([tg.PAL[t] for t in TONES], np.uint8)
    return pal[wall.top], pal[wall.calm], middles(own, y, x)


def hollows():
    """The strip of hollows: the Boughs' rotted holes, with roots grown down across the dark."""
    strip = barkgen.hollows()
    was = strip[..., :3].copy()
    for i in range(1, 8):
        strip[..., :3][(was == np.array(tg.PAL[f"bark-{i}"][:3], np.uint8)).all(-1)] = tg.PAL[f"bark-{i - 1}"][:3]
    rng = np.random.default_rng(SEED + 1)
    pal = np.array([tg.PAL[t] for t in TONES], np.uint8)
    h, w = ARCH_H * D, ARCH_W * D
    y, x = np.mgrid[0:h, 0:w].astype(float)
    for i, feet in enumerate(((-16, 14), (-38, 4, 34), (-8,))):
        part = strip[:, i * w:(i + 1) * w]
        dark = (part[..., :3] == np.array(tg.PAL["bark-0"][:3], np.uint8)).all(-1) & (part[..., 3] > 0)
        for foot in feet:
            t = (y - h / 2) / 60
            mid = w / 2 + foot + 7 * np.sin(t * 2.2 + rng.random() * 6) - t * foot * 0.35
            half = 2.6 + 2.2 * t ** 2 + rng.random() * 1.6
            on = dark & (np.abs(x - mid) < half)
            part[on] = pal[SHADE]
            part[on & (x < mid - half + 2)] = pal[BODY]
            part[on & (x > mid + half - 1.6)] = pal[CREASE]
    return strip


def sheet():
    """The wall (`heartwood_wall.png`) and its roots (`heartwood_plates.png`)."""
    top, calm, plates = paint()

    def solid(a):
        return a if a.shape[2] == 4 else np.dstack([a, np.full(a.shape[:2], 255, np.uint8)])

    return Image.fromarray(np.vstack([solid(top), solid(calm), hollows()]), "RGBA"), Image.fromarray(plates, "RGB")


if __name__ == "__main__":
    if "--sheet" in sys.argv:
        shot, _ = sheet()
        back = Image.new("RGBA", shot.size, (68, 56, 107, 255))
        back.alpha_composite(shot)
        back.convert("RGB").save(sys.argv[sys.argv.index("--sheet") + 1])
    else:
        wall, plates = sheet()
        tg.save_png(wall, tg.TILES / "heartwood_wall.png")
        tg.save_png(plates, tg.TILES / "heartwood_plates.png")
