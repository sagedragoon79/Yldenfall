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

from broken_towers import specks
from great_bud import onto, ramps
from great_mill import keyed
from pixellab_objects import ROOT

SRC = ROOT / "art" / "pixellab" / "towns"
SCENERY = ROOT / "art" / "pixellab" / "scenery"
BG = ROOT / "assets" / "bg"
W, H = 1280, 960
# Where the near row's and the far row's ground stands in its layer, in canvas px.
MID_FOOT, RIDGE_FOOT, SKY_TOP = 566, 560, 215
SIDE_ROOT = np.s_[:126, 389:]     # the tower's side root would end in the air before the arch
PANE = (237, 206, 110)           # a lit window; Backdrop.PANE keeps it lit through the haze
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


def toned(im, gain, toward=(0, 0, 0), share=0.0, pane=None):
    """`im` darkened by `gain`, then drawn toward a color; its lit windows keep their light.
    With `pane`, only what is redder than that is a window (a sunlit tile is not), and it burns in PANE."""
    a = np.array(im).astype(float)
    r, b = a[..., 0], a[..., 2]
    lit = (r - b > 60) & (r > 150)
    rgb = a[..., :3] * gain * (1 - share) + np.array(toward) * share
    if pane is not None:
        a[lit & (r > pane), :3] = PANE
        lit = lit & (r > pane)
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


def tidy(im, least=60):
    """`im` without the specks the painter left hanging in the air."""
    a = np.array(im)
    left = {(int(y), int(x)) for y, x in np.argwhere(a[..., 3] > 127)}
    while left:
        part, edge = [], [left.pop()]
        while edge:
            y, x = edge.pop()
            part.append((y, x))
            for at in ((y + j, x + i) for j in (-1, 0, 1) for i in (-1, 0, 1)):
                if at in left:
                    left.remove(at)
                    edge.append(at)
        if len(part) < least:
            for y, x in part:
                a[y, x] = 0
    return Image.fromarray(a)


