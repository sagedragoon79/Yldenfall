#!/usr/bin/env python3
"""What the deep mass holds (design bible 12.123 and 12.229): buried roots, seams of
glass and broken bedding, painted at the hero's grain for `DeepShade` to stamp.

One sheet a zone, assets/tiles/<zone>_deep.png: FORMS pieces in a row, each in a cell
of CELL[kind] world px. A piece's opacity is in its pixels; the room's own shade fades it.
Usage: python3 tools/art/deepgen.py [--sheet OUT.png]
"""
import math
import random
import sys

from PIL import Image

import tilegen as tg

D = tg.D
FORMS = 5
# DeepShade.CELLS mirrors this.
CELL = {"roots": (96, 224), "veins": (144, 128), "strata": (176, 48)}
# A zone's form, its body and its lit edge.
ZONES = {
    "heartwood": ("roots", "bark-1", "bark-2"), "boughs": ("roots", "bark-1", "bark-2"),
    "haar": ("roots", "moss-1", "moss-2"),
    "evercrown": ("veins", "crystal-1", "crystal-3"), "vorrhallow": ("veins", "sky-1", "sky-3"),
    "tower": ("strata", "stone-1", "stone-2"), "trials": ("strata", "stone-1", "stone-2"),
    "hearthroot": ("strata", "bark-1", "bark-2"), "spires": ("strata", "ember-1", "ember-2"),
    "sunken": ("strata", "sky-1", "sky-2"),
}
BODY_A, LIT_A = 158, 128


