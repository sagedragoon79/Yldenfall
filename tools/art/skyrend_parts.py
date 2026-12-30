#!/usr/bin/env python3
"""Paints Skyrend's parts (design bible 8.6 and 12.216): the storm roc's body in each pose the
fight holds it in, and its two wings through a wingbeat, flung wide, swept back and fallen.

Usage: python3 tools/art/skyrend_parts.py [--sheet OUT.png]

Writes assets/bosses/skyrend/*.png, two art pixels to a world pixel. `Skyrend` lays the far
wing, the body and the near wing over one another each frame. Every pose is painted for itself,
never turned or stretched, so every pixel sits on the grid and the light stays at the top left.
`--sheet` also writes the poses put together, at 2x, to look at.

Angles are in degrees on the screen: 0 is ahead (the roc faces right), 90 down, 180 behind it,
270 up. All colors are the master palette's.
"""
import math
import os
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image

from snapcrown_parts import Canvas, lit, relined, strip, LIGHT

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
OUT = os.path.join(ROOT, 'assets', 'bosses', 'skyrend')

STORM = ['0d131c', '1e3148', '2b5278', '3677aa', '51a5cd', '84cbd6']
QUILL = ['120f19', '2c2541', '44386b', '5d4997', '8265b8', 'af92c9']
CLOUD = ['2f2c3a', '4a465d', '645e82', '867ba2', 'aca1ba', 'cec5d3', 'ece8ed']
CREAM = ['634a41', '8a6e56', 'aa9173', 'c0b09b', 'd6cec2', 'eeebe7']
GOLD = ['200b09', '542512', '8d4e16', 'cb8d16', 'f0c02e', 'edce6e']
MOUTH = ['1f0a11', '501623', '861d25', 'c02a20']
INK = '120f19'
EYE = 'e2f3ef'

BODY_CELL = (288, 256)
BODY_AT = (146, 126)
WING_CELL = (368, 392)
WING_AT = (212, 212)
## The wing's cells: BEATS from high to low, then flung wide, swept back, fallen, and poised to stoop (two, trembling).
BEATS = 9
CELLS = BEATS + 5


def polar(deg, r):
    a = math.radians(deg)
    return np.array([math.cos(a) * r, math.sin(a) * r])


def feather(c, root, deg, length, width, ramp, base, rise=0.18, curl=0.0, tip=0.0, shade=0.0, under=0.0, slot=0.0):
    """A flight feather: a long vane with a round tip, one side lit, a nick or two in its edge.
    `tip` lightens its end, `under` is how much of its root the row above lies on (dark where it
    comes out), and `slot` narrows its outer half, so the hand's feathers stand apart like fingers."""
    a = math.radians(deg)
    dx, dy = c.x - root[0], c.y - root[1]
    s = dx * math.cos(a) + dy * math.sin(a)
    t = -dx * math.sin(a) + dy * math.cos(a) - curl * s * s
    k = np.clip(s / length, 0, 1)
    half = width * (0.55 + 0.45 * np.clip(k * 2.2, 0, 1)) * np.sqrt(np.clip(1 - np.clip((k - 0.72) / 0.28, 0, 1) ** 2, 0, 1))
    half = half * (1 - slot * np.clip((k - 0.42) / 0.2, 0, 1))
    nick = ((s + 3 * abs(root[0])) % 37.0 < 1.6) & (k > 0.45)
    m = (s >= 0) & (s <= length) & (np.abs(t) <= half - 1.8 * nick)
    c.ring(m, INK)
    side = np.where(t < 0, -1.0, 1.0)
    face = (-math.sin(a) * LIGHT[0] + math.cos(a) * LIGHT[1]) * side
    # Two flat halves and a shaft: finer lines than these beat against each other over a whole wing.
    tone = base + rise * k + 0.13 * np.sign(face) * (np.abs(face) > 0.12) - shade
    tone += tip * np.clip((k - 0.74) / 0.1, 0, 1)
    if under:
        tone -= 0.24 * np.clip(1 - (k - under) / 0.16, 0, 1)
    c.ramp(m, ramp, np.clip(tone, 0.17, 0.97))


