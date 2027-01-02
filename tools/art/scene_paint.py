#!/usr/bin/env python3
"""Asks PixelLab for a large landmark or backdrop, painted over a flat blockout on a key (bible 12.251).

A blockout at the final size, on a flat key, with the background kept, holds a picture's size and
where its floors are; words alone do not. 25 generations a picture.

Usage: python3 tools/art/scene_paint.py --sheet OUT.png        draw the blockouts, spend nothing
       python3 tools/art/scene_paint.py --paint NAME [NAME...]  paint into art/pixellab/scenery/<name>/paint/
Copy the take you keep to art/pixellab/scenery/<name>/base.png and run that picture's own script.
"""
import base64
import io
import json
import math
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
KEY = (255, 0, 255, 255)
GREEN = (0, 255, 0, 255)       # the key of a picture whose own paint is magenta
GREENED = (" Everything outside it is one perfectly flat pure green (#00ff00) background, with no ground, no sky, no shadow and no glow on it.")
KEYED = (" Everything outside it is one perfectly flat pure magenta (#ff00ff) background, with no ground, no sky, no shadow and no glow on it.")
STYLE = (" Highly detailed pixel art, crisp one-pixel detail, selective dark outline, muted natural colours, light from the upper left, "
         "dark fantasy side-scroller, seen strictly from the side, flat orthographic view, no perspective. No people, no text.")


def mill():
    """The great mill of the Windward Climb. Its three floors are the room's own (great_mill.gd)."""
    im = Image.new("RGBA", (464, 576), KEY)
    d = ImageDraw.Draw(im)
    trunk, wood, silk, pane, door = (96, 74, 58, 255), (140, 104, 70, 255), (206, 200, 170, 255), (240, 190, 80, 255), (60, 44, 38, 255)
    d.polygon([(200, 60), (420, 60), (404, 300), (420, 470), (462, 575), (130, 575), (196, 470), (214, 300)], fill=trunk)
    hub = (186, 192)
    for a in (22, 112, 202, 292):
        u, v = math.cos(math.radians(a)), math.sin(math.radians(a))
        leaf = [(0, 0), (60, -30), (120, -36), (168, 0), (120, 14), (60, 10)]
        d.polygon([(hub[0] + x * u - y * v, hub[1] + x * v + y * u) for x, y in leaf], fill=silk)
        d.line([hub, (hub[0] + 176 * u, hub[1] + 176 * v)], fill=wood, width=8)
    d.ellipse((hub[0] - 24, hub[1] - 24, hub[0] + 24, hub[1] + 24), fill=wood)
    for x0, x1, y in ((24, 184, 376), (216, 440, 248), (280, 440, 24)):
        d.rectangle((x0, y, x1, y + 12), fill=wood)
    d.polygon([(130, 388), (200, 388), (200, 460)], fill=wood)
    d.rounded_rectangle((286, 290, 342, 364), 26, fill=pane)
    d.rounded_rectangle((270, 436, 344, 575), 34, fill=door)
    return im


def crowns():
    """The Boughs' ridge layer: the crowns of far great trees, three planes of them. Its two ends match."""
    im = Image.new("RGBA", (688, 384), KEY)
    d = ImageDraw.Draw(im)
    wide = 640
    planes = (((128, 164, 150, 255), 190, ((70, 40, 120, 74), (300, 14, 150, 90), (520, 60, 110, 66))),
              ((74, 116, 88, 255), 268, ((180, 150, 130, 70), (420, 128, 120, 80), (610, 170, 100, 60))),
              ((34, 62, 48, 255), 340, ((60, 262, 120, 60), (310, 250, 140, 66), (520, 274, 110, 56))))
    for col, foot, domes in planes:
        for cx, top, half, high in domes:
            for off in (-wide, 0, wide):
                x = cx + off
                d.ellipse((x - half, top, x + half, top + high * 2), fill=col)
                d.polygon([(x - 13, top + high), (x + 13, top + high), (x + 26, 384), (x - 26, 384)], fill=col)
        for off in range(0, 688, 4):
            d.rectangle((off, foot + 8 * math.sin(off * math.tau / 320), off + 4, 384), fill=col)
    return im


def mouths(parts=False):
    """The Three Mouths, the Fountain Plaza's back wall: the Ylden carved over three niches, a root run down to each.
    `parts` draws only the carving, a flat color each: the crown and trunk red, the three roots 1, 2 and 3 in blue."""
    im = Image.new("RGBA", (448, 576), KEY)
    d = ImageDraw.Draw(im)
    wall, ledge, carve, niche, bronze, lamp = (92, 88, 108, 255), (132, 126, 150, 255), (166, 160, 176, 255), (34, 28, 42, 255), (150, 104, 56, 255), (240, 190, 80, 255)
    d.polygon([(72, 300), (72, 150), (120, 70), (224, 6), (328, 70), (376, 150), (376, 300)], fill=ledge)
    d.polygon([(86, 300), (86, 156), (130, 80), (224, 22), (318, 80), (362, 156), (362, 300)], fill=wall)
    d.rectangle((24, 300, 424, 556), fill=wall)
    d.rectangle((14, 290, 434, 306), fill=ledge)
    d.rectangle((14, 552, 434, 575), fill=ledge)
    for cx in MOUTHS:
        d.pieslice((cx - 44, 340, cx + 44, 428), 180, 360, fill=niche)
        d.rectangle((cx - 44, 384, cx + 44, 530), fill=niche)
        d.rectangle((cx - 14, 384, cx + 14, 404), fill=ledge)
        d.rectangle((cx - 7, 404, cx + 7, 410), fill=bronze)
    d.rectangle((34, 526, 414, 552), fill=ledge)
    for x in (40, 408):
        d.rectangle((x - 7, 420, x + 7, 442), fill=lamp)
    tree, roots = carve, (carve,) * 3
    if parts:
        im = Image.new("RGBA", im.size)
        d = ImageDraw.Draw(im)
        tree, roots = (255, 0, 0, 255), ((0, 0, 1, 255), (0, 0, 2, 255), (0, 0, 3, 255))
    for box in ((112, 92, 212, 184), (236, 92, 336, 184), (150, 44, 298, 160), (128, 130, 216, 206), (232, 130, 320, 206)):
        d.ellipse(box, fill=tree)
    d.polygon([(212, 180), (236, 180), (240, 256), (208, 256)], fill=tree)
    d.line([(214, 252), (170, 276), (118, 286), (100, 312), (100, 340)], fill=roots[0], width=12)
    d.line([(224, 252), (224, 340)], fill=roots[1], width=12)
    d.line([(234, 252), (278, 276), (330, 286), (348, 312), (348, 340)], fill=roots[2], width=12)
    return im


def works():
    """The Hollin Tower's ridge layer: the dwarves' dead works, three planes of furnaces and stacks. Its two ends match."""
    im = Image.new("RGBA", (688, 384), KEY)
    d = ImageDraw.Draw(im)
    wide = 640
    # (color, the row its roofs run on, ((middle, half width, top, shape), ...))
    planes = (((112, 100, 134, 255), 196, ((40, 26, 70, "stack"), (150, 58, 118, "dome"), (262, 22, 40, "stack"), (330, 40, 96, "tower"), (452, 24, 60, "stack"), (552, 62, 112, "dome"))),
              ((72, 64, 90, 255), 270, ((90, 66, 176, "dome"), (196, 24, 128, "stack"), (302, 54, 190, "tower"), (418, 72, 170, "dome"), (520, 26, 122, "stack"), (604, 36, 196, "tower"))),
              ((38, 32, 48, 255), 338, ((30, 60, 276, "dome"), (170, 44, 288, "tower"), (276, 20, 236, "stack"), (372, 70, 268, "dome"), (490, 46, 282, "tower"), (580, 20, 240, "stack"))))
    for col, foot, things in planes:
        for cx, half, top, shape in things:
            for off in (-wide, 0, wide):
                x = cx + off
                if shape == "dome":
                    d.pieslice((x - half, top, x + half, top + half * 2), 180, 360, fill=col)
                    d.rectangle((x - half, top + half, x + half, 384), fill=col)
                    d.rectangle((x - 9, top - 26, x + 9, top + 20), fill=col)
                elif shape == "stack":
                    d.polygon([(x - half * 0.6, top), (x + half * 0.6, top), (x + half, 384), (x - half, 384)], fill=col)
                    d.rectangle((x - half * 0.8, top, x + half * 0.8, top + 9), fill=col)
                else:
                    d.rectangle((x - half, top, x + half, 384), fill=col)
                    d.rectangle((x - half - 6, top, x + half + 6, top + 9), fill=col)
        d.rectangle((0, foot, 688, 384), fill=col)
    return im


def crucible():
    """The Smelter's great crucible, tipped over its trough (crucible.gd). The metal that falls between them is the game's."""
    im = Image.new("RGBA", (448, 448), KEY)
    d = ImageDraw.Draw(im)
    iron, band, metal, stone = (92, 86, 112, 255), (56, 50, 70, 255), (246, 176, 60, 255), (120, 116, 108, 255)
    cx, cy, tip = 208, 136, math.radians(20)

    def at(x, y):
        return (cx + x * math.cos(tip) - y * math.sin(tip), cy + x * math.sin(tip) + y * math.cos(tip))

    d.rectangle((70, 14, 346, 34), fill=band)                       # the yoke
    for x in (82, 334):
        d.rectangle((x - 7, 0, x + 7, 150), fill=band)              # its two arms
    bowl = [at(112 * math.cos(a), 128 * math.sin(a)) for a in [math.pi * i / 40 for i in range(41)]]
    d.polygon(bowl, fill=iron)
    for y in (34, 78):
        half = 112 * math.sqrt(1 - (y / 128) ** 2)
        d.line([at(-half, y), at(half, y)], fill=band, width=9)
    d.polygon([at(116 * math.cos(a), 34 * math.sin(a)) for a in [math.tau * i / 60 for i in range(60)]], fill=band)
    d.polygon([at(102 * math.cos(a), 24 * math.sin(a)) for a in [math.tau * i / 60 for i in range(60)]], fill=metal)
    d.polygon([at(96, -14), at(134, 0), at(98, 26)], fill=band)     # the pouring lip
    d.rectangle((24, 404, 424, 447), fill=stone)                    # the trough
    d.rectangle((40, 404, 408, 414), fill=metal)
    return im


def furnace():
    """The great furnace behind the crucible: it feeds it from the spout on its right side."""
    im = Image.new("RGBA", (448, 576), KEY)
    d = ImageDraw.Draw(im)
    brick, dark, iron, fire = (128, 88, 74, 255), (84, 58, 56, 255), (70, 64, 86, 255), (250, 170, 60, 255)
    d.polygon([(150, 0), (254, 0), (274, 170), (130, 170)], fill=dark)          # the stack
    d.polygon([(110, 160), (294, 160), (356, 330), (372, 575), (32, 575), (48, 330)], fill=brick)
    for y in (160, 246, 330, 520):
        half = 96 + (y - 160) * 0.42 if y <= 330 else 166
        d.rectangle((202 - half, y, 202 + half, y + 14), fill=iron)
    d.pieslice((120, 366, 284, 530), 180, 360, fill=fire)
    d.rectangle((120, 448, 284, 520), fill=fire)
    d.ellipse((182, 270, 222, 310), fill=fire)
    d.polygon([(300, 200), (436, 226), (436, 246), (300, 240)], fill=iron)      # the spout
    return im


def halls():
    """The Sunken Spring's ridge layer: the drowned halls of the first dwarves, three planes of arches. Its two ends match."""
    im = Image.new("RGBA", (688, 384), KEY)
    d = ImageDraw.Draw(im)
    wide = 640
    # The far plane: one tall wall of the hall, pierced by great windows, its top broken.
    far, middle, near = (120, 140, 156, 255), (70, 88, 108, 255), (34, 44, 62, 255)
    for off in (-wide, 0, wide):
        d.polygon([(off, 384), (off, 60), (off + 90, 36), (off + 210, 30), (off + 250, 70), (off + 330, 84), (off + 400, 48), (off + 520, 22), (off + 640, 60), (off + 640, 384)], fill=far)
    for off in (-wide, 0, wide):
        for cx in (70, 180, 440, 550):
            x = cx + off
            d.pieslice((x - 34, 96, x + 34, 164), 180, 360, fill=KEY)
            d.rectangle((x - 34, 130, x + 34, 300), fill=KEY)
    # The middle plane: a great aqueduct on four piers, one of its arches fallen.
    for off in (-wide, 0, wide):
        for a, b in ((20, 180), (180, 340), (500, 660)):
            d.rectangle((off + a, 168, off + b, 384), fill=middle)
            mid = off + (a + b) // 2
            d.pieslice((mid - 56, 200, mid + 56, 312), 180, 360, fill=far)
            d.rectangle((mid - 56, 256, mid + 56, 384), fill=far)
        d.polygon([(off + 340, 168), (off + 384, 172), (off + 366, 206), (off + 352, 240), (off + 350, 384), (off + 340, 384)], fill=middle)
        d.polygon([(off + 500, 168), (off + 470, 176), (off + 484, 214), (off + 490, 384), (off + 500, 384)], fill=middle)
    # The near plane: drowned walls, a fallen drum and the Ylden's roots over them.
    for off in (-wide, 0, wide):
        d.polygon([(off + x, y) for x, y in ((0, 330), (70, 322), (110, 290), (150, 296), (190, 334), (300, 342), (380, 318), (430, 312), (470, 336), (560, 344), (640, 330), (640, 384), (0, 384))], fill=near)
    return im


