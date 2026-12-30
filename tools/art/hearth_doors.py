#!/usr/bin/env python3
"""Packs the two great doors on the Fountain Plaza (design bible 12.275), the Reeve's Hall's and the temple's.

One PixelLab picture (art/pixellab/scenery/hearth_doors/base.png), at the hero's 2x density, painted on a flat
magenta key over the blockout in scene_paint.py. `DoorMarker` stands each on its sill, by the room it leads to.

Usage: python3 tools/art/hearth_doors.py [--sheet OUT.png]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from broken_towers import specks
from great_bud import onto, ramps
from great_mill import keyed
from town_backdrop import lights

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art" / "pixellab" / "scenery" / "hearth_doors" / "base.png"
OUT = ROOT / "assets" / "scenery" / "hearth_doors.png"
CELL = (144, 176)            # one door's box, its sill on the bottom row and its middle on the box's
HALVES = (0, 160, 320)       # the picture's two halves


def door(px):
    solid = ~keyed(px)
    solid &= ~specks(solid)
    out = np.zeros_like(px)
    out[solid, :3] = onto(px[solid][:, :3].astype(float), ramps(("night", "umber", "stone", "ember", "slate", "moss", "gold")))
    out[solid, 3] = 255
    x0, y0, x1, y1 = Image.fromarray(out).getbbox()
    cell = Image.new("RGBA", CELL)
    cell.paste(Image.fromarray(out).crop((x0, y0, x1, y1)), ((CELL[0] - (x1 - x0)) // 2, CELL[1] - (y1 - y0)))
    return lights(cell)


def sheet():
    art = np.array(Image.open(SRC).convert("RGBA"))
    out = Image.new("RGBA", (CELL[0] * 2, CELL[1]))
    for i in range(2):
        out.paste(door(art[:, HALVES[i]:HALVES[i + 1]]), (CELL[0] * i, 0))
    return out


def main():
    out = sheet()
    if "--sheet" in sys.argv:
        big = Image.new("RGBA", out.size, (70, 60, 84, 255))
        big.alpha_composite(out)
        big.resize((out.width * 3, out.height * 3), Image.NEAREST).save(sys.argv[sys.argv.index("--sheet") + 1])
        return
    out.save(OUT, optimize=True)
    print(OUT, out.size)


if __name__ == "__main__":
    main()
