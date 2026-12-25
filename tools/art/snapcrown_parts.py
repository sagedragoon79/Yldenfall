#!/usr/bin/env python3
"""Paints Snapcrown's parts (design bible 8.5 and 12.210): the bulb's jaws at each stage of
opening, its ring of petals, the two great leaves and the crown at its root, and the vine's bud.

Usage: python3 tools/art/snapcrown_parts.py [--sheet OUT.png]

Writes assets/bosses/snapcrown/*.png, two art pixels to a world pixel. `Snapcrown` lays the
parts together each frame; the stem, the vine and the roots are tubes it draws in the same
ramps, since they bend. Each stage of a part is painted for itself, never turned or stretched,
so every pixel sits on the grid and the light stays at the top left. `--sheet` also writes the
parts at 4x to look at.

Colors are the master palette's, but for the petals: it has no rose, and its magenta is the
hero's hair, so the petals have six colors of their own.
"""
import math
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
OUT = os.path.join(ROOT, 'assets', 'bosses', 'snapcrown')

LEAF = ['0d1c12', '1e4825', '2b782c', '49aa36', '74cd51', 'a1d684']
HORN = ['200b09', '542512', '8d4e16', 'cb8d16', 'f0c02e', 'f0dfa8']
PLATE = ['1a100f', '432d23', '6e5135', '9c7f44', 'bea860', 'ddd6bb']
FLESH = ['1f0a11', '501623', '861d25', 'c02a20', 'e55439', 'e68c75']
BONE = ['634a41', 'aa9173', 'd6cec2', 'f7f1de']
ROSE = ['3a1030', '6e1c48', 'a8326a', 'd0508a', 'ec84a8', 'f8bcc4']
INK = '0d1c12'

LIGHT = np.array([-0.5, -0.66, 0.56])
## The jaws: stages from shut to wide, and how far each jaw turns at the widest (degrees).
STAGES = 9
UPPER_TURN, LOWER_TURN = 32.0, 15.0
HEAD_CELL = 176
HINGE = (-36.0, 3.0)
PETAL_FRAMES = 8
LEAF_FRAMES = 6


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


class Canvas:
    """An RGBA picture with a grid of its pixels' centers, measured from `origin`."""

    def __init__(self, w, h, origin):
        self.px = np.zeros((h, w, 4), np.uint8)
        yy, xx = np.mgrid[0:h, 0:w]
        self.x = xx + 0.5 - origin[0]
        self.y = yy + 0.5 - origin[1]

    def ramp(self, mask, ramp, tone):
        """Fills `mask` from a ramp by `tone` (0 dark, 1 light), in flat steps."""
        cols = np.array([rgb(c) for c in ramp])
        i = np.clip((np.broadcast_to(tone, mask.shape) * len(ramp)).astype(int), 0, len(ramp) - 1)
        self.px[mask, :3] = cols[i[mask]]
        self.px[mask, 3] = 255

    def fill(self, mask, color):
        self.px[mask, :3] = rgb(color)
        self.px[mask, 3] = 255

    def ring(self, mask, color=INK):
        """A one-pixel line just outside `mask`."""
        self.fill(grow(mask) & ~mask, color)


def grow(m):
    o = m.copy()
    o[1:] |= m[:-1]
    o[:-1] |= m[1:]
    o[:, 1:] |= m[:, :-1]
    o[:, :-1] |= m[:, 1:]
    return o


def lit(nx, ny, nz):
    n = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-9
    return (nx * LIGHT[0] + ny * LIGHT[1] + nz * LIGHT[2]) / n


def turned(c, deg):
    """The canvas's points as a jaw turned by `deg` (clockwise on screen) sees them, and the turn."""
    a = math.radians(deg)
    dx, dy = c.x - HINGE[0], c.y - HINGE[1]
    ca, sa = math.cos(a), math.sin(a)
    return dx * ca + dy * sa + HINGE[0], -dx * sa + dy * ca + HINGE[1], ca, sa


def tooth(c, x, y, at, length, width, lean, down, dim=0.0):
    t = (y if down else -y) / length
    ok = (t >= -0.15) & (t <= 1.0)
    tt = np.clip(t, 0, 1)
    half = width * 0.5 * (1 - tt) ** 0.75
    d = x - (at + lean * tt * tt)
    m = ok & (np.abs(d) <= half + 0.25)
    c.ring(m, FLESH[0])
    c.ramp(m, BONE, np.clip(0.72 - 0.5 * d / width - 0.25 * (1 - tt) - dim, 0, 0.99))


