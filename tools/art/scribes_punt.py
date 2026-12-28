#!/usr/bin/env python3
"""Packs the scribe's punt in its bog oak, the landmark of the Marsh Road (design bible 12.246).

One PixelLab picture (art/pixellab/scenery/scribes_punt/base.png), at the hero's 2x density, is put on
the master palette and parted in two pictures, side by side: the oak, the punt and the scribe in their
own dark, and the light alone (the lamp's flame and the rims it throws), which `ScribesPunt` flickers.

Usage: python3 tools/art/scribes_punt.py [--sheet OUT.png]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from great_bud import onto, ramps
from root_cradle import among

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art" / "pixellab" / "scenery" / "scribes_punt" / "base.png"
OUT = ROOT / "assets" / "scenery" / "scribes_punt.png"
BODY = ("night", "bark", "umber", "ash", "moss")
LIGHT = ("gold",)
SHINES = ("fdd25b", "e09b40", "f7a736", "fdfbf1", "c68a4d")   # the picture's own colors of the flame and its rims
HALO = ("98784c",)                          # a flat disc drawn round the lamp: the game lays its own glow
LAMP = (slice(205, 260), slice(340, 400))   # where the lamp hangs in the picture, rows and columns
UNLIT = 0.5                                 # how bright what the light falls on is without it


def sheet():
    art = np.array(Image.open(SRC).convert("RGBA"))
    solid = art[..., 3] > 127
    halo = np.zeros_like(solid)
    halo[LAMP] = among(art[LAMP][..., :3].reshape(-1, 3).astype(float), HALO).reshape(halo[LAMP].shape)
    solid &= ~halo
    rows, cols = np.nonzero(solid)
    top, foot = rows.min(), rows.max() + 1
    mid = art.shape[1] // 2
    half = max(mid - cols.min(), cols.max() + 1 - mid) + 1
    half += half % 2
    art, solid = art[top:foot, mid - half:mid + half], solid[top:foot, mid - half:mid + half]
    rgb = art[solid][:, :3].astype(float)
    lit = among(rgb, SHINES)
    dark, light = np.zeros_like(art), np.zeros_like(art)
    body = onto(rgb * np.where(lit, UNLIT, 1.0)[:, None], ramps(BODY))
    glow = np.zeros((len(rgb), 4), np.uint8)
    glow[lit, :3] = onto(rgb[lit], ramps(LIGHT))
    glow[lit, 3] = 255
    dark[solid] = np.concatenate([body, np.full((len(rgb), 1), 255)], 1).astype(np.uint8)
    light[solid] = glow
    return Image.fromarray(np.concatenate([dark, light], 1))


def main():
    out = sheet()
    if "--sheet" in sys.argv:
        w = out.width // 2
        look = Image.new("RGBA", (w * 2, out.height), (38, 52, 48, 255))
        for i in range(2):
            look.alpha_composite(out.crop((0, 0, w, out.height)), (w * i, 0))
        look.alpha_composite(out.crop((w, 0, w * 2, out.height)), (0, 0))
        look.save(sys.argv[sys.argv.index("--sheet") + 1])
        return
    out.save(OUT, optimize=True)
    print(OUT, out.size)


if __name__ == "__main__":
    main()
