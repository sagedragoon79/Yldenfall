#!/usr/bin/env python3
"""Paints the Ylden's taproot, the landmark of the Taproot Vault (design bible 12.235).

It is a cable of great roots (`rootwork.Limb`) that run down from the ceiling, wind
about each other and part at the foot into roots that grip the floor. One light at the
upper left: the western roots are lit, the eastern ones stand in the trunk's own shade.
Three pictures side by side:
the root bitten by Gnarlmaw, the root healed, and the sap that runs in its furrows
once it is (`Taproot` pulses it).

Usage: python3 tools/art/taproot_paint.py [--sheet OUT.png]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

import crag
import rootwork
from tilegen import _colors, c

OUT = Path(__file__).resolve().parents[2] / "assets" / "scenery" / "taproot.png"
D = 2                      # canvas px to a world px
WIDE, TALL = 560, 688      # one picture, canvas px
FLOOR = 672                # the floor's row; what is under it stands behind the floor's tiles
MID = WIDE // 2
# Bites: height over the floor and radius in world px, and the side (1 is east). `Taproot.BITES` agrees.
BITES = ((210, 1, 26), (128, -1, 20), (70, 1, 16))

BARK = ("bark-4", "bark-3", "bark-2", "bark-1", "umber-0")
MOSS = ("moss-4", "moss-3", "moss-2", "leaf-1", "night-0")
WOOD = ("ochre-5", "bark-5", "bark-4", "bark-3", "bark-2", "bark-1")     # gnawed heartwood, lightest first
SAP = ("gold-6", "gold-4", "gold-3", "gold-2")
RIM = "night-0"

# Each root: how far from the middle it is at the ceiling, a third down, two thirds down, where it leaves the
# trunk, and its tip on the floor; its half-widths; its light; its moss. The ones behind are painted first.
ROOTS = (
    ((30, 66, 34, 96, 236), (30, 32, 34, 30, 9), -0.62, 0.1),
    ((-40, -62, -54, -88, -228), (30, 30, 34, 30, 9), 0.0, 0.5),
    ((62, 30, 70, 74, 152), (30, 34, 34, 34, 15), -0.55, 0.1),
    ((-4, -30, 14, -44, -142), (36, 38, 40, 40, 16), 0.12, 0.45),
    ((-58, 14, -28, 6, 60), (30, 36, 42, 44, 26), -0.16, 0.25),
)
# Thin roots wound over them: points from the middle and down, and half-widths.
WOUND = (
    (((92, -20), (40, 90), (-30, 176), (-84, 262), (-92, 350)), (9, 8, 7, 5, 1.5), -0.02),
    (((-86, 300), (-20, 388), (50, 440), (88, 520), (128, 650)), (3, 7, 8, 8, 4), -0.3),
    (((-70, -20), (-96, 90), (-88, 190), (-118, 262)), (7, 6, 4, 1.2), 0.05),
    (((84, -20), (104, 70), (96, 130), (122, 196)), (7, 5, 4, 1.2), -0.45),
)


def path(at):
    """A great root's way down, through the places `at` gives it."""
    top, high, low, foot, tip = (MID + a for a in at)
    return ((top, -50), (high, 170), (low, 380), (foot, 560), ((foot + tip) / 2, 634), (tip, FLOOR + 12))


DUSK = -0.34      # the whole root stands back from the play line: only its best-lit planes take the first tone


def body():
    """The whole root, before any bite: its picture, and which great root is foremost at each
    pixel (-1 where none is, or where a thin one crosses it)."""
    px = np.zeros((TALL, WIDE, 4), np.uint8)
    front = np.full((TALL, WIDE), -1)
    ramps = _colors((BARK, MOSS))
    dim = lambda y: 0.75 * np.clip((96 - y) / 96, 0, 1)      # the ceiling's shade
    core = ((MID, -40), (MID - 4, 200), (MID + 4, 420), (MID, FLOOR + 40))
    rootwork.Limb(core, (72, 72, 74, 92), 40, 0, -0.9, dim).blit(px, ramps, 255)
    for i, (at, ends, light, moss) in enumerate(ROOTS):
        w = ends[:4] + ((ends[3] + ends[4]) / 2, ends[4])
        limb = rootwork.Limb(path(at), w, 50 + 9 * i, moss, light + DUSK, dim)
        limb.blit(px, ramps, 255)
        claim(front, limb, i)
    for i, (points, ends, light) in enumerate(WOUND):
        limb = rootwork.Limb([(MID + x, y) for x, y in points], ends, 120 + 9 * i, 0.2, light + DUSK, dim)
        limb.blit(px, ramps, 255)
        claim(front, limb, -1)
    return px, front


