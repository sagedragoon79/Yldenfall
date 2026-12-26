#!/usr/bin/env python3
"""The inside of the laid-stone zones' walls, as one large drawing (design bible 12.227).

A wall made of 32 px tiles shows its tiles, however many variants are dealt out. Each
zone here gets one seamless wall, `WALL_W` by `WALL_H` world pixels, laid as a mason
would: great stones several tiles wide, squared blocks of two courses, and small stone
filling what is left. `StoneWall` (scripts/world/stone_wall.gd)
draws it over the tiles' own coursing and leaves their edges, caps and trims as they are.

The picture holds the wall twice: the lit face above, and under it the same stones with
their light, wear and pits gone, for the wall away from the edge. A strip along the foot
holds ARCHES blind arches on clear ground. They are apart from the wall so that the game
can set one only where the whole of it fits.

Every stone keeps to the zone's courses, so its bed joints meet the edge tiles' and the
corbels' (12.225). All tones are the zone's own ramp.

Usage: python3 tools/art/wallgen.py [--sheet OUT.png]
"""
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import tilegen as tg  # noqa: E402

D = tg.D
WALL_W, WALL_H = 640, 384  # world px: 40 by 24 tiles
ARCHES = 3
ARCH_W, ARCH_H = 112, 80   # an arch's box, world px: 7 by 5 tiles, its foot on the fourth line

# `courses`: a tile's course heights. `joint`: the joint's color; `thick`: its width in
# render px. `body`: the ramp step of a sound face, as the zone's tiles have it.
WALLS = {
    "spires": {"courses": (5, 6, 5), "joint": "stone-1", "thick": 1, "body": 4, "seed": 11, "draft": True},
    "vorrhallow": {"courses": (8, 8), "joint": "night-1", "thick": 1, "body": 3, "seed": 23, "draft": True},
    "sunken": {"courses": (8, 8), "joint": "umber-1", "thick": D, "body": 4, "seed": 37, "draft": False},
    "tower": {"courses": (8, 8), "joint": "stone-1", "thick": 1, "body": 3, "seed": 41, "draft": False,
              "rivets": True},
}
# The share of the wall in great stones and in blocks of two courses.
GREAT, MIDDLE = 0.27, 0.24
KIND_SMALL, KIND_MIDDLE, KIND_GREAT, KIND_WEDGE = range(4)


