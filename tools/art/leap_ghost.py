#!/usr/bin/env python3
"""Thane Vorrund coming down, in gold, which stands where his leap will land (design bible 12.290 and 12.297):
assets/vfx/thane_landing.png, the king on top and the cracked king under him, eight steps of the tell across.
He is drawn here in a few long strokes laid over a frame of his own leap (`SHEETS`), and not cut from it: every
tooth of his cape and his glass in the line made a scribble of it. If castgen.py changes that frame's pose, lay the
strokes again (a test holds the two together).

Run from the repository's root: python3 tools/art/leap_ghost.py [--sheet OUT.png]   (2x, to look at)"""
import json
import sys

import numpy as np
from PIL import Image, ImageDraw

from wavegen import GOLD, GOLD_DARK, GROWS, WAITING, near, smooth

OUT = "assets/vfx/thane_landing.png"
# The frame of his leap each was drawn over. The cracked king brings the axe down off his shoulder: over his
# head it is lost against his glass.
SHEETS = {"thane_vorrund": 4, "thane_vorrund_cracked": 0}
# The cell cut from a sheet's own, in its pixels (two a world pixel), and his middle and his foot in it.
WIDE, TALL, MIDDLE, FOOT = 208, 216, 100, 212
# How far up him the light climbs (sheet pixels): all of him, from his cape's hem to the axe.
CLIMB = 210
SS = 4                     # he is drawn this much larger, then cut to whole pixels
# Strokes, in the cell's pixels: each is a curve through its points, and two meet in a corner.
KING = [
    [(82, 88), (82, 72), (83, 48)], [(83, 48), (91, 60)], [(91, 60), (98, 42)], [(98, 42), (106, 58)],
    [(106, 58), (113, 42)], [(113, 42), (119, 58)], [(119, 58), (126, 44)], [(126, 44), (127, 58)],
    [(127, 58), (138, 56), (147, 62), (146, 80), (134, 104)], [(134, 104), (142, 118), (151, 135)],
    [(151, 135), (141, 135), (134, 134)], [(134, 134), (144, 146), (152, 163)],
    [(152, 163), (136, 175), (116, 184), (92, 193), (74, 190)],
    [(74, 190), (52, 194), (26, 211)], [(26, 211), (29, 190), (44, 170), (64, 150), (72, 126), (74, 104), (82, 88)]]
KING_AXE = [[(23, 29), (38, 19), (66, 20), (84, 29), (97, 43)], [(97, 43), (82, 43), (70, 47)], [(70, 47), (69, 60)],
    [(69, 60), (58, 61), (51, 73)], [(51, 73), (45, 61), (36, 54)], [(36, 54), (36, 47)], [(36, 47), (46, 47)],
    [(46, 47), (42, 36), (23, 29)]]
KING_HAFT = ((60, 52), (186, 75))
KING_BEARD = [[(112, 88), (126, 90), (134, 104), (151, 135)], [(151, 135), (134, 131), (120, 122)], [(120, 122), (119, 134), (110, 118), (112, 88)]]
CRACKED = [
    [(84, 66), (82, 50), (84, 34)], [(84, 34), (92, 46)], [(92, 46), (96, 30)], [(96, 30), (101, 42)],
    [(101, 42), (104, 13)], [(104, 13), (110, 40)], [(110, 40), (114, 46)], [(114, 46), (121, 30)], [(121, 30), (122, 60), (124, 78)],
    [(124, 78), (136, 80), (142, 89), (137, 106), (126, 116)], [(126, 116), (125, 150), (128, 180)],
    [(128, 180), (118, 194), (98, 203), (72, 205)], [(72, 205), (52, 208)],
    [(52, 208), (58, 180), (58, 140)], [(58, 140), (38, 144)], [(38, 144), (48, 130)], [(48, 130), (16, 117)],
    [(16, 117), (44, 108)], [(44, 108), (10, 82)], [(10, 82), (34, 82), (62, 90)], [(62, 90), (72, 76), (84, 66)]]
CRACKED_AXE = [[(25, 47), (40, 38), (62, 38), (82, 46), (98, 61)], [(98, 61), (82, 62), (70, 65)], [(70, 65), (70, 78)],
    [(70, 78), (58, 78), (50, 88)], [(50, 88), (45, 78), (36, 73)], [(36, 73), (36, 66)], [(36, 66), (46, 66)],
    [(46, 66), (42, 55), (25, 47)]]
