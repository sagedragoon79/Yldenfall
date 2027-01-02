#!/usr/bin/env python3
"""Paints the Drowned Warden's wave (design bible 12.230): one surge, eight frames, at the hero's
grain (two art pixels to a world pixel). A long back that climbs to a crest, a hollow face, a lip
thrown forward, foam torn along the crest, laced down the back and boiling at the foot, and spray
that leaves the lip. It runs to the right; the game mirrors it.

The game's hit box (TidalWave: 28 wide, 40 tall) is what the crest and the face fill: only the low
back trails behind it, and only the lip and loose spray reach past its front.

It also paints the wave's warning, which has no water in it (bible 12.306): strokes of the tell's gold with air
between them, each cut to a point the way the wave will go. wave_mark.png is the file of them along the water and
the stone, and wave_mark_climb.png the file up the face of a step. wave_ghost.png is the wave to come, which stands
still along the run behind them (12.288): as high as the wave (12.285), in strokes over darkened air.

Run from the repository's root: python3 tools/art/wavegen.py [--sheet OUT.png]   (3x, to look at)"""
import sys

import numpy as np
from PIL import Image, ImageDraw

OUT = "assets/vfx/tidal_wave.png"
MARK, CLIMB = "assets/vfx/wave_mark.png", "assets/vfx/wave_mark_climb.png"
GHOST = "assets/vfx/wave_ghost.png"
D = 2                      # art pixels to a world pixel
FRAMES = 8
CELL = (232, 112)          # art pixels
FOOT = (160, 100)          # the wave's origin in its cell: the surface, at its foot
SS = 4                     # the outline is drawn this much larger, then cut to whole pixels
CONTOUR, DEEP, MID, WATER, LIGHT, FOAM, FOAM_SHADE = (np.array(c) for c in (
    (12, 42, 54), (24, 82, 98), (42, 122, 138), (78, 174, 186), (138, 232, 224), (232, 255, 248), (164, 222, 220)))
# The outline in world pixels, x forward and y up: up the hollow face, round the lip, down the back.
FACE = [(15, -3), (13, 1), (8, 6), (4.5, 13), (4, 21), (7, 27), (12, 29.5), (16, 26)]
LIP = [(18.5, 25), (18, 31), (13, 37), (5, 40.5)]
BACK = [(-4, 39.5), (-12, 34), (-20, 25), (-30, 16.5), (-42, 10), (-56, 5.5), (-70, 2.5), (-79, 0.5), (-79, -3)]


def smooth(pts, n=8):
    p = np.array(pts, float)
    p = np.vstack([p[0], p, p[-1]])
    out = []
    for i in range(1, len(p) - 2):
        for t in np.linspace(0, 1, n, endpoint=False):
            a, b, c, d = p[i - 1:i + 3]
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out + [p[-1]])


def noise(x, y, period, seed):
    """Value noise, 0 to 1, that repeats every `period` cells along x."""
    table = np.random.default_rng(seed).random((64, period))
    xi, yi = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = x - xi, y - yi
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    v = lambda a, b: table[b % 64, a % period]
    return ((v(xi, yi) * (1 - fx) + v(xi + 1, yi) * fx) * (1 - fy)
            + (v(xi, yi + 1) * (1 - fx) + v(xi + 1, yi + 1) * fx) * fy)


def near(mask):
    out = mask.copy()
    out[1:] |= mask[:-1]
    out[:-1] |= mask[1:]
    out[:, 1:] |= mask[:, :-1]
    out[:, :-1] |= mask[:, 1:]
    return out


def body(i, line=None):
    """The wave's own outline at frame `i`: which pixels of its cell it fills. `line` is another outline to fill."""
    turn = 2 * np.pi * i / FRAMES
    w, h = CELL
    # The crest heaves a little and the lip reaches and falls back, so it is never one stamp slid along.
    pts = smooth(line or FACE + LIP + BACK)
    bob = np.clip((pts[:, 1] - 14) / 26, 0, 1)
    pts[:, 1] += bob * 0.9 * np.sin(turn)
    pts[:, 0] += bob * np.clip((pts[:, 0] + 6) / 20, 0, 1) * 1.6 * np.sin(turn + 1.2)
    back = (pts[:, 0] < -14) & (pts[:, 1] > 0)
    pts[back, 1] += 1.3 * np.sin(pts[back, 0] * 0.21 + turn) * np.clip(-pts[back, 0] / 40, 0, 1)
    big = Image.new("L", (w * SS, h * SS))
    ImageDraw.Draw(big).polygon([((FOOT[0] + x * D) * SS, (FOOT[1] - y * D) * SS) for x, y in pts], fill=255)
    return np.array(big.resize(CELL, Image.BOX)) > 127