class Wall:
    """Which stone owns each world pixel (`own`), and each stone's kind and box."""

    def __init__(self, zone, wide=WALL_W, high=WALL_H):
        self.spec = WALLS[zone]
        self.rng = random.Random(self.spec["seed"])
        self.own = np.full((high, wide), -1, np.int32)
        self.wide, self.high = wide, high
        self.kinds, self.boxes = [], []
        self.lines = [0]  # every course's top, and the foot of the last
        while self.lines[-1] < self.high:
            self.lines.append(self.lines[-1] + self.spec["courses"][(len(self.lines) - 1) % len(self.spec["courses"])])
        self.rows = len(self.lines) - 1

    def add(self, kind, box):
        self.kinds.append(kind)
        self.boxes.append(box)
        return len(self.kinds) - 1

    def window(self, x, y, w, h):
        return np.ix_(np.arange(y, y + h) % self.high, np.arange(x, x + w) % self.wide)

    def height(self, row, courses):
        return sum(self.lines[(row + i) % self.rows + 1] - self.lines[(row + i) % self.rows] for i in range(courses))

    def arch(self, cx, y1):
        """A blind arch whose foot is at `y1`: a ring of wedge stones on a sill."""
        r = self.rng
        inner, ring = r.randint(22, 32), r.choice((9, 11, 13))
        outer = inner + ring
        wedges = [self.add(KIND_WEDGE, (cx, y1, inner, outer)) for _ in range(max(7, int(math.pi * outer / 13) | 1))]
        for dy in range(1, outer + 1):
            for dx in range(-outer, outer):
                d = math.hypot(dx + 0.5, dy - 0.5)
                if inner <= d < outer:
                    k = int((math.pi - math.atan2(dy - 0.5, dx + 0.5)) / math.pi * len(wedges))
                    self.own[y1 - dy, cx + dx] = wedges[min(k, len(wedges) - 1)]
        # The sill it stands on: two long stones.
        h, cut = self.lines[1], r.randint(-8, 8)
        for x0, x1 in ((-outer - 4, cut), (cut, outer + 4)):
            self.own[self.window(cx + x0, y1, x1 - x0, h)] = self.add(KIND_GREAT, (cx + x0, y1, x1 - x0, h))

    def blocks(self, kind, share, wide, tall):
        """Squared stones dropped where there is room, until they cover `share` of the wall."""
        r = self.rng
        covered, goal = 0, share * self.wide * self.high
        for _ in range(20000):
            if covered >= goal:
                return
            courses = r.randint(*tall)
            row, x = r.randrange(self.rows), r.randrange(self.wide)
            h = self.height(row, courses)
            w = max(r.randint(*wide), int(h * 1.15))
            y = self.lines[row]
            # No sliver between it and its neighbors: 7 px of open course, or none.
            side = self.own[self.window(x - 7, y, w + 14, h)] >= 0
            if side[:, 7:7 + w].any() or side[:, :7].any() != side[:, 6].any() or side[:, 7 + w:].any() != side[:, 7 + w].any():
                continue
            if any(self.own[y % self.high, (x + j) % self.wide] < 0 <= self.own[(y - 1) % self.high, (x + j) % self.wide]
                   and self.own[(y - 1) % self.high, (x + j - 1) % self.wide] != self.own[(y - 1) % self.high, (x + j) % self.wide]
                   for j in range(-3, 4)):
                continue  # its head joint would run on from the one above
            self.own[self.window(x, y, w, h)] = self.add(kind, (x, y, w, h))
            covered += w * h

    def fill(self):
        """Small stone in every course that is still open, its joints off the course above."""
        r = self.rng
        for row in range(self.rows):
            y0, y1 = self.lines[row], self.lines[row + 1]
            band = self.own[y0:y1]
            free = (band < 0)
            col = free.any(axis=0)
            start = next((x for x in range(self.wide) if not col[x]), 0)
            x = 0
            while x < self.wide:
                if not col[(start + x) % self.wide]:
                    x += 1
                    continue
                end = x
                while end < self.wide and col[(start + end) % self.wide]:
                    end += 1
                while x < end:
                    w = r.randint(9, 24)
                    for _ in range(8):
                        at = (start + x + w) % self.wide
                        above = self.own[y0 - 1]
                        if any(above[(at + j) % self.wide] != above[(at + j - 1) % self.wide] for j in range(-2, 3)):
                            w += 2
                        else:
                            break
                    if end - x - w < 8:
                        w = end - x if end - x <= 30 else (end - x) // 2
                    n = self.add(KIND_SMALL, (start + x, y0, w, y1 - y0))
                    cols = np.arange(start + x, start + x + w) % self.wide
                    part = band[:, cols]
                    part[part < 0] = n
                    band[:, cols] = part
                    x += w


def noise(shape, rng, cell):
    """Seamless value noise, 0 to 1, on a lattice of `cell` px."""
    h, w = shape
    gh, gw = h // cell, w // cell
    grid = rng.random((gh, gw))
    y, x = np.arange(h) / cell, np.arange(w) / cell
    iy, ix = y.astype(int) % gh, x.astype(int) % gw
    ty, tx = (y % 1)[:, None], (x % 1)[None, :]
    ty, tx = ty * ty * (3 - 2 * ty), tx * tx * (3 - 2 * tx)
    a = grid[np.ix_(iy, ix)] * (1 - tx) + grid[np.ix_(iy, (ix + 1) % gw)] * tx
    b = grid[np.ix_((iy + 1) % gh, ix)] * (1 - tx) + grid[np.ix_((iy + 1) % gh, (ix + 1) % gw)] * tx
    return a * (1 - ty) + b * ty


def lay(zone):
    w = Wall(zone)
    w.blocks(KIND_GREAT, GREAT, (34, 92), (3, 5) if len(w.spec["courses"]) == 2 else (4, 7))
    w.blocks(KIND_MIDDLE, MIDDLE if len(w.spec["courses"]) == 2 else 0.4, (16, 34), (2, 2) if len(w.spec["courses"]) == 2 else (2, 3))
    w.fill()
    assert (w.own >= 0).all()
    return w


