#!/usr/bin/env python3
"""The inside of the Everbloom's flesh, as one large drawing (design bible 12.250).

The Evercrown's walls were one tile of four round cells, with a white pore in every other
one, over masses thirty tiles wide. This is the drawing `StoneWall` lays over them, in the
layout of `wallgen.py`: a seamless `WALL_W` by `WALL_H` world px of folds with the light on
them, the same folds calm under it, and a strip of three hollows for the game to set where
the whole of one fits.

The flesh is petals, pressed one on another. A few are up to twelve tiles long, more are four
or five, and small ones are packed only where the great ones leave room. They lie along one
sweep that bends across the wall. A petal is a quiet swelling: its upper edge takes the blue
light, its lower side turns away, and its veins run from one tip to the other. Wine veins cross
from petal to petal, and here and there a row of pores follows a petal's back.

Usage: python3 tools/art/fleshgen.py [--sheet OUT.png]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import tilegen as tg  # noqa: E402
from barkgen import H, W, lattice, middles, sample, wrap  # noqa: E402
from wallgen import ARCH_H, ARCH_W, D  # noqa: E402

SEED = 831
# How many folds of each size to try for, largest first: (radius from, to, how many).
SIZES = ((56, 68, 9), (34, 46, 22), (19, 28, 46), (10, 14, 90))
LONG = 2.7            # a petal is this many times as long as it is wide
VEINS = 7
ROWS = 5              # rows of pores
# The tones, dark to light: the night ramp's body with the pores' blue on its rims (12.50).
TONES = ("night-0", "night-1", "night-2", "sky-1", "sky-2", "sky-3", "crystal-1", "sky-5")
VOID, SHADE, BODY, DIM, RIM, LIT, WINE, PORE = range(8)


def lut():
    return np.array([tg.PAL[t] for t in TONES], np.uint8)


def across(dx, dy, ang):
    """A step of (dx, dy) as the way along a petal that lies at `ang`, and across it."""
    return dx * np.cos(ang) + dy * np.sin(ang), dy * np.cos(ang) - dx * np.sin(ang)


def folds(rng, sweep):
    """The petals' middles, half widths and leans: the great ones first, each size in the room left."""
    out = []
    for low, high, count in SIZES:
        made = 0
        for _ in range(5000):
            if made == count:
                break
            x, y, r = rng.random() * W, rng.random() * H, low + rng.random() * (high - low)
            ang = sweep[int(y), int(x)] + rng.normal() * 0.13
            free = True
            for a, b, q, lean in out:
                l, c = across(wrap(x - a, W), wrap(y - b, H), (ang + lean) / 2)
                if np.hypot(l / LONG, c) < (r + q) * 0.72:
                    free = False
                    break
            if free:
                out.append((x, y, r, ang))
                made += 1
    return out


def roll(mask, dy, dx):
    return np.roll(mask, (dy, dx), (0, 1))


def vein(rng, img, x, y, ang, length, wide):
    """One wine vein over the folds, thinning out, with a branch or two."""
    turn = 0.0
    for i in range(length):
        turn = turn * 0.94 + (rng.random() - 0.5) * 0.09
        ang += turn * 0.35
        x, y = x + np.cos(ang), y + np.sin(ang)
        w = wide * (1 - i / length) ** 0.7
        n = max(1, int(round(w)))
        for d in range(n):
            img[int(y + d) % H, int(x) % W] = True
            img[int(y) % H, int(x + d) % W] = True
        if wide > 1.5 and i > 20 and rng.random() < 0.016:
            vein(rng, img, x, y, ang + rng.choice((-1, 1)) * (0.5 + rng.random() * 0.5), int((length - i) * 0.6), max(1.0, w * 0.6))


