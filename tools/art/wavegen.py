#!/usr/bin/env python3
"""Paints the Drowned Warden's wave (design bible 12.230): one surge, eight frames, at the hero's
grain (two art pixels to a world pixel). A long back that climbs to a crest, a hollow face, a lip
thrown forward, foam torn along the crest, laced down the back and boiling at the foot, and spray
that leaves the lip. It runs to the right; the game mirrors it.

The game's hit box (TidalWave: 28 wide, 40 tall) is what the crest and the face fill: only the low
back trails behind it, and only the lip and loose spray reach past its front.

Run from the repository's root: python3 tools/art/wavegen.py [--sheet OUT.png]   (3x, to look at)"""
import sys

import numpy as np
from PIL import Image, ImageDraw

OUT = "assets/vfx/tidal_wave.png"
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


if __name__ == "__main__":
    s = sheet()
    s.save(OUT)
    if "--sheet" in sys.argv:
        look = Image.new("RGBA", (CELL[0] * 2, CELL[1] * 4), (40, 42, 62, 255))
        for i in range(FRAMES):
            f = s.crop((i * CELL[0], 0, (i + 1) * CELL[0], CELL[1]))
            look.alpha_composite(f, (i % 2 * CELL[0], i // 2 * CELL[1]))
        look.resize((look.width * 3, look.height * 3), 0).save(sys.argv[sys.argv.index("--sheet") + 1])
