#!/usr/bin/env python3
"""Lays out a town's own backdrop (design bible 12.255) from its PixelLab pictures in
art/pixellab/towns/<town>/: the town behind the street, the far side of it in the fog,
and the sky, as assets/bg/<town>_mid.png, _ridge.png and _far.png.

A room asks for it with `backdrop: <town>`. Each layer is 1280x960 and loops sideways, like
the zones' (tilegen.py), so every row here is laid with its open ends in a gap.

Usage: python3 tools/art/town_backdrop.py
"""
import numpy as np
from PIL import Image

from great_bud import onto, ramps
from pixellab_objects import ROOT

SRC = ROOT / "art" / "pixellab" / "towns"
BG = ROOT / "assets" / "bg"
W, H = 1280, 960
# Where the near row's and the far row's ground stands in its layer, in canvas px.
MID_FOOT, RIDGE_FOOT, SKY_TOP = 566, 560, 215
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0


def load(town, name):
    return Image.open(SRC / town / f"{name}.png").convert("RGBA")


def on_palette(im, names):
    """`im` on the master palette's ramps `names`."""
    a = np.array(im)
    solid = a[..., 3] > 127
    rgb = a[solid][:, :3]
    found, back = np.unique(rgb, axis=0, return_inverse=True)
    a[solid, :3] = onto(found.astype(float), ramps(names))[back.reshape(-1)].astype(np.uint8)
    a[..., 3] = np.where(solid, 255, 0)
    return Image.fromarray(a)


def toned(im, gain, toward=(0, 0, 0), share=0.0):
    """`im` darkened by `gain`, then drawn toward a color; its lit windows keep their light."""
    a = np.array(im).astype(float)
    r, b = a[..., 0], a[..., 2]
    lit = (r - b > 60) & (r > 150)
    rgb = a[..., :3] * gain * (1 - share) + np.array(toward) * share
    a[..., :3] = np.where(lit[..., None], a[..., :3], rgb)
    return Image.fromarray(a.clip(0, 255).astype(np.uint8))


def paste(canvas, im, x, y):
    """Lays `im` with wrapping, so a piece may cross the seam."""
    for at in (x - W, x, x + W):
        layer = Image.new("RGBA", canvas.size)
        layer.paste(im, (at, y))
        canvas.alpha_composite(layer)


def mist(canvas, top, foot, color):
    """Ground mist in five flat banks, each with a slow uneven crest that loops, whole by `foot`."""
    x = np.arange(W) * 2 * np.pi / W
    y = np.indices((H, W))[0]
    for i, alpha in enumerate((50, 70, 95, 130, 255)):
        crest = top + (foot - top) * i / 4 + 7 * np.sin(x * (3 + i) + i * 2.1) + 4 * np.sin(x * (7 + 2 * i) + i)
        bank = np.zeros((H, W, 4), np.uint8)
        bank[y >= crest // 2 * 2] = (*color, alpha)
        canvas = Image.alpha_composite(canvas, Image.fromarray(bank))
    return canvas


def lights(im):
    """The lit panes and lanterns, put back in lamp gold after the palette and the haze."""
    a = np.array(im).astype(int)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    lit = (a[..., 3] > 127) & (r - b > 60) & (r > 150)
    bright = lit & (r + g > 330)
    a[lit] = (226, 150, 34, 255)
    a[bright] = (255, 214, 96, 255)
    return Image.fromarray(a.astype(np.uint8))


def lampwick():
    out = Image.new("RGBA", (W, H))
    # The chandler's, the lantern house and the net loft whole, then three houses of the other row.
    b = load("lampwick", "near_b").crop((0, 0, 688, 347))
    a = load("lampwick", "near_a").crop((162, 0, 540, 347))
    walk = load("lampwick", "near_b").crop((228, 300, 292, 347))
    for x in range(1066, W, 64):
        paste(out, walk.crop((0, 0, min(64, W - x), 47)), x, MID_FOOT - 47)
    paste(out, b, 0, MID_FOOT - 347)
    paste(out, a, 688, MID_FOOT - 347)
    mid = lights(on_palette(out, ("night", "slate", "stone", "umber", "gold")))
    mid = mist(mid, MID_FOOT - 40, MID_FOOT + 60, (36, 45, 56))

    out = Image.new("RGBA", (W, H))
    tower = toned(load("lampwick", "ridge_b"), 0.52, (70, 86, 98), 0.25)
    tower = tower.crop((4, 0, 684, 300))
    chapel = toned(load("lampwick", "ridge_a").crop((119, 0, 580, 285)), 0.8, (70, 86, 98), 0.3)
    paste(out, tower, 0, RIDGE_FOOT - 280)
    paste(out, chapel, 750, RIDGE_FOOT - 280)
    ridge = lights(on_palette(out, ("slate", "stone", "gold")))
    ridge = mist(ridge, RIDGE_FOOT - 70, RIDGE_FOOT + 10, (70, 86, 98))

    # One moon to a loop: the picture, then its moonless west part there and back.
    sky = np.array(load("lampwick", "sky"))
    west = sky[:, :380]
    rest = np.concatenate([west, west[:, ::-1]], 1)
    blend = 688 + rest.shape[1] - W
    row = np.zeros((sky.shape[0], W, 4), np.uint8)
    row[:, 688 - blend:688 - blend + rest.shape[1]] = rest
    x = np.arange(688)
    y, xx = np.indices((sky.shape[0], 688))
    keep = (688 - x) / blend > BAYER[(y // 2) % 4, (xx // 2) % 4]
    row[:, :688][keep] = sky[keep]
    far = np.zeros((H, W, 4), np.uint8)
    far[:SKY_TOP] = row[0]
    far[SKY_TOP:SKY_TOP + row.shape[0]] = row
    far[SKY_TOP + row.shape[0]:] = row[-1]
    far = on_palette(Image.fromarray(far), ("slate", "night"))
    return {"mid": mid, "ridge": ridge, "far": far}


TOWNS = {"lampwick": lampwick}


def main():
    for town, build in TOWNS.items():
        for layer, im in build().items():
            im.save(BG / f"{town}_{layer}.png", optimize=True)
            print(f"{town}_{layer}", im.size)


if __name__ == "__main__":
    main()