def paint():
    """The lit face, the calm one, and the way to the middle of each pixel's fold."""
    rng = np.random.default_rng(SEED)
    y, x = np.mgrid[0:H, 0:W].astype(float)
    # The folds' edges wander, in long swings and short ones.
    u = x + (sample(lattice(rng, 64, 64), y, x, 64, 64) - 0.5) * 44 + (sample(lattice(rng, 16, 16), y, x, 16, 16) - 0.5) * 7
    v = y + (sample(lattice(rng, 64, 64), y, x, 64, 64) - 0.5) * 34 + (sample(lattice(rng, 16, 16), y, x, 16, 16) - 0.5) * 7
    sweep = -0.5 + (sample(lattice(rng, 384, 320), y, x, 384, 320) - 0.5) * 2.0
    first = np.full((H, W), 1e9)
    second = first.copy()
    own = np.zeros((H, W), int)
    side = np.zeros((H, W))       # 1 toward the light from a petal's back, -1 away
    size = np.zeros((H, W))
    ray = np.zeros((H, W))        # which of the lines from tip to tip a pixel is on, -1 to 1
    along = np.zeros((H, W))      # -1 at one tip, 1 at the other
    petals = folds(rng, sweep)
    for i, (px, py, r, ang) in enumerate(petals):
        # Only the pixels it can reach: past that, others are always nearer.
        reach = int(r * LONG * 1.5) + 90
        rows = np.arange(int(py) - reach, int(py) + reach) % H if reach * 2 < H else np.arange(H)
        cols = np.arange(int(px) - reach, int(px) + reach) % W if reach * 2 < W else np.arange(W)
        at = np.ix_(rows, cols)
        l, c = across(wrap(u[at] - px, W), wrap(v[at] - py, H), ang)
        far = np.hypot(l / LONG, c)
        d = far - r
        was = first[at]
        nearer = d < was
        second[at] = np.where(nearer, was, np.minimum(second[at], d))
        first[at] = np.where(nearer, d, was)
        k = np.clip(l / (r * LONG * 1.25), -0.98, 0.98)
        for grid, new in ((own, i), (side, (l * np.sin(ang) - c * np.cos(ang)) / np.maximum(far, 1)), (size, r),
                          (along, k), (ray, c / (r * np.sqrt(1 - k * k)))):
            grid[at] = np.where(nearer, new, grid[at])
    gap = (second - first) / 2
    much = sample(lattice(rng, 96, 80), y, x, 96, 80)
    fine = sample(lattice(rng, 8, 8), y, x, 8, 8)
    # A crease is deep where folds press apart and a thread where they press together.
    wide = np.clip(1.0 + (much - 0.45) * 9, 1.0, 5.0)
    wide = np.minimum(wide, np.maximum(size * 0.1, 1.0))   # a small petal is not all crease
    crease = gap < wide
    deep = gap < wide - 1.6
    s = np.full((H, W), BODY)
    # The turned side: a band of shade, its inner line broken.
    turned = (side < -0.35) & (gap < np.minimum(5 + size * 0.09, 14) * (0.55 + fine * 0.7))
    s = np.where(turned, SHADE, s)
    # A petal's veins run from tip to tip, close together toward its turned side.
    line = np.abs((ray * 4.5 + 0.5) % 1.0 - 0.5) < 4.5 * 0.9 / np.maximum(size * np.sqrt(1 - along ** 2), 1)
    drawn = sample(lattice(rng, 48, 48), y, x, 48, 48) + ray * 0.22
    s = np.where((size > 30) & line & (drawn > 0.55) & (gap > wide + 2), SHADE, s)
    veins = np.zeros((H, W), bool)
    for _ in range(VEINS):
        vein(rng, veins, rng.random() * W, rng.random() * H, rng.random() * 6.28, 210, 3.2)
    veins &= gap > wide + 1
    s = np.where(roll(veins, -1, 0) & ~veins, SHADE, s)
    s = np.where(veins, WINE, s)
    # The light, from the upper left: a rim that comes and goes, brightest at its middle.
    rim = ~crease & (gap < wide + np.clip(size / 15, 0.6, 2.2)) & (side > 0.25) & (much > 0.3)
    s = np.where(rim, RIM, s)
    s = np.where(rim & (side > 0.8) & (much > 0.52) & (size > 30), LIT, s)
    s = np.where(crease, DIM, s)
    s = np.where(deep, VOID, s)
    calm = np.where(turned, SHADE, BODY)
    calm = np.where(crease, SHADE, calm)
    calm = np.where(deep, VOID, calm)
    # A row of pores along a great petal's back, small at its ends, each a slit in a dark lip.
    free = gap > wide + 3
    for i in rng.permutation(sum(p[2] > 50 for p in petals))[:ROWS]:
        px, py, r, ang = petals[i]
        n = int(rng.integers(5, 8))
        at = rng.random() * 0.5 - 0.6
        for k in range(n):
            l = (at + k * 0.13 + rng.random() * 0.04) * r * LONG
            c = -r * 0.32 * np.sqrt(1 - (l / r / LONG) ** 2) + rng.normal() * 1.2
            cx, cy = px + l * np.cos(ang) - c * np.sin(ang), py + l * np.sin(ang) + c * np.cos(ang)
            dl, dc = across(wrap(x - cx, W), wrap(y - cy, H), ang + 0.9)
            big = 1.2 + 1.5 * np.sin(np.pi * (k + 0.7) / (n + 0.4))
            q = np.hypot(dl / 2.2, dc) / big
            s = np.where(free & (q < 1.7), SHADE, s)
            s = np.where(free & (q < 1.2), VOID, s)
            s = np.where(free & (q < 0.6), PORE if 0 < k < n - 1 else RIM, s)
    pal = lut()
    return pal[s], pal[calm], middles(own, y, x)