def frame(i):
    phase = i / FRAMES
    w, h = CELL
    solid = body(i)
    ys, xs = np.mgrid[0:h, 0:w]
    X, Y = (xs + 0.5 - FOOT[0]) / D, (FOOT[1] - ys - 0.5) / D
    # How far each pixel is under the wave's own top, and behind its hollow face.
    top = np.where(solid.any(0), solid.argmax(0), h)
    under = (ys - top[None, :]) / D
    front = np.where(solid.any(1), w - 1 - solid[:, ::-1].argmax(1), 0)
    behind = (front[:, None] - xs) / D
    # Water runs up the back and over: the streaks follow the top, and climb toward the crest.
    run = X / 9.0 - phase * 4
    streak = noise(run, under / 2.3, 16, 3)
    depth = under / np.maximum(top.max() * 0 + np.maximum((FOOT[1] - top[None, :]) / D, 6), 1)
    tone = depth * 3.0 + (streak - 0.5) * 1.5
    rgb = np.zeros((h, w, 3))
    rgb[:] = DEEP
    rgb[tone < 1.75] = MID
    rgb[tone < 0.85] = WATER
    rgb[tone < 0.32] = LIGHT
    # The hollow face: light comes through where it is thin, under the lip, and it darkens to the foot.
    ragged_in = (noise(np.zeros_like(X), Y / 4.0 + phase * 8, 8, 17) - 0.5) * 2.2
    hollow = solid & (X > -8) & (Y < 31) & (behind < 6.2 + ragged_in - np.clip((Y - 22) / 3, 0, 3))
    ribs = noise(behind / 1.6, Y / 9.0 + phase * 8, 8, 9)
    face = behind / 7.5 + (30 - Y) / 34 + (ribs - 0.5) * 0.7
    rgb[hollow] = MID
    rgb[hollow & (face < 0.85)] = WATER
    rgb[hollow & (face < 0.42)] = LIGHT
    rgb[hollow & (face > 1.35)] = DEEP
    edge = solid & near(~solid)
    rgb[edge] = CONTOUR
    # Foam: torn along the crest and the lip, thinning down the back.
    ragged = noise(X / 3.1 - phase * 8, np.zeros_like(X), 16, 21) * 0.65 + noise(X / 1.3 - phase * 16, np.zeros_like(X), 16, 5) * 0.35
    reach = np.clip((X + 30) / 26, 0, 1) * (1.2 + 6.4 * ragged)
    crest = solid & (under < reach) & (Y > 8)
    # The lip whitens toward its point, along a torn slant.
    lip = solid & (Y > 23) & (X + (Y - 32) * 0.55 + (ragged - 0.5) * 9 > 11)
    # Flecks of foam drawn out along the back as it is pulled up.
    fleck = noise(X / 4.5 - phase * 8, under / 1.1 + X * 0.05 + 11, 16, 14)
    flecked = solid & (fleck > 0.80) & (X < 6) & (under > 1.5) & (under < 17) & (Y > 2.5) & (X > -46)
    rgb[flecked] = LIGHT
    foam = crest | lip
    # The boil at its foot, and a last low line of it down the tail.
    boil = np.zeros_like(solid)
    rng = np.random.default_rng(40)
    for n in range(34):
        # Thickest under the lip, and thinning to loose clots down the back.
        t = rng.random() ** 1.7
        at, size, off = 17 - 44 * t, rng.uniform(1.0, 3.9) * (1 - 0.62 * t), rng.random()
        k = (off + phase) % 1
        r = size * np.sin(np.pi * k) ** 0.6
        lift = rng.uniform(1.0, 5.0) * (1 - 0.7 * t)
        boil |= (X - at + 3 * k) ** 2 + (Y - 0.2 - lift * k) ** 2 < r * r
    foam |= boil & (Y > -3)
    rgb[foam] = FOAM
    alpha = solid | (boil & (Y > -3))
    # Its underside is shaded, so the foam has a body: a pixel of shade where water shows below it.
    low = foam & ~np.roll(foam, -1, 0)
    rgb[low | (foam & ~np.roll(foam, -2, 0) & (streak > 0.5))] = FOAM_SHADE
    rgb[near(~alpha) & boil & ~solid] = FOAM_SHADE
    # Spray leaves the lip and the crest, and falls back into it.
    for n in range(20):
        k = (rng.random() + phase) % 1
        x0, vx, vy = rng.uniform(-8, 17), rng.uniform(-15, 9), rng.uniform(5, 13)
        x, y = x0 + vx * k, 39 - max(0, x0 - 6) * 0.7 + vy * k - 22 * k * k
        px, py = int(FOOT[0] + x * D), int(FOOT[1] - y * D)
        s = 2 if k < 0.55 and n % 3 else 1
        if 0 <= px < w - 2 and 0 <= py < h - 2:
            clear = ~alpha[py:py + s, px:px + s]
            rgb[py:py + s, px:px + s][clear] = FOAM if n % 2 else LIGHT
            alpha[py:py + s, px:px + s] = True
    out = np.zeros((h, w, 4), np.uint8)
    out[..., :3] = rgb
    # Under the surface it goes down into the water in three steps.
    out[..., 3] = np.where(alpha, np.where(Y > -0.5, 255, np.where(Y > -1.5, 150, 70)), 0)
    return Image.fromarray(out)


