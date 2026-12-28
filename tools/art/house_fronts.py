#!/usr/bin/env python3
"""Finishes and packs the towns' painted houses (pass 791, design bible 12.213).

Each house is one PixelLab picture in art/pixellab/houses/<name>/base.png, painted at the
hero's 2x density over a blockout by house_paint.py. This script cleans it, sets it in the
ground, gives a door its last few rows (RAISE), and packs it into assets/sprites/house_<name>
with a "lit" row and, for a town that waits for its people, a "dark" row: the same picture
with its panes out and boards nailed over them.

The door and the panes are in the picture's own pixels (left, top, right, bottom). They go
into the manifest's "flags" in world pixels from the origin, so the game knows where
to hang the window light and the tests can hold a door against the people beside it.

Usage: python3 tools/art/house_fronts.py [--sheet OUT.png]
"""
import json
import sys

import numpy as np
from PIL import Image, ImageDraw

from pixellab_objects import OUT, PAD, ROOT, limit_palette

SRC = ROOT / "art" / "pixellab" / "houses"
DENSITY = 2
# name: door opening, panes, and whether the house stands dark until its people return.
# "foot": the row it is sunk to in the ground. "wipe": a box to clear (smoke that would hang still).
HOUSES = {
    "amberlee_stump": {"door": (126, 303, 198, 416), "panes": [(146, 115, 179, 176), (225, 306, 248, 341)], "foot": 430, "dark": True},
    "amberlee_root": {"door": (133, 222, 192, 343), "panes": [(258, 228, 338, 276), (212, 116, 242, 146)], "dark": True},
    "amberlee_shop": {"door": (244, 230, 319, 367), "panes": [(104, 244, 210, 320), (182, 105, 236, 160)], "dark": True},
    "kettleforge_larder": {"door": (163, 206, 238, 322), "panes": [(69, 216, 131, 269), (270, 216, 333, 269)]},
    "kettleforge_infirmary": {"door": (173, 163, 243, 287), "panes": [(70, 194, 99, 228), (320, 194, 349, 228), (194, 53, 224, 84)]},
    "lampwick_keysmith": {"door": (193, 284, 259, 405), "panes": [(94, 293, 142, 350), (84, 172, 108, 199), (246, 172, 268, 199)]},
    "lampwick_widow": {"door": (189, 216, 259, 349), "panes": [(84, 227, 130, 280), (326, 228, 362, 282)]},
    "lampwick_lamplighter": {"door": (56, 320, 117, 441), "panes": [(152, 321, 188, 386), (114, 92, 142, 122)], "wipe": (70, 0, 94, 29)},
    "polesend_tavern": {"door": (204, 177, 280, 299), "panes": [(83, 188, 165, 238), (301, 78, 324, 100)], "foot": 318},
    "polesend_ferry": {"door": (87, 159, 151, 298), "panes": [(240, 177, 285, 232), (196, 71, 221, 98)]},
    "sylvarre_bower": {"door": (159, 284, 226, 420), "panes": [(158, 138, 227, 226), (87, 304, 118, 374), (267, 304, 299, 374)]},
    "sylvarre_weaver": {"door": (155, 194, 248, 321), "panes": [(62, 202, 125, 272), (186, 100, 218, 135)]},
    "carillon_armorer": {"door": (79, 262, 149, 416), "panes": [(236, 270, 280, 367), (158, 145, 196, 182)]},
    "carillon_grocer": {"door": (158, 248, 221, 364), "panes": [(258, 264, 368, 332), (90, 214, 106, 252)], "wipe": (300, 0, 400, 84)},
}
# Doors painted a hair under the hero's 118 px. The house grows "by" rows along the least seen
# line across it. "arch" is how far down the door's curved head comes, "roof" the row the
# repeat stays under, "keep" what may not be cut or doubled (panes are kept too). A few rows
# only: a door stretched by 20 looks it (Sean, 2026-12-28), so a lower one is painted again.
RAISE = {
    "amberlee_stump": {"by": 10, "arch": 40, "roof": 270, "keep": [(120, 330, 205, 346), (120, 383, 205, 398), (182, 355, 196, 380)]},
    "kettleforge_larder": {"by": 6, "arch": 6, "roof": 205, "keep": [(160, 224, 242, 246), (160, 280, 242, 300), (212, 250, 238, 282), (0, 264, 400, 284)]},
    "carillon_grocer": {"by": 8, "arch": 24, "roof": 268, "keep": [(155, 276, 215, 296), (155, 334, 215, 356), (204, 304, 222, 328), (240, 215, 392, 342)]},
}
# A loose piece smaller than this many pixels is a leftover, not a part of the house.
CRUMB = 100
UNLIT = [(18, 15, 25), (28, 26, 40), (44, 42, 56)]
BOARD, BOARD_LIT, BOARD_EDGE = (98, 60, 38), (128, 84, 52), (30, 18, 20)


