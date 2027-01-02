#!/usr/bin/env python3
"""Packs the Everbloom's core, the eye Sean picked (design bible 12.301), in the parts `EvilCore` lays together.

From PixelLab's pictures in art/pixellab/bosses/everbloom_core/: the approved base, its frill breathing
(frill/, 8 frames) and its lids (lids/, from `core_paint.py`), all in register. On the master palette, at
two canvas pixels to a world pixel, into assets/bosses/everbloom_core/:

  body.png   the frill, the claws and the vessels, 8 frames, no light in them and nothing inside the lids
  light.png  the light in the vessels alone, in RINGS pictures: the farthest from the eye first
  lids.png   the lids shut, half shut, open, flung wide and slack, each with a hole where the ball shows
  ball.png   the crystal ball with its pupil at rest, drawn to a thread, and wide, then starved of light,
             then on the brink: the crystal gone dark and only its cracks alight (the Heart's burst, bible 12.303)

Usage: python3 tools/art/core_eye.py [--sheet OUT.png]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from core_paint import CROP
from core_review import BASES, keyed
from great_bud import is_light, onto, ramps

OUT = Path(__file__).resolve().parents[2] / "assets" / "bosses" / "everbloom_core"
SIZE = (320, 240)
EYE = (160, 114)                 # the pupil's middle in the base
LID = (72, 62)                   # the half width and height of the oval the lids are cut out on
LID_MID = 113
LID_RIDGE = 0.975                # the share of a lid under its lightest tone
LIFT = 1.12                      # the flesh against its paint: it stands before the stalk, and lighter than it
FRILL = 8
LIDS = ("shut", "half", "open", "wide", "starved")
RINGS = 4
RING_AT = (105, 98, 91)          # how far from the eye each ring of the vessels' light ends
BALL = 136
PUPILS = (1.0, 0.3, 1.7)         # the pupil's width in each ball, against the painted one
BRINK = (0, 0, 1, 1, 2, 2, 5, 6)   # the sky tone each of the crystal's tones falls to on the brink: cracks stay lit
BODY = ("night", "crystal")
BARK = ("umber", "ash")
DEEP = (18, 15, 25)              # night-0: the socket, where the ball has turned away


def whole(name, take="1", frame="00"):
    """One of the pictures on the base's whole canvas, its outer vessels the base's own."""
    out = np.array(keyed(Image.open(BASES / "base_eye" / "00.png")))
    if name != "base":
        px = np.array(Image.open(BASES / name / take / f"{frame}.png").convert("RGBA"))
        out[CROP[1]:CROP[3], CROP[0]:CROP[2]] = px
        # The painter's edge columns are the base's, so no vessel breaks where the two meet.
    out[out[..., 3] < 128] = 0
    out[out[..., 3] > 0, 3] = 255
    return out


def oval():
    y, x = np.mgrid[:SIZE[1], :SIZE[0]]
    return ((x + 0.5 - EYE[0]) / LID[0]) ** 2 + ((y + 0.5 - LID_MID) / LID[1]) ** 2 <= 1


def lens(px):
    """Where the crystal shows between the lids: the blue about the middle, and the pupil in it."""
    r, g, b = (px[..., i].astype(int) for i in range(3))
    blue = (b - r > 22) & (g - r > 4) & oval()
    seen = np.zeros_like(blue)
    todo = [(y, x) for y in range(EYE[1] - 3, EYE[1] + 4) for x in range(EYE[0] - 26, EYE[0] + 27) if blue[y, x]]
    while todo:
        y, x = todo.pop()
        if seen[y, x] or not blue[y, x]:
            continue
        seen[y, x] = True
        todo += [(y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)]
    out = np.zeros_like(seen)
    for x in np.flatnonzero(seen.sum(0) > 1):
        rows = np.flatnonzero(seen[:, x])
        out[rows[0]:rows[-1] + 1, x] = True
    # Columns the pupil takes from top to bottom lie between their neighbors.
    cols = np.flatnonzero(out.any(0))
    for x in range(cols[0], cols[-1] + 1) if len(cols) else ():
        near = out[:, max(x - 9, 0):x].any(1) & out[:, x + 1:x + 10].any(1)
        out[:, x] |= near
    return out


def flesh(px, lid=False):
    """The body on the master palette: its light put out, the claws in bark. The lids keep to four wine
    tones and two of shade, with the lightest on their ridges alone: free to choose, each lid came out
    another mix of violet and magenta, and a blink changed its color."""
    out = px.copy()
    solid = px[..., 3] > 0
    rgb = px[solid][:, :3].astype(float)
    tones, back = np.unique(rgb, axis=0, return_inverse=True)
    lit = is_light(tones)
    bark = (tones[:, 0] >= tones[:, 2] - 2) & (tones.max(1) > 40)
    new = onto(tones * LIFT, ramps(BODY))
    if lid:
        six = np.concatenate([ramps(("night",))[:3], ramps(("crystal",))[:3]])
        new = onto(tones * LIFT, six)
        level = tones.mean(1)
        new[level > np.quantile(rgb[~is_light(rgb)].mean(1), LID_RIDGE)] = ramps(("crystal",))[3]
    new[bark] = onto(tones[bark], ramps(BARK))
    new[lit] = ramps(("night",))[2]
    out[solid, :3] = new.astype(np.uint8)[back.reshape(-1)]
    return out


def glow(px):
    """The vessels' light alone."""
    out = np.zeros_like(px)
    solid = px[..., 3] > 0
    at = np.zeros(solid.shape, bool)
    at[solid] = is_light(px[solid][:, :3].astype(float))
    out[at, :3] = onto(px[at][:, :3].astype(float), ramps(("sky",))[2:7])
    out[at, 3] = 255
    return out