def lay_arches(zone):
    """The strip of arches: (the wall, which of its pixels belong to one)."""
    w = Wall(zone, ARCH_W * ARCHES, ARCH_H)
    for i in range(ARCHES):
        w.arch(ARCH_W * i + ARCH_W // 2, ARCH_H - 16)
    cut = (w.own >= 0).repeat(D, 0).repeat(D, 1)
    w.own[w.own < 0] = w.add(KIND_SMALL, (0, 0, 0, 0))
    # The joint round it is its own too.
    return w, cut | np.roll(cut, -1, 0) | np.roll(cut, 1, 1)


def paint(zone, wall):
    """The wall's lit face and its calm one, as two arrays of pixels."""
    spec = WALLS[zone]
    ramp, body, thick = tg.ZONES[zone]["ramp"], spec["body"], spec["thick"]
    rng = np.random.default_rng(spec["seed"])
    own = wall.own.repeat(D, 0).repeat(D, 1)
    kinds = np.array(wall.kinds)[own]
    H, W = own.shape

    def off(dy, dx):
        """True where the pixel (dy, dx) away belongs to another stone."""
        return np.roll(own, (-dy, -dx), (0, 1)) != own

    def near(dy, dx, n):
        out = np.zeros_like(own, bool)
        for i in range(1, n + 1):
            out |= off(dy * i, dx * i)
        return out

    big = kinds >= KIND_GREAT
    joint = near(1, 0, thick) | near(0, -1, thick) | (big & (near(1, 0, 2) | near(0, -1, 2)))
    # A corner is knocked off: every stone a little, a great one more, and not all alike.
    roll = rng.random(len(wall.kinds))[own]
    for sy in (-1, 1):
        for sx in (-1, 1):
            chip = np.where(big, 3 + (roll * 7 * (1 + sx * 0.4)).astype(int) % 6, 1 + (roll > 0.6))
            hit = np.zeros_like(joint)
            for a in range(1, 9):
                for b in range(1, 10 - a):
                    hit |= off(sy * a, 0) & off(0, sx * b) & (a + b <= chip + 1)
            joint |= hit
    # A joint's own thickness is measured from where the face starts.
    def step(mask, dy, dx, n):
        out = np.zeros_like(mask)
        for i in range(1, n + 1):
            out |= np.roll(mask, (-dy * i, -dx * i), (0, 1))
        return out & ~joint

    edge_n = np.where(big, 2, thick)
    lit = np.where(edge_n > 1, step(joint, -1, 0, 2) | step(joint, 0, -1, 2), step(joint, -1, 0, 1) | step(joint, 0, -1, 1))
    low = np.where(edge_n > 1, step(joint, 1, 0, 2) | step(joint, 0, 1, 2), step(joint, 1, 0, 1))
    # One body value; the odd small stone is worn a step, and no two large ones differ by more.
    tone = np.zeros(len(wall.kinds), int)
    for i, k in enumerate(wall.kinds):
        v = wall.rng.random()
        if k == KIND_WEDGE:
            tone[i] = 1 if v > 0.78 else 0
        elif k != KIND_GREAT and v > 0.92:
            tone[i] = -1
    s = body + tone[own]
    # Weather: soft patches a step down, in from the edges of a stone, a world pixel at a time.
    worn = noise((H // D, W // D), rng, 16).repeat(D, 0).repeat(D, 1) + rng.random((H // D, W // D)).repeat(D, 0).repeat(D, 1) * 0.22
    s = np.where(worn > 0.93, s - 1, s)
    pits = rng.random((H // D, W // D)).repeat(D, 0).repeat(D, 1) > (0.985 if thick > 1 else 0.965)
    s = np.where(pits, s - 1, s)
    # A drafted margin: a great stone's face stands proud of a chiseled border.
    face = s.copy()
    if spec["draft"]:
        great = kinds == KIND_GREAT
        inside = great & ~(near(1, 0, 8) | near(-1, 0, 7) | near(0, -1, 8) | near(0, 1, 7))
        ring = inside & (step(~inside, -1, 0, 1) | step(~inside, 0, -1, 1))
        foot = inside & (step(~inside, 1, 0, 1) | step(~inside, 0, 1, 1))
        face = np.where(ring, body + 1, np.where(foot, body - 1, face))
    s = np.where(lit, body + 1 + np.maximum(tone[own], 0), np.where(low, body - 1, face))
    s = np.clip(s, 1, 7)
    lut = np.array([tg.PAL[f"{ramp}-{i}"] for i in range(8)], np.uint8)
    jcol = np.array(tg.PAL[spec["joint"]], np.uint8)
    top = lut[s]
    top[joint] = jcol
    # The calm half: the same stones, a joint a step under the face, and nothing on them.
    calm = lut[np.full_like(s, body)]
    seam = near(1, 0, thick) | near(0, -1, thick)
    calm[seam] = lut[body - 1]

    def put(x, y, name):
        top[y % H, x % W] = tg.PAL[name]

    for i, (kind, box) in enumerate(zip(wall.kinds, wall.boxes)):
        if kind != KIND_GREAT:
            continue
        x, y, bw, bh = (v * D for v in box)
        if spec.get("rivets"):
            # A great sheet of iron: rivets round its border, a few of them weeping rust.
            for rx in list(range(x + 8, x + bw - 8, 16)):
                for ry in (y + 6, y + bh - 9):
                    put(rx, ry, f"{ramp}-5"), put(rx + 1, ry, f"{ramp}-5")
                    put(rx, ry + 1, f"{ramp}-4"), put(rx + 1, ry + 1, f"{ramp}-1"), put(rx, ry + 2, f"{ramp}-1")
                    if ry == y + 6 and wall.rng.random() > 0.86:
                        for k in range(3, 3 + wall.rng.randint(5, 18)):
                            put(rx, ry + k, "bark-3" if k % 3 == 0 else "bark-2")
        elif wall.rng.random() < 0.4:
            # A crack from the upper edge, lit along one side.
            cx, cy = x + wall.rng.randint(12, max(13, bw - 12)), y + 2
            lean = wall.rng.choice((-1, 1))
            for _ in range(wall.rng.randint(bh // 3, bh - 6)):
                put(cx, cy, spec["joint"])
                put(cx + 1, cy, f"{ramp}-{body + 1}")
                cy += 1
                if wall.rng.random() < 0.45:
                    cx += lean if wall.rng.random() < 0.75 else -lean
        if zone == "sunken" and wall.rng.random() < 0.5:
            # The spring's stain runs down from the bed joint above.
            for _ in range(wall.rng.randint(1, 3)):
                sx = x + wall.rng.randrange(8, max(9, bw - 8)) // D * D
                for k in range(wall.rng.randint(6, 26)):
                    put(sx, y + 2 + k, "sky-3" if k < 3 else "moss-3"), put(sx + 1, y + 2 + k, "sky-3" if k < 3 else "moss-3")
        if zone == "spires" and wall.rng.random() < 0.22 and bw > 90:
            # A groove of gold inlay along the face, broken in places.
            for gx in range(x + 20, x + bw - 20):
                if (gx // 14 + i) % 4:
                    put(gx, y + bh // 2, "gold-4")
    return top, calm


def sheet(zone):
    top, calm = paint(zone, lay(zone))
    wall, cut = lay_arches(zone)
    ring, _ = paint(zone, wall)
    strip = np.zeros((ARCH_H * D, WALL_W * D, 4), np.uint8)
    strip[:, :ring.shape[1]] = ring * cut[:, :, None]
    return Image.fromarray(np.vstack([top, calm, strip]), "RGBA")


def main():
    for zone in WALLS:
        tg.save_png(sheet(zone), tg.TILES / f"{zone}_wall.png")


if __name__ == "__main__":
    if "--sheet" in sys.argv:
        shots = [sheet(z).crop((0, 0, WALL_W * D, WALL_H * D)) for z in WALLS]
        out = Image.new("RGB", (WALL_W * D * 2, WALL_H * D * 2))
        for i, shot in enumerate(shots):
            out.paste(shot, (i % 2 * WALL_W * D, i // 2 * WALL_H * D))
        out.save(sys.argv[sys.argv.index("--sheet") + 1])
    else:
        main()
