#!/usr/bin/env python3
"""Paints the Drowned Warden's wave (design bible 12.230): one surge, eight frames, at the hero's
grain (two art pixels to a world pixel). A long back that climbs to a crest, a hollow face, a lip
thrown forward, foam torn along the crest, laced down the back and boiling at the foot, and spray
that leaves the lip. It runs to the right; the game mirrors it.

The game's hit box (TidalWave: 28 wide, 40 tall) is what the crest and the face fill: only the low
back trails behind it, and only the lip and loose spray reach past its front.

It also paints the wave's mark (bible 12.231), the low run of foam that shows where the wave will go:
wave_mark.png lies along the water and the stone, wave_mark_climb.png goes up the face of a step.
wave_veil.png is the crest that stands behind it, as high as the wave (bible 12.285), over open air
(12.286). It is the tell's gold, never the water's own colors, and burns up as the wave gathers (12.287).

Run from the repository's root: python3 tools/art/wavegen.py [--sheet OUT.png]   (3x, to look at)"""
import sys

import numpy as np
from PIL import Image, ImageDraw

OUT = "assets/vfx/tidal_wave.png"
MARK, CLIMB = "assets/vfx/wave_mark.png", "assets/vfx/wave_mark_climb.png"
VEIL = "assets/vfx/wave_veil.png"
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


def frame(i):
    phase = i / FRAMES
    turn = 2 * np.pi * phase
    w, h = CELL
    # The crest heaves a little and the lip reaches and falls back, so it is never one stamp slid along.
    pts = smooth(FACE + LIP + BACK)
    bob = np.clip((pts[:, 1] - 14) / 26, 0, 1)
    pts[:, 1] += bob * 0.9 * np.sin(turn)
    pts[:, 0] += bob * np.clip((pts[:, 0] + 6) / 20, 0, 1) * 1.6 * np.sin(turn + 1.2)
    back = (pts[:, 0] < -14) & (pts[:, 1] > 0)
    pts[back, 1] += 1.3 * np.sin(pts[back, 0] * 0.21 + turn) * np.clip(-pts[back, 0] / 40, 0, 1)
    big = Image.new("L", (w * SS, h * SS))
    ImageDraw.Draw(big).polygon([((FOOT[0] + x * D) * SS, (FOOT[1] - y * D) * SS) for x, y in pts], fill=255)
    solid = np.array(big.resize(CELL, Image.BOX)) > 127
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
    top = 1.5 + 0.8 * k + swell * (1.3 + 3.4 * k) + chop * (0.6 + 1.3 * k)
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


# The veil: a row for each step it fills by, VEIL_TALL high with the ground at its foot, repeating along
# its length. The wave stands CREST world pixels high (TidalWave.HEIGHT).
VEIL_LONG, VEIL_TALL, CREST = 512, 88, 40
# Its breakers: (where the lip hangs, how long the back behind it is), in art pixels. None alike.
LIPS = [(58, 58), (104, 46), (196, 92), (246, 50), (330, 84), (372, 42), (452, 80), (512, 60)]


# The tell's gold (Enemy.TELL_TINT, the rim his trident wears), what it burns up to, and its dark underside.
GOLD, HOT, GOLD_DARK = (np.array(c) for c in ((255, 209, 97), (255, 234, 146), (150, 92, 30)))
# How far a lip's barb is thrown ahead of it, and how far it falls, in art pixels and world pixels.
BARB, BARB_FALL = 17, 2.6


# How many flecks of spray fly under its crest, along the whole length, once they have risen to it.
FLECKS = 150


