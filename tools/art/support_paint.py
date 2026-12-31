#!/usr/bin/env python3
"""Packs what the platforms stand on (design bible 12.253).

One PixelLab sheet a zone (art/pixellab/scenery/supports/ZONE/base.png), at the hero's 2x density, on a
flat key: four supports side by side under a deck. The key and the deck come off, each support goes on
the master palette, and it is cut to each height a platform can stand at (1 to 4 open tiles), its foot
kept whole. The deck's shade lies on its top and a contact shadow at its foot. assets/scenery/supports.json
says where each cut is, and `StandingSupport` lays them under the runs.

Usage: python3 tools/art/support_paint.py [--sheet OUT.png]
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from great_bud import onto, ramps

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art" / "pixellab" / "scenery" / "supports"
OUT = ROOT / "assets" / "scenery"
HEIGHTS = {h: (h * 16 + 13) * 2 for h in (1, 2, 3, 4)}  # open tiles under the deck: art rows, from the board to the floor
SHADE = 26          # how far down the deck's shade reaches, art rows
SHADE_DEEP = 0.42   # how bright a support is right under the board
SKIRT = 6           # how far the contact shadow runs past a foot, art px
SKIRT_H = 4
RIM = 16            # how many rows of splinters a broken top may lose
SPLINTER = 14       # and how few px a row of them has
BAYER = np.array([[0, 2], [3, 1]]) / 4.0 - 0.375

# Each zone: which side the key is on, how bright its supports stand (they are behind the play), its
# ramps, the ramps of what grows on them, the row its deck ends on, and each support as (name, first
# column, last column, cut), where `cut` is the row a shorter copy loses its rows from: 0 is its top.
# A fifth and a sixth number are the support's own brightness and how far it goes to grey, where the
# sheet painted one out of step with the rest.
ZONES = {
    "heartwood": {"key": "pink", "dim": 0.80, "body": ("night", "umber"), "grown": ("moss",), "deck": 29, "of": (
        ("stump", 0, 131, 0), ("root", 131, 178, 0), ("logs", 180, 274, 0), ("props", 275, 345, 0))},
    "haar": {"key": "pink", "dim": 0.92, "body": ("night", "umber", "ash"), "grown": ("moss",), "olive": 14, "deck": 10, "of": (
        ("piles", 0, 96, 0), ("split", 120, 163, 0), ("crib", 170, 282, 0), ("fork", 286, 358, 0))},
    "tower": {"key": "green", "dim": 1.12, "body": ("night", "stone", "umber"), "grown": (), "deck": 10, "of": (
        ("leg", 0, 132, 0), ("pipe", 142, 181, 0), ("brick", 194, 270, 0), ("jack", 276, 360, 52))},
    "boughs": {"key": "pink", "dim": 1.0, "body": ("night", "bark", "umber"), "grown": ("leaf",), "deck": 9, "of": (
        ("limb", 2, 107, 0, 0.8, 0.5), ("stem", 118, 168, 0), ("twist", 198, 272, 0), ("bundle", 288, 360, 0))},
    "hearthroot": {"key": "green", "dim": 0.84, "body": ("night", "stone", "bark", "umber"), "grown": (), "deck": 8, "of": (
        ("pier", 4, 126, 100), ("bowed", 136, 183, 0), ("post", 188, 288, 46), ("mixed", 290, 346, 0))},
    # Cut out of their picture by bloom_shelves.py (12.281).
    "evercrown": {"key": "green", "dim": 0.62, "body": ("night",), "grown": (), "deck": 6, "of": (
        ("stump", 0, 140, 0), ("stem", 164, 248, 0), ("fork", 262, 386, 0), ("sheaf", 387, 512, 0))},
}


def solid_of(rgb, key):
    """Where the key is not: its channels stand over the others, and the paper's white is no support."""
    a = rgb.astype(int)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    over = np.minimum(r, b) - g if key == "pink" else g - np.maximum(r, b)
    bright = np.minimum(r, b) if key == "pink" else g
    return ~((over > 60) | ((over > 34) & (bright > 110))) & (a.min(-1) < 228)


def whole(solid):
    """`solid` without specks: only pieces that hold together, of 24 px or more."""
    seen, keep = np.zeros(solid.shape, bool), np.zeros(solid.shape, bool)
    for y, x in np.argwhere(solid):
        if seen[y, x]:
            continue
        seen[y, x], piece, i = True, [(y, x)], 0
        while i < len(piece):
            cy, cx = piece[i]
            i += 1
            for ny in range(max(cy - 1, 0), min(cy + 2, solid.shape[0])):
                for nx in range(max(cx - 1, 0), min(cx + 2, solid.shape[1])):
                    if solid[ny, nx] and not seen[ny, nx]:
                        seen[ny, nx] = True
                        piece.append((ny, nx))
        if len(piece) >= 24:
            keep[tuple(np.array(piece).T)] = True
    return keep