def fading(im, rows):
    """`im` thinned into the haze over its top `rows`, where the picture's edge cuts a trunk off."""
    a = np.array(im)
    y, x = np.indices(a.shape[:2])
    y = y - im.getbbox()[1]
    a[(1 - y / rows) > BAYER[(y // 2) % 4, (x // 2) % 4]] = 0
    return Image.fromarray(a)


def felled(im, dark=210):
    """`im` without the great tree behind its houses: all that hangs from the top edge, as far as a dark outline."""
    a = np.array(im)
    open_to = (a[..., 3] > 127) & (a[..., :3].astype(int).sum(-1) > dark)
    edge = [(0, int(x)) for x in np.flatnonzero(open_to[:3].any(0))]
    edge += [(y, x) for _, x in edge for y in (1, 2)]
    while edge:
        y, x = edge.pop()
        if 0 <= y < a.shape[0] and 0 <= x < a.shape[1] and open_to[y, x]:
            open_to[y, x] = False
            a[y, x] = 0
            edge += [(y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)]
    # Its roots, where a garland parts them from the trunk, by the rose in their tan.
    r, g, b = (a[..., i].astype(int) for i in range(3))
    a[(r > 100) & (abs(g - b) <= 13) & (r - g > 12) & (r - g < 32)] = 0
    return tidy(Image.fromarray(a), 400)


def unghosted(im):
    """Hearthroot's far roofs without the pale trunk painted behind them: the real roots stand there now."""
    bare, out = np.array(felled(im, 290)), np.array(im)
    for y0, y1, x0, x1 in ((0, 100, 262, 484), (100, 150, 285, 327), (100, 150, 377, 484), (150, 200, 434, 484)):
        out[y0:y1, x0:x1] = bare[y0:y1, x0:x1]
    return tidy(Image.fromarray(out), 400)


def hazed(im, color):
    """`im` with the flat pale roofs behind its houses in the haze's own color."""
    a = np.array(im)
    a[(a[..., 3] > 127) & (a[..., :3].min(-1) > 175)] = (*color, 255)
    return Image.fromarray(a)


# A town's back street: its two painted rows, each (picture, left, right, the row its street is at),
# laid side by side from the left. `walk` is a strip of paving to lay where neither reaches.
# `ridge` is one picture there and back, (left, right, foot), and the sky is too. A ridge 640 wide meets
# itself at both ends; a longer one is cut short where the layer repeats, so it needs open ground there.
SPECS = {
    "sylvarre": {
        "near": [("near_a", 70, 684, 314), ("near_b", 12, 676, 323)], "tones": [(1, 0), (0.92, 0.3)],
        "ramps": ("leaf", "moss", "ash", "slate", "umber", "gold"), "air": (108, 136, 120), "mist": (92, 122, 104),
        "ridge": (41, 681, 312), "far": ("sky", "moss"), "ridge_ramps": ("moss", "ash", "slate", "leaf", "gold"),
        "ridge_tone": (0.92, 0.35), "ridge_mist": (122, 150, 134),
    },
    "polesend": {
        "near": [("near_a", 36, 672, 312), ("near_b", 21, 665, 312)], "tones": [(1.1, 0.05), (1.1, 0.05)],
        "ramps": ("night", "slate", "stone", "umber", "gold"), "air": (70, 86, 98), "mist": (36, 45, 56),
        "ridge": (30, 670, 290), "ridge_ramps": ("slate", "stone", "gold"), "ridge_tone": (0.62, 0.3), "ridge_mist": (70, 86, 98),
    },
    "amberlee": {
        "near": [("near_a", 9, 626, 313), ("near_b", 12, 675, 316)], "tones": [(1, 0), (1, 0)], "fade": 60, "sky_top": 90, "sky_tone": (0.7, 0.35),
        "ramps": ("night", "moss", "umber", "ash", "leaf", "gold"), "air": (48, 66, 58), "mist": (26, 38, 34),
        "ridge": (40, 748, 290), "ridge_top": 16, "ridge_fade": 130, "far": ("night", "leaf", "moss", "slate"),
        "ridge_ramps": ("moss", "ash", "slate", "leaf", "gold"), "ridge_tone": (0.9, 0.3), "ridge_mist": (48, 66, 58),
    },
    "carillon": {
        "near": [("near_a", 40, 645, 328), ("near_b", 8, 683, 316)], "tones": [(0.72, 0.18), (0.72, 0.18)], "roofs": (88, 72, 100), "sky_tone": (0.8, 0.3),
        "ramps": ("night", "stone", "crystal", "slate", "umber", "gold"), "air": (74, 58, 84), "mist": (44, 32, 52),
        "ridge": (76, 716, 300), "far": ("night", "crystal", "stone", "ember"),
        "ridge_ramps": ("stone", "crystal", "night", "slate", "gold"), "ridge_tone": (0.62, 0.35), "ridge_mist": (74, 52, 80),
    },
    "kettleforge": {
        "near": [("near_a", 2, 688, 314), ("near_b", 104, 584, 279)], "tones": [(0.9, 0.05), (1, 0.05)], "walk": ("near_a", 236, 280),
        "ramps": ("night", "stone", "slate", "umber", "leaf", "gold"), "air": (58, 52, 78), "mist": (30, 27, 42),
        "ridge": (135, 775, 280), "far": ("night", "stone"),
        "ridge_ramps": ("night", "stone", "slate", "umber", "gold"), "ridge_tone": (0.72, 0.4), "ridge_mist": (58, 52, 78),
    },
    "hearthroot": {
        "near": [("near_a", 48, 688, 312), ("near_b", 24, 664, 312)], "tones": [(0.72, 0.12), (0.8, 0.12)], "felled": True, "ridge_fade": 120, "drop": 180, "sky_top": 210,
        "ramps": ("night", "umber", "bark", "ember", "ash", "moss", "gold"), "air": (84, 54, 56), "mist": (44, 27, 34),
        "ridge": (30, 716, 273), "far": ("night", "ember", "bark", "umber", "gold"),
        "ridge_ramps": ("night", "umber", "bark", "ash", "ember", "gold"), "ridge_tone": (0.72, 0.4), "ridge_mist": (84, 50, 54),
        "roots": [("root_arch", 330, 150), ("root_tower", 0, 100)], "roots_tone": (0.86, 0.22), "pane": 200,
    },
}
# The files of Hearthroot's town are named apart from its zone's own layers.
FILES = {"hearthroot": "roottown"}


def lowered(im, rows):
    """`im` set `rows` lower, its foot running off the bottom."""
    out = Image.new("RGBA", im.size)
    out.paste(im, (0, rows))
    return out


def roots(spec):
    """The Ylden's own roots over the far roofs, with the quarter that is built on them (12.273). The arch
    springs from behind the tower, so they are one tree; past them the sky is open."""
    out = Image.new("RGBA", (W, H))
    for name, x, y in spec["roots"]:
        px = np.array(Image.open(SCENERY / name / "base.png").convert("RGBA"))
        px[keyed(px)] = 0
        px[specks(px[..., 3] > 0)] = 0
        if name == "root_tower":
            px[SIDE_ROOT] = 0
        else:
            # Its root goes on up behind the vault.
            px, y = np.concatenate([px[y - 100:0:-1], px]), 101
        out.alpha_composite(toned(Image.fromarray(px), spec["roots_tone"][0], spec["ridge_mist"], spec["roots_tone"][1], spec["pane"]), (x, y))
    return on_palette(out, spec["ridge_ramps"] + ("moss",))


def street(town):
    spec = SPECS[town]
    mid, x = Image.new("RGBA", (W, H)), 0
    if "walk" in spec:
        name, left, right = spec["walk"]
        foot = next(n[3] for n in spec["near"] if n[0] == name)
        strip = load(town, name).crop((left, foot, right, 384))
        for at in range(0, W, strip.width):
            mid.paste(strip, (at, MID_FOOT))
    room = (W - sum(right - left for _, left, right, _ in spec["near"])) // len(spec["near"])
    for (name, left, right, foot), (gain, share) in zip(spec["near"], spec["tones"]):
        im = tidy(load(town, name))
        if "felled" in spec:
            im = felled(im)
        im = im.crop((left, 0, right, 384))
        if "fade" in spec and name == "near_b":
            im = fading(im, spec["fade"])
        if "roofs" in spec:
            im = hazed(im, spec["roofs"])
        im = toned(im, gain, spec["air"], share, spec.get("pane"))
        y = MID_FOOT - foot
        im = im.crop((0, max(0, -y), im.width, im.height))
        mid.alpha_composite(im, (x + room // 2, max(0, y)))
        x += im.width + room
    # Its rooms are taller than the other towns', so its street lies lower in the picture.
    drop = spec.get("drop", 0)
    lamps = (lambda im: im) if "pane" in spec else lights
    mid = mist(lamps(on_palette(mid, spec["ramps"])), MID_FOOT - 40, MID_FOOT + 60, spec["mist"])

    left, right, foot = spec["ridge"]
    top = spec.get("ridge_top", 0)
    im = tidy(load(town, "ridge"))
    if "roots" in spec:
        im = unghosted(im)
    im = im.crop((left, top, right, 324))
    if "ridge_fade" in spec:
        im = fading(im, spec["ridge_fade"])
    im = toned(im, spec["ridge_tone"][0], spec["ridge_mist"], spec["ridge_tone"][1], spec.get("pane"))
    back = im.transpose(Image.Transpose.FLIP_LEFT_RIGHT).crop((0, 0, W - im.width, im.height))
    ridge = Image.new("RGBA", (W, H))
    y = RIDGE_FOOT - foot + top
    for part, at in ((im, 0), (back, im.width)):
        part = part.crop((0, max(0, -y), part.width, part.height))
        ridge.alpha_composite(part, (at, max(0, y)))
    ridge = mist(lamps(on_palette(ridge, spec["ridge_ramps"])), RIDGE_FOOT - 70, RIDGE_FOOT + 10, spec["ridge_mist"])

    if drop:
        mid, ridge = lowered(mid, drop), lowered(ridge, drop)
    if "roots" in spec:
        ridge = Image.alpha_composite(roots(spec), ridge)

    if town == "polesend":
        # The two marsh towns are under one sky.
        return {"mid": mid, "ridge": ridge, "far": lampwick()["far"]}
    gain, share = spec.get("sky_tone", (1, 0))
    sky = np.array(toned(load(town, "sky"), gain, spec["air"], share))[:, 24:664]
    sky = np.concatenate([sky, sky[:, ::-1]], 1)
    far = np.zeros((H, W, 4), np.uint8)
    top = spec.get("sky_top", SKY_TOP)
    far[:top] = sky[top:0:-1]
    far[top:top + len(sky)] = sky
    far[top + len(sky):] = sky[-1]
    return {"mid": mid, "ridge": ridge, "far": on_palette(Image.fromarray(far), spec["far"])}


TOWNS = {"lampwick": lampwick, **{t: (lambda t=t: street(t)) for t in SPECS}}


def main():
    for town, build in TOWNS.items():
        name = FILES.get(town, town)
        for layer, im in build().items():
            im.save(BG / f"{name}_{layer}.png", optimize=True)
            print(f"{name}_{layer}", im.size)


if __name__ == "__main__":
    main()