def billow(c, lumps, shade=0.0):
    """A bank of cloud: lumps (x, y, r) modelled as one mass, crowns lit and the underside in rain."""
    whole = np.zeros(c.x.shape, bool)
    for x, y, r in lumps:
        whole |= (c.x - x) ** 2 + (c.y - y) ** 2 <= r * r
    c.ring(whole, INK)
    # How deep each point lies under the bank's own upper edge, on the way to the light.
    deep = np.zeros(c.x.shape)
    seen = whole.copy()
    for step in range(1, 25):
        moved = np.zeros_like(whole)
        dx, dy = int(round(step * 0.55)), int(round(step * 0.83))
        moved[dy:, dx:] = whole[:whole.shape[0] - dy, :whole.shape[1] - dx]
        seen &= moved
        deep += seen
    top = np.full(c.x.shape, -1e9)
    tone = np.zeros(c.x.shape)
    for i, (x, y, r) in enumerate(lumps):
        # Each lump's edge is broken into smaller puffs.
        a = np.arctan2(c.y - y, c.x - x)
        rr = r * (1 + 0.07 * np.sin(a * 5 + i * 2.1) + 0.04 * np.sin(a * 9 + i))
        u, v = (c.x - x) / rr, (c.y - y) / rr
        d2 = u * u + v * v
        nz = np.sqrt(np.clip(1 - d2, 0.0, 1))
        height = nz * r + i * 1.6
        here = (d2 <= 1) & (height > top)
        top = np.where(here, height, top)
        tone = np.where(here, 0.24 * lit(u, v, nz * 0.5) - 0.10 * (v > 0.55), tone)
    tone = 0.74 + tone - 0.024 * deep
    c.ramp(whole, CLOUD, np.clip(tone - shade, 0.02, 0.98))


# --- The wings -------------------------------------------------------------------------------

## arm, forearm: angle and length; prim, sec: the first and last feather's angle and length.
KEYS = {
    'up': dict(arm=(232, 34), fore=(268, 48), prim=(262, 104, 206, 82), sec=(200, 78, 184, 62)),
    'mid': dict(arm=(212, 32), fore=(196, 48), prim=(188, 112, 146, 82), sec=(140, 70, 122, 52)),
    'low': dict(arm=(168, 28), fore=(112, 46), prim=(98, 104, 150, 80), sec=(156, 70, 172, 58)),
    'wide': dict(arm=(244, 38), fore=(286, 52), prim=(284, 104, 204, 94), sec=(200, 90, 178, 74)),
    'ahead': dict(arm=(290, 36), fore=(312, 54), prim=(318, 102, 236, 88), sec=(228, 84, 206, 66)),
    'swept': dict(arm=(262, 30), fore=(226, 44), prim=(236, 124, 212, 98), sec=(208, 86, 200, 66)),
    'poised': dict(arm=(222, 42), fore=(306, 48), prim=(196, 138, 168, 104), sec=(162, 82, 148, 62)),
    # The far wing stands up and ahead of the near one, so open sky lies between the two.
    'poised_far': dict(arm=(290, 38), fore=(330, 54), prim=(262, 112, 234, 92), sec=(226, 80, 208, 60)),
    'fallen': dict(arm=(200, 34), fore=(158, 46), prim=(166, 112, 184, 88), sec=(178, 74, 170, 60)),
}


def mix(a, b, k):
    return {n: tuple(p + (q - p) * k for p, q in zip(a[n], b[n])) for n in a}


def wing_pose(i, far):
    if i < BEATS:
        k = i / (BEATS - 1) * 2
        p = mix(KEYS['up'], KEYS['mid'], k) if k <= 1 else mix(KEYS['mid'], KEYS['low'], k - 1)
        # As the wing turns over it is seen edge on: its feathers close up, but never to a line.
        for n in ('prim', 'sec'):
            lead, a, inner, b = p[n]
            if abs(lead - inner) < 18:
                p[n] = (lead, a, lead + math.copysign(18, inner - lead), b)
        return p
    if i >= BEATS + 3:
        # Cocked for the stoop: the wrists thrown up, the near blades folded back over it, the far ones up behind its head.
        p, by = KEYS['poised_far' if far else 'poised'], (i - BEATS - 3) * 4
        return {n: tuple(v + (by if j % 2 == 0 else 0) for j, v in enumerate(q)) for n, q in p.items()}
    return KEYS[('ahead' if far else 'wide', 'swept', 'fallen')[i - BEATS]]