def claim(front, limb, name):
    rows, cols = np.nonzero(limb.on)
    rows, cols = rows + limb.y, cols + limb.x
    keep = (rows >= 0) & (rows < TALL) & (cols >= 0) & (cols < WIDE)
    front[rows[keep], cols[keep]] = name


def spread(mask, n=1):
    for _ in range(n):
        m = np.pad(mask, 1)
        mask = mask | m[2:, 1:-1] | m[:-2, 1:-1] | m[1:-1, 2:] | m[1:-1, :-2]
    return mask


def rimmed(px):
    """A dark line round the root, so it stands off the painted roots behind it."""
    on = px[..., 3] > 0
    line = spread(on) & ~on
    px[line] = c(RIM)
    return px


def edge(px, row, side):
    """The root's outermost painted column at `row`, on `side`: thin roots that hang clear don't count."""
    on = px[row, :, 3] > 0
    x = MID
    while 0 < x < WIDE - 1 and on[x + side]:
        x += side
    return x


def bite_at(px, bite):
    """A bite's middle in canvas px, a little outside the root's edge, and its radius."""
    high, side, r = bite
    y = FLOOR - high * D
    return edge(px, y, side) + side * int(r * D * 0.12), y, r * D


def bitten(px):
    px = px.copy()
    ys, xs = np.mgrid[0:TALL, 0:WIDE].astype(float)
    wood, sap = _colors((WOOD, SAP))
    for i, bite in enumerate(BITES):
        cx, cy, r = bite_at(px, bite)
        side = bite[1]
        turn = np.arctan2(ys - cy, (xs - cx) * -side)      # 0 points into the root, + is down
        far = np.hypot((xs - cx) * 0.92, ys - cy)
        # Two rows of teeth: each jaw left scallops along the rim, and the bark tore past them.
        teeth = np.abs(np.sin(turn * 4.5 + i)) * r * 0.10
        torn = (crag.noise(WIDE, TALL, 9, 9, 300 + i) - 0.5) * r * 0.2
        rim = r * 1.16 + teeth + torn
        through = r * 0.60 + np.abs(np.sin(turn * 3.5 + 1 + i)) * r * 0.08
        # The bitten face leans in, so more of it shows on the far wall than at the lips.
        through = through - r * 0.10 * np.cos(turn)
        on = px[..., 3] > 0
        face = on & (far < rim) & (far >= through)
        # Light: it falls on the lower lip and leaves the roof of the bite dark; gouges run with the teeth.
        deep = (far - through) / (rim - through)
        gouge = np.sin(turn * 13 + far * 0.10 + 3 * crag.noise(WIDE, TALL, 14, 14, 310 + i))
        grain = crag.noise(WIDE, TALL, 5, 26, 320 + i) - 0.5
        lit = 0.75 * np.sin(turn) + 0.30 * gouge + 0.7 * grain + 0.45 * (deep - 0.35) - (0.12 if side > 0 else -0.1)
        tone = crag.gather(crag.cut(lit, (0.85, 0.45, 0.02, -0.38, -0.75)), 6, 1, 1)
        px[face, :3] = np.array(wood, np.uint8)[tone[face]]
        # The bark's broken edge stands over the wood: a dark line inside it, and a lit one on the lower lip.
        inner = face & spread(on & (far >= rim), 2)
        px[inner, :3] = c("bark-1")[:3]
        px[on & (far < through)] = 0
        px[(far < through)] = 0
        # Sap wells along the lower lip and runs down the bark in threads of their own lengths.
        rng = np.random.default_rng(330 + i)
        lip = face & (turn > 0.5) & (deep > 0.25) & (deep < 0.25 + 0.5 * crag.noise(WIDE, TALL, 13, 13, 340 + i))
        px[lip, :3] = sap[2]
        px[lip & ~np.roll(lip, 1, 0), :3] = sap[0]
        for k in range(3 if r > 36 else 2):
            x = cx - side * (r * (0.32 + 0.36 * k) + rng.uniform(-3, 3))
            y = cy + np.sqrt(max(0, (r * 0.95) ** 2 - ((x - cx) * 0.92) ** 2))
            long = r * rng.uniform(0.9, 2.2)
            for s in range(int(long)):
                q = s / long
                half = 2.6 * (1 - q) ** 0.6 + (1.8 if q > 0.93 else 0.6)
                xx = x + 2.5 * np.sin(s * 0.05 + k * 2)
                for col in range(int(round(xx - half)), int(round(xx + half)) + 1):
                    row = int(y + s)
                    if row < TALL and 0 <= col < WIDE and px[row, col, 3]:
                        place = col - (xx - half)
                        px[row, col, :3] = sap[0] if place < 1.2 and q < 0.9 else sap[2] if place < 2 * half - 1 else sap[3]
    return px


