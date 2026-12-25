#!/usr/bin/env python3
"""Finishes and packs the key doors, the sky gate and the throne hall's water-clock
(pass 792, design bible 12.214).

Each is one PixelLab picture in art/pixellab/doors/<kind>/ and art/pixellab/clock/, at the
hero's 2x density. A door is grown to the four tiles its passage stands, and its mark is
painted on its plate. The clock is packed twice: "empty", and "full" with the flood-water
painted through its glass, which the game shows up to the waterline.

Usage: python3 tools/art/doors_and_clock.py [--sheet OUT.png]
"""
import json
import sys

from PIL import Image

from pixellab_objects import OUT, PAD, ROOT, limit_palette

SRC = ROOT / "art" / "pixellab"
DENSITY = 2
TALL = 128  # a passage is four tiles, 64 px in the world
# Where a door is let out, in the picture's rows: below its lock. The gate's slab is bare higher up.
GROW_AT = {"sky": 74}
PLATE = (31.5, 36.0, 10.2)  # the mark's plate: its center and its reach, in the picture's pixels

# The marks, two art pixels to a world pixel: L lit, M body, D shade.
MARKS = {
    "acorn": """
.......D.......
......LD.......
...LLLLLMMM....
..LLMLMMMMMMD..
.LMMLMMDMMDMMD.
.MMDMMDMMDMMDD.
..DDDDDDDDDDD..
...LLMMMMMMD...
...LLMMMMMMD...
...LMMMMMMDD...
....LMMMMMD....
....MMMMMDD....
.....MMMDD.....
......MDD......
.......D.......""",
    "leaf": """
.......L.......
......LLM......
.....LLDMM.....
....LLMDMMM....
...LLMMDMMMM...
..LLDMMDMMDMD..
..LMMDMDMDMMD..
..LMMMDDDMMMD..
..LMDMMDMMDMD..
..MMMDMDMDMMD..
...MMMDDDMMD...
....MMMDMMD....
.....DDDDD.....
.......M.......
.......D.......""",
    "crown": """
...............
.......L.......
......LMD......
.L.....M.....L.
LMD...LMD...LMD
.M....LMD....M.
.LM..LMMMD..MD.
.LMM.LMMMD.MMD.
.LMMMMMMMMMMMD.
.LMMMMMMMMMMMD.
.LMMMMMMMMMMMD.
.DDDDDDDDDDDDD.
.LMLMMLMMLMMMD.
.LMMMMMMMMMMMD.
.DDDDDDDDDDDDD.""",
    "thorn": """
...........LL..
..L.......LMD..
..LM.....LMD...
..LMM...LMD....
...LMMDLMMD....
....LMMMMD.....
.....LMMD......
....LMMMMLL....
....LMMDMMMML..
...LMMD.DDMMMML
.L.LMMD...DDDD.
.LMMMD.........
..LMMD.........
..LMD..........
..DD...........""",
    "shard": """
...............
.......L.......
......LLD......
.....LLLMD.....
.....LLMMD.....
....LLLMMDD....
....LLLMMDD....
....LLLMDDD.L..
....LLLMDDDLLD.
....LLLMDDDLLMD
..L.LLLMDDDLLMD
.LLDLLLMDDDLLMD
.LLDLLLMDDDLLMD
..LDDLLMDDDLMD.
.....DDDDD.DD..""",
    "bolt": """
.........LLLLM..
........LLLMM...
.......LLLMMD...
.......LLMMD....
......LLLMM.....
......LLMMD.....
.....LLLMM......
.....LLMMD......
....LLLMM.......
....LLMMMMMMM...
...LLLLMMMMMD...
...DDDDLLMMD....
......LLLMM.....
......LLMMD.....
.....LLLMM......
.....LLMMD......
.....LMMM.......
....LLMMD.......
....LMMM........
....LMMD........
...LLMM.........
...LMMD.........
...LMM..........
..LLMD..........
..LMM...........
..LMD...........
..LM............
..MD............
..M.............""",
}
# kind: (its mark, the mark's three tones, the plate's rim, face and shade)
DOORS = {
    "copper": ("acorn", ("ffe08a", "e8a83a", "8a4a1c"), ("d8794a", "4a2418", "2a1410")),
    "silver": ("leaf", ("ffffff", "e6d6dc", "9a7a88"), ("c4ccd8", "5a1620", "320c14")),
    "gold": ("crown", ("fff0a0", "f0c02e", "9a6414"), ("e8a83a", "24222e", "121018")),
    "thorn": ("thorn", ("a8e4ff", "4aa3df", "1e5a94"), ("eef4ff", "263448", "141c2a")),
    "glass": ("shard", ("fff0a0", "f0c02e", "9a6414"), ("a8e8c0", "2c1650", "180c30")),
    "sky": ("bolt", ("fff0a0", "f0c02e", "9a6414"), None),
}
INK = (18, 15, 25, 255)

# The clock's glass, in the picture's pixels: left, top, right, bottom.
GLASS = (32, 64, 64, 185)
WATER = ((13, 34, 48), (24, 66, 84), (44, 112, 128), (96, 178, 184), (176, 228, 220))