def wing(i, far):
    """One wing as one mass in three values: the arm pale, its coverts blue, its blades dark."""
    c = Canvas(*WING_CELL, WING_AT)
    p = wing_pose(i, far)
    shade = 0.20 if far else 0.0
    elbow = polar(*p['arm'])
    wrist = elbow + polar(*p['fore'])
    hand = wrist + polar(p['prim'][0], 20)

    def along(k):
        """Where a feather at `k` is rooted (0 at the shoulder, 1 at the hand), its angle and its length."""
        if k < 0.55:
            q = k / 0.55
            root = elbow * min(1.0, 0.15 + 1.5 * q) + (wrist - elbow) * max(0.0, (q - 0.4) / 0.6)
            return root, p['sec'][2] + (p['sec'][0] - p['sec'][2]) * q, p['sec'][3] + (p['sec'][1] - p['sec'][3]) * q
        q = (k - 0.55) / 0.45
        return (wrist + (hand - wrist) * q, p['prim'][2] + (p['prim'][0] - p['prim'][2]) * q,
                p['prim'][3] + (p['prim'][1] - p['prim'][3]) * math.sin(q * 1.9) / math.sin(1.9 * 0.83))
    # The blades, the innermost first, so each outer one lies on the one inside it: seven along the
    # forearm in one dark mass, and seven from the hand, longer, apart at their ends like fingers.
    for j in range(7):
        root, a, ln = along(0.55 * j / 6)
        feather(c, root, a, ln + (3, -2, 2, -3, 1, 0, 2)[j], 10.0, QUILL, 0.20 + 0.010 * j, 0.10, 0.0008, 0.0, shade, 0.60)
    for j in range(7):
        root, a, ln = along(0.55 + 0.45 * (j + 0.4) / 6.4)
        feather(c, root, a, ln, 9.5, QUILL, 0.26 + 0.022 * j, 0.14, 0.0006, 0.16, shade, 0.56, 0.30)
    # Three rows of coverts, each half as long as the row it lies on and a step lighter.
    for reach, n, wide, base in ((0.60, 12, 9.5, 0.24), (0.42, 13, 8.5, 0.38), (0.27, 14, 7.5, 0.52)):
        for j in range(n):
            root, a, ln = along(j / (n - 1))
            feather(c, root, a, ln * reach + (j * 7 % 4), wide, STORM, base, 0.10, 0.0, 0.0, shade, 0.60 if reach > 0.3 else 0.0)
    # A last short row in the arm's own storm grey, so the pale of the arm ends in feathers.
    for j in range(13):
        root, a, ln = along(j / 13)
        feather(c, root, a, ln * 0.10 + 19 + (j * 5 % 4), 7.0, CLOUD, 0.26, 0.16, 0.0, 0.0, shade * 0.9)
    # The arm over them: a heavy shoulder that tapers through the elbow and the wrist to the hand,
    # one bank of storm cloud laid in lapped plumes. (Lumps along the bones read as beads on a string.)
    back = polar((p['prim'][2] + p['sec'][0]) / 2, 1)
    bend = elbow + back * 3
    arm = ((*(back * 3), 19.0), (*(bend * 0.55), 18.0), (*bend, 14.0), (*(bend + (wrist - bend) * 0.5), 11.0), (*wrist, 8.5), (*hand, 3.5))
    best, run, across, radius, ux, uy = limb(c, arm, True)
    lap = best + 0.05 * np.sin(run * 0.55) * (best > 0.7)
    m = lap <= 1
    c.ring(m, INK)
    nz = np.sqrt(np.clip(1 - np.clip(best, 0, 1) ** 2, 0.02, 1))
    v, edge = scales(run, across, 11.0, 0.62)
    tone = 0.38 + 0.52 * lit(ux, uy, nz * 0.8) + 0.12 * (v - 0.5) - 0.17 * edge - shade * 0.9
    # The shoulder is the back's own blue, which gives way to the grey plume by plume.
    blue = run + 5.0 * (v - 0.5) + 6.0 * across < 17
    c.ramp(m & blue, STORM, np.clip(tone - 0.06, 0.17, 0.97))
    c.ramp(m & ~blue, CLOUD, np.clip(tone, 0.02, 0.98))
    return c.px


