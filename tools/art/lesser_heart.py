#!/usr/bin/env python3
"""Packs the lesser heart, the landmark of the Heart Stair (design bible 12.247).

Two PixelLab pictures at the hero's 2x density (art/pixellab/scenery/lesser_heart/): the heart
(base.png), and the braided trunk it hangs from (trunk.png), whose foot meets the heart's vessels
behind the slab that has grown round them. Together they are put on the master palette and parted
in two pictures, side by side, as the great bud is: the heart with no light in it, and the light
alone, which `LesserHeart` beats and puts out once the Everbloom is cut.

Usage: python3 tools/art/lesser_heart.py [--sheet OUT.png]
"""
import sys
from pathlib import Path

from PIL import Image

from great_bud import parted

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art" / "pixellab" / "scenery" / "lesser_heart"
TRUNK = 220                                  # how much of the trunk stands over the heart, in canvas pixels
OUT = ROOT / "assets" / "scenery" / "lesser_heart.png"


def sheet():
    heart = Image.open(SRC / "base.png").convert("RGBA")
    top, foot = heart.getbbox()[1], heart.getbbox()[3]
    both = Image.new("RGBA", (heart.width, TRUNK + foot - top))
    both.paste(Image.open(SRC / "trunk.png").convert("RGBA").crop((0, 0, heart.width, TRUNK)), (0, 0))
    both.paste(heart.crop((0, top, heart.width, foot)), (0, TRUNK))
    return parted(both)


def main():
    out = sheet()
    if "--sheet" in sys.argv:
        w = out.width // 2
        look = Image.new("RGBA", (w * 2, out.height), (44, 28, 48, 255))
        for i in range(2):
            look.alpha_composite(out.crop((0, 0, w, out.height)), (w * i, 0))
        look.alpha_composite(out.crop((w, 0, w * 2, out.height)), (0, 0))
        look.save(sys.argv[sys.argv.index("--sheet") + 1])
        return
    out.save(OUT, optimize=True)
    print(OUT, out.size)


if __name__ == "__main__":
    main()