# --- The bulb ------------------------------------------------------------------------------

def scutes():
    """Seeds of the shell's plates on a unit sphere: a crown row, then a row down its side."""
    out = []
    for lat, lons in ((-78, (0,)), (-46, (-68, -24, 20, 62)), (-17, (-88, -52, -17, 17, 52, 88))):
        for lon in lons:
            a, b = math.radians(lat), math.radians(lon)
            out.append((math.cos(a) * math.sin(b), math.sin(a), math.cos(a) * math.cos(b)))
    return np.array(out)


def upper_jaw(c, deg):
    x, y, ca, sa = turned(c, deg)
    a, h, xc = 47.0, 47.0, 5.0
    u, v = (x - xc) / a, y / h
    front = 1.0 + 0.10 * np.clip(u, 0, 1)
    r2 = np.abs(u) ** 2.3 + np.abs(v * front) ** 2.0
    dome = (y <= 0) & (r2 <= 1)
    hook_t = np.clip((y + 14) / 25.0, 0, 1)
    hook = (y > -14) & (y < 11) & (np.abs(x - (48 + 4 * np.sin(hook_t * 2.4))) <= 6.5 * (1 - hook_t) ** 0.6)
    whole = dome | hook
    # Teeth hang behind the lip.
    for at, ln, w, lean in ((-20, 7, 6, -1), (-10, 9, 6, -1), (0, 8, 6, -2), (10, 13, 7, -2), (20, 10, 7, -2),
                            (30, 16, 8, -3), (40, 10, 7, -3)):
        tooth(c, x, y, at, ln, w, lean, True)
    c.ring(whole)
    # The shell's plates.
    nz = np.sqrt(np.clip(1 - u * u - v * v, 0.02, 1))
    q = np.stack([u, v, nz], -1)
    q /= np.linalg.norm(q, axis=-1, keepdims=True)
    seeds = scutes()
    d = np.linalg.norm(q[..., None, :] - seeds, axis=-1)
    order = np.sort(d, -1)
    who = np.argmin(d, -1)
    edge = order[..., 1] - order[..., 0]
    away = q - seeds[who]
    raised = np.clip(1 - edge / 0.30, 0, 1)[..., None]
    n = q + away * raised * 1.5
    # Back into the screen's frame, so the light stays where it is as the jaw turns.
    sx, sy = n[..., 0] * ca - n[..., 1] * sa, n[..., 0] * sa + n[..., 1] * ca
    tone = 0.29 + 0.50 * lit(sx, sy, n[..., 2])
    tone += (np.modf(np.sin(who * 12.9898) * 43758.5)[0]) * 0.05
    tone -= 0.09 * ((order[..., 0] * 21).astype(int) % 3 == 2)
    c.ramp(dome, PLATE, np.clip(tone, 0.17, 0.99))
    groove = dome & (edge < 0.075)
    c.ramp(groove, LEAF, np.clip(tone * 0.62, 0.05, 0.5))
    # The rim: a flange of small plates, turned up, and the horn lip under it.
    lip_top = -6.0
    flange = dome & (y > -14) & (y <= lip_top)
    k = (x + 200) % 11.0
    ft = 0.72 - 0.42 * (y + 14) / 8.0 - 0.18 * (k > 7) + 0.10 * (k < 3)
    c.ramp(flange, LEAF, np.clip(ft, 0.17, 0.85))
    c.fill(flange & ((k < 1.0) | (y < -13)), LEAF[0])
    lip = dome & (y > lip_top)
    lt = 0.78 - 0.55 * (y - lip_top) / 6.0 - 0.14 * np.clip(u, -1, 1)
    c.ramp(lip, HORN, np.clip(lt, 0.17, 0.95))
    c.fill(lip & (y < lip_top + 1), HORN[0])
    ht = 0.70 - 0.05 * (x - 48) - 0.35 * hook_t
    c.ramp(hook, HORN, np.clip(ht, 0.17, 0.95))
    # The eye, under a brow of horn.
    ex, ey = x - 27, y + 21
    socket = (ex / 10.0) ** 2 + (ey / 7.5) ** 2 <= 1
    c.fill(socket, PLATE[0])
    eye = (ex / 7.6) ** 2 + (ey / 5.4) ** 2 <= 1
    c.ramp(eye, HORN, 0.86 - 0.045 * np.hypot(ex + 1, ey + 1) - 0.03 * ey)
    c.fill(eye & (np.abs(ex - 1.5) <= 1.6 * (1 - (ey / 6.5) ** 2)), FLESH[0])
    c.fill((np.abs(ex + 2) <= 1) & (np.abs(ey - 0.5) <= 1), BONE[3])
    slope = ey + 4.2 - 0.42 * ex
    brow = (slope <= 0) & (slope >= -5.0 + 0.02 * ex * ex) & (np.abs(ex) <= 13)
    c.ring(brow, PLATE[0])
    c.ramp(brow, LEAF, 0.40 - 0.09 * (slope + 1.5))


