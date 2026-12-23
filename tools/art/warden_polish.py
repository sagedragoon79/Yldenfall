#!/usr/bin/env python3
"""Finishes the Drowned Warden's polished base (Sean, 2026-12-21; art pass 12).

Takes the two kept PixelLab redraws (polish/raw/e2.png side on, se2.png three-quarter) and:
- stands the far foot on the near foot's ground line, by lengthening the far shin (bible 12.3,
  strict orthographic): the generator lifted it 4 px side on and 9 px in three-quarter view;
- turns the teal flecks it left on the stone legs' edge and on the trident to the colour beside them;
- drops stray specks and puts both views on one shared palette of 48 of their own colours. The
  master palette has no blue-green ramp, so his verdigris falls apart on it (`--master` shows it).

Run from the repository's root: python3 tools/art/warden_polish.py [--master OUT.png]
"""
import colorsys
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
POLISH = ROOT / "art" / "pixellab" / "bosses" / "drowned_warden" / "polish"
COLOURS = 48
# Side on, the near leg stands in front of the far one: (row, last column of the near leg).
NEAR_EDGE = [(199, 125), (205, 124), (210, 121), (215, 119), (220, 118), (223, 116), (226, 114), (230, 112),
             (231, 111), (235, 112), (237, 113), (239, 115), (240, 117), (242, 118), (255, 118)]
# view: (raw file, first row of the far shin, the rows drawn twice, near leg's edge by row or a column)
VIEWS = {
    "east": ("e2.png", 212, [214, 218, 222, 226], NEAR_EDGE),
    "south-east": ("se2.png", 212, [213, 215, 217, 219, 221, 223, 225, 227, 229], [(0, 115), (255, 115)]),
}
# Where a teal pixel is a fleck and not his bronze: (x0, y0, x1, y1).
STONE = {"east": [(60, 214, 119, 256)], "south-east": [(40, 182, 100, 256), (182, 0, 256, 78), (182, 94, 256, 256)]}


def oklab(rgb):
    a = np.asarray(rgb, float) / 255
    a = np.where(a <= 0.04045, a / 12.92, ((a + 0.055) / 1.055) ** 2.4)
    lms = a @ np.array([[0.4122214708, 0.2119034982, 0.0883024619], [0.5363325363, 0.6806995451, 0.2817188376],
                        [0.0514459929, 0.1073969566, 0.6299787005]])
    return np.cbrt(lms) @ np.array([[0.2104542553, 1.9779984951, 0.0259040371],
                                    [0.793617785, -2.428592205, 0.7827717662],
                                    [-0.0040720468, 0.4505937099, -0.808675766]])


def ground_line(a, first, twice, edge):
    """The far leg from row `first` down, with the rows `twice` repeated, behind the near leg."""
    ys, xs = zip(*edge)
    last = np.interp(np.arange(256), ys, xs).round().astype(int)
    rows = [y for y in range(first, 256) for _ in range(2 if y in twice else 1)][:256 - first]
    out = a.copy()
    for y, src in zip(range(first, 256), rows):
        row = a[src].copy()
        # Where the near leg hid the far one in the source row, its first seen pixel carries on.
        row[:last[src] + 1] = row[last[src] + 1]
        out[y, last[y] + 1:] = row[last[y] + 1:]
    # Side on, the trident's shaft stands beyond the far foot and does not move.
    shaft = 160 if a[200, 175, 3] else 256
    out[:, shaft:] = a[:, shaft:]
    return out


def drop_flecks(a, boxes):
    solid = a[..., 3] > 127
    teal = np.zeros(solid.shape, bool)
    for x0, y0, x1, y1 in boxes:
        for y in range(y0, y1):
            for x in range(x0, x1):
                if solid[y, x]:
                    h, l, s = colorsys.rgb_to_hls(*(a[y, x, :3] / 255.0))
                    teal[y, x] = 0.33 < h < 0.56 and s > 0.12 and l > 0.1
    out = a.copy()
    good = np.argwhere(solid & ~teal & (a[..., :3].max(-1) > 60))
    for y, x in np.argwhere(teal):
        out[y, x] = a[tuple(good[((good - (y, x)) ** 2).sum(1).argmin()])]
    return out, int(teal.sum())


def body_only(a):
    """The largest connected figure, fully opaque."""
    left = a[..., 3] > 127
    best = []
    for y, x in np.argwhere(left):
        if not left[y, x]:
            continue
        left[y, x] = False
        stack, part = [(y, x)], []
        while stack:
            b, e = stack.pop()
            part.append((b, e))
            for v in range(max(0, b - 1), min(256, b + 2)):
                for w in range(max(0, e - 1), min(256, e + 2)):
                    if left[v, w]:
                        left[v, w] = False
                        stack.append((v, w))
        best = max(best, part, key=len)
    keep = np.zeros(a.shape[:2], bool)
    keep[tuple(np.array(best).T)] = True
    out = np.zeros_like(a)
    out[keep] = a[keep]
    out[keep, 3] = 255
    return out


def shared_palette(views):
    px = np.concatenate([a[a[..., 3] > 0][:, :3] for a in views])
    u, count = np.unique(px, axis=0, return_counts=True)
    lab = oklab(u)
    # Farthest-first seeds, then k-means in OKLab; each centre becomes a colour the art has.
    picks = [int(count.argmax())]
    d = ((lab - lab[picks[0]]) ** 2).sum(1)
    while len(picks) < COLOURS:
        picks.append(int((d * np.sqrt(count)).argmax()))
        d = np.minimum(d, ((lab - lab[picks[-1]]) ** 2).sum(1))
    c = lab[picks]
    for _ in range(30):
        g = ((lab[:, None] - c[None]) ** 2).sum(-1).argmin(1)
        c = np.array([np.average(lab[g == k], axis=0, weights=count[g == k]) if (g == k).any() else c[k]
                      for k in range(COLOURS)])
    return u[[int(((lab - k) ** 2).sum(1).argmin()) for k in c]]


def snap(a, palette):
    keep = a[..., 3] > 0
    d = ((oklab(a[keep][:, :3])[:, None] - oklab(palette)[None]) ** 2).sum(-1)
    out = a.copy()
    out[keep, :3] = palette[d.argmin(1)]
    return out


def main():
    views = {}
    for name, (raw, first, twice, edge) in VIEWS.items():
        a = np.array(Image.open(POLISH / "raw" / raw).convert("RGBA"))
        a, flecks = drop_flecks(ground_line(a, first, twice, edge), STONE[name])
        views[name] = body_only(a)
        print(name, "flecks", flecks)
    if "--master" in sys.argv:
        hexes = json.loads((ROOT / "art" / "palette" / "master.json").read_text())["colors"]
        master = np.array([[int(h.lstrip("#")[i:i + 2], 16) for i in (0, 2, 4)] for h in hexes], np.uint8)
        Image.fromarray(np.hstack([snap(a, master) for a in views.values()])).save(sys.argv[sys.argv.index("--master") + 1])
    palette = shared_palette(views.values())
    for name, a in views.items():
        a = snap(a, palette)
        Image.fromarray(a).save(POLISH / f"{name}.png")
        px = a[a[..., 3] > 0][:, :3] / 255.0
        luma = px @ [0.2126, 0.7152, 0.0722]
        sat = (px.max(1) - px.min(1)) / np.maximum(px.max(1), 0.001)
        print(name, "colours", len(np.unique(px, axis=0)), "median luma %.2f, saturation %.2f" % (np.median(luma), sat.mean()))


if __name__ == "__main__":
    main()
