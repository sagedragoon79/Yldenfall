#!/usr/bin/env python3
"""Asks PixelLab for the lids of the Everbloom's core (design bible 12.301), painted over the base
Sean picked: the same eye shut, half shut, flung wide and starved. 9 generations a take.

Usage: python3 tools/art/core_paint.py ID [ID...] [--take=N]
Takes land in art/pixellab/bosses/everbloom_core/lids/<id>/<take>/. `core_eye.py` packs them.
"""
import sys
from concurrent.futures import ThreadPoolExecutor

from PIL import Image

from core_review import BASES, keyed
from shop_paint import b64, post

# The part of the base that is painted again: all of the eye, and the first of its vessels.
CROP = (32, 0, 288, 232)
KEEP = (" Everything else stays exactly as it is, pixel for pixel: the ruffled petals round it, the thorn claws under it, the vines at the sides, "
        "the size, the place and the colors. Crisp clean pixel art, dark one-pixel outline, light from the upper left. No text.")
LIDS = {
    "half": "Lower the heavy wrinkled purple eyelids so the eye is half shut, a narrow angry slit. The upper lid comes down over the top of the cyan crystal "
            "and the lower lid comes up a little. Only a narrow almond of cyan crystal shows between them.",
    "shut": "Close the eye completely. The heavy wrinkled purple upper eyelid comes all the way down and meets the lower eyelid in one dark curved seam. "
            "No crystal shows at all: only folded purple eyelids where the cyan eye was.",
    "wide": "Open the eye as wide as it goes, in rage. The purple eyelids are pulled back to thin tight folds, so the cyan crystal is taller and rounder and more of it shows.",
    "starved": "The eye is dead and starved. The crystal has gone out: it is dark slate blue and black, with no light and no glow, and the eyelids hang slack over its top half. "
               "All the glowing cyan veins are dark.",
}


def base():
    return keyed(Image.open(BASES / "base_eye" / "00.png")).crop(CROP)


def paint(which, take):
    body = {"image": {"type": "base64", "base64": b64(base()), "format": "png"}, "method": "text",
            "description": LIDS[which] + KEEP, "no_background": True, "seed": take}
    return post("edit-image-pro-flash", body, f"bosses/everbloom_core/lids/{which}/{take}",
                f"The Everbloom's core from the approved base, lids {which}, take {take}. Subscription generations")


def main():
    take = next((int(a[7:]) for a in sys.argv[1:] if a.startswith("--take=")), 1)
    names = [a for a in sys.argv[1:] if not a.startswith("--")] or sys.exit(__doc__)
    with ThreadPoolExecutor(4) as pool:
        for name, code in zip(names, pool.map(lambda n: paint(n, take), names)):
            print(name, code)


if __name__ == "__main__":
    main()