def sheet():
    strip = Image.new("RGBA", (CELL[0] * FRAMES, CELL[1]))
    for i in range(FRAMES):
        strip.paste(frame(i), (i * CELL[0], 0))
    return strip


# The mark: a row for each step it grows by, repeating along its length. On the ground a row is
# MARK_LONG by MARK_TALL with the surface MARK_FOOT down it; the climb's cells stand side by side, the
# stone's face at their right.
GROWS = 8
MARK_LONG, MARK_TALL, MARK_FOOT = 256, 26, 21
CLIMB_WIDE, CLIMB_LONG = 14, 128
# Its strokes along the ground: (where each starts along the row, how long it is, how high it lies). None alike, and
# all with air between them.
DASHES = [(4, 31, 1), (48, 17, 3), (76, 38, 1), (126, 22, 2), (159, 14, 4), (184, 34, 1), (230, 15, 3)]
# The same up a step's face, from its foot.
CLIMBS = [(3, 26, 1), (41, 15, 2), (66, 30, 1), (106, 13, 2)]
# The tell's gold (Enemy.TELL_TINT, the rim his trident wears), what it burns up to, the gold of a stroke the time
# has not come to yet, its own shade, and the dark it lies on. GOLD_DARK is the seam of the king's (leap_ghost.py).
GOLD, HOT, GOLD_DARK = np.array((255, 209, 97)), np.array((255, 234, 146)), np.array((112, 66, 26))
WAITING, LACE, GLOOM = np.array((214, 158, 66)), np.array((150, 98, 50)), np.array((12, 20, 38))


def dashes(rows, long, across, off, g):
    """A file of strokes that repeats every `long` pixels. `along` runs the way the wave goes, and `off` is how
    far a pixel is from what the strokes lie on. Each thickens toward its front and is cut to a point there."""
    k = g / (GROWS - 1)
    along = np.arange(long)
    rgb, alpha = np.zeros(off.shape + (3,)), np.zeros(off.shape)
    for at, size, high in rows:
        t = np.broadcast_to(((along - at) % long) / size, off.shape) if across else np.broadcast_to((((along - at) % long) / size)[:, None], off.shape)
        thick = (2.0 + 1.3 * k) * np.clip(t / 0.5, 0.3, 1) * np.clip((1 - t) / 0.5, 0, 1)
        mid = high + 2
        on = (t < 1) & (np.abs(off - mid) < thick / 2 + 0.3)
        # A dark seam round it, so lit water and pale stone do not swallow it.
        seam = near(on) & ~on & (off >= 0)
        rgb[seam], alpha[seam] = GLOOM, 190
        rgb[on] = WAITING + (HOT - WAITING) * k
        rgb[on & (off < mid - thick / 2 + 0.9) & (thick > 2)] = LACE + (WAITING - LACE) * k
        alpha[on] = 255
    return np.dstack([rgb, alpha]).astype(np.uint8)


def mark(g):
    """The run along the ground at step `g` of the time: it brightens and thickens, and nothing in it is water."""
    ys = np.mgrid[0:MARK_TALL, 0:MARK_LONG][0]
    return dashes(DASHES, MARK_LONG, True, MARK_FOOT - ys - 1, g)