def body():
    hole = oval()
    frames = []
    for i in range(FRILL):
        px = flesh(whole("frill", frame=f"{i:02d}"))
        px[hole] = 0
        frames.append(px)
    return frames


def light():
    px = glow(whole("base"))
    px[oval()] = 0
    y, x = np.mgrid[:SIZE[1], :SIZE[0]]
    far = np.hypot(x - EYE[0], (y - EYE[1]) * 1.15)
    ring = np.digitize(-far, [-a for a in RING_AT])
    return [np.where((ring == i)[..., None], px, 0).astype(np.uint8) for i in range(RINGS)]


def toned(px):
    """Lids with the base's own mean and spread of color: a repaint comes back a little more magenta."""
    def skin(p):
        at = oval() & ~lens(p) & (p[..., 3] > 0)
        at[at] = ~is_light(p[at][:, :3].astype(float))
        return at
    base = whole("base")
    want, have = base[skin(base)][:, :3].astype(float), px[skin(px)][:, :3].astype(float)
    out, at = px.copy(), skin(px)
    moved = (have - have.mean(0)) * want.std(0) / have.std(0) + want.mean(0)
    out[at, :3] = np.clip(moved, 0, 255).astype(np.uint8)
    return out


def lids():
    out = []
    for name in LIDS:
        px = whole("base") if name == "open" else whole("lids/" + name)
        gone = ~oval()
        new = flesh(np.where(oval()[..., None], px if name == "open" else toned(px), 0).astype(np.uint8), True)
        if name != "shut":
            gone |= lens(px)
        new[gone] = 0
        out.append(new)
    return out