def veil(g):
    """The room the wave will fill, grown to step `g`. Its crest is whole and bright at every step."""
    k = g / (GROWS - 1)
    lit = GOLD + (HOT - GOLD) * k
    ys, xs = np.mgrid[0:VEIL_TALL, 0:VEIL_LONG]
    Y = (VEIL_TALL - ys - 0.5) / D
    n = lambda x, cells, row, seed: noise(x * cells / VEIL_LONG, row, cells, seed)
    flat = np.zeros(xs.shape)
    # Each breaker climbs its back to the wave's height and drops off its lip, the way it goes.
    top = np.zeros(VEIL_LONG)
    for x in range(VEIL_LONG):
        for at, long in LIPS:
            back = (at - x) % VEIL_LONG
            if back < long:
                top[x] = CREST - 5.8 * (back / long) ** 0.62
    top = top[None, :] - 1.1 * n(xs, 60, flat + 1.5, 51)
    depth = top - Y
    # Under the crest there is air: what stands behind it shows through whole, so the warning is never
    # taken for water (12.286). Only flecks of spray fly there, each a short streak thrown the way the
    # wave goes, bright at its head. They rise with the time gone: thick along the line they have come
    # up to, few under it, none over it.
    level = 3 + k * (CREST - 10)
    body = depth > 0
    rgb = np.zeros(xs.shape + (3,))
    alpha = np.zeros(xs.shape, int)
    rng = np.random.default_rng(52)
    for i in range(FLECKS):
        x, high, long = int(rng.random() * VEIL_LONG), rng.random(), int(rng.integers(5, 15))
        front = i % 3 == 0
        y = level - 3.5 * high if front else high * CREST
        row = int(VEIL_TALL - y * D)
        if y > level or not 0 <= row < VEIL_TALL:
            continue
        for back in range(long):
            at = (x - back) % VEIL_LONG
            if body[row, at]:
                gone = back / long
                rgb[row, at] = lit if gone < 0.3 else GOLD
                alpha[row, at] = int((230 if front else 150) * (1 - gone) ** 0.8)
    # The crest: a closed rim of gold, thickest at each lip and heavier as the wave gathers. Each lip
    # throws a barb ahead of it, which says which way the wave will go.
    near_lip = np.zeros(VEIL_LONG)
    for x in range(VEIL_LONG):
        near_lip[x] = max(np.clip(1 - ((at - x) % VEIL_LONG) / 26, 0, 1) for at, long in LIPS)
    torn = n(xs, 90, flat + 4.5, 55)
    rim = 1.0 + 0.5 * k + near_lip[None, :] * (1.2 + 2.4 * torn + 0.8 * k)
    crest = body & (depth < rim)
    for at, long in LIPS:
        for i in range(BARB):
            out = i / (BARB - 1)
            high = CREST - BARB_FALL * out * out
            crest |= (xs == (at + 1 + i) % VEIL_LONG) & (Y < high) & (Y > high - 0.5 - 2.6 * (1 - out) ** 1.3)
        # The drop from the lip to the next back, so the rim never breaks.
        crest |= ((xs == at % VEIL_LONG) | (xs == (at + 1) % VEIL_LONG)) & (Y < CREST - 1) & (Y > CREST - 7)
    # Loose drops off the lips, over the crest and ahead of it.
    rng = np.random.default_rng(58)
    for at, long in LIPS:
        for i in range(6):
            x, y = (at + int(rng.integers(-14, 14))) % VEIL_LONG, CREST + rng.uniform(-1.5, 3.4)
            row = int(VEIL_TALL - y * D)
            if 0 <= row < VEIL_TALL and not body[row, x]:
                crest[row, x] = True
    under = np.roll(crest, 1, 0) & ~crest & body
    rgb[crest] = lit
    alpha = np.where(crest, 255, alpha)
    # A dark seam holds it off pale stone.
    rgb[under] = GOLD_DARK
    alpha = np.where(under, 190, alpha)
    return np.dstack([rgb, alpha]).astype(np.uint8)


def marks():
    return (Image.fromarray(np.vstack([mark(g) for g in range(GROWS)])),
            Image.fromarray(np.hstack([climb(g) for g in range(GROWS)])))


if __name__ == "__main__":
    s = sheet()
    along, up = marks()
    along.save(MARK)
    up.save(CLIMB)
    s.save(OUT)
    Image.fromarray(np.vstack([veil(g) for g in range(GROWS)])).save(VEIL)
    if "--sheet" in sys.argv:
        look = Image.new("RGBA", (CELL[0] * 2, CELL[1] * 4), (40, 42, 62, 255))
        for i in range(FRAMES):
            f = s.crop((i * CELL[0], 0, (i + 1) * CELL[0], CELL[1]))
            look.alpha_composite(f, (i % 2 * CELL[0], i // 2 * CELL[1]))
        look.resize((look.width * 3, look.height * 3), 0).save(sys.argv[sys.argv.index("--sheet") + 1])