CRACKED_HAFT = ((60, 71), (195, 107))
CRACKED_BEARD = [[(92, 62), (122, 62)], [(122, 62), (126, 90), (127, 116), (122, 143)], [(122, 143), (114, 118), (100, 96), (92, 62)]]
STROKES = {"thane_vorrund": (KING, KING_AXE, KING_HAFT, KING_BEARD), "thane_vorrund_cracked": (CRACKED, CRACKED_AXE, CRACKED_HAFT, CRACKED_BEARD)}
HAFT = 4.0                 # how thick the axe's haft is
# Inside the line he is flat (bible 12.297): a dim gold shade, and his beard and axe a step over it.
SHADE, STEEL = np.array((58, 40, 38)), np.array((104, 74, 46))
BODY = 150


def pose(name, frame):
    """The frame of his own leap the strokes lie over."""
    meta = json.load(open(f"assets/sprites/{name}.json", encoding="utf-8"))
    im = Image.open(f"assets/sprites/{name}.png").convert("RGBA")
    (w, h), (ox, oy), a = meta["cell"], meta["origin"], meta["animations"]["leap"]
    x, y = frame * w + ox - MIDDLE, a["row"] * h + oy - FOOT
    return np.array(im.crop((x, y, x + WIDE, y + TALL))).astype(int)


def filled(draw):
    """What `draw` paints on a canvas SS times as large, cut to whole pixels."""
    big = Image.new("L", (WIDE * SS, TALL * SS))
    draw(ImageDraw.Draw(big))
    return np.array(big.resize((WIDE, TALL), Image.BOX)) > 127


def closed(strokes):
    edge = np.vstack([smooth(s) if len(s) > 2 else np.array(s, float) for s in strokes])
    return filled(lambda d: d.polygon([tuple(p) for p in (edge + 0.5) * SS], fill=255))


def drawn(name):
    """(the line round him, all of him, what of him is pale: his axe and his beard)."""
    body, head, haft, beard = STROKES[name]
    axe = closed(head) | filled(lambda d: d.line([tuple((c + 0.5) * SS for c in p) for p in haft], fill=255, width=round(HAFT * SS)))
    solid = closed(body) | axe
    # No hole in him: the line is his outline alone.
    out = np.zeros(solid.shape, bool)
    out[0] = True
    while (more := (near(out) & ~solid) | out).sum() > out.sum():
        out = more
    return ~out & ~shrink(~out, 2), ~out, axe | closed(beard)


def shrink(mask, by):
    for _ in range(by):
        mask = ~near(~mask)
    return mask


def ghost(him, g):
    """Him, `g` steps into the tell. All of him stands from the first step; the time gone burns up the line."""
    rim, solid, pale = him
    k = g / (GROWS - 1)
    up = FOOT - np.mgrid[0:TALL, 0:WIDE][0]
    burnt = up < 8 + k * CLIMB
    rgb, alpha = np.zeros(rim.shape + (3,)), np.zeros(rim.shape)
    rgb[solid], alpha[solid] = SHADE, BODY
    rgb[pale] = STEEL
    seam = near(rim) & ~solid
    rgb[seam], alpha[seam] = GOLD_DARK, 170
    rgb[rim], alpha[rim] = WAITING, 255
    rgb[rim & burnt] = GOLD
    return np.dstack([rgb, alpha]).astype(np.uint8)


def sheet():
    rows = [drawn(n) for n in SHEETS]
    return Image.fromarray(np.vstack([np.hstack([ghost(r, g) for g in range(GROWS)]) for r in rows]))


if __name__ == "__main__":
    s = sheet()
    s.save(OUT)
    if "--sheet" in sys.argv:
        look = Image.new("RGBA", (WIDE * 4, TALL * 2), (40, 42, 62, 255))
        for i, name in enumerate(SHEETS):
            look.alpha_composite(Image.fromarray(pose(name, SHEETS[name]).astype(np.uint8)), (0, i * TALL))
            look.alpha_composite(Image.fromarray(pose(name, SHEETS[name]).astype(np.uint8)), (WIDE, i * TALL))
            look.alpha_composite(s.crop((WIDE, i * TALL, WIDE * 2, i * TALL + TALL)), (WIDE, i * TALL))
            for c in (1, 7):
                look.alpha_composite(s.crop((c * WIDE, i * TALL, c * WIDE + WIDE, i * TALL + TALL)), ((2 + c // 7) * WIDE, i * TALL))
        look.resize((look.width * 2, look.height * 2), 0).save(sys.argv[sys.argv.index("--sheet") + 1])