def ball():
    px = whole("lids/wide")
    seen = lens(px)
    half = BALL // 2
    box = (slice(EYE[1] - half, EYE[1] + half), slice(EYE[0] - half, EYE[0] + half))
    px, seen = px[box], seen[box]
    dark = (px[..., :3].max(-1) < 75) & seen
    # The pupil is the dark that touches the ball's middle column.
    spans = {}
    for y in range(BALL):
        if dark[y, half]:
            x0 = x1 = half
            while dark[y, x0 - 1]:
                x0 -= 1
            while dark[y, x1 + 1]:
                x1 += 1
            if x1 - x0 < 24:
                spans[y] = (x0, x1 + 1)
    # A clean edge: each row's span is the middle one of its neighbors'.
    rows = sorted(spans)
    spans = {r: tuple(int(np.median([spans[q][k] for q in rows if abs(q - r) < 4])) for k in (0, 1)) for r in rows}
    sky = ramps(("sky",))
    y, x = np.mgrid[:BALL, :BALL]
    disc = np.hypot(x + 0.5 - half, y + 0.5 - half) <= half - 1
    out = []
    for wide in PUPILS:
        new = np.zeros_like(px)
        new[disc] = DEEP + (255,)
        for y in range(BALL):
            cols = np.flatnonzero(seen[y])
            if not len(cols):
                continue
            x0, x1 = spans.get(y, (half, half))
            w = (x1 - x0) * wide
            a, b = round(half - w / 2), round(half - w / 2) + round(w)
            # Each side of the ball keeps its facets, and slides with the pupil's edge.
            for cut, to in (((cols[0], x0), a), ((x1, cols[-1] + 1), b)):
                run = px[y, cut[0]:cut[1], :3].astype(float)
                if not len(run):
                    continue
                at = to - len(run) if cut[0] == cols[0] else to
                lo, hi = max(at, 0), min(at + len(run), BALL)
                new[y, lo:hi, :3] = onto(run, sky[1:])[lo - at:hi - at]
        new[~disc] = 0
        out.append(new)
    dead = out[0].copy()
    level = dead[..., :3].mean(-1)
    night = ramps(("night",))
    for lo, tone in ((40, 1), (110, 2), (165, 3)):
        dead[level > lo, :3] = night[tone]
    brink = out[0].copy()
    for lo, tone in enumerate(BRINK):
        brink[(out[0][..., :3] == sky[lo]).all(-1), :3] = sky[tone]
    return out + [dead, brink]


def strip(frames, columns):
    h, w = frames[0].shape[:2]
    out = np.zeros((-(-len(frames) // columns) * h, columns * w, 4), np.uint8)
    for i, f in enumerate(frames):
        out[i // columns * h:i // columns * h + h, i % columns * w:i % columns * w + w] = f
    return Image.fromarray(out)


def build():
    return {"body": strip(body(), 4), "light": strip(light(), 4), "lids": strip(lids(), 5), "ball": strip(ball(), 4)}


def laid(parts, frame, lid, look, pupil):
    """The parts put together as `EvilCore` draws them, to look at."""
    def cell(name, i, w, h):
        cols = parts[name].width // w
        return parts[name].crop((i % cols * w, i // cols * h, i % cols * w + w, i // cols * h + h))
    out = Image.new("RGBA", SIZE, (44, 34, 62, 255))
    if lid:
        hole = Image.new("RGBA", SIZE)
        hole.alpha_composite(cell("ball", pupil, BALL, BALL), (EYE[0] - BALL // 2 + look[0], EYE[1] - BALL // 2 + look[1]))
        px = np.array(hole)
        px[~oval()] = 0
        out.alpha_composite(Image.fromarray(px))
    out.alpha_composite(cell("lids", lid, *SIZE))
    out.alpha_composite(cell("body", frame, *SIZE))
    if lid < 4:
        for i in range(RINGS):
            out.alpha_composite(cell("light", i, *SIZE))
    return out


def main():
    parts = build()
    if "--sheet" in sys.argv:
        poses = [(0, 0, (0, 0), 0), (2, 1, (-12, 4), 1), (4, 2, (0, 0), 0), (5, 2, (12, 8), 0), (6, 3, (-4, 3), 2), (0, 4, (0, 0), 3)]
        look = Image.new("RGBA", (SIZE[0] * 3, SIZE[1] * 2))
        for i, pose in enumerate(poses):
            look.paste(laid(parts, *pose), (i % 3 * SIZE[0], i // 3 * SIZE[1]))
        look.resize((look.width * 2, look.height * 2), Image.NEAREST).save(sys.argv[sys.argv.index("--sheet") + 1])
        return
    OUT.mkdir(parents=True, exist_ok=True)
    for name, im in parts.items():
        im.save(OUT / f"{name}.png", optimize=True)
        print(name, im.size)


if __name__ == "__main__":
    main()
