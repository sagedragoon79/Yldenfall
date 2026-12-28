#!/usr/bin/env python3
"""The inside of the High Boughs' wood, as one large drawing (design bible 12.243).

The Boughs' walls were one 32 px tile of small bark plates, as bright and as busy at the
heart of a limb as at the edge you walk on. This is the drawing `StoneWall` lays over
them, in the layout of `wallgen.py`: a seamless `WALL_W` by `WALL_H` world px of bark
with the light on it, the same bark calm under it, and a strip of three hollows for the
game to set where the whole of one fits.

A plate of bark here is several tiles tall and no two are alike. Long grain runs down
the plates and parts round the knots. The furrows are deep in places and close up in
others, so plates join. All tones are the zone's ramp.

Usage: python3 tools/art/barkgen.py [--sheet OUT.png]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import tilegen as tg  # noqa: E402
from wallgen import ARCH_H, ARCH_W, ARCHES, D, WALL_H, WALL_W  # noqa: E402

SEED = 824
RAMP = "bark"
BODY = 3              # the ramp step of a sound face
PLATES = 74           # plates in the drawing
STRETCH = 3.4         # a plate is about this many times as tall as it is wide
KNOTS = 7
W, H = WALL_W * D, WALL_H * D


def sample(grid, y, x, cy, cx):
    """The seamless noise lattice `grid`, one value to `cy` by `cx` px, read at (y, x)."""
    gh, gw = grid.shape
    fy, fx = y / cy, x / cx
    iy, ix = np.floor(fy).astype(int), np.floor(fx).astype(int)
    ty, tx = fy - iy, fx - ix
    ty, tx = ty * ty * (3 - 2 * ty), tx * tx * (3 - 2 * tx)
    a = grid[iy % gh, ix % gw] * (1 - tx) + grid[iy % gh, (ix + 1) % gw] * tx
    b = grid[(iy + 1) % gh, ix % gw] * (1 - tx) + grid[(iy + 1) % gh, (ix + 1) % gw] * tx
    return a * (1 - ty) + b * ty


def lattice(rng, cy, cx):
    return rng.random((H // cy, W // cx))


def wrap(d, span):
    return (d + span / 2) % span - span / 2


def spread(rng, n, apart, tries=4000):
    """`n` places on the seamless sheet, none nearer another than `apart` (px, a step
    down counting for less than a step across)."""
    out = []
    for _ in range(tries):
        x, y = rng.random() * W, rng.random() * H
        if all(np.hypot(wrap(x - a, W) * STRETCH, wrap(y - b, H)) > apart for a, b in out):
            out.append((x, y))
            if len(out) == n:
                break
    return out


def paint():
    """The bark's lit face, its calm one, and the way to the middle of each pixel's plate."""
    rng = np.random.default_rng(SEED)
    y, x = np.mgrid[0:H, 0:W].astype(float)
    # The grain leans one way and then the other as it climbs.
    u = x + (sample(lattice(rng, 128, 160), y, x, 128, 160) - 0.5) * 70 \
        + (sample(lattice(rng, 32, 32), y, x, 32, 32) - 0.5) * 12
    # It parts round a knot, as water does round a stone.
    knots = []
    for kx, ky in spread(rng, KNOTS, 330):
        r = 9 + rng.random() * 13
        dx, dy = wrap(x - kx, W), wrap(y - ky, H) / 1.35
        rho = np.hypot(dx, dy)
        knots.append((rho / r, dx, dy, r))
        u -= dx * np.minimum(1.0, (r * 1.5 / np.maximum(rho, 1)) ** 2) * np.clip(2.5 - rho / (r * 2.4), 0, 1)
    # Which plate each pixel is on, and how far it lies from the next.
    first = np.full((H, W), 1e9)
    second = first.copy()
    own = np.zeros((H, W), int)
    for i, (px, py) in enumerate(spread(rng, PLATES, 92)):
        size = rng.random() * 46
        d = np.hypot(wrap(u - px, W) * STRETCH, wrap(y - py, H)) - size
        nearer = d < first
        second = np.where(nearer, first, np.minimum(second, d))
        own = np.where(nearer, i, own)
        first = np.where(nearer, d, first)
    gap = (second - first) / STRETCH
    # A furrow is deep in one place and closes up in another.
    open_ = sample(lattice(rng, 64, 64), y, x, 64, 64)
    wide = np.clip((open_ - 0.3) * 11, 0, 6)
    wide = np.where(wide < 1.3, 0, wide)
    rough = (sample(lattice(rng, 8, 4), y, x, 8, 4) - 0.5) * 2.2
    furrow = gap + rough * (wide > 0) < wide
    heart = gap + rough < wide - 2.6
    # Grain: long thin streaks, thick in some plates and nearly absent in others.
    streak = sample(lattice(rng, 64, 4), y, u, 64, 4)
    much = sample(lattice(rng, 96, 80), y, x, 96, 80)
    grain = streak > 0.95 - much * 0.2
    s = np.full((H, W), BODY)
    s = np.where(grain, BODY - 1, s)

    def shift(mask, dy, dx):
        return np.roll(mask, (dy, dx), (0, 1))

    # The light comes from the upper left: a plate's edge past a furrow catches it, and the
    # edge before one turns away.
    lit = ~furrow & (shift(furrow, 0, 1) | shift(furrow, 0, 2) | shift(furrow, 1, 0)) & (open_ > 0.45)
    low = ~furrow & (shift(furrow, 0, -1) | shift(furrow, 0, -2) | shift(furrow, 0, -3))
    s = np.where(low, BODY - 1, s)
    s = np.where(lit, BODY + 1, s)
    s = np.where(furrow, BODY - 2, s)
    s = np.where(heart, 0, s)
    calm = np.where(furrow, BODY - 1, BODY)
    calm = np.where(heart, BODY - 2, calm)
    for q, dx, dy, r in knots:
        # A knot: the grain closes to an eye, its upper lid lit, with a split in it.
        eye = np.abs(dx) / (r * 1.1) + (dy / (r * 1.5)) ** 2 + rough * 0.06
        s = np.where(eye < 1.2, BODY - 1, s)
        s = np.where(eye < 1.0, np.where((dx < 0) & (eye > 0.76), BODY + 1, BODY), s)
        s = np.where(eye < 0.5, BODY - 1, s)
        s = np.where(eye < 0.24, BODY - 2, s)
        calm = np.where(eye < 1.0, BODY, calm)
        calm = np.where(eye < 0.4, BODY - 1, calm)
    lut = np.array([tg.PAL[f"{RAMP}-{i}"] for i in range(8)], np.uint8)
    return lut[np.clip(s, 0, 7)], lut[np.clip(calm, 0, 7)], middles(own, y, x)


def middles(own, y, x):
    """From every world pixel to the middle of its plate, in world px, 128 for none: the red
    channel across, the green down. The deep shade darkens a plate as one by it
    (`shaders/plate_shade.gdshader`)."""
    out = np.zeros((H, W, 3), np.uint8)
    for i in range(own.max() + 1):
        mine = own == i
        if not mine.any():
            continue
        for k, (at, span) in enumerate(((x, W), (y, H))):
            turn = np.exp(2j * np.pi * at[mine] / span).mean()
            mid = np.angle(turn) / (2 * np.pi) * span
            out[..., k][mine] = np.clip(np.round(wrap(mid - at[mine], span) / D) + 128, 1, 255)
    return out[::D, ::D]


def hollows():
    """The strip of hollows: where a limb broke off long ago, the bark has rolled over the
    wound and the heart has rotted out."""
    rng = np.random.default_rng(SEED + 1)
    strip = np.zeros((ARCH_H * D, W, 4), np.uint8)
    pal = tg.PAL
    lut = np.array([pal[f"{RAMP}-{i}"] for i in range(8)], np.uint8)
    h, w = ARCH_H * D, ARCH_W * D
    y, x = np.mgrid[0:h, 0:w].astype(float)
    for i, (rx, ry, lean) in enumerate(((44, 60, 0.18), (68, 46, -0.12), (34, 50, -0.25))):
        dy = y - h / 2
        dx = x - w / 2 - dy * lean
        a = np.arctan2(dy / ry, dx / rx)
        waves = sum(rng.random() * 0.05 * np.sin(a * k + rng.random() * 6.3) for k in (2, 3, 5, 7))
        q = np.hypot(dx / rx, dy / ry) + waves
        lip = 1.0 + 0.22 + 0.06 * np.sin(a * 2 + i)
        facing = -(np.cos(a) * 0.6 + np.sin(a) * 0.8)   # 1 toward the light, on the way out
        s = np.full((h, w), BODY)
        # The rolled lip: lit where it faces up and left outside, and on the far side within.
        t = (q - 1.0) / (lip - 1.0)
        s = np.where((t > 0.5) & (facing > 0.25), BODY + 1, s)
        s = np.where((t > 0.72) & (facing < -0.3), BODY - 1, s)
        s = np.where((t < 0.3) & (facing < -0.45), BODY + 1, s)
        s = np.where((t < 0.38) & (facing > 0.1), BODY - 1, s)
        # Folds in the lip, following it round.
        fold = np.sin(t * 9 + np.sin(a * 3 + i) * 1.4) > 0.93
        s = np.where(fold, BODY - 1, s)
        s = np.where(np.abs(t - 1.0) < 0.12, BODY - 2, s)
        # Inside, the rot: ragged grain on the lit side, black within.
        ragged = 0.9 - 0.16 * rng.random(w)[x.astype(int) // 3 * 3 % w] * np.clip(-facing + 0.5, 0, 1.4)
        s = np.where(q < 1.0, BODY - 2, s)
        s = np.where(q < ragged, 0, s)
        cut = t < 1.12
        out = np.zeros((h, w, 4), np.uint8)
        out[..., :3] = lut[np.clip(s, 0, 7)][..., :3]
        out[..., 3] = np.where(cut, 255, 0)
        strip[:, i * w:(i + 1) * w] = out
    return strip


def sheet():
    """The wall (`boughs_wall.png`) and its plates (`boughs_plates.png`)."""
    top, calm, plates = paint()

    def solid(a):
        return a if a.shape[2] == 4 else np.dstack([a, np.full(a.shape[:2], 255, np.uint8)])

    return Image.fromarray(np.vstack([solid(top), solid(calm), hollows()]), "RGBA"), Image.fromarray(plates, "RGB")


if __name__ == "__main__":
    if "--sheet" in sys.argv:
        shot, _ = sheet()
        back = Image.new("RGBA", shot.size, (90, 60, 40, 255))
        back.alpha_composite(shot)
        back.convert("RGB").save(sys.argv[sys.argv.index("--sheet") + 1])
    else:
        wall, plates = sheet()
        tg.save_png(wall, tg.TILES / "boughs_wall.png")
        tg.save_png(plates, tg.TILES / "boughs_plates.png")