def healed(px):
    """Fresh wood has closed over each bite: a swollen lip of bark round smooth pale wood that
    has nearly met in the middle."""
    px = px.copy()
    ys, xs = np.mgrid[0:TALL, 0:WIDE].astype(float)
    new, bark = _colors((("bark-5", "bark-4", "bark-4", "bark-3", "bark-2"), BARK))
    for i, bite in enumerate(BITES):
        cx, cy, r = bite_at(px, bite)
        side = bite[1]
        cx -= side * r * 0.62
        dy = (ys - cy) / (r * 1.15)
        # A scar is an eye that stands on end.
        lens = np.sqrt(np.clip(1 - dy ** 2, 0, 1)) ** 0.8
        dx = (xs - cx + side * r * 0.12 * np.sin(dy * 2.4)) / (r * 0.6)
        far = np.abs(dx) / np.maximum(lens, 0.02) + 0.22 * (crag.noise(WIDE, TALL, 14, 20, 350 + i) - 0.5)
        far[np.abs(dy) >= 1] = 9
        on = px[..., 3] > 0
        lip = on & (far < 1.0) & (far >= 0.46)
        wood = on & (far < 0.46)
        grain = crag.noise(WIDE, TALL, 5, 30, 360 + i) - 0.5
        across = np.where(dx > 0, 1, -1)
        # The lip is a roll: each side of it has a lit flank and a dark one.
        roll = (far - 0.73) / 0.27 * across
        shade = -0.3 if side > 0 else 0.1
        tone = crag.gather(crag.cut(-0.75 * roll - 0.4 * dy + grain + shade, (0.55, 0.05, -0.55, -1.0)), 5, 1, 1)
        px[lip, :3] = np.array(bark, np.uint8)[tone[lip]]
        tone = crag.gather(crag.cut(0.6 * dx - 0.5 * dy * 0.6 + 1.1 * grain + shade * 0.6, (0.6, 0.15, -0.3, -0.7)), 5, 1, 1)
        px[wood, :3] = np.array(new, np.uint8)[tone[wood]]
        ring = (spread(wood) & lip) | (on & (far >= 1.0) & (far < 1.09)) | (on & (np.abs(dx) < 0.035) & (np.abs(dy) < 0.5))
        px[ring, :3] = c("umber-0")[:3]
    return px


def veins(front):
    """The sap's own courses: threads that follow the great roots down to their tips."""
    px = np.zeros((TALL, WIDE, 4), np.uint8)
    sap = _colors((SAP,))[0]
    rng = np.random.default_rng(370)
    for i, (at, _ends, _light, _moss) in enumerate(ROOTS):
        line, run, way = rootwork.curve(path(at))
        for k in range(2):
            off = rng.uniform(4, 15) * (1 if k else -1)
            for (x, y), s, (tx, ty) in zip(line, run, way):
                q = s / run[-1]
                o = off * (1 - 0.7 * q) + 4 * np.sin(s * 0.03 + i + 2 * k)
                rise = 0.8 - np.sin(s * 0.021 + 3 * i + 5 * k)
                if rise < 0:
                    continue       # it dips under the bark, and thins on its way in and out
                half = min(1.0, rise * 3) * (1.9 + 1.1 * np.sin(s * 0.05 + k + i))
                o += 2.5 * np.sin(s * 0.11 + 4 * k)
                for h in np.arange(-half - 1, half + 1.1, 0.7):
                    col, row = int(round(x - ty * (o + h))), int(round(y + tx * (o + h)))
                    if 0 <= row < TALL and 0 <= col < WIDE and front[row, col] == i:
                        core = abs(h) <= max(0.6, half - 0.8)
                        if core or not px[row, col, 3]:
                            px[row, col] = (*sap[0 if core else 2], 255)
    return px


def sheet():
    whole, front = body()
    grown = rimmed(healed(whole))
    sap = veins(front)
    sap[grown[..., 3] == 0] = 0
    return Image.fromarray(np.hstack([rimmed(bitten(whole)), grown, sap]))


if __name__ == "__main__":
    s = sheet()
    OUT.parent.mkdir(exist_ok=True)
    s.save(OUT)
    if "--sheet" in sys.argv:
        look = Image.new("RGBA", s.size, (44, 58, 52, 255))
        look.alpha_composite(s)
        look.save(sys.argv[sys.argv.index("--sheet") + 1])
