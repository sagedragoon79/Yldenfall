#!/usr/bin/env python3
"""Finishes and packs the towns' painted houses (pass 791, design bible 12.213).

Each house is one PixelLab picture in art/pixellab/houses/<name>/base.png, at the
hero's 2x density. This script cleans it, raises it so a person can walk through its
door (RAISE; the tavern had two boards more already), and packs it into assets/sprites/house_<name> with a
"lit" row and, for a town that waits for its people, a "dark" row: the same picture
with its panes out and boards nailed over them.

DOORS and PANES are in the picture's own pixels (left, top, right, bottom). They go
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
HOUSES = {
    "amberlee_stump": {"door": (58, 156, 86, 255), "panes": [(66, 57, 81, 104), (95, 163, 114, 189)], "dark": True},
    "amberlee_root": {"door": (68, 116, 102, 211), "panes": [(133, 127, 178, 153), (97, 68, 123, 95)], "dark": True},
    "amberlee_shop": {"door": (139, 121, 181, 222), "panes": [(52, 143, 119, 187), (103, 70, 128, 95)], "dark": True},
    "kettleforge_larder": {"door": (117, 135, 171, 227), "panes": [(56, 145, 107, 183), (84, 82, 92, 114), (138, 82, 146, 114)]},
    "kettleforge_infirmary": {"door": (100, 119, 140, 211), "panes": [(58, 136, 78, 167), (168, 136, 188, 167), (107, 70, 131, 94)]},
    "lampwick_keysmith": {"door": (126, 141, 164, 243), "panes": [(57, 155, 91, 190), (48, 90, 64, 106), (170, 90, 188, 106)]},
    "lampwick_widow": {"door": (96, 93, 139, 194), "panes": [(41, 115, 66, 150), (172, 111, 200, 147)]},
    "lampwick_lamplighter": {"door": (46, 145, 74, 249), "panes": [(91, 152, 105, 206), (71, 57, 93, 81), (50, 111, 99, 138)]},
    "polesend_tavern": {"door": (110, 118, 154, 205), "panes": [(41, 128, 79, 155), (125, 58, 142, 74)]},
    "polesend_ferry": {"door": (48, 107, 90, 216), "panes": [(144, 118, 170, 147), (125, 48, 151, 73), (3, 59, 23, 79)]},
    "sylvarre_bower": {"door": (92, 135, 133, 246), "panes": [(101, 78, 124, 123), (69, 151, 81, 198), (145, 151, 157, 198), (10, 131, 26, 149), (202, 131, 218, 149)]},
    "sylvarre_weaver": {"door": (124, 90, 160, 215), "panes": [(54, 124, 96, 167), (112, 65, 129, 81)]},
    "carillon_armorer": {"door": (41, 126, 80, 248), "panes": [(137, 138, 157, 210), (92, 87, 114, 110)]},
    "carillon_grocer": {"door": (63, 121, 107, 232), "panes": [(120, 155, 187, 198), (24, 110, 38, 152)]},
}
# How each house was raised to a 59 px hero (it was painted for one of 46): its wall and
# door repeat "by" rows along the least seen line there is, one pass per number. "arch" is
# how far down the door's curved head comes, "roof" the row the repeat stays under, and
# "keep" boxes the things that may not be cut or doubled (panes are kept too, bar "grows").
RAISE = {
    "amberlee_stump": {"by": [13, 13], "arch": 22, "roof": 142, "keep": [(72, 200, 86, 216), (14, 136, 48, 198), (88, 158, 118, 194)]},
    "amberlee_root": {"by": [15, 14], "arch": 2, "roof": 107, "keep": [(86, 155, 100, 176), (66, 125, 76, 136), (66, 192, 76, 202), (120, 116, 187, 181), (40, 117, 58, 149), (40, 150, 60, 187)]},
    "amberlee_shop": {"by": [12, 11], "arch": 18, "roof": 82, "keep": [(152, 136, 169, 173), (162, 166, 178, 186), (36, 82, 137, 208), (90, 60, 140, 105), (0, 200, 36, 243), (68, 222, 146, 243)]},
    "lampwick_keysmith": {"by": [12, 10], "arch": 16, "roof": 158, "keep": [(146, 184, 166, 204), (124, 154, 166, 168), (124, 222, 166, 233), (46, 145, 99, 201)]},
    "lampwick_widow": {"by": [7, 14], "arch": 2, "roof": 100, "keep": [(100, 104, 131, 141), (126, 137, 139, 159), (34, 105, 75, 157), (162, 103, 207, 157), (150, 164, 222, 196), (0, 0, 20, 142), (234, 0, 256, 142)]},
    "lampwick_lamplighter": {"by": [11, 11], "arch": 6, "roof": 146, "keep": [(46, 160, 76, 173), (58, 230, 76, 239), (64, 196, 78, 217)], "grows": True},
    "polesend_tavern": {"by": [18], "arch": 2, "roof": 112, "keep": [(140, 154, 154, 177), (108, 127, 140, 137), (108, 201, 140, 212), (28, 184, 88, 234), (28, 117, 93, 164), (160, 106, 206, 161)]},
    "polesend_ferry": {"by": [14], "arch": 2, "roof": 96, "keep": [(46, 114, 88, 126), (46, 184, 88, 197), (74, 157, 90, 178), (92, 119, 116, 182), (118, 105, 192, 162)]},
    "sylvarre_bower": {"by": [13], "arch": 30, "roof": 140, "keep": [(112, 180, 126, 218), (62, 147, 83, 203), (138, 147, 159, 203)]},
    "carillon_grocer": {"by": [13], "arch": 22, "roof": 118, "keep": [(58, 147, 77, 165), (58, 199, 77, 215), (86, 176, 103, 204), (108, 120, 199, 213), (15, 100, 43, 161), (198, 118, 250, 153)]},
}
# The tavern's two added boards: copied from the rows FROM..TO of its bare right wall.
BOARDS = (170, 188)
# A loose piece smaller than this many pixels is a leftover, not a part of the house.
CRUMB = 100
UNLIT = [(18, 15, 25), (28, 26, 40), (44, 42, 56)]
BOARD, BOARD_LIT, BOARD_EDGE = (98, 60, 38), (128, 84, 52), (30, 18, 20)


def flecks_off(im, panes):
    """Clears the white the generator's cut-out left between branches."""
    out = im.copy()
    for y in range(im.height):
        for x in range(im.width):
            if min(im.getpixel((x, y))[:3]) > 236 and not any(a <= x < c and b <= y < d for a, b, c, d in panes):
                out.putpixel((x, y), (0, 0, 0, 0))
    return out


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


