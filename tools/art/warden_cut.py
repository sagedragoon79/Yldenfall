#!/usr/bin/env python3
"""Cuts the Drowned Warden's trident off his approved base (design bible 8.10), pixel for pixel:
polish/bare.png is he with an empty fist, which every clip that swings the trident is made from, and
clips/trident/00.png the trident alone, which the game turns at that fist, behind his body.
Run from the repository's root: python3 tools/art/warden_cut.py"""
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parents[2] / "art" / "pixellab" / "bosses" / "drowned_warden"
FIST = (134, 164)  # the rows his fingers close over the shaft


def main():
    a = np.array(Image.open(HERE / "polish" / "east.png").convert("RGBA"))
    shaft = np.zeros(a.shape[:2], bool)
    shaft[:128, 154:] = True
    shaft[128:FIST[0], 174:] = True
    shaft[FIST[1] + 1:, 160:] = True
    bare, trident = a.copy(), np.zeros_like(a)
    trident[shaft] = a[shaft]
    bare[shaft] = 0
    # The shaft his hand hides is the stretch above it again.
    trident[126:166, 174:185] = a[86:126, 174:185]
    Image.fromarray(bare).save(HERE / "polish" / "bare.png")
    (HERE / "clips" / "trident").mkdir(parents=True, exist_ok=True)
    Image.fromarray(trident).save(HERE / "clips" / "trident" / "00.png")


if __name__ == "__main__":
    main()