def lower_jaw(c, deg):
    x, y, ca, sa = turned(c, deg)
    a, h, xc = 45.0, 25.0, 3.0
    u, v = (x - xc) / a, y / h
    pod = (y >= 0) & (np.abs(u) ** 2.4 + np.abs(v) ** 2.0 <= 1)
    for at, ln, w, lean in ((-14, 7, 6, 1), (-4, 9, 6, 1), (6, 8, 6, 1), (15, 13, 7, 0), (25, 9, 6, -1), (35, 14, 8, -2)):
        tooth(c, x, y, at, ln, w, lean, False)
    c.ring(pod)
    nz = np.sqrt(np.clip(1 - u * u - v * v, 0.02, 1))
    # Pleats run from the hinge to the chin, as on a fly-trap's pod.
    lon = np.arctan2(v, nz)
    pleat = np.sin(lon * 11.0)
    ny = v + 0.42 * pleat
    sx, sy = u * ca - ny * sa, u * sa + ny * ca
    tone = 0.40 + 0.44 * lit(sx, sy, nz)
    c.ramp(pod, LEAF, np.clip(tone, 0.17, 0.92))
    spots = pod & (y > 9) & (np.sin(x * 0.55 + np.sin(y * 0.4) * 2) * np.sin(y * 0.8 + x * 0.12) > 0.80)
    c.ramp(spots, ROSE, np.clip(tone * 0.75, 0.17, 0.6))
    lip = pod & (y < 6)
    c.ramp(lip, HORN, np.clip(0.80 - 0.09 * y - 0.14 * u, 0.17, 0.95))
    c.fill(pod & (y >= 6) & (y < 7), LEAF[0])


def maw(c, up, low):
    """What shows between the jaws: the throat, its folds, the far teeth and the tongue."""
    xu, yu, _, _ = turned(c, -up)
    xl, yl, _, _ = turned(c, low)
    dx, dy = c.x - HINGE[0], c.y - HINGE[1]
    r = np.hypot(dx, dy)
    ang = np.degrees(np.arctan2(dy, dx))
    mid = (low - up) * 0.5
    span = max(1.0, (up + low) * 0.5)
    across = np.clip((ang - mid) / span, -1, 1)
    reach = 78.0 - 16.0 * (1 - across ** 2)
    hole = (yu > -3) & (yl < 3) & (dx > -4) & (r <= reach)
    if not hole.any():
        return
    c.ring(hole)
    tone = 0.10 + 0.34 * np.abs(across) ** 1.6 + 0.20 * np.clip((r - 34) / 44, 0, 1)
    tone += 0.10 * (np.sin(r * 0.62 + across * across * 2.6) > 0.35)
    tone -= 0.30 * np.exp(-((r - 26) / 15.0) ** 2 - (across / 0.6) ** 2)
    c.ramp(hole, FLESH, np.clip(tone, 0, 0.62))
    if up + low < 14:
        return
    # The far row of teeth, in the mouth's own shade.
    for at, ln in ((-2, 6), (9, 8), (21, 9), (33, 9)):
        tooth(c, xu, yu, at + 4, ln, 6, -2, True, 0.42)
        tooth(c, xl, yl, at + 2, ln, 6, 0, False, 0.42)
    # The tongue lies on the lower jaw and lifts at its tip.
    wide = (up + low) / (UPPER_TURN + LOWER_TURN)
    s = np.clip((xl + 14) / 54.0, 0, 1)
    line = -3.5 - 3.0 * np.sin(s * math.pi) - 11.0 * wide * s ** 3
    half = 6.2 * np.sqrt(np.clip(1 - (2 * s - 0.86) ** 4, 0, 1)) * (1 - 0.35 * s)
    tongue = (xl > -14) & (xl < 40) & (np.abs(yl - line) <= half)
    c.ring(tongue, FLESH[0])
    e = (yl - line) / np.maximum(half, 1)
    c.ramp(tongue, ROSE, np.clip(0.56 - 0.30 * e, 0.17, 0.80))
    c.fill(tongue & (np.abs(e + 0.12) < 0.12) & (s < 0.8), ROSE[1])