# --- The body --------------------------------------------------------------------------------

POSES = {
    # spine: x, y, radius from the crown to the rump; head: angle, how far the beak gapes.
    'fly': dict(pitch=-6, spine=((50, -34, 13), (40, -24, 15), (24, -8, 22), (2, 2, 27), (-22, 6, 22), (-46, 8, 12)),
                head=4, gape=0, crest=0, legs='tucked'),
    'cry': dict(pitch=-20, spine=((56, -30, 13), (44, -22, 15), (25, -8, 23), (2, 2, 28), (-22, 6, 22), (-46, 8, 12)),
                head=22, gape=26, crest=-26, legs='tucked'),
    'dive': dict(pitch=56, spine=((60, -14, 13), (47, -10, 15), (26, -4, 21), (2, 0, 25), (-22, 2, 20), (-46, 2, 11)),
                 head=-12, gape=14, crest=12, legs='struck'),
    # Hung over its mark, its head bent to it and its talons reaching down.
    'aim': dict(pitch=14, spine=((58, -10, 13), (47, -14, 15), (28, -8, 22), (2, 0, 27), (-22, 4, 22), (-46, 6, 12)),
                head=30, gape=20, crest=-18, legs='struck'),
    'down': dict(pitch=0, spine=((68, 25, 13), (54, 25, 14), (30, 22, 20), (4, 24, 27), (-22, 28, 22), (-46, 34, 13)),
                 head=5, gape=8, crest=22, legs='none'),
}
FRAMES = (('fly', 0), ('fly', 1), ('fly', 2), ('fly', 3), ('cry', 0), ('cry', 2), ('dive', 0), ('dive', 2),
          ('down', 0), ('down', 2), ('aim', 0), ('aim', 2))


def spun(x, y, deg):
    a = math.radians(deg)
    return np.array([x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a)])


def limb(c, pts, cap=False):
    """Every point's place on a limb of (x, y, r): how far along it is, how far across (-1 to 1),
    the limb's radius there and the way it runs. `cap` runs `along` on past its first end."""
    best = np.full(c.x.shape, 1e9)
    along, across, radius = np.zeros(c.x.shape), np.zeros(c.x.shape), np.ones(c.x.shape)
    ux, uy = np.zeros(c.x.shape), np.zeros(c.x.shape)
    run = 0.0
    for (x0, y0, r0), (x1, y1, r1) in zip(pts, pts[1:]):
        d = np.array([x1 - x0, y1 - y0])
        ln = max(1e-6, math.hypot(*d))
        d = d / ln
        s = np.clip((c.x - x0) * d[0] + (c.y - y0) * d[1], 0, ln)
        r = r0 + (r1 - r0) * s / ln
        px, py = c.x - x0 - d[0] * s, c.y - y0 - d[1] * s
        dist = np.hypot(px, py) / r
        here = dist < best
        best = np.where(here, dist, best)
        past = np.minimum((c.x - x0) * d[0] + (c.y - y0) * d[1], 0) if cap and run == 0 else 0
        along = np.where(here, run + s + past, along)
        across = np.where(here, dist * np.sign(-px * d[1] + py * d[0]), across)
        radius = np.where(here, r, radius)
        ux, uy = np.where(here, px / r, ux), np.where(here, py / r, uy)
        run += ln
    return best, along, across, radius, ux, uy


def scales(along, across, row=8.0, wide=0.34):
    """Lapped feathers over a limb: 0 at each one's root to 1 at its tip, and its edge."""
    arc = np.arcsin(np.clip(across, -1, 1))
    lane = np.floor((along + 40) / row)
    u = (arc / wide + 0.5 * (lane % 2)) % 1.0 - 0.5
    v = ((along + 40) % row) / row - 1.4 * u * u
    v = np.where(v < 0, v + 1.0, v)
    return v, v > 0.86


def plumage(c, pts, ramp_of, base):
    best, along, across, radius, ux, uy = limb(c, pts)
    m = best <= 1
    c.ring(m, INK)
    nz = np.sqrt(np.clip(1 - np.clip(best, 0, 1) ** 2, 0.02, 1))
    v, edge = scales(along, across)
    tone = base + 0.46 * lit(ux, uy, nz * 0.8) + 0.13 * (v - 0.5)
    tone = np.where(edge, tone - 0.15, tone)
    for ramp, where in ramp_of(along, across):
        c.ramp(m & where, ramp, np.clip(tone + (0.18 if ramp is CREAM else 0.0), 0.17, 0.97))
    return m