def taller_tavern(im):
    """Two more boards in the tavern's wall, and as much more door."""
    top, bottom = BOARDS
    n = bottom - top
    out = Image.new("RGBA", (im.width, im.height + n))
    out.paste(im.crop((0, 0, im.width, top)), (0, 0))
    out.paste(im.crop((0, top, im.width, im.height)), (0, bottom))
    # Right of the door the wall is bare there: the boards repeat, seam on seam.
    out.paste(im.crop((156, top, im.width, bottom)), (156, top))
    # The door's planks run straight down: a plain stretch, clear of ring and hinges.
    out.paste(im.crop((98, 171, 156, 180)), (98, top))
    out.paste(im.crop((98, 171, 156, 180)), (98, top + 9))
    # Left of it the barrels stand: the wall grows between them and the window.
    cut = 164
    out.paste(im.crop((0, cut, 98, im.height)), (0, cut + n))
    for x in range(98):
        src = 247 - x
        if src < 170:
            src += 40
        for y in range(n):
            out.putpixel((x, cut + y), im.getpixel((src, top + y)))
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
    for x0, y0, x1, y1 in spec["keep"] + ([] if spec.get("grows") else panes):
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
                d.line([(x, yy - 3), (x, yy + 3)], fill=BOARD + (255,))
                out.putpixel((x, yy - 3), BOARD_LIT + (255,))
                out.putpixel((x, yy + 3), BOARD_EDGE + (255,))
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
    im = scraps_off(flecks_off(im, panes) if name == "sylvarre_bower" else im)
    if name == "polesend_tavern":
        im = taller_tavern(im)
        door = (door[0], door[1], door[2], door[3] + BOARDS[1] - BOARDS[0])
    spec = dict(spec, **RAISE.get(name, {}))
    for n in spec.get("by", []):
        im, seam = raised(im, n, spec, door, panes)
        door = moved(door, seam, n)
        panes = [moved(p, seam, n) for p in panes]
        spec["keep"] = [moved(k, seam, n) for k in spec["keep"]]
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
