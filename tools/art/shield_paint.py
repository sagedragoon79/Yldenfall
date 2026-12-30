#!/usr/bin/env python3
"""The 128 px hero's three shields (design bible 12.273), painted over the shop's own pictures of
them so the shield he bought is the one on his arm. Each ware (art/pixellab/shop/wares/) is squeezed
to a shield turned toward the way he faces, at its final size, and PixelLab paints it properly.

Usage: python3 tools/art/shield_paint.py --paint ID [ID...] [--take=N]   5 generations each
       python3 tools/art/shield_paint.py                 packs the kept takes into assets/sprites/shields/
       python3 tools/art/shield_paint.py --sheet OUT.png  looks at them: blockout, every take, the kept one
Takes land in art/pixellab/hero128/shields/<id>/<take>/.
"""
import colorsys
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image

from shop_paint import ROOT, b64, post

WARES = ROOT / "art" / "pixellab" / "shop" / "wares"
TAKES = ROOT / "art" / "pixellab" / "hero128" / "shields"
OUT = ROOT / "assets" / "sprites" / "shields"
SIDE = 64
# Just under the saturation the hero's dye shader keys at (0.5).
KEY_SAT = 0.46
# Each shield's height, and its width turned, in the hero's texels (he stands about 120), and its words.
SHIELDS = {
    "small_shield": ((21, 36), "a small round wooden buckler with an iron rim and a domed iron boss"),
    "large_shield": ((20, 60), "a tall kite shield of red-painted wood with an iron rim, iron bands and a pale painted tree"),
    "magic_shield": ((19, 54), "a tall heater shield of violet enamel with a gold rim and a large pale pink crystal in its middle"),
}
WORDS = ("Redraw this as %s, held up on a fighter's arm and seen from the side in a side-scrolling game. The shield is turned to face right: "
         "its painted front is seen at a steep angle, so it is narrow, and its curved front bulges toward the right. Its thick rim edge shows down the left side. "
         "Keep exactly the same size, place, height and narrow width. Upright, straight. Crisp clean pixel art, dark one-pixel outline, light from the upper left. "
         "Only the shield: no arm, no hand, no person, no shadow.")
# The take kept for each.
KEPT = {"small_shield": 1, "large_shield": 1, "magic_shield": 1}


def blockout(shield):
    size, _ = SHIELDS[shield]
    ware = Image.open(WARES / shield / "00.png").convert("RGBA")
    ware = ware.crop(ware.getbbox()).resize(size, Image.LANCZOS)
    ware.putalpha(ware.getchannel("A").point(lambda a: 255 if a >= 128 else 0))
    im = Image.new("RGBA", (SIDE, SIDE))
    im.paste(ware, ((SIDE - size[0]) // 2, (SIDE - size[1]) // 2), ware)
    return im


def paint(shield, take):
    body = {"image": {"type": "base64", "base64": b64(blockout(shield)), "format": "png"}, "method": "text",
            "description": WORDS % SHIELDS[shield][1], "no_background": True, "seed": take}
    return post("edit-image-pro-flash", body, f"hero128/shields/{shield}/{take}", f"{shield} on the hero's arm, take {take}. Subscription generations")


def unkeyed(im):
    """Moves every texel hero_dye.gdshader would read as his hair or his cloak out of its reach, so a
    dye never colours the shield: the Warding Shield's enamel is close to the violet of his hair."""
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
            if a and s > KEY_SAT and (0.24 <= h <= 0.43 or 0.71 <= h <= 0.91):
                px[x, y] = tuple(round(c * 255) for c in colorsys.hsv_to_rgb(h, KEY_SAT, v)) + (a,)
    return im


def kept(shield):
    im = Image.open(TAKES / shield / str(KEPT[shield]) / "00.png").convert("RGBA")
    im.putalpha(im.getchannel("A").point(lambda a: 255 if a >= 128 else 0))
    return unkeyed(im.crop(im.getbbox()))


def main():
    args = sys.argv[1:]
    if "--paint" in args:
        take = next((int(a[7:]) for a in args if a.startswith("--take=")), 1)
        ids = [a for a in args if not a.startswith("--")]
        with ThreadPoolExecutor(3) as pool:
            for shield, ok in zip(ids, pool.map(lambda s: paint(s, take), ids)):
                print(shield, "ok" if ok else "FAILED")
        return
    if "--sheet" in args:
        rows = [[blockout(s)] + [Image.open(p).convert("RGBA") for p in sorted((TAKES / s).glob("*/00.png"))] for s in SHIELDS]
        sheet = Image.new("RGBA", (max(map(len, rows)) * SIDE, len(rows) * SIDE), (70, 74, 90, 255))
        for y, row in enumerate(rows):
            for x, im in enumerate(row):
                sheet.alpha_composite(im, (x * SIDE, y * SIDE))
        sheet.resize((sheet.width * 5, sheet.height * 5), Image.NEAREST).save(args[args.index("--sheet") + 1])
        return
    OUT.mkdir(parents=True, exist_ok=True)
    for shield in SHIELDS:
        im = kept(shield)
        im.save(OUT / f"{shield}.png")
        print(shield, im.size)


if __name__ == "__main__":
    main()
