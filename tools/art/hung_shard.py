#!/usr/bin/env python3
"""Packs the hung shard, the landmark of the Drift Well (design bible 12.249).

One PixelLab picture (art/pixellab/scenery/hung_shard/base.png), at the hero's 2x density, is put on
the master palette and parted. On top, side by side as the great bud is: the shard with no light in
it, and its light alone. Under them, one to a cell, the loose stones that hang round it, largest
first, which `HungShard` drifts each on its own.

Usage: python3 tools/art/hung_shard.py [--sheet OUT.png]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from great_bud import BODY, onto, parted, ramps

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art" / "pixellab" / "scenery" / "hung_shard" / "base.png"
OUT = ROOT / "assets" / "scenery" / "hung_shard.png"
STONES = 5                                   # how many loose stones are kept
CELL = 44                                    # a stone's cell, in canvas pixels


def pieces(solid):
    """The parts of `solid` that touch nowhere, corners counted as touching, largest first."""
    left = {(int(y), int(x)) for y, x in zip(*np.nonzero(solid))}
    out = []
    while left:
        todo = [left.pop()]
        part = list(todo)
        while todo:
            y, x = todo.pop()
            for at in ((y + dy, x + dx) for dy in (-1, 0, 1) for dx in (-1, 0, 1)):
                if at in left:
                    left.remove(at)
                    todo.append(at)
                    part.append(at)
        mask = np.zeros_like(solid)
        mask[tuple(np.array(part).T)] = True
        out.append(mask)
    return sorted(out, key=lambda m: -int(m.sum()))


def sheet():
    art = np.array(Image.open(SRC).convert("RGBA"))
    shard, *loose = pieces(art[..., 3] > 127)
    body = art * shard[..., None]
    # The rock's own lit edge is pale lilac, not light: only what is cyan burns.
    pale = shard & (art[..., 0].astype(int) >= art[..., 1]) & (art[..., 1:3].min(-1) > 150)
    body[pale, :3] = body[pale, :3] * 0.74
    body = parted(Image.fromarray(body[np.nonzero(shard)[0].min():]))
    out = Image.new("RGBA", (max(body.width, STONES * CELL), body.height + CELL))
    out.paste(body, (0, 0))
    for i, mask in enumerate(loose[:STONES]):
        rows, cols = np.nonzero(mask)
        stone = np.zeros_like(art)
        stone[mask, :3] = onto(art[mask][:, :3].astype(float), ramps(BODY))
        stone[mask, 3] = 255
        cut = Image.fromarray(stone[rows.min():rows.max() + 1, cols.min():cols.max() + 1])
        out.paste(cut, (i * CELL + (CELL - cut.width) // 2, body.height + (CELL - cut.height) // 2))
    return out


def main():
    out = sheet()
    if "--sheet" in sys.argv:
        look = Image.new("RGBA", out.size, (44, 28, 48, 255))
        look.alpha_composite(out)
        look.save(sys.argv[sys.argv.index("--sheet") + 1])
        return
    out.save(OUT, optimize=True)
    print(OUT, out.size)


if __name__ == "__main__":
    main()