def piers():
    """The Sunken Spring's mid layer: two great broken piers near at hand, with the Ylden's roots down them. Its two ends match."""
    im = Image.new("RGBA", (688, 384), KEY)
    d = ImageDraw.Draw(im)
    stone, root = (52, 62, 82, 255), (74, 62, 60, 255)
    for off in (-640, 0, 640):
        x = off + 150
        d.polygon([(x - 40, 384), (x - 34, 60), (x - 58, 40), (x - 52, 14), (x + 62, 20), (x + 120, 40), (x + 96, 56), (x + 40, 74), (x + 34, 384)], fill=stone)
        x = off + 486
        d.polygon([(x - 34, 384), (x - 30, 190), (x - 14, 168), (x + 6, 182), (x + 26, 154), (x + 32, 384)], fill=stone)
        d.line([(off + 176, 24), (off + 164, 110), (off + 188, 200), (off + 170, 290), (off + 196, 384)], fill=root, width=11)
        d.line([(off + 466, 384), (off + 474, 300), (off + 500, 236), (off + 494, 176)], fill=root, width=9)
    return im


def storm_spires():
    """The Storm Spires' ridge layer: the elves' dead lightning-works on their crags, three planes. Its two ends match."""
    im = Image.new("RGBA", (688, 384), KEY)
    d = ImageDraw.Draw(im)
    far, middle, near = (128, 104, 132, 255), (82, 66, 92, 255), (40, 32, 48, 255)

    def spire(x, half, top, foot, col, whole):
        d.polygon([(x - half, foot), (x - half * 0.7, top + half * 3), (x + half * 0.7, top + half * 3), (x + half, foot)], fill=col)
        if whole:
            d.polygon([(x - half * 1.2, top + half * 3), (x, top - half * 2), (x + half * 1.2, top + half * 3)], fill=col)
        else:
            d.polygon([(x - half * 0.7, top + half * 3), (x - half * 0.7, top), (x - half * 0.1, top + half * 1.6), (x + half * 0.7, top + half * 2.4), (x + half * 0.7, top + half * 3)], fill=col)

    def crag(off, pts, col):
        d.polygon([(off + x, y) for x, y in pts] + [(off + 640, 384), (off, 384)], fill=col)

    for off in (-640, 0, 640):
        for x, half, top, whole in ((60, 9, 96, 1), (96, 13, 40, 1), (128, 8, 120, 0), (330, 10, 84, 1), (362, 15, 24, 1), (396, 9, 104, 1), (548, 11, 74, 0), (580, 8, 116, 1)):
            spire(off + x, half, top, 250, far, whole)
        d.rectangle((off + 96, 168, off + 330, 175), fill=far)          # the long bridge between the far crowns
        for x in (150, 196, 242, 288):
            d.pieslice((off + x - 21, 175, off + x + 21, 217), 180, 360, fill=KEY)
        crag(off, ((0, 236), (50, 214), (110, 200), (170, 232), (250, 246), (320, 212), (380, 198), (440, 238), (520, 224), (580, 206), (640, 236)), far)
    for off in (-640, 0, 640):
        for x, half, top, whole in ((206, 21, 128, 0), (252, 12, 178, 1), (470, 24, 92, 0), (520, 13, 164, 1)):
            spire(off + x, half, top, 330, middle, whole)
        d.arc((off + 252, 196, off + 470, 414), 200, 262, fill=middle, width=17)   # a great arch, sprung and broken
        d.arc((off + 252, 196, off + 470, 414), 294, 340, fill=middle, width=17)
        crag(off, ((0, 312), (70, 300), (140, 276), (206, 262), (270, 284), (340, 316), (420, 280), (480, 266), (540, 290), (590, 306), (640, 312)), middle)
    for off in (-640, 0, 640):
        crag(off, ((0, 350), (40, 330), (84, 318), (120, 344), (200, 358), (280, 346), (330, 322), (372, 334), (410, 356), (520, 360), (590, 344), (640, 350)), near)
    return im


def storm_isles():
    """The Storm Spires' mid layer: three torn sky islands, no two alike, a ruin on two of them. Its two ends match."""
    im = Image.new("RGBA", (688, 384), KEY)
    d = ImageDraw.Draw(im)
    rock, ruin = (74, 60, 88, 255), (104, 90, 112, 255)
    for off in (-640, 0, 640):
        x = off + 130
        d.polygon([(x - 34, 118), (x - 34, 50), (x - 22, 34), (x - 12, 56), (x + 10, 62), (x + 12, 118)], fill=ruin)
        d.polygon([(x + 30, 118), (x + 32, 84), (x + 48, 78), (x + 50, 118)], fill=ruin)
        d.polygon([(x - 92, 126), (x - 60, 106), (x - 10, 112), (x + 40, 104), (x + 84, 122), (x + 60, 150), (x + 30, 168), (x + 14, 214), (x - 4, 250), (x - 20, 196), (x - 44, 176), (x - 62, 188), (x - 74, 150)], fill=rock)
        x = off + 400
        d.polygon([(x - 46, 60), (x - 18, 36), (x + 8, 48), (x + 40, 40), (x + 50, 62), (x + 24, 84), (x + 10, 122), (x - 6, 92), (x - 28, 88)], fill=rock)
        x = off + 520
        d.polygon([(x - 10, 214), (x - 8, 152), (x + 4, 136), (x + 12, 160), (x + 24, 214)], fill=ruin)
        d.polygon([(x - 70, 222), (x - 36, 204), (x + 20, 208), (x + 62, 200), (x + 78, 220), (x + 50, 244), (x + 34, 292), (x + 20, 262), (x - 8, 256), (x - 24, 304), (x - 42, 250)], fill=rock)
    return im


def bearer():
    """The Bridge Bearer of the Fallen Bridge (bridge_bearer.gd): the statue that held up the span, and what is left of it in its hands."""
    im = Image.new("RGBA", (464, 576), KEY)
    d = ImageDraw.Draw(im)
    stone, dark, span = (120, 116, 140, 255), (84, 80, 104, 255), (146, 140, 158, 255)
    d.polygon([(118, 575), (128, 520), (160, 500), (304, 500), (336, 520), (346, 575)], fill=dark)     # the plinth
    d.polygon([(186, 214), (278, 214), (270, 320), (300, 506), (164, 506), (194, 320)], fill=stone)     # the robe
    for side in (-1, 1):
        def at(x, y):
            return (232 + side * x, y)
        d.line([at(38, 224), at(92, 178), at(108, 88)], fill=stone, width=34, joint="curve")             # an arm
        d.polygon([at(30, 214), at(84, 190), at(104, 226), at(66, 300), at(40, 280)], fill=dark)         # its hanging sleeve
        d.polygon([at(86, 92), at(134, 92), at(142, 76), at(82, 76)], fill=stone)                         # its open hand
    d.polygon([(60, 78), (182, 78), (170, 58), (178, 40), (150, 34), (140, 12), (112, 22), (84, 6), (66, 34), (38, 44)], fill=span)
    d.polygon([(286, 78), (396, 78), (424, 52), (400, 40), (388, 18), (356, 28), (330, 14), (312, 44), (296, 50)], fill=span)
    d.ellipse((206, 140, 258, 212), fill=stone)                                                           # the bowed head
    d.polygon([(204, 172), (210, 128), (232, 96), (254, 128), (260, 172)], fill=dark)                     # its tall leaf hood
    return im


MOUTHS = (100, 224, 348)     # the middle of each niche


def kings():
    """Vorrhallow's ridge layer: the hall of the dwarf kings, two colossi before a wall, a stepped city, and what fell. Its two ends match."""
    im = Image.new("RGBA", (688, 384), KEY)
    d = ImageDraw.Draw(im)
    wide = 640
    far, king, middle, near = (112, 130, 150, 255), (134, 152, 170, 255), (66, 82, 104, 255), (30, 38, 56, 255)
    for off in (-wide, 0, wide):
        def at(*pts):
            return [(off + x, y) for x, y in pts]
        # The far plane: square pillars of unlike height under broken lintels, open between.
        for x, half, top in ((40, 26, 20), (272, 30, 0), (420, 24, 64), (606, 28, 34)):
            d.polygon(at((x - half, 384), (x - half + 4, top + 22), (x - half - 8, top + 14), (x - half - 8, top), (x + half + 8, top), (x + half + 8, top + 14), (x + half - 4, top + 22), (x + half, 384)), fill=far)
        d.polygon(at((0, 26), (180, 14), (206, 34), (170, 48), (0, 58)), fill=far)
        d.polygon(at((560, 56), (640, 26), (640, 58), (578, 74)), fill=far)
        # A king whole: crowned, bearded, his two hands on the head of a great hammer.
        d.polygon(at((92, 384), (84, 190), (74, 150), (96, 122), (126, 112), (130, 80), (126, 58), (138, 68), (146, 50), (156, 66), (166, 50), (174, 68), (186, 58), (182, 80), (186, 112), (216, 122), (238, 150), (228, 190), (220, 384)), fill=king)
        d.polygon(at((132, 92), (180, 92), (176, 150), (156, 186), (136, 150)), fill=far)
        d.rectangle((off + 122, 196, off + 190, 226), fill=far)
        d.rectangle((off + 149, 226, off + 163, 384), fill=far)
        # A king broken off at the breast, on a slant.
        d.polygon(at((452, 384), (446, 226), (436, 192), (458, 168), (490, 176), (512, 156), (536, 178), (566, 196), (560, 232), (556, 384)), fill=king)
        d.rectangle((off + 474, 236, off + 540, 264), fill=far)
        d.rectangle((off + 500, 264, off + 514, 384), fill=far)
    for off in (-wide, 0, wide):
        def at(*pts):
            return [(off + x, y) for x, y in pts]
        # The middle plane: the drowned city's stepped roofs, and a long stair up to the broken king.
        d.polygon(at((0, 300), (44, 300), (44, 276), (96, 276), (96, 318), (214, 318), (214, 290), (250, 290), (250, 246), (330, 246), (330, 268), (366, 268), (366, 300),
                     (392, 300), (392, 314), (418, 314), (418, 328), (444, 328), (444, 342), (560, 342), (560, 306), (604, 306), (604, 284), (640, 284), (640, 384), (0, 384)), fill=middle)
        for x, y in ((62, 292), (276, 264), (304, 264), (622, 304)):
            d.polygon(at((x - 8, y + 26), (x - 5, y), (x + 5, y), (x + 8, y + 26)), fill=near)
        # The near plane: rubble, and the broken king's crowned head on its side.
        d.polygon(at((0, 356), (70, 350), (120, 362), (200, 358), (262, 346), (330, 356), (372, 350), (384, 322), (410, 306), (446, 304), (474, 316), (484, 342), (520, 356), (590, 348), (640, 356), (640, 384), (0, 384)), fill=near)
    return im


def pillars():
    """Vorrhallow's mid layer: two great broken pillars split by stillglass, on a green key, since the glass is magenta. Its two ends match."""
    im = Image.new("RGBA", (688, 384), GREEN)
    d = ImageDraw.Draw(im)
    stone, glass, hot = (50, 58, 82, 255), (132, 52, 128, 255), (196, 96, 190, 255)
    for off in (-640, 0, 640):
        x = off + 170
        d.polygon([(x - 38, 384), (x - 34, 150), (x - 20, 128), (x - 4, 140), (x + 14, 104), (x + 34, 118), (x + 38, 384)], fill=stone)
        for tip, a, b, col in (((-92, 150), (-30, 236), (-22, 268), glass), ((-70, 108), (-26, 214), (-4, 240), hot), ((-110, 214), (-34, 250), (-30, 278), glass)):
            d.polygon([(x + tip[0], tip[1]), (x + a[0], a[1]), (x + b[0], b[1])], fill=col)
        x = off + 520
        d.polygon([(x - 30, 384), (x - 28, 262), (x - 8, 244), (x + 10, 258), (x + 28, 232), (x + 32, 384)], fill=stone)
        for tip, a, b, col in (((74, 206), (18, 288), (30, 312), hot), ((92, 262), (26, 304), (30, 328), glass)):
            d.polygon([(x + tip[0], tip[1]), (x + a[0], a[1]), (x + b[0], b[1])], fill=col)
    return im


MARSH_WIDE = 1280              # the drowned wood is painted at the canvas's own grain, in three pictures
MARSH_AT = (0, 427, 853)       # the column each starts at: each laps 85 columns over the next, and the last over the first
MARSH_FAR, MARSH_MIDDLE, MARSH_NEAR = (146, 160, 164, 255), (84, 98, 104, 255), (32, 40, 46, 255)
SCENERY = HERE.parents[1] / "art" / "pixellab" / "scenery"