def foot(c, at, deg, spread, size=1.0):
    """A talon: three toes of gold scale, each ending in a black hook."""
    for off in (-spread, spread, 0):
        a = deg + off
        knuckle = at + polar(a, 9 * size)
        tip = knuckle + polar(a + (24 if off <= 0 else -10), 8 * size)
        best, along, _, _, ux, uy = limb(c, ((at[0], at[1], 3.4 * size), (*knuckle, 3.2 * size), (*tip, 2.4 * size)))
        m = best <= 1
        c.ring(m, GOLD[0])
        nz = np.sqrt(np.clip(1 - np.clip(best, 0, 1) ** 2, 0.02, 1))
        c.ramp(m, GOLD, np.clip(0.42 + 0.46 * lit(ux, uy, nz) - 0.14 * (along % 4 < 1), 0.17, 0.95))
        claw = tip + polar(a + 46, 8 * size)
        best = limb(c, ((*tip, 2.6 * size), (*((tip + claw) / 2 + polar(a, 1.5)), 1.9 * size), (*claw, 0.7)))
        m = best[0] <= 1
        c.ring(m, INK)
        c.ramp(m, CLOUD, np.clip(0.34 - 0.5 * best[5], 0.02, 0.8))


def leg(c, hip, knee, ankle, deg, spread, shade):
    foot(c, ankle, deg, spread)
    best, along, _, _, ux, uy = limb(c, ((*knee, 4.0), (*ankle, 3.6)))
    m = best <= 1
    c.ring(m, GOLD[0])
    c.ramp(m, GOLD, np.clip(0.5 - 0.3 * ux - 0.16 * (along % 4 < 1) - shade, 0.17, 0.95))
    plumage(c, ((*hip, 13), (*((hip + knee) / 2), 11), (*knee, 6)),
            lambda s, t: ((STORM, np.ones(s.shape, bool)),), 0.22 - shade)


