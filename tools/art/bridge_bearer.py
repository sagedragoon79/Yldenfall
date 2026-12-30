#!/usr/bin/env python3
"""Packs the Bridge Bearer, the landmark of the Fallen Bridge (design bible 12.268).

One PixelLab picture (art/pixellab/scenery/bridge_bearer/base.png), at the hero's 2x density, painted
on a flat magenta key over the blockout in scene_paint.py. The key comes off, and the statue goes on
the master palette in the cold stone of the storm. Two pictures, side by side: the statue in the
storm's dark, and the light of a far bolt on the edges that face it, which `BridgeBearer` flares.

Usage: python3 tools/art/bridge_bearer.py [--sheet OUT.png]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from broken_towers import specks
from great_bud import onto, ramps
from great_mill import keyed

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art" / "pixellab" / "scenery" / "bridge_bearer" / "base.png"
OUT = ROOT / "assets" / "scenery" / "bridge_bearer.png"
BODY = ("stone", "slate", "night")
VALUE = 0.62      # the picture's value: it stands under the play plane's
LIGHTEST = 140    # no channel of it reaches this
EDGE = 7          # how far in from an open edge the storm's light reaches, in canvas pixels
FACE = 96         # a painted tone over this faces the light


def lit_edge(solid):
    """The pixels within EDGE of open air to their left or over them: the side the break lies on."""
    out = np.zeros_like(solid)
    for k in range(1, EDGE + 1):
        for dy, dx in ((0, k), (k, 0), (k * 2 // 3, k * 2 // 3)):
            moved = np.zeros_like(solid)
            moved[dy:, dx:] = solid[:solid.shape[0] - dy, :solid.shape[1] - dx]
            out |= solid & ~moved
    return out


def sheet():
    art = np.array(Image.open(SRC).convert("RGBA"))
    solid = ~keyed(art)
    solid &= ~specks(solid)
    rgb = art[solid][:, :3].astype(float)
    shades = ramps(BODY)
    dark, light = np.zeros_like(art), np.zeros_like(art)
    dark[solid, :3] = onto(rgb * VALUE, shades[shades.max(1) < LIGHTEST])
    dark[solid, 3] = 255
    lit = lit_edge(solid) & (art[..., :3].mean(-1) > FACE)
    light[lit, :3] = onto(art[lit][:, :3].astype(float) * 1.15, ramps(("slate", "sky")))
    light[lit, 3] = 255
    return Image.fromarray(np.concatenate([dark, light], 1))


def main():
    out = sheet()
    if "--sheet" in sys.argv:
        w = out.width // 2
        look = Image.new("RGBA", (w * 2, out.height), (75, 85, 100, 255))
        for i in range(2):
            look.alpha_composite(out.crop((0, 0, w, out.height)), (w * i, 0))
        look.alpha_composite(out.crop((w, 0, w * 2, out.height)), (w, 0))
        look.save(sys.argv[sys.argv.index("--sheet") + 1])
        return
    out.save(OUT, optimize=True)
    print(OUT, out.size)


if __name__ == "__main__":
    main()