def support(art, spec, x0, x1):
    """One support, cropped to itself: (rgb, solid)."""
    rgb = art[spec["deck"]:, x0:x1].astype(float)
    solid = whole(solid_of(rgb, spec["key"]))
    # A broken rim's splinters go: what meets the board is the support's body.
    row = rag = np.nonzero(solid.any(1))[0].min()
    while row < rag + RIM and solid[row].sum() < SPLINTER:
        solid[row] = False
        row += 1
    rows, cols = np.nonzero(solid)
    box = slice(rows.min(), rows.max() + 1), slice(cols.min(), cols.max() + 1)
    return rgb[box], solid[box]


def rows_for(have, want, cut):
    """Which rows a copy `want` tall is made of: short, it loses them from `cut` down; tall, a few are laid twice."""
    if want > have:
        return np.floor(np.arange(want) * have / want).astype(int)
    lost = have - want
    cut = min(cut, want)
    return np.concatenate([np.arange(cut), np.arange(cut + lost, have)])


def cut_to(rgb, solid, spec, want, cut, own=1.0, mute=0.0):
    rows = rows_for(len(rgb), want, cut)
    rgb, solid = rgb[rows], solid[rows]
    h, w = solid.shape
    y, x = np.mgrid[:h, :w]
    rgb = rgb * (1 - mute) + rgb.mean(-1, keepdims=True) * mute
    fall = np.clip(y / SHADE + BAYER[y % 2, x % 2] * 0.5, 0, 1)
    lit = rgb * (spec["dim"] * own * (SHADE_DEEP + (1 - SHADE_DEEP) * fall))[..., None]
    r, g, b = (rgb[..., i] for i in range(3))
    out = np.zeros((h, w + SKIRT * 2, 4), np.uint8)
    # The contact shadow: soft at the foot, on the air beside it, stepped as the rest of the picture is.
    foot = np.nonzero(solid[-6:].any(0))[0]
    if len(foot):
        for k in range(SKIRT_H):
            reach = SKIRT - k * 2 if k < 3 else 0
            a, z = foot.min() + SKIRT - reach, foot.max() + SKIRT + 1 + reach
            out[h - 1 - k, a:z] = (*ramps(("night",))[0].astype(int), 150 - k * 34)
    grown = solid & (g > r - spec.get("olive", -2)) & (g > b + 14) if spec["grown"] else np.zeros_like(solid)
    core = out[:, SKIRT:SKIRT + w]
    for where, names in ((solid & ~grown, spec["body"]), (grown, spec["grown"])):
        if where.any():
            core[where] = np.concatenate([onto(lit[where], ramps(names)), np.full((where.sum(), 1), 255)], 1)
    return out


def sheet(zone):
    """The zone's cuts in one picture, a row a height, and where each one is: {name: {h: [x, y, w, h]}}."""
    spec = ZONES[zone]
    art = np.array(Image.open(SRC / zone / "base.png").convert("RGB"))
    cuts, at, top = [], {}, 0
    for h, want in HEIGHTS.items():
        left = 0
        for name, x0, x1, cut, *own in spec["of"]:
            c = cut_to(*support(art, spec, x0, x1), spec, want, cut, *own)
            cuts.append((left, top, c))
            at.setdefault(name, {})[str(h)] = [left, top, c.shape[1], c.shape[0]]
            left += c.shape[1] + 2
        top += want + 2
    out = np.zeros((top, max(x + c.shape[1] for x, _, c in cuts), 4), np.uint8)
    for x, y, c in cuts:
        out[y:y + c.shape[0], x:x + c.shape[1]] = c
    return Image.fromarray(out), at


def main():
    made = {z: sheet(z) for z in ZONES}
    if "--sheet" in sys.argv:
        w = max(p.width for p, _ in made.values())
        look = Image.new("RGBA", (w * 2, made["tower"][0].height * 3), (58, 60, 74, 255))
        for i, (p, _) in enumerate(made.values()):
            look.alpha_composite(p, (i % 2 * w, i // 2 * p.height))
        look.save(sys.argv[sys.argv.index("--sheet") + 1])
        return
    for z, (p, _) in made.items():
        p.save(OUT / f"supports_{z}.png", optimize=True)
        print(z, p.size)
    text = json.dumps({z: at for z, (_, at) in made.items()}, indent=1) + "\n"
    (OUT / "supports.json").write_text(text, encoding="utf8", newline="")


if __name__ == "__main__":
    main()
