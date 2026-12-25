#!/usr/bin/env python3
"""Finishes the Marsh Hag Matriarch's base (pass 783) and lays out its review picture.

Takes the two PixelLab views (base/raw/e1.png side on, se1.png three-quarter), cleans the grey and white
flecks the generator left along the reeds' edge, drops loose pixels, and puts both views on one shared
palette of 48 of their own colors. The master palette has no olive, so her moss breaks into green and
orange speckle on it (--master shows it), as the Drowned Warden's verdigris did. Writes base/east.png, base/guard.png (the
same view, which every clip starts from) and base/south-east.png.

Run from the repository's root: python3 tools/art/hag_base.py [--master] [--review OUT.png]
Another guardian's base goes through the same steps: call main with its folder and name (bark_base.py).
"""
import json
import sys

import numpy as np
from PIL import Image, ImageDraw

from base_review import BG, DIM, INK, PANEL, ROOT, font, scaled, trim
from warden_polish import body_only, shared_palette, snap

BASE = ROOT / "art" / "pixellab" / "bosses" / "hag_matriarch" / "base"
VIEWS = {"east": "e1.png", "south-east": "se1.png"}


def drop_specks(a, reach=3, low=60, high=255):
    """Colorless pixels within `reach` of the outside: cut where they touch it, else the nearest reed color."""
    solid = a[..., 3] > 127

    def grown(m):
        p = np.pad(m, 1, constant_values=True)
        return p[1:-1, 1:-1] | p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]

    near = ~solid
    for _ in range(reach):
        near = grown(near)
    rgb = a[..., :3].astype(int)
    speck = solid & near & (rgb.min(-1) > low) & (rgb.max(-1) <= high) & (rgb.max(-1) - rgb.min(-1) < 14)
    good = np.argwhere(solid & ~speck & (rgb.max(-1) > 60))
    out = a.copy()
    for y, x in np.argwhere(speck):
        out[y, x] = a[tuple(good[((good - (y, x)) ** 2).sum(1).argmin()])]
    out[speck & grown(~solid), 3] = 0
    return out, int(speck.sum())


def review(views, out, foe, name):
    """Both views at 1x and 4x, with the current drawing and the hero at the game's own scale."""
    now = trim(Image.open(ROOT / "workbench" / "catalog" / "foes" / f"{foe}.png").convert("RGBA"))
    cell = json.loads((ROOT / "assets" / "sprites" / "hero_leather.json").read_text())["cell"]
    sheet = Image.open(ROOT / "assets" / "sprites" / "hero_leather.png").convert("RGBA")
    hero = trim(sheet.crop((0, 0, *cell)))
    east, se = (trim(Image.fromarray(views[v])) for v in VIEWS)
    big = [scaled(east, 4), scaled(se, 4)]
    cells = [(now, "in the game now"), (hero, "the hero"), (east, "side on (moves, attacks)"),
             (se, "three-quarter (stands still)")]
    w = max(sum(b.width for b in big) + 90, sum(max(im.width, 150) + 70 for im, _ in cells) + 50)
    floor = 290
    img = Image.new("RGBA", (w, floor + 80 + big[0].height + 40), BG)
    d = ImageDraw.Draw(img)
    d.text((16, 10), f"{name}: base for approval. No animation until you OK it.", font=font(17), fill=INK)
    d.text((16, 34), "Top: the game's scale at 1080p. Below: 4x.", font=font(13), fill=DIM)
    d.rectangle((16, 60, w - 16, floor + 30), fill=PANEL)
    x = 50
    for im, label in cells:
        img.alpha_composite(im, (x, floor - im.height))
        d.text((x, floor + 8), label, font=font(13), fill=DIM)
        x += max(im.width, 150) + 70
    d.rectangle((16, floor + 44, w - 16, img.height - 16), fill=PANEL)
    x = 30
    for b in big:
        img.alpha_composite(b, (x, img.height - 28 - b.height))
        x += b.width + 30
    img.convert("RGB").save(out)
    print("wrote", out, img.size)


def main(base=BASE, foe="hag_matriarch", title="The Marsh Hag Matriarch", greys=(60, 255), fix=None):
    hexes = json.loads((ROOT / "art" / "palette" / "master.json").read_text())["colors"]
    master = np.array([[int(h.lstrip("#")[i:i + 2], 16) for i in (0, 2, 4)] for h in hexes], np.uint8)
    views = {}
    for name, raw in VIEWS.items():
        a, specks = drop_specks(np.array(Image.open(base / "raw" / raw).convert("RGBA")), low=greys[0], high=greys[1])
        views[name] = body_only(fix(name, a) if fix else a)
        print(name, "specks", specks)
    palette = master if "--master" in sys.argv else shared_palette(list(views.values()))
    for name in views:
        a = views[name] = snap(views[name], palette)
        px = a[a[..., 3] > 0][:, :3] / 255.0
        sat = (px.max(1) - px.min(1)) / np.maximum(px.max(1), 0.001)
        print(name, "colors", len(np.unique(px, axis=0)), "median luma %.2f, saturation %.2f"
              % (np.median(px @ [0.2126, 0.7152, 0.0722]), sat.mean()))
        Image.fromarray(a).save(base / f"{name}.png")
    Image.fromarray(views["east"]).save(base / "guard.png")
    if "--review" in sys.argv:
        review(views, sys.argv[sys.argv.index("--review") + 1], foe, title)


if __name__ == "__main__":
    main()
