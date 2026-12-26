#!/usr/bin/env python3
"""Parts the Gloamweaver by value (pass 798, design bible 12.220).

Her Autosprite poses (art/autosprite/gloamweaver/poses.png) are finely drawn at one value:
legs, body, silk and face are all the same pale grey, so in the Haar she was a grey shape in
grey fog. This keeps every drawn line and only moves the values: her body and veil go to a
dark violet, her legs and the silk bound round her stay bone, her back catches a cold light,
and her face gets two amber eyes. Her body is a few flat planes turning from the light, with
the silk that binds her over them (pass 800, 12.222): the drawing's fine scratches went. No
generations.

Reads poses.png and writes poses_dark.png beside it, which art/autosprite/manifest.json
names. Then: python3 tools/art/castgen.py --only=gloamweaver

Usage: python3 tools/art/gloamweaver_polish.py [--sheet OUT.png]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art" / "autosprite" / "gloamweaver" / "poses.png"
DST = SRC.with_name("poses_dark.png")
CELL = 320
# Half the width, in source pixels, under which a part of her is a leg and not her body.
LIMB = 9
# Value ramps, dark to light: her body and her veil (its flat planes), and her legs and silk.
PLANES = [(22, 17, 34), (38, 30, 58), (58, 48, 84), (86, 74, 118)]
# A mark on her body shorter than this, in source pixels, is a scratch and not silk.
STRAND = 26
BONE = [(0.0, (58, 46, 60)), (0.35, (138, 122, 116)), (0.7, (202, 188, 164)), (1.0, (240, 232, 208))]
RIM = np.array((158, 176, 214.0))
EYE = np.array((236, 150, 26.0))
EYE_CORE = np.array((248, 192, 44.0))
# Her front eye in each pose, in the cell's own pixels, where the drawing has its amber; a
# smaller one sits behind it. Fallen on her back she shows none: they are shut.
EYES = [(201, 239), (201, 248), (194, 251), (210, 201), (190, 260), (218, 283), (186, 210), None]
BEHIND = (-11, -4)
# Her face: bone under the veil's edge, about the eyes, in half widths.
FACE = (15, 20)
# Her legs keep this much of the bone's light, so her face is the palest thing on her (pass 799).
LEG = 0.86


def ramp(stops, v):
    xs = [s[0] for s in stops]
    return np.stack([np.interp(v, xs, [s[1][i] for s in stops]) for i in range(3)], -1)


def grow(m, r):
    """The mask grown by a disc of radius r."""
    pad = np.pad(m, r)
    out = np.zeros_like(pad)
    for dy in range(-r, r + 1):
        w = int((r * r - dy * dy) ** 0.5)
        run = np.zeros_like(pad)
        for dx in range(-w, w + 1):
            run |= np.roll(pad, dx, 1)
        out |= np.roll(run, dy, 0)
    return out[r:-r, r:-r]


def blur(v, r):
    return np.asarray(Image.fromarray(np.uint8(np.clip(v, 0, 1) * 255)).filter(ImageFilter.GaussianBlur(r)), float) / 255


def silk(line):
    """The strands that bind her, without the scratches between: only marks that run on."""
    left = line > 0.2
    keep = np.zeros_like(left)
    for y, x in zip(*np.nonzero(left)):
        if not left[y, x]:
            continue
        left[y, x] = False
        mark, i = [(y, x)], 0
        while i < len(mark):
            cy, cx = mark[i]
            i += 1
            for ny in range(max(cy - 1, 0), min(cy + 2, CELL)):
                for nx in range(max(cx - 1, 0), min(cx + 2, CELL)):
                    if left[ny, nx]:
                        left[ny, nx] = False
                        mark.append((ny, nx))
        ys, xs = np.array(mark).T
        if np.hypot(np.ptp(ys), np.ptp(xs)) >= STRAND:
            keep[ys, xs] = True
    return line * keep


def smooth(v, r):
    """A Gaussian blur that keeps fractions (`blur` rounds to 256 steps)."""
    k = np.exp(-0.5 * (np.arange(-3 * r, 3 * r + 1) / r) ** 2)
    k /= k.sum()
    for axis in (0, 1):
        v = np.apply_along_axis(np.convolve, axis, v, k, "same")
    return v


def planes(body, luma, solid):
    """Her body as a round thing in a few flat values, lit from above and to the left."""
    # How far in from her edge each pixel is: the slope of that dome is which way she faces there.
    deep, left = np.zeros(luma.shape), body.copy()
    while left.any():
        deep += left
        left = left & np.roll(left, 1, 0) & np.roll(left, -1, 0) & np.roll(left, 1, 1) & np.roll(left, -1, 1)
    gy, gx = np.gradient(smooth(np.sqrt(deep), 5))
    toward = gx * 0.45 + gy * 0.9
    broad = smooth(np.where(solid, luma, 0), 4) / (smooth(solid.astype(float), 4) + 1e-3)
    # The weave of her silk roughens where one plane meets the next, and her creases stay.
    fine = smooth(np.where(solid, luma, 0), 1)
    grain = np.clip((fine - broad) * 1.7, -0.3, 0.2)
    v = np.clip(0.34 + toward * 2.2 + (broad - broad[body].mean()) * 0.6 + grain, 0, 0.999)
    return np.array(PLANES, float)[(v * len(PLANES)).astype(int)]


def polish(cell, eye):
    a = np.asarray(cell.convert("RGBA"), float)
    solid = a[..., 3] > 127
    luma = (a[..., :3] @ (0.299, 0.587, 0.114)) / 255
    # Her body: what is left when everything thinner than a leg is taken off.
    body = grow(~grow(~solid, LIMB), LIMB) & solid
    soft = blur(body.astype(float), 1.2)
    # The light of the drawing about each pixel, over her own pixels only.
    w = blur(solid.astype(float), 5) + 1e-3
    near = blur(np.where(solid, luma, 0), 5) / w
    line = np.clip((luma - near - 0.05) / 0.09, 0, 1)
    lo, hi = np.percentile(luma[solid], (4, 97))
    v = np.clip((luma - lo) / (hi - lo), 0, 1)
    yy, xx = np.mgrid[0:CELL, 0:CELL]
    dark = planes(body, luma, solid)
    line = silk(line * (body & solid)) * body + line * ~body
    pale = ramp(BONE, np.clip(v * 0.95 + 0.1, 0, 1))
    face = np.zeros_like(luma)
    if eye:
        face = np.clip(1.8 - 1.6 * np.hypot((xx - eye[0]) / FACE[0], (yy - eye[1] - 7) / FACE[1]), 0, 1)
    k = (soft * (1 - 0.8 * line) * (1 - face))[..., None]
    lit = ramp(BONE, np.clip(v * 0.45 + 0.62, 0, 1))
    pale = pale * LEG * (1 - face[..., None]) + lit * face[..., None]
    out = dark * k + pale * (1 - k)
    # A cold light on her back and the crown of her head, from above and to the left.
    for d, amount in ((2, 0.75), (4, 0.35)):
        edge = body & ~(np.roll(np.roll(solid, d, 0), d // 2, 1))
        out[edge] = out[edge] * (1 - amount) + RIM * amount
    # The line round her stays dark.
    out = np.where((luma < 0.14)[..., None], a[..., :3], out)
    if eye:
        for (x, y), r in (((eye[0] + BEHIND[0], eye[1] + BEHIND[1]), 3.6), (eye, 5.8)):
            # A slanted almond, its inner corner low, under a dark lid.
            u, v = xx - x, (yy - y) - (xx - x) * 0.45
            d = np.hypot(u, v * 1.7)
            out[(d <= r + 2) & (v < 0.5) & solid] = (20, 12, 22)
            out[d <= r] = EYE
            out[d <= r - 3.2] = EYE_CORE
    return Image.fromarray(np.dstack([np.uint8(np.clip(out, 0, 255)), np.uint8(a[..., 3])]), "RGBA")


def main():
    src = Image.open(SRC).convert("RGBA")
    out = Image.new("RGBA", src.size, (0, 0, 0, 0))
    for i in range(src.width // CELL):
        box = (i * CELL, 0, (i + 1) * CELL, CELL)
        out.paste(polish(src.crop(box), EYES[i]), box)
    out.save(DST)
    if "--sheet" in sys.argv:
        both = Image.new("RGBA", (CELL * 4, CELL * 4), (60, 75, 75, 255))
        for i in range(8):
            c = out.crop((i * CELL, 0, (i + 1) * CELL, CELL))
            both.paste(c, (i % 4 * CELL, i // 4 * CELL), c)
            c = src.crop((i * CELL, 0, (i + 1) * CELL, CELL))
            both.paste(c, (i % 4 * CELL, (2 + i // 4) * CELL), c)
        both.save(sys.argv[sys.argv.index("--sheet") + 1])


if __name__ == "__main__":
    main()
