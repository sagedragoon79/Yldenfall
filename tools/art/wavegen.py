#!/usr/bin/env python3
"""Paints the Drowned Warden's wave (design bible 12.230): one surge, eight frames, at the hero's
grain (two art pixels to a world pixel). A long back that climbs to a crest, a hollow face, a lip
thrown forward, foam torn along the crest, laced down the back and boiling at the foot, and spray
that leaves the lip. It runs to the right; the game mirrors it.

The game's hit box (TidalWave: 28 wide, 40 tall) is what the crest and the face fill: only the low
back trails behind it, and only the lip and loose spray reach past its front.

It also paints the wave's mark (bible 12.231), the low run of foam that shows where the wave will go:
wave_mark.png lies along the water and the stone, wave_mark_climb.png goes up the face of a step.
wave_ghost.png is the wave to come, which stands still along the run behind it (bible 12.288): as high as the wave
(12.285), its water in shadow and its foam in the tell's gold (12.300), burning up from the foot as the time goes.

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
# How far a swell's top is thrown forward, in art pixels for a height in world pixels to the 1.5.
LEAN = 0.3
MARK_LONG, MARK_TALL, MARK_FOOT = 256, 26, 21
CLIMB_WIDE, CLIMB_LONG = 14, 128
# Its swells: (where the crest stands along the row, how long its back is, how tall of 1). None alike.
CRESTS = [(34, 44, 1.0), (66, 22, 0.5), (128, 50, 0.78), (150, 16, 0.42), (206, 40, 0.92), (240, 20, 0.6)]


def water(depth, streak):
    """The wave's own water, light at its skin and dark in its body (depth in world pixels)."""
    tone = depth + (streak - 0.5) * 1.8
    rgb = np.zeros(depth.shape + (3,))
    rgb[:] = MID
    rgb[tone < 4.2] = WATER
    rgb[tone < 2.0] = LIGHT
    return rgb


def mark(g):
    """The run along the ground, grown to step `g`: uneven swells that lean the way it goes, foam torn
    along their tops, so no stretch of it is a stamp of the next."""
    k = g / (GROWS - 1)
    ys, xs = np.mgrid[0:MARK_TALL, 0:MARK_LONG]
    Y = (MARK_FOOT - ys - 0.5) / D
    lean = xs - np.clip(Y, 0, 9) ** 1.5 * LEAN
    n = lambda cells, seed, row: noise(lean * cells / MARK_LONG, np.full(xs.shape, row), cells, seed)
    swell = np.zeros(xs.shape)
    for at, long, tall in CRESTS:
        # Behind its crest a swell rises slowly; ahead of it, it falls off in half of that.
        ahead = (lean - at - 3 * k + MARK_LONG / 2) % MARK_LONG - MARK_LONG / 2
        run = np.where(ahead < 0, 1 + ahead / long, 1 - ahead / (long * 0.55))
        run = np.clip(run, 0, 1)
        swell = np.maximum(swell, tall * run * run * (3 - 2 * run))
    chop = n(23, 32, 1.5 + g * 0.35)
    top = 1.5 + 0.8 * k + swell * (1.3 + 1.5 * k) + chop * (0.6 + 0.5 * k)
    solid = (Y < top) & (Y > 0)
    depth = top - Y
    streak = noise(xs * 24 / MARK_LONG, Y / 1.4 + 8, 24, 33)
    rgb = water(depth, streak)
    torn = n(41, 34, 1.5 + g * 0.5)
    foam = solid & (depth < 0.5 + 2.1 * torn * (0.35 + swell))
    rgb[foam] = FOAM
    rgb[foam & ~np.roll(foam, -1, 0) & (Y > 1)] = FOAM_SHADE
    alpha = np.where(solid, 255, 0)
    # The foam a swell carries, heaped on its shoulder and tumbling down its front.
    rng = np.random.default_rng(36)
    heap = np.zeros_like(solid)
    for at, long, tall in CRESTS:
        for i in range(5 + int(7 * tall)):
            t, size = rng.random(), rng.uniform(0.8, 1.7) * (0.5 + 0.5 * k) * (0.6 + 0.4 * tall)
            x = at + 3 * k + long * (0.52 * t - 0.2) + 2 * np.sin(g * 0.9 + i)
            y = top[MARK_FOOT - 1, int(x) % MARK_LONG] - 0.4 - 0.7 * t + 0.35 * np.sin(g * 1.3 + i * 2)
            x += max(0, y) ** 1.5 * LEAN
            dx = ((xs + 0.5 - x + MARK_LONG / 2) % MARK_LONG - MARK_LONG / 2) / D
            heap |= (dx * dx + (Y - y) ** 2 < size * size) & (Y > 0)
    rgb[heap] = FOAM
    rgb[heap & ~np.roll(heap, -1, 0)] = FOAM_SHADE
    solid |= heap
    alpha[heap] = 255
    # A dark seam under it, so lit water and pale stone do not swallow it, and its light in them.
    seam = (Y < 0) & (Y > -1)
    rgb[seam] = CONTOUR
    alpha[seam] = 190
    # Clots thrown off the tallest swells, falling back as it grows.
    rng = np.random.default_rng(35)
    for i in range(26):
        x = int(rng.random() * MARK_LONG)
        up = (rng.random() + k * 1.7) % 1
        base = top[MARK_FOOT - 1, x]
        y = int(MARK_FOOT - (base + 0.6 + 3.2 * k * np.sin(np.pi * up)) * D)
        if base > 3.2 and 0 <= y and not solid[y, x]:
            rgb[y, x] = FOAM
            alpha[y, x] = 255
    return np.dstack([rgb, alpha]).astype(np.uint8)


