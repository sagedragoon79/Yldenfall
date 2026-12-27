#!/usr/bin/env python3
"""The Drowned Warden's value steps (design bible 12.230). PixelLab painted his plate, his shoulder
and his arms at one value, so where an arm crossed his chest the three merged into one lump. This
finds the breastplate in a frame (the verdigris round his chest lamp, cut off from the rest by its
contours and bronze) and sets it back: a step darker and cooler than the arms, and a second step in
the shade right under the near arm and the shoulder. Nothing is added, and his outline, bronze,
stone, eyes and lamp are left as painted.

pixellab_sheets.py runs it on every frame as it packs his strips; the raw clips are not touched.
Look at it: python3 tools/art/warden_steps.py OUT.png   (every frame he uses)"""
import sys
from collections import deque
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

# What the breastplate's paint is multiplied by (r, g, b): the open plate, and the shade an arm casts.
PLATE = np.array([0.60, 0.68, 0.78])
SHADE = np.array([0.40, 0.48, 0.60])
# How far (sheet pixels, two to a world pixel) the arm's shade reaches: down, and to either side.
SHADE_DOWN, SHADE_SIDE = 9, 4
# Verdigris darker than this is a contour, and parts one plate from the next.
CONTOUR = 38
# A plate is the breast's if it comes within this many pixels of the lamp's glass.
LAMP_NEAR = 10
# The smallest patch that is a plate and not a fleck.
PLATE_MIN = 60

# Marked by hand, on the clip's own canvas. FRONT: what stands in front of the breast there, though a
# broken contour joins the two (the helm's nape, the near bracer). BACK: points on plates of the
# breast and the back that the near arm cuts off from the lamp, or in a frame where it covers the lamp.
NAPE = [(0, 0), (255, 0), (255, 96), (0, 96)]
# "raise", the wave's wind-up, keeps one body from its second frame on (warden_clips.raise_arm).
RAISED = [("raise", n) for n in range(2, 7)]
FRONT = {**{f: [NAPE, [(99, 101), (131, 101), (131, 160), (99, 160)]] for f in RAISED},
         ("wave", 10): [NAPE], ("wave", 11): [NAPE], ("wave", 12): [NAPE]}
BACK = {**{f: [(132, 162), (100, 162)] for f in RAISED}, ("wave", 10): [(82, 144), (146, 134)], ("wave", 11): [(82, 144), (146, 134)],
        ("wave", 12): [(80, 144), (145, 134)], ("wade", 3): [(76, 152)], ("wade", 4): [(80, 152), (154, 162)],
        ("wade", 5): [(82, 152), (154, 162)], ("wade", 6): [(76, 152)]}


def grow(m, n=1):
    for _ in range(n):
        out = m.copy()
        out[1:] |= m[:-1]
        out[:-1] |= m[1:]
        out[:, 1:] |= m[:, :-1]
        out[:, :-1] |= m[:, 1:]
        m = out
    return m


def label(m):
    """Each 4-connected patch of `m`, numbered from 1."""
    lab, k = np.zeros(m.shape, int), 0
    h, w = m.shape
    for y, x in np.argwhere(m):
        if lab[y, x]:
            continue
        k += 1
        lab[y, x] = k
        todo = deque([(y, x)])
        while todo:
            a, b = todo.popleft()
            for c, d in ((a + 1, b), (a - 1, b), (a, b + 1), (a, b - 1)):
                if 0 <= c < h and 0 <= d < w and m[c, d] and not lab[c, d]:
                    lab[c, d] = k
                    todo.append((c, d))
    return lab


def parts(a):
    """(solid, lamp, verdigris) masks of a frame."""
    r, g, b = (a[..., i].astype(int) for i in range(3))
    solid = a[..., 3] > 127
    glow = solid & (b > 90) & (b >= g - 14) & (b - r > 45)
    lab = label(grow(glow) & solid)
    size = np.bincount(lab.ravel())
    size[0] = 0
    lamp = lab == size.argmax() if size.max() > 0 else np.zeros_like(solid)
    green = solid & (g >= r + 6) & (g >= b - 4) & (a[..., :3].max(-1) > CONTOUR) & ~grow(glow)
    return solid, lamp, green


def plates(green):
    """The plates apart: patches that hold together when a pixel is taken off all round, so a
    chink in a contour does not join two, then grown back to their own edges."""
    core = ~grow(~green)
    lab = label(core)
    for _ in range(3):
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            near = np.roll(lab, (dy, dx), (0, 1))
            lab = np.where((lab == 0) & green, near, lab)
    return lab


def breast(a, frame=None):
    solid, lamp, green = parts(a)
    if frame in FRONT:
        held = Image.new("1", a.shape[1::-1])
        for poly in FRONT[frame]:
            ImageDraw.Draw(held).polygon(poly, fill=1)
        green &= ~np.array(held)
    if lamp.sum() < 30 and frame not in BACK:
        return np.zeros_like(solid)
    lab = plates(green)
    size = np.bincount(lab.ravel())
    ys, xs = np.nonzero(lamp)
    out = np.zeros_like(solid)
    for k in np.unique(lab[grow(lamp, LAMP_NEAR)]):
        if k == 0 or size[k] < PLATE_MIN:
            continue
        m = lab == k
        # The far arm's bracer lies wholly in front of the lamp; the breast lies behind it.
        if np.nonzero(m)[1].mean() > xs.mean() + 6:
            continue
        out |= m
    if frame in BACK:
        for x, y in BACK[frame]:
            for k in np.unique(lab[y - 3:y + 4, x - 3:x + 4]):
                out |= (lab == k) & (k > 0)
    # The rust inside it: whatever small patch it closes round, but never the lamp.
    lab = label(~out)
    size = np.bincount(lab.ravel())
    for k in np.nonzero(size < 160)[0]:
        if k and not (lamp & (lab == k)).any():
            out |= lab == k
    return out & solid


def stepped(im, frame=None):
    """`im` with his breast set back. `frame` is (clip, number), for the frames marked by hand."""
    a = np.array(im.convert("RGBA"))
    m = breast(a, frame)
    if not m.any():
        return im
    # The shade: breast that has the figure's own arm or shoulder over it or beside it, toward his back.
    lamp = parts(a)[1]
    front = (a[..., 3] > 127) & ~grow(m, 2) & ~grow(lamp, 7)
    if lamp.any():
        front[:, int(np.nonzero(lamp)[1].mean()):] = False
    cast = np.zeros_like(m)
    for d in range(1, SHADE_DOWN + 3):
        cast[d:] |= front[:-d]
    for d in range(1, SHADE_SIDE + 3):
        cast[:, d:] |= front[:, :-d]
    rgb = a[..., :3].astype(float)
    rgb[m] *= PLATE
    deep = m & cast
    rgb[deep] = a[deep][:, :3] * SHADE
    a[..., :3] = rgb.round().astype(np.uint8)
    return Image.fromarray(a)


def contact(path):
    import warden_clips as wc
    frames = list(dict.fromkeys((s[0], n) for k, s in wc.ANIMS.items() if k != "trident" for n in s[1]))
    out = Image.new("RGBA", (10 * 190, (len(frames) + 9) // 10 * 250), (45, 52, 70, 255))
    for i, (clip, n) in enumerate(frames):
        im = stepped(Image.open(Path(wc.CLIPS) / clip / f"{n:02d}.png"), (clip, n))
        out.alpha_composite(im.crop((20, 0, 210, 250)), (i % 10 * 190, i // 10 * 250))
    out.save(path)


if __name__ == "__main__":
    contact(sys.argv[1])