def climb(g):
    """The same strokes up a step's face, pointed up. The strip's top is its front."""
    xs = np.mgrid[0:CLIMB_LONG, 0:CLIMB_WIDE][1]
    return dashes(CLIMBS, CLIMB_LONG, False, CLIMB_WIDE - 1 - xs, g)[::-1]


# The warning's shape: the wave as it will be at each place along its run, standing still, a cell for each step
# the time has gone by and a row for each of STAGES from the swell to the plunge (pass 875, bible 12.300).
# A cell runs from GHOST_BACK world pixels behind the wave's foot to its lip, with the ground at its bottom.
GHOST_TALL, GHOST_FOOT, GHOST_WIDE, STAGES = 88, 68, 126, 6
GHOST_BACK = GHOST_FOOT / D
# Its face and its lip as it rises, and as it falls. Every stage is as high as the wave that hits.
SWELL = [(15, -3), (14.5, 1), (12, 6), (10, 13), (9, 21), (9.5, 27), (11, 31), (13, 32.5),
         (15.5, 33), (15, 36.5), (11, 39.5), (5, 40.5)]
PLUNGE = [(15, -3), (11.5, 1), (5, 6), (1.5, 13), (1, 21), (4, 27.5), (10, 30.5), (16.5, 26),
          (20, 19), (23, 27), (17.5, 36), (6, 40.5)]
# Its strokes at each stage. A file of them lies so far inside the wave's outline, and each stroke is (from, to,
# thickness at its widest in world pixels), from 0 at the tail of its back to 1 at the point of its lip.
FILES = [
    [(0, [(0.20, 0.44, 1.9), (0.49, 0.70, 2.7), (0.755, 0.985, 3.2)]), (5.5, [(0.34, 0.55, 1.6), (0.60, 0.76, 1.8)])],
    [(0, [(0.16, 0.35, 1.8), (0.40, 0.67, 2.9), (0.72, 0.985, 3.3)]), (5.5, [(0.28, 0.46, 1.6), (0.52, 0.75, 1.9)])],
    [(0, [(0.20, 0.47, 2.0), (0.52, 0.66, 2.5), (0.71, 0.99, 3.5)]), (5.5, [(0.33, 0.59, 1.8), (0.64, 0.78, 1.8)])],
    [(0, [(0.14, 0.31, 1.7), (0.36, 0.60, 2.9), (0.645, 0.99, 3.7)]), (5.5, [(0.25, 0.49, 1.7), (0.55, 0.77, 2.1)])],
    [(0, [(0.17, 0.41, 2.0), (0.455, 0.64, 2.9), (0.685, 0.99, 3.9)]), (5.5, [(0.31, 0.47, 1.6), (0.52, 0.80, 2.2)])],
    [(0, [(0.12, 0.36, 2.0), (0.405, 0.59, 2.9), (0.63, 0.99, 4.2)]), (5.5, [(0.26, 0.53, 1.8), (0.58, 0.82, 2.4)])],
]
# And up its hollow face, from the foot to under the lip.
RISE = [(0.08, 0.40, 1.5), (0.48, 0.86, 1.8)]


def stroke(path, inside, a, b, wide, shape):
    """Which pixels of a ghost's cell a stroke along `path` fills, from `a` to `b` of its length, its outer edge
    `inside` world pixels in from the path, and which of them are the half in shade."""
    run = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(path, axis=0).T))])
    t = np.linspace(a, b, 40)
    at = np.stack([np.interp(t * run[-1], run, path[:, n]) for n in (0, 1)], 1)
    d = np.gradient(at, axis=0)
    inward = np.stack([d[:, 1], -d[:, 0]], 1) / np.hypot(*d.T)[:, None]
    u = np.linspace(0, 1, 40)
    thick = (wide * np.clip(u / 0.65, 0, 1) ** 0.8 * np.clip((1 - u) / 0.3, 0, 1))[:, None]
    out = []
    for share in (1.0, 0.55):
        outer = at + inward * inside
        ring = np.vstack([outer, (outer + inward * thick * share)[::-1]])
        big = Image.new("L", (GHOST_WIDE * SS, GHOST_TALL * SS))
        ImageDraw.Draw(big).polygon([((GHOST_FOOT + x * D) * SS, (GHOST_TALL - y * D) * SS) for x, y in ring], fill=255)
        out.append(np.array(big.resize((GHOST_WIDE, GHOST_TALL), Image.BOX)) > 105)
    return out[0] & shape, out[0] & ~out[1]