def climb(g):
    """The same water going up a step's face, grown to step `g`: a thin sheet against the stone, ragged
    on its open side."""
    k = g / (GROWS - 1)
    ys, xs = np.mgrid[0:CLIMB_LONG, 0:CLIMB_WIDE]
    off = (CLIMB_WIDE - xs - 0.5) / D
    n = lambda cells, seed: noise(ys * cells / CLIMB_LONG, np.full(ys.shape, 1.5 + g * 0.25), cells, seed)
    wide = 1.2 + 0.5 * k + n(9, 41) * (0.8 + 2.2 * k) + n(27, 42) * 0.9
    solid = off < wide
    streak = noise(ys * 10 / CLIMB_LONG, off * 1.6 + 4, 10, 43)
    rgb = water(wide - off, streak)
    foam = solid & ((wide - off < 0.3 + 1.1 * n(33, 44)) | (streak > 0.78))
    rgb[foam] = FOAM
    rgb[foam & ~np.roll(foam, -1, 1)] = FOAM_SHADE
    return np.dstack([rgb, np.where(solid, 255, 0)]).astype(np.uint8)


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
# The tell's gold (Enemy.TELL_TINT, the rim his trident wears), what it burns up to, and its dark seam.
GOLD, HOT, GOLD_DARK = (np.array(c) for c in ((255, 209, 97), (255, 234, 146), (112, 66, 26)))
# The gold of the part the time has not come up to yet, and of foam in its own shade.
WAITING, LACE = np.array((214, 158, 66)), np.array((150, 98, 50))
# The water of it, in shadow: nothing of the wave itself is as dark.
GLOOM = [np.array(c) for c in ((12, 20, 38), (20, 36, 58), (34, 58, 82))]


