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
# Nor what was painted from a corner, with its top showing: Kettleforge's ingots, coal and bottles, Polesend's crates.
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
    "sylvarre": {
        "fountain": ("scatter_a", (128, 72, 214, 193)),
        "loom": ("scatter_a", (226, 74, 335, 192)),
        "baskets": ("scatter_a", (346, 110, 438, 183)),
        "flower_cart": ("scatter_a", (442, 78, 570, 188)),
        "willow_fence": ("scatter_a", (116, 230, 253, 311)),
        "bench": ("scatter_a", (261, 236, 381, 310)),
        "lanterns": ("scatter_a", (383, 191, 456, 310)),
        "spear_rack": ("scatter_a", (465, 203, 572, 310)),
        "silk_line": ("scatter_b", (121, 74, 273, 187)),
        "shrine": ("scatter_b", (288, 81, 366, 187)),
        "cloth": ("scatter_b", (383, 109, 479, 187)),
        "fern": ("scatter_b", (490, 74, 566, 187)),
        "beehive": ("scatter_b", (192, 217, 275, 309)),
        "harp": ("scatter_b", (305, 211, 393, 309)),
        "sapling": ("scatter_b", (418, 209, 510, 309)),
    },
    "polesend": {
        "eel_traps": ("scatter_a", (115, 91, 256, 183)),
        "smoke_rack": ("scatter_a", (256, 87, 354, 180)),
        "boat": ("scatter_a", (356, 101, 500, 178)),
        "mooring": ("scatter_a", (500, 92, 569, 181)),
        "ale": ("scatter_a", (122, 214, 253, 309)),
        "reeds": ("scatter_a", (359, 196, 425, 306)),
        "table": ("scatter_a", (424, 230, 572, 308)),
        "anchor": ("scatter_b", (260, 95, 355, 197)),
        "pole_rack": ("scatter_b", (365, 70, 470, 196)),
        "ore_basket": ("scatter_b", (481, 109, 568, 196)),
        "net_frame": ("scatter_b", (121, 72, 257, 309)),
        "fence": ("scatter_b", (264, 229, 380, 306)),
        "rain_barrel": ("scatter_b", (390, 213, 484, 308)),
        "shrine": ("scatter_b", (492, 202, 563, 308)),
    },
    "amberlee": {
        "well": ("scatter_a", (102, 63, 236, 191)),
        "cart": ("scatter_a", (235, 73, 360, 192)),
        "firewood": ("scatter_a", (362, 73, 480, 192)),
        "sap_barrels": ("scatter_a", (479, 78, 585, 192)),
        "mushrooms": ("scatter_a", (101, 237, 233, 316)),
        "wattle": ("scatter_a", (234, 214, 358, 315)),
        "bench": ("scatter_a", (360, 222, 491, 315)),
        "sap_jar": ("scatter_a", (495, 211, 576, 316)),
        "shrine": ("scatter_b", (115, 70, 230, 196)),
        "signpost": ("scatter_b", (243, 70, 335, 196)),
        "amber_cart": ("scatter_b", (346, 108, 450, 196)),
        "stall": ("scatter_b", (460, 75, 573, 196)),
        "trunks": ("scatter_b", (144, 226, 264, 315)),
        "grindstone": ("scatter_b", (302, 226, 394, 316)),
        "lantern": ("scatter_b", (425, 203, 508, 314)),
    },
    "carillon": {
        "great_bell": ("scatter_a", (105, 67, 240, 189)),
        "bell_frame": ("scatter_a", (244, 84, 359, 189)),
        "trough": ("scatter_a", (368, 97, 459, 189)),
        "awning_cart": ("scatter_a", (462, 78, 572, 189)),
        "slates": ("scatter_a", (108, 198, 228, 326)),
        "railing": ("scatter_a", (234, 239, 360, 325)),
        "bench": ("scatter_a", (361, 246, 482, 324)),
        "flour": ("scatter_a", (488, 253, 578, 328)),
        "bell_mould": ("scatter_b", (200, 80, 333, 184)),
        "barrow": ("scatter_b", (332, 92, 475, 183)),
        "heather": ("scatter_b", (484, 79, 574, 183)),
        "lightning_rod": ("scatter_b", (125, 67, 188, 281)),
        "wind_shrine": ("scatter_b", (205, 202, 281, 322)),
        "bell_rope": ("scatter_b", (292, 218, 386, 321)),
        "weathervane": ("scatter_b", (401, 192, 506, 322)),
    },
    "kettleforge": {
        "ore_cart": ("scatter_a", (123, 89, 235, 185)),
        "anvil": ("scatter_a", (247, 103, 339, 181)),
        "boiler": ("scatter_a", (467, 78, 566, 188)),
        "kegs": ("scatter_a", (238, 204, 346, 289)),
        "tool_rack": ("scatter_a", (353, 201, 455, 289)),
        "bench": ("scatter_a", (461, 215, 566, 288)),
        "grindstone": ("scatter_b", (115, 86, 229, 183)),
        "trough": ("scatter_b", (237, 79, 347, 183)),
        "fence": ("scatter_b", (460, 113, 570, 183)),
        "shrine": ("scatter_b", (174, 196, 272, 302)),
        "brick_barrow": ("scatter_b", (285, 214, 410, 302)),
        "brazier": ("scatter_b", (434, 197, 499, 304)),
    },
    "hearthroot": {
        "cart": ("scatter_a", (110, 102, 246, 195)),
        "barrels": ("scatter_a", (250, 92, 348, 195)),
        "bread_table": ("scatter_a", (353, 123, 468, 195)),
        "flowers": ("scatter_a", (471, 102, 571, 195)),
        "fence": ("scatter_a", (119, 231, 241, 314)),
        "cat_bench": ("scatter_a", (242, 252, 355, 314)),
        "woodpile": ("scatter_a", (355, 237, 468, 314)),
        "cabbages": ("scatter_a", (471, 217, 574, 314)),
        "shrine": ("scatter_b", (118, 67, 253, 199)),
        "hay": ("scatter_b", (333, 89, 460, 197)),
        "rain_barrel": ("scatter_b", (473, 89, 564, 196)),
        "spear_rack": ("scatter_b", (130, 197, 259, 315)),
        "festival_pole": ("scatter_b", (260, 63, 323, 315)),
        "notices": ("scatter_b", (320, 203, 433, 315)),
        "trough": ("scatter_b", (439, 253, 569, 316)),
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
