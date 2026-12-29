#!/usr/bin/env python3
"""Cuts a town's scatter, the carts, wells, fences and wood that stand between its houses
(design bible 12.255), out of the PixelLab prop sheets in art/pixellab/towns/<town>/.

Each piece is one still in assets/sprites/scatter_<town>_<piece>, at the hero's 2x density,
placed in a room by `prop: x, y, scatter_<town>_<piece>` and drawn by `SetPiece`.

Usage: python3 tools/art/scatter.py
"""
import json

from PIL import Image

from pixellab_objects import OUT, PAD, ROOT, limit_palette

SRC = ROOT / "art" / "pixellab" / "towns"
# town: {piece: (prop sheet, box in it)}. Not cut from Lampwick's second sheet: the lean-to,
# whose door is lower than the hero, and the gutter over the rain barrel, which hung from nothing.
PIECES = {
    "lampwick": {
        "cart": ("scatter_a", (0, 40, 204, 190)),
        "barrels": ("scatter_a", (206, 20, 346, 190)),
        "woodpile": ("scatter_a", (350, 36, 516, 190)),
        "fish_rack": ("scatter_a", (518, 20, 688, 190)),
        "crates": ("scatter_a", (0, 244, 203, 384)),
        "well": ("scatter_a", (203, 200, 348, 384)),
        "fence": ("scatter_a", (352, 270, 516, 384)),
        "bench": ("scatter_a", (518, 270, 688, 384)),
        "gate": ("scatter_b", (100, 70, 250, 192)),
        "washing": ("scatter_b", (252, 70, 364, 192)),
        "boat": ("scatter_b", (364, 110, 490, 192)),
        "baskets": ("scatter_b", (116, 230, 260, 330)),
        "shrine": ("scatter_b", (284, 200, 404, 330)),
        "rain_barrel": ("scatter_b", (440, 236, 548, 330)),
    },
}


def pack(name, sheet, box):
    im = Image.open(sheet).convert("RGBA").crop(box)
    left, top, right, foot = im.getbbox()
    half = (right - left + 1) // 2 + PAD
    mid = (left + right) // 2
    im = limit_palette(im.crop((mid - half, top - PAD, mid + half, foot)))
    mask = Image.new("RGBA", im.size)
    mask.paste((255, 255, 255, 255), mask=im.getchannel("A"))
    manifest = {
        "cell": list(im.size), "origin": [half, im.height], "columns": 1, "density": 2, "own_palette": True,
        "animations": {"idle": {"row": 0, "frames": [{}], "seq": [0], "fps": 1, "loop": True}},
    }
    im.save(OUT / f"{name}.png")
    mask.save(OUT / f"{name}_mask.png")
    with open(OUT / f"{name}.json", "w", newline="\n") as f:
        f.write(json.dumps(manifest, indent=1) + "\n")
    print(f"{name}: {im.width / 2} x {im.height / 2} px in the world")


def main():
    for town, pieces in PIECES.items():
        for piece, (sheet, box) in pieces.items():
            pack(f"scatter_{town}_{piece}", SRC / town / f"{sheet}.png", box)


if __name__ == "__main__":
    main()