def sepals(c):
    """Green sepals clasp the hinge, where the stem comes in behind the head."""
    for ang, ln, w in ((-128, 30, 8), (112, 27, 8), (-62, 34, 8), (38, 31, 8), (-12, 27, 9)):
        blade(c, HINGE[0] - 5, HINGE[1], ang, ln, w, 0.004 * (1 if ang < 0 else -1), LEAF, 0.40, 0.20)


def blade(c, cx, cy, deg, length, width, curl, ramp, base, rise, shade=0.0, blunt=0.62):
    """A petal or a leaf: a pointed blade from (cx, cy), cupped along a midrib, paler to its tip."""
    a = math.radians(deg)
    dx, dy = c.x - cx, c.y - cy
    s = dx * math.cos(a) + dy * math.sin(a)
    t = -dx * math.sin(a) + dy * math.cos(a)
    t = t - curl * s * s
    k = np.clip(s / length, 0, 1)
    half = width * np.sin(math.pi * np.clip(k, 0.0, 1) ** blunt) ** 0.8 + width * 0.35 * (1 - k)
    m = (s >= 0) & (s <= length) & (np.abs(t) <= half)
    c.ring(m, ramp[0])
    e = t / np.maximum(half, 0.8)
    # The two halves of the blade face apart, so one of them is always in shade.
    nx, ny = -math.sin(a), math.cos(a)
    side = np.where(t < 0, -1.0, 1.0)
    face = (nx * LIGHT[0] + ny * LIGHT[1]) * side
    tone = base + rise * k + 0.17 * face - shade
    tone += 0.12 * (np.abs(e) > 0.78) * (face > 0)
    vein = np.abs(((s - np.abs(t) * 1.1) % 9.0) - 4.5) < 0.6
    tone -= 0.10 * (vein & (np.abs(e) < 0.8) & (k > 0.15) & (k < 0.9))
    c.ramp(m, ramp, np.clip(tone, 0.17, 0.97))
    c.ramp(m & (np.abs(t) < 0.6) & (k < 0.88), ramp, np.clip(tone - 0.17, 0.17, 0.9))


def head_frame(i):
    c = Canvas(HEAD_CELL, HEAD_CELL, (HEAD_CELL / 2, HEAD_CELL / 2))
    k = i / (STAGES - 1)
    up, low = UPPER_TURN * k, LOWER_TURN * k
    if i:
        maw(c, up, low)
    lower_jaw(c, low)
    upper_jaw(c, -up)
    sepals(c)
    return c.px


def petal_frame(i, flaring):
    c = Canvas(HEAD_CELL, HEAD_CELL, (HEAD_CELL / 2, HEAD_CELL / 2))
    k = i / (PETAL_FRAMES - 1) if flaring else 0.0
    turn = 40.0 * k * k
    for row in (1, 0):
        for j in range(8):
            deg = 45.0 * j + 22.5 * row + 11 + turn
            wave = 0.0 if flaring else math.sin(math.tau * i / PETAL_FRAMES + j * 1.9 + row)
            uneven = (3.0, -2.0, 1.0, -4.0, 2.0, -1.0, 4.0, 0.0)[j]
            blade(c, -8, 0, deg + wave * 2.2, (62 if row else 66) + uneven + wave * 1.4 + 13 * k, 13.5 + 2.5 * k,
                  0.0035 * (1 if j % 2 else -1) + wave * 0.0008, ROSE, 0.20, 0.52, 0.18 * row)
    return c.px


# --- The root ------------------------------------------------------------------------------

