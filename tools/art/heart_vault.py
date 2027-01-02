#!/usr/bin/env python3
"""Packs the vault over the Everbloom's Heart and the two stems it stands on (design bible 12.308).

Three PixelLab pictures (art/pixellab/scenery/heart_*/base.png, asked for by `scene_paint.py`) at the hero's 2x
density on a green key: two stems and two lengths of root. The key comes off, they are laid out over the whole
chamber and put on the master palette, and the light the three flowers throw on them is parted from them. Four
rows, each as wide as the chamber: the stems, their light, the vault's roots, their light. `HeartVault` draws them.

Usage: python3 tools/art/heart_vault.py [--sheet OUT.png]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from bloom_shelves import biggest
from bloom_stalk import SCENERY, keyed
from great_bud import onto, ramps

OUT = Path(__file__).resolve().parents[2] / "assets" / "scenery" / "heart_vault.png"
WIDE = 1920                              # art px: the whole room's width, its two walls too
STEMS_TALL, VAULT_TALL = 576, 208
STEMS = (("heart_stem", 682), ("heart_stem_b", 1238))        # the column each stem's middle stands on
VAULT_OVER = 56                          # the vault's first row lies this far over the stems' (see HeartVault)
LENGTHS = ((0, False), (1, False), (0, True))                # which length of root, and whether it is turned round
BANDS = ((0, 192), (192, 384))
LAP = 72                                 # each length laps this far over the next
FADE = 40                                # the vault's upper edge thins out into the ceiling over this many rows
END_FADE = 36                            # and its ends into the walls over this many columns
STEM_VALUE, VAULT_VALUE = 0.72, 0.66     # behind what is played: darker than the shelves
LIGHTEST = 118                           # no channel of the flesh reaches this
MOUTHS = ((403, 148), (960, 148), (1517, 148))               # the three flowers' mouths, in the stems' rows
REACH = 430                              # how far a flower's light is thrown, art px
LIT = slice(1, 4)                        # its tones, sky-1 to sky-3: under the light's own


def piece(name):
    px = keyed(name)
    px[~biggest(px[..., 3] > 0)] = 0
    return px


def stems():
    out = np.zeros((STEMS_TALL, WIDE, 4), np.uint8)
    for name, middle in STEMS:
        px = piece(name)
        x = middle - px.shape[1] // 2
        there = out[:, x:x + px.shape[1]]
        solid = px[..., 3] > 0
        there[solid] = px[solid]
    return out


def seam(a, b):
    """The quietest way down through where two lengths lap: the column each row is cut at, along their creases."""
    both = (a[..., 3] > 0) & (b[..., 3] > 0)
    cost = np.where(both, np.abs(a[..., :3].astype(float) - b[..., :3]).sum(-1) + a[..., :3].mean(-1) + b[..., :3].mean(-1), 90)
    for y in range(1, len(cost)):
        up = np.pad(cost[y - 1], 1, constant_values=1e9)
        cost[y] += np.minimum(np.minimum(up[:-2], up[1:-1]), up[2:])
    at = [int(cost[-1].argmin())]
    for y in range(len(cost) - 2, -1, -1):
        near = range(max(0, at[-1] - 1), min(cost.shape[1], at[-1] + 2))
        at.append(min(near, key=lambda x: cost[y, x]))
    return at[::-1]


def vault():
    """The lengths of root, one on the next, cut along their own creases."""
    both = piece("heart_vault")
    out = np.zeros((VAULT_TALL, WIDE, 4), np.uint8)
    step = both.shape[1] - LAP
    for i, (which, turned) in enumerate(LENGTHS):
        px = both[slice(*BANDS[which])]
        px = px[:, ::-1] if turned else px
        x = i * step
        there = out[:len(px), x:x + px.shape[1]]
        cuts = seam(there[:, :LAP].copy(), px[:, :LAP]) if i else [0] * len(px)
        for row, cut in enumerate(cuts):
            there[row, cut:] = px[row, cut:]
    return out


def thinned(out):
    """The vault's upper edge and its two ends, worn away into the ceiling and the walls: the creases go
    first and the light along the strands last."""
    solid = out[..., 3] > 0
    level = out[..., :3].mean(-1)
    top = np.where(solid.any(0), solid.argmax(0), 0)
    rows, cols = np.mgrid[:out.shape[0], :out.shape[1]]
    inner = np.minimum((rows - top) / FADE, np.minimum(cols, WIDE - 1 - cols) / END_FADE)
    grain = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16
    keep = 0.75 * np.clip(level / 110, 0, 1) + 0.25 * grain[rows // 2 % 4, cols // 2 % 4]
    out[solid & (keep < 0.95 - inner * 1.15)] = 0
    return out


def lit(art, row, value):
    """`art` on the palette with no light on it, and the light the flowers throw on it alone: on the strands'
    own light side, on the side of it toward a flower, and less with every step away."""
    solid = art[..., 3] > 0
    level = np.where(solid, art[..., :3].mean(-1), 0)
    shades = ramps(("night", "crystal"))
    dark, light = np.zeros_like(art), np.zeros_like(art)
    tones, back = np.unique(art[solid][:, :3], axis=0, return_inverse=True)
    dark[solid, :3] = onto(tones.astype(float) * value, shades[shades.max(1) < LIGHTEST])[back.reshape(-1)]
    dark[solid, 3] = 255
    ys, xs = np.nonzero(solid)
    strength = np.zeros(len(ys))
    soft = np.pad(level, 3, mode="edge")
    for mx, my in MOUTHS:
        dx, dy = mx - xs, my - row - ys
        far = np.hypot(dx, dy)
        # Toward the flower it falls away (an edge, or the next strand's crease): that side takes the light.
        sx, sy = np.round(3 * dx / (far + 1)).astype(int), np.round(3 * dy / (far + 1)).astype(int)
        here, there = level[ys, xs], soft[ys + 3 + sy, xs + 3 + sx]
        faces = (here - there > 14) & (here > 40)
        strength = np.maximum(strength, np.where(faces, np.clip(1 - far / REACH, 0, 1), 0))
    sky = ramps(("sky",))[LIT]
    on = strength > 0.06
    light[ys[on], xs[on], :3] = sky[np.digitize(strength[on], (0.3, 0.55))]
    light[ys[on], xs[on], 3] = 255
    return dark, light


def sheet():
    return Image.fromarray(np.vstack([*lit(stems(), 0, STEM_VALUE), *lit(thinned(vault()), -VAULT_OVER, VAULT_VALUE)]))


def main():
    picture = sheet()
    if "--sheet" in sys.argv:
        look = Image.new("RGBA", (WIDE, STEMS_TALL + VAULT_OVER), (34, 20, 40, 255))
        rows = (0, STEMS_TALL, STEMS_TALL * 2, STEMS_TALL * 2 + VAULT_TALL)
        for i, tall in enumerate((STEMS_TALL, STEMS_TALL, VAULT_TALL, VAULT_TALL)):
            look.alpha_composite(picture.crop((0, rows[i], WIDE, rows[i] + tall)), (0, VAULT_OVER if i < 2 else 0))
        look.save(sys.argv[sys.argv.index("--sheet") + 1])
        return
    picture.save(OUT, optimize=True)
    print(OUT, picture.size)


if __name__ == "__main__":
    main()
