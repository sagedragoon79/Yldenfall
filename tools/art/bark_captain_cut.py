#!/usr/bin/env python3
"""Cuts the Bark Knight Captain's bough lance off his approved base (design bible 8, pass 818), pixel for
pixel, and stands both on a 256 px canvas: base/bare.png is he with an empty fist, which every clip that
moves is made from, base/armed.png and base/armed-se.png the two approved views, and clips/lance/00.png the
lance alone, which the game turns at that fist, behind his fingers.
Run from the repository's root: python3 tools/art/bark_captain_cut.py"""
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parents[2] / "art" / "pixellab" / "bosses" / "bark_captain"
# Where the base's 208 px canvas sits on the clips' own.
AT = (17, 56)
# The rows his fingers close over the shaft, and the shaft's columns, on the base's canvas.
FIST, SHAFT = (79, 95), (124, 131)


def on_canvas(a):
    im = Image.new("RGBA", (256, 256))
    im.paste(Image.fromarray(a), AT)
    return im


def main():
    a = np.array(Image.open(HERE / "base" / "east.png").convert("RGBA"))
    shaft = np.zeros(a.shape[:2], bool)
    shaft[:FIST[0], 119:] = True
    shaft[FIST[1] + 1:FIST[1] + 4, SHAFT[0]:] = True
    shaft[FIST[1] + 4:, 120:] = True
    bare, lance = a.copy(), np.zeros_like(a)
    lance[shaft] = a[shaft]
    lance[FIST[1] + 1:FIST[1] + 4, :SHAFT[0]] = 0
    bare[shaft] = 0
    # The shaft his hand hides is the plain stretch above it again.
    rows = FIST[1] + 1 - FIST[0]
    lance[FIST[0]:FIST[1] + 1, SHAFT[0]:SHAFT[1]] = a[FIST[0] - rows:FIST[0], SHAFT[0]:SHAFT[1]]
    (HERE / "clips" / "lance").mkdir(parents=True, exist_ok=True)
    on_canvas(bare).save(HERE / "base" / "bare.png")
    on_canvas(lance).save(HERE / "clips" / "lance" / "00.png")
    on_canvas(a).save(HERE / "base" / "armed.png")
    on_canvas(np.array(Image.open(HERE / "base" / "south-east.png").convert("RGBA"))).save(HERE / "base" / "armed-se.png")


if __name__ == "__main__":
    main()