def rgba(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def grown(im, kind):
    """The door at the height of its passage: a stretch of its own boards and jambs let in."""
    left, top, right, bottom = im.getbbox()
    n = TALL - (bottom - top)
    out = Image.new("RGBA", (right - left, TALL))
    at = GROW_AT.get(kind, 96)
    out.paste(im.crop((left, top, right, at)), (0, 0))
    out.paste(im.crop((left, at - n, right, at)), (0, at - top))
    out.paste(im.crop((left, at, right, bottom)), (0, at - top + n))
    return out, left, top


def marked(im, kind, left, top):
    name, tones, plate = DOORS[kind]
    rows = MARKS[name].strip("\n").split("\n")
    cx, cy, reach = PLATE[0] - left, PLATE[1] - top, PLATE[2]
    if plate:
        rim, face, shade = map(rgba, plate)
        for y in range(im.height):
            for x in range(im.width):
                dx, dy = x + 0.5 - cx, y + 0.5 - cy
                d = (dx * dx + dy * dy) ** 0.5
                if d <= reach:
                    im.putpixel((x, y), INK if d > reach - 1 else rim if d > reach - 2.1 else shade if dx + dy < -7 else face)
    else:
        cy = TALL / 2
    x0, y0 = round(cx - len(rows[0]) / 2), round(cy - len(rows) / 2)
    cells = {(x0 + i, y0 + j): ch for j, row in enumerate(rows) for i, ch in enumerate(row) if ch != "."}
    if not plate:  # cut into the slab: a dark line round it
        for x, y in cells:
            for q in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                im.putpixel(q, rgba("6b5f86"))
    for q, ch in cells.items():
        im.putpixel(q, rgba(tones["LMD".index(ch)]))
    return [cx, cy]


def full(im):
    """The clock with its glass full: the glass's own lights, seen through flood-water."""
    out = im.copy()
    x0, y0, x1, y1 = GLASS
    for y in range(y0, y1):
        for x in range(x0, x1):
            r, g, b, a = im.getpixel((x, y))
            # The bronze clasps lie outside the glass, and its foot shows no water.
            if not a or r > b + 8 and not (r > 200 and b > 150):
                continue
            light = (r + g + b) / 765
            deep = (y - y0) / (y1 - y0)
            k = 0.9 + light * 3.4 - deep * 0.9
            if (x * 7 + y * 13) % 61 == 0 or (x * 5 + y * 3 + (y // 9) * 11) % 47 == 0:
                k += 0.8  # silt and small bubbles
            i = min(max(int(k), 0), len(WATER) - 1)
            out.putpixel((x, y), WATER[i] + (255,))
    return out


def pack(name, rows, origin_x, flags):
    w, h = rows[0][1].size
    cell = (w + PAD * 2, h + PAD)
    sheet = Image.new("RGBA", (cell[0], cell[1] * len(rows)))
    for r, (_, im) in enumerate(rows):
        sheet.paste(im, (PAD, PAD + r * cell[1]))
    sheet = limit_palette(sheet)
    mask = Image.new("RGBA", sheet.size)
    mask.paste((255, 255, 255, 255), mask=sheet.getchannel("A"))
    manifest = {
        "cell": list(cell), "origin": [origin_x + PAD, cell[1]], "columns": 1, "density": DENSITY, "own_palette": True,
        "flags": flags,
        "animations": {anim: {"row": r, "frames": [{}], "seq": [0], "fps": 1, "loop": True} for r, (anim, _) in enumerate(rows)},
    }
    sheet.save(OUT / f"{name}.png")
    mask.save(OUT / f"{name}_mask.png")
    with open(OUT / f"{name}.json", "w", newline="\n") as f:
        f.write(json.dumps(manifest, indent=1) + "\n")
    print(f"{name}: {w / 2} x {h / 2} px in the world")
    return sheet


def hard(im):
    """No half-clear pixels: an edge is there or it isn't."""
    out = im.convert("RGBA")
    out.putalpha(out.getchannel("A").point(lambda a: 255 if a >= 128 else 0))
    return out


def door(kind):
    im, left, top = grown(hard(Image.open(SRC / "doors" / kind / "base.png")), kind)
    cx, cy = marked(im, kind, left, top)
    ox = im.width // 2
    return pack(f"door_{kind}", [("shut", im)], ox, {"mark": [(cx - ox) / DENSITY, (cy - im.height) / DENSITY]})


def clock():
    im = hard(Image.open(SRC / "clock" / "base.png"))
    box = im.getbbox()
    rows = [(n, p.crop(box)) for n, p in (("empty", im), ("full", full(im)))]
    ox = (GLASS[0] + GLASS[2]) // 2 - box[0]
    x0, y0, x1, y1 = GLASS
    h = box[3] - box[1]
    return pack("water_clock", rows, ox, {"glass": [(x0 - box[0] - ox) / DENSITY, (y0 - box[1] - h) / DENSITY, (x1 - x0) / DENSITY, (y1 - y0) / DENSITY]})


def main():
    built = [door(kind) for kind in DOORS] + [clock()]
    if "--sheet" in sys.argv:
        out = Image.new("RGBA", (sum(s.width + 8 for s in built) * 4, max(s.height for s in built) * 4), (60, 60, 80, 255))
        x = 0
        for s in built:
            out.alpha_composite(s.resize((s.width * 4, s.height * 4), 0), (x, 0))
            x += (s.width + 8) * 4
        out.save(sys.argv[sys.argv.index("--sheet") + 1])


if __name__ == "__main__":
    main()