def root(img, size, rng, k, body, lit):
    """One root down the cell, forking, with hair roots off it."""
    w, h = size
    length = int(h * (0.62 + 0.08 * k) * 0.95)
    x0 = w * rng.uniform(0.4, 0.6)
    girth = rng.randint(9, 13)
    path = tg.dead_limb(img, x0, 0, length, girth, math.pi / 2 + rng.uniform(-0.12, 0.12), body, rng,
                        bend=rng.uniform(-0.3, 0.3), forks=1, lit=lit)
    # Two side roots at least, off opposite flanks.
    for i, way in enumerate((-1, 1) if k % 2 else (1, -1)):
        x, y = path[int(length * (0.28 + 0.26 * i + rng.uniform(-0.05, 0.05)))]
        tg.dead_limb(img, x, y, int(length * rng.uniform(0.26, 0.36)), 6 - i, math.pi / 2 - way * rng.uniform(0.5, 0.8),
                     body, rng, depth=1, bend=way * 0.5, forks=1, lit=lit)
    for _ in range(9):  # hairs
        x, y = path[rng.randrange(length // 6, length)]
        a = math.pi / 2 + rng.choice((-1, 1)) * rng.uniform(0.6, 1.2)
        for _ in range(rng.randint(8, 22)):
            a += (math.pi / 2 - a) * 0.06 + rng.uniform(-0.15, 0.15)
            x, y = x + math.cos(a), y + math.sin(a)
            tg.put(img, int(x), int(y), tg.c(body))


def vein(img, size, rng, k, body, lit):
    """One seam of glass, straight and turning sharp, with glass grown out at a turn or two."""
    w, h = size
    turn = 1 if k % 2 else -1
    a = turn * -0.3
    x, y = 14.0, h * 0.5
    cuts = sorted(rng.uniform(0.08, 0.92) for _ in range(rng.randint(3, 5)))
    ends = [u * (w - 40) + 14 for u in cuts] + [w - 26]
    turns = []
    while x < ends[-1]:
        along = (x - 14) / (ends[-1] - 14)
        half = 0.5 + 1.8 * math.sin(math.pi * min(1, along))
        for i in range(int(-half * 2), int(half * 2) + 1):
            tg.put(img, int(x), int(y + i / 2), tg.c(lit if i <= -half * 2 + 1.5 and half > 1 else body))
        x, y = x + math.cos(a), y + math.sin(a)
        if len(turns) < len(cuts) and x >= ends[len(turns)]:
            turns.append((x, y, turn))
            if rng.random() < 0.8:  # a branch runs on past the turn, and forks
                for b in (a, a + turn * 0.5)[:rng.randint(1, 2)]:
                    bx, by = x, y
                    for t in range(rng.randint(12, 40)):
                        bx, by = bx + math.cos(b), by + math.sin(b)
                        tg.put(img, int(bx), int(by), tg.c(body))
                        if t < 8:
                            tg.put(img, int(bx), int(by) + 1, tg.c(body))
            turn = -turn
            # Back toward the cell's middle once it has strayed.
            a = turn * rng.uniform(0.2, 0.95)
            if abs(y - h / 2) > h * 0.16:
                turn = 1 if y < h / 2 else -1
                a = turn * rng.uniform(0.3, 0.8)
    ramp = body.rsplit("-", 1)[0]
    for x, y, way in rng.sample(turns, min(len(turns), 1 + k % 2)):
        # The glass stands on the outside of the turn, a leader and one or two beside it.
        base = 0.0 if way < 0 else math.pi
        big = rng.uniform(13, 21)
        for off in (rng.uniform(0.5, 0.8), -rng.uniform(0.4, 0.7))[:rng.randint(1, 2)]:
            tg.stillglass_shard(img, x / D + off * 3 * (1 if way < 0 else -1), y / D, base + off, big * rng.uniform(0.4, 0.65), 4.5, (lit, f"{ramp}-2", body))
        tg.stillglass_shard(img, x / D, y / D, base + rng.uniform(-0.25, 0.25), big, 6.5, (lit, f"{ramp}-2", body))


def stratum(img, size, rng, k, body, lit):
    """One broken bed: a crack that runs level, steps at a fault, and stops and starts."""
    w, h = size
    y = h * rng.uniform(0.35, 0.6)
    gap = 0
    slope = rng.uniform(-0.05, 0.05)
    faults = sorted(rng.sample(range(w // 6, w * 5 // 6), 3))
    for x in range(10, w - 10 - rng.randint(0, w // 5)):
        y += slope
        if x in faults:
            drop = rng.choice((-1, 1)) * rng.randint(5, 12)
            for i in range(abs(drop) + rng.randint(3, 9)):  # the fault's own crack
                tg.put(img, x + i // 5, int(y) + (i if drop > 0 else -i), tg.c(body))
            y += drop
            slope = rng.uniform(-0.05, 0.05)
        elif rng.random() < 0.25:
            y += rng.choice((-1, 0, 1))
        y = min(h - 12, max(12, y))
        if gap:
            gap -= 1
            continue
        if rng.random() < 0.016:
            gap = rng.randint(6, 18)
        thick = 2 + (tg.hash2(x // 9, k, 71) > 0.55) + (tg.hash2(x // 23, k, 72) > 0.6)
        for i in range(thick):
            tg.put(img, x, int(y) + i, tg.c(body))
        if tg.hash2(x // 14, k, 73) > 0.3:
            tg.put(img, x, int(y) + thick, tg.c(lit))  # the lower bed's lip takes the light
        if rng.random() < 0.02:  # a crack into the bed below
            cx = x
            for i in range(rng.randint(5, 16)):
                cx += rng.choice((0, 0, 1))
                tg.put(img, cx, int(y) + thick + i, tg.c(body))


PAINT = {"roots": root, "veins": vein, "strata": stratum}


def cut(zone, k):
    """Piece `k` of a zone, the first draw that keeps clear of its cell's sides and foot."""
    kind, body, lit = ZONES[zone]
    w, h = CELL[kind][0] * D, CELL[kind][1] * D
    for go in range(60):
        # `put` clips and wraps at a layer's size: paint on one, then cut the cell out.
        layer = Image.new("RGBA", (tg.BG_W, tg.BG_H), tg.CLEAR)
        PAINT[kind](layer, (w, h), random.Random(sum(map(ord, zone)) * 7 + k * 101 + go * 9973), k, body, lit)
        box = layer.getbbox()
        if box[2] < w and box[3] < h:  # what strays west wraps to the far side
            return layer.crop((0, 0, w, h))
    raise ValueError(f"{zone} piece {k} never fits its cell")


def sheet(zone):
    kind, body, lit = ZONES[zone]
    w, h = CELL[kind][0] * D, CELL[kind][1] * D
    out = Image.new("RGBA", (w * FORMS, h), tg.CLEAR)
    for k in range(FORMS):
        piece = cut(zone, k)
        px, glow = piece.load(), tg.c(lit)
        for y in range(h):
            for x in range(w):
                if px[x, y][3]:
                    px[x, y] = px[x, y][:3] + (LIT_A if px[x, y] == glow else BODY_A,)
        out.paste(piece, (k * w, 0))
    return out


def main():
    for zone in ZONES:
        tg.save_png(sheet(zone), tg.TILES / f"{zone}_deep.png")


if __name__ == "__main__":
    if "--sheet" in sys.argv:
        shots = [sheet(z) for z in ("heartwood", "haar", "vorrhallow", "evercrown", "tower", "sunken")]
        out = Image.new("RGBA", (max(s.width for s in shots), sum(s.height for s in shots)), (8, 8, 14, 255))
        y = 0
        for s in shots:
            out.alpha_composite(s, (0, y))
            y += s.height
        out.convert("RGB").save(sys.argv[sys.argv.index("--sheet") + 1])
    else:
        main()
