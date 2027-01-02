#!/usr/bin/env python3
"""Asks PixelLab for the bark of the Tree's roots round the Everbloom's heart (design bible 12.302), painted
over blockouts that `heart_eye.py` draws, and for the base of a larger heart with a face, which waits for
Sean's OK. 9 generations a take.

Usage: python3 tools/art/heart_paint.py grip|root|face [...] [--take=N]
Takes land in art/pixellab/bosses/everbloom_heart/<id>/<take>/. `heart_eye.py` packs the roots.
"""
import sys
from concurrent.futures import ThreadPoolExecutor

from PIL import Image

import heart_eye
from core_review import BASES
from heart_eye import GRIP_BOX, HALF, HALVES_AT
from shop_paint import b64, post

KEY = (0, 255, 0, 255)
BARK = ("Repaint every brown shape as a gnarled ancient tree root of weathered reddish brown bark: deep dark cracks along its length, twisted fibers, "
        "knots, a few thin rootlets peeling off, torn pointed ends. Each root stays exactly where it is, with the same bends and the same thickness. ")
KEEP = ("The flat bright green background stays flat bright green. Crisp clean pixel art, dark one-pixel outline, light from the upper left, no glow, no leaves, "
        "no moss. No text.")
FACE = ("This is the giant heart of a monstrous flower, seen straight from the front. Keep the cyan crystal eye with its purple eyelids as it is. Under the eye the "
        "wrinkled purple flesh splits in one wide crooked downturned maw, half open and pitch black inside, with long uneven fangs of dark brown bark thorn above and below. "
        "The teeth are brown wood, not crystal, and do not glow. Two heavy slanted ridges of dark bark thorns make an angry brow over the eye. Ruffled violet petals "
        "frame the whole head. Only the eye glows. ")

def blockout(which):
    if which == "face":
        out = Image.new("RGBA", (256, 256), KEY)
        out.paste(Image.open(BASES / "base_eye" / "00.png").convert("RGBA").crop((32, 14, 288, 240)), (0, 0))
        return out
    if which == "grip":
        px = heart_eye.grip_blockout().crop(GRIP_BOX)
    else:
        tall = heart_eye.lash_blockout()
        px = Image.new("RGBA", (256, HALF))
        px.paste(tall.crop((0, 0, tall.width, HALF)), (HALVES_AT[0], 0))
        px.paste(tall.crop((0, tall.height - HALF, tall.width, tall.height)), (HALVES_AT[1], 0))
    out = Image.new("RGBA", px.size, KEY)
    out.alpha_composite(px)
    return out


def paint(which, take):
    body = {"image": {"type": "base64", "base64": b64(blockout(which)), "format": "png"}, "method": "text",
            "description": (FACE if which == "face" else BARK) + KEEP, "no_background": False, "seed": take}
    what = {"grip": "the Tree's roots wound over it", "root": "the Tree's root lashing up", "face": "a base with a face, for Sean's OK"}[which]
    return post("edit-image-pro-flash", body, f"bosses/everbloom_heart/{which}/{take}", f"The Everbloom's heart: {what}, take {take}. Subscription generations")


def main():
    take = next((int(a[7:]) for a in sys.argv[1:] if a.startswith("--take=")), 1)
    names = [a for a in sys.argv[1:] if not a.startswith("--")] or sys.exit(__doc__)
    with ThreadPoolExecutor(3) as pool:
        for name, code in zip(names, pool.map(lambda n: paint(n, take), names)):
            print(name, code)


if __name__ == "__main__":
    main()