def ghost(g, stage):
    """The wave at `stage` of its run, `g` steps into its warning. Every stroke of it stands from the first step, and
    none ever moves: the light goes along them, from the tail of its back to the point of its lip."""
    k, s = g / (GROWS - 1), stage / (STAGES - 1)
    mid = FACE + LIP
    to, t = (SWELL, 1 - s * 2) if s < 0.5 else (PLUNGE, s * 2 - 1)
    line = [tuple(np.array(a) * (1 - t) + np.array(b) * t) for a, b in zip(mid, to)]
    solid = body(0, line + BACK)
    left, up = FOOT[0] - GHOST_FOOT, FOOT[1] - GHOST_TALL
    solid = solid[up:FOOT[1], left:left + GHOST_WIDE]
    solid = np.pad(solid, ((0, 0), (0, GHOST_WIDE - solid.shape[1])))
    ys, xs = np.mgrid[0:GHOST_TALL, 0:GHOST_WIDE]
    X = (xs + 0.5 - GHOST_FOOT) / D
    # All it will fill is darkened, with no edge of its own.
    rgb = np.zeros(solid.shape + (3,))
    rgb[:] = GLOOM
    alpha = np.where(solid, 176.0, 0.0)
    rim = solid & near(~solid)
    alpha[rim] = 110
    tip = len(FACE) - 1
    crest = smooth([p for p in BACK[::-1] if -62 < p[0] and p[1] > 0] + line[:tip:-1])
    face = smooth(line[1:tip])
    files = [(crest, inside, a, b, w) for inside, row in FILES[stage] for a, b, w in row]
    # Its face is climbed with the water on the left of it, so its strokes lie the other way in.
    files += [(face, -1.5 - w, a, b, w) for a, b, w in RISE]
    drawn = np.zeros(solid.shape, bool)
    for path, inside, a, b, w in files:
        on, shade = stroke(path, inside, a, b, w, np.ones_like(solid))
        lit = np.clip((k * 1.15 - a) / (b - a), 0, 1)
        rgb[on] = WAITING + (GOLD + (HOT - GOLD) * k - WAITING) * lit
        rgb[on & shade] = LACE + (WAITING - LACE) * lit * 0.8
        alpha[on] = 255
        drawn |= on
    # What is thrown off its lip, ahead of it: a few drops on a swell, and more as it falls.
    rng = np.random.default_rng(881 + stage)
    for n in range(3 + int(7 * s)):
        x, y = rng.uniform(13, 22 + 3 * s), rng.uniform(20, 39)
        px, py, big = int(GHOST_FOOT + x * D), int(GHOST_TALL - y * D), 2 if n % 3 else 3
        if px + big < GHOST_WIDE and not (drawn | solid)[py - 2:py + big + 2, px - 2:px + big + 2].any():
            rgb[py:py + big, px:px + big] = GOLD if k > 0.8 else WAITING
            alpha[py:py + big, px:px + big] = 255
    # Its back trails off, so it has an end and not a cut.
    alpha = np.where(drawn, 255, alpha * np.clip((X + GHOST_BACK) / 14, 0, 1))
    return np.dstack([rgb, alpha]).astype(np.uint8)


def ghosts():
    return Image.fromarray(np.vstack([np.hstack([ghost(g, n) for g in range(GROWS)]) for n in range(STAGES)]))


def marks():
    return (Image.fromarray(np.vstack([mark(g) for g in range(GROWS)])),
            Image.fromarray(np.hstack([climb(g) for g in range(GROWS)])))


if __name__ == "__main__":
    s = sheet()
    along, up = marks()
    along.save(MARK)
    up.save(CLIMB)
    s.save(OUT)
    ghosts().save(GHOST)
    if "--sheet" in sys.argv:
        look = Image.new("RGBA", (CELL[0] * 2, CELL[1] * 4), (40, 42, 62, 255))
        for i in range(FRAMES):
            f = s.crop((i * CELL[0], 0, (i + 1) * CELL[0], CELL[1]))
            look.alpha_composite(f, (i % 2 * CELL[0], i // 2 * CELL[1]))
        look.resize((look.width * 3, look.height * 3), 0).save(sys.argv[sys.argv.index("--sheet") + 1])