def hollows():
    """The strip of hollows: where a petal has torn, the skin has rolled back from a long
    split, and strands of it still cross the dark."""
    rng = np.random.default_rng(SEED + 1)
    strip = np.zeros((ARCH_H * D, W, 4), np.uint8)
    pal = lut()
    h, w = ARCH_H * D, ARCH_W * D
    y, x = np.mgrid[0:h, 0:w].astype(float)
    for i, (rx, ry, lean) in enumerate(((86, 34, 0.5), (66, 42, -0.4), (76, 26, -0.5))):
        dy = y - h / 2
        dx = x - w / 2 - dy * lean
        a = np.arctan2(dy / ry, dx / rx)
        q = np.hypot(dx / rx, dy / ry) + sum(rng.random() * 0.05 * np.sin(a * k + rng.random() * 6.3) for k in (2, 3, 5, 7))
        t = (q - 1.0) / (0.2 + 0.05 * np.sin(a * 2 + i))
        up = -(np.cos(a) * 0.5 + np.sin(a) * 0.87)
        s = np.full((h, w), BODY)
        s = np.where((t > 0.6) & (up > 0.3), RIM, s)
        s = np.where((t > 0.55) & (up < -0.2), SHADE, s)
        s = np.where((t < 0.25) & (up < -0.45), RIM, s)
        s = np.where((t < 0.4) & (up > 0.1), SHADE, s)
        s = np.where(np.abs(t - 1.0) < 0.12, DIM, s)
        s = np.where(q < 1.0, SHADE, s)
        s = np.where(q < 0.93 - 0.05 * np.sin(a * 9 + i), VOID, s)
        # Strands across the split, thin at the middle, the upper side of each lit.
        for k in range(3):
            foot = w / 2 + (k - 1) * rx * 0.55 + rng.normal() * 5
            bow = dy / ry
            mid = foot + dy * lean + dy * (0.5 - k * 0.45)
            half = 1.3 + 3.2 * bow ** 2
            on = (np.abs(x - mid) < half) & (q < 0.97)
            s = np.where(on, SHADE, s)
            s = np.where(on & (x < mid - half + 1.6), DIM, s)
        out = np.zeros((h, w, 4), np.uint8)
        out[..., :3] = pal[s][..., :3]
        out[..., 3] = np.where(t < 1.12, 255, 0)
        strip[:, i * w:(i + 1) * w] = out
    return strip


def sheet():
    """The wall (`evercrown_wall.png`) and its folds (`evercrown_plates.png`)."""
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
        tg.save_png(wall, tg.TILES / "evercrown_wall.png")
        tg.save_png(plates, tg.TILES / "evercrown_plates.png")