def scraps_off(im):
    """Drops every loose crumb; a bell on its hook is no crumb."""
    alpha = im.getchannel("A").point(lambda a: 255 if a >= 128 else 0)
    w, h = im.size
    px = alpha.load()
    seen, pieces = set(), []
    for y in range(h):
        for x in range(w):
            if px[x, y] and (x, y) not in seen:
                seen.add((x, y))
                piece, stack = [], [(x, y)]
                while stack:
                    i, j = stack.pop()
                    piece.append((i, j))
                    for q in ((i + a, j + b) for a in (-1, 0, 1) for b in (-1, 0, 1)):
                        if 0 <= q[0] < w and 0 <= q[1] < h and px[q] and q not in seen:
                            seen.add(q)
                            stack.append(q)
                pieces.append(piece)
    out = Image.new("RGBA", im.size)
    for piece in pieces:
        if len(piece) >= CRUMB:
            for q in piece:
                out.putpixel(q, im.getpixel(q)[:3] + (255,))
    return out


def shaded(im):
    """The bower's roof kept the blockout's flat brown between its branches: that is leaf shadow now."""
    out = im.copy()
    rng = np.random.default_rng(12213)
    streak = rng.integers(0, 6, (im.height // 5 + 2, im.width // 2 + 2))
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = im.getpixel((x, y))
            if a and max(abs(r - 107), abs(g - 77), abs(b - 52)) <= 14:
                k = streak[(y + x // 2 * 3 % 5) // 5, x // 2]
                out.putpixel((x, y), [(30, 36, 32), (30, 36, 32), (30, 36, 32), (40, 50, 38), (40, 50, 38), (54, 66, 44)][k] + (255,))
    return out


def raised(im, n, spec, door, panes):
    """The house with n more rows under its roof. Over the seam the picture is as it was, under
    it n rows lower, so the n rows above the seam stand twice. The seam is the line across the
    house where the two agree best. Returns the picture and where the seam runs, per column."""
    a = np.asarray(im).astype(float)
    a[..., :3] *= a[..., 3:] / 255
    h, w = a.shape[:2]
    # cost[y, x]: how ill the row over a seam at y meets the row under it.
    cost = np.full((h + 1, w), 0.0)
    diff = np.abs(a[n:] - a[:-n]).sum(axis=2)  # diff[y]: row y + n against row y
    cost[n:h] = diff
    ban = np.zeros((h + 1, w), bool)
    ban[: spec["roof"] + n] = True
    ban[im.getbbox()[3] - 2 :] = True
    ban[: door[1] + spec["arch"] + n, door[0] : door[2]] = True
    ban[door[3] - 2 :, door[0] : door[2]] = True
    for x0, y0, x1, y1 in spec["keep"] + panes:
        ban[max(y0 + 1, 0) : y1 + n, max(x0, 0) : x1] = True
    cost[ban] = 1e7
    # Between two columns the seam may jump, and pays for the wall it cuts down the side.
    run = np.zeros((h + 2, w))
    run[1:] = np.cumsum(np.where(cost >= 1e7, 400, cost), axis=0)
    ys = np.arange(h + 1)
    best, back = cost[:, 0].copy(), []
    for x in range(1, w):
        side = np.abs(run[ys, x][:, None] - run[ys, x][None, :]) + 6 * np.abs(ys[:, None] - ys[None, :])
        total = side + best[None, :]
        back.append(total.argmin(axis=1))
        best = total.min(axis=1) + cost[:, x]
    seam = [int(best.argmin())]
    for b in reversed(back):
        seam.append(int(b[seam[-1]]))
    seam.reverse()
    assert best.min() < 1e7, "no way across that spares what must be kept"
    src = np.asarray(im)
    out = np.zeros((h + n, w, 4), np.uint8)
    for x, y in enumerate(seam):
        out[:y, x] = src[:y, x]
        out[y:, x] = src[y - n :, x]
    return Image.fromarray(out), seam


def moved(box, seam, n):
    """Where a box went: the seam ran over it, under it, or through it."""
    x0, y0, x1, y1 = box
    ys = seam[max(x0, 0) : x1]
    down = n if max(ys) <= y0 + n else 0
    return (x0, y0 + down, x1, y1 + (n if min(ys) < y1 else 0))


def dark(im, panes):
    """The house with nobody home: no light in the panes, and boards across them."""
    out = im.copy()
    d = ImageDraw.Draw(out)
    for x0, y0, x1, y1 in panes:
        half = 5 if y1 - y0 > 44 else 3
        for y in range(y0, y1):
            for x in range(x0, x1):
                r, g, b, a = out.getpixel((x, y))
                if a and r > 120 and r - b > 50 and g > 0.42 * r:
                    out.putpixel((x, y), UNLIT[0 if r < 170 else 1 if r < 235 else 2] + (255,))
        for k, at in enumerate((0.3, 0.72)):
            y = round(y0 + (y1 - y0) * at)
            tilt = 2 if k else -2
            for x in range(x0 - 3, x1 + 3):
                yy = y + round(tilt * ((x - x0) / max(x1 - x0, 1) - 0.5) * 2)
                d.line([(x, yy - half), (x, yy + half)], fill=BOARD + (255,))
                out.putpixel((x, yy - half), BOARD_LIT + (255,))
                out.putpixel((x, yy + half), BOARD_EDGE + (255,))
            for x in (x0 - 1, x1):
                out.putpixel((x, y + (-tilt if x < x0 else tilt)), UNLIT[2] + (255,))
    return out


def rect(box, left, top, origin):
    """A box in the picture's pixels as [x, y, w, h] in world pixels from the origin."""
    x0, y0, x1, y1 = box
    return [(x0 - left - origin[0]) / DENSITY, (y0 - top - origin[1]) / DENSITY, (x1 - x0) / DENSITY, (y1 - y0) / DENSITY]


def build(name):
    spec = HOUSES[name]
    door, panes = spec["door"], spec["panes"]
    im = Image.open(SRC / name / "base.png").convert("RGBA")
    if "wipe" in spec:
        im.paste((0, 0, 0, 0), spec["wipe"])
    if "foot" in spec:
        im = im.crop((0, 0, im.width, spec["foot"]))
    im = scraps_off(shaded(im) if name == "sylvarre_bower" else im)
    if name in RAISE:
        n = RAISE[name]["by"]
        im, seam = raised(im, n, RAISE[name], door, panes)
        door = moved(door, seam, n)
        panes = [moved(p, seam, n) for p in panes]
    left, top, right, bottom = im.getbbox()
    left, top, right = left - PAD, top - PAD, right + PAD
    rows = [("lit", im)] + ([("dark", dark(im, panes))] if spec.get("dark") else [])
    cell = (right - left, bottom - top)
    sheet = Image.new("RGBA", (cell[0], cell[1] * len(rows)))
    for r, (_, frame) in enumerate(rows):
        sheet.paste(frame.crop((left, top, right, bottom)), (0, r * cell[1]))
    sheet = limit_palette(sheet)
    mask = Image.new("RGBA", sheet.size)
    mask.paste((255, 255, 255, 255), mask=sheet.getchannel("A"))
    origin = (cell[0] // 2, cell[1])
    manifest = {
        "cell": list(cell), "origin": list(origin), "columns": 1, "density": DENSITY, "own_palette": True,
        "flags": {"door": rect(door, left, top, origin), "panes": [rect(p, left, top, origin) for p in panes]},
        "animations": {anim: {"row": r, "frames": [{}], "seq": [0], "fps": 1, "loop": True} for r, (anim, _) in enumerate(rows)},
    }
    sheet.save(OUT / f"house_{name}.png")
    mask.save(OUT / f"house_{name}_mask.png")
    with open(OUT / f"house_{name}.json", "w", newline="\n") as f:
        f.write(json.dumps(manifest, indent=1) + "\n")
    print(f"house_{name}: {cell[0] / 2} x {cell[1] / 2} px in the world, door {manifest['flags']['door'][3]} high")
    return sheet, manifest


def contact(built, path):
    """Every house at 2x with its door and panes outlined, to check the boxes."""
    w = max(s.width for s, _ in built) * 2 + 20
    h = max(s.height for s, _ in built) + 20
    out = Image.new("RGBA", (w * 5, h * 2 * ((len(built) + 4) // 5)), (60, 60, 80, 255))
    d = ImageDraw.Draw(out)
    for i, (s, m) in enumerate(built):
        x, y = (i % 5) * w, (i // 5) * h * 2
        out.alpha_composite(s, (x, y))
        ch = m["cell"][1]
        out.alpha_composite(s.crop((0, 0, s.width, ch)), (x + w // 2, y))
        for box, color in [(m["flags"]["door"], "red")] + [(p, "cyan") for p in m["flags"]["panes"]]:
            a = [box[0] * 2 + m["origin"][0] + x + w // 2, box[1] * 2 + m["origin"][1] + y]
            d.rectangle([a[0], a[1], a[0] + box[2] * 2 - 1, a[1] + box[3] * 2 - 1], outline=color)
    out.save(path)


def main():
    built = [build(name) for name in HOUSES]
    if "--sheet" in sys.argv:
        contact(built, sys.argv[sys.argv.index("--sheet") + 1])


if __name__ == "__main__":
    main()