LEAF_CELL = (112, 64)


def leaf_frame(i):
    """The right-hand leaf, from its stalk at the bottom left; it bows over at the tip."""
    w, h = LEAF_CELL
    c = Canvas(w, h, (6, h - 2))
    lift = 2.2 * math.sin(math.tau * i / LEAF_FRAMES)
    s = np.clip(c.x / 98.0, 0, 1)
    line = -46.0 * np.sin(s * 2.15) ** 1.0 * (0.72 + 0.28 * s) - lift * s + 2.0
    half = 18.0 * np.sin(math.pi * s ** 0.72) ** 0.85 + 2.6 * (1 - s)
    notch = 1.8 * ((c.x % 13) > 10)
    t = c.y - line
    m = (c.x >= 0) & (c.x <= 98) & (t <= half * 0.72 - notch) & (t >= -half * 0.55)
    c.ring(m)
    over = t < 0
    tone = np.where(over, 0.72 - 0.30 * s, 0.42 - 0.22 * s)
    vein = np.abs(((c.x - np.abs(t) * 1.3) % 13.0) - 6.0) < 0.7
    tone = tone - 0.17 * (vein & (np.abs(t) > 1))
    tone = tone + 0.14 * (t < -half * 0.55 + 1.6)
    c.ramp(m, LEAF, np.clip(tone, 0.17, 0.95))
    c.fill(m & (np.abs(t) < 0.9) & (s < 0.94), LEAF[5])
    c.fill(m & (t >= 0.9) & (t < 1.9) & (s < 0.94), LEAF[1])
    return c.px


CROWN_CELL = (72, 56)


def crown():
    """The root's crown: a knot of fluted wood the stem grows from, mossed on top."""
    w, h = CROWN_CELL
    c = Canvas(w, h, (w / 2, h - 8))
    for cx, r, ry in ((-19, 12, 15), (20, 11, 13), (-7, 13, 27), (9, 12, 24)):
        u, v = (c.x - cx) / r, c.y / ry
        m = (np.abs(u) ** 2 * (1 - 0.35 * np.clip(c.y + ry, 0, ry) / ry) + v * v <= 1) & (c.y <= 4)
        c.ring(m, PLATE[0])
        nz = np.sqrt(np.clip(1 - u * u - v * v, 0.02, 1))
        flute = 0.75 * np.sin((c.x - cx) * 0.95 + np.sin(c.y * 0.22 + cx) * 1.6)
        tone = 0.24 + 0.46 * lit(u + flute, v * 0.6, nz)
        c.ramp(m, PLATE, np.clip(tone, 0.05, 0.80))
        moss = m & (c.y < -ry * (0.62 + 0.10 * np.sin(c.x * 1.3 + cx) + 0.06 * np.sin(c.x * 0.5)))
        c.ramp(moss, LEAF, np.clip(tone + 0.14, 0.17, 0.80))
    return c.px


BUD_CELL = 32


def bud_frame(i, bright):
    """The vine's bud, shut and swelling through its tell (0 to 3), then burst open on its thorn (4)."""
    c = Canvas(BUD_CELL, BUD_CELL, (BUD_CELL / 2, BUD_CELL / 2))
    lift = 0.17 if bright else 0.0
    if i == 4:
        for deg in (150, 210, 105, 255, 60, 300):
            blade(c, -2, 0, deg, 12, 4, 0, ROSE, 0.35 + lift, 0.4)
        t = np.clip((c.x + 2) / 15.0, 0, 1)
        m = (c.x >= -2) & (c.x <= 13) & (np.abs(c.y) <= 4.5 * (1 - t) ** 0.8)
        c.ring(m, FLESH[0])
        c.ramp(m, BONE, np.clip(0.62 - 0.09 * c.y, 0, 0.99))
        return c.px
    r = 5.0 + 1.3 * i
    u, v = c.x / r, (c.y + 1) / (r * 1.25)
    m = np.abs(u) ** (2 - 0.5 * (v < 0)) + v * v <= 1
    c.ring(m, ROSE[0])
    nz = np.sqrt(np.clip(1 - u * u - v * v, 0.02, 1))
    fold = np.abs((c.x + c.y * 0.45) % 6.0 - 3.0) < 0.6
    c.ramp(m, ROSE, np.clip(0.44 + lift + 0.40 * lit(u, v, nz) - 0.18 * fold, 0.17, 0.97))
    cup = m & (v > 0.30 + 0.25 * np.abs(((c.x + 32) % 5) - 2.5) / 2.5)
    c.ramp(cup, LEAF, np.clip(0.40 + lift + 0.35 * lit(u, v, nz), 0.17, 0.9))
    return c.px