def head(c, at, deg, gape, crest, sway, shut):
    def to(x, y):
        return at + spun(x, y, deg)
    # The crest streams back from the crown.
    for j, (a, ln) in enumerate(((206, 46), (194, 52), (180, 44), (168, 32))):
        wave = 4.0 * math.sin(math.tau * sway / 4 + j * 0.9)
        root = to(-5, -10 + j * 4)
        feather(c, root, a + deg + crest + wave, ln, 4.4, CLOUD, 0.36 - 0.05 * j, 0.34, 0.0022)
    r = 18.0
    # Points as the head sees them.
    a = math.radians(deg)
    dx, dy = c.x - at[0], c.y - at[1]
    hx, hy = dx * math.cos(a) + dy * math.sin(a), -dx * math.sin(a) + dy * math.cos(a)

    def beak(turn, top):
        b = math.radians(turn)
        x, y = hx - 10, hy - 3
        x, y = x * math.cos(b) + y * math.sin(b), -x * math.sin(b) + y * math.cos(b)
        k = np.clip(x / (29.0 if top else 20.0), 0, 1)
        if top:
            crown = -13.0 * np.sqrt(np.clip(1 - k ** 2.4, 0, 1)) - 0.5
            under = 1.0 + 13.0 * np.clip((k - 0.62) / 0.38, 0, 1) ** 1.6 * (k < 1)
            m = (x >= 0) & (k < 1) & (y >= crown + 10.0 * np.clip((k - 0.8) / 0.2, 0, 1)) & (y <= under)
            tone = 0.84 + 0.045 * (crown - y) * 1.0 - 0.10 * k
        else:
            m = (x >= 0) & (k < 1) & (y >= 1.0) & (y <= 1.0 + 6.5 * (1 - k) ** 0.6)
            tone = 0.50 - 0.05 * y - 0.05 * k
        c.ring(m, GOLD[0])
        c.ramp(m, GOLD, np.clip(tone, 0.17, 0.97))
        if top:
            c.fill(m & (np.abs(x - 9) < 1.6) & (np.abs(y + 5) < 1.1), GOLD[1])
            c.ramp(m & (x < 6), CREAM, np.clip(tone - 0.05, 0.17, 0.9))
    if gape > 4:
        b1, b2 = math.radians(-gape * 0.35), math.radians(gape * 0.65)
        ang = np.arctan2(hy - 3, hx - 10)
        rr = np.hypot(hx - 10, hy - 3)
        maw = (ang > b1) & (ang < b2) & (rr < 21)
        c.ramp(maw, MOUTH, np.clip(0.2 + rr / 30.0, 0, 0.9))
        tongue = maw & (np.abs(ang - (b1 + 2.2 * b2) / 3.2) < 0.09) & (rr < 18)
        c.fill(tongue, 'e68c75')
    beak(gape * 0.65, False)
    beak(-gape * 0.35, True)
    # The skull, pale at the cheek.
    skull = (hx / (r + 1.0)) ** 2 + (hy / (r - 1.0)) ** 2 <= 1
    c.ring(skull & ~((hx > 8) & (np.abs(hy) < 9)), INK)
    nz = np.sqrt(np.clip(1 - (hx / r) ** 2 - (hy / r) ** 2, 0.02, 1))
    v, edge = scales(-hx + 20, hy / r, 6.0, 0.40)
    tone = 0.27 + 0.44 * lit(dx / r, dy / r, nz) + 0.10 * (v - 0.5) - 0.12 * edge
    c.ramp(skull, STORM, np.clip(tone, 0.17, 0.97))
    cheek = skull & (hy > 5.0 - 0.2 * hx) & (hx < 13)
    c.ramp(cheek, CREAM, np.clip(tone + 0.30, 0.17, 0.97))
    # A mask of dark feathers sweeps back through the eye, under a hard brow.
    mask = skull & (np.abs(hy + 1.5 + 0.12 * hx) < 5.0 - 0.10 * np.abs(hx - 4)) & (hx > -9)
    c.fill(mask, STORM[0])
    if shut:
        c.fill(skull & (np.abs(hy + 0.5 - 0.05 * (hx - 4) ** 2) < 0.8) & (np.abs(hx - 4) < 5), CLOUD[5])
    else:
        ey, ex = hy + 2.0, hx - 6.0
        iris = (ex / 5.0) ** 2 + (ey / 4.0) ** 2 <= 1
        c.fill(iris, GOLD[4])
        c.fill(iris & (ey < -0.6), GOLD[3])
        c.fill((np.abs(ex - 0.8) <= 1.1) & (np.abs(ey) <= 1.6), STORM[0])
        c.fill((np.abs(ex + 1.0) <= 0.6) & (np.abs(ey + 0.8) <= 0.6), EYE)
    slope = hy + 7.6 - 0.36 * (hx - 4)
    brow = (np.abs(slope) <= 2.2) & (hx > -8) & (hx < 15)
    c.ring(brow, STORM[0])
    c.ramp(brow, CLOUD, np.clip(0.62 - 0.12 * slope, 0.17, 0.95))


