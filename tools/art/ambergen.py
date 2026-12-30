#!/usr/bin/env python3
"""The Heartwood's sap once it has set hard (design bible 4.4 and 12.265), from its PixelLab picture.

art/pixellab/scenery/hard_amber/base.png is one long pool in cross section, painted over a blockout in
scene_paint.py at the hero's 2x density. The blockout's four depths came out as ruled bands, so
they are dithered into each other here, and the bark-dark line under the crust goes honey dark.
The picture is laid beside its mirror so it runs on without a seam.

Writes assets/tiles/hard_amber.png, which `HardAmber` draws over a pool's cells.
Usage: python3 tools/art/ambergen.py [--sheet OUT.png]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art" / "pixellab" / "scenery" / "hard_amber" / "base.png"
OUT = ROOT / "assets" / "tiles" / "hard_amber.png"
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0
REACH = 14                         # rows either side of a band's edge that it is dithered over
CRUST = 17                         # the rows of the worn top edge


def ground(row):
    """The commonest color of a row: the clear amber between what is caught in it."""
    colors, n = np.unique(row.reshape(-1, 3), axis=0, return_counts=True)
    return colors[n.argmax()].astype(int)


def paint():
    art = np.array(Image.open(SRC).convert("RGB")).astype(int)
    h, w, _ = art.shape
    base = np.array([ground(art[y]) for y in range(h)])
    edges = [y for y in range(CRUST + 4, h - 1) if np.abs(base[y] - base[y - 1]).sum() > 12]
    out = art.copy()
    for e in edges:
        above, below = base[e - 1], base[e]
        for y in range(max(CRUST, e - REACH), min(h, e + REACH)):
            share = (y - e + REACH + 0.5) / (2 * REACH)      # how much of the row is the lower band
            low = np.tile(BAYER[y % 4], w // 4 + 1)[:w] < share
            mine = below if y >= e else above
            clear = np.abs(art[y] - mine).sum(1) < 10
            out[y][clear] = np.where(low[:, None], below, above)[clear]
    line = np.zeros((h, w), bool)
    line[8:CRUST + 5] = art[8:CRUST + 5].sum(2) < 110
    out[line] = (62, 34, 14)
    return Image.fromarray(np.concatenate([out, out[:, ::-1]], 1).astype(np.uint8))


def main():
    im = paint()
    im.save(OUT)
    if "--sheet" in sys.argv:
        im.resize((im.width * 2, im.height * 2), Image.NEAREST).save(sys.argv[sys.argv.index("--sheet") + 1])


if __name__ == "__main__":
    main()
