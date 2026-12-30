#!/usr/bin/env python3
"""Packs the shop's painted pictures (design bible 12.265), from art/pixellab/shop/ (`shop_paint.py` asks for them).

Writes into assets/ui, all at 2x density (one texel is half a UI pixel):
  portraits.png, .json   a bust for every shopkeeper, 128 texels square ({"cell", "columns", "people": {id: n}})
  wares.png, .json       a ware as it stands on the counter, 96 texels square ({"cell", "columns", "items": {id: n}}).
                         Every picture is set down on its cell's foot. All charts share one.
  counter_<kind>.png     the wall behind the counter and the counter itself, whose top is where ListMenu.COUNTER_TOP says
  menu_frame.png         the carved frame: four corners in a square, then a strip of each side (ListMenu.frame_pieces)

Usage: python3 tools/art/shop_pictures.py [--sheet OUT.png]
"""
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from great_mill import keyed

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art" / "pixellab" / "shop"
UI = ROOT / "assets" / "ui"
FACE, WARE, COLUMNS = 128, 96, 7
SCENES = {"arms": 186, "goods": 172, "charts": 194}   # each counter's picture, and the row its top was painted at
SIDES = (8, 640)                   # what is kept of it across: the paint stops short of its sides
TOP, FRONT = 172, 30               # the row they are all brought to, and how much of the counter's front is under it
CORNER, BAND = 64, 24              # texels: a corner's side, and a side's width
ACROSS, DOWN = 176, 96             # how much of the painted top and bottom, and of the sides, is kept as a strip


def crisp(im):
    """No half-clear texels: a picture is there or it isn't."""
    a = np.array(im.convert("RGBA"))
    a[..., 3] = np.where(a[..., 3] > 127, 255, 0)
    a[a[..., 3] == 0] = 0
    return a


def bust(npc_id):
    a = crisp(Image.open(SRC / "keepers" / npc_id / "00.png"))
    r, g, b = (a[..., i].astype(int) for i in range(3))
    solid = a[..., 3] > 0
    # PixelLab rims some of them in pure red: that line is their outline, so it goes dark.
    air = np.pad(~solid, 2)
    near = np.zeros_like(solid)
    for dy in range(-2, 3):
        for dx in range(-2, 3):
            near |= air[2 + dy:2 + dy + FACE, 2 + dx:2 + dx + FACE]
    red = solid & near & (r > 110) & (g < 60) & (b < 60)
    a[red, :3] = (38, 24, 32)
    if npc_id == "kettleforge_smith":
        # The scorches on his apron came out as little flames: they are burnt leather.
        fire = solid & (np.arange(FACE)[:, None] > 104) & (r > 150) & (r - b > 90)
        a[fire, :3] = np.stack([r * 0.36, g * 0.3 + 18, b * 0.3 + 20], -1)[fire].astype(np.uint8)
    return Image.fromarray(a)


def ware(item_id):
    a = crisp(Image.open(SRC / "wares" / item_id / "00.png"))
    if item_id == "copper_key":
        # It came out the gold key's brown: redder, as the door it opens.
        a[..., :3] = np.clip(a[..., :3] * (1.25, 0.8, 0.72), 0, 255)
    im = Image.fromarray(a)
    im = im.crop(im.getbbox())
    cell = Image.new("RGBA", (WARE, WARE))
    cell.paste(im, ((WARE - im.width) // 2, WARE - im.height))
    return cell


def pack(pics, cell):
    sheet = Image.new("RGBA", (cell * COLUMNS, cell * -(-len(pics) // COLUMNS)))
    for i, p in enumerate(pics):
        sheet.paste(p, (i % COLUMNS * cell, i // COLUMNS * cell))
    return sheet


def ids(kind):
    return sorted(d.name for d in (SRC / kind).iterdir() if (d / "00.png").exists())


def counter(kind):
    top = SCENES[kind]
    return Image.fromarray(crisp(Image.open(SRC / f"counter_{kind}" / "paint" / "00.png").crop((SIDES[0], top - TOP, SIDES[1], top + FRONT))))


def frame():
    """Corners at the top left; under them the top and bottom strips; right of them the left and right ones."""
    a = np.array(Image.open(SRC / "frame" / "paint" / "00.png").convert("RGBA"))
    # The picture came back smaller, on its key, in the middle of a white sheet.
    ys, xs = np.nonzero(keyed(a) & (a[..., 3] > 0))
    a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    a[keyed(a)] = 0
    ys, xs = np.nonzero(a[..., 3])
    a = a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    h, w = a.shape[:2]
    out = np.zeros((CORNER * 2 + BAND * 2, max(CORNER * 2 + BAND * 2, ACROSS), 4), np.uint8)
    out[:CORNER, :CORNER], out[:CORNER, CORNER:CORNER * 2] = a[:CORNER, :CORNER], a[:CORNER, -CORNER:]
    out[CORNER:CORNER * 2, :CORNER], out[CORNER:CORNER * 2, CORNER:CORNER * 2] = a[-CORNER:, :CORNER], a[-CORNER:, -CORNER:]
    x, y = (w - ACROSS) // 2, (h - DOWN) // 2
    at = CORNER * 2
    out[at:at + BAND, :ACROSS] = a[:BAND, x:x + ACROSS]
    out[at + BAND:at + BAND * 2, :ACROSS] = a[-BAND:, x:x + ACROSS]
    out[:DOWN, at:at + BAND] = a[y:y + DOWN, :BAND]
    out[:DOWN, at + BAND:at + BAND * 2] = a[y:y + DOWN, -BAND:]
    return Image.fromarray(out)


def write(name, im):
    im.save(UI / f"{name}.png")


def index(name, cell, key, names):
    with open(UI / f"{name}.json", "w", newline="\n") as f:
        f.write(json.dumps({"cell": cell, "columns": COLUMNS, key: {n: i for i, n in enumerate(names)}}, indent=1) + "\n")


def main():
    people, wares = ids("keepers"), ids("wares")
    faces, goods = pack([bust(p) for p in people], FACE), pack([ware(w) for w in wares], WARE)
    write("portraits", faces)
    index("portraits", FACE, "people", people)
    write("wares", goods)
    index("wares", WARE, "items", wares)
    walls = [counter(k) for k in SCENES]
    for k, w in zip(SCENES, walls):
        write(f"counter_{k}", w)
    write("menu_frame", frame())
    if "--sheet" in sys.argv:
        pics = [faces, goods, *walls, frame()]
        out = Image.new("RGBA", (max(p.width for p in pics), sum(p.height + 8 for p in pics)), (42, 36, 64, 255))
        y = 0
        for p in pics:
            out.alpha_composite(p, (0, y))
            y += p.height + 8
        out.save(sys.argv[sys.argv.index("--sheet") + 1])
    print(f"{len(people)} keepers, {len(wares)} wares, {len(walls)} counters")


if __name__ == "__main__":
    main()