def body(name, sway):
    c = Canvas(*BODY_CELL, BODY_AT)
    p = POSES[name]
    turn = p['pitch']

    def at(x, y):
        return spun(x, y, turn)
    breath = 1.0 if (name == 'down' and sway) else 0.0
    pts = tuple((*at(x, y - breath * (3 < i + 1.5)), r) for i, (x, y, r) in enumerate(p['spine']))
    rump = np.array(pts[-1][:2])
    # The tail: a fan of long feathers with a pale band before the tip.
    fan = 9 if name in ('dive', 'down') else 15
    for j in (-2.5, 2.5, -1.5, 1.5, -0.5, 0.5):
        wave = 1.6 * math.sin(math.tau * sway / 4 + j)
        a = 180 + turn + j * fan + wave + (14 if name == 'down' else 0)
        feather(c, rump + polar(a + 90, j * 2.4), a, 84 - 3.5 * abs(j) * 2, 9.0, QUILL, 0.24, 0.16, 0.0, 0.16, 0.0, 0.46)
    for j in (-1.5, 1.5, -0.5, 0.5):
        feather(c, rump + polar(180 + turn + 90, j * 3.2), 180 + turn + j * fan + (14 if name == 'down' else 0), 40, 7.0, STORM, 0.34, 0.16)
    if p['legs'] == 'tucked':
        leg(c, at(-14, 18), at(-22, 34), at(-36, 38), 170 + turn, 24, 0.14)
    elif p['legs'] == 'struck':
        leg(c, at(4, 16), at(26, 32), at(46, 34), 14 + turn, 34, 0.14)

    def edge(s):
        # Where the breast's cream gives way to blue: it narrows to nothing under the rump.
        return -0.06 - 0.05 * np.sin(s * 0.8) - 1.1 * np.clip((s - 62) / 36, 0, 1) ** 1.5
    plumage(c, pts, lambda s, t: (
        (STORM, np.ones(s.shape, bool)),
        # The breast is cream, speckled where it meets the blue; it runs from the throat to the belly.
        (CREAM, (t < edge(s)) & (s > 11)),
        (CLOUD, (np.abs(t - edge(s) - 0.02) < 0.09) & (s > 11) & (s < 96))), 0.27)
    if p['legs'] == 'tucked':
        leg(c, at(0, 20), at(-6, 38), at(-20, 45), 168 + turn, 26, 0.0)
    elif p['legs'] == 'struck':
        leg(c, at(-8, 16), at(16, 36), at(40, 44), 20 + turn, 36, 0.0)
    elif p['legs'] == 'none':
        foot(c, np.array([6.0, 47.0]), 4, 14, 0.9)
    # A ruff of storm cloud where the neck meets the breast, as on the wings.
    x, y, _ = p['spine'][2]
    lumps = [(*at(x + dx, y + dy), r) for dx, dy, r in ((-14, -20, 8), (-4, -19, 9), (6, -13, 8), (12, -5, 7), (16, 4, 6))]
    billow(c, lumps, 0.03)
    head(c, np.array(pts[0][:2]), p['head'] + (turn if name != 'down' else 0), p['gape'], p['crest'], sway, name == 'down')
    return c.px


def build():
    with ProcessPoolExecutor(8) as pool:
        bodies = pool.map(body, *zip(*FRAMES))
        wings = pool.map(wing, list(range(CELLS)) * 2, [False] * CELLS + [True] * CELLS)
        ramps = (STORM, QUILL, CLOUD, CREAM, GOLD, MOUTH)
        bodies, wings = ([relined(px, INK, ramps) for px in cells] for cells in (bodies, wings))
    return {
        'body': strip(bodies, 6),
        'wings': strip(wings, 7),
    }


## Where the near and the far wing join the body in each pose (art pixels from its middle).
SHOULDERS = {'fly': ((-4, -12), (22, -18)), 'cry': ((-2, -14), (26, -20)), 'dive': ((8, -8), (26, 2)),
             'aim': ((0, -12), (24, -12)), 'down': ((-2, 12), (22, 8))}


def main():
    os.makedirs(OUT, exist_ok=True)
    parts = build()
    for name, img in parts.items():
        img.save(os.path.join(OUT, name + '.png'))
    if '--sheet' in sys.argv:
        w, h = 400, 400
        shots = (('fly', 0, 0, 1), ('fly', 1, 2, 1), ('fly', 2, 4, 3), ('fly', 0, 8, 7),
                 ('cry', 4, 9, 9), ('aim', 10, 12, 12), ('dive', 6, 10, 10), ('down', 8, 11, 11))
        sheet = Image.new('RGBA', (w * 4, h * 2), (58, 36, 40, 255))
        for i, (pose, frame, near, far) in enumerate(shots):
            o = (i % 4 * w + 215, i // 4 * h + 225)

            def put(img, size, cols, n, at, pivot):
                cell = img.crop((n % cols * size[0], n // cols * size[1], (n % cols + 1) * size[0], (n // cols + 1) * size[1]))
                layer = Image.new('RGBA', sheet.size)
                layer.paste(cell, (o[0] + at[0] - pivot[0], o[1] + at[1] - pivot[1]))
                sheet.alpha_composite(layer)
            n, f = SHOULDERS[pose]
            put(parts['wings'], WING_CELL, 7, CELLS + far, f, WING_AT)
            put(parts['body'], BODY_CELL, 6, frame, (0, 0), BODY_AT)
            put(parts['wings'], WING_CELL, 7, near, n, WING_AT)
        sheet.convert('RGB').save(sys.argv[sys.argv.index('--sheet') + 1])


if __name__ == '__main__':
    main()