def _tree(d, x, half, top, foot, lean, col, limbs):
    """A dead tree leaning by `lean` at its top. Each limb: how far down it grows, and where it ends from there."""
    def at(t):
        return x + lean * (1 - t) ** 1.4
    downs = (0, 0.25, 0.5, 0.78, 0.9, 1)
    left = [(at(t) - half * (0.42 + 0.35 * t + 6 * max(0, t - 0.78)), top + (foot - top) * t) for t in downs]
    right = [(at(t) + half * (0.3 + 0.4 * t + 6 * max(0, t - 0.78)), top + 8 + (foot - top - 8) * t) for t in downs]
    d.polygon(left + right[::-1], fill=col)
    for t, dx, dy in limbs:
        y = top + (foot - top) * t
        d.line([(at(t), y), (at(t) + dx * 0.55, y + dy * 0.35), (at(t) + dx, y + dy)], fill=col, width=max(3, int(half * 0.45)), joint="curve")


def _marsh(far, middle, reeds, seed):
    """A 512 px stretch of the drowned wood, with the ground lines every stretch shares."""
    import random
    im = Image.new("RGBA", (512, 512), KEY)
    d = ImageDraw.Draw(im)
    far(d)
    d.rectangle((0, 300, 511, 511), fill=MARSH_FAR)
    d.rectangle((0, 346, 511, 511), fill=MARSH_MIDDLE)
    middle(d)
    d.polygon([(0, 511), (0, 440), (120, 452), (300, 428), (420, 438), (511, 440), (511, 511)], fill=MARSH_NEAR)
    rng = random.Random(seed)
    for a, b in reeds:
        for x in range(a, b, 5):
            tall, lean = rng.randrange(40, 96), rng.randrange(-10, 11)
            d.line([(x, 446), (x + lean, 446 - tall)], fill=MARSH_NEAR, width=3)
            if rng.random() < 0.3:
                d.line([(x + lean, 446 - tall), (x + lean, 462 - tall)], fill=MARSH_NEAR, width=7)
    return im


def _clouds(px):
    """Where a stretch has a bank of cloud PixelLab was not asked for: paler and bluer than any far tree."""
    return (px[..., 1] > 184) & (px[..., 2] > 194)


def _joined(im, west=False, east=False):
    """`im` with the chapel's finished ends laid where the two pictures lap, if they are painted."""
    path = SCENERY / "marsh_chapel" / "base.png"
    if path.exists():
        import numpy as np
        px = np.array(Image.open(path).convert("RGBA"))
        px[_clouds(px)] = KEY
        done = Image.fromarray(px)
        if west:
            im.paste(done.crop((427, 0, 512, 512)), (0, 0))
        if east:
            im.paste(done.crop((0, 0, 85, 512)), (427, 0))
    return im


def marsh_chapel():
    """The first stretch of the drowned wood: a sunken chapel, a drowned roof and an old bog oak."""
    def far(d):
        for x, half, top, lean, limbs in ((42, 9, 84, 10, ((0.3, -30, -30),)), (246, 10, 60, 12, ((0.2, 40, -38), (0.4, -36, -30))), (468, 12, 90, 8, ((0.2, -36, -34),))):
            _tree(d, x, half, top, 330, lean, MARSH_FAR, limbs)

    def middle(d):
        d.polygon([(108, 380), (100, 236), (92, 232), (130, 104), (138, 78), (146, 106), (176, 226), (170, 232), (186, 380)], fill=MARSH_MIDDLE)
        d.polygon([(130, 380), (160, 312), (180, 290), (294, 312), (312, 380)], fill=MARSH_MIDDLE)
        _tree(d, 420, 24, 66, 390, -44, MARSH_MIDDLE, ((0.1, 84, -10), (0.24, -110, -56), (0.42, 90, -20), (0.55, -80, -26)))
    return _marsh(far, middle, ((0, 60), (110, 180), (210, 330), (400, 512)), 1)


def marsh_fallen():
    """The second: one giant oak that fell across the mire, its plate of roots stood up on end."""
    def far(d):
        for x, half, top, lean, limbs in ((150, 13, 24, -14, ((0.18, -44, -36), (0.32, 50, -36))), (262, 8, 104, 8, ((0.26, 34, -34),)), (372, 14, 44, 16, ((0.2, -52, -34), (0.34, 44, -46)))):
            _tree(d, x, half, top, 330, lean, MARSH_FAR, limbs)

    def middle(d):
        d.polygon([(118, 388), (104, 300), (126, 236), (150, 214), (176, 250), (186, 300), (198, 388)], fill=MARSH_MIDDLE)
        for a, b in (((130, 250), (92, 214)), ((146, 222), (138, 172)), ((166, 240), (196, 196)), ((116, 300), (78, 288))):
            d.line([a, b], fill=MARSH_MIDDLE, width=9)
        d.polygon([(176, 280), (300, 312), (418, 340), (418, 362), (300, 372), (180, 372)], fill=MARSH_MIDDLE)
        for a, b, c in (((290, 312), (316, 262), (300, 214)), ((350, 326), (392, 286), (416, 270))):
            d.line([a, b, c], fill=MARSH_MIDDLE, width=12, joint="curve")
    return _joined(_marsh(far, middle, ((86, 130), (210, 290), (360, 420)), 2), west=True)