def ghost(g, stage):
    """The wave at `stage` of its run, `g` steps into its warning. All of it stands from the first step, and it
    never moves: the time gone burns up its foam from the foot to the lip."""
    k, s = g / (GROWS - 1), stage / (STAGES - 1)
    mid = FACE + LIP
    to, t = (SWELL, 1 - s * 2) if s < 0.5 else (PLUNGE, s * 2 - 1)
    solid = body(0, [tuple(np.array(a) * (1 - t) + np.array(b) * t) for a, b in zip(mid, to)] + BACK)
    left, up = FOOT[0] - GHOST_FOOT, FOOT[1] - GHOST_TALL
    solid = solid[up:FOOT[1], left:left + GHOST_WIDE]
    solid = np.pad(solid, ((0, 0), (0, GHOST_WIDE - solid.shape[1])))
    ys, xs = np.mgrid[0:GHOST_TALL, 0:GHOST_WIDE]
    X, Y = (xs + 0.5 - GHOST_FOOT) / D, (GHOST_TALL - ys - 0.5) / D
    top = np.where(solid.any(0), solid.argmax(0), GHOST_TALL)
    under = (ys - top[None, :]) / D
    front = np.where(solid.any(1), GHOST_WIDE - 1 - solid[:, ::-1].argmax(1), 0)
    behind = (front[:, None] - xs) / D
    burnt = Y < 3 + k * 40
    salt = 30 + stage * 7
    rgb = np.zeros(solid.shape + (3,))
    alpha = np.zeros(solid.shape)
    # The water: dark, and drawn up its back and over in long streaks, with ribs down its hollow face.
    streak = noise(X / 11.0 + salt, under / 1.9, 16, salt)
    rib = noise(behind / 1.4, Y / 10.0 + salt, 8, salt + 1)
    rgb[:] = GLOOM[0]
    rgb[streak > 0.5] = GLOOM[1]
    rgb[(streak > 0.68) & (under > 1)] = GLOOM[2]
    hollow = solid & (behind < 6) & (Y < 31) & (X > -8)
    rgb[hollow] = GLOOM[0]
    rgb[hollow & (rib > 0.5)] = GLOOM[1]
    rgb[hollow & (rib > 0.72)] = GLOOM[2]
    alpha[solid] = 200
    edge = solid & near(~solid) & (Y > 0.5)
    rgb[edge] = GLOOM[2]
    alpha[edge] = 235
    # The foam is what is lit: lace along the crest that thins down the back, and a lip torn into clots. It
    # spreads as the wave comes to its fall.
    torn = noise(X / 3.0 + salt, np.zeros_like(X), 16, salt + 2) * 0.6 + noise(X / 1.2 + salt, np.zeros_like(X), 16, salt + 3) * 0.4
    reach = np.clip((X + 26) / 24, 0, 1) * (0.5 + (2.0 + 4.5 * s) * torn)
    holes = noise(X / 1.6 + salt, Y / 1.3, 16, salt + 4)
    foam = solid & (under < reach) & (Y > 8)
    lip = solid & (Y > 17) & (X + (Y - 32) * 0.5 + (torn - 0.5) * 9 > 13 - 3 * s)
    foam |= lip
    shade = foam & ((under > reach * 0.55) | lip) & (holes > 0.5) & ~edge
    foam &= ~((holes > 0.74) & ~edge)
    rgb[foam] = WAITING
    rgb[foam & burnt] = GOLD + (HOT - GOLD) * k
    rgb[foam & shade] = LACE + (WAITING - LACE) * 0.5 * k
    alpha[foam] = 255
    # The boil at its foot, and spray off the lip: little of either on a swell, and much on a fall.
    rng = np.random.default_rng(875 + stage)
    heap = (0.8 + 1.2 * s) * (0.5 + 2.2 * noise(X / 2.6 + salt, np.zeros_like(X), 16, salt + 5) * noise(X / 0.9, np.zeros_like(X), 64, salt + 6) * 1.6)
    heap *= np.clip((X + 16 + 8 * s) / 12, 0, 1) * np.clip((18 - X) / 3, 0, 1)
    boil = Y < heap
    rgb[boil] = LACE
    rgb[boil & (Y > heap - 1.1)] = WAITING
    rgb[boil & (Y > heap - 0.6)] = GOLD + (HOT - GOLD) * k
    alpha[boil] = 255
    crest = np.argwhere(foam & (Y > 20) & (X > -12))
    for n in range(16 + int(34 * s)):
        y, x = crest[rng.integers(0, len(crest))]
        y, x = y + rng.integers(-5, 9), x + rng.integers(-3, 7 + int(7 * s))
        big = 2 if n % 4 == 0 else 1
        if y < GHOST_TALL - 2 * 41 or y + big >= GHOST_TALL - 2 or x + big >= GHOST_WIDE - 1 or solid[y - 1:y + big + 1, x - 1:x + big + 1].any():
            continue
        rgb[y:y + big, x:x + big] = GOLD if burnt[y, x] else WAITING
        alpha[y:y + big, x:x + big] = 235 if big > 1 else 190
    # Its back trails off, so it has an end and not a cut.
    alpha *= np.clip((X + GHOST_BACK) / 14, 0, 1)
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