def relined(px, ink, ramps):
    """A figure's lines in its own colors (design bible 12.217). `ink` lines every part, and a
    black line round each feather and plate reads as a sticker's. A line inside the figure takes
    the deep tone of the paint it borders, two steps under it; the contour stays ink, but for the
    side that faces the light, which takes the deep tone too."""
    where = {}
    for ramp in ramps:
        for i, h in enumerate(ramp):
            where.setdefault(rgb(h), (ramp, i))
    out = px.copy()
    h, w = px.shape[:2]
    solid = np.pad(px[..., 3] > 0, 1)
    line = np.all(px[..., :3] == rgb(ink), -1) & (px[..., 3] > 0)
    for y, x in zip(*np.nonzero(line)):
        up, left = solid[y, x + 1], solid[y + 1, x]
        down, right = solid[y + 2, x + 1], solid[y + 1, x + 2]
        if not (down and right) and (up or left):
            continue
        best = None
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                j, i = y + dy, x + dx
                if 0 <= j < h and 0 <= i < w and px[j, i, 3] and not line[j, i]:
                    hit = where.get(tuple(int(v) for v in px[j, i, :3]))
                    if hit and (best is None or hit[1] < best[1]):
                        best = hit
        if best:
            out[y, x, :3] = rgb(best[0][max(1, best[1] - 2)])
    return out


def strip(frames, columns=8):
    h, w = frames[0].shape[:2]
    rows = -(-len(frames) // columns)
    out = np.zeros((rows * h, min(columns, len(frames)) * w, 4), np.uint8)
    for i, f in enumerate(frames):
        out[i // columns * h:i // columns * h + h, i % columns * w:i % columns * w + w] = f
    return Image.fromarray(out)


def build():
    def lined(px):
        return relined(px, INK, (LEAF, HORN, PLATE, FLESH, BONE, ROSE))
    return {
        'jaws': strip([lined(head_frame(i)) for i in range(STAGES)], 5),
        'petals': strip([lined(petal_frame(i, f)) for f in (False, True) for i in range(PETAL_FRAMES)]),
        'leaf': strip([lined(leaf_frame(i)) for i in range(LEAF_FRAMES)]),
        'crown': Image.fromarray(lined(crown())),
        'bud': strip([lined(bud_frame(i, b)) for b in (False, True) for i in range(5)], 5),
    }


def main():
    os.makedirs(OUT, exist_ok=True)
    parts = build()
    for name, img in parts.items():
        img.save(os.path.join(OUT, name + '.png'))
    if '--sheet' in sys.argv:
        ground = (92, 122, 104, 255)
        cell = HEAD_CELL
        sheet = Image.new('RGBA', (cell * 3, cell * 2 + 64), ground)
        for i, stage in enumerate((0, 4, 8)):
            box = lambda n, cols: (n % cols * cell, n // cols * cell, (n % cols + 1) * cell, (n // cols + 1) * cell)
            sheet.alpha_composite(parts['petals'].crop(box((0, 3, 5)[i], 8)), (i * cell, 0))
            sheet.alpha_composite(parts['jaws'].crop(box(stage, 5)), (i * cell, 0))
        sheet.alpha_composite(parts['petals'].crop((7 * cell, cell, 8 * cell, 2 * cell)), (0, cell))
        sheet.alpha_composite(parts['jaws'].crop((2 * cell, 0, 3 * cell, cell)), (0, cell))
        sheet.alpha_composite(parts['leaf'].crop((0, 0, *LEAF_CELL)), (cell + 80, cell + 40))
        sheet.alpha_composite(parts['crown'], (cell + 30, cell + 60))
        sheet.alpha_composite(parts['bud'], (cell + 10, cell + 120))
        sheet = sheet.resize((sheet.width * 4, sheet.height * 4), Image.NEAREST)
        sheet.convert('RGB').save(sys.argv[sys.argv.index('--sheet') + 1])


if __name__ == '__main__':
    main()