def marsh_graves():
    """The third: a twisted oak over the chapel's drowned graves."""
    def far(d):
        for x, half, top, lean, limbs in ((60, 9, 92, -10, ((0.24, 34, -28),)), (292, 13, 30, 14, ((0.2, 50, -34), (0.34, -46, -40))), (396, 9, 110, -8, ((0.26, -30, -30),))):
            _tree(d, x, half, top, 330, lean, MARSH_FAR, limbs)

    def middle(d):
        d.line([(196, 380), (170, 300), (208, 226), (176, 160), (190, 104)], fill=MARSH_MIDDLE, width=40, joint="curve")
        d.polygon([(120, 392), (168, 336), (222, 336), (270, 392)], fill=MARSH_MIDDLE)
        for a, b, c in (((186, 170), (120, 150), (92, 104)), ((200, 220), (262, 196), (300, 210)), ((178, 280), (128, 262), (100, 274))):
            d.line([a, b, c], fill=MARSH_MIDDLE, width=14, joint="curve")
        for x, w, h, lean in ((298, 34, 112, 8), (340, 26, 78, -9), (372, 36, 126, 12), (412, 14, 60, -4)):
            d.polygon([(x, 384), (x + lean, 384 - h + 8), (x + lean + w // 2, 384 - h), (x + lean + w, 384 - h + 8), (x + w, 384)], fill=(66, 78, 84, 255))
    return _joined(_marsh(far, middle, ((40, 110), (240, 300), (400, 426)), 3), east=True)


def marsh_trees():
    """The Haar's mid layer: two drowned bog trees near at hand, one hollow and broken, one leaning."""
    im = Image.new("RGBA", (688, 384), KEY)
    d = ImageDraw.Draw(im)
    bark, moss = (62, 62, 60, 255), (84, 98, 74, 255)
    d.polygon([(40, 383), (84, 330), (104, 250), (100, 150), (88, 92), (112, 112), (124, 70), (142, 118), (160, 96), (172, 160), (176, 250), (200, 336), (250, 383)], fill=bark)
    d.line([(168, 190), (214, 150), (262, 146)], fill=bark, width=18, joint="curve")
    d.line([(108, 210), (70, 176), (30, 176)], fill=bark, width=14, joint="curve")
    d.ellipse((122, 214, 152, 282), fill=(30, 32, 34, 255))
    d.polygon([(430, 383), (480, 340), (512, 250), (538, 150), (560, 40), (582, 36), (580, 150), (566, 260), (580, 340), (650, 383)], fill=bark)
    d.line([(556, 130), (500, 82), (440, 76)], fill=bark, width=16, joint="curve")
    d.line([(574, 90), (620, 50), (664, 54)], fill=bark, width=12, joint="curve")
    for x, y, n in ((222, 158, 44), (244, 152, 30), (46, 182, 34), (462, 84, 50), (486, 90, 34), (640, 58, 36)):
        d.polygon([(x - 7, y), (x + 7, y), (x + 1, y + n)], fill=moss)
    return im


def _near_tree(box, scale):
    """One of the two near trees, from the small picture of both, on its own 464x576 canvas."""
    small = Image.open(SCENERY / "marsh_trees" / "base.png").convert("RGBA").crop(box)
    big = small.resize((round(small.width * scale), round(small.height * scale)), Image.NEAREST)
    im = Image.new("RGBA", (464, 576), KEY)
    im.paste(big, ((464 - big.width) // 2, 576 - big.height))
    return im


def marsh_hollow():
    """The hollow tree of the Haar's mid layer, at the canvas's own grain."""
    return _near_tree((0, 66, 306, 384), 1.5)


def marsh_leaner():
    """And the leaning one."""
    return _near_tree((374, 30, 662, 384), 1.6)


def _twice(box, size, at, keep=(), name="dwarf_kings", key=KEY, foot=None):
    """A piece of one of Vorrhallow's old pictures, enlarged to the canvas's own grain and laid at `at` on a key.
    Only what is in a `keep` box stays; from row `foot` down, the row over it runs on."""
    old = Image.open(SCENERY / name / "base.png").convert("RGBA")
    px = old.load()
    for y in range(old.height):
        for x in range(old.width):
            r, g, b, _ = px[x, y]
            loose = (g - max(r, b) if name == "glass_pillars" else min(r, b) - g) > 40
            if loose or (keep and not any(x0 <= x < x1 and y0 <= y < y1 for x0, y0, x1, y1 in keep)):
                px[x, y] = key
    part = old.crop(box)
    if foot:
        row = part.crop((0, foot - box[1], part.width, foot - box[1] + 1))
        for y in range(foot - box[1], part.height):
            part.paste(row, (0, y))
    im = Image.new("RGBA", size, key)
    im.paste(part.resize((part.width * 2, part.height * 2), Image.NEAREST), at)
    return im


def king_whole():
    """The first king alone, 324 px wide: bible 12.296. His foot runs on under the city."""
    return _twice((84, 40, 254, 264), (384, 480), (22, 16), ((145, 42, 205, 100), (88, 84, 251, 264)), foot=226)


def king_broken():
    """The king broken off at the breast, alone."""
    return _twice((426, 124, 570, 282), (320, 336), (16, 10), ((433, 150, 440, 186), (439, 124, 568, 282)), foot=250)


def king_pillars():
    """The two pillars that stand clear of the kings."""
    west = _twice((240, 0, 320, 204), (336, 424), (0, 16), ((244, 0, 316, 100), (252, 100, 316, 204)))
    west.paste(_twice((380, 48, 452, 250), (200, 436), (20, 10), ((380, 48, 450, 100), (380, 100, 437, 250)), foot=226).crop((20, 0, 170, 410)), (180, 14))
    return west


def king_lintel():
    """The fallen lintel alone: it lies across the layer's seam, on two pillars that are the other two turned over."""
    im = Image.new("RGBA", (480, 112), KEY)
    im.paste(_twice((600, 14, 640, 60), (80, 92), (0, 0), ((606, 14, 640, 52),)), (10, 20))
    im.paste(_twice((0, 6, 214, 46), (390, 80), (0, 0), ((0, 6, 90, 38), (90, 6, 214, 41))), (90, 4))
    return im


CITY_SKYLINE = ((0, 247), (60, 247), (60, 228), (115, 228), (115, 259), (228, 259), (228, 238), (260, 238), (260, 205), (331, 205), (331, 224), (366, 224),
                (366, 247), (390, 247), (390, 259), (411, 259), (411, 251), (452, 251), (452, 259), (475, 259), (475, 279), (533, 279), (541, 268), (551, 249), (557, 261), (557, 251), (599, 251),
                (599, 237), (639, 237), (639, 247), (640, 247))
CITY_AT = {"kings_city": 45, "kings_city_b": 365}    # the old picture's column each half starts at: each runs 24 on under the other
CITY_TOP = 200                                       # and the row both do


def _city(name):
    """Half the way round the drowned city, with what fell before it, and no king or pillar over its roofs."""
    import numpy as np
    from tilegen import seam_cut
    old = Image.fromarray(seam_cut(np.array(Image.open(SCENERY / "dwarf_kings" / "base.png").convert("RGBA")), 640)).convert("RGBA")
    sky = Image.new("L", old.size, 0)
    ImageDraw.Draw(sky).polygon([*CITY_SKYLINE, (640, 384), (0, 384)], fill=255)
    city = Image.new("RGBA", old.size, KEY)
    city.paste(old, (0, 0), sky)
    im = Image.new("RGBA", (688, 384), KEY)
    for off in (0, 640):
        im.paste(city.crop((0, CITY_TOP, 640, 384)).resize((1280, 368), Image.NEAREST), ((off - CITY_AT[name]) * 2, 8))
    im.paste(im.crop((0, 375, 688, 376)).resize((688, 8)), (0, 376))
    return im


def kings_city():
    return _city("kings_city")


def kings_city_b():
    return _city("kings_city_b")


def near_pillars():
    """The two broken pillars near at hand and their stillglass, side by side, as they stood at half the grain."""
    old = Image.open(SCENERY / "glass_pillars" / "laid.png").convert("RGBA")
    im = Image.new("RGBA", (576, 448), GREEN)
    for box, at in (((56, 194, 208, 412), (6, 6)), ((482, 266, 614, 412), (308, 150))):
        part = old.crop(box).resize(((box[2] - box[0]) * 2, (box[3] - box[1]) * 2), Image.NEAREST)
        im.paste(part, at, part)
    return im


def _cottage(d, x, foot, wide, tall, pitch, panes):
    """A small house of the root quarter: (`panes` are its lit windows, from its left foot)."""
    d.rectangle((x, foot - tall, x + wide, foot), fill=(122, 106, 90, 255))
    d.polygon([(x - 7, foot - tall + 3), (x + wide // 2, foot - tall - pitch), (x + wide + 7, foot - tall + 3)], fill=(150, 74, 48, 255))
    for px, py in panes:
        d.rectangle((x + px, foot - py, x + px + 8, foot - py + 12), fill=(244, 196, 84, 255))


ROOT, ROOT_LIT = (98, 74, 60, 255), (124, 96, 74, 255)


def root_arch():
    """Hearthroot's far side: one root of the Ylden arches over the roofs, with a street on its back (12.275)."""
    im = Image.new("RGBA", (512, 512), KEY)
    d = ImageDraw.Draw(im)
    d.polygon([(0, 0), (128, 0), (150, 76), (206, 126), (290, 150), (372, 176), (430, 236), (462, 330), (488, 430), (511, 511),
               (366, 511), (376, 420), (352, 330), (306, 272), (236, 244), (150, 232), (84, 190), (30, 120), (0, 60)], fill=ROOT)
    d.line([(150, 226), (116, 300), (128, 380), (96, 511)], fill=ROOT, width=30, joint="curve")
    d.line([(20, 90), (110, 170), (240, 200), (346, 236), (410, 330), (430, 500)], fill=ROOT_LIT, width=12, joint="curve")
    _cottage(d, 168, 124, 46, 40, 34, ((8, 28), (28, 28)))
    _cottage(d, 232, 144, 58, 56, 40, ((8, 44), (34, 44), (22, 22)))
    _cottage(d, 306, 162, 44, 38, 32, ((16, 28),))
    _cottage(d, 366, 196, 40, 48, 36, ((8, 36), (22, 18)))
    for x, y in ((250, 214), (300, 222), (196, 200), (394, 300), (410, 360), (404, 420)):
        d.rounded_rectangle((x, y, x + 11, y + 17), 5, fill=(244, 196, 84, 255))
    for x, n in ((180, 60), (214, 96), (262, 66), (300, 110), (330, 60)):
        d.line([(x, 246), (x + 3, 246 + n)], fill=ROOT, width=5)
        if n > 90:
            d.rectangle((x - 3, 246 + n, x + 9, 262 + n), fill=(244, 196, 84, 255))
    return im


def root_tower():
    """And another comes down like a tower, its rooms cut in it, tier over tier."""
    im = Image.new("RGBA", (464, 576), KEY)
    d = ImageDraw.Draw(im)
    d.polygon([(110, 0), (372, 0), (336, 90), (318, 200), (326, 320), (356, 430), (440, 575), (24, 575), (116, 440), (150, 330), (158, 200), (142, 90)], fill=ROOT)
    d.line([(320, 150), (382, 100), (463, 84)], fill=ROOT, width=30, joint="curve")
    d.line([(156, 260), (96, 236), (52, 272), (40, 330)], fill=ROOT, width=20, joint="curve")
    d.line([(190, 0), (206, 180), (196, 340), (150, 575)], fill=ROOT_LIT, width=16, joint="curve")
    for y, x0, x1 in ((176, 136, 344), (306, 128, 350), (430, 100, 380)):
        d.rectangle((x0, y, x1, y + 8), fill=(140, 100, 66, 255))
    _cottage(d, 330, 176, 50, 50, 38, ((10, 38), (30, 38)))
    _cottage(d, 96, 306, 52, 46, 36, ((10, 34), (30, 34)))
    _cottage(d, 344, 430, 58, 58, 42, ((8, 44), (36, 44), (22, 22)))
    for x, y in ((190, 128), (230, 120), (270, 132), (196, 252), (240, 246), (286, 256), (178, 380), (226, 372), (276, 382), (306, 378)):
        d.rounded_rectangle((x, y, x + 13, y + 22), 6, fill=(244, 196, 84, 255))
    return im


def hearth_doors():
    """The two great doors on the Fountain Plaza, the Reeve's Hall's and the temple's, 64 by 80 world px each."""
    im = Image.new("RGBA", (320, 192), KEY)
    d = ImageDraw.Draw(im)
    for i, (x, leaf) in enumerate(((16, (110, 62, 40, 255)), (176, (62, 78, 92, 255)))):
        d.polygon([(x, 191), (x, 74), (x + 20, 42), (x + 64, 24), (x + 108, 42), (x + 128, 74), (x + 128, 191)], fill=(140, 124, 104, 255))
        d.rounded_rectangle((x + 32, 72, x + 96, 240), 32, fill=leaf)
        d.line([(x + 64, 74), (x + 64, 191)], fill=(50, 34, 30, 255), width=2)
        d.rectangle((x + 24, 186, x + 104, 191), fill=(170, 154, 130, 255))
        if i == 0:
            d.polygon([(x + 52, 62), (x + 64, 34), (x + 76, 62)], fill=(214, 164, 70, 255))
        else:
            d.ellipse((x + 50, 36, x + 78, 64), outline=(196, 206, 204, 255), width=4)
        for lx in (x + 11, x + 107):
            d.rectangle((lx, 104, lx + 9, 122), fill=(244, 196, 84, 255))
    return im


def amber():
    """A pool of the Heartwood's sap, set hard: its worn top edge, honey under it and dark at the foot."""
    im = Image.new("RGBA", (512, 128), KEY)
    d = ImageDraw.Draw(im)
    for y, c in ((0, (222, 164, 66)), (10, (186, 116, 34)), (40, (142, 78, 24)), (80, (92, 46, 20))):
        d.rectangle((0, y, 511, 127), fill=c + (255,))
    for x, y in ((60, 60), (190, 34), (330, 70), (450, 44)):
        d.ellipse((x, y, x + 30, y + 14), fill=(70, 40, 20, 255))
    return im


FLESH, FLESH_LIT, GLASS = (74, 44, 78, 255), (112, 72, 116, 255), (110, 214, 240, 255)
BED_DARK = (48, 28, 54, 255)
STALK_WIDE, STALK_TALL = 384, 688      # one picture of the Veins' stalk; its trunk leaves by the middle 200 px
# The stalk's six wounds, two to a picture: (middle, top, foot, half width).
WOUNDS = {"stalk_root": ((206, 60, 236, 24), (168, 300, 470, 26)),
          "stalk_middle": ((172, 70, 270, 26), (216, 400, 610, 26)),
          "stalk_crown": ((214, 470, 640, 24), (170, 280, 440, 22))}


def _strand(d, points, wide, col):
    """A limb along `points`, `wide` px across at its start and at its end."""
    n = 60
    for i in range(n * (len(points) - 1) + 1):
        k, t = min(i // n, len(points) - 2), (i - min(i // n, len(points) - 2) * n) / n
        a, b, c, e = (points[max(0, min(len(points) - 1, k + j))] for j in (-1, 0, 1, 2))
        x, y = (0.5 * (2 * b[m] + (c[m] - a[m]) * t + (2 * a[m] - 5 * b[m] + 4 * c[m] - e[m]) * t * t + (3 * b[m] - a[m] - 3 * c[m] + e[m]) * t ** 3) for m in (0, 1))
        half = (wide[0] + (wide[1] - wide[0]) * i / (n * (len(points) - 1))) / 2
        d.ellipse((x - half, y - half, x + half, y + half), fill=col)


def _wounds(d, name):
    for cx, top, foot, half in WOUNDS[name]:
        d.polygon([(cx, top), (cx + half, top + (foot - top) * 0.4), (cx + half * 0.7, top + (foot - top) * 0.75), (cx - 4, foot),
                   (cx - half, top + (foot - top) * 0.6), (cx - half * 0.7, top + (foot - top) * 0.25)], fill=GLASS)


def stalk_root():
    """The foot of the Veins' stalk (12.276): the trunk leaves by the top edge and spreads in roots on the floor."""
    im = Image.new("RGBA", (STALK_WIDE, STALK_TALL), GREEN)
    d = ImageDraw.Draw(im)
    for points, wide in ((((150, 420), (120, 560), (60, 640), (4, 684)), (90, 30)), (((236, 420), (270, 560), (326, 640), (380, 684)), (90, 30)),
                         (((170, 480), (150, 600), (110, 684)), (80, 46)), (((214, 480), (240, 600), (276, 684)), (80, 46))):
        _strand(d, points, wide, FLESH)
    d.polygon([(92, 0), (292, 0), (284, 300), (300, 520), (320, 687), (76, 687), (88, 520), (100, 300)], fill=FLESH)
    _wounds(d, "stalk_root")
    return im


def stalk_middle():
    """Its middle: the trunk from edge to edge."""
    im = Image.new("RGBA", (STALK_WIDE, STALK_TALL), GREEN)
    d = ImageDraw.Draw(im)
    d.polygon([(92, 0), (292, 0), (280, 180), (290, 360), (282, 540), (292, 687), (92, 687), (104, 520), (92, 340), (102, 170)], fill=FLESH)
    _wounds(d, "stalk_middle")
    return im


def stalk_crown():
    """Its head: two great limbs part round the place the core hangs, and grow into the vault."""
    im = Image.new("RGBA", (STALK_WIDE, STALK_TALL), GREEN)
    d = ImageDraw.Draw(im)
    for points, wide in ((((168, 330), (110, 220), (64, 120), (20, 0)), (120, 84)), (((216, 330), (274, 220), (320, 120), (364, 0)), (120, 84)),
                         (((96, 190), (40, 150), (4, 130)), (44, 20)), (((288, 190), (344, 150), (380, 130)), (44, 20))):
        _strand(d, points, wide, FLESH)
    d.polygon([(110, 270), (274, 270), (284, 460), (292, 687), (92, 687), (100, 460)], fill=FLESH)
    _wounds(d, "stalk_crown")
    return im


def stalk_collars():
    """Two rings of sinew that hide where the stalk's pictures meet."""
    im = Image.new("RGBA", (688, 384), GREEN)
    d = ImageDraw.Draw(im)
    for x, y in ((40, 120), (388, 130)):
        d.polygon([(x, y + 40), (x + 30, y + 8), (x + 130, y + 26), (x + 230, y), (x + 262, y + 34), (x + 252, y + 92), (x + 130, y + 122), (x + 14, y + 100)], fill=FLESH_LIT)
    return im


def bloom_stamens():
    """The Evercrown's ridge layer: three giant stamens, their long heads balanced across their tips."""
    im = Image.new("RGBA", (STALK_WIDE, STALK_TALL), GREEN)
    d = ImageDraw.Draw(im)
    for points, wide, head in ((((60, 687), (90, 460), (60, 260), (92, 150)), (46, 9), ((22, 176), (58, 150), (106, 140), (160, 152))),
                               (((190, 687), (180, 420), (226, 200), (204, 66)), (58, 10), ((130, 40), (176, 56), (232, 62), (290, 96))),
                               (((320, 687), (296, 500), (336, 370), (306, 262)), (42, 8), ((246, 292), (284, 262), (328, 250), (372, 262)))):
        _strand(d, points, wide, FLESH)
        _strand(d, head, (22, 22), FLESH_LIT)
    return im


def bloom_seedhead():
    """The ridge's great seed head, a poppy's, on its stem, with small lit pores under its crown."""
    im = Image.new("RGBA", (464, 576), GREEN)
    d = ImageDraw.Draw(im)
    _strand(d, ((226, 330), (250, 450), (214, 575)), (66, 96), FLESH)
    d.ellipse((92, 84, 368, 360), fill=FLESH)
    d.polygon([(70, 84), (120, 56), (170, 70), (230, 40), (290, 70), (342, 54), (392, 86), (340, 112), (230, 122), (120, 112)], fill=FLESH_LIT)
    for x, y in ((130, 146), (180, 154), (232, 158), (284, 154), (332, 146)):
        d.ellipse((x - 11, y - 9, x + 11, y + 11), fill=GLASS)
    return im


def bloom_arch():
    """The ridge's arch of vessels, with torn skin hung in it."""
    im = Image.new("RGBA", (STALK_WIDE, STALK_TALL), GREEN)
    d = ImageDraw.Draw(im)
    for points, wide in ((((0, 46), (90, 74), (190, 120), (290, 80), (383, 30)), (84, 88)), (((44, 70), (36, 260), (74, 470), (44, 687)), (62, 90)),
                         (((338, 70), (352, 280), (316, 480), (344, 687)), (64, 92)), (((190, 120), (178, 220), (200, 320)), (30, 7)), (((250, 110), (264, 190), (246, 250)), (24, 7))):
        _strand(d, points, wide, FLESH)
    d.polygon([(66, 104), (170, 140), (140, 200), (116, 186), (92, 300), (68, 250)], fill=FLESH_LIT)
    return im


def _petals(rows):
    """A drift of fallen petals 688 px wide: (tip, top, half width, lean, color) each. Both ends of every drift are alike."""
    im = Image.new("RGBA", (688, 384), GREEN)
    d = ImageDraw.Draw(im)
    for x, top, half, lean, col in rows + ((0, 236, 170, 20, BED_DARK), (688, 236, 170, 20, BED_DARK)):
        d.polygon([(x - half, 384), (x - half * 0.8, top + 90), (x + lean - 20, top + 14), (x + lean, top), (x + lean * 0.5 + 40, top + 40), (x + half * 0.9, top + 120), (x + half, 384)], fill=col)
    d.rectangle((0, 336, 687, 383), fill=BED_DARK)
    return im


def bloom_bed():
    """What stands under them: a drift of great fallen petals, far to near."""
    return _petals(((0, 96, 130, 40, FLESH_LIT), (688, 96, 130, 40, FLESH_LIT), (210, 60, 150, -60, FLESH_LIT), (450, 84, 160, 70, FLESH_LIT),
                    (110, 160, 150, -50, FLESH), (350, 140, 170, 60, FLESH), (590, 170, 140, -40, FLESH), (240, 240, 190, 50, BED_DARK), (500, 230, 180, -60, BED_DARK)))


def bloom_bed_b():
    """A second stretch of it, to follow the first."""
    return _petals(((0, 96, 130, 40, FLESH_LIT), (688, 96, 130, 40, FLESH_LIT), (180, 110, 130, 50, FLESH_LIT), (330, 40, 140, 30, FLESH_LIT), (510, 100, 130, -50, FLESH_LIT),
                    (120, 190, 160, 60, FLESH), (420, 160, 200, -80, FLESH), (610, 150, 120, 40, FLESH), (300, 250, 200, -40, BED_DARK), (540, 240, 160, 50, BED_DARK)))


# The Evercrown's shelves (12.281), four shapes in two lengths: (left, top, width) of each, art px.
SHELF_WIDE, SHELF_TALL = 512, 496
SHELVES = {"petal": ((8, 16, 320), (344, 16, 160)), "vessels": ((8, 136, 320), (344, 136, 160)),
           "calyx": ((8, 256, 320), (344, 256, 160)), "pod": ((8, 376, 320), (344, 376, 160))}


def bloom_shelves():
    """Four kinds of ledge grown from the flower, each long and short, their tops dead level."""
    im = Image.new("RGBA", (SHELF_WIDE, SHELF_TALL), GREEN)
    d = ImageDraw.Draw(im)
    top, body, deep, glow = (206, 190, 220, 255), (120, 98, 150, 255), (66, 48, 88, 255), (120, 210, 226, 255)
    for name, spots in SHELVES.items():
        for x, y, w in spots:
            if name == "petal":         # deepest a third in, one long thin tip
                under = [(0, 6), (w * 0.08, 34), (w * 0.3, 46), (w * 0.6, 30), (w * 0.86, 14), (w, 5)]
            elif name == "vessels":     # a bundle of stems of uneven ends
                under = [(0, 14), (w * 0.05, 26), (w * 0.4, 22), (w * 0.62, 34), (w * 0.94, 26), (w, 10)]
            elif name == "calyx":       # a deep cup in the middle, with three hanging tips
                under = [(0, 5), (w * 0.2, 16), (w * 0.32, 60), (w * 0.4, 34), (w * 0.5, 78), (w * 0.6, 34), (w * 0.7, 56), (w * 0.82, 16), (w, 5)]
            else:                       # a long pod split along its side, seeds in the split
                under = [(0, 8), (w * 0.1, 28), (w * 0.35, 40), (w * 0.7, 40), (w * 0.92, 26), (w, 8)]
            d.polygon([(x, y), *[(x + a, y + b) for a, b in under], (x + w - 1, y)], fill=body)
            d.line([(x + a, y + b) for a, b in under], fill=deep, width=5)
            d.rectangle((x, y, x + w - 1, y + 6), fill=top)
            if name == "pod":
                for i in range(int(w // 32) - 1):
                    cx = x + 32 + i * 32
                    d.ellipse((cx - 7, y + 14, cx + 7, y + 28), fill=glow)
    return im


def bloom_stands():
    """What an Evercrown shelf stands on, four supports side by side under one deck, and a fifth ledge, of bud
    scales, long and short. On a canvas this size PixelLab keeps the blockout's scale; alone they came back at half."""
    im = Image.new("RGBA", (512, 448), GREEN)
    d = ImageDraw.Draw(im)
    top, body, deep = (206, 190, 220, 255), (120, 98, 150, 255), (66, 48, 88, 255)
    d.rectangle((0, 0, 511, 9), fill=top)
    d.polygon([(12, 10), (140, 10), (106, 60), (98, 140), (134, 219), (18, 219), (54, 140), (46, 60)], fill=body)
    d.line([(196, 10), (216, 74), (196, 140), (212, 219)], fill=body, width=30, joint="curve")
    d.polygon([(262, 10), (284, 10), (316, 100), (346, 10), (368, 10), (334, 122), (344, 219), (290, 219), (300, 122)], fill=body)
    for x in (404, 428, 456, 480):
        d.line([(x, 10), (x + (442 - x) * 0.5, 118), (x + (x - 442) * 0.35, 219)], fill=deep if x in (428, 480) else body, width=16, joint="curve")
    for x, w, n in ((8, 320, 6), (344, 160, 3)):
        y, step = 300, w / n
        for i in range(n - 1, -1, -1):
            a = x + i * step
            low = 30 + 30 * math.sin(math.pi * (i + 0.5) / n)
            d.polygon([(a, y), (a + step * 0.2, y + low * 0.7), (a + step * 0.75, y + low), (min(a + step * 1.4, x + w - 1), y + low * 0.6), (min(a + step * 1.5, x + w - 1), y)], fill=body, outline=deep)
        d.rectangle((x, y, x + w - 1, y + 6), fill=top)
    return im


def bloom_sockets():
    """What holds a spring's stolen light in the Heart: three buds hung from the vault, withered shut over the same
    three open, side by side (bible 12.282). Their mouths are dark: the game paints the light in them."""
    im = Image.new("RGBA", (512, 448), GREEN)
    d = ImageDraw.Draw(im)
    body, deep, dark = (120, 98, 150, 255), (66, 48, 88, 255), (18, 12, 28, 255)
    for i, (half, tall, lean) in enumerate(((34, 150, -6), (40, 168, 5), (31, 158, 8))):
        x = 85 + i * 171
        # Shut: a stem, a knuckle of sepals, and a long bud drawn to a point.
        d.line([(x, 0), (x + lean, 34), (x, 62)], fill=deep, width=16, joint="curve")
        d.polygon([(x - 14, 50), (x - half * 0.6, 96), (x - 12, tall), (x + lean, tall + 26), (x + 12, tall), (x + half * 0.6, 96), (x + 14, 50)], fill=body)
        d.polygon([(x - 16, 46), (x - half * 0.5, 84), (x, 70), (x + half * 0.5, 84), (x + 16, 46)], fill=deep)
        # Open: the same stem, and its petals flung wide round a hollow.
        y = 224
        d.line([(x, y), (x + lean, y + 34), (x, y + 62)], fill=deep, width=16, joint="curve")
        d.polygon([(x - 14, y + 50), (x - half * 0.7, y + 84), (x - half - 18, y + 150), (x - half, y + 128), (x - half * 0.35, y + 156), (x, y + 134),
            (x + half * 0.35, y + 156), (x + half, y + 128), (x + half + 18, y + 150), (x + half * 0.7, y + 84), (x + 14, y + 50)], fill=body)
        d.ellipse((x - half * 0.62, y + 100, x + half * 0.62, y + 134), fill=dark)
        d.polygon([(x - 16, y + 46), (x - half * 0.5, y + 84), (x, y + 70), (x + half * 0.5, y + 84), (x + 16, y + 46)], fill=deep)
    return im


def bloom_hanging():
    """The Evercrown's mid layer: three vessels that hang from over the view."""
    im = Image.new("RGBA", (STALK_WIDE, STALK_TALL), GREEN)
    d = ImageDraw.Draw(im)
    for points, wide in ((((90, 0), (120, 200), (70, 400), (112, 600)), (64, 8)), (((220, 0), (200, 150), (244, 280), (222, 380)), (44, 7)), (((320, 0), (344, 220), (300, 420), (330, 520)), (54, 8))):
        _strand(d, points, wide, FLESH)
    return im


def bloom_rising():
    """And one great one that rises, with a curled head."""
    im = Image.new("RGBA", (STALK_WIDE, STALK_TALL), GREEN)
    d = ImageDraw.Draw(im)
    _strand(d, ((130, 687), (170, 500), (110, 320), (180, 150), (280, 90), (320, 170), (262, 210)), (120, 12), FLESH)
    _strand(d, ((270, 687), (300, 560), (262, 440), (310, 360)), (60, 8), FLESH)
    return im


def heart_stem():
    """One of the two stems the Heart's vault stands on (12.308): out of the floor on spread roots, leaning,
    and up into the vault in three limbs."""
    im = Image.new("RGBA", (464, 576), GREEN)
    d = ImageDraw.Draw(im)
    for points, wide in ((((214, 330), (176, 180), (92, 74), (6, 20)), (70, 46)), (((240, 320), (268, 170), (352, 76), (456, 30)), (74, 44)), (((228, 300), (236, 150), (206, 0)), (66, 52)),
                         (((214, 420), (176, 500), (104, 548), (24, 570)), (58, 16)), (((262, 420), (302, 506), (362, 548), (440, 570)), (60, 16)), (((238, 430), (222, 510), (196, 575)), (70, 40)), (((246, 430), (262, 510), (292, 575)), (70, 40))):
        _strand(d, points, wide, FLESH)
    _strand(d, ((226, 250), (246, 350), (232, 450)), (104, 118), FLESH)
    return im


def heart_stem_b():
    """The other: two trunks that part low down and cross once on their way up."""
    im = Image.new("RGBA", (464, 576), GREEN)
    d = ImageDraw.Draw(im)
    for points, wide in ((((250, 470), (176, 330), (262, 190), (330, 90), (452, 24)), (84, 46)), (((214, 470), (284, 330), (196, 190), (116, 90), (8, 34)), (80, 44)), (((236, 190), (250, 90), (262, 0)), (40, 50)),
                         (((196, 470), (150, 530), (70, 556), (12, 572)), (62, 14)), (((262, 470), (322, 528), (392, 556), (452, 572)), (62, 14))):
        _strand(d, points, wide, FLESH)
    d.polygon([(170, 450), (298, 450), (326, 575), (146, 575)], fill=FLESH)
    return im


def heart_vault():
    """Two lengths of the roots that run along the Heart's vault, one over the other, each from edge to edge."""
    im = Image.new("RGBA", (688, 384), GREEN)
    d = ImageDraw.Draw(im)
    for y, ends, seed in ((60, 62, 0), (252, 254, 3)):
        for k, (off, wide, sway) in enumerate(((-26, 46, 10), (4, 52, 16), (30, 40, 12))):
            _strand(d, tuple((x, y + off + (sway * math.sin(x / 74.0 + k * 2.1 + seed) if 0 < x < 688 else 0)) for x in range(-86, 775, 86)), (wide, wide), FLESH)
        for i, x in enumerate((70, 168, 262, 384, 470, 590)):
            long = (34, 62, 26, 50, 72, 30)[(i + seed) % 6]
            _strand(d, ((x, y + 34), (x + 8, y + 40 + long * 0.5), (x + (-6, 10)[i % 2], y + 44 + long)), (16, 4), FLESH)
    return im


BLOOM_USE = ("blockout at final size on a flat green key: keep the exact outline, size and place of every shape{what}, and paint the finished picture over it")
STALK_LOOK = ("It is braided of three thick twisting strands of dark wine-purple plant flesh, like old muscle and vine together, with fine fibres along every strand, deep near-black creases between them and thin pale violet light along each strand's left edge. "
    "Exactly two long torn vertical wounds are open in it, where the blockout is cyan; inside each wound burns bright icy cyan crystal, with thin cracks of the same cyan running a little way into the flesh round it. No eyes, no face, no red, no flowers, no leaves.")
HEART_LOOK = ("It is made of thick twisting strands of dark wine-purple plant flesh, like old muscle and vine together, with fine fibres along every strand, deep near-black creases between them and pale violet light along the strands' upper left edges, so each strand is round and clearly parted from the next. "
    "Large clear forms, never a tangle. No eyes, no face, no wounds, no crystal, no red, no flowers, no leaves.")
BLOOM_NEAR = ("Fine fibres run along the strands, never rings across them: not a worm, not a tentacle. Finest one-pixel detail, never blocky. Very dark wine purple, near-black creases, thin violet light on the left edge. "
    "Every tip is as solid and as dark as the rest. No eyes, no red, no crystal, no leaves.")
BLOOM_FAR = ("Dusky wine purple and dull violet, dark, soft and quiet, few small marks, with fine fibres and thin veins, lit dimly from the upper left. No eyes, no face, no red, no leaves, no ground.")


MARSH_WORDS = ("One stretch of a drowned wood in a vast marsh, part of a wide side-scroller parallax layer, painted exactly over the blockout. "
    "Three clearly separate planes, each one soft flat step of value apart: the farthest is pale grey, the middle is mid slate grey, the nearest is very dark slate. "
    "The farthest plane is tall bare dead trees with a few crooked broken limbs. {middle} "
    "The nearest plane is a low dark bank of mud with beds of tall reeds and cattails and a few rotten stumps. "
    "Large calm shapes, few small marks. No clouds, no fog bank, no open water, no lights, no boats. "
    "The ground runs on past the left and the right edge at the same height and fills everything down to the bottom edge. "
    "Everything above the ground, between and behind the trees, is one perfectly flat pure magenta (#ff00ff) background, right down to the pale ground line." + STYLE)
MARSH_USE = ("blockout at final size on a flat magenta key: keep the thin far trees (palest), {what} (middle) and the reed bank (darkest) "
             "exactly where they are, with their three value steps, and paint the finished marsh over it{join}")
MARSH_JOIN = ". The strip down its {side} edge is already finished: keep it as it is and carry its ground on from it"

NEAR_TREE = ("One huge ancient dead bog tree, {what}, a side-scroller parallax layer, painted exactly over the blockout. "
    "Thick twisted grey-brown bark with deep grooves, and wide gnarled roots spread at the foot and run on down past the bottom edge. Long ragged beards of grey-green moss hang from the limbs. "
    "Dim and low in contrast, softly lit along the upper left edges. No leaves, no lights, no water, no ground." + KEYED + STYLE)
NEAR_USE = ("the same tree painted too small and enlarged, on a flat magenta key: keep its exact outline, size, place, colours and hanging moss, "
            "and paint it again with fine one-pixel detail instead of the coarse blocks")

ROOT_WORDS = ("The far side of an old town built on the roots of a world tree, one large piece of a side-scroller parallax layer, painted exactly over the blockout. {what} "
    "The windows glow warm amber. Deep grooved brown bark with moss on its upper edges, lit softly from the upper left, dark along its undersides. "
    "Large calm shapes with fine one-pixel detail, never blocky. No leaves, no sky, no ground, no people." + KEYED + STYLE)
ROOT_USE = ("blockout at final size on a flat magenta key: keep the exact outline of the root (brown), the houses with their red roofs, "
            "and every lit window (yellow) where it is, and paint the finished picture over it")

KING_LOOK = ("Far off in cold mist, part of a side-scroller parallax layer, painted exactly over the blockout. Worn smooth by old water, with fine hairline cracks, chipped edges, faint stains and small pits in the stone. Cold pale blue-grey stone. "
             "Depth by value: one broad lit side, one broad shadow side, soft and calm between, no black lines inside the shape. Finest one-pixel detail, never blocky. It runs on down past its foot. No plants, no crystals, no lights." + KEYED + STYLE)
KING_USE = ("the same {what} painted too small and enlarged, on a flat magenta key: keep the exact outline, size, place and light of every shape, and paint it again with much finer one-pixel detail, with no 2-pixel blocks left")
CITY_WORDS = ("Half of a drowned dwarven city far off inside a mountain, a wide side-scroller parallax layer, painted exactly over the blockout. Heavy square stepped stone houses with flat roofs and small dark tapered doorways and windows, in mid slate blue; "
              "before them a low line of tumbled stone blocks, very dark blue; {what}. Fine masonry joints, chipped corners, hairline cracks and faint water stains on calm flat walls. Finest one-pixel detail, never blocky. "
              "Everything runs on past the left, right and bottom edges. No round arches, no water, no plants, no crystals, no lights, nobody." + KEYED + STYLE)
CITY_USE = ("the same city painted too small and enlarged, on a flat magenta key: keep the exact outline, size, place and value of every house, stair and block, and paint it again with much finer one-pixel detail, with no 2-pixel blocks left")
SPECS = {
    "marsh_chapel": (marsh_chapel, MARSH_WORDS.format(middle="In the middle plane stands a small old stone chapel, sunk to its eaves and leaning, with one tall pointed slate steeple and one narrow open window, beside it "
        "one long sagging shingle roof half under the mud, and at the right one massive old dead bog oak with a thick twisted trunk, heavy crooked limbs, long beards of hanging moss and wide roots."),
        MARSH_USE.format(what="the chapel with its steeple, the sunken roof and the oak", join="")),
    "marsh_fallen": (marsh_fallen, MARSH_WORDS.format(middle="In the middle plane one gigantic old dead oak has fallen and lies on its side across the mire, half sunk: at its left end its great round plate of torn roots and earth "
        "stands up on end, its thick mossy trunk runs away to the right and sinks into the mud, and two broken limbs stick up out of it with beards of hanging moss. No other oak and no building."),
        MARSH_USE.format(what="the fallen oak with its upright plate of roots", join=MARSH_JOIN.format(side="left"))),
    "marsh_graves": (marsh_graves, MARSH_WORDS.format(middle="In the middle plane at the left stands one massive dead bog oak whose trunk is twisted like a rope into an S, with crooked limbs, long beards of hanging moss and wide roots, "
        "and to the right of it four old plain weathered gravestones lean at different angles, half sunk in the mud. No building."),
        MARSH_USE.format(what="the twisted oak and the four leaning gravestones", join=MARSH_JOIN.format(side="right"))),
    "marsh_trees": (marsh_trees,
        "Two huge ancient dead bog trees, standing far apart, a side-scroller parallax layer, painted exactly over the blockout. "
        "The left tree is broken off with a jagged splintered top and has one deep dark hollow in its trunk. The right tree is tall and leans to the right, bare, with two crooked limbs. "
        "Both have thick twisted grey-brown bark with deep grooves, and wide roots spread at the foot. Long ragged beards of grey-green moss hang from the limbs. "
        "Dim and low in contrast, softly lit along the upper left edges. The roots run on down past the bottom edge. "
        "No leaves, no lights, no water, no ground, nothing between the trees: only flat background there." + KEYED + STYLE,
        "blockout at final size on a flat magenta key: keep the exact outline and place of the two trees (dark), the hollow (darkest) and the hanging moss (green), and paint the finished trees over it"),
    "bridge_bearer": (bearer,
        "One colossal ancient weathered stone statue, a robed elven bearer standing upright and facing the viewer, painted exactly over the blockout. "
        "Its two arms are raised high, one on each side, with bent elbows and open palms turned up. "
        "On each palm rests one broken lump of a fallen stone bridge: a jagged stub of a carved arch with cracked blocks and a torn, uneven top. Between the two lumps there is a wide empty gap of background. "
        "The statue's head is bowed under a tall pointed leaf-shaped stone hood, and its calm face is worn smooth. "
        "Long heavy sleeves hang from its forearms, and its robe falls in a few deep straight folds to a cracked stepped plinth. "
        "Long cracks run down the robe, one shoulder is chipped away, and a few thin dead roots and dark moss cling to the plinth. "
        "Everything is one cold blue-grey stone. Large calm shapes, clear light on the upper left planes and deep shade on the right. "
        "Nothing glows. Nothing floats in the air beside it." + KEYED + STYLE.replace("No people, no text.", "No living people, no text."),
        "blockout at final size on a flat magenta key: keep the exact outline and size of the statue, its two raised arms, the two broken lumps of bridge on its palms (palest), the hood and sleeves and plinth (darkest), and paint the finished statue over it"),
    "storm_spires": (storm_spires,
        "The ruined lightning temple-city of ancient elves on storm-torn mountain crags, a wide side-scroller parallax layer, painted exactly over the blockout. "
        "Three clearly separate planes, each one soft flat step of value apart: the farthest is pale dusty mauve, the middle is mid violet-plum, the nearest is very dark plum. "
        "The farthest plane is clusters of tall slender elven spires with leaf-shaped pointed roofs and tall thin windows, joined by one long high bridge on round arches, standing on steep crags. "
        "The middle plane is nearer broken towers with shattered crowns, tall pointed window openings and thin buttresses, and one enormous carved stone arch whose middle has fallen away. "
        "The nearest plane is a low line of jagged bare rock crags. "
        "Graceful, ancient, wind-worn stone. Large calm shapes, few small marks, soft pale storm haze lying between the planes. No lightning, no rain, no lit windows. "
        "The planes run on past the left and the right edge and fill everything down to the bottom edge. "
        "Everything above the spires is one perfectly flat pure magenta (#ff00ff) background, with no sky and no clouds on it." + STYLE,
        "blockout at final size on a flat magenta key: keep the far spires and their bridge (palest), the broken towers and the great broken arch (middle) and the crags (darkest) where they are and their three value steps, and paint the finished ruins over it"),
    "storm_isles": (storm_isles,
        "Three separate torn islands of rock floating in the air, a side-scroller parallax layer, painted exactly over the blockout. "
        "Each is a rugged broken mass of dark violet-grey rock with a jagged uneven crest and long ragged hanging points of rock underneath, a few thin dead roots trailing from it, cut in large flat facets. "
        "On the crest of the left island stands a ruined elven tower with one tall pointed window opening and a shattered top, and a stump of wall beside it. "
        "On the crest of the lower right island stands one leaning broken stone needle. The small upper island is bare rock. "
        "No grass, no level ground, no flat ledges. Dim and low in contrast, softly lit along the upper left edges, their undersides sinking into shadow. "
        "Nothing between the islands: only flat background there." + KEYED + STYLE,
        "blockout at final size on a flat magenta key: keep the exact outline and place of the three islands (dark violet) and the ruins on two of them (paler), and paint the finished islands over it"),
    "drowned_halls": (halls,
        "The vast drowned halls of an ancient dwarven spring temple inside a cavern, a wide side-scroller parallax layer, painted exactly over the blockout. "
        "Three clearly separate planes, each one soft flat step of value apart: the farthest is pale misty blue-grey, the middle is mid slate blue, the nearest is very dark blue. "
        "The farthest plane is one colossal ruined temple wall with a broken top and tall round-topped window openings. "
        "The middle plane is a monumental stone aqueduct of great round arches on thick square piers of large worn blocks, carved with a few plain dwarven bands; one arch has fallen and leaves two broken stubs and a wide gap. "
        "The nearest plane is a low line of tumbled walls, a fallen column drum and thick old tree roots creeping over them. "
        "Thin moss hangs from the ledges. Large calm shapes, few small marks, soft pale mist lying between the planes. No water anywhere. "
        "The planes run on past the left and the right edge and fill everything down to the bottom edge. "
        "Everything above the broken wall, and the inside of its tall windows, is one perfectly flat pure magenta (#ff00ff) background." + STYLE,
        "blockout at final size on a flat magenta key: keep the broken wall with its tall windows (palest), the aqueduct with its fallen arch (middle) and the tumbled walls (darkest) where they are and their three value steps, and paint the finished ruins over it"),
    "drowned_piers": (piers,
        "Two colossal broken stone piers of an ancient drowned dwarven temple, a side-scroller parallax layer, painted exactly over the blockout. "
        "The left pier is tall, with a wide carved capital and the broken stub of an arch jutting out to the right from its top. The right pier is snapped off at half its height with a jagged top. "
        "Both are built of very large worn blocks of dark slate-blue stone with chipped uneven edges, one plain carved dwarven band, and dark green moss hanging from the ledges. "
        "One thick gnarled umber tree root winds down the front of each pier, gripping the stone. "
        "Dim and low in contrast, softly lit along the upper left edges. Both piers run on down past the bottom edge. "
        "No water, no ground, nothing between the piers: only flat background there." + KEYED + STYLE,
        "blockout at final size on a flat magenta key: keep the exact outline and place of the two piers (slate blue) and the root down each (brown), and paint the finished piers over it"),
    "dwarf_kings": (kings,
        "The colossal drowned throne city of the dwarf kings inside a mountain, a wide side-scroller parallax layer, painted exactly over the blockout. "
        "Three clearly separate planes, each one soft flat step of value apart: the farthest is pale misty blue-grey, the middle is mid slate blue, the nearest is very dark blue. "
        "In the farthest plane two gigantic ancient statues of dwarf kings stand between massive square pillars. "
        "The left king is whole: a broad squat dwarf in a tall crown, with a long braided stone beard, heavy square shoulders, and both hands resting on the head of a great upright stone hammer. "
        "The right king is broken off across the chest, his hands still on his hammer. Both face the viewer and are worn smooth, cracked and stained by old water. "
        "The pillars are plain and angular, carved with a few broad dwarven knotwork bands, with cracked square capitals and broken lintels. "
        "The middle plane is the city: heavy square stepped stone houses with flat roofs, small dark tapered doorways, and one long broad stair. "
        "The nearest plane is a low line of tumbled blocks, and on it the broken king's huge crowned stone head lying on its side. "
        "No round arches anywhere. Large calm shapes, few small marks, soft pale mist lying between the planes. No water, no plants, no crystals, no lights. "
        "The planes run on past the left and the right edge and fill everything down to the bottom edge. "
        "Everything above and between the statues and pillars is one perfectly flat pure magenta (#ff00ff) background." + STYLE,
        "blockout at final size on a flat magenta key: keep the two statues and the square pillars (palest), the stepped city (middle) and the rubble with the fallen head (darkest) where they are and their three value steps, and paint the finished city over it"),
    "king_whole": (king_whole, "One gigantic ancient stone statue of a dwarf king, alone: a broad squat dwarf in a tall plain pointed crown, with heavy brows, closed eyes, a long braided beard, heavy square shoulders, a long robe in straight folds, and both hands resting one over the other on the head of a great upright stone hammer. " + KING_LOOK, KING_USE.format(what="statue")),
    "king_broken": (king_broken, "One gigantic ancient stone statue of a dwarf king, alone, broken off on a slant across the chest: he has no head, only the torn stump of the breast. His robe hangs in straight folds and both hands rest one over the other on the head of a great upright stone hammer. " + KING_LOOK, KING_USE.format(what="headless statue")),
    "king_pillars": (king_pillars, "Two massive angular stone pillars of a drowned dwarven city, standing far apart, each with a chipped square capital and one carved band of dwarven knotwork. " + KING_LOOK, KING_USE.format(what="two pillars")),
    "king_lintel": (king_lintel, "One huge long fallen stone lintel of a drowned dwarven city, lying level, cracked across in three pieces, its right end broken to a blunt jagged point. It fills the picture from edge to edge. " + KING_LOOK, KING_USE.format(what="stone lintel")),
    "kings_city": (kings_city, CITY_WORDS.format(what="one long broad stair climbs between the houses"), CITY_USE),
    "kings_city_b": (kings_city_b, CITY_WORDS.format(what="among the blocks lies the huge stone head of a dwarf king on its side, crowned, bearded, its eyes closed"), CITY_USE),
    "near_pillars": (near_pillars, "Two tall narrow broken square stone pillars of a drowned dwarven city, each split by one cluster of a few long sharp magenta crystals, a side-scroller parallax layer, painted exactly over the blockout. "
        "Each pillar is built of large worn blocks of dark slate-blue stone with chipped uneven edges and one broad carved dwarven knotwork band, snapped off with a jagged top; its west face is lit and its other face lies in shadow. "
        "Every crystal is a long straight faceted shard that narrows to one sharp point, with dark plum shadowed facets, magenta faces and one thin pale pink lit edge. "
        "Finest one-pixel detail, never blocky. Dim and low in contrast. Both pillars run on down past the bottom edge. No water, no plants, no glow." + GREENED + STYLE, KING_USE.format(what="two pillars and their crystals").replace("magenta key", "green key")),
    "glass_pillars": (pillars,
        "Two tall narrow broken square stone pillars of a drowned dwarven city, standing far apart in a wide empty picture, each split open by one cluster of huge magenta crystal, a side-scroller parallax layer, painted exactly over the blockout. "
        "Each pillar is only a tenth of the picture wide, two blocks across; at least two thirds of the picture is empty background. "
        "Both pillars are built of large worn blocks of dark slate-blue stone with chipped uneven edges and one broad carved dwarven knotwork band, and are snapped off with jagged tops. "
        "Out of a deep crack in the side of each pillar grows one cluster of a few long faceted magenta crystals, broad at the root and pointed at the tip, leaning up and away. "
        "The crystals have dark plum shadowed facets, magenta faces and one thin pale pink lit edge each, and they throw a faint magenta light on the stone right beside them. "
        "Dim and low in contrast, softly lit along the upper left edges. Both pillars run on down past the bottom edge. "
        "No water, no plants, no chains, nothing between the pillars: only flat background there." + GREENED + STYLE,
        "blockout at final size on a flat green key: keep the exact narrow width, height and place of the two pillars (slate blue) and their crystals (magenta), and paint the finished pillars over it"),
    "marsh_hollow": (marsh_hollow, NEAR_TREE.format(what="broken off with a jagged splintered top, with one deep dark hollow in its trunk and two short limbs"), NEAR_USE),
    "marsh_leaner": (marsh_leaner, NEAR_TREE.format(what="tall and bare, leaning to the right, its trunk twisted, with two crooked limbs near its top"), NEAR_USE),
    "root_arch": (root_arch, ROOT_WORDS.format(what="One colossal ancient tree root, as thick as a house, comes down from the top left corner, arches over to the right like a natural bridge and plunges down to the bottom right corner; a thinner root drops from it at the left. "
        "On the back of the arch stands a crooked row of exactly four small old timber-framed houses with steep red tile roofs and little chimneys, joined by a wooden walkway with a rail. "
        "Small round-topped windows are cut into the flank of the root itself. Thin rootlets hang under the arch, and two of them carry one small amber lantern each at the end."), ROOT_USE),
    "root_tower": (root_tower, ROOT_WORDS.format(what="One colossal ancient tree root comes straight down from the top edge like a tower, narrow at its waist and spreading wide in gnarled buttress roots at the bottom. One side root leaves it to the right near the top, another curls down at the left. "
        "A whole quarter of a town is carved into it: three tiers of round-topped windows are cut into the bark, each tier over a narrow wooden gallery with a rail that runs round the root, and exactly three small timber-framed houses with steep red tile roofs cling to its sides on those galleries. Short ladders join the galleries."), ROOT_USE),
    "hearth_doors": (hearth_doors,
        "Two separate old stone doorways of a medieval town, standing side by side with a wide gap between them, each painted exactly over its blockout and seen strictly from the front. "
        "Each is a thick arch of small worn warm grey-brown stone blocks with chips, moss and fine cracks, with a pair of closed heavy wooden door leaves and one worn stone step, and one small iron lantern with an amber flame on each side of the arch. "
        "The left one is the hall of the town's reeve: carved dark red-brown oak leaves with iron straps and ring handles, and one golden carved leaf on the stone over the arch. "
        "The right one is a temple: slate-blue painted leaves carved with rings like the rings of a cut tree, and one pale stone ring set over the arch. Finest one-pixel detail, never blocky." + KEYED + STYLE,
        "blockout at final size on a flat magenta key: keep the exact outline, size and place of the two doorways, their leaves, the gold leaf, the pale ring and the four lanterns (yellow), and paint the finished doorways over it"),
    "hard_amber": (amber,
        "A long level slab of tree sap that has hardened into solid translucent amber, seen strictly from the side in cross section, painted exactly over the blockout, filling the whole canvas from edge to edge. "
        "Its top edge is a worn, polished, dimly lit crust. Under it the amber is deep honey brown and grows steadily darker to near-black umber at the bottom. "
        "Dim, muted, old: never bright yellow. Frozen inside it, far apart, lie a few old brown leaves, one beetle, slow curling flow lines and small strings of bubbles; a few long pale fracture planes slant down through it. "
        "Large calm areas between them. The slab runs on past the left and the right edge." + STYLE,
        "blockout at final size: keep the level top edge, the four steps from honey down to dark, and the dark leaves where they are, and paint the finished amber over it"),
    "stalk_root": (stalk_root, "The foot of the colossal stalk of an alien flower, seen strictly from the side, painted exactly over the blockout. " + STALK_LOOK
        + " It leaves by the top edge at its full width, and at the bottom it spreads wide in gnarled roots." + GREENED + STYLE, BLOOM_USE.format(what=" and the two wounds (cyan)")),
    "stalk_middle": (stalk_middle, "A straight upright length from the middle of the colossal stalk of an alien flower, seen strictly from the side, painted exactly over the blockout. " + STALK_LOOK
        + " It leaves by the top edge and by the bottom edge at its full width." + GREENED + STYLE, BLOOM_USE.format(what=" and the two wounds (cyan)")),
    "stalk_crown": (stalk_crown, "The head of the colossal stalk of an alien flower, seen strictly from the side, painted exactly over the blockout. " + STALK_LOOK
        + " Over the wounds it parts into two great limbs that curve away left and right and leave by the top edge, with empty background between them. It leaves by the bottom edge at its full width." + GREENED + STYLE,
        BLOOM_USE.format(what=", the empty gap between the two limbs, and the two wounds (cyan)")),
    "heart_stem": (heart_stem, "One great living stem that holds up the vault of a chamber inside a colossal alien flower, seen strictly from the side, painted exactly over the blockout. " + HEART_LOOK
        + " At the bottom it spreads in gnarled roots that lie along the floor line. At the top it parts into three limbs, which leave by the left edge, the top edge and the right edge, with empty background between them." + GREENED + STYLE,
        BLOOM_USE.format(what=", the three limbs, the roots and the empty gaps between them")),
    "heart_stem_b": (heart_stem_b, "Two living stems that cross each other once and hold up the vault of a chamber inside a colossal alien flower, seen strictly from the side, painted exactly over the blockout. " + HEART_LOOK
        + " At the bottom they join and spread in gnarled roots that lie along the floor line. At the top they part into limbs, which leave by the left edge, the top edge and the right edge, with empty background between them." + GREENED + STYLE,
        BLOOM_USE.format(what=", the crossing, the limbs, the roots and the empty gaps between them")),
    "heart_vault": (heart_vault, "Two separate long bundles of living roots, one above the other with empty background between them, each running level from the left edge to the right edge, seen strictly from the side, painted exactly over the blockout. " + HEART_LOOK
        + " From the underside of each hang six short thin rootlets that taper to points. Each bundle leaves by both side edges at its full width. The two differ." + GREENED + STYLE,
        BLOOM_USE.format(what=", the empty band between the two bundles, and the hanging rootlets")),
    "stalk_collars": (stalk_collars, "Two separate clumps of living roots, side by side with a wide gap between them, each grown sideways round the front of a tree trunk that is not shown, painted exactly over the blockout. "
        "Each is a wide band of five or six thick smooth dark wine-purple woody vessels of uneven width that lie across one another in one slanting sweep, tapering to pointed ends, with fine fibres along them, near-black creases between them and thin pale violet light on their upper edges. "
        "Grown, never woven: no rope, no braid, no knot, no loops, no tassels. The two differ. No eyes, no red, no crystal." + GREENED + STYLE,
        BLOOM_USE.format(what="")),
    "bloom_stamens": (bloom_stamens, "Three giant stamens of a lily inside a colossal alien flower, far away, part of a side-scroller parallax layer, painted exactly over the blockout. Each is one long slender smooth curved stalk that narrows to a fine point, and on that point one long thin curved pollen pod balances crosswise, like the anther of a lily, "
        "dusty and grooved along its length. Not a mushroom, not a bean, not a matchstick. " + BLOOM_FAR + GREENED + STYLE, BLOOM_USE.format(what="")),
    "bloom_seedhead": (bloom_seedhead, "One giant ripe seed head of a poppy inside a colossal alien flower, far away, part of a side-scroller parallax layer, painted exactly over the blockout. It is a plump round smooth ribbed capsule on one thick stem, closed and whole, with a flat ruffled star-shaped crown lying on its top like a lid. "
        "Just under the crown is one level row of exactly five small round pores, and each pore glows dim icy cyan. Nothing else on it is open. " + BLOOM_FAR + GREENED + STYLE, BLOOM_USE.format(what=" and the five small pores (cyan)")),
    "bloom_arch": (bloom_arch, "A giant natural arch of thick twisted plant vessels inside a colossal alien flower, far away, part of a side-scroller parallax layer, painted exactly over the blockout. "
        "Two thinner vessels hang from it to pointed tips, and one sheet of torn, veined, half see-through petal skin hangs in its upper left corner. " + BLOOM_FAR + GREENED + STYLE, BLOOM_USE.format(what="")),
    "bloom_bed": (bloom_bed, "A deep drift of enormous fallen flower petals at the bottom of a colossal alien flower, far away, a wide side-scroller parallax layer, painted exactly over the blockout. "
        "Each petal is broad and stiff with one pointed torn tip that stands up and curls over a little, a midrib and fine branching veins, like huge dry leaves overlapping in a heap. Three planes, each one step darker than the one behind it, the nearest almost black. "
        "Large calm shapes, no cloth, no drapery, no hollows, no openings between them, and exactly two small clusters of dim cyan crystal far apart. Everything runs on past the left, right and bottom edges. Dusky wine purple and dull violet, lit dimly from the upper left. No eyes, no red." + GREENED + STYLE,
        BLOOM_USE.format(what=" and the three steps of value")),
    "bloom_bed_b": (bloom_bed_b, "A deep drift of enormous fallen flower petals at the bottom of a colossal alien flower, far away, a wide side-scroller parallax layer, painted exactly over the blockout. "
        "Each petal is broad and stiff with one pointed torn tip that stands up and curls over a little, a midrib and fine branching veins, like huge dry leaves overlapping in a heap. Three planes, each one step darker than the one behind it, the nearest almost black. "
        "Large calm shapes, no cloth, no drapery, no hollows, no openings between them. Everything runs on past the left, right and bottom edges. Dusky wine purple and dull violet, lit dimly from the upper left. No eyes, no red." + GREENED + STYLE,
        BLOOM_USE.format(what=" and the three steps of value")),
    "bloom_shelves": (bloom_shelves, "Eight separate ledges grown inside a colossal alien flower, platforms for a side-scroller, in four rows of two, a long one on the left and a short one of the same kind on the right, painted exactly over the blockout, with empty background between them. "
        "Every ledge has a perfectly level, straight, clean top edge from end to end: a thick pale lilac-grey skin, brightly lit, with nothing standing or growing on it. Under that skin each is dusky violet and falls to near-black along its foot. "
        "First row: a thick fleshy flower petal lying flat, with branching veins on its underside and a thin curled tip at its right end. "
        "Second row: a bundle of smooth woody vessels lying side by side, their cut ends uneven, bound by two thin sinews. "
        "Third row: an upturned flower calyx, a broad flat cup with long pointed sepals hanging down from its middle. "
        "Fourth row: a long ribbed seed pod lying on its side, split open along its flank, with a row of small round dim icy cyan seeds in the split. "
        "Painted, organic, fine one-pixel grain. No stone, no wood planks, no rope, no eyes, no red." + GREENED + STYLE, BLOOM_USE.format(what=", the level pale tops and the seeds (cyan)")),
    "bloom_stands": (bloom_stands, "Living plant parts grown inside a colossal alien flower, for a side-scroller, painted exactly over the blockout, filling the canvas, with empty background between them. "
        "Upper half: four separate plant supports standing side by side under one long level pale lilac-grey ledge that runs along the very top edge. From left to right: a stout stump of root that flares wide at its head and at its foot; one single slender bowed stem; one stem that forks in two like a Y to hold the ledge; a loose sheaf of four thin stems pinched at the middle. Small roots at each foot, all four feet on one level line. "
        "Lower half: two separate ledges, a long one and a short one of the same kind, each made of thick overlapping bud scales like the scales of an artichoke bud lying on its side, every scale smooth and leathery with a fine midrib and a paler rim. Their top edge is perfectly level, straight and clean from end to end, a thick pale lilac-grey skin, brightly lit. "
        "All of it smooth dusky violet flesh with long fine fibres, thin pale light on the upper left edges, falling to near-black along the foot. Fine one-pixel grain. No stone, no wood planks, no logs, no rope, no binding, no eyes, no red, no crystal." + GREENED + STYLE, BLOOM_USE.format(what=" and the level pale tops")),
    "bloom_sockets": (bloom_sockets, "Six separate flower buds hanging straight down from the top on short thick stems, inside a colossal alien flower, for a side-scroller, in two rows of three, painted exactly over the blockout, with empty background between them. "
        "Upper row: three withered buds, shut tight, each a long dry wrinkled bud drawn to a point at its foot, gripped at its head by leathery sepals. "
        "Lower row: the same three buds, open, each a hanging bell of thick fleshy petals flung wide and curled up at their tips, and inside each bell one deep empty hollow, almost black, seen from the side and a little from below. Nothing is in the hollow. "
        "All of it smooth dusky violet flesh with fine fibres and branching veins, thin pale lilac light along the upper left edges, falling to near-black in the creases. Fine one-pixel grain. No crystal, no glow, no eyes, no teeth, no red, no leaves, no rope." + GREENED + STYLE, BLOOM_USE.format(what=" and the dark hollows")),
    "bloom_hanging": (bloom_hanging, "Three long woody plant vessels hanging down from the top edge inside a colossal alien flower, near at hand, part of a side-scroller parallax layer, painted exactly over the blockout. "
        "Each is twisted of two or three smooth strands like old vine, thick at the top edge and narrowing smoothly to a sharp solid pointed tip, with a few thin rootlets. " + BLOOM_NEAR + GREENED + STYLE, BLOOM_USE.format(what="")),
    "bloom_rising": (bloom_rising, "One great woody plant tendril rising from the bottom edge inside a colossal alien flower, near at hand, part of a side-scroller parallax layer, painted exactly over the blockout. "
        "It is twisted of three smooth strands like old vine, narrows as it rises and curls over at its head like a fern to a sharp solid tip; one short thin tendril rises beside it to a sharp solid tip. " + BLOOM_NEAR + GREENED + STYLE, BLOOM_USE.format(what="")),
    "great_mill": (mill,
        "An enormous ancient elven windmill grown from a living tree, painted exactly over the blockout, filling the canvas. "
        "Its tower is the hollow trunk of a great dead tree with deep ridged umber bark, wide roots flaring at the level base and green moss on them. "
        "On its left front stands one huge windmill wheel of four long leaf-shaped sails on wooden spars, joined at a carved round wooden hub. "
        "The sails are pale cream leaf-silk stretched on fine ribs like the veins of a leaf. They are weathered and torn: one is almost bare ribs, and ragged strips of silk hang from the others. "
        "Three straight level wooden plank balconies are exactly where the three brown bars are, each with short carved brackets under it and nothing standing on it. "
        "One arched window in the trunk glows warm amber. At the foot is one dark round-topped doorway." + KEYED + STYLE,
        "blockout at final size on a flat magenta key: keep the exact size and position of the trunk (dark brown), the four sails (cream), the three level balconies (light brown bars), the window (yellow) and the doorway (darkest), and paint the finished windmill over it"),
    "great_crowns": (crowns,
        "A misty distant forest of colossal ancient trees, a wide side-scroller parallax layer, painted exactly over the blockout. "
        "Three clearly separate planes, each one flat step of value apart: the farthest crowns are pale misty grey-green, the middle crowns are mid green, the nearest crowns are dark green. "
        "Each great tree has a broad rounded crown built of large grouped clumps of leaves, lit softly along its upper left, with a few thick curved limbs showing under the crown and a massive trunk. "
        "Large calm shapes, few small marks, soft pale mist lying between the planes. The planes run on past the left and the right edge and fill everything down to the bottom edge. "
        "Everything above the crowns is one perfectly flat pure magenta (#ff00ff) background, with no sky and no clouds on it." + STYLE,
        "blockout at final size on a flat magenta key: keep the crowns, the trunks and the three value steps where they are, and paint the finished forest over it"),
    "three_mouths": (mouths,
        "An ancient monumental stone fountain wall standing in a medieval town square, painted exactly over the blockout, filling the canvas. "
        "It is built of many small weathered blocks of warm grey-brown stone with violet shadows, every block with its own fine cracks, chips and pitted grain, with uneven worn edges, thin ivy and moss on its ledges. "
        "Its upper half is a tall pointed gable. On the gable one great spreading tree is carved in deep relief in the same stone, one step paler: a broad round crown of hundreds of tiny carved leaves on fine branches, a gnarled trunk with grooved bark, "
        "and exactly three thick carved roots, which run down the wall, one to the top of each of the three arches. "
        "Below stand three equal round-topped arched niches, deep and dark inside, each framed by worn arch stones. "
        "High in the back of each niche is one small carved stone lion-like mask with a short bronze spout, dry, with pale lime stains running down under it. "
        "Along the foot of the wall runs one long low empty stone trough. On each outer pier hangs one small iron lantern on a bracket, with a warm amber flame. "
        "No water anywhere. Nothing stands in front of the wall. Intricate, finely textured, painted at the finest one-pixel detail, never blocky or chunky." + KEYED + STYLE,
        "blockout at final size on a flat magenta key: keep the exact outline of the wall, the three dark niches, the three spouts (brown), the long trough, the two lanterns (yellow), and the carved tree with its three roots (palest), and paint the finished wall over it"),
    "dwarf_works": (works,
        "The vast dead ironworks of the dwarves inside a mountain-sized hall, a wide side-scroller parallax layer, painted exactly over the blockout. "
        "Three clearly separate planes, each one flat step of value apart: the farthest is pale dusty violet grey, the middle is mid violet grey, the nearest is very dark violet. "
        "Each plane is a row of old dwarven buildings: round-shouldered brick blast furnaces with iron hoops and short chimneys, tall tapering smokestacks with collars, and square hoist towers with flat tops, round windows and girders. "
        "Big riveted pipes and a few iron walkways join them. They are cold and long abandoned: broken bricks, bent pipes, hanging chains. Only a few tiny furnace slots still glow dull ember red. "
        "Large calm shapes, few small marks, soft dusty haze lying between the planes. The planes run on past the left and the right edge and fill everything down to the bottom edge. "
        "Everything above the roofs is one perfectly flat pure magenta (#ff00ff) background, with no sky and no smoke on it." + STYLE,
        "blockout at final size on a flat magenta key: keep the furnaces, the stacks, the towers and the three value steps where they are, and paint the finished ironworks over it"),
    "great_crucible": (crucible,
        "A gigantic ancient dwarven foundry crucible, painted exactly over the blockout. "
        "A huge round-bottomed iron pot, tipped down to the right, hangs from a heavy riveted iron yoke beam by two thick iron arms at its sides. "
        "The pot is dark violet-grey cast iron, scorched and scaled, with two broad riveted hoops round its bowl, angular dwarven knotwork cast into the band between them, a thick rolled rim and one jutting pouring lip on the right. "
        "It is brim-full of molten metal: white-gold in the middle, orange at the edge, with a few dark plates of floating crust. Hot orange light from the metal and from below catches the rim, the lip and the lower right of the bowl. "
        "Separate from it, at the very bottom, lies one long low casting trough of thick worn stone blocks with iron clamps, with a straight channel of glowing orange metal along its top. "
        "Nothing at all joins the pot and the trough: no metal falls and the space between them is empty flat background." + KEYED + STYLE,
        "blockout at final size on a flat magenta key: keep the exact outline and tilt of the pot, its yoke and two arms, the open mouth full of metal (orange), the pouring lip on the right and the long trough at the bottom, and paint the finished crucible over it"),
    "great_furnace": (furnace,
        "A colossal ancient dwarven blast furnace, painted exactly over the blockout, filling the canvas. "
        "It is built of many small scorched red-brown and umber bricks with violet shadows, bound by four broad riveted black iron hoops, tapering up into a round brick smokestack. "
        "Low in its middle is one great round-topped arched hearth mouth, framed by heavy worn arch stones and barred by a dark iron grate; behind the grate a deep bed of white-gold and orange coals burns, and its light licks the bricks round the arch. "
        "Over it one small round iron-rimmed peephole glows orange. A thick iron spout juts out of its right shoulder, sloping gently down to its open end. "
        "Soot streaks run up from the mouth. Pipes with rivets climb its left side. "
        "Nothing stands in front of it and no metal runs from the spout." + KEYED + STYLE,
        "blockout at final size on a flat magenta key: keep the exact outline of the furnace, the stack, the four iron hoops, the glowing arched mouth and round peephole (orange) and the iron spout on the right, and paint the finished furnace over it"),
}


# Pictures that must sit beside a finished one. What they are shown of it is a swatch of its bark,
# moss and reeds: shown the whole picture, PixelLab painted its layout over again.
SWATCH = {"marsh_fallen": "marsh_swatch", "marsh_graves": "marsh_swatch", "root_arch": "town_swatch", "root_tower": "town_swatch"}
MATCH = "a swatch of materials, not a layout: match its fine one-pixel grain, its thin dark outlines, its bark, hanging moss and reeds, and its grey tones"
MATCHES = {"town_swatch": "a swatch of materials, not a layout: match its fine one-pixel grain, its thin dark outlines, its timber framing, red roof tiles, stone and lit windows"}


def request(name):
    make, words, usage = SPECS[name]
    picture = make()
    png = io.BytesIO()
    picture.save(png, "PNG")
    dims = {"width": picture.width, "height": picture.height}
    ref = {"image": {"type": "base64", "base64": base64.b64encode(png.getvalue()).decode(), "format": "png"}, "size": dims, "usage_description": usage}
    refs = [ref]
    if name in SWATCH:
        done = Image.open(SCENERY / SWATCH[name] / "base.png").convert("RGBA")
        png = io.BytesIO()
        done.save(png, "PNG")
        refs.append({"image": {"type": "base64", "base64": base64.b64encode(png.getvalue()).decode(), "format": "png"},
                     "size": {"width": done.width, "height": done.height}, "usage_description": MATCHES.get(SWATCH[name], MATCH)})
    return {"description": words, "image_size": dims, "no_background": False, "reference_images": refs}


def main():
    if "--sheet" in sys.argv:
        pics = [make() for make, _, _ in SPECS.values()]
        out = Image.new("RGBA", (sum(p.width + 8 for p in pics), max(p.height for p in pics)), (60, 60, 80, 255))
        x = 0
        for p in pics:
            out.alpha_composite(p, (x, 0))
            x += p.width + 8
        out.save(sys.argv[sys.argv.index("--sheet") + 1])
    elif "--paint" in sys.argv:
        jobs = []
        for n in sys.argv[sys.argv.index("--paint") + 1:]:
            f = Path(tempfile.mkdtemp()) / "request.json"
            f.write_text(json.dumps(request(n)))
            jobs.append((n, subprocess.Popen([sys.executable, str(HERE / "pixellab.py"), "post", "generate-image-v2", str(f), f"scenery/{n}/paint",
                f"{n}, over a blockout on a magenta key. Subscription generations"])))
        for n, j in jobs:
            print(n, "ok" if j.wait() == 0 else "FAILED")
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
