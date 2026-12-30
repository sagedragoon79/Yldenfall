#!/usr/bin/env python3
"""Generates the zone tilesets and parallax backgrounds (design bible 13.3).

Every color comes from the master palette (tools/art/palette.py). Each zone is a
material spec: a texture painter for the ground, edge rules for exposed sides
(a cap on top, a lip underneath, outlines on the sides), and background layers.

Tileset atlas (16 world px tiles at 2x render density, so 32 px each; 8 columns):
  rows 0-5: the 47 "blob" autotiles, in the order of blob_masks() below
            (scripts/world/tileset_factory.gd computes the same list)
  row 6:    one-way platform, amber, 2 interior tiles one shade darker (two
            tiles from open air) and 2 two shades darker (three or more), then
            the two 45-degree slopes: "/" rising to the east, "\\" rising to the west
  row 7:    extra masonry variants so large solid fields stop reading as a 32 px
            grid (bible 12.8): 3 full-solid surface variants, then 2 more of each
            darker interior tile (MID one shade, DEEP two). The factory picks one
            per cell by position, so adjacent same-mask cells draw a different
            pattern and the repeat unit no longer bands.
  row 9:    the two haunches, then the blends between the tiers (bible 12.99):
            3 field tiles whose blocks are surface or MID, 3 MID or DEEP.
Backgrounds: <zone>_far.png, <zone>_ridge.png and <zone>_mid.png, 640x480, tile
horizontally (far, a distant ridgeline, then the near parallax).

Usage: python3 tools/art/tilegen.py
"""
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
import crag  # noqa: E402
import palette  # noqa: E402
import rootwork  # noqa: E402
import town  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
TILES = ROOT / "assets" / "tiles"
BG = ROOT / "assets" / "bg"
## Render density (design bible 12.1): tiles are 16 world pixels drawn with
## two pixels per world pixel, so the atlas holds 32 px tiles.
D = 2
T = 16 * D
COLS = 8
## Backgrounds are 640x480 world pixels, painted at the same density.
BG_W, BG_H = 640 * D, 480 * D

PAL = {}
for _name, _hue, _sat in palette.RAMPS:
    for _i in range(8):
        PAL[f"{_name}-{_i}"] = palette.shade(_hue, _sat, _i) + (255,)
CLEAR = (0, 0, 0, 0)


def c(name, alpha=255):
    r, g, b, _ = PAL[name]
    return (r, g, b, alpha)


# --- Blob autotile masks -------------------------------------------------------------
N, NE, E, SE, S, SW, W, NW = 1, 2, 4, 8, 16, 32, 64, 128


def reduce_mask(m):
    """Corners only count when both sides next to them are solid."""
    if not (m & N and m & E):
        m &= ~NE
    if not (m & S and m & E):
        m &= ~SE
    if not (m & S and m & W):
        m &= ~SW
    if not (m & N and m & W):
        m &= ~NW
    return m


def blob_masks():
    return sorted({reduce_mask(m) for m in range(256)})


# --- Materials ---------------------------------------------------------------------------
def hash2(x, y, seed):
    h = (x * 374761393 + y * 668265263 + seed * 2147483647) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return (h & 0xFFFF) / 0xFFFF


# --- Weathered masonry (design bible 12.14) ------------------------------------
# The backdrop's brick and column fields used to draw their mortar courses on a
# fixed vertical period (``y % spacing``) over a single flat body colour, so the
# independent grade kept reading them as one repeated stamp (passes 497, 502,
# 504). These two helpers break that lattice: courses land on jittered, partly
# worn-away rows, and each stone takes a slightly different value, so a wall reads
# as real coursed masonry instead of a stencil.


def masonry_courses(top, bottom, seed, spacing):
    """The y rows of weathered mortar courses between ``top`` and ``bottom``.

    Gaps jitter between 0.5x and 1.5x ``spacing`` (so there is no fixed vertical
    period), a course is one or two render pixels thick, and roughly one course in
    six is worn away (a gap of two courses or more). Deterministic from ``seed``;
    returns a set for fast membership in a pixel loop."""
    ys = set()
    y = top + spacing
    i = 0
    while y < bottom:
        if hash2(i, 1, seed) > 0.16:  # ~1 course in 6 worn away
            for k in range(2 if hash2(i, 2, seed) > 0.7 else 1):
                ys.add(y + k)
        y += spacing + int((hash2(i, 0, seed) - 0.5) * spacing)  # gap 0.5x..1.5x
        i += 1
    return ys


def masonry_shade(x, y, seed, dark, body, light, cell=16):
    """A per-stone shade for a masonry field: most cells draw ``body``, a few drop
    to ``dark`` or lift to ``light``, keyed by a coarse ``cell`` grid so adjacent
    stones differ in value and the field stops reading as one flat colour.

    The stones are laid in a running bond: every course shifts horizontally — half
    a stone on alternate rows, plus a per-course jitter — so same-value stones (and
    the recessed dark ones) never stack into the straight vertical columns that
    made the mid column/pier fields read as one stamped lattice (independent grade,
    passes 497/502/504; bible 12.14).

    Each accent stone is a brick, ``cell`` wide and half as tall, and it is drawn
    as a deliberate shape rather than a flat square of another value (bible 12.27):
    a lighter stone stands proud, its face lit with its shadow along its foot and
    its right side; a darker one is a recess (a slot window or a missing stone),
    shadowed inside with a lit sill along its foot. The flat squares read as
    "random 'missing pixel' blocks" in the tower, Vorrhallow and Hearthroot ruins
    (independent grade, pass 529)."""
    bh = max(2, cell // 2)
    row = y // bh
    off = (row % 2) * (cell // 2) + int(hash2(row, 5, seed) * cell)
    sx = x + off
    h = hash2(sx // cell, row, seed)
    ly, lx = y % bh, sx % cell
    if h > 0.93:  # a proud stone: lit face, shadow along its foot and right side
        return dark if (ly == bh - 1 or lx == cell - 1) else light
    if h < 0.12:  # a recess: shadowed inside, a lit sill along its foot
        return light if ly == bh - 1 else dark
    return body


# One body value, the odd worn block (design bible 12.45, pass 555). The Tower's
# plates and Vorrhallow's blocks used to take one of two values on a coin toss,
# so a field read as a checkerboard a whole shade deep, loudest in the darkened
# interior tiers (independent grade, passes 540 and 550: "frame tiles repeat on a
# loud grid, Tower and Vorrhallow checkered stone"). Most blocks now share the
# body value and about one in seven is worn a shade darker.
WORN_BLOCK = 0.86
# The Tower's plates (design bible 12.54, pass 566). Plates of 8 world pixels put
# four seams, sixteen rivets and their rust in every tile, and a floor or a
# ceiling three tiles thick read as a test pattern that fought the crucible
# (independent grade, pass 565). A plate is now a whole tile: half the seams and
# a quarter of the rivets. The rivet and the bevel sit a step lower, rust runs
# from fewer rivets. A worn plate was a whole shade darker, and a plate the size
# of a tile made that a dark square a tile wide; it is now pitted instead, the
# body value with a share of its pixels a shade down.
PLATE = 16        # world pixels to a plate's side
PLATE_RIVET = 5   # the rivet head's step on the ramp (was 6)
PLATE_RUST = 0.9  # a rivet rusts above this (was 0.82)
WORN_PLATE = 0.8  # a plate is worn above this (Vorrhallow keeps WORN_BLOCK)
PLATE_PITTED = 0.72  # a worn plate's world pixel is pitted above this (0.96 on a sound one)
# Sheets longer than a tile (design bible 12.70, pass 583). A plate to a tile
# made the frame's grid the room's own tile grid, and a ceiling four tiles thick
# was graph paper (independent grade, pass 580: "tile repetition that shows the
# grid ... the Tower's ceilings"). Half the tiles of every set the factory
# scatters (the surface field, MID, DEEP, a floor's top and a ceiling's bottom)
# carry no west seam, so a sheet runs through them from the tile to their west.
# The 47 blob tiles keep their seam: a corner or a wall face always starts a sheet.
PLATE_WIDE_SEEDS = frozenset({202, 203, 102, 212, 104, 222, 62, 63, 72, 73})
# The share of Vorrhallow's tiles that carry the teal tide stain. Drawn in every
# tile it ruled a stripe across the field every 16 world pixels.
TIDE_TILES = 0.35
# build_tileset paints the 47 blob tiles with seeds 11 to 57 and the interior
# tiles (MID, DEEP and the row-7 variants) with seeds from 101. Only those carry
# the tide stain: an edge tile has no variants, so a stain on one repeats down
# every wall face and pillar.
INTERIOR_SEED = 101
# build_tileset paints the row-8 edge variants (12.53) with seeds from 61: edge
# tiles still, so they carry no tide stain and no field wear.
EDGE_SEED = 61


# The share of bricks that stand a shade proud (paint_bricks).
PROUD_BRICK = 0.92
# Set by paint_tile for the zone in hand: whether its brick grows moss.
BRICK_MOSS = False


# The seeds build_tileset gives the DEEP tier (two in row 6, two in row 7).
DEEP_SEEDS = frozenset({103, 104, 221, 222})
# The seed of the full-solid blob tile (the last of the 47): a field tile too.
FULL_SEED = 57


def drowned_block_is_worn(bx, row, seed):
    """Whether one of Vorrhallow's blocks is worn a shade (design bible 12.95).
    A field tile (FULL_SEED, or a seed from INTERIOR_SEED) wears only the half blocks of its
    lower course: the upper course is one block the width of the tile, and with
    four tiles to a tier a worn one made every fourth tile of a field a dark
    slab. The DEEP tier wears none, since a worn block there falls to the foot
    of the ramp and reads as a hole. The other 46 blob tiles are as they were."""
    if hash2(bx, row, seed) <= WORN_BLOCK:
        return False
    if seed in DEEP_SEEDS or seed in BLEND_DEEP_SEEDS:
        return False
    field = seed == FULL_SEED or seed >= INTERIOR_SEED
    return not field or row % 2 == 1


def is_interior(seed):
    """True for the seeds build_tileset gives the darkened interior tiers (MID
    and DEEP in row 6, and their row-7 variants). The surface tiles and their
    row-7 variants (201 to 203) are not interior."""
    return INTERIOR_SEED <= seed < 200 or seed >= 211


# A string course under the cap of a masonry floor (design bible 12.46, pass
# 556): a lit line, a band of dressed stone and a shadow line, straight across
# every top tile, so a floor reads as built (a coping on a wall) and not as a
# brick fill that stops at the grass. World-pixel rows from the tile's top.
COURSE_TOP = 7
COURSE_ROWS = 3
COURSE_ZONES = ("spires", "trials", "gym", "vorrhallow", "sunken")
# A footing (design bible 12.47, pass 557): where a wall or a pillar stands on a
# masonry floor, the floor's course carries on under its foot, through the
# inner-corner tile, and ends inside the wall at a head joint. Without it the
# course stopped dead at the wall's face and the wall read as pasted on.
FOOT_JOINT = 1  # world px of joint where a footing ends inside a wall


def string_course(img, ox, oy, seed, x0, x1, ramp):
    y0 = COURSE_TOP * D
    y1 = y0 + COURSE_ROWS * D
    for x in range(x0, x1):
        for y in range(y0, y1):
            if y < y0 + D:
                col = f"{ramp}-6"
            elif y >= y1 - D:
                col = f"{ramp}-1"
            else:
                col = f"{ramp}-5" if hash2(x // 2, y // 2, seed + 41) > 0.12 else f"{ramp}-4"
            img.putpixel((ox + x, oy + y), c(col))
        # A butt joint now and then, so the course is laid stones and not a pipe.
    for x in range(x0, x1):
        if hash2(x // D, 3, seed + 43) > 0.95:
            for y in range(y0 + D, y1 - D):
                img.putpixel((ox + x, oy + y), c(f"{ramp}-2"))


def footing(img, ox, oy, seed, mask, zone, ramp):
    """The floor's trim under the foot of a wall: an interior tile with solid
    above it and open air on an upper diagonal. With both diagonals open (a
    pillar one tile wide) it runs the whole tile; with one, it ends in a head
    joint on the side that goes on into the wall."""
    if not mask & N or not mask & E or not mask & W or (mask & NE and mask & NW):
        return False
    if not floor_trim(img, ox, oy, seed, 0, T, zone, ramp):
        return False
    joint = f"{ramp}-1" if zone in COURSE_ZONES else TRIM_TONES[zone][0][2]
    y0, y1 = COURSE_TOP * D, (COURSE_TOP + COURSE_ROWS) * D
    for side_open, x0 in ((mask & NE, T - FOOT_JOINT * D), (mask & NW, 0)):
        if side_open:  # this side is under the wall: close the trim here
            for x in range(x0, x0 + FOOT_JOINT * D):
                for y in range(y0, y1):
                    img.putpixel((ox + x, oy + y), c(joint))
    return True


# A trim of the zone's own material (design bible 12.53, pass 565). The string
# course gave the masonry zones one built line under a floor's cap; the zones
# that are not masonry (the Heartwood's bark, the Tower's iron, the Evercrown's
# cells, the Haar's limbs, the High Boughs) had none, and no zone had anything
# on the underside of a ceiling, so a thick floor or ceiling band was one tile
# from its cap to the screen's edge (independent grade, pass 560). Each entry:
# the lit line, the band and the shadow line of the floor's trim, then the same
# three for a ceiling's soffit, which sits in the shade and so a step or two down.
TRIM_KIND = {"heartwood": "rind", "boughs": "rind", "haar": "rind", "tower": "flange", "evercrown": "membrane"}
TRIM_TONES = {
    "heartwood": (("bark-4", "bark-3", "bark-0"), ("bark-3", "bark-2", "bark-0")),
    "boughs": (("bark-6", "bark-5", "bark-2"), ("bark-5", "bark-4", "bark-2")),
    "haar": (("umber-4", "umber-3", "umber-0"), ("umber-3", "umber-2", "umber-0")),
    "tower": (("stone-6", "stone-4", "night-0"), ("stone-4", "stone-3", "night-0")),
    # No night-3 here: that was the cells' old violet rim (12.50).
    "evercrown": (("sky-3", "sky-2", "night-0"), ("sky-2", "sky-1", "night-0")),
}
SOFFIT_ROWS = 3    # world px, sitting on the underside's dark lip
SOFFIT_BOTTOM = 2  # world px of outline and lip under it
RIVET_STEP = 8     # world px between the rivets of the Tower's flange


def trim_band(img, ox, oy, seed, x0, x1, zone, y0, tones):
    """Three world-pixel rows from render row ``y0``: a lit line, a band and a
    shadow line, in the zone's material.

    - a rind (wood): the bark rolls over in a lip, notched where two strands meet;
    - a flange (iron): a flat bar with a rivet every RIVET_STEP world pixels;
    - a membrane (the Evercrown): the cells fuse into a skin, pinched every 8 px.
    The lit and shadow lines run straight, so the trim joins from tile to tile
    whichever variant draws it."""
    lit, band, shadow = tones
    kind = TRIM_KIND[zone]
    seams = set(wood_strand_starts()) if kind == "rind" else ()
    if zone == "boughs":
        # The High Boughs' bark is plates (12.92): the lip is notched where a
        # furrow meets it, on the row of bark the trim lies against.
        row = y0 + 3 * D if y0 < T // 2 else y0 - 1
        seams = {x for x in range(T) if bough_plate(x, row) != bough_plate((x - 1) % T, row)}
    for x in range(x0, x1):
        wx = x // D
        for row, col in enumerate((lit, band, shadow)):
            if row == 1:
                if kind == "rind" and x > 1 and (x in seams or x - 1 in seams):
                    col = shadow                      # a notch between two strands
                elif kind == "flange" and wx % RIVET_STEP == RIVET_STEP // 2:
                    col = "stone-7"                   # a rivet head
                elif kind == "membrane" and wx % 8 == 0:
                    col = shadow                      # the skin pinched between two cells
            for dy in range(D):
                img.putpixel((ox + x, oy + y0 + row * D + dy), c(col))


def floor_trim(img, ox, oy, seed, x0, x1, zone, ramp):
    """The built or grown line under a floor's cap: the string course in a
    masonry zone, the zone's own trim elsewhere. False if the zone has none."""
    if zone in COURSE_ZONES:
        string_course(img, ox, oy, seed, x0, x1, ramp)
    elif zone in TRIM_KIND:
        trim_band(img, ox, oy, seed, x0, x1, zone, COURSE_TOP * D, TRIM_TONES[zone][0])
    else:
        return False
    return True


def soffit(img, ox, oy, seed, x0, x1, zone, ramp):
    """The same line on the underside of a ceiling, a step into the shade."""
    y0 = T - (SOFFIT_BOTTOM + SOFFIT_ROWS) * D
    if zone in COURSE_ZONES:
        for x in range(x0, x1):
            for row, col in enumerate((f"{ramp}-4", f"{ramp}-3", f"{ramp}-1")):
                if row == 1 and hash2(x // D, 5, 47) > 0.93:
                    col = f"{ramp}-2"                 # a butt joint
                for dy in range(D):
                    img.putpixel((ox + x, oy + y0 + row * D + dy), c(col))
    elif zone in TRIM_KIND:
        trim_band(img, ox, oy, seed, x0, x1, zone, y0, TRIM_TONES[zone][1])
    else:
        return False
    return True


def crack(img, ox, oy, seed, k, col, length=T // 2):
    """A hairline crack one render pixel wide, running down and wandering
    sideways from a seeded point in the tile's upper half."""
    x, y = int(hash2(seed, k, 32) * (T - 6)) + 3, int(hash2(seed, k, 33) * (T // 2))
    for step in range(length):
        if 0 <= x < T and 0 <= y < T:
            img.putpixel((ox + x, oy + y), col)
        y += 1
        x += 1 if hash2(seed, step, 34 + k) > 0.6 else (-1 if hash2(seed, step, 35 + k) > 0.7 else 0)


# Cracks and moss in a brick field (design bible 12.47). Only the scattered
# variants carry them (an edge tile has no variants, so a mark on one repeats
# down every wall face): a crack in about four variants in ten, and a tuft of
# moss in a joint of a surface variant in the zones that grow moss.
FIELD_CRACK = 0.6
MOSS_ZONES_RAMP = "leaf"
SURFACE_VARIANT_SEEDS = (201, 202, 203)


def field_wear(img, ox, oy, seed, ramp, moss):
    if seed < INTERIOR_SEED:
        return
    if hash2(seed, 0, 31) > FIELD_CRACK:
        crack(img, ox, oy, seed, 0, c(f"{ramp}-1"))
    if moss and seed in SURFACE_VARIANT_SEEDS:
        # A tuft sitting in a bed joint: a run of blocks one world pixel tall,
        # the odd one hanging a pixel lower. Whole world pixels, so it stays calm.
        n = 3 + int(hash2(seed, 1, 61) * 4)                       # 3..6 world px
        mx = int(hash2(seed, 2, 61) * (T // D - n - 2)) + 1
        my = (4 * (1 + int(hash2(seed, 3, 61) * 3)) - 1) * D      # a bed joint row
        for i in range(n):
            drop = 2 if hash2(seed, i, 62) > 0.6 else 1
            for j in range(drop):
                name = f"{MOSS_ZONES_RAMP}-{3 if j == 0 else 2}"
                for dy in range(D):
                    for dx in range(D):
                        yy = my + j * D + dy - (D - 1)
                        if 0 <= yy < T:
                            img.putpixel((ox + (mx + i) * D + dx, oy + yy), c(name))


def paint_bricks(img, ox, oy, seed, ramp):
    """Masonry: rows of 8x4 world-pixel bricks offset per row, lit from the top
    left, with a one-render-pixel mortar line and a grain of tiny pits.

    Running bond (design bible 12.23): the brick lattice carries a per-tile
    vertical phase (``voff``) and a per-course horizontal jitter on top of the
    half-brick alternation, both keyed to ``seed``. The factory scatters this
    painter's variants across a solid field (each a fresh seed), so these phases
    land the courses and the vertical joints at different places in every tile —
    the field stops reading as one stamped 32 px lattice marching down a column
    (independent grade pass 525; the play-scale companion to the pass-525
    backdrop running bond, bible 12.14)."""
    bw, bh = 8 * D, 4 * D
    voff = int(hash2(0, 3, seed) * bh)       # whole lattice shifts up per tile
    for y in range(T):
        yy = y + voff
        for x in range(T):
            row = yy // bh
            # Half-brick alternation plus a per-course horizontal jitter, so the
            # vertical joints do not stack at the same x in every scattered tile.
            sx = x + (row % 2) * (bw // 2) + int(hash2(row, 6, seed) * bw)
            bx = sx // bw
            by = row
            lx, ly = sx % bw, yy % bh
            # One body value, the odd worn or proud brick (bible 12.46).
            shade = 2 if hash2(bx, by, seed) > WORN_BLOCK else 3
            if hash2(bx, by, seed + 9) > PROUD_BRICK:
                shade = 4
            if ly == bh - 1 or lx == 0:
                col = f"{ramp}-1"
            elif ly == 0 or lx == 1:
                col = f"{ramp}-{shade + 1}"
            elif ly == bh - 2 or lx == bw - 1:
                col = f"{ramp}-{shade - 1}"
            else:
                col = f"{ramp}-{shade}"
                if hash2(x, y, seed + 3) > 0.93:
                    col = f"{ramp}-{shade - 1}"
                elif hash2(x, y, seed + 4) > 0.97:
                    col = f"{ramp}-{shade + 1}"
            img.putpixel((ox + x, oy + y), c(col))
    field_wear(img, ox, oy, seed, ramp, BRICK_MOSS)


# The Spires' ashlar (design bible 12.70): course heights in world px, top to
# bottom, summing to a tile; the share of whole blocks left sound; and the share
# of surface courses with no gold groove.
SHRINE_COURSES = (5, 6, 5)
SHRINE_WORN = 0.8
SHRINE_GOLD = 0.8
SHRINE_CRACK = 0.66


def shrine_joints(seed, course):
    """The head joints of one course of ``paint_shrine``, in render px: one at a
    seeded x 4 to 12 world px in, and in about four courses in ten a second, at
    least 6 world px from the first. As in ``spring_joints``, no joint sits
    within 4 world px of the tile's edge, so the nearest two joints across a tile
    seam are 8 apart and a block runs 6 to 24 world px."""
    j = 4 + int(hash2(seed, course, 93) * 9)               # 4..12 world px
    joints = [j * D]
    pair = [v for v in range(4, 13) if abs(v - j) >= 6]
    if pair and hash2(seed, course, 94) > 0.6:
        joints.append(pair[int(hash2(seed, course, 95) * len(pair))] * D)
    return sorted(joints)


def paint_shrine(img, ox, oy, seed, ramp):
    """Carillon's ruined elf shrines: big pale ashlar blocks, weathered and
    cracked, some still carrying a groove of gold inlay along their face.

    The courses are the same in every tile and the blocks run through the tile
    seams (design bible 12.70, pass 583). The older painter keyed the block's
    width and height to the seed (12.8), so two scattered variants side by side
    met with their bed joints at different heights and their blocks cut off at
    the seam: every tile was a patch with a straight edge, and the wall showed
    the 16 px grid it was built on (independent grade, pass 580). Now:

    - three courses to a tile (``SHRINE_COURSES``, 5, 6 and 5 world px), at the
      same heights in every tile, so a bed joint runs the length of a wall;
    - one or two head joints per course (``shrine_joints``), keyed to the seed
      and never near the tile's edge, so the tile wraps on itself sideways and a
      block passes through the seam into whichever variant is next;
    - one body value (12.46). Only a block that lies whole inside the tile may
      be worn a shade (``SHRINE_WORN``), since a block cut by the seam belongs
      to two tiles;
    - the gold inlay (surface tiles only, 12.46) is a groove in one stretch of
      a course, ending short of the joints and of the tile's edge."""
    gold = not is_interior(seed)  # the inlay is surface dressing (bible 12.46)
    y0 = 0
    for course, rows in enumerate(SHRINE_COURSES):
        ch = rows * D
        joints = shrine_joints(seed, course)
        # The stretches of this course inside the tile: the first and the last
        # are the two ends of blocks that cross the seam.
        cuts = [0] + joints + [T]
        spans = list(zip(cuts[:-1], cuts[1:]))
        worn = len(joints) == 2 and hash2(seed, course, 96) > SHRINE_WORN
        groove = None
        if gold and hash2(seed, course, 97) > SHRINE_GOLD:
            a, b = max(spans, key=lambda sp: sp[1] - sp[0])
            groove = (a + 3 * D, b - 3 * D)
        for ly in range(ch):
            for x in range(T):
                lx = min((x - j) % T for j in joints)          # 0 at a joint
                shade = 3 if worn and joints[0] <= x < joints[1] else 4
                if ly == ch - 1 or lx == 0:
                    col = f"{ramp}-1"
                elif ly == 0 or lx == 1:
                    col = f"{ramp}-{shade + 1}"
                elif ly == ch - 2:
                    col = f"{ramp}-{shade - 1}"
                else:
                    col = f"{ramp}-{shade}"
                    if hash2(x // 2, (y0 + ly) // 2, seed + 5) > 0.9:
                        col = f"{ramp}-{shade - 1}"
                if groove and ly == ch // 2 and groove[0] <= x < groove[1]:
                    col = "gold-4" if x % 4 else "gold-5"
                img.putpixel((ox + x, oy + y0 + ly), c(col))
        y0 += ch
    # A crack or two, running down and sideways.
    # A crack in about one tile in three (SHRINE_CRACK). Two tries at 0.55 each
    # cracked seven tiles in ten, and with the blocks joined up the cracks were
    # the mark on a beat.
    if hash2(seed, 0, 31) > SHRINE_CRACK:
        crack(img, ox, oy, seed, 0, c(f"{ramp}-1"))


def paint_drowned(img, ox, oy, seed, ramp):
    """Vorrhallow's drowned masonry: squat dwarven blocks, dark and water-worn,
    a teal tide stain on some where the flood stood, and veins of magenta
    stillglass forcing their way through the joints of some blocks. The blocks
    share one body value; the odd one is worn a shade darker (WORN_BLOCK)."""
    bw, bh = 16 * D, 8 * D
    # A blend (12.99) carries none: its blocks stand in two tiers, and a stain
    # line across both reads as a dashed rule.
    tide = INTERIOR_SEED <= seed < BLEND_SEED and hash2(seed, 7, 31) < TIDE_TILES
    for y in range(T):
        row = y // bh
        for x in range(T):
            sx = x + (row % 2) * (bw // 2)
            bx, ly, lx = sx // bw, y % bh, sx % bw
            shade = 2 if drowned_block_is_worn(bx, row, seed) else 3
            if ly == bh - 1 or lx == 0:
                col = "night-1"
            elif ly == 0 or lx == 1:
                col = f"{ramp}-{shade + 1}"
            elif ly >= bh - 2:
                col = f"{ramp}-{shade - 1}"
            else:
                col = f"{ramp}-{shade}"
                if hash2(x // 2, y // 2, seed + 5) > 0.88:
                    col = f"{ramp}-{shade - 1}"
            # The tide line: a band of teal stain across some tiles (TIDE_TILES).
            if not tide:
                pass
            elif 11 * D <= y < 12 * D and hash2(x // 3, 0, seed + 9) > 0.2:
                col = "sky-2"
            elif 12 * D <= y < 13 * D and hash2(x // 2, 1, seed + 9) > 0.6:
                col = "sky-1"
            img.putpixel((ox + x, oy + y), c(col))
    field_wear(img, ox, oy, seed, ramp, False)


MEAT_CELLS = 3
# The Evercrown's cells take their light from the cyan pores (design bible 12.50,
# pass 560): the body stays black-violet (the zone's ramp), and the lit upper rim
# and the cool seams are on the sky ramp at the values the night ramp had there.
# The tile's hue then sits a step further from the wine backdrop (12.48) without
# a colour off the master palette. The warm seams stay wine (crystal-1).
MEAT_RIM = "sky-3"
MEAT_SEAM_COOL = "sky-1"
MEAT_SEAM_WARM = "crystal-1"
MEAT_EDGE_PORE = 0.86


def paint_meteor(img, ox, oy, seed, ramp):
    """the Evercrown, the inside of the Everbloom: organic stone grown in rounded cells
    like a honeycomb of scar tissue, black-violet, with wine-dark sinew and cool
    shadow in the seams, the odd pore of alien cyan light, and that light on the
    upper rim of every cell (12.50).

    Calm fill (design bible 12.28, pass 534): the cells are broad (two per tile, not
    three) and wrap across tile edges, each a flat body of one value with a lit rim only
    along its upper side, under a seam one world pixel wide. The older small cells
    with a bright blob at every centre read as "busy cobble" (independent grade,
    pass 529)."""
    # The cells wrap: two across and two down each tile, their centres keyed to
    # the zone (MEAT_CELLS), not the tile, so every tile meets its neighbours
    # with the seams joined and a run of ledge tiles reads as one grown mass.
    n = 2
    cell = T // n
    # The cells are the same in every tile, so only the pores tell one tile from
    # another. An edge variant (12.53) opens more of them, or a ceiling's three
    # bottom tiles would be three copies. (Few of them since pass 831: a white dot in
    # every other cell ran the length of each floor, 12.250.)
    pore = MEAT_EDGE_PORE if EDGE_SEED <= seed < INTERIOR_SEED else 0.95
    pts = []
    for gy in range(-1, n + 1):
        for gx in range(-1, n + 1):
            wx, wy = gx % n, gy % n
            pts.append(((gx + 0.2 + 0.6 * hash2(wx, wy, MEAT_CELLS + 1)) * cell,
                        (gy + 0.2 + 0.6 * hash2(wx, wy, MEAT_CELLS + 2)) * cell, wx, wy))
    for y in range(T):
        for x in range(T):
            d = sorted(((x - px) ** 2 + (y - py) ** 2, gx, gy, py) for px, py, gx, gy in pts)
            d1, d2 = math.sqrt(d[0][0]), math.sqrt(d[1][0])
            gx, gy, py = d[0][1], d[0][2], d[0][3]
            edge = d2 - d1
            shade = 2  # one flat body; the lit rims and seams give the form
            if edge < 1.0 * D:
                # Wine sinew, not red: in the Evercrown the ember ramp belongs to
                # what hurts (bible 12.48).
                col = MEAT_SEAM_WARM if hash2(gx + gy, 0, MEAT_CELLS + 4) > 0.55 else MEAT_SEAM_COOL
            elif edge < 2.0 * D and y < py:
                col = MEAT_RIM   # the lit upper rim of the cell, in the pores' light
            else:
                col = f"{ramp}-{shade}"
            if d1 < 1.0 * D and hash2(gx, gy, seed + 6) > pore:
                col = "sky-6"
            img.putpixel((ox + x, oy + y), c(col))


def paint_spring(img, ox, oy, seed, ramp):
    """The Sunken Spring: the dwarves' aqueduct masonry, dressed travertine
    ashlar laid in a broken bond, the spring's blue-green mineral bleeding down
    from the joints.

    Ashlar, not strata (design bible 12.39, pass 548). The older painter laid two
    wavy strata per tile at the same heights in every tile, the layers alternating
    in value, so a pillar read as continuous horizontal stripes: "striped
    wallpaper" (independent grade, pass 545). Now:

    - two courses per tile (``SPRING_COURSE``, 8 world px), so the courses meet
      the tiles above and below;
    - one or two head joints per course (``spring_joints``), at an x keyed to the
      seed and the course, so across the scattered variants the blocks run 6 to
      24 world px long and no joint lines up down a pillar;
    - every block is one body value with a lit top, a lit left edge and a shadow
      before the next joint (light from the upper left), so the wall has depth
      without a second body value to band;
    - travertine pores: a short horizontal void in some courses;
    - mineral drips: a run of the spring's stain hangs down from a joint here and
      there, the only vertical marks besides the joints.

    Everything is a run at least one world pixel thick, so the fill stays calm
    (12.28). The tile wraps on itself sideways: its joints are placed modulo the
    tile width and
    every block carries the same body value."""
    ch = SPRING_COURSE * D
    body, lit, shade, joint = f"{ramp}-4", f"{ramp}-5", f"{ramp}-3", f"{ramp}-1"
    for course in range(T // ch):
        y0 = course * ch
        joints = spring_joints(seed, course)
        for ly in range(ch):
            for x in range(T):
                lx = min((x - j) % T for j in joints)          # 0 at a joint
                rx = min((j - x - 1) % T for j in joints)      # 0 just before one
                if ly >= ch - D or lx < D:
                    col = joint                               # bed and head joints
                elif ly < D or lx < 2 * D:
                    col = lit                                 # lit top and left
                elif rx < D or ly >= ch - 2 * D:
                    col = shade                               # shadow before a joint
                else:
                    col = body
                img.putpixel((ox + x, oy + y0 + ly), c(col))
        j = joints[0]
        if spring_calm(seed):
            continue
        # A travertine pore: a long horizontal void inside a block.
        if hash2(seed, course, 52) > 0.4:
            plen = (2 + int(hash2(seed, course, 53) * 3)) * D
            py = y0 + (3 + int(hash2(seed, course, 54) * 2)) * D
            px0 = j + 3 * D + int(hash2(seed, course, 55) * 4) * D
            if all((jj - px0) % T >= plen + 2 * D for jj in joints):
                for x in range(px0, px0 + plen):
                    for dy in range(D):
                        img.putpixel((ox + x % T, oy + py + dy), c(shade))
        # A mineral drip hanging from the bed joint above this course.
        if hash2(seed, course, 56) > 0.7:
            dx = j + 4 * D + int(hash2(seed, course, 57) * (T - 9 * D)) // D * D
            dlen = (2 + int(hash2(seed, course, 58) * 4)) * D
            for y in range(y0, min(y0 + dlen, y0 + ch - D)):
                for k in range(D):
                    img.putpixel((ox + (dx + k) % T, oy + y), c("sky-3" if y < y0 + D else "moss-3"))
    spring_wear(img, ox, oy, seed, ramp)


# Wear on the Sunken Spring's ashlar (design bible 12.55, pass 568). The pass 565
# grade: "brick repeats uniformly with no edge wear or moss". Only tiles that have
# variants carry a mark (12.47): the scattered field variants, and the row-8
# variant of each wall face (12.53), so nothing repeats down a pier.
# - A chipped arris: the lit corner of one block, at its head joint, broken away.
# - A hairline crack, as in the other masonry (FIELD_CRACK).
# - Moss in a bed joint: a clump a few world pixels long, creeping up over the
#   block's shadow and hanging a pixel or two below. On two of the three surface
#   variants and both face variants; the darkened tiers grow none (12.47).
SPRING_CHIP = 0.45
SPRING_FACE_SEEDS = (81, 82)
# The surface field's three variants (row 7, cols 0 to 2): the only field tiles
# that crack. The darkened tiers (row 6's interiors, row 7's MID and DEEP
# variants, row 9's blends) are calm (design bible 12.181, pass 704): no pore, no
# drip, no crack. With two to four tiles a tier, every mark there came back every
# other tile, and a deep wall read as a grid of the same crack, dash and drip
# ("the source hall's noisy brick", independent grade, pass 700).
SPRING_SURFACE_SEEDS = SURFACE_VARIANT_SEEDS
SPRING_MOSS_SEEDS = (201, 203) + SPRING_FACE_SEEDS
SPRING_MOSS = "moss"


def spring_wear(img, ox, oy, seed, ramp):
    if seed < INTERIOR_SEED and seed not in SPRING_FACE_SEEDS:
        return
    W = T // D  # the tile in world pixels

    def wp(wx, wy, name):
        if 0 <= wy < W:
            for dy in range(D):
                for dx in range(D):
                    img.putpixel((ox + (wx * D + dx) % T, oy + wy * D + dy), c(name))

    if hash2(seed, 0, 71) > SPRING_CHIP:
        course = int(hash2(seed, 1, 71) * (W // SPRING_COURSE))
        j = spring_joints(seed, course)[0] // D
        n = 2 + int(hash2(seed, 2, 71) * 2)                      # 2 or 3 world px
        for wy in range(n):
            for wx in range(n - wy):
                wp(j + 1 + wx, course * SPRING_COURSE + wy, f"{ramp}-1")
        # The broken face under the chip catches a little shade.
        for wx in range(n):
            wp(j + 1 + wx, course * SPRING_COURSE + n - wx, f"{ramp}-3")
    if seed in SPRING_SURFACE_SEEDS and hash2(seed, 0, 31) > FIELD_CRACK:
        crack(img, ox, oy, seed, 0, c(f"{ramp}-1"))
    if seed in SPRING_MOSS_SEEDS:
        n = 4 + int(hash2(seed, 1, 72) * 4)                      # 4 to 7 world px
        mx = 2 + int(hash2(seed, 2, 72) * (W - n - 4))
        bed = SPRING_COURSE - 1 if hash2(seed, 3, 72) > 0.5 else 2 * SPRING_COURSE - 1
        for i in range(n):
            wp(mx + i, bed, f"{SPRING_MOSS}-3")
            if 0 < i < n - 1 and hash2(seed, i, 73) > 0.35:
                wp(mx + i, bed - 1, f"{SPRING_MOSS}-4")
            drop = int(hash2(seed, i, 74) * 3)                    # 0 to 2 world px
            for k in range(drop):
                wp(mx + i, bed + 1 + k, f"{SPRING_MOSS}-{2 if k == drop - 1 else 3}")


SPRING_COURSE = 8


def spring_calm(seed):
    """True for a darkened field tile of the Sunken Spring (a deep tier or a
    blend): it carries its joints, lit edges and chips, and no other mark."""
    return seed >= INTERIOR_SEED and seed not in SPRING_SURFACE_SEEDS


def spring_joints(seed, course):
    """The head joints of one course of ``paint_spring``, in render px: one at a
    seeded x 4 to 12 world px in, and in about a third of courses a second one,
    also 4 to 12 in and at least 6 from the first, so blocks run 6 to 24 world px
    long across the scattered variants and no sliver forms at a tile seam (the
    nearest two joints across a seam are 8 world px apart)."""
    j = 4 + int(hash2(seed, course, 51) * 9)               # 4..12 world px
    joints = [j * D]
    pair = [v for v in range(4, 13) if abs(v - j) >= 6]
    if pair and hash2(seed, course, 59) > 0.66:
        joints.append(pair[int(hash2(seed, course, 60) * len(pair))] * D)
    return joints


def crystal_vein(img, ox, oy, seed):
    """Vorrhallow: a vein of stillglass, a jagged run of shards up through the
    joints. Only on tiles with an open face, so the solid fill doesn't repeat it."""
    if hash2(seed, 3, 41) <= 0.6:
        return
    x, y = int(hash2(seed, 1, 42) * (T - 10)) + 5, T - 2
    for step in range(int(T * 0.6)):
        for k in range(-1, 2):
            if 0 <= x + k < T and 0 <= y < T:
                img.putpixel((ox + x + k, oy + y), c("crystal-4" if k else "crystal-6"))
        y -= 1
        x += 1 if hash2(seed, step, 43) > 0.65 else (-1 if hash2(seed, step, 44) > 0.65 else 0)
        x = max(1, min(T - 2, x))


# The Heartwood's shared grain (12.126): streaks as (x, y, length, widest, lean)
# in world cells of the 16-cell tile. They wrap over the tile's edges, so the
# grain runs on from a tile into the ones beside and below it. Uneven on purpose.
WOOD_GRAIN = ((1, 3, 13, 2, 1), (6, 11, 10, 1, -1), (9, 0, 14, 2, 1), (13, 8, 11, 2, -1), (4, 14, 8, 1, 1),
              (15, 6, 12, 2, 1), (0, 12, 9, 1, -1))
WOOD_SEED_LENSES = 3   # streaks of a tile's own, inside it


def wood_lens_cells(lens):
    """The world cells of one grain streak: (x, y, w) for each row, where the
    streak covers columns x .. x + w - 1. A streak tapers from a point at each
    end to its widest at the middle and leans one cell over its length."""
    x0, y0, length, widest, lean = lens
    rows = []
    for k in range(length):
        t = (k + 0.5) / length
        w = max(1, round(widest * math.sin(math.pi * t)))
        x = x0 + round(lean * t) - (w - 1) // 2
        rows.append((x, y0 + k, w))
    return rows


def wood_seed_lenses(seed):
    """The tile's own streaks: they stay inside the tile, so they meet no seam."""
    lenses = []
    for i in range(WOOD_SEED_LENSES):
        length = 5 + int(hash2(seed, i, 31) * 7)
        widest = 1 + int(hash2(seed, i, 32) * 2)
        x0 = 2 + int(hash2(seed, i, 33) * (T // D - 5))
        y0 = 1 + int(hash2(seed, i, 34) * (T // D - length - 1))
        lean = 1 if hash2(seed, i, 35) > 0.5 else -1
        lenses.append((x0, y0, length, widest, lean))
    return lenses


def wood_strand_starts(row=None):
    """The render columns where a grain streak of the shared layout reaches a
    world row (a trim lip is notched there). ``row`` defaults to the row just
    under the floor trim."""
    row = (COURSE_TOP + 3) if row is None else row
    out = []
    for lens in WOOD_GRAIN:
        for x, y, w in wood_lens_cells(lens):
            if y % (T // D) == row:
                out.append((x % (T // D)) * D)
    return sorted(set(out))


def paint_wood(img, ox, oy, seed, ramp, lo=1):
    """Living wood: one body value cut by grain streaks a shade darker that
    taper at both ends and stop, a lit west edge on the odd streak, and the
    rare knot.

    Calm fill (design bible 12.28, pass 534) and no barcode (12.126, pass 650):
    the face was strands of two values from the top of a wall to its foot, a
    stripe on a fixed beat that the grade of pass 645 read as "barcode stripes".
    A streak now runs 5 to 14 world pixels and ends; the shared streaks
    (WOOD_GRAIN) wrap over the tile's edges so the grain runs on across every
    seam, and the tile's own (wood_seed_lenses) stay inside it."""
    W = T // D
    body, grain, lit = lo + 1, lo, lo + 2

    def put(wx, wy, step):
        for dy in range(D):
            for dx in range(D):
                img.putpixel((ox + (wx % W) * D + dx, oy + (wy % W) * D + dy), c(f"{ramp}-{step}"))

    for y in range(W):
        for x in range(W):
            put(x, y, body)
    lenses = list(WOOD_GRAIN) + wood_seed_lenses(seed)
    for i, lens in enumerate(lenses):
        rows = wood_lens_cells(lens)
        # Only a tile's own streaks catch the light: a shared one crosses a seam,
        # where the next tile's seed would cut its lit edge off. One a tile at least.
        shine = i >= len(WOOD_GRAIN) and (hash2(seed, i, 36) > 0.6 or i == len(WOOD_GRAIN))
        for k, (x, y, w) in enumerate(rows):
            for dx in range(w):
                put(x + dx, y, grain)
            if shine and 0 < k < len(rows) - 1 and w >= 2:
                put(x - 1, y, lit)         # the light, from the upper left
    if hash2(seed, 7, 3) > 0.92:  # rare: the few interior tiles repeat a lot
        # A knot: a dark eye in a lighter ring of grain.
        kx, ky = 8 + int(hash2(seed, 1, 5) * 14), 8 + int(hash2(seed, 2, 5) * 14)
        for dy in range(-3, 4):
            for dx in range(-2, 3):
                r = (dx / 2.5) ** 2 + (dy / 3.5) ** 2
                if r <= 1.0:
                    col = f"{ramp}-{lo - 1}" if r < 0.35 else (f"{ramp}-{lo + 2}" if dx < 0 or dy < 0 else f"{ramp}-{lo}")
                    img.putpixel((ox + kx + dx, oy + ky + dy), c(col))


def paint_limb(img, ox, oy, seed, ramp):
    """A drowned limb of the Tree: pale, fog-bleached grain like old bone, wet dark
    streaks running down it, and patches of grey-green lichen."""
    paint_wood(img, ox, oy, seed, ramp)
    for x in range(T):
        if hash2(x // 2, 9, seed) > 0.95:
            # A wet streak, darker where the water gathers at its foot.
            y0 = int(hash2(x, 10, seed) * T * 0.5)
            for y in range(y0, min(T, y0 + 6 * D + int(hash2(x, 11, seed) * 8 * D))):
                img.putpixel((ox + x, oy + y), c(f"{ramp}-1"))
    for k in range(3):
        if hash2(seed, k, 12) > 0.55:
            cx, cy = int(hash2(seed, k, 13) * (T - 6)) + 3, int(hash2(seed, k, 14) * (T - 6)) + 3
            for dy in range(-2, 3):
                for dx in range(-3, 4):
                    if abs(dx) + abs(dy) <= 3:
                        img.putpixel((ox + cx + dx, oy + cy + dy), c("leaf-1" if dy > 0 else "leaf-2"))


# The High Boughs' bark (design bible 12.92, pass 615). The boughs shared the
# Heartwood's strands two shades up: columns of two values from the top of a
# wall to its foot, which the independent grade read as "flat vertical brown
# stripes" (pass 610). A bough's bark is now plates of one body value, cut by
# dark furrows that fork and join, and no furrow runs straight for longer than a
# plate. A plate is the ground nearest one of BOUGH_PLATES' points (a step across
# counts BOUGH_STRETCH times a step down, so a plate is tall). The points are
# uneven on purpose: evenly spread they made a honeycomb. The layout is the same
# in every tile and wraps at its edges, so a plate runs on across every seam;
# the seed varies only the marks laid on the plates (a check, a lit edge, a
# sprig), which cannot show at a seam.
BOUGH_PLATES = ((11, 18), (2, 18), (5, 0), (23, 15), (31, 9), (19, 19))
BOUGH_STRETCH = 2.5   # a step across a plate counts as this many steps down it
BOUGH_CHECK = 0.75    # a plate carries a check above this
BOUGH_LIT = 0.55      # a plate's west edge is lit above this


def bough_plate(x, y):
    """The plate of BOUGH_PLATES a tile's pixel lies on (the layout wraps)."""
    best, at = None, 0
    for i, (px, py) in enumerate(BOUGH_PLATES):
        dx = min((x - px) % T, (px - x) % T) * BOUGH_STRETCH
        dy = min((y - py) % T, (py - y) % T)
        d = dx * dx + dy * dy
        if best is None or d < best:
            best, at = d, i
    return at


def bough_furrow(x, y):
    """True where a furrow runs: the pixel east, south or south-east is another
    plate's. The diagonal keeps a slanted furrow one joined line: without it a
    furrow that steps a pixel a row is a string of pixels touching at corners."""
    here = bough_plate(x, y)
    return any(bough_plate((x + dx) % T, (y + dy) % T) != here for dx, dy in ((1, 0), (0, 1), (1, 1)))


def paint_bough(img, ox, oy, seed, ramp, lo=3):
    """A sunlit bough high in the canopy: plates of bark two shades lighter
    than the Heartwood's wood, and the odd sprig of young leaves.

    Calm fill (design bible 12.28 and 12.45): a plate is one flat value, the
    furrows are one pixel wide and every mark on a plate is a line. The first
    face drew a sine grain down every column ("striped dirt", pass 550); the
    second shared paint_wood's strands ("vertical brown stripes", pass 610)."""
    for y in range(T):
        for x in range(T):
            col = lo - 1 if bough_furrow(x, y) else lo + 1
            img.putpixel((ox + x, oy + y), c(f"{ramp}-{col}"))
    for i, (px, py) in enumerate(BOUGH_PLATES):
        # A check: a short crack down the middle of a plate.
        if hash2(seed, i, 24) > BOUGH_CHECK:
            cx = px + int(hash2(seed, i, 25) * 5) - 2
            y0 = py - 5 + int(hash2(seed, i, 26) * 4)
            for y in range(y0, y0 + 4 + int(hash2(seed, i, 27) * 5)):
                if bough_plate(cx % T, y % T) == i and not bough_furrow(cx % T, y % T):
                    img.putpixel((ox + cx % T, oy + y % T), c(f"{ramp}-{lo - 1}"))
        # A lit edge: the plate's west side catches the sun for a few pixels.
        if hash2(seed, i, 28) > BOUGH_LIT:
            y0 = py - 4 + int(hash2(seed, i, 29) * 4)
            for y in range(y0, y0 + 4 + int(hash2(seed, i, 30) * 4)):
                for x in range(px - T // 2, px):
                    if bough_plate(x % T, y % T) == i and not bough_furrow(x % T, y % T):
                        img.putpixel((ox + x % T, oy + y % T), c(f"{ramp}-{lo + 2}"))
                        break
    for k in range(2):
        if hash2(seed, k, 21) > 0.6:
            # A sprig: a short stem and two bright leaves.
            cx, cy = int(hash2(seed, k, 22) * (T - 8)) + 4, int(hash2(seed, k, 23) * (T - 8)) + 4
            for dy in range(4):
                img.putpixel((ox + cx, oy + cy + dy), c("leaf-3"))
            for dx, dy in [(-1, 0), (-2, 0), (-2, -1), (1, 1), (2, 1), (2, 0)]:
                img.putpixel((ox + cx + dx, oy + cy + dy), c("leaf-5" if dy < 1 else "leaf-4"))


def cap_moss(img, ox, oy, seed, x0, x1, light="leaf", glow=None, top=5, sculpt=False):
    """A ragged cap of moss over the top edge: blades of uneven height whose
    tips catch the light, a body that deepens shade by shade into a dark root
    line where it meets the ground, and a per-tile value shift so a run of
    ground tiles never paints one flat bright band.

    ``sculpt`` (pass 520, the procedural flat-tile zones heartwood and haar):
    carves a dip of a world pixel between tufts so a run of ledge tops reads as
    an uneven mossy crown rather than one razor-straight shelf, and runs the
    upper fringe a shade deeper so the bright grass trim reads as a shaded lip
    closer to the dressed-stone zones (the pass-515 "flat cartoon tile-grass
    with straight-shelf platform tops" zone-cohesion defect)."""
    def shade(k):
        return c(f"{light}-{max(0, top - k)}")
    # A per-tile value shift (lush / normal / sparse patches) breaks the uniform
    # stripe that read as a single bright fringe across a whole floor: about half
    # the tiles sit a shade deeper and a fifth two shades deeper.
    t = hash2(seed, 0, 44)
    tilt = 2 if t > 0.80 else 1 if t > 0.45 else 0
    for x in range(x0, x1):
        depth = 6 + (2 if hash2(x // 2, 0, seed) > 0.55 else 0) + (1 if hash2(x, 5, seed) > 0.85 else 0)
        blade = 1 if hash2(x, 6, seed) > 0.7 else 0
        # Only taller, lit blades catch the brightest shade on their very tip.
        tip_lit = blade and hash2(x, 8, seed) > 0.5
        col_jit = 1 if hash2(x, 4, seed) > 0.78 else 0  # the odd deeper blade
        # A sculpted crown dips one world pixel between tufts, in clumps of a few
        # columns; tall blades keep their full height and stand proud of the dips.
        # A muted upper fringe pulls the neon grass toward a dressed, shaded lip.
        crown = 1 if (sculpt and not blade and hash2(x // 3, 2, seed) > 0.5) else 0
        mute = 1 if sculpt else 0
        for y in range(depth):
            if y < crown:
                img.putpixel((ox + x, oy + y), CLEAR)  # carve the dip in the silhouette
                continue
            if y == 0 and blade == 0 and hash2(x, 7, seed) > 0.6:
                continue  # a ragged top
            if y == 0 and tip_lit:
                k = 0               # a lit tip, the only truly bright pixels
            elif y <= 1:
                k = 1 + mute        # upper blade
            elif y < depth - 3:
                k = (2 if (x + y) % 4 else 1) + mute   # mid body, mostly a shade down
            elif y < depth - 1:
                k = 3               # lower body, in shadow
            else:
                k = 4               # a dark root line into the soil
            img.putpixel((ox + x, oy + y), shade(k + tilt + col_jit))
        if glow and hash2(x // 2, 3, seed) > 0.88:
            img.putpixel((ox + x, oy + depth), c(glow))
            if x % 2 == 0:
                img.putpixel((ox + x, oy + depth + 1), c(glow, 160))


def cap_stone(img, ox, oy, seed, x0, x1, ramp="stone"):
    """A dressed stone lip: bright rim, a mid band, then a shadow line, a few moss tufts."""
    for x in range(x0, x1):
        for y, col in enumerate([f"{ramp}-6", f"{ramp}-6", f"{ramp}-5", f"{ramp}-4", f"{ramp}-2", f"{ramp}-1"]):
            img.putpixel((ox + x, oy + y), c(col))
        if hash2(x // 3, 9, seed) > 0.8:
            img.putpixel((ox + x, oy), c("leaf-5" if x % 2 else "leaf-4"))
            img.putpixel((ox + x, oy + 1), c("leaf-4"))
            img.putpixel((ox + x, oy + 2), c("leaf-3"))


def paint_plates(img, ox, oy, seed, ramp):
    """Dwarven iron: one square plate of 16x16 world pixels to a tile (PLATE,
    design bible 12.54), bevelled and lit from the top left, a dim rivet at each
    corner, and rust bleeding down from the odd rivet. Every plate has one body
    value; the odd one is worn, pitted with the shade below (WORN_PLATE).

    A tile in ``PLATE_WIDE_SEEDS`` has no seam, bevel or rivets on its west side
    (design bible 12.70): the sheet of the tile to its west runs on through it.
    The factory scatters these among the others, so a course of plates is made
    of sheets one, two and three tiles long, with no joint on a fixed beat."""
    pw = PLATE * D
    wide = seed in PLATE_WIDE_SEEDS
    for y in range(T):
        for x in range(T):
            px, py = x // pw, y // pw
            lx, ly = x % pw, y % pw
            worn = hash2(px + ox // T * 2, py + oy // T * 2, seed) > WORN_PLATE
            shade = 3
            if ly == 0 or (lx == 0 and not wide):
                col = f"{ramp}-1"
            elif ly == 1 or (lx == 1 and not wide):
                col = f"{ramp}-{shade + 1}"
            elif lx == pw - 1 or ly == pw - 1:
                col = f"{ramp}-{shade - 1}"
            else:
                col = f"{ramp}-{shade}"
                # Brushed grain across the plate.
                if (y * 7 + x // 5) % 13 == 0:
                    col = f"{ramp}-{shade + 1}"
                elif hash2(x // D, y // D, seed + 2) > (PLATE_PITTED if worn else 0.96):
                    col = f"{ramp}-{shade - 1}"
            img.putpixel((ox + x, oy + y), c(col))
    for py in range(T // pw):
        for px in range(T // pw):
            for rx, ry in [(3, 3), (pw - 4, 3), (3, pw - 4), (pw - 4, pw - 4)]:
                if wide and rx == 3:
                    continue  # no joint here, so nothing to rivet
                x, y = px * pw + rx, py * pw + ry
                img.putpixel((ox + x, oy + y), c(f"{ramp}-{PLATE_RIVET}"))
                img.putpixel((ox + x + 1, oy + y + 1), c(f"{ramp}-1"))
                if hash2(x, y, seed + 5) > PLATE_RUST:
                    # A rust streak running down from the rivet.
                    for k in range(2, 2 + int(hash2(x, y, seed + 6) * 9)):
                        if y + k < T and (x, y + k) != (x, py * pw + pw - 1):
                            img.putpixel((ox + x, oy + y + k), c("bark-2" if k % 3 else "bark-3"))


def cap_girder(img, ox, oy, seed, x0, x1, ramp="stone"):
    """An iron girder along the top: a lit rim, a riveted web, a shadow, and rust."""
    rows = [f"{ramp}-6", f"{ramp}-5", f"{ramp}-4", f"{ramp}-3", f"{ramp}-3", f"{ramp}-2", "night-0", f"{ramp}-1"]
    for x in range(x0, x1):
        for y, col in enumerate(rows):
            if 2 <= y <= 4 and hash2(x, y, seed + 8) > 0.9:
                col = "bark-3"
            img.putpixel((ox + x, oy + y), c(col))
        if x % 8 == 4:
            img.putpixel((ox + x, oy + 3), c(f"{ramp}-7"))
            img.putpixel((ox + x + 1 if x + 1 < x1 else ox + x, oy + 4), c(f"{ramp}-1"))


ZONES = {
    "gym": {"painter": paint_bricks, "ramp": "stone", "cap": "moss", "light": "leaf", "glow": None,
            "under": "stone-1", "outline": "night-0"},
    "hearthroot": {"painter": paint_bricks, "ramp": "stone", "cap": "stone", "light": "leaf", "glow": None,
              "under": "stone-1", "outline": "night-0"},
    "heartwood": {"painter": paint_wood, "ramp": "bark", "cap": "moss", "light": "leaf", "glow": "sky-6", "cap_top": 4,
              "under": "bark-1", "outline": "night-0", "cap_sculpt": True},
    "tower": {"painter": paint_plates, "ramp": "stone", "cap": "girder", "light": "leaf", "glow": None,
              "under": "night-1", "outline": "night-0"},
    # haar and sunken play-field tiles warm from the cool "stone" lavender to the
    # warm "umber" ramp (pass 524). The independent grade (pass 505) read these two
    # murkiest zones as a low-contrast grey-green / grey-teal where the standable
    # geometry merged into the cool backdrop and mist. Pass 513 receded the mist;
    # this separates the play field by HUE: both painters already describe a warm
    # material (paint_limb "old bone", paint_spring "pale limestone"), so the warm
    # umber body reads as lit bone / travertine against each zone's cool backdrop,
    # while the mist, backdrop masonry, cool night outline/shadow (night-0/night-1)
    # and the moss/sky caps stay cool — a temperature split the eye reads instantly.
    "haar": {"painter": paint_limb, "ramp": "umber", "cap": "moss", "light": "leaf", "glow": "gold-5", "cap_top": 3,
             "under": "night-1", "outline": "night-0", "cap_sculpt": True},
    "boughs": {"painter": paint_bough, "ramp": "bark", "cap": "moss", "light": "leaf", "glow": None, "cap_top": 6,
                 "under": "bark-2", "outline": "night-0"},
    "vorrhallow": {"painter": paint_drowned, "ramp": "stone", "cap": "moss", "light": "sky", "glow": "crystal-6", "cap_top": 4,
                 "under": "night-1", "outline": "night-0"},
    "evercrown": {"painter": paint_meteor, "ramp": "night", "cap": "moss", "light": "crystal", "glow": "sky-6", "cap_top": 4,
              "under": "night-0", "outline": "night-0"},
    "sunken": {"painter": paint_spring, "ramp": "umber", "cap": "moss", "light": "sky", "glow": "sky-6", "cap_top": 3,
               "under": "night-1", "outline": "night-0"},  # warm limestone, pass 524 (see haar)
    # The Inner Rings' inner rings (pass 113): pale grey blocks with no moss and
    # no warmth, a place made of nothing but footholds.
    "trials": {"painter": paint_bricks, "ramp": "stone", "cap": "stone", "light": "stone", "glow": None,
               "under": "night-1", "outline": "night-0"},
    "spires": {"painter": paint_shrine, "ramp": "stone", "cap": "moss", "light": "moss", "glow": "gold-6", "cap_top": 4,
                 "under": "night-1", "outline": "night-0"},
}


def paint_tile(img, ox, oy, mask, zone, seed):
    global BRICK_MOSS
    z = ZONES[zone]
    BRICK_MOSS = z["cap"] == "moss"  # the Inner Rings grow nothing (pass 113)
    z["painter"](img, ox, oy, seed, z["ramp"])
    if zone == "vorrhallow" and (mask & (N | E | S | W)) != (N | E | S | W):
        crystal_vein(img, ox, oy, seed)
    ramp = z["ramp"]
    out = c(z["outline"])
    # Sides: a dark outline one world pixel thick, then a soft shade.
    if not mask & W:
        for y in range(T):
            for k in range(D):
                img.putpixel((ox + k, oy + y), out)
            img.putpixel((ox + D, oy + y), c(f"{ramp}-1"))
            if hash2(0, y // 3, seed) > 0.5:
                img.putpixel((ox + D + 1, oy + y), c(f"{ramp}-1"))
    if not mask & E:
        for y in range(T):
            for k in range(D):
                img.putpixel((ox + T - 1 - k, oy + y), out)
            img.putpixel((ox + T - 1 - D, oy + y), c(f"{ramp}-1"))
            if hash2(1, y // 3, seed) > 0.5:
                img.putpixel((ox + T - 2 - D, oy + y), c(f"{ramp}-1"))
    # Underside: outline, a dark lip, and the odd hanging root tip.
    if not mask & S:
        for x in range(T):
            for k in range(D):
                img.putpixel((ox + x, oy + T - 1 - k), out)
            img.putpixel((ox + x, oy + T - 1 - D), c(z["under"]))
            img.putpixel((ox + x, oy + T - 2 - D), c(z["under"]))
        for x in range(2, T - 2):
            if hash2(x, 11, seed) > 0.93:
                img.putpixel((ox + x, oy + T - 1), c(z["under"]))
        if mask & N:  # a ceiling, not a ledge one tile thick: its soffit
            soffit(img, ox, oy, seed, 0 if mask & W else D + 2, T if mask & E else T - D - 2, zone, ramp)
    # Top: the zone's cap.
    if not mask & N:
        x0 = 0 if mask & W else D
        x1 = T if mask & E else T - D
        if z["cap"] == "moss":
            cap_moss(img, ox, oy, seed, x0, x1, z["light"], z["glow"], z.get("cap_top", 5),
                     z.get("cap_sculpt", False))
        elif z["cap"] == "girder":
            cap_girder(img, ox, oy, seed, x0, x1, ramp)
        else:
            cap_stone(img, ox, oy, seed, x0, x1, ramp)
        floor_trim(img, ox, oy, seed, x0, x1, zone, ramp)
    else:
        footing(img, ox, oy, seed, mask, zone, ramp)
    # Inner corners: a dark notch where two solid sides meet an open diagonal.
    for bit, a, b, px, py in [(NE, N, E, T - D, 0), (SE, S, E, T - D, T - D), (SW, S, W, 0, T - D), (NW, N, W, 0, 0)]:
        if mask & a and mask & b and not mask & bit:
            for dy in range(D):
                for dx in range(D):
                    img.putpixel((ox + px + dx, oy + py + dy), out)
            nx = px - 1 if px else px + D
            ny = py - 1 if py else py + D
            for k in range(D):
                img.putpixel((ox + nx, oy + py + k), c(f"{ramp}-1"))
                img.putpixel((ox + px + k, oy + ny), c(f"{ramp}-1"))
    # Outer corners: round them off (a 2x2 notch and its diagonal neighbours).
    for a, b, px, py, sx, sy in [(N, W, 0, 0, 1, 1), (N, E, T - 1, 0, -1, 1), (S, W, 0, T - 1, 1, -1), (S, E, T - 1, T - 1, -1, -1)]:
        if not mask & a and not mask & b:
            for dx, dy in [(0, 0), (1, 0), (0, 1), (1, 1), (2, 0), (0, 2)]:
                img.putpixel((ox + px + sx * dx, oy + py + sy * dy), CLEAR)
            img.putpixel((ox + px + sx * 2, oy + py + sy * 1), out)
            img.putpixel((ox + px + sx * 1, oy + py + sy * 2), out)
            img.putpixel((ox + px + sx * 3, oy + py), out)
            img.putpixel((ox + px, oy + py + sy * 3), out)


def darken(img, ox, oy, steps):
    """Shifts every pixel of a tile `steps` shades down its palette ramp."""
    names = {v[:3]: k for k, v in PAL.items()}
    for y in range(T):
        for x in range(T):
            px = img.getpixel((ox + x, oy + y))
            name = names.get(px[:3])
            if name is None or px[3] == 0:
                continue
            ramp, i = name.rsplit("-", 1)
            j = int(i) - steps
            img.putpixel((ox + x, oy + y), c("night-0") if j < 0 else c(f"{ramp}-{j}"))


# Per-zone one-way plank material and fastener accent (design bible 12.20, pass
# 521). The plank used one hardcoded `bark` board with a stubby bracket in every
# zone, so the independent grade read it as a copy-pasted prototyping block that
# floats with nothing holding it up. Each zone now carries its own board tone,
# fastener colour and support tone, so a run of ledges no longer looks identical
# from zone to zone, and the stub becomes a drawn trestle so the ledge reads as
# built. `metal` gives the board a brighter catch-light (the iron Tower). The
# families: warm wood (gym, heartwood, boughs), grey driftwood (haar, sunken),
# pale stone (vorrhallow, trials, tower), dry timber (spires), and a grown
# shelf (evercrown, 12.34: paint_grown_shelf). hearthroot's plank is PixelLab art (pixellab_tileset.atlas) and
# does not use this painter.
PLANK = {
    "gym": {"wood": "bark", "nail": "stone-5", "strut": "bark"},
    # The Heartwood's boards are old grey timber, not the town's fresh bark (pass 637).
    "heartwood": {"wood": "moss", "nail": "gold-4", "strut": "moss", "under": "pole"},
    "boughs": {"wood": "bark", "nail": "leaf-5", "strut": "bark", "under": "limb"},
    "haar": {"wood": "umber", "nail": "ash-4", "strut": "umber", "under": "batten"},
    "sunken": {"wood": "umber", "nail": "sky-5", "strut": "umber", "under": "crust"},
    "vorrhallow": {"wood": "ash", "nail": "crystal-5", "strut": "ash", "under": "corbel"},
    "trials": {"wood": "ash", "nail": "ash-5", "strut": "ash", "under": "coffer"},
    "spires": {"wood": "ochre", "nail": "gold-5", "strut": "umber", "under": "dentil"},
    "tower": {"wood": "ash", "nail": "sky-5", "strut": "ash", "under": "flange", "metal": True},
    "evercrown": {"wood": "night", "nail": "sky-6", "strut": "night", "grown": True},
    "hearthroot": {"wood": "bark", "nail": "gold-4", "strut": "bark"},
}


def paint_one_way(img, ox, oy, zone):
    """A plank on a trestle (design bible 12.20): 6 world pixels of board whose
    material and fastener accent are set per zone (PLANK), carried by what the zone
    builds with (UNDER) so the ledge reads as built, not floated. hearthroot's plank is
    PixelLab art and does not use this."""
    spec = PLANK.get(zone, PLANK["gym"])
    if spec.get("grown"):
        paint_grown_shelf(img, ox, oy, spec)
        return
    wood, nail, strut = spec["wood"], spec["nail"], spec["strut"]
    metal = spec.get("metal", False)
    period = 8 * D
    for x in range(T):
        for y in range(6 * D):
            if y < 2:
                col = f"{wood}-6" if metal else f"{wood}-5"
            elif y < 3:
                col = f"{wood}-4"
            elif y < 8:
                col = f"{wood}-3" if (x + y * 3) % 11 else f"{wood}-2"
            elif y < 10:
                col = f"{wood}-2"
            else:
                col = "night-0"
            # A dark groove every `period` so a run of boards reads as laid
            # planks, not one slab.
            if x % period == 0 and 2 <= y <= 9:
                col = f"{wood}-1"
            # Fastener heads flanking each groove, in the zone's accent.
            if x % period in (3, 12) and y == 4:
                col = nail
            img.putpixel((ox + x, oy + y), c(col))
    UNDER[spec.get("under", "trestle")](lambda x, y, col: img.putpixel((ox + x % T, oy + y), c(col)), strut, nail)


# What carries a plank, under its board (design bible 12.207, pass 785). The pass 780 grade named
# "the same trestles in every zone": one row of splayed legs hung under every board, recoloured. Each
# zone now builds its own, as it builds its decks and posts (PlankSupports). Every painter draws from
# UNDER_TOP down, in the zone's `strut` ramp with its `nail` accent, wraps at the tile's edge so a run
# is unbroken, and is uneven within the tile so a run is no row of matched teeth.
UNDER_TOP = 6 * D


def _under_trestle(put, strut, nail):
    """The carpenter's trestle: a post under each groove with two splayed legs (the gym)."""
    leg = 4 * D
    for gx in range(0, T, 8 * D):
        for x in (gx, gx + 1):
            for y in range(UNDER_TOP, UNDER_TOP + leg):
                put(x, y, f"{strut}-2")
        foot = UNDER_TOP + leg
        for k in range(leg):
            for sgn in (-1, 1):
                put(gx + (1 if sgn > 0 else 0) + sgn * k, foot + k - 1, "night-0" if k >= leg - 1 else f"{strut}-1")


def _under_pole(put, strut, nail):
    """A round pole lashed along the board, hung with moss (the Heartwood)."""
    for x in range(T):
        for y, col in enumerate((f"{strut}-3", f"{strut}-3", f"{strut}-2", f"{strut}-2", f"{strut}-1", "night-0")):
            put(x, UNDER_TOP + y, col)
    for x0 in (5, 20):  # two lashings of flax
        for x in range(x0, x0 + 4):
            for y in range(5):
                put(x, UNDER_TOP + y, "umber-4" if (x + y) % 3 == 0 else "umber-3" if y < 3 else "umber-2")
    for x, n in ((1, 4), (2, 7), (3, 5), (11, 3), (12, 9), (13, 11), (14, 6), (15, 3), (26, 5), (27, 8), (28, 4)):
        for k in range(n):
            put(x, UNDER_TOP + 5 + k, "leaf-2" if k < n // 2 else "leaf-1")


def _under_limb(put, strut, nail):
    """A bent limb grown along the board, in leaf (the High Boughs)."""
    for x in range(T):
        y0 = UNDER_TOP + 2 + round(2 * math.sin(math.tau * x / T))
        for y in range(UNDER_TOP, y0):
            put(x, y, "night-0")
        for k, col in enumerate((f"{strut}-3", f"{strut}-2", f"{strut}-2", f"{strut}-1", "night-0")):
            put(x, y0 + k, col)
    for lx, ly, d, big in ((4, 11, 1, 1), (13, 6, -1, 0), (22, 4, 1, 0), (27, 6, -1, 1)):
        # A leaf: broad and round, its spine lit, never a spike (thorns hurt).
        r = 3 if big else 2
        for dy in range(-r, r + 1):
            for dx in range(-r - 1, r + 2):
                if (dx / (r + 1)) ** 2 + (dy / r) ** 2 <= 1.0:
                    edge = ((dx + d) / (r + 1)) ** 2 + ((dy + 1) / r) ** 2 > 1.0
                    put(lx + dx, UNDER_TOP + ly + dy, "leaf-1" if edge else "leaf-3" if dy == -r + 1 else "leaf-2")


def _under_batten(put, strut, nail):
    """Two cross-timbers seen end on, one split, trailing weed (the Haar)."""
    for x0, w, h in ((3, 9, 8), (19, 8, 7)):
        for x in range(x0, x0 + w):
            for y in range(h):
                rim = x in (x0, x0 + w - 1) or y == h - 1
                put(x, UNDER_TOP + y, "night-0" if rim else f"{strut}-3" if y < 2 else f"{strut}-2")
        for x in range(x0 + 2, x0 + w - 2):  # the end grain's ring
            put(x, UNDER_TOP + h // 2, f"{strut}-1")
    for y in range(1, 6):  # the split
        put(24 + (y > 3), UNDER_TOP + y, "night-0")
    for x, n in ((4, 5), (5, 9), (6, 6), (10, 3), (21, 4), (25, 8), (26, 5)):
        for k in range(n):
            put(x + (k % 5 == 4), UNDER_TOP + 7 + k, "moss-3" if k < 2 else "moss-2" if k < n - 1 else "moss-1")


def _under_crust(put, strut, nail):
    """A beam crusted over by the spring's lime in rounded lobes (the Sunken Spring): blunt, a
    shade under the board and never a point, which would read as a spike."""
    drip = (4, 6, 8, 9, 10, 10, 10, 9, 7, 5, 4, 4, 5, 6, 6, 6, 5, 4, 5, 6, 7, 7, 8, 8, 8, 7, 6, 4, 3, 3, 3, 3)
    for x in range(T):
        n = drip[x]
        left = n > drip[x - 1]
        for y in range(n):
            col = f"{strut}-4" if left and y > 1 else f"{strut}-3" if y < n // 2 else f"{strut}-2"
            put(x, UNDER_TOP + y, f"{strut}-1" if y == 0 else col)
        put(x, UNDER_TOP + n, "night-0")
    for x in (5, 23):  # a bead of water under each long lobe
        put(x, UNDER_TOP + drip[x] - 1, nail)


def _under_corbel(put, strut, nail):
    """One stone corbel stepped back in three courses (Vorrhallow)."""
    for k, (x0, x1) in enumerate(((3, 29), (7, 25), (11, 21))):
        for x in range(x0, x1):
            for y in range(4):
                rim = x in (x0, x1 - 1) or y == 3
                put(x, UNDER_TOP + k * 4 + y, "night-0" if rim else f"{strut}-3" if y == 0 else f"{strut}-2")
    for x, y in ((15, 9), (16, 9), (15, 10), (16, 10)):  # a stud of stillglass in the lowest
        put(x, UNDER_TOP + y, nail if y == 9 else "crystal-3")


def _under_coffer(put, strut, nail):
    """A cut slab, its soffit sunk in one long panel (the Trials)."""
    for x in range(T):
        rim = x < 2 or x >= T - 2
        for y in range(9 if rim else 6):
            put(x, UNDER_TOP + y, f"{strut}-3" if y == 0 else f"{strut}-2")
        put(x, UNDER_TOP + (9 if rim else 6), "night-0")
    for x in range(6, T - 6):
        put(x, UNDER_TOP + 2, "night-0")
        put(x, UNDER_TOP + 3, f"{strut}-1")


def _under_dentil(put, strut, nail):
    """A cornice's teeth, one broken short and one gone (the Spires)."""
    for x in range(T):
        put(x, UNDER_TOP, "stone-3")
        put(x, UNDER_TOP + 1, "stone-1")
    for x0, h in ((1, 8), (9, 8), (17, 4)):
        for x in range(x0, x0 + 6):
            n = h - (x - x0) // 2 if h < 8 else h
            for y in range(n):
                rim = x == x0 + 5 or y == n - 1
                put(x, UNDER_TOP + 2 + y, "night-0" if rim else "stone-4" if x == x0 else "stone-3" if y < 3 else "stone-2")


def _under_flange(put, strut, nail):
    """An iron angle riveted along the board, with one gusset (the Tower)."""
    for x in range(T):
        for y, col in enumerate((f"{strut}-3", f"{strut}-2", f"{strut}-2", f"{strut}-2", f"{strut}-4", "night-0")):
            put(x, UNDER_TOP + y, col)
        if x % 8 == 4:
            put(x, UNDER_TOP + 2, nail)
    # Its foot is cut flat and broad: a point under a deck reads as a spike.
    for k in range(7):
        inset = max(0, k - 2)
        for x in range(8 + inset, 24 - inset):
            rim = x in (8 + inset, 23 - inset) or k == 6
            put(x, UNDER_TOP + 5 + k, "night-0" if rim else f"{strut}-2" if k < 5 else f"{strut}-1")


UNDER = {"trestle": _under_trestle, "pole": _under_pole, "limb": _under_limb, "batten": _under_batten,
         "crust": _under_crust, "corbel": _under_corbel, "coffer": _under_coffer, "dentil": _under_dentil,
         "flange": _under_flange}


# The Evercrown's shelf (design bible 12.34, pass 542). Its plank was a stillglass
# board in the hot crystal ramp, hung on crystal chains: the independent grade (pass
# 540) read it as a flat single-fill magenta prop. It is now grown from the zone's
# own matter: a row of rounded cell segments on the night ramp, lit from the upper
# left, with sinew (crystal-1, wine: bible 12.48) in the seams, a cyan pore in some segments, a thin
# crystal glaze only on the lit rim, a night-0 outline under the shadow side, and
# short tendrils hanging from its underside. Painted in whole world pixels.
SHELF_SEGS = (7, 9)     # world px per segment; they sum to the tile so runs tile seamlessly
SHELF_SEED = 542
SHELF_LIGHT = (-0.55, -0.6, 0.58)   # from the upper left, toward the viewer


def _shelf_px(img, ox, oy, wx, wy, col):
    for dy in range(D):
        for dx in range(D):
            img.putpixel((ox + wx * D + dx, oy + wy * D + dy), c(col))


def shelf_cells():
    """{(wx, wy): name} for one tile of the grown shelf, in world pixels."""
    ramp, pore = PLANK["evercrown"]["wood"], PLANK["evercrown"]["nail"]
    lx, ly, lz = SHELF_LIGHT
    ll = math.sqrt(lx * lx + ly * ly + lz * lz)
    out = {}
    body = set()
    W = T // D
    x0 = 0
    for seg, w in enumerate(SHELF_SEGS):
        # one lobe per segment, hanging under a continuous top: the shelf reads as
        # one grown ledge with a lumpy underside, not a string of beads
        cx, cy, rx, ry = x0 + (w - 1) / 2, 1.0, w / 2 + 0.4, 4.6
        for wx in range(x0, x0 + w):
            for wy in range(6):
                nx, ny = (wx - cx) / rx, (wy - cy) / ry
                if wy >= 2 and nx * nx + ny * ny > 1.0:
                    continue
                if wy == 0:
                    col = f"{ramp}-5"
                elif wy == 1:
                    col = f"{ramp}-4"
                else:
                    nz = math.sqrt(max(0.0, 1.0 - nx * nx - ny * ny))
                    lit = (nx * lx + max(ny, 0.0) * ly + nz * lz) / ll
                    col = f"{ramp}-{4 if lit > 0.7 else 3 if lit > 0.35 else 2}"
                out[(wx, wy)] = col
                body.add((wx, wy))
        # a short glaze of stillglass where the light first catches the lobe
        gx = x0 + max(1, w // 3)
        out[(gx, 0)] = "crystal-3"
        if w > 7:
            out[(gx + 1, 0)] = "crystal-3"
        # a cyan pore in the wide lobe only, so a run doesn't dot a regular row
        if w > 7:
            px = x0 + w // 2 + 1
            out[(px, 2)] = pore
            out[(px, 3)] = "sky-4"
        x0 += w
    # sinew in the notches between the lobes
    for wx in range(W):
        for wy in range(2, 5):
            if (wx, wy) not in body and (((wx - 1) % W, wy) in body or ((wx + 1) % W, wy) in body):
                out[(wx, wy)] = "crystal-1"  # wine, not red (bible 12.48)
    # selective outline: under the body and down its shaded right side only
    for (wx, wy) in list(body):
        below = (wx, wy + 1) in body
        right = ((wx + 1) % W, wy) in body
        if not below or (not right and wy >= 2):
            out[(wx, wy)] = "night-0"
    # one tendril per tile hangs from the wider lobe: a fleshy root that pales
    # toward its tip, with a bead of cyan sap on the longer ones
    x0 = SHELF_SEGS[0]
    w = SHELF_SEGS[1]
    wx = x0 + w // 2 - 1 + int(hash2(1, 0, SHELF_SEED + 1) * 3)
    top = max(y for (bx, y) in body if bx == wx) + 1
    n = 3 + int(hash2(1, 0, SHELF_SEED + 2) * 3)
    for i in range(n):
        out[(wx, top + i)] = f"{ramp}-2" if i < n - 1 else "crystal-2"
    out[(wx, top + n)] = "sky-4"
    # and a stub on the narrow lobe
    sx = 2
    stop = max(y for (bx, y) in body if bx == sx) + 1
    out[(sx, stop)] = f"{ramp}-2"
    out[(sx, stop + 1)] = "crystal-2"
    return out


def paint_grown_shelf(img, ox, oy, spec):
    for (wx, wy), col in shelf_cells().items():
        _shelf_px(img, ox, oy, wx, wy, col)


def paint_amber(img, ox, oy):
    for y in range(T):
        for x in range(T):
            col = "gold-3"
            if y < 2:
                col = "gold-5"
            elif y < 4:
                col = "gold-4"
            elif hash2(x, y, 41) > 0.95:
                col = "gold-2"
            elif (x + y * 2) % 23 == 0:
                col = "gold-4"
            img.putpixel((ox + x, oy + y), c(col))
    # Bubbles trapped in the amber, each with a highlight.
    for bx, by in [(8, 10), (22, 18), (14, 25)]:
        for dx, dy in [(0, 0), (1, 0), (0, 1), (1, 1)]:
            img.putpixel((ox + bx + dx, oy + by + dy), c("gold-5"))
        img.putpixel((ox + bx, oy + by), c("gold-7"))


def paint_slope(img, ox, oy, zone, rising_east, seed):
    """A 45-degree slope (design bible 6.1): the zone's capped ground tile,
    sheared down column by column so its cap runs along the diagonal. Solid
    below the diagonal, clear above; it meets ground on its high side and below."""
    tmp = Image.new("RGBA", (T, T), CLEAR)
    paint_tile(tmp, 0, 0, E | S | W | SE | SW, zone, seed)
    for x in range(T):
        drop = T - 1 - x if rising_east else x
        for y in range(T):
            sy = y - drop
            img.putpixel((ox + x, oy + y), tmp.getpixel((x, sy)) if sy >= 0 else CLEAR)
    # A dark outline one world pixel thick just above the cap, so the diagonal
    # reads against the sky the way a flat top's moss does.
    out = c(ZONES[zone]["outline"])
    for x in range(T):
        drop = T - 1 - x if rising_east else x
        for k in range(1, D):
            if drop - k >= 0:
                img.putpixel((ox + x, oy + drop - k), out)


def paint_under_slope(img, ox, oy, zone, rising_east, seed):
    """The cell under a slope (design bible 12.242): the zone's field tile with the
    rest of the slope's trim on it. The slope's own tile is sheared, so its line runs
    off the tile's foot halfway along; a level trim here (`footing`) drew every slope
    as a flight of stairs."""
    paint_tile(img, ox, oy, 255, zone, seed)
    line = Image.new("RGBA", (T, T), CLEAR)
    if not floor_trim(line, 0, 0, seed, 0, T, zone, ZONES[zone]["ramp"]):
        return
    for x in range(T):
        drop = T - 1 - x if rising_east else x
        for y in range(T):
            sy = y + T - drop
            if sy < T and line.getpixel((x, sy))[3]:
                img.putpixel((ox + x, oy + y), line.getpixel((x, sy)))


def paint_haunch(img, ox, oy, zone, west, seed):
    """A haunch (design bible 12.78): the ceiling's slope, where a vault curves
    down into its wall. The zone's ceiling tile (soffit and all), sheared up
    column by column so its underside runs along the diagonal: solid above it,
    clear below. ``west`` keeps the top-left half (a west wall meets the
    ceiling); otherwise the top-right half."""
    tmp = Image.new("RGBA", (T, T), CLEAR)
    paint_tile(tmp, 0, 0, EDGE_BOTTOM, zone, seed)
    for x in range(T):
        # How many pixels this column's underside rises from the tile's foot.
        rise = x if west else T - 1 - x
        for y in range(T):
            sy = y + rise
            img.putpixel((ox + x, oy + y), tmp.getpixel((x, sy)) if sy < T else CLEAR)
    # A dark outline one world pixel thick just under the soffit, as the floor
    # slope has above its cap, so the diagonal reads against the open air.
    out = c(ZONES[zone]["outline"])
    for x in range(T):
        rise = x if west else T - 1 - x
        for k in range(1, D):
            if T - rise - 1 + k < T:
                img.putpixel((ox + x, oy + T - rise - 1 + k), out)


# Zones built from Sean's PixelLab work (design bible 13.6) instead of painted here:
# a side-scroller tileset for the edges, a seamless fill texture for wall interiors
# (copied to assets/tiles/<zone>_fill.png for GroundFill) and a one-way ledge piece.
PIXELLAB_SETS = {
    "hearthroot": {
        "set": "hearthroot/tilesets/town_ground",
        "fill": ROOT / "art/pixellab/hearthroot/textures/wall1/tile_4.png",
        "ledge": ROOT / "art/pixellab/hearthroot/ledge/mid.png",
    },
}

# --- A fill grows in patches (design bible 12.90, pass 613) ---------------------
# Hearthroot's fill was one 128 px texture with roots and moss across every block,
# so a wall showed the same growth every four tiles (independent grade, pass 610:
# "one vine overlay on every block"). The fill is now FILL_REPEAT copies a side,
# and the growth lives only where a slow seamless noise is high: elsewhere a root
# is carved stone (its own shape, in the stone's tones) and the moss is gone.
FILL_REPEAT = 4          # copies of the source a side: the fill repeats every 16 tiles
FILL_PATCH = 128         # px: the size of a patch of growth
FILL_BARE = 0.40         # below this the roots are stone too
FILL_MOSS = 0.50         # below this the moss is stone; the roots stay alive
FILL_DROP = 0.8          # a carved root sits a little under the stone's face


def is_growth(p):
    """A root, a leaf or moss in a fill texture: its blue is well under its red or
    green. Stone and mortar are grey-violet, so their blue keeps up."""
    m = max(p[0], p[1])
    return m > 35 and p[2] < 0.72 * m


def is_leaf(p):
    """Moss or a leaf (green or olive), against a brown root."""
    return is_growth(p) and p[1] >= p[0] - 14


def _lum(p):
    return 0.3 * p[0] + 0.59 * p[1] + 0.11 * p[2]


def _loop_noise(x, y, seed, cell, cells):
    """Smooth value noise that wraps after `cells` cells of `cell` px."""
    fx, fy = x / cell, y / cell
    ix, iy = int(fx), int(fy)
    tx, ty = fx - ix, fy - iy
    tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)

    def v(a, b):
        return hash2(a % cells, b % cells, seed)
    top = v(ix, iy) * (1 - tx) + v(ix + 1, iy) * tx
    bottom = v(ix, iy + 1) * (1 - tx) + v(ix + 1, iy + 1) * tx
    return top * (1 - ty) + bottom * ty


def fill_growth(x, y, size, seed=5):
    """How alive the fill is at a pixel, 0 to 1: patches FILL_PATCH across with a
    finer wobble and a grain at the edge, seamless over `size` px."""
    n = 0.75 * _loop_noise(x, y, seed, FILL_PATCH, size // FILL_PATCH)
    n += 0.25 * _loop_noise(x, y, seed + 1, FILL_PATCH // 4, size // (FILL_PATCH // 4))
    return n + (hash2(x, y, seed + 2) - 0.5) * 0.06


def grown_fill(src):
    """`src` (a seamless square texture) FILL_REPEAT times a side, alive in patches."""
    src = src.convert("RGBA")
    w = src.width
    assert src.height == w and w % FILL_PATCH == 0
    px = src.load()
    stone = sorted({px[x, y] for x in range(w) for y in range(w)
                    if not is_growth(px[x, y]) and px[x, y][2] >= px[x, y][1] - 2}, key=_lum)
    carved = {}
    size = w * FILL_REPEAT
    out = Image.new("RGBA", (size, size))
    for y in range(size):
        for x in range(size):
            p = px[x % w, y % w]
            if is_growth(p):
                n = fill_growth(x, y, size)
                if n < FILL_BARE or (n < FILL_MOSS and is_leaf(p)):
                    if p not in carved:
                        target = _lum(p) * FILL_DROP
                        carved[p] = min(stone, key=lambda s: abs(_lum(s) - target))
                    p = carved[p]
            out.putpixel((x, y), p)
    return out



# Patches of other stone (design bible 12.91, pass 614). A zone's field was laid
# in one coursing from wall to wall: the scattered variants move the joints, but
# every tile has the same course heights, so a wall thirty tiles long was one
# texture (independent grade, pass 610: "uniform brick fills", the Flooded Hall,
# the storm ledge and the aqueduct). Each of those zones now has a second
# coursing, laid in stretches a few tiles tall and several wide where a slow
# noise is high (TilesetFactory.in_patch), as a wall rebuilt in another century:
# - Vorrhallow's squat blocks (16 by 8 world px) give way to small brick, four
#   courses to a tile;
# - the Spires' three courses of ashlar give way to two courses of great blocks,
#   with no gold;
# - the Sunken Spring's two courses give way to one course of great blocks a
#   tile tall (pass 704, 12.181; the three thin courses read as finer brick).
# ``courses``: heights in world px, top to bottom, summing to a tile. ``joint``,
# ``body``: the joint's color and the body's step on the zone's ramp. ``thick``:
# a joint's and a highlight's thickness in render px, as the zone's own painter
# draws them. ``pit``: the share of the body's pixels left unpitted (None: calm).
# ``bricks``: two head joints a course, half a tile apart, in a running bond.
PATCHES = {
    "vorrhallow": {"courses": (4, 4, 4, 4), "joint": "night-1", "body": 3, "thick": 1, "pit": 0.88, "bricks": True},
    "spires": {"courses": (8, 8), "joint": "stone-1", "body": 4, "thick": 1, "pit": 0.9, "bricks": False, "pair": 2.0},
    "sunken": {"courses": (16,), "joint": "umber-1", "body": 4, "thick": D, "pit": None, "bricks": False, "pair": 2.0},
}
PATCH_VARIANTS = 2
PATCH_ROW = 10
PATCH_SEED = 301


def patch_joints(spec, seed, course):
    """The head joints of one course of a patch tile, in render px. None sits
    within 2 world px of the tile's edge, so inside a patch a block runs through
    the seam into the next tile, and a joint drawn at the edge (where the patch
    ends) never makes a sliver."""
    if spec["bricks"]:
        # 2 to 6 world px in, three steps on from the course above: a running bond.
        j = 2 + (course * 3 + int(hash2(seed, 0, 131) * 5)) % 5
        return [j * D, (j + 8) * D]
    j = 4 + int(hash2(seed, course, 132) * 9)               # 4..12 world px
    joints = [j * D]
    pair = [v for v in range(4, 13) if abs(v - j) >= 6]
    if pair and hash2(seed, course, 133) > spec["pair"]:
        joints.append(pair[int(hash2(seed, course, 134) * len(pair))] * D)
    return sorted(joints)


def paint_patch(img, ox, oy, zone, seed, west_end=False, east_end=False):
    """One tile of a zone's patch: its second coursing, in the zone's own tones
    (one body value, lit from the upper left). ``west_end`` and ``east_end``
    close the blocks with a head joint at that edge, for the tile where the
    patch stops against the zone's usual stone."""
    spec = PATCHES[zone]
    ramp = ZONES[zone]["ramp"]
    t, body = spec["thick"], spec["body"]
    joint, lit, shade = spec["joint"], f"{ramp}-{body + 1}", f"{ramp}-{body - 1}"
    y0 = 0
    for course, rows in enumerate(spec["courses"]):
        ch = rows * D
        joints = patch_joints(spec, seed, course) + ([0] if west_end else [])
        for ly in range(ch):
            for x in range(T):
                lx = min((x - j) % T for j in joints)          # 0 at a joint
                rx = min((j - x - 1) % T for j in joints)      # 0 just before one
                if ly >= ch - t or lx < t or (east_end and x >= T - t):
                    col = joint
                elif ly < t or lx < 2 * t:
                    col = lit
                elif ly >= ch - 2 * t or (t > 1 and rx < t):
                    col = shade
                else:
                    col = f"{ramp}-{body}"
                    if spec["pit"] and hash2(x // 2, (y0 + ly) // 2, seed + 5) > spec["pit"]:
                        col = shade
                img.putpixel((ox + x, oy + y0 + ly), c(col))
        y0 += ch


def paint_patches(img, zone):
    """Rows 10 to 12 of a zone's atlas: the surface tier, MID and DEEP. In each,
    two variants of four tiles: no end joint, west, east, and both."""
    for tier in range(3):
        for v in range(PATCH_VARIANTS):
            for ends in range(4):
                ox, oy = (v * 4 + ends) * T, (PATCH_ROW + tier) * T
                paint_patch(img, ox, oy, zone, PATCH_SEED + 10 * tier + v, bool(ends & 1), bool(ends & 2))
                if tier:
                    darken(img, ox, oy, tier)


# Blends between the tiers (design bible 12.99, pass 623). A wall's tiers were
# three flat values that met along the tile grid, a whole shade a step, so the
# shade inside a wall was a stair of rectangles (independent grade, pass 620:
# "large rectangular dark blotches and stair-stepped tone patches that read as
# tile errors"). Row 9, cols 2 to 7, holds field tiles in which each block (a
# brick, a plate of bark, a board: a stretch of body bounded by joints) stands
# in one of two neighbouring tiers. The factory draws them where two tiers
# meet, so a tier ends block by block, as stone weathers, and not on the grid.
BLEND_ROW = 9
BLEND_COL = 2
BLEND_VARIANTS = 3
BLEND_SEED = 231          # 231 to 233: surface and MID; 234 to 236: MID and DEEP
# A pixel is a joint if it is this much darker than the tile's commonest color.
BLEND_JOINT = 0.72
# A block bigger than this share of the tile (wood with open grain, a plate with
# no seam) is cut into blobs on a lattice of BLEND_CELL render px.
BLEND_BIG = 0.3
BLEND_CELL = 8
# The seeded draws of dark blocks paint_blend chooses from.
BLEND_TRIES = 400
# How far from half a draw's dark share may stand, in the tile and in each half.
BLEND_SLACK = 0.15
# The least share of a tile's pixels by which two blends of a tier differ in tier.
BLEND_APART = 0.2
# The seeds whose blocks may reach the DEEP tier: no worn blocks (12.95).
BLEND_DEEP_SEEDS = frozenset({234, 235, 236})


def _lum3(p):
    return 0.299 * p[0] + 0.587 * p[1] + 0.114 * p[2]


def _blend_blob(x, y, seed):
    """True in the soft-edged blobs a big block is cut into: a value noise on a
    lattice of BLEND_CELL render px, read a world pixel at a time."""
    fx, fy = (x // D * D + D / 2) / BLEND_CELL, (y // D * D + D / 2) / BLEND_CELL
    x0, y0 = math.floor(fx), math.floor(fy)
    tx, ty = fx - x0, fy - y0
    tx, ty = tx * tx * (3 - 2 * tx), ty * ty * (3 - 2 * ty)
    a = hash2(x0, y0, seed) + (hash2(x0 + 1, y0, seed) - hash2(x0, y0, seed)) * tx
    b = hash2(x0, y0 + 1, seed) + (hash2(x0 + 1, y0 + 1, seed) - hash2(x0, y0 + 1, seed)) * tx
    return a + (b - a) * ty > 0.5


def tile_blocks(img, ox, oy, seed, joints=True):
    """Labels a painted tile's blocks: {(x, y): label} for every pixel. A block
    is a stretch of body joined edge to edge, bounded by the joints (pixels much
    darker than the tile's commonest color); a joint pixel takes the label of
    the block nearest it. A block bigger than BLEND_BIG of the tile is cut into
    soft-edged blobs, so open grain and a plate with no seam break up too.
    ``joints`` False: the material has none (wood, 12.126: its grain is darker
    but parts nothing), so the whole tile is one block, cut into blobs."""
    px = {(x, y): img.getpixel((ox + x, oy + y)) for y in range(T) for x in range(T)}
    counts = {}
    for v in px.values():
        counts[v] = counts.get(v, 0) + 1
    body = _lum3(max(counts, key=counts.get))
    joint = {k for k, v in px.items() if joints and _lum3(v) < BLEND_JOINT * body}
    label, n = {}, 0
    for start in px:
        if start in joint or start in label:
            continue
        stack, members = [start], []
        label[start] = n
        while stack:
            x, y = stack.pop()
            members.append((x, y))
            for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                if q in px and q not in joint and q not in label:
                    label[q] = n
                    stack.append(q)
        if len(members) > BLEND_BIG * T * T:
            # Each blob is a block of its own (pass 650): wood with no joints at
            # all (12.126) is one block, and two halves of noise were too few
            # for a blend to balance its tiers in every half.
            side = {q: _blend_blob(q[0], q[1], seed + n) for q in members}
            blob = {}
            for q0 in members:
                if q0 in blob:
                    continue
                blob[q0] = len(blob)
                k, stack = blob[q0], [q0]
                while stack:
                    x, y = stack.pop()
                    label[(x, y)] = (n, k)
                    for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                        if q in side and q not in blob and side[q] == side[q0]:
                            blob[q] = k
                            stack.append(q)
        n += 1
    if not label:
        return {k: 0 for k in px}
    todo = set(joint)
    while todo:                     # grow the blocks over the joints
        grown = {}
        for (x, y) in todo:
            for q in ((x - 1, y), (x, y - 1), (x + 1, y), (x, y + 1)):
                if q in label:
                    grown[(x, y)] = label[q]
                    break
        if not grown:
            for k in todo:
                label[k] = 0
            break
        label.update(grown)
        todo -= set(grown)
    return label


def zone_has_joints(zone):
    """False for wood (12.126): its grain is darker but parts no blocks."""
    return ZONES[zone]["painter"] not in (paint_wood, paint_limb)


def paint_blend(img, ox, oy, zone, seed, steps, taken=()):
    """A field tile whose blocks stand `steps` or `steps + 1` shades down, half
    the tile's area each, chosen block by block. Returns the dark pixels;
    ``taken``: those of the tier's other blends, which this one stands apart from."""
    paint_tile(img, ox, oy, 255, zone, seed)
    blocks = tile_blocks(img, ox, oy, seed, zone_has_joints(zone))
    # Each block's area in the whole tile and in its west, east, upper and lower
    # halves. Of up to BLEND_TRIES seeded draws, the first whose dark blocks come
    # within BLEND_SLACK of half of all five wins (or the nearest, if none
    # does): a blend stands midway between its tiers, and no half of it is one
    # tier, so a tier never ends on a line a tile long.
    h = T // 2
    area = {}
    for (x, y), lab in blocks.items():
        a = area.setdefault(lab, [0, 0, 0, 0, 0])
        a[0] += 1
        a[1 if x < h else 2] += 1
        a[3 if y < h else 4] += 1
    labels = sorted(area, key=repr)
    total = [T * T, T * h, T * h, T * h, T * h]
    best, dark, dark_cells = None, frozenset(), frozenset()
    for k in range(BLEND_TRIES):
        pick = frozenset(lab for i, lab in enumerate(labels) if hash2(i, k, seed + 17) > 0.5)
        cells = frozenset(q for q, lab in blocks.items() if lab in pick)
        if any(len(cells ^ t) < BLEND_APART * T * T for t in taken):
            continue                # a stone of few blocks: not the same draw twice
        score = max(abs(sum(area[lab][p] for lab in pick) / total[p] - 0.5) for p in range(5))
        if best is None or score < best:
            best, dark, dark_cells = score, pick, cells
        if score <= BLEND_SLACK:    # near enough: the first such draw, so the
            break                   # three blends of a kind are three tiles
    names = {v[:3]: k for k, v in PAL.items()}
    for (x, y), lab in blocks.items():
        down = steps + (1 if lab in dark else 0)
        px = img.getpixel((ox + x, oy + y))
        name = names.get(px[:3])
        if name is None or px[3] == 0 or down == 0:
            continue
        ramp, i = name.rsplit("-", 1)
        j = int(i) - down
        img.putpixel((ox + x, oy + y), c("night-0") if j < 0 else c(f"{ramp}-{j}"))
    return dark_cells


def paint_blends(img, zone):
    """Row 9, cols 2 to 7: three blends of the surface and MID tiers, then three
    of MID and DEEP."""
    for tier in range(2):
        taken = []
        for v in range(BLEND_VARIANTS):
            k = tier * BLEND_VARIANTS + v
            taken.append(paint_blend(img, (BLEND_COL + k) * T, BLEND_ROW * T, zone, BLEND_SEED + k, tier, taken))


EDGE_VARIANTS = 3
EDGE_TOP = 255 & ~(N | NE | NW)       # a floor's top tile
EDGE_BOTTOM = 255 & ~(S | SE | SW)    # a ceiling's bottom tile
EDGE_WEST = 255 & ~(W | NW | SW)      # a wall's west face
EDGE_EAST = 255 & ~(E | NE | SE)      # a wall's east face


def build_tileset(zone):
    if zone in PIXELLAB_SETS:
        import pixellab_tileset
        cfg = PIXELLAB_SETS[zone]
        TILES.mkdir(parents=True, exist_ok=True)
        pixellab_tileset.atlas(cfg["set"], cfg["fill"], TILES / f"{zone}.png", cfg["ledge"])
        grown_fill(Image.open(cfg["fill"])).save(TILES / f"{zone}_fill.png")
        return
    masks = blob_masks()
    assert len(masks) == 47
    img = Image.new("RGBA", (T * COLS, T * (13 if zone in PATCHES else 10)), CLEAR)
    for i, m in enumerate(masks):
        paint_tile(img, (i % COLS) * T, (i // COLS) * T, m, zone, 11 + i)
    paint_one_way(img, 0, 6 * T, zone)
    paint_amber(img, T, 6 * T)
    # Wall interiors away from open air: one shade darker two tiles in, two
    # shades from three tiles in, so rooms read as space rather than texture.
    for k in range(4):
        paint_tile(img, (2 + k) * T, 6 * T, 255, zone, 101 + k)
        darken(img, (2 + k) * T, 6 * T, 1 if k < 2 else 2)
    paint_slope(img, 6 * T, 6 * T, zone, True, 121)
    paint_slope(img, 7 * T, 6 * T, zone, False, 122)
    # The two slots the blobs and the variants leave empty: what stands under a slope.
    paint_under_slope(img, 7 * T, 5 * T, zone, True, 123)
    paint_under_slope(img, 7 * T, 7 * T, zone, False, 124)
    # Row 7: masonry variants so solid fields stop reading as a 32 px grid
    # (bible 12.8). Each is a full-solid tile painted with a fresh seed, so its
    # brick courses and pits land differently; the factory scatters them by cell
    # position. Cols 0-2 are surface-bright variants (match the FULL blob tile);
    # cols 3-4 are MID (one shade down) and 5-6 DEEP (two) so a darkened interior
    # field varies too. The brightness darkening mirrors the row-6 interiors.
    for k in range(3):
        paint_tile(img, k * T, 7 * T, 255, zone, 201 + k)
    for k in range(2):
        paint_tile(img, (3 + k) * T, 7 * T, 255, zone, 211 + k)
        darken(img, (3 + k) * T, 7 * T, 1)
    for k in range(2):
        paint_tile(img, (5 + k) * T, 7 * T, 255, zone, 221 + k)
        darken(img, (5 + k) * T, 7 * T, 2)
    # Row 8: edge variants (design bible 12.53, pass 565). A floor's top tile, a
    # ceiling's bottom tile and a wall's two faces were each one tile, repeated
    # the length of the room. Each gets fresh seeds (under INTERIOR_SEED, so they
    # are painted as edge tiles); the factory scatters them by cell.
    for k in range(EDGE_VARIANTS):
        paint_tile(img, k * T, 8 * T, EDGE_TOP, zone, 61 + k)
        paint_tile(img, (3 + k) * T, 8 * T, EDGE_BOTTOM, zone, 71 + k)
    paint_tile(img, 6 * T, 8 * T, EDGE_WEST, zone, 81)
    paint_tile(img, 7 * T, 8 * T, EDGE_EAST, zone, 82)
    # Row 9: the two haunches (design bible 12.78, pass 591), the ceiling's
    # slopes, so a vault curves down into its wall instead of stepping.
    paint_haunch(img, 0, 9 * T, zone, True, 91)
    paint_haunch(img, T, 9 * T, zone, False, 92)
    # Row 9, cols 2 to 7: the blends between the tiers (design bible 12.99).
    paint_blends(img, zone)
    if zone in PATCHES:
        paint_patches(img, zone)
    TILES.mkdir(parents=True, exist_ok=True)
    save_png(img, TILES / f"{zone}.png")


# --- Backgrounds ---------------------------------------------------------------------
def wrap_noise(x, y, seed, period):
    """Smooth value noise that tiles horizontally with `period`."""
    def v(ix, iy):
        return hash2(ix % period, iy, seed)
    x0, y0 = math.floor(x), math.floor(y)
    fx, fy = x - x0, y - y0
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    a = v(x0, y0) + (v(x0 + 1, y0) - v(x0, y0)) * fx
    b = v(x0, y0 + 1) + (v(x0 + 1, y0 + 1) - v(x0, y0 + 1)) * fx
    return a + (b - a) * fy


def gradient_ramp(top, bottom, stops=8):
    """A ramp of master-palette colours from `top` to `bottom`, each the nearest
    palette match to an even RGB step between them. Several solid value steps mean
    the gradient dithers only between adjacent, near-identical colours, so the mix
    reads as a soft grain instead of a 50/50 screen of the two far-apart endpoints
    — the moire dot-grid the independent grade flagged (pass 500/501, bible 12.6)."""
    tr, br = c(top)[:3], c(bottom)[:3]
    # Atmosphere, not material: only the saturated ramps (palette.MUTED, pass 506).
    # (Slate, pass 780, is the Haar's own: no other sky takes it.)
    sky = [n for n in PAL if n.split("-")[0] not in palette.MUTED + ("slate",)]
    ramp = []
    for s in range(stops):
        t = s / (stops - 1)
        target = tuple(tr[i] + (br[i] - tr[i]) * t for i in range(3))
        name = min(sky, key=lambda n: sum((PAL[n][i] - target[i]) ** 2 for i in range(3)))
        if not ramp or ramp[-1] != name:
            ramp.append(name)
    return ramp


def gradient_pixel(ramp, x, y, h, dither=True):
    """The palette colour name for one pixel of a `ramp` gradient `h` tall. The
    seam between two ramp steps is dithered from value noise (hash2), not a fixed
    ordered grid, so a transition reads as grain and never as a rigid screen door."""
    n = len(ramp)
    if n == 1:
        return ramp[0]
    p = (y / (h - 1)) * (n - 1)
    lo = min(int(p), n - 2)
    frac = p - lo
    thr = hash2(x, y, 9) if dither else 0.5
    return ramp[lo + 1] if frac > thr else ramp[lo]


def gradient(img, top, bottom, dither=True):
    ramp = gradient_ramp(top, bottom) if dither else [top, bottom]
    for y in range(BG_H):
        for x in range(BG_W):
            img.putpixel((x, y), c(gradient_pixel(ramp, x, y, BG_H, dither)))


def save_png(img, path):
    """Saves `img` to `path` unless the picture there already holds the same pixels,
    and says whether it wrote. Pillow on this PC encodes an unchanged picture to other
    bytes than the committed one, so a whole run used to rewrite five mid layers no
    painter had touched (pass 600; found in passes 563 and 584)."""
    path = Path(path)
    if path.exists():
        with Image.open(path) as old:
            if old.size == img.size and old.convert("RGBA").tobytes() == img.convert("RGBA").tobytes():
                return False
    img.save(path)
    return True


def put(img, x, y, col):
    """Sets a pixel, wrapping sideways (the layers repeat) and clipping vertically."""
    if 0 <= y < BG_H:
        img.putpixel((int(x) % BG_W, int(y)), col)


def glow_dot(img, x, y, core, rim, r=1):
    """A small light: a bright core with a dimmer rim (atlas pixels)."""
    for dy in range(-r - 1, r + 2):
        for dx in range(-r - 1, r + 2):
            d = abs(dx) + abs(dy)
            if d <= r:
                put(img, x + dx, y + dy, c(core))
            elif d == r + 1:
                put(img, x + dx, y + dy, c(rim))


def soft_glow(img, cx, cy, name, r):
    """A soft, dim radial glow: a distant light seen through atmosphere. Alpha
    falls off with distance (squared), so it reads as a haze-blurred point, not a
    hard dot. Wraps sideways (the layers repeat) and clips vertically."""
    over = c(name)
    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            d = math.sqrt(dx * dx + dy * dy)
            if d > r:
                continue
            a = int(190 * (1 - d / r) ** 2)
            if a <= 0:
                continue
            y = cy + dy
            if 0 <= y < BG_H:
                x = (cx + dx) % BG_W
                img.putpixel((x, y), blend(img.getpixel((x, y)), over, a))


def lamplight(img, x, y, reach, col="gold-3", peak=96):
    """The air lit round a hanging lantern: one falloff in even tones, on clear
    pixels only, so it lies behind the lantern and its cord (design bible 12.211).
    It was two dotted circles, which the pass 785 grade read as rings."""
    for dy in range(-reach, reach + 1):
        for dx in range(-reach, reach + 1):
            t = 1 - math.hypot(dx, dy) / reach
            if t <= 0 or not 0 <= y + dy < BG_H or img.getpixel(((x + dx) % BG_W, y + dy))[3]:
                continue
            alpha = int(peak * t ** 1.5)
            if alpha:
                put(img, x + dx, y + dy, c(col, alpha))


def far_motes(img, rng, cols, glows=5):
    """Faint distant light over the dark far sky of a far layer (design bible 12.15).
    The independent grade (pass 515) read the dark upper backdrop of tall rooms as
    dead, structureless space. This gives the far sky atmospheric depth: a sparse
    field of dim, zone-tinted motes — dust catching far light — weighted to the
    upper two-thirds, plus a few soft haloed glows (distant lights seen through the
    murk), so the far backdrop reads as receding atmosphere with particles instead
    of one flat dark field.

    Everything is dim and lands only on a dark pixel (the running RGB sum of the
    under-colour stays low), so the atmospheric-perspective shader (12.5) still
    recedes it and it never specks over a bright backdrop feature. The whole field
    lives on the far parallax layer behind the play field, so combat is untouched.
    This dresses the far sky where the far layer draws; it does not fill the empty
    band above the far layer in the very tallest rooms (that would need a
    screen-space sky overlay in front of the play field, left for a watched session).
    """
    dark = 360  # only draw where the far sky is dark (0-765 running RGB sum)
    # Soft distant glows high in the band: far lights seen through the murk, bright
    # enough to read after the atmosphere shader (12.5) fades the far layer halfway
    # toward the dark haze.
    for _ in range(glows):
        x, y = rng.randrange(BG_W), rng.randrange(BG_H // 12, int(BG_H * 0.6))
        if sum(img.getpixel((x, y))[:3]) <= dark:
            soft_glow(img, x, y, rng.choice(cols), rng.choice([6, 8, 11]))
    # Drifting dust motes over the dark sky, weighted toward the top (a power of a
    # uniform sits high) and gated to dark pixels so they fall in the dead band and
    # never over a bright backdrop feature. A quarter are haloed so a few catch the
    # eye as nearer specks; the rest are single pixels, at full palette value so
    # they survive the haze.
    for k in range(180):
        x = rng.randrange(BG_W)
        y = int((rng.random() ** 1.5) * BG_H * 0.78)
        base = img.getpixel((x, y))
        if sum(base[:3]) > dark:
            continue
        col = rng.choice(cols)
        if k % 4 == 0:
            glow_dot(img, x, y, col, "night-1", 0)
        else:
            img.putpixel((x, y), c(col))


# The far columns break (design bible 12.119, pass 643). The pass 640 grade saw "the
# same trunk columns behind five areas": the Heartwood's far fibres, Vorrhallow's far
# pillars and the Tower's far shafts were each a row of bars running the full height
# of the layer, so three zones read as one band of stripes. Now no far column runs
# from top to bottom: the Heartwood's fibres hang from the roof or rise from the floor,
# lean, fork and taper to a tip; the Tower's shafts stand in three storeys, each on a
# gallery floor and set between the shafts of the storey under it; Vorrhallow's
# pillars carry capitals and round arches, with the vault lost in the dark above, and
# two of them are broken off.
FAR_RUN_MAX = 0.8  # the longest a far column may run, as a share of the layer's height


# The Heartwood's hollow is painted (design bible 12.233, pass 811). The pass 810 grade
# read its fibres and arcs as flat cutouts. Every root and trunk is a round solid now,
# lit from the upper left, with bark that runs along it and moss on its back
# (`rootwork`), in planes that part by value and by the green air between them.
# A plane's colors, lightest first: its bark, then its moss.
HOLLOW_AIR = ("night-0", "moss-0", "umber-0", "stone-1", "slate-1", "moss-1")   # from the dark overhead down to the lit middle
HOLLOW_DIM = ("moss-1", "stone-1", "moss-0")                         # and on into the dark of the floor
HOLLOW_FAR = (("moss-2", "slate-2", "ash-1", "slate-1", "slate-1"), ("moss-2", "moss-2", "moss-1", "slate-1", "slate-1"))
HOLLOW_NEAR = (("umber-3", "bark-2", "bark-1", "umber-0", "night-0"), ("moss-3", "moss-2", "leaf-1", "leaf-0", "night-0"))
HOLLOW_SMOKE = ("moss-1", "slate-1")
# The great roots of the far wall, as shares of the layer: each a line from its thick
# end to its tip, and its half-widths along it (px at 1x).
HOLLOW_FAR_LIMBS = (
    (((0.04, 1.02), (0.06, 0.74), (0.03, 0.48), (0.10, 0.22)), (24, 15, 12, 0.6)),
    (((0.20, -0.04), (0.22, 0.20), (0.17, 0.42), (0.21, 0.70)), (20, 15, 10, 0.6)),
    (((0.37, 1.02), (0.35, 0.80), (0.39, 0.56), (0.34, 0.30), (0.37, 0.16)), (30, 19, 14, 9, 0.6)),
    (((0.52, -0.04), (0.50, 0.18), (0.54, 0.38), (0.51, 0.62)), (16, 13, 9, 0.6)),
    (((0.66, 1.02), (0.67, 0.76), (0.63, 0.52), (0.68, 0.26)), (27, 17, 12, 0.6)),
    (((0.80, -0.04), (0.79, 0.24), (0.84, 0.46), (0.81, 0.72)), (24, 16, 11, 0.6)),
    (((0.93, 1.02), (0.91, 0.78), (0.94, 0.58), (0.90, 0.38)), (20, 13, 9, 0.6)))
HOLLOW_NEAR_LIMBS = (
    (((0.10, -0.05), (0.13, 0.14), (0.24, 0.30), (0.27, 0.50), (0.24, 0.70)), (40, 30, 21, 14, 0.6)),
    (((0.45, 1.05), (0.47, 0.84), (0.42, 0.62), (0.47, 0.42), (0.57, 0.30)), (46, 27, 19, 13, 0.6)),
    (((0.71, -0.05), (0.69, 0.16), (0.74, 0.34), (0.72, 0.56), (0.76, 0.71)), (34, 26, 18, 11, 0.6)),
    (((0.97, 1.05), (0.93, 0.86), (0.98, 0.64), (1.05, 0.48), (1.04, 0.33)), (44, 27, 19, 13, 0.6)))
HOLLOW_FORK = (0.3, 0.62)   # where along a great root its strands part from it


def _strands(rng, line, girths, seed, count):
    """The lesser roots that part from a great one: each leaves along its way, bends
    off to its own side and runs out to a tip. Points and half-widths, canvas px."""
    path, run, way = rootwork.curve(line)
    out = []
    for k in range(count):
        at = rng.uniform(*HOLLOW_FORK)
        i = int(at * (len(path) - 1))
        wide = float(np.interp(at, np.linspace(0, 1, len(girths)), girths)) * rng.uniform(0.42, 0.6)
        turn = (1 if k % 2 else -1) * rng.uniform(0.5, 0.95)
        reach = run[-1] * rng.uniform(0.3, 0.5)
        points, x, y, ang = [tuple(path[i])], path[i][0], path[i][1], math.atan2(way[i][1], way[i][0])
        for step in range(3):
            ang += turn * (1.0, -0.25, -0.55)[step]
            x, y = x + math.cos(ang) * reach / 3, y + math.sin(ang) * reach / 3
            points.append((x, y))
        out.append((points, (wide, wide * 0.7, wide * 0.42, 0.6)))
    return out


def _hollow_limbs(px, rows, ramps, seed, moss, strands):
    """One plane of the hollow's great roots, each with its strands behind it."""
    rng = random.Random(seed)
    colors = _colors(ramps)
    for k, (line, wide) in enumerate(rows):
        points = [(x * BG_W, y * BG_H) for x, y in line]
        wide = [w * D for w in wide]
        for j, (branch, thin) in enumerate(_strands(rng, points, wide, seed, strands)):
            rootwork.Limb(branch, thin, seed + 40 * k + j + 5, moss, -0.12).blit(px, colors, 255)
        rootwork.Limb(points, wide, seed + 40 * k, moss).blit(px, colors, 255)


def _hollow_air():
    """The hollow's air: dark overhead and at the floor, a green light in the middle,
    in torn banks."""
    ramp = HOLLOW_AIR + HOLLOW_DIM[1:]
    n = len(ramp)
    drift = (0.5 * crag.noise(BG_W, BG_H, 90 * D, 40 * D, 911) + 0.3 * crag.noise(BG_W, BG_H, 26 * D, 13 * D, 912)
             + 0.2 * crag.noise(BG_W, BG_H, 8 * D, 5 * D, 913))
    level = np.interp(np.arange(BG_H) / BG_H, (0, 0.1, 0.42, 0.62, 1), (0, 0.6, 5, 5, n - 1))[:, None] + 3.4 * (drift - 0.5)
    tones = crag.gather(np.clip(np.round(level), 0, n - 1).astype(int), n, 2, 2)
    px = np.zeros((BG_H, BG_W, 4), np.uint8)
    _lay(px, np.ones((BG_H, BG_W), bool), tones, ramp, 255)
    return px


def heartwood_far():
    px = _hollow_air()
    _hollow_limbs(px, HOLLOW_FAR_LIMBS, HOLLOW_FAR, 920, 0.25, 2)
    lies = lambda y, wave, seed: y + wave * (crag.noise(BG_W, 1, 90 * D, 8, seed)[0] - 0.5)
    _smoke_lies(px, lies(BG_H * 0.6, 60 * D, 930), 110 * D, 931, HOLLOW_SMOKE, 0.8)
    _hollow_limbs(px, HOLLOW_NEAR_LIMBS, HOLLOW_NEAR, 960, 0.5, 2)
    img = Image.fromarray(px, "RGBA")
    # Faint glowing spores, a few of them larger and haloed.
    far_motes(img, random.Random(5), ["sky-3", "gold-3", "sky-4"], glows=8)
    return img


# The nearest plane: hanging roots and broken stumps, in the dark of the hollow.
HOLLOW_FRONT = (("bark-2", "bark-1", "umber-0", "bark-0", "night-0"), ("moss-2", "leaf-1", "leaf-0", "leaf-0", "night-0"))


def _glow_cap(img, x, y):
    """A glowing fungus cap at the tip of a hanging root."""
    for dy in range(4):
        half = 5 - dy
        for dx in range(-half, half + 1):
            put(img, x + dx, y + 3 - dy, c("sky-5" if dy else "sky-4"))
    put(img, x - 2, y + 1, c("sky-7"))
    put(img, x - 1, y + 1, c("sky-6"))
    for dx in range(-5, 6, 2):
        put(img, x + dx, y + 4, c("sky-2"))


def heartwood_mid():
    px = np.zeros((BG_H, BG_W, 4), np.uint8)
    rng = random.Random(9)
    colors = _colors(HOLLOW_FRONT)
    caps = []
    # Roots hang in loose bunches, a stout one with thin ones round it.
    for i in range(6):
        x0 = (i + rng.uniform(0.15, 0.85)) * BG_W / 6
        for k in range(rng.randint(2, 4)):
            stout = k == 0
            x = x0 + (0 if stout else rng.uniform(-42, 42) * D)
            length = rng.uniform(150, 270) * D if stout else rng.uniform(60, 190) * D
            wide = rng.uniform(5, 8) * D if stout else rng.uniform(1.6, 3) * D
            points = [(x, -20)]
            for step in range(1, 5):
                points.append((x + rng.uniform(-10, 10) * D * step / 2, -20 + length * step / 4))
            if stout:
                for branch, thin in _strands(rng, points, (wide, wide * 0.8, wide * 0.5, 1.2), 0, 2):
                    rootwork.Limb(branch, thin, 1000 + 10 * i + len(branch), 0, -0.1).blit(px, colors, 255)
            rootwork.Limb(points, (wide, wide * 0.8, wide * 0.5, 1.2), 1100 + 10 * i + k, 0.3 if stout else 0).blit(px, colors, 255)
            if not stout and k == 1:
                caps.append((int(points[-1][0]), int(points[-1][1])))
    # Great roots stand up out of the floor, bend over and break off or run out.
    for i in range(4):
        x = (i + rng.uniform(0.2, 0.8)) * BG_W / 4
        tall, lean = rng.uniform(100, 190) * D, rng.choice((-1, 1)) * rng.uniform(16, 44) * D
        wide = rng.uniform(15, 24) * D
        points = [(x, BG_H + 30), (x + lean * 0.1, BG_H - tall * 0.4), (x + lean * 0.5, BG_H - tall * 0.8), (x + lean * 1.4, BG_H - tall)]
        for j, side in enumerate((-1, 1)):
            foot = [(x + side * wide * 0.2, BG_H - tall * 0.38), (x + side * wide * 1.3, BG_H - tall * 0.16), (x + side * wide * 2.6, BG_H + 24)]
            rootwork.Limb(foot, (wide * 0.4, wide * 0.42, wide * 0.3), 1200 + 10 * i + j, 0.4, -0.15).blit(px, colors, 255)
        rootwork.Limb(points, (wide * 1.2, wide * 0.8, wide * 0.5, 2), 1300 + i, 0.4).blit(px, colors, 255)
    img = Image.fromarray(px, "RGBA")
    for x, y in caps:
        _glow_cap(img, x, y)
    return img


# The town's far city is painted (design bible 12.232, pass 810). The pass 809 grade
# read it as "flat boxes": towers of one brick wall each, lit by a ruled strip, in the
# same row. It is two planes of great towers now, each lit as a solid (`town`), with
# smoke lying between them and the glow of the hearths behind.
# A plane's colors, lightest first: its walls, its roofs, a lit pane and a dark one.
CITY_PANE = ("night-0",) * 5
CITY_FAR = (("umber-2", "stone-2", "umber-1", "stone-1", "stone-1"), ("bark-2", "bark-2", "bark-1", "bark-1", "umber-1"),
            ("gold-3", "gold-3", "gold-2", "gold-2", "gold-2"), ("stone-0",) * 5)
CITY_NEAR = (("stone-3", "stone-2", "stone-1", "night-1", "night-0"), ("bark-3", "bark-2", "bark-1", "umber-1", "bark-0"),
             ("gold-4", "gold-4", "gold-3", "gold-3", "gold-3"), CITY_PANE)
CITY_SKY = ("night-0", "bark-0", "umber-0", "ember-0", "bark-1")   # from the dark overhead down to the hearths' glow
CITY_SMOKE = (("umber-1", "bark-1"), ("umber-1", "stone-1"))      # lying on the far towers, and on the near ones


def _colors(ramps):
    return [[c(n)[:3] for n in ramp] for ramp in ramps]


def _luma(px):
    return px[..., 0] * 0.3 + px[..., 1] * 0.59 + px[..., 2] * 0.11


def _smoke_lies(px, line, thick, seed, ramp, lift=1.0):
    """Smoke lying along `line` (a canvas row per column): it takes the darks first and
    the lit stone last, so a wall sinks into it and is never cut across by a flat band.
    `ramp` is its colors, thickest first."""
    y = np.arange(BG_H)[:, None]
    body = 0.6 * crag.noise(BG_W, BG_H, 80 * D, 14 * D, seed) + 0.4 * crag.noise(BG_W, BG_H, 26 * D, 6 * D, seed + 1)
    dense = np.clip(1 - np.abs(y - line[None]) / thick, 0, 1) ** 0.7 * (0.45 + 1.1 * body) * lift
    lum, on = _luma(px), px[..., 3] > 0
    for name, least in zip(reversed(ramp), np.linspace(0.3, 0.62, len(ramp))):
        # The smoke's own value: what is darker is lost in it, what is lighter shows.
        own = _luma(np.array(c(name)[:3])[None, None].astype(float))[0, 0]
        lost = on & (dense > least) & (lum < own + 26 * (dense - least))
        # A lit edge goes with the wall it stood on: it never hangs in the smoke alone.
        lost = crag.gather(lost.astype(int), 2, 2, 2) == 1
        px[lost & on, :3] = c(name)[:3]


def _city_towers(px, rng, foot, ramps, rows, seed, lit_share):
    """A row of the far city's great towers across `px`, their feet on row `foot`.
    `rows` are (kind, center, width, height) in shares of the layer's width and px."""
    colors = _colors(ramps)
    for k, (kind, at, wide, tall) in enumerate(rows):
        wide, tall = wide * D, tall * D
        if kind == "drum":
            b, _ = town.round_tower(rng, wide, tall, int(wide * 0.95), seed + k, lit_share, (6, 14), 58, 8, 9 * D)
        elif kind == "stump":
            b, _ = town.round_tower(rng, wide, tall, 0, seed + k, lit_share, (6, 14), 58, 8, 9 * D)
        elif kind == "hall":
            b, _ = town.gable(rng, int(wide * 0.45), int(wide * 0.55), tall, int(wide * 0.42), seed + k, lit_share, (6, 14), 54, 8)
        else:
            b, _ = town.keep(rng, int(wide * 0.62), int(wide * 0.38), tall, seed + k, lit_share, (6, 14), 56, 8, kind == "keep", 11)
        b.blit(px, int(at * BG_W) - b.w // 2, foot, colors, 255)


def _city_bridge(px, west, east, deck, foot, ramps, seed):
    """A high street between two towers: a parapet over arches, dark under each."""
    ramp = _colors(ramps)[0]
    block, joint = crag.walling(BG_W, BG_H, 4 * D, seed)
    span = 27 * D
    for x in range(west, east):
        u = ((x - west) % span + 0.5 - span / 2) / (span / 2 - 3 * D)
        arch = deck + 9 * D + int((1 - math.sqrt(max(0.0, 1 - u * u))) * 16 * D) if abs(u) < 1 else foot
        for y in range(deck, min(arch, foot)):
            tone = 1 if y < deck + 2 else 3 if deck + 4 * D <= y < deck + 5 * D or y >= arch - 3 else 2
            if tone == 2 and block[y, x % BG_W] > 0.68:
                tone = 1
            elif tone == 2 and joint[y, x % BG_W] and block[y, x % BG_W] < 0.4:
                tone = 3
            px[y, x % BG_W] = ramp[tone] + (255,)


def hearthroot_far():
    rng = np.random.default_rng(810)
    # The sky: dark overhead, warm toward the city's hearths, in torn bands of smoke.
    n = len(CITY_SKY)
    drift = 0.6 * crag.noise(BG_W, BG_H, 120 * D, 16 * D, 811) + 0.4 * crag.noise(BG_W, BG_H, 34 * D, 6 * D, 812)
    level = (np.arange(BG_H)[:, None] / (BG_H * 0.62)) ** 1.5 * (n - 1) + 1.5 * (drift - 0.5)
    sky = crag.gather(np.clip(np.round(level), 0, n - 1).astype(int), n, 1, 2)
    px = np.zeros((BG_H, BG_W, 4), np.uint8)
    _lay(px, np.ones((BG_H, BG_W), bool), sky, CITY_SKY, 255)
    foot = BG_H
    _city_towers(px, rng, foot, CITY_FAR, (
        ("drum", 0.02, 30, 262), ("hall", 0.13, 52, 190), ("keep", 0.27, 36, 284), ("drum", 0.40, 24, 236),
        ("stump", 0.52, 40, 250), ("hall", 0.63, 56, 206), ("drum", 0.75, 34, 312), ("ruin", 0.88, 44, 232)), 820, 0.3)
    smoke = lambda y, wave, seed: y + wave * (crag.noise(BG_W, 1, 90 * D, 8, seed)[0] - 0.5)
    _smoke_lies(px, smoke(BG_H * 0.86, 50 * D, 830), 190 * D, 831, CITY_SMOKE[0])
    _city_bridge(px, int(0.20 * BG_W), int(0.33 * BG_W), int(BG_H * 0.56), BG_H, CITY_NEAR, 832)
    _city_bridge(px, int(0.70 * BG_W), int(0.83 * BG_W), int(BG_H * 0.52), BG_H, CITY_NEAR, 833)
    _city_towers(px, rng, foot, CITY_NEAR, (
        ("keep", 0.075, 66, 214), ("drum", 0.19, 46, 252), ("ruin", 0.345, 60, 224), ("hall", 0.46, 70, 160),
        ("drum", 0.575, 58, 230), ("keep", 0.69, 52, 268), ("stump", 0.835, 50, 246), ("hall", 0.945, 60, 176)), 840, 0.42)
    _smoke_lies(px, smoke(BG_H * 0.98, 40 * D, 834), 190 * D, 835, CITY_SMOKE[1])
    img = Image.fromarray(px, "RGBA")
    far_motes(img, random.Random(3), ["gold-3", "ember-2", "gold-4"], glows=6)
    return img


def hearthroot_mid():
    img = Image.new("RGBA", (BG_W, BG_H), CLEAR)
    rng = random.Random(4)
    # Great roots arching overhead, and hanging lanterns.
    for i in range(4):
        cx = (i * 160 + rng.randrange(-20, 20)) * D
        for x in range(cx - 120 * D, cx + 120 * D):
            k = (x - (cx - 120 * D)) / (240 * D)
            y0 = int((30 + math.sin(k * math.pi) * -20 + 40) * D)
            for y in range(0, y0):
                col = "night-1"
                if y > 6 and hash2(x // 3, y // 10, i) > 0.93:
                    col = "bark-0"
                put(img, x, y, c(col))
            for y in range(y0, y0 + 3 * D):
                put(img, x, y, c("bark-2" if y == y0 else "bark-1"))
            put(img, x, y0 + 3 * D, c("night-1"))
    for i in range(6):
        x = rng.randrange(BG_W)
        length = rng.randrange(60, 130) * D
        for y in range(40 * D, length):
            put(img, x, y, c("stone-2"))
            put(img, x + 1, y, c("stone-1" if (y // 3) % 2 else "stone-2"))
        # Lantern: a cap, glass panes with a frame, a base.
        for dx in range(-5, 7):
            put(img, x + dx, length, c("stone-2"))
            put(img, x + dx, length + 1, c("stone-3"))
        for dy in range(2, 14):
            for dx in range(-6, 8):
                frame = dx in (-6, 7, 1) or dy in (2, 13)
                col = "stone-2" if frame else ("gold-6" if abs(dx - 0.5) < 3 and 5 < dy < 11 else "gold-5")
                put(img, x + dx, length + dy, c(col))
        for dx in range(-4, 6):
            put(img, x + dx, length + 14, c("stone-2"))
        put(img, x, length + 15, c("stone-2"))
        put(img, x + 1, length + 15, c("stone-2"))
        lamplight(img, x, length + 8, 34)
    return img


def gear(img, cx, cy, r, teeth, col, hub_col, alpha=255):
    """A gear silhouette: a toothed rim, spokes and a hub (atlas pixels)."""
    for y in range(int(cy - r - 6), int(cy + r + 7)):
        for x in range(int(cx - r - 6), int(cx + r + 7)):
            dx, dy = x - cx, y - cy
            d = math.hypot(dx, dy)
            ang = math.atan2(dy, dx)
            tooth = r + (5 if math.cos(ang * teeth) > 0.3 else 0)
            if d > tooth:
                continue
            inner = r * 0.72
            if d > inner or d < r * 0.22:
                put(img, x, y, c(col, alpha))
            elif min(abs(math.sin(ang * 3)), 1.0) * d < 4:
                put(img, x, y, c(col, alpha))  # spokes
            if d < r * 0.12:
                put(img, x, y, c(hub_col, alpha))


def tower_far():
    img = Image.new("RGBA", (BG_W, BG_H), c("night-0"))
    gradient(img, "night-0", "ember-0")
    rng = random.Random(21)
    # The tower's far shafts (bible 12.119): three storeys, each standing on a
    # gallery floor, and each storey's shafts set between the shafts of the one
    # under it, so no shaft runs the height of the tower.
    floors = [0, int(BG_H * 0.34) + rng.randrange(-20, 20) * D, int(BG_H * 0.68) + rng.randrange(-20, 20) * D, BG_H]
    slot = BG_W // 5
    for tier in range(3):
        top, bottom = floors[tier], floors[tier + 1]
        for k in range(5):
            w = rng.randrange(24, 44) * D
            cx = k * slot + (slot // 2 if tier % 2 else 0) + rng.randrange(-8, 9) * D
            x0 = cx - w // 2
            seed = 210 + tier * 5 + k
            cs = masonry_courses(top, bottom, seed, 12 * D)
            for y in range(top, bottom):
                for dx in range(w):
                    col = masonry_shade(x0 + dx, y, seed, "night-0", "night-1", "stone-2")
                    if y in cs:
                        col = "night-0"  # a weathered mortar course
                    elif dx % (16 * D) == 0 and hash2(dx // D, y // (10 * D), seed) > 0.45:
                        col = "night-0"  # a worn vertical joint, broken by height
                    put(img, x0 + dx, y, c(col))
            # The shaft's head: corbels stepping out under the floor above.
            if tier:
                for step in range(3):
                    for yy in range(top + 4 * D + step * 3 * D, top + 4 * D + (step + 1) * 3 * D):
                        for dx in range(-(3 - step) * 2 * D, w + (3 - step) * 2 * D):
                            put(img, x0 + dx, yy, c("night-0" if yy == top + 4 * D + (step + 1) * 3 * D - 1 else "night-1"))
            if bottom - top > 60 * D and rng.random() < 0.7:
                wy = top + rng.randrange(20, max(21, (bottom - top) // D - 40)) * D
                wx = x0 + w // 2 - 2 * D
                for yy in range(wy, wy + 8 * D):
                    for xx in range(wx, wx + 3 * D):
                        put(img, xx, yy, c("gold-3" if yy > wy + 2 else "gold-4"))
    # The gallery floors: a lit lip over a dark slab, and a railing on it.
    for fy in floors[1:3]:
        for y in range(fy - 4 * D, fy + 4 * D):
            for x in range(BG_W):
                col = "stone-2" if y < fy - 3 * D else ("night-0" if y >= fy + 3 * D else "night-1")
                put(img, x, y, c(col))
        for x in range(0, BG_W, 14 * D):
            for y in range(fy - 14 * D, fy - 4 * D):
                put(img, x, y, c("night-1"))
                put(img, x + 1, y, c("night-1"))
        for x in range(BG_W):
            put(img, x, fy - 14 * D, c("night-1"))
    # Great gears turning in the dark.
    for i in range(4):
        gear(img, rng.randrange(BG_W), rng.randrange(80, BG_H - 80), rng.randrange(50, 110), rng.choice([10, 12, 14]),
             "night-1", "ember-1")
    # Sparks and lamp glints.
    for _ in range(140):
        put(img, rng.randrange(BG_W), rng.randrange(BG_H), c(rng.choice(["ember-3", "gold-3", "ember-2"])))
    far_motes(img, rng, ["ember-2", "gold-3", "ember-3"], glows=5)
    return img


# The mid columns break (design bible 12.120, pass 644). After the far columns broke
# (12.119), the mid layers' columns still ran the room's height: the Tower's five
# girders from roof to floor, and Vorrhallow's colonnade from high in the hall to the
# water. Now the Tower's trusses hang to their own depths and its posts rise to beams,
# and Vorrhallow's columns are broken off lower, each across its own fracture.
MID_RUN_MAX = 0.7  # the longest a mid column may run, as a share of the layer's height


def _hanging_truss(img, cx, length, seed):
    """A lattice truss hanging from the roof at `cx`: two chords with a zigzag web
    between them, `length` rows long, ending in a bracket plate, a pulley block and
    a short hook."""
    w = 14 * D
    x0 = cx - w // 2
    panel = w + 2 * D
    for y in range(length):
        for dx in (0, 1, 2, 3):
            put(img, x0 + dx, y, c("night-0" if dx == 0 else ("stone-1" if dx < 3 else "night-1")))
            put(img, x0 + w - 1 - dx, y, c("night-0" if dx == 0 else "night-1"))
        # The web: one diagonal a panel, alternating its lean, and a strut at each joint.
        k, t = divmod(y + int(hash2(seed, 5, 9) * panel), panel)
        u = t / panel if k % 2 == 0 else 1 - t / panel
        wx = x0 + 4 + int(u * (w - 10))
        for dx in range(2 * D):
            put(img, wx + dx, y, c("night-1" if dx else "stone-1"))
        if t < D:
            for dx in range(4, w - 4):
                put(img, x0 + dx, y, c("night-1"))
    # The bracket plate, the pulley block's wheel and a hook.
    for y in range(length, length + 4 * D):
        for dx in range(-2 * D, w + 2 * D):
            put(img, x0 + dx, y, c("stone-2" if y == length else ("night-0" if y >= length + 3 * D else "night-1")))
    wy = length + 10 * D
    for y in range(wy - 6 * D, wy + 6 * D):
        for x in range(cx - 6 * D, cx + 6 * D):
            r = math.hypot(x - cx + 0.5, y - wy + 0.5)
            if r < 6 * D:
                col = "night-0" if r > 5 * D or r < 1.5 * D else ("stone-1" if x < cx and y < wy else "night-1")
                put(img, x, y, c(col))
    for y in range(wy + 6 * D, wy + 10 * D):
        put(img, cx, y, c("stone-2"))
        put(img, cx + 1, y, c("stone-1"))
    for dx in range(-2 * D, D):
        put(img, cx + dx, wy + 10 * D, c("stone-2"))
    put(img, cx - 2 * D, wy + 10 * D - 1, c("stone-2"))


def _rising_post(img, cx, height, reach, cs):
    """A bolted post rising `height` rows from the floor at `cx`, with a cap plate
    and a beam `reach` either side carried on two knee braces; `cs` are its bolt
    courses."""
    w = 10 * D
    x0, top = cx - w // 2, BG_H - height
    for y in range(top, BG_H):
        for dx in range(w):
            edge = dx in (0, w - 1)
            col = "night-0" if edge else ("stone-1" if dx < 3 else "night-1")
            if (not edge) and y in cs:
                col = "stone-2"  # a bolt course, weathered off the fixed period
            put(img, x0 + dx, y, c(col))
    # The beam on the cap plate, lit on its top, riveted, dark beneath.
    by = top - 6 * D
    for y in range(by, top):
        for x in range(cx - reach, cx + reach):
            col = "stone-2" if y == by else ("night-0" if y >= top - D else "night-1")
            if by + 2 * D <= y < top - 2 * D and (x - cx) % (8 * D) == 0:
                col = "stone-1"
            put(img, x, y, c(col))
    # Knee braces from the post's sides up to the beam's underside.
    run = int(reach * 0.6)
    for side in (-1, 1):
        for t in range(run - w // 2):
            x = cx + side * (w // 2 + t)
            y = top + run - w // 2 - t
            for th in range(3 * D):
                put(img, x, y - th, c("night-0" if th in (0, 3 * D - 1) else "night-1"))


def tower_mid():
    img = Image.new("RGBA", (BG_W, BG_H), CLEAR)
    rng = random.Random(22)
    # The mid girders break (bible 12.120): none runs the room's height. Lattice
    # trusses hang from the roof, each to its own depth, and end in a pulley block;
    # between them, bolted posts rise from the floor and carry a beam on knee braces.
    bay = BG_W // 5
    for i in range(5):
        _hanging_truss(img, i * bay + rng.randrange(-10, 11) * D, int(BG_H * rng.uniform(0.32, MID_RUN_MAX - 0.05)), i)
    for i in range(5):
        if i == 2:
            continue  # one bay stands open to the far wall
        h = int(BG_H * rng.uniform(0.26, 0.44))
        _rising_post(img, i * bay + bay // 2 + rng.randrange(-10, 11) * D, h, rng.randrange(18, 28) * D,
                     masonry_courses(BG_H - h, BG_H, 500 + i, 24 * D))
    # Chains and hanging lamps.
    for i in range(7):
        x = rng.randrange(BG_W)
        length = rng.randrange(60, 220) * D
        for y in range(0, length):
            if (y // 4) % 2 == 0:
                put(img, x, y, c("stone-2"))
                put(img, x + 1, y, c("stone-1"))
            else:
                put(img, x - 1, y, c("stone-2"))
                put(img, x + 2, y, c("stone-1"))
        for dy in range(12):
            half = 3 + dy // 3 if dy < 9 else 6
            for dx in range(-half, half + 1):
                col = "stone-2" if dy < 3 or abs(dx) == half or dy > 9 else ("gold-6" if abs(dx) < 2 else "ember-4")
                put(img, x + dx, length + dy, c(col))
        for r, alpha in ((20, 110), (28, 60)):
            for k in range(96):
                ang = k / 96 * math.tau
                px = x + int(math.cos(ang) * r)
                py = length + 8 + int(math.sin(ang) * r)
                if k % 2 == 0 and 0 <= py < BG_H and img.getpixel((px % BG_W, py))[3] == 0:
                    put(img, px, py, c("ember-3", alpha))
    return img


def fog_color():
    """Grey-green fog (bible 12: The Haar is grey-green, bone and lantern yellow)."""
    return blend(c("stone-4"), c("leaf-4"), 70)


def fog_band(img, y0, h, alpha, seed):
    """A drifting band of fog: soft noise, thinning at its top and bottom, in
    three dithered steps of density."""
    col = fog_color()
    for y in range(max(0, y0), min(BG_H, y0 + h)):
        k = 1 - abs((y - y0) / h * 2 - 1)
        for x in range(BG_W):
            n = wrap_noise(x / (90 * D), y / (20 * D), seed, BG_W // (90 * D)) * (0.4 + 0.6 * k)
            if n < 0.3:
                continue
            step = 1 if n < 0.42 else (2 if n < 0.55 else 3)
            if step == 1 and (x + y) % 2:
                continue
            a = alpha * step // 3
            under = img.getpixel((x % BG_W, y))
            put(img, x, y, (col[0], col[1], col[2], a) if under[3] == 0 else blend(under, col, a))


def blend(under, over, alpha):
    k = alpha / 255
    return tuple(int(under[i] * (1 - k) + over[i] * k) for i in range(3)) + (max(under[3], alpha),)


def put_block(img, x, y, col):
    """Sets the whole world pixel (a D by D block) that (x, y) falls in."""
    bx, by = int(x) // D * D, int(y) // D * D
    for dy in range(D):
        for dx in range(D):
            put(img, bx + dx, by + dy, col)


def step_up(name):
    """The palette name one step lighter on the same ramp."""
    ramp, n = name.rsplit("-", 1)
    return f"{ramp}-{min(7, int(n) + 1)}"


LIMB_KNOT = 0.012  # the chance of a knot, a texel along a limb


def dead_limb(img, x0, y0, length, w, ang, col, rng, depth=0, bend=0.0, forks=2, lit=None):
    """A bare, crooked limb with twigs forking off it, leaning by `bend` over its length.
    Returns the points along its middle. Seat it past the layer's edge: a limb that starts
    in open air shows its square end (design bible 12.214). `forks` is how many times a
    twig may fork again. `lit` is the tone of the bark turned to the light at the upper
    left, by default a step up from `col`.

    Painted at the hero's own grain (design bible 12.229, pass 807). In whole world
    pixels (12.186) it was twice as coarse as he is; before that it was a smooth even
    curve, which read as vector art. What keeps it from that now is the bark: a lit
    side broken into streaks, a flank that steps in and out, knots, and a stub where a
    twig broke off.
    """
    x, y = float(x0), float(y0)
    path = []
    lit = lit or step_up(col)
    # The bark's own draws, so the limb's course never depends on them.
    bark = random.Random(int(x0 * 31 + y0 * 17 + length * 7 + w))
    flank = [0, 0]
    streak = 0
    knot = 0
    for t in range(length):
        ang += rng.uniform(-0.04, 0.04) + bend / length
        x += math.cos(ang)
        y += math.sin(ang)
        ww = max(1, int(w * (1 - t / length)))
        ww = max(ww, D)
        nx, ny = -math.sin(ang), math.cos(ang)
        if nx + ny > 0:
            nx, ny = -nx, -ny  # across the limb, toward the light
        if ww > 2 * D and bark.random() < 0.09:
            side = bark.randrange(2)
            flank[side] = bark.choice((-1, 0, 0, 1))
        if knot == 0 and ww > 3 * D and bark.random() < LIMB_KNOT:
            knot = 2 * D + 3
        if streak == 0 and bark.random() < 0.14:
            streak = bark.randint(4, 16)
        swell = 1 if knot else 0
        knot, gap = max(0, knot - 1), streak > 0
        streak = max(0, streak - 1)
        near = ww / 2 + flank[0] + swell
        far = -(ww / 2 + flank[1] + swell)
        k = far
        while k < near:
            on = near - k <= max(1.0, ww * 0.22) and ww > D
            # A streak of shade cuts the lit side, and one of light the body.
            if ww > 3 * D and gap and near - k < ww * 0.5:
                on = not on
            put(img, int(x + nx * k), int(y + ny * k), c(lit if on else col))
            k += 0.5
        if ww > 2 * D and bark.random() < 0.006:
            # A stub, where a twig broke off.
            out = bark.choice((-1, 1))
            for i in range(bark.randint(D, 3 * D)):
                for j in range(max(1, D - i // D)):
                    put(img, int(x + nx * out * (ww / 2 + i) + math.cos(ang) * j),
                        int(y + ny * out * (ww / 2 + i) + math.sin(ang) * j), c(col))
        if depth < forks and t > length // 4 and rng.random() < 0.006:
            dead_limb(img, x, y, length // 2, max(1, ww - 1), ang + rng.choice([-0.8, 0.7]), col, rng, depth + 1, forks=forks, lit=lit)
        path.append((x, y))
    return path


HAAR_SEAM = (0.12, 0.34)  # where the sky turns from its dark step to its pale one, down the layer


def haar_far():
    img = Image.new("RGBA", (BG_W, BG_H), c("night-1"))
    # The murk is slate (12.203): a dark step above, the next below, and grain only on
    # the seam. It was a violet night steeped in green by a blend, a colour of its own on
    # every row.
    for y in range(BG_H):
        lit = (y / BG_H - HAAR_SEAM[0]) / (HAAR_SEAM[1] - HAAR_SEAM[0])
        for x in range(BG_W):
            put(img, x, y, c("slate-1" if lit > hash2(x // D, y // D, 9) else "slate-0"))
    rng = random.Random(31)
    # Far limbs of the Tree, drowned in fog: the lower, the paler.
    for i in range(9):
        x0 = rng.randrange(BG_W)
        # Seated under the layer's foot, so none shows a sawn end (12.214).
        dead_limb(img, x0, BG_H + 8 * D, rng.randrange(260, 440) * D, rng.randrange(10, 22) * D,
                  -math.pi / 2 + rng.uniform(-0.6, 0.6), "night-0" if i % 3 else "night-1", rng)
    for k, y in enumerate(range(60 * D, BG_H, 70 * D)):
        fog_band(img, y, 50 * D, 130, 40 + k)
    # Will-o'-lanterns, far off in the murk.
    for _ in range(26):
        glow_dot(img, rng.randrange(BG_W), rng.randrange(BG_H // 3, BG_H), "gold-5", "gold-2", rng.choice([0, 0, 1]))
    far_motes(img, rng, ["leaf-2", "gold-4", "sky-2"], glows=4)
    return img


def haar_mid():
    img = Image.new("RGBA", (BG_W, BG_H), CLEAR)
    rng = random.Random(32)
    # Limbs reaching down out of the murk overhead, hung with moss. Each is seated past
    # the layer's top, so none shows a sawn end (12.214).
    for i in range(6):
        way = 1 if i % 2 == 0 else -1
        path = dead_limb(img, (i + rng.uniform(0.2, 0.8)) * BG_W / 6, -8 * D, rng.randrange(200, 360) * D,
                         rng.randrange(8, 14) * D, math.pi / 2 - way * rng.uniform(0.5, 1.0), "night-0", rng,
                         bend=-way * rng.uniform(0.3, 0.7))
        # Moss beards dripping off the limb, each from a place on it.
        for k in range(rng.randrange(6, 12)):
            hx, hy = path[rng.randrange(len(path) // 5, len(path) * 4 // 5)]
            length = rng.randrange(14, 50) * D
            for yy in range(length):
                sway = int(math.sin(yy * 0.05 + k) * 2 * D)
                col = "leaf-1" if yy < length * 0.7 else "stone-2"
                if hash2(k, yy // 3, i) > 0.15:
                    put(img, hx + sway, hy + yy, c(col))
                    if yy < length // 2:
                        put(img, hx + sway + 1, hy + yy, c("night-1"))
    # Lanterns on cords, each with a soft halo.
    for i in range(5):
        x = rng.randrange(BG_W)
        length = rng.randrange(40, 200) * D
        for y in range(length):
            put(img, x, y, c("stone-2" if y % 6 else "stone-3"))
        for dy in range(14):
            half = 4 if 2 < dy < 12 else 2
            for dx in range(-half, half + 1):
                col = "night-0" if dy in (0, 13) or abs(dx) == half else ("gold-6" if abs(dx) < 2 and 4 < dy < 10 else "gold-4")
                put(img, x + dx, length + dy, c(col))
        lamplight(img, x, length + 7, 42)
    # Wisps of near fog.
    for k, y in enumerate(range(30 * D, BG_H, 110 * D)):
        fog_band(img, y + rng.randrange(0, 30) * D, 34 * D, 80, 60 + k)
    return img


# How a cloud's puffs hang: each is a ball above its middle and a shallow bowl under it.
CLOUD_BELLY = 0.35


def cloud_cells(cx, cy, w, h, rng):
    """{(wx, wy): 0 lit | 1 body | 2 shade} for one cloud, in world pixels.

    A run of uneven puffs along the base, small at the ends, and a crown heaped on it a
    little off the middle (design bible 12.214, pass 792). Each puff overlaps the next, is
    round above and shallow below, and the cloud is lit as one soft mass, so it ends in its
    own belly. It was nine discs dropped at random and cut off flat at the base: some hung
    apart from the rest, and the pass 790 grade read them as clipped discs.
    """
    w, h, cx, cy = w / D, h / D, cx / D, cy / D
    peak = rng.uniform(-0.3, 0.3)
    puffs = []
    x = -0.5
    while x < 0.5:
        r = h * (0.16 + 0.3 * max(0.0, 1 - abs(x * 2 - peak)) ** 0.7) * rng.uniform(0.8, 1.2)
        puffs.append((cx + x * w, cy - r * 0.3 - rng.uniform(0, 0.72) * min(r, h * 0.33), r))
        x += r * rng.uniform(0.65, 0.95) / w
    for t, lift, size in ((-0.13, 0.34, 0.3), (0.02, 0.5, 0.36), (0.16, 0.3, 0.28)):
        puffs.append((cx + (peak / 2 + t * rng.uniform(0.8, 1.3)) * w, cy - h * lift, h * size * rng.uniform(0.9, 1.15)))
    # How far the mass stands toward you at each cell.
    height = {}
    for px, py, r in puffs:
        for wy in range(int(py - r) - 1, int(py + r * CLOUD_BELLY) + 2):
            for wx in range(int(px - r) - 1, int(px + r) + 2):
                nx, ny = (wx + 0.5 - px) / r, (wy + 0.5 - py) / r
                if ny > 0:
                    ny /= CLOUD_BELLY
                q = 1 - nx * nx - ny * ny
                if q > 0:
                    height[(wx, wy)] = max(height.get((wx, wy), 0), math.sqrt(q) * r)
    cells = {}
    for wx, wy in height:
        # The slope over a few cells, so the creases between puffs are soft.
        gx = sum(height.get((wx + 2, wy + k), 0) - height.get((wx - 2, wy + k), 0) for k in (-1, 0, 1)) / 12
        gy = sum(height.get((wx + k, wy + 2), 0) - height.get((wx + k, wy - 2), 0) for k in (-1, 0, 1)) / 12
        light = (0.5 * gx + 0.85 * gy) / math.sqrt(1 + gx * gx + gy * gy)
        light -= 0.5 * (wy - (cy - h * 0.55)) / h
        cells[(wx, wy)] = 0 if light > 0.34 else (2 if light < -0.3 else 1)
    # Thin scud trailing off both ends.
    for side in (-1, 1):
        x0, wy = int(cx + side * w * 0.45), int(cy + rng.uniform(-0.08, 0.02) * h)
        length = int(w * rng.uniform(0.12, 0.26))
        for k in range(length):
            for d in range(2 if k < length * 0.6 else 1):
                cells.setdefault((x0 + side * k, wy - d), 2)
    return cells


def cloud(img, cx, cy, w, h, rng, top="sky-7", body="sky-6", shade="sky-5"):
    """A heaped cloud, lit from the top left, in whole world pixels (`cloud_cells`)."""
    for (wx, wy), tone in cloud_cells(cx, cy, w, h, rng).items():
        put_block(img, wx * D, wy * D, c((top, body, shade)[tone]))


# A bough's tones: its lit edge, its bark, its shaded side and its furrows.
BOUGH_BARK = ("bark-4", "bark-3", "bark-2", "bark-1")


def bough_cells(x0, y0, length, w, ang, bend, rng, depth=0, cells=None, tips=None):
    """{(wx, wy): 0 lit | 1 bark | 2 shade | 3 furrow} for a bough and its forks, in world
    pixels, and the twigs' ends as (x, y, angle) in render pixels.

    It swells a little at its seat, thins to a point, and leans by `bend` over its length.
    Give it a seat past the layer's top or bottom edge: a limb that starts in open air
    shows its square end (design bible 12.214).
    """
    if cells is None:
        cells, tips = {}, []
    x, y, wander = float(x0), float(y0), rng.uniform(0, 6)
    forks = [rng.uniform(0.25, 0.42), rng.uniform(0.48, 0.62), rng.uniform(0.68, 0.84)][depth:] if depth < 2 else []
    side = rng.choice((-1, 1))
    for t in range(0, length, D):
        k = t / length
        ang += bend * D / length + 0.012 * math.sin(k * 9 + wander)
        x += math.cos(ang) * D
        y += math.sin(ang) * D
        half = max(0.5, w / D / 2 * (1 - k) ** 0.8 * (1 + 0.35 * max(0, 1 - k * 7)))
        nx, ny = -math.sin(ang), math.cos(ang)
        up = 1 if nx * -0.45 + ny * -0.9 > 0 else -1  # which side of it looks at the light
        for i in range(-int(half * 2) - 1, int(half * 2) + 2):
            d = i / 2
            if abs(d) > half:
                continue
            wx, wy = math.floor(x / D + nx * d), math.floor(y / D + ny * d)
            e = d / half * up if half > 0.6 else 0
            tone = 0 if e > 0.55 else (2 if e < -0.3 else 1)
            if half > 2 and tone and hash2(int(t / D) // 7, int(d * 1.3 + 40), 17) > 0.72:
                tone = 3
            cells[(wx, wy)] = tone
        if forks and k > forks[0]:
            forks.pop(0)
            side = -side
            bough_cells(x, y, int(length * (1 - k) * rng.uniform(0.75, 1.0)), max(D * 1.5, w * (1 - k) * 0.7),
                        ang + side * rng.uniform(0.45, 0.85), -side * rng.uniform(0.2, 0.6), rng, depth + 1, cells, tips)
    tips.append((x, y, ang))
    return cells, tips


def leaf_spray(img, x, y, ang, n, size, rng, tones):
    """A spray of `n` leaves off a twig's end, the lowest first: each blade is lit on one
    side of its midrib and shaded on the other. `tones` is (lit, body, shade, vein)."""
    order = sorted(range(n), key=lambda i: -abs(i - (n - 1) / 2))
    for i in order:
        a = ang + (i - (n - 1) / 2) * 0.62 + rng.uniform(-0.15, 0.15)
        a += 0.35 * math.cos(a)  # they hang a little
        length = size * rng.uniform(0.75, 1.1)
        cx, cy = x + math.cos(a) * length * 0.55, y + math.sin(a) * length * 0.55
        ca, sa = math.cos(a), math.sin(a)
        up = 1 if sa * 0.45 - ca * 0.9 > 0 else -1
        for (wx, wy), tone in leaf_cells(cx, cy, length, length * 0.42, a).items():
            across = (-sa * (wx + 0.5 - cx / D) + ca * (wy + 0.5 - cy / D)) * up
            if tone == "vein" and abs(across) < 0.5:
                col = tones[3]
            elif across > 0:
                col = tones[0] if tone == "vein" else tones[1]
            else:
                col = tones[3] if tone == "vein" else tones[2]
            put_block(img, wx * D, wy * D, c(col))


# The great leaves' side veins (design bible 12.188): one every LEAF_VEIN_STEP world
# pixels along the midrib, raked toward the tip, on blades at least LEAF_VEIN_MIN wide.
LEAF_VEIN_STEP = 6
LEAF_VEIN_MIN = 12
LEAF_VEIN_RAKE = 0.8


def leaf_cells(cx, cy, length, width, ang):
    """{(wx, wy): "body" | "vein"} for one great leaf, in world pixels.

    The blade is a lens (two parabolas meeting in a point at each end) `length` by
    `width` render pixels, turned by `ang` about (cx, cy). A world pixel is in the
    blade when its centre is; the rim (a cell with open air on one of its four sides),
    the midrib and the raked side veins take the vein tone.
    """
    ca, sa = math.cos(ang), math.sin(ang)
    half_l, half_w = length / D / 2, width / D / 2
    wcx, wcy = cx / D, cy / D
    reach = int(half_l) + 2
    local = {}
    for wy in range(int(wcy) - reach, int(wcy) + reach + 1):
        for wx in range(int(wcx) - reach, int(wcx) + reach + 1):
            dx, dy = wx + 0.5 - wcx, wy + 0.5 - wcy
            t, d = ca * dx + sa * dy, -sa * dx + ca * dy
            if abs(t) < half_l and abs(d) <= half_w * (1 - (t / half_l) ** 2):
                local[(wx, wy)] = (t, d)
    cells = {}
    for (wx, wy), (t, d) in local.items():
        rim = any(n not in local for n in ((wx - 1, wy), (wx + 1, wy), (wx, wy - 1), (wx, wy + 1)))
        rib = abs(d) < 0.5
        side = (half_w * 2 >= LEAF_VEIN_MIN and abs(d) >= 1.5
                and (t + half_l - abs(d) * LEAF_VEIN_RAKE) % LEAF_VEIN_STEP < 1)
        cells[(wx, wy)] = "vein" if rim or rib or side else "body"
    return cells


def leaf_shape(img, cx, cy, length, width, ang, col, vein, rng):
    """One great leaf of the canopy: a pointed blade with a rim, a midrib and side veins.

    Painted in whole world pixels (`leaf_cells`, design bible 12.188, pass 763). The
    blade was stamped a texel at a time along a turned axis, which left a smooth oval
    edge and a texel-fine dither of holes across the blade, behind tiles drawn in
    stepped clusters.
    """
    for (wx, wy), tone in leaf_cells(cx, cy, length, width, ang).items():
        put_block(img, wx * D, wy * D, c(vein if tone == "vein" else col))


def boughs_far():
    """Open sky. The far boughs drawn over it were a web of thin lines; the great crowns of
    the ridge stand there now (design bible 12.262)."""
    img = Image.new("RGBA", (BG_W, BG_H), c("sky-6"))
    gradient(img, "sky-5", "sky-7")
    rng = random.Random(41)
    for _ in range(9):
        cloud(img, rng.randrange(BG_W), rng.randrange(120, 420) * D, rng.randrange(50, 110) * D, rng.randrange(24, 50) * D, rng)
    return img


# Each great bough of the mid layer: where it is seated across the layer (0 to 1), from
# the top edge or the foot, which way it reaches, its length and its girth in world px.
MID_BOUGHS = ((0.06, "top", 1, 330, 20), (0.47, "foot", -1, 400, 24), (0.62, "top", 1, 300, 17), (0.9, "foot", 1, 340, 18))
MID_LEAF = (("leaf-4", "leaf-3", "leaf-2", "leaf-1"), ("leaf-3", "leaf-2", "leaf-1", "leaf-0"))


def boughs_mid():
    """Great boughs crossing the canopy, each grown in from past the layer's edge, with
    sprays of leaves at the ends of their twigs (design bible 12.214)."""
    img = Image.new("RGBA", (BG_W, BG_H), CLEAR)
    rng = random.Random(42)
    for at, seat, way, length, girth in MID_BOUGHS:
        down = 1 if seat == "top" else -1
        y0 = -10 * D if seat == "top" else BG_H + 10 * D
        ang = down * math.pi / 2 - way * down * 0.35
        cells, tips = bough_cells(at * BG_W, y0, length * D, girth * D, ang, -way * down * 0.9, rng)
        for back in (True, False):
            for i, (x, y, a) in enumerate(tips):
                if (i % 2 == 0) == back:
                    leaf_spray(img, x, y, a, rng.randrange(3, 6), rng.randrange(20, 32) * D, rng, MID_LEAF[back])
            if back:
                for (wx, wy), tone in cells.items():
                    put_block(img, wx * D, wy * D, c(BOUGH_BARK[tone]))
    return img


# Carillon's lightning is far weather (design bible 12.71, pass 584). The bolts are
# baked into the far layer and never go out, so at gold-7 with a crystal-6 halo they
# were the brightest marks in the room: the grade (pass 580) read the fight frame as
# noisy, three white ropes hanging behind the foes. A far bolt is now a dim violet
# thread, darker than anything a foe or a tell is drawn with.
FAR_BOLT = "crystal-4"
FAR_BOLT_GLOW = "crystal-3"
FAR_BOLT_GLOW_ALPHA = 90


def lightning(img, x, y0, y1, rng, col=FAR_BOLT, glow=FAR_BOLT_GLOW):
    """A jagged bolt from y0 down to y1, with a faint halo and a fork or two."""
    pts = [(x, y0)]
    while pts[-1][1] < y1:
        px, py = pts[-1]
        pts.append((px + rng.randrange(-8, 9) * D, py + rng.randrange(6, 16) * D))
    for (ax, ay), (bx, by) in zip(pts, pts[1:]):
        n = max(abs(bx - ax), abs(by - ay))
        for t in range(n + 1):
            xx = ax + (bx - ax) * t / max(n, 1)
            yy = ay + (by - ay) * t / max(n, 1)
            for dx in (-D, D):
                put(img, xx + dx, yy, c(glow, FAR_BOLT_GLOW_ALPHA))
            for k in range(D):
                put(img, xx + k, yy, c(col))
    if len(pts) > 3:
        fx, fy = pts[len(pts) // 2]
        lightning_fork = [(fx, fy)]
        for _ in range(3):
            px, py = lightning_fork[-1]
            lightning_fork.append((px + rng.choice([-1, 1]) * rng.randrange(4, 10) * D, py + rng.randrange(6, 12) * D))
        for (ax, ay), (bx, by) in zip(lightning_fork, lightning_fork[1:]):
            n = max(abs(bx - ax), abs(by - ay))
            for t in range(n + 1):
                put(img, ax + (bx - ax) * t / max(n, 1), ay + (by - ay) * t / max(n, 1), c(glow, 160))


def block(img, wx, wy, col):
    """Fills one world pixel (a D x D block) at world-pixel coordinates wx, wy, so a
    painted prop keeps the game's pixel grain instead of half-size atlas pixels."""
    for dy in range(D):
        for dx in range(D):
            put(img, wx * D + dx, wy * D + dy, col)


# The builds a sky island comes in (design bible 12.101, pass 625). The pass 620
# grade named "floating islands" among the copied props: every island was a wedge,
# a main point under its middle with lesser points beside it, so a sky of them was
# one outline at six sizes. `wedge` is that build; a `shelf` is a wide shallow slab
# with a ragged underside and no point; a `fang` is a narrow island on one long
# tooth of rock, deeper than it is wide; a `twin` hangs two points apart with a
# saddle between. Each habit sets how deep the island hangs for its width
# (`ISLAND_DEPTH`, as a share of the wedge's).
ISLAND_HABITS = ("wedge", "shelf", "fang", "twin")
ISLAND_DEPTH = {"wedge": 1.0, "shelf": 0.5, "fang": 1.3, "twin": 0.85}


def deal_habits(rng, n, habits):
    """`n` of `habits`, every one turning up before any comes again, and no two in a
    row the same."""
    out = []
    while len(out) < n:
        deal = list(habits)
        rng.shuffle(deal)
        if out and deal[0] == out[-1]:
            deal.append(deal.pop(0))
        out += deal
    return out[:n]


def island_spurs(rng, habit):
    """The hanging points of an island of this habit, each (where along the lip,
    -1 to 1; half width; depth, 0 to 1), and how deep its belly of earth is."""
    if habit == "shelf":
        # A slab: a deep even belly and stubby uneven points along it, none a leader.
        at = -0.7
        spurs = []
        while at < 0.75:
            spurs.append((at, rng.uniform(0.1, 0.2), rng.uniform(0.62, 1.0)))
            at += rng.uniform(0.28, 0.5)
        return spurs, 0.55
    if habit == "fang":
        # One long tooth a little off centre, and a short spur or two by its root.
        lean = rng.choice([-1, 1]) * rng.uniform(0.05, 0.2)
        spurs = [(lean, rng.uniform(0.34, 0.42), 1.0)]
        for _ in range(rng.randint(1, 2)):
            spurs.append((lean + rng.choice([-1, 1]) * rng.uniform(0.35, 0.6), rng.uniform(0.12, 0.18), rng.uniform(0.34, 0.46)))
        return spurs, 0.26
    if habit == "twin":
        # Two points parted by a saddle, one the longer.
        a, b = rng.uniform(-0.55, -0.38), rng.uniform(0.34, 0.52)
        long_first = rng.random() < 0.5
        spurs = [(a, rng.uniform(0.3, 0.38), 1.0 if long_first else 0.75),
                 (b, rng.uniform(0.3, 0.38), 0.75 if long_first else 1.0)]
        return spurs, 0.42
    spurs = [(rng.uniform(-0.25, 0.25), rng.uniform(0.18, 0.3), 1.0)]
    for _ in range(rng.randint(2, 4)):
        spurs.append((rng.uniform(-0.75, 0.75), rng.uniform(0.08, 0.18), rng.uniform(0.35, 0.7)))
    return spurs, 0.32


def island_cells(cx, cy, w, depth, seed, habit="wedge"):
    """The silhouette of a sky island on the world-pixel grid: {(x, y): k}, k the
    cell's depth below the lip (0 to 1). Built a column at a time: a rounded belly
    of earth under the lip, and beneath it the habit's points of rock
    (`island_spurs`), so the underside is a ragged cluster of hanging spurs and no
    two islands are the same triangle."""
    rng = random.Random(seed)
    x0, y0 = int(cx) // D, int(cy) // D
    half, rows = max(5, w // (2 * D)), max(8, depth // D)
    spurs, deep = island_spurs(rng, habit)
    cells = {}
    for x in range(x0 - half, x0 + half + 1):
        u = (x - x0) / half
        belly = deep * max(0.0, 1 - abs(u) ** 2) ** 0.7
        drop = belly
        for at, wd, ht in spurs:
            a = 1 - abs(u - at) / wd
            if a > 0:
                drop = max(drop, belly + (ht - belly) * a ** 1.6)
        drop *= 1 + 0.08 * (hash2(x, 0, seed) - 0.5)
        bottom = max(1, int(rows * drop))
        if abs(u) > 0.92:
            bottom = min(bottom, 2)  # a rounded shoulder under the lip's ends
        for j in range(bottom):
            cells[(x, y0 + j)] = j / rows
    return cells


def island_crags(cx, cy, w, seed):
    """The broken crown of a far island: {(x, y)} world pixels above its lip. Two to
    four crags of unlike heights lean on each other and fall away to both ends, so
    the top is a skyline of rock and never a level line to land on (12.209)."""
    rng = random.Random(seed + 2)
    x0, y0 = int(cx) // D, int(cy) // D
    half = max(5, w // (2 * D))
    crags = [(rng.uniform(-0.45, 0.45), rng.uniform(0.4, 0.6), 1.0)]
    for _ in range(rng.randint(1, 3)):
        crags.append((rng.uniform(-0.75, 0.75), rng.uniform(0.2, 0.36), rng.uniform(0.4, 0.8)))
    tall = max(9, int(half * rng.uniform(0.34, 0.48)))
    cells = set()
    for x in range(x0 - half, x0 + half + 1):
        u = (x - x0) / half
        rise = 0.16 * (1 - u * u)
        for at, wd, ht in crags:
            # A crag's west side is a slope, its east side breaks off steeper.
            side = wd * (1.25 if u < at else 0.7)
            rise = max(rise, ht * max(0.0, 1 - abs(u - at) / side))
        # Broken in steps two pixels wide, so no slope is a ruled line.
        rise = rise * tall + 2.4 * (hash2(x // 2, 5, seed) - 0.35)
        for j in range(1, int(rise) + 1):
            cells.add((x, y0 - j))
    return cells


def far_island(img, cx, cy, w, rng, habit="wedge"):
    """A sky island at middle distance, a crown of crags over a hanging root of rock
    (design bible 12.209), painted at the layer's own grain (12.228): the rock splits
    along flat faces as the range behind it does, lit from the upper left and dark
    along its east flank and underside. It was laid in blocks of two pixels, which the
    pass 805 grade read as chunkier than the hero."""
    depth = int(w * rng.uniform(0.6, 0.9) * ISLAND_DEPTH[habit])
    seed = int(cx) * 7919 + int(cy)
    cells = set(island_cells(cx, cy, w, depth, seed, habit)) | island_crags(cx, cy, w, seed)
    xs, ys = [x for x, _ in cells], [y for _, y in cells]
    pad = 6
    x0, y0 = min(xs) - pad, min(ys) - pad
    wide, tall = (max(xs) + pad + 1 - x0) * D, (max(ys) + pad + 1 - y0) * D
    rough = np.zeros((tall, wide), bool)
    for x, y in cells:
        rough[(y - y0) * D:(y - y0 + 1) * D, (x - x0) * D:(x - x0 + 1) * D] = True
    # Its outline is broken finer than the cells it was planned on.
    body = sum(np.roll(rough, (dy, dx), (0, 1)).astype(float) for dy in range(-D, D + 1) for dx in range(-D, D + 1))
    chip = crag.noise(wide, tall, 5, 5, seed % 9973)
    mask = body / (2 * D + 1) ** 2 + 0.8 * (chip - 0.5) > 0.5
    # Its columns slip by a few pixels, so no ledge of the crown runs level.
    chips = random.Random(seed + 3)
    slip, held = [], 0
    while len(slip) < wide:
        held = chips.choice([k for k in (-D, 0, D, 2 * D) if k != held])
        slip += [held] * chips.randint(2 * D, 6 * D)
    slip = np.array(slip[:wide])
    rows, columns = np.indices(mask.shape)
    mask = mask[(rows + slip) % tall, columns]
    mask = crag.gather(mask.astype(int), 2, 1, 1) == 1
    y, x = np.indices(mask.shape)
    u = (x - pad * D) / (wide - 2 * pad * D)
    lip = (int(cy) // D - y0) * D
    v = np.clip((y - lip) / max(1, tall - pad * D - lip), -0.5, 1)
    lit = crag.rock_light(wide, tall, max(14, w * 0.16), seed % 9973) + 0.75 - 1.05 * u - 0.75 * v
    tones = 1 + crag.cut(lit, (0.75, 0.05, -0.62))
    def out(dy, dx):
        return ~np.roll(mask, (-dy, -dx), (0, 1))
    tones = np.where(out(1, 0) | out(0, 1), np.maximum(tones, 3), tones)
    tones = np.where((out(-2, 0) | out(0, -2)) & (u < 0.75) & (v < 0.45) & (chip > 0.3), 0, tones)
    tones = crag.gather(tones, 5, 1, 1)
    left = int(cx) // D * D - (int(cx) // D - x0) * D
    for j, i in zip(*np.nonzero(mask)):
        put(img, left + i, y0 * D + j, c(MID_ISLAND_ROCK[tones[j, i]]))
    # Roots hang from its underside, thin and crooked.
    loc = random.Random(seed + 1)
    under = {i: np.nonzero(mask[:, i])[0].max() for i in range(wide) if mask[:, i].any()}
    for i in loc.sample(sorted(under)[4 * D:-4 * D], loc.randint(3, 5)):
        at = i
        for t in range(1, loc.randint(5, 15)):
            at += loc.choice((-1, 0, 0, 0, 1)) if t % 3 == 0 else 0
            put(img, left + at, y0 * D + under[i] + t, c(MID_ISLAND_ROCK[3]))


def ruined_spire(img, sx, base, sh):
    """A ruined tower on a far island, built of blocks like the range's (12.228): lit on
    its west, a broken crown and one warm window."""
    half = 5 * D
    seed = int(sx) * 31 + int(base)
    foot = int(base) + 2 * D
    block, joint = crag.walling(2 * half + 1, int(sh) + 4 * D, 3 * D, seed)
    for dx in range(-half, half + 1):
        top = int(base) - int(sh) + int(9 * D * hash2((dx + half) // (2 * D), 3, seed) ** 2)
        for y in range(top, foot):
            v = (dx + half) / (2 * half) + 0.34 * (block[y - foot, dx + half] - 0.5)
            tone = 0 if v < 0.12 else 1 if v < 0.42 else 2 if v < 0.76 else 3
            if joint[y - foot, dx + half] and block[y - foot, dx + half] > 0.35:
                tone = min(4, tone + 1)
            put(img, sx + dx, y, c(MID_ISLAND_ROCK[tone]))
    wy = int(base) - int(sh * 0.6)
    for y in range(wy, wy + 3 * D):
        put(img, sx - 1, y, c("gold-4"))
        put(img, sx, y, c("gold-5"))


SPIRES_SKY = ("night-0", "crystal-1")
SPIRES_CLOUD = ("crystal-2", "crystal-1", "night-1")


def spires_far():
    img = Image.new("RGBA", (BG_W, BG_H), c("crystal-1"))
    # A step darker than it was (night-1 to crystal-2, pass 584): the storm sky is the
    # ground the fight is read against, so it stays below the play field's values.
    # In torn bands, not a grain of single pixels (12.228).
    ramp = gradient_ramp(*SPIRES_SKY)
    n = len(ramp)
    drift = sum(weight * crag.noise(BG_W, BG_H, wide * D, tall * D, 510 + k)
                for k, (weight, wide, tall) in enumerate(((0.52, 110, 20), (0.28, 34, 7), (0.2, 9, 3))))
    level = np.arange(BG_H)[:, None] / (BG_H - 1) * n - 0.5 + (drift - 0.5) * 2.2
    sky = crag.gather(np.clip(np.round(level), 0, n - 1).astype(int), n, 1, 2)
    img = Image.fromarray(np.array([c(name) for name in ramp], np.uint8)[sky], "RGBA")
    rng = random.Random(51)
    # Storm banks rolling across a violet sky, a step darker with it.
    for _ in range(12):
        cloud(img, rng.randrange(BG_W), rng.randrange(80, 460) * D, rng.randrange(60, 130) * D, rng.randrange(26, 54) * D, rng,
              top=SPIRES_CLOUD[0], body=SPIRES_CLOUD[1], shade=SPIRES_CLOUD[2])
    for _ in range(3):
        x = rng.randrange(BG_W)
        lightning(img, x, rng.randrange(60, 160) * D, rng.randrange(260, 400) * D, rng)
    # The far spires of the Tree's crown, faint against the storm.
    # Few and stout, with one fork each time: finer twigs crossed into a web of hairlines.
    for k in range(4):
        x0 = int((k + rng.uniform(0.2, 0.8)) * BG_W / 4)
        dead_limb(img, x0, BG_H, rng.randrange(260, 420) * D, rng.randrange(12, 20) * D,
                  -math.pi / 2 + rng.uniform(-0.3, 0.3), "night-1", rng, forks=1)
    far_motes(img, rng, ["crystal-2", "sky-2", "gold-3"], glows=5)
    return img


# Where spires_mid put its islands, each (cx, cy, w, habit), for the guard in test_tilegen.py.
SPIRES_ISLANDS = []

# The Spires' far islands sit back in the storm (design bible 12.170, pass 693). The
# pass 690 grade read the sky steps' platforms as "three materials (stone slab,
# crystal rock, grass)": the mid layer's islands were painted in the play keels' own
# ramp (crystal-3 down to night-1, StoneKeel.ROCK), closed by the play layer's
# near-black keyline and capped with the meadows' bright grass, so at middle distance
# they read as platforms of a third material beside the real decks. A far island
# keeps its build and its place but drops a step of value, its keyline and its green:
# its rim and lit face are the keels' mid and shadow tones, and its outline is the
# night it hangs in. Its lip was storm-dulled moss until the pass 785 grade read that
# level line as "the same grass line as real platforms": it is broken crags now (12.209).
MID_ISLAND_ROCK = ("crystal-2", "night-2", "crystal-1", "night-1", "crystal-0")  # rim, lit, mid, shadow, cleft


def spires_mid():
    img = Image.new("RGBA", (BG_W, BG_H), CLEAR)
    rng = random.Random(52)
    # Sky islands adrift at middle distance, a ruined spire on one or two. Each is
    # dealt a habit (12.101): a rng of their own, so the islands stay where they were.
    habits = deal_habits(random.Random(1052), 6, ISLAND_HABITS)
    SPIRES_ISLANDS.clear()
    for i in range(6):
        cx = (i + rng.uniform(0.1, 0.9)) * BG_W / 6
        cy = rng.randrange(140, 400) * D
        w = rng.randrange(50, 110) * D
        if habits[i] == "fang":
            w = int(w * 0.7)  # a fang is a narrow island
        elif habits[i] == "shelf":
            w = int(w * 1.2)
        SPIRES_ISLANDS.append((cx, cy, w, habits[i]))
        far_island(img, cx, cy, w, rng, habits[i])
        if rng.random() > 0.5:
            sx, sh = cx + rng.uniform(-0.2, 0.2) * w, rng.randrange(40, 90) * D
            ruined_spire(img, sx, cy, sh)
    return img


# Vorrhallow's stillglass grows out of the stone (design bible 12.51, pass 563). The
# independent grade (pass 560) read the backdrops' crystals as "floating spears,
# attached to no rock": the far layer scattered its clusters anywhere, sky included,
# and the mid layer ran one thin needle from the middle of each column. A growth now
# has a seat (a point on a pillar's face and the way the face looks), a fan of
# broad-based shards around that normal, cracks run back into the stone, and a dark
# crust across the root. The painters record their seats here so the guard in
# test_tilegen.py can find them.
STILLGLASS_SEATS = {}


def stillglass_shard(img, rx, ry, ang, length, width, cols):
    """One faceted shard: rooted at world pixel rx, ry, pointing along `ang` (0 is
    up, positive leans right), `width` across at the root. The facet turned to the
    top-left light is `cols[1]` with a rim of `cols[0]`; the facet turned away is
    `cols[2]`.

    Cut at the hero's own grain (design bible 12.229, pass 807), a texel at a time
    from its planes: a prism that narrows a little to its shoulder and is beveled
    from there to the point. It was laid in whole world pixels, twice his grain.
    """
    ax, ay = math.sin(ang), -math.cos(ang)
    px, py = math.cos(ang), math.sin(ang)
    lit_side = -1 if (px + py) > 0 else 1
    texel = 1 / D
    half0 = width / 2
    shoulder = 0.62 * length
    # A flaw crosses the lit facet somewhere below the shoulder.
    flaw = (0.2 + 0.35 * hash2(int(rx * 3), int(ry * 5), int(length * 7))) * length
    ex, ey = abs(ax) * length + abs(px) * half0 + 2, abs(ay) * length + abs(py) * half0 + 2
    for y in range(int((ry - ey) * D), int((ry + ey) * D) + 1):
        for x in range(int((rx - ex) * D), int((rx + ex) * D) + 1):
            qx, qy = (x + 0.5) * texel - rx, (y + 0.5) * texel - ry
            t = qx * ax + qy * ay
            if not -2 <= t < length:
                continue
            k = (qx * px + qy * py) * lit_side  # over 0 on the side of the light
            if t < shoulder:
                half = half0 * (1 - 0.3 * max(t, 0) / shoulder)
            else:
                half = half0 * 0.7 * (length - t) / (length - shoulder)
            half = max(half, texel * 0.75)
            if abs(k) > half:
                continue
            # The ridge between the facets runs to the point from the shaded side.
            ridge = -0.22 * half
            bevel = t > shoulder and k > ridge + (half - ridge) * 0.45
            if k > half - texel * 1.5 and half > texel * 2 or bevel:
                col = cols[0]
            elif k >= ridge:
                col = cols[2] if abs(t - flaw - k * 0.8) < texel * 0.6 else cols[1]
            elif k < -half + texel and half > texel * 3 and t < shoulder:
                col = cols[1]  # the far edge takes a little light back
            else:
                col = cols[2]
            put(img, x, y, c(col))


# Glass grows through its stone (design bible 12.115, pass 639). The pass 635 grade
# still read the hall's near shards as floating: each growth met its column at one
# dark crust, and the stone a hand's width away was untouched, so nothing said the
# glass had come from inside the column. Lit seams now run from each root back into
# the stone, up and down the column along its courses, thinning as they go.
VEIN_COUNT = 3
VEIN_REACH = (20, 38)


def stillglass_veins(img, rx, ry, face, cols):
    """Seams of glass from a root at world pixel rx, ry on a face whose normal is
    `face`, running back into the stone: `cols` is the seam's lit body and its dark
    edge. Their own rng (seeded by the seat), so a layer's other draws keep theirs.
    Walked in texels (12.229). Returns the world pixels of the lit body."""
    rng = random.Random(rx * 7919 + ry * 104729)
    nx = round(math.sin(face))  # out of the face: +1 a right face, -1 a left one
    lit = []
    for k in range(VEIN_COUNT):
        x, y = (rx - nx * (1 + k)) * D, (ry + rng.randint(-2, 2)) * D
        up = -1 if k % 2 == 0 else 1
        length = rng.randint(*VEIN_REACH) * D
        for t in range(length):
            # Mostly along the column (its courses run down it), now and then a step
            # further into the stone; never back out of the face.
            if rng.random() < 0.15:
                x -= nx
            else:
                y += up
            edge = t > length * 0.72
            put(img, x, y, c(cols[1] if edge else cols[0]))
            if not edge:
                lit.append((x // D, y // D))
                if t < length * 0.3:
                    put(img, x - nx, y, c(cols[0]))  # broad at its root
                    put(img, x - nx * 2, y, c(cols[1]))
                else:
                    put(img, x - nx, y, c(cols[1]))  # its shadowed side, deeper in
    return lit


# A growth has a habit (design bible 12.100, pass 624). The independent grade (pass
# 620) read the hall's stillglass as "one crystal cluster at several angles": every
# growth was a leader with two or three lesser shards fanned beside it, so each was
# the same outline turned. There are four habits now, and they differ in outline:
#   spray  a leader with lesser shards fanned beside it (the old growth)
#   blade  one long narrow shard and a short spur at its root
#   druse  a low, wide crust of short stubby points, none of them a leader
#   twin   two shards of nearly one length, parting from one root
# A painter deals them out with `stillglass_habits`, so no two growths in a row
# share one.
STILLGLASS_HABITS = ("spray", "blade", "druse", "twin")


def stillglass_habits(rng, n):
    """`n` habits in which every habit turns up before any comes again, and no two
    in a row are the same."""
    return deal_habits(rng, n, STILLGLASS_HABITS)


def stillglass_growth(img, rx, ry, face, lean, rng, reach, width, cols, crust="crystal-1", glow=None, habit="spray",
                      stone=None, chip="stone-2", veins=None):
    """A seated cluster of stillglass at world pixel rx, ry on a stone face whose
    normal is `face` (0 is up, positive turns right; a pillar's right face is pi/2):
    the glass's light on the stone round its root (`glow`: far and near tones, or
    None), cracks into the stone, chips of stone burst out of the face, a leader
    along `lean` with shorter shards fanned beside it, their roots spread along the
    face, and a crust laid on the face over them. `stone`, if given, is the set of
    colours the glow may fall on (a layer drawn over its own sky), and `chip` the
    tone of the burst stone (None: no chips, and no draws on `rng` for them).
    `veins` (a body and an edge tone, or None) runs lit seams of glass from the
    root back through the stone (see `stillglass_veins`)."""
    tx, ty = math.cos(face), math.sin(face)  # along the face
    nx, ny = math.sin(face), -math.cos(face)  # out of it
    span = width * 0.9
    if glow:
        # The glass lights its own stone (bible 12.82, pass 597): the pass 595 grade
        # still read the hall's crystals as unanchored, because the pillar behind each
        # stayed one dark value right up to the glass. A dithered pool of wine light
        # now falls on the stone (only where there is stone) round the root, the near
        # tone close in, thinning out to `reach`.
        r = reach * 0.9
        for y in range(int((ry - r) * D), int((ry + r) * D) + 1):
            for x in range(int((rx - r) * D), int((rx + r) * D) + 1):
                d = math.hypot(x / D - rx, (y / D - ry) * 0.8) / r
                if d >= 1 or not (0 <= x < img.width and 0 <= y < img.height):
                    continue
                here = img.getpixel((x, y))
                if here[3] == 0 or here == c("night-0"):
                    continue  # open air, and the mortar courses, stay as they are
                if stone is not None and here[:3] not in stone:
                    continue  # the sky behind a far pillar stays sky
                # An ordered dither, so the pool reads as light and not as noise.
                bayer = BAYER4[y % 4][x % 4] / 16
                lit = (1 - d) ** 1.2
                if lit > bayer + 0.5:
                    put(img, x, y, c(glow[1]))
                elif lit > bayer * 0.8:
                    put(img, x, y, c(glow[0]))
    if veins:
        # Under the glass and its crust, so no seam is drawn over a shard; they
        # reach past the crust's ends.
        stillglass_veins(img, rx, ry, face, veins)
    # Cracks run back into the stone from the root.
    for _ in range(3):
        a = face + math.pi + rng.uniform(-0.9, 0.9)
        u = rng.uniform(-span, span)
        for i in range(rng.randint(3, 7) * D):
            put(img, int(round((rx + tx * u) * D + math.sin(a) * i)), int(round((ry + ty * u) * D - math.cos(a) * i)), c("night-0"))
    # The lesser shards first, so the leader lies over them. None leans back into
    # the stone: each stays within 1.2 rad of the face's normal.
    def shard(f, length, wide, u=None):
        """A shard turned `f` from the lean, its root `u` along the face (by
        default as far along as it is turned)."""
        ang = face + max(-1.2, min(1.2, lean + f - face))
        u = (f / 0.7) * span if u is None else u
        stillglass_shard(img, rx + tx * u, ry + ty * u, ang, length, wide, cols)

    if habit == "blade":
        # One long narrow shard, and a short spur beside its root on the side it
        # leans away from.
        side = -1 if (lean - face) > 0 else 1
        shard(side * rng.uniform(0.5, 0.8), reach * rng.uniform(0.3, 0.4), width * 0.6)
        stillglass_shard(img, rx, ry, lean, reach * 1.1, width * 0.88, cols)
    elif habit == "druse":
        # A low wide mound of stubby points grown into each other: four to six along
        # the face at uneven steps, broad enough to overlap, the middle ones the
        # tallest (half a leader's reach) and the end ones splayed along the face.
        n = rng.randint(4, 6)
        at = sorted(rng.uniform(-1, 1) for _ in range(n))
        for k in sorted(range(n), key=lambda k: abs(at[k]), reverse=True):
            f = face - lean + (lean - face) * 0.35 + at[k] * 0.8 + rng.uniform(-0.1, 0.1)
            tall = 0.52 - abs(at[k]) * 0.24 + rng.uniform(-0.05, 0.05)
            shard(f, reach * tall, width * rng.uniform(0.7, 0.95), at[k] * span * 1.1)
    elif habit == "twin":
        # Two broad shards of nearly one length parting a little from one root, and
        # a short third low on the far side of the lean.
        part = rng.uniform(0.2, 0.28)
        low = 1 if (lean - face) > 0 else -1
        shard(low * rng.uniform(0.75, 0.95), reach * rng.uniform(0.3, 0.42), width * 0.6)
        shard(part, reach * rng.uniform(0.8, 0.9), width * 0.85, span * 0.4)
        shard(-part, reach, width * 0.9, -span * 0.4)
    else:
        for f in sorted((rng.uniform(-0.7, 0.7) for _ in range(rng.randint(2, 3))), key=abs, reverse=True):
            shard(f, reach * rng.uniform(0.45, 0.7), width * rng.uniform(0.55, 0.8))
        stillglass_shard(img, rx, ry, lean, reach, width, cols)
    if glow and chip:
        # Chips of stone burst out of the face where the glass broke through: small
        # lit-topped blocks just off the face, past either end of the roots.
        for k in range(rng.randint(3, 5)):
            u = (1 if k % 2 else -1) * rng.uniform(span * 1.1, span * 1.7)
            out = rng.randint(1, 3)
            cw = rng.randint(2, 3)
            bx, by = int(round(rx + tx * u + nx * out)), int(round(ry + ty * u + ny * out))
            if nx < 0:
                bx -= cw - 1  # on a left face, the chip grows out to the left
            for i in range(cw * D):
                nick = 1 if i in (0, cw * D - 1) else 0  # its corners are knocked off
                for j in range(nick, 2 * D - nick):
                    put(img, bx * D + i, by * D + j, c(chip if j < D else "night-0"))
    # The crust: a ragged dark knuckle of wine glass on the face, across the roots.
    deep = [rng.randint(2, 4) for _ in range(int(-span * 2) - 4, int(span * 2) + 5)]
    n = len(deep) * D
    for h in range(n):
        u = (h / D - span * 2 - 4) / 2
        # Thickest at its middle and gone at its ends, broken a texel or two either way.
        taper = math.sqrt(max(0.0, 1 - (2 * (h + 0.5) / n - 1) ** 2))
        out = (deep[h // D] - 1) * D * 0.7 * taper + hash2(h // 3, rx, ry) * 3 - 1
        for t in range(-D * 2, int(out * 2) + 1):
            top = t == int(out * 2) and out > 1 and hash2(h // 4, ry, rx) > 0.35
            put(img, int(round((rx + tx * u) * D + nx * t / 2)), int(round((ry + ty * u) * D + ny * t / 2)),
                c(cols[2] if top else crust))


# The far glass sits as deep as its pillars (design bible 12.115, pass 639). The pass
# 635 grade still read the hall's shards as floating: the far layer's glass was drawn
# in nearly the near layer's tones (crystal-5 rim, crystal-3 body) on pillars that
# stop at stone-1, so it stood a value step in front of everything round it and the
# eye put it in the air before the pillars. It now takes the ramp two steps down from
# the mid layer's, and lights its own stone as the mid's does, more faintly.
FAR_STILLGLASS = ("crystal-4", "crystal-2", "crystal-1")
MID_STILLGLASS = ("crystal-6", "crystal-4", "crystal-2")
FAR_STILLGLASS_GLOW = ("night-1", "crystal-1")
MID_STILLGLASS_GLOW = ("crystal-1", "crystal-2")
MID_STILLGLASS_VEIN = ("crystal-3", "crystal-1")


def vorrhallow_far():
    img = Image.new("RGBA", (BG_W, BG_H), c("night-0"))
    gradient(img, "night-0", "sky-1")
    rng = random.Random(61)
    # The drowned capital's great hall: rows of colossal pillars and arches
    # sunk to their knees in dark water, crystal light glowing between them.
    water = int(BG_H * 0.72)
    # The arcade (bible 12.119): the pillars carry capitals at one spring line and
    # round arches between them, the vault above is lost in the dark, and two of the
    # pillars are broken off, the arches beside them fallen.
    spring = int(BG_H * 0.38)
    broken = set(rng.sample(range(7), 2))
    pillars, tops = [], []
    for i in range(7):
        x0 = int((i + rng.uniform(0.0, 0.4)) * BG_W / 7)
        w = rng.randrange(24, 40) * D
        top = spring + rng.randrange(30, 90) * D if i in broken else spring
        pillars.append((x0, w))
        tops.append(top)
        cs = masonry_courses(top, BG_H, 440 + i, 18 * D)
        for y in range(top, BG_H):
            for dx in range(w):
                if i in broken and y < top + int(hash2(dx // (3 * D), 1, 440 + i) * 14 * D):
                    continue  # the broken top, jagged
                # The far pillars: weathered courses on a jittered period, each
                # stone a touch lighter or darker, so the great hall stops reading
                # as one stamped column (bible 12.14). Muted (stone-1, no stone-2)
                # to stay behind vorrhallow_mid.
                col = "stone-1" if dx <= w * 0.3 else masonry_shade(x0 + dx, y, 440 + i, "night-0", "night-1", "stone-1")
                if y in cs:
                    col = "night-0"  # a weathered mortar course
                put(img, x0 + dx, y, c(col))
        if i not in broken:
            # The capital: a block stepped out over the shaft, lit on its top.
            for y in range(spring - 8 * D, spring):
                for dx in range(-3 * D, w + 3 * D):
                    col = "stone-1" if y < spring - 6 * D else ("night-0" if y >= spring - D else "night-1")
                    put(img, x0 + dx, y, c(col))
    # Round arches from each capital to the next; one beside a broken pillar has
    # fallen, leaving its springing on the standing side as a stub.
    for i in range(7):
        x0, w = pillars[i]
        x1 = pillars[(i + 1) % 7][0] + (BG_W if i == 6 else 0)
        a, b = x0 + w + 3 * D, x1 - 3 * D
        span = b - a
        if span < 20 * D:
            continue
        for dx in range(-3 * D, span + 3 * D):
            if i in broken and dx < span * 0.6 or (i + 1) % 7 in broken and dx > span * 0.4:
                continue
            u = min(1.0, max(-1.0, (dx - span / 2) / (span / 2 + 3 * D)))
            inner = spring - 8 * D - int(math.sqrt(1 - u * u) * (span / 2) * 0.8)
            for y in range(inner - 10 * D, inner):
                joint = int(math.atan2(spring - y, dx - span / 2) / 0.16) != int(math.atan2(spring - y, dx + D - span / 2) / 0.16)
                col = "night-0" if joint or y == inner - 10 * D else ("night-1" if y >= inner - 2 * D else "stone-1")
                put(img, a + dx, y, c(col))
    # Stillglass grown out of the far pillars' faces, glowing magenta: each cluster
    # is seated on a pillar's face and leans up and away from it (bible 12.51).
    seats = []
    habits = stillglass_habits(rng, 9)
    for k in range(9):
        x0, w = pillars[(k * 3 + rng.randrange(2)) % len(pillars)]
        side = rng.choice([-1, 1])
        rx = (x0 if side < 0 else x0 + w - D) // D
        ry = rng.randrange(tops[pillars.index((x0, w))] // D + 24, water // D - 30)
        seats.append((rx, ry, side))
        stillglass_growth(img, rx, ry, side * math.pi / 2, side * rng.uniform(0.5, 1.0), rng,
                          rng.randrange(14, 27), rng.randrange(6, 9),
                          FAR_STILLGLASS, glow=FAR_STILLGLASS_GLOW, habit=habits[k],
                          stone={c(n)[:3] for n in ("stone-1", "night-1")}, chip=None)
    STILLGLASS_SEATS["vorrhallow_far"] = {"pillars": [(x // D, w // D) for x, w in pillars], "seats": seats, "habits": habits}
    # Dark water with glints and the crystals' smeared reflections.
    for y in range(water, BG_H):
        for x in range(BG_W):
            col = "night-0" if (x // (6 * D) + y // D) % 9 else "sky-1"
            put(img, x, y, c(col))
    for _ in range(220):
        x, y = rng.randrange(BG_W), rng.randrange(water, BG_H)
        put(img, x, y, c(rng.choice(["sky-3", "crystal-3", "sky-2"])))
    far_motes(img, rng, ["sky-2", "crystal-2", "sky-3"], glows=5)
    return img


def vorrhallow_mid():
    img = Image.new("RGBA", (BG_W, BG_H), CLEAR)
    rng = random.Random(62)
    # A broken colonnade, nearer and darker, with stillglass grown out of it. The
    # columns are broken off well below the vault (bible 12.120), none within
    # MID_RUN_MAX of the hall's height, each across a fracture of its own: a slant
    # one way or the other, chipped, its broken face lit.
    columns = []
    for i in range(6):
        x0 = int((i + rng.uniform(0.1, 0.7)) * BG_W / 6)
        w = rng.randrange(14, 24) * D
        top = rng.randrange(int(BG_H * (1 - MID_RUN_MAX)) // D + 46, 310) * D
        slant = rng.choice([-1, 1]) * rng.uniform(0.4, 1.0)
        cs = masonry_courses(top, BG_H, 620 + i, 24 * D)
        for dx in range(w):
            u = dx / w if slant > 0 else 1 - dx / w
            brk = top + int(abs(slant) * u * 18 * D + hash2(dx // D, 3, 620 + i) * 6 * D)
            for y in range(brk, BG_H):
                col = "stone-1" if dx < w * 0.25 else masonry_shade(x0 + dx, y, 620 + i, "night-0", "night-1", "stone-2")
                if y in cs:
                    col = "night-0"  # a weathered mortar course
                if y < brk + D:
                    col = "stone-2"  # the broken face, catching the light
                put(img, x0 + dx, y, c(col))
        columns.append((x0, w, top))
    # Stillglass bursting from the columns' faces: a broad-based cluster seated on
    # the stone, leaning up and out, and on some columns a lesser one lower down on
    # the other face (bible 12.51). Drawn after every column so none is painted over.
    seats = []
    habits = []
    deal = stillglass_habits(rng, 2 * len(columns))
    for x0, w, top in columns:
        side = rng.choice([-1, 1])
        ry = top // D + rng.randrange(34, 70)
        for n, s_ in enumerate((side, -side)):
            if n and rng.random() < 0.45:
                continue
            rx = (x0 if s_ < 0 else x0 + w - D) // D
            seats.append((rx, ry, s_))
            habits.append(deal[len(habits)])
            stillglass_growth(img, rx, ry, s_ * math.pi / 2, s_ * rng.uniform(0.5, 0.95), rng,
                              rng.randrange(12, 18) if n else rng.randrange(22, 33),
                              rng.randrange(7, 10) if n else rng.randrange(12, 17),
                              MID_STILLGLASS, glow=MID_STILLGLASS_GLOW, habit=habits[-1], veins=MID_STILLGLASS_VEIN)
            ry += rng.randrange(40, 80)
    STILLGLASS_SEATS["vorrhallow_mid"] = {"pillars": [(x // D, w // D) for x, w, _ in columns], "seats": seats, "habits": habits}
    # Hanging chains from the vault, ending well above the broken columns.
    for _ in range(8):
        x = rng.randrange(BG_W)
        for y in range(0, rng.randrange(40, 130) * D):
            if (y // (3 * D)) % 2 == 0:
                put(img, x, y, c("night-1"))
    return img


BAYER4 = ((0, 8, 2, 10), (12, 4, 14, 6), (3, 11, 1, 9), (15, 7, 13, 5))
CORE_GLOW = 0.5  # the most of the core glow's pixels that are lit, at the foot


# The Evercrown's far wall (design bible 12.249, pass 830): the inside of a flower that has
# closed on the hall. Rows of great petals, each row lower, larger and darker than the one
# behind it. (how far down the tips stand, how far they stray, half a petal's width, tones),
# all in world pixels, far to near; the tones are (lit rim, lit face, body, shadow, vein).
EVERCROWN_PETALS = (
    (40, 30, 78, 7, ("crystal-1", "night-1", "crystal-0", "night-0", "night-1")),
    (150, 44, 100, 5, ("crystal-2", "crystal-1", "night-1", "crystal-0", "crystal-1")),
    (300, 50, 128, 3, ("crystal-1", "night-1", "crystal-0", "night-0", "night-1")),
)


def petal_half(t):
    """Half a petal's width at `t` of the way down from its tip (1 is its full width): a
    drawn-out point that swells into a round shoulder."""
    t = min(1.0, max(0.0, t))
    return math.sin(t * math.pi / 2) ** 0.8 * (0.72 + 0.28 * t)


def evercrown_petal(img, cx, tip, half, tones, seed):
    """One petal of the far wall, `tip` world pixels down, lit from the upper left. Its
    veins leave the midrib in curves and stop short of its edge; no line on it is ruled."""
    rim, lit, body, dark, vein = tones
    lean = (hash2(seed, 1, 77) - 0.5) * half * 0.9
    long = half * 2.3
    for y in range(tip, BG_H // D):
        t = (y - tip) / long
        wide = half * petal_half(t)
        axis = cx + lean * (1.0 - min(t, 1.0)) ** 2 + math.sin(t * 2.6 + seed) * half * 0.07
        # The edge is torn a little, in slow runs of its own on each side.
        west = axis - wide + hash2(y // 7, seed, 5) * 2.0
        east = axis + wide - hash2(y // 9, seed, 6) * 3.0
        for x in range(math.ceil(west), math.floor(east) + 1):
            u = (x - axis) / max(wide, 1.0)
            # Tone by tone from the lit edge to the shadow, on edges that wander.
            stray = math.sin(y / 23.0 + seed) * 0.07 + (hash2(y // 5, seed, 8) - 0.5) * 0.05
            col = lit if u < -0.52 + stray - t * 0.18 else (dark if u > 0.42 + stray - t * 0.1 else body)
            if x - west < 2.0 and y * D < BG_H * 0.8:  # over the core's glow, whose color this is
                col = rim
            rib = max(0.5, 2.6 * min(1.0, t * 1.5) * (1.3 - min(t, 1.2)))
            if abs(x - axis) < rib and 0.08 < t < 1.25:
                col = vein if x >= axis else col
            else:
                # Each vein climbs away from the midrib; `k` counts them down the petal.
                k = (t * long + abs(u) ** 0.7 * wide * 0.62) / 34.0 + seed * 0.37
                i = int(k)
                reach = 0.45 + 0.4 * hash2(i, seed, 9 + int(u > 0))
                if (k - i) * 34.0 < 1.0 and abs(u) < reach and t < 1.4 and hash2(i, seed, 12 + int(u > 0)) > 0.25:
                    col = vein
            put_block(img, x * D, y * D, c(col))


def evercrown_far():
    img = Image.new("RGBA", (BG_W, BG_H), c("night-0"))
    gradient(img, "night-0", "crystal-0")
    rng = random.Random(77)
    wide = BG_W // D
    for row, (down, stray, half, count, tones) in enumerate(EVERCROWN_PETALS):
        # Every other petal of a row first, so its neighbours overlap it on both sides.
        order = sorted(range(count), key=lambda i: (i % 2, i))
        at = {i: ((i + 0.5 * (row % 2) + rng.uniform(-0.14, 0.14)) * wide / count, down + rng.uniform(-1, 1) * stray,
                  half * rng.uniform(0.86, 1.16)) for i in range(count)}
        for i in order:
            cx, tip, size = at[i]
            evercrown_petal(img, cx, int(tip), size, tones, row * 20 + i)
    # A wine glow far below: the core. Not red (bible 12.48), and an ordered
    # dither one world pixel fine that thickens downward to CORE_GLOW of the
    # pixels: the older random 4 px blocks read as a band of checker noise
    # behind the floor.
    for y in range(int(BG_H * 0.8), BG_H):
        k = (y - BG_H * 0.8) / (BG_H * 0.2) * CORE_GLOW
        for x in range(BG_W):
            if k > (BAYER4[(y // D) % 4][(x // D) % 4] + 0.5) / 16.0:
                put(img, x, y, c("crystal-2"))
    far_motes(img, rng, ["crystal-2", "sky-2", "crystal-3"], glows=6)
    return img


def evercrown_mid():
    img = Image.new("RGBA", (BG_W, BG_H), CLEAR)
    rng = random.Random(78)
    # Nearer: tendrils of stillglass flesh hanging and rising, crystal growing on them.
    # Painted in whole world pixels (design bible 12.186, pass 761): the width and the
    # sway step a world pixel at a time and hold for a world pixel's rows, so the
    # tendril's edge is a stair of clusters like the tiles in front of it, not a
    # smooth curve a texel fine.
    for i in range(8):
        x0 = int((i + rng.uniform(0.1, 0.8)) * BG_W / 8)
        down = rng.random() > 0.5
        ln = rng.randrange(120, 320) * D // D * D
        w0 = rng.randrange(10, 20) * D
        for t in range(ln):
            y = t if down else BG_H - 1 - t
            tb = t // D * D  # the tendril's row, in whole world pixels
            wdt = max(D, int(w0 * (1 - tb / ln)) // D * D)
            sway = int(math.sin(tb / (30 * D) + i) * 8) * D
            left = (x0 + sway - wdt // 2) // D * D
            for dx in range(wdt):
                # A lit stillglass tendril, not another dark rib: a crisp night-0
                # silhouette edge, a crystal-2 glass body and a crystal-3 core
                # highlight down the centre. The far wall's ribs are night-1 and
                # crystal-1, so the nearer flesh reads a clear step brighter and
                # outlined against it instead of camouflaging into it (the grade's
                # 'ambiguous translucent blocks / mid tendrils unclear against the
                # ribbed far wall', pass 503/520; design bible 12.20).
                edge = min(dx, wdt - 1 - dx) // D * D
                if wdt <= 2 * D:
                    col = "crystal-2"
                elif edge < D:
                    col = "night-0"
                elif edge < wdt * 0.42:
                    col = "crystal-2"
                else:
                    col = "crystal-3"
                if (tb // (6 * D)) % 5 == 0 and dx // D == wdt // 2 // D:
                    col = "sky-3"  # a bead of the bulb's light, not red (bible 12.48)
                put(img, left + dx, y, c(col))
        # A cyan bulb at the tip.
        tip_y = (ln if down else BG_H - ln) // D * D
        tip_x = (x0 + int(math.sin(ln / (30 * D) + i) * 8) * D) // D * D
        for by in range(-3, 3):
            for bx in range(-3, 3):
                r2 = (bx + 0.5) ** 2 + (by + 0.5) ** 2
                if r2 < 9:
                    put_block(img, tip_x + bx * D, tip_y + by * D, c("sky-6" if r2 < 2 else "sky-3"))
    return img


# The Sunken Spring's far cavern (design bible 12.209, pass 787): every dripstone
# sunken_far grew, each (centre, root row, +1 down from the roof or -1 up from the
# floor, length, half width), in world pixels, for the guard in test_tilegen.py.
SUNKEN_DRIPSTONES = []
# (lit west edge, lit face, body, shadow), far to near.
DRIPSTONE_BACK = ("stone-1", "night-1", "night-1", "night-0")
DRIPSTONE_NEAR = ("stone-2", "stone-1", "night-1", "night-0")


def dripstone_half(t, half, tier, seed):
    """Half the width of a dripstone `t` of the way from its root (0) to its tip (1):
    a flared root and a long taper, swelling in rounded tiers where the stone
    dripped, set down and dripped again. `tier` is how many."""
    k = t * tier
    swell = math.sin(math.pi * (k % 1.0)) ** 0.6 * (0.10 + 0.12 * hash2(int(k), 3, seed))
    return half * ((1 - t) ** 1.7 * 0.75 + (1 - t) ** 0.5 * 0.25 + swell * (1 - t) ** 0.5)


def dripstone(img, cx, root, way, length, half, tones, seed, upright=False):
    """One stalactite (`way` 1, down from `root`) or stalagmite (-1, up), fluted and
    lit from the upper left, its tiers' undersides in shadow. No part of it is level."""
    SUNKEN_DRIPSTONES.append((cx, root, way, length, half))
    rim, lit, body, dark = tones
    tier = max(2, length // 34)
    lean = 0.0 if upright else (hash2(cx, 7, seed) - 0.5) * 0.12
    for j in range(length):
        t = j / length
        y = root + way * j
        if not 0 <= y < BG_H // D:
            continue
        w = max(0.6, dripstone_half(t, half, tier, seed))
        mid = cx + lean * j
        for x in range(int(round(mid - w)), int(round(mid + w)) + 1):
            u = (x - mid + w) / (2 * w)
            # How far through its tier, root to tip: the seam bows round the stone, and
            # some seams are worn away on one side.
            fold = (t + 5.0 * (u - u * u) / length) * tier
            worn = hash2(int(fold), int(u * 3), seed + 5) < 0.4
            fold %= 1.0
            under = not worn and (fold > 0.92 if way == 1 else fold < 0.08)
            flute = hash2(int((u + 0.02 * math.sin(j / 9.0)) * max(3, half * 0.7)), int(t * tier), seed)
            v = u + 0.3 * (flute - 0.5) + (0.35 if under else 0.0)
            col = rim if u < 0.5 / w and not under else lit if v < 0.36 else body if v < 0.84 else dark
            block(img, x, y, c(col))


def still_mist(top, bottom, seed):
    """A sky from `top` down to `bottom` in whole steps, each step's edge a long slow bank of
    mist. A seam of single-pixel grain read as speckle over a whole hall (bible 12.266)."""
    ramp = np.array([c(n) for n in gradient_ramp(top, bottom)], np.uint8)
    wide, tall = BG_W // D, BG_H // D
    bank = 0.7 * crag.noise(wide, tall, 90, 9, seed) + 0.3 * crag.noise(wide, tall, 26, 4, seed + 1)
    at = np.arange(tall)[:, None] / (tall - 1) * (len(ramp) - 1) + (bank - 0.5) * 1.3
    step = np.clip(np.round(at), 0, len(ramp) - 1).astype(int)
    return Image.fromarray(ramp[step].repeat(D, 0).repeat(D, 1), "RGBA")


def sunken_far():
    img = still_mist("night-0", "sky-2", 86)
    rng = random.Random(86)
    wide, tall = BG_W // D, BG_H // D
    # Deep under the water: a vast flooded cavern. Dripstone hangs from its roof and
    # stands up from its floor in two planes, and where two met they are a column.
    # Until pass 787 its stone was ten wavy strips laid across the sky, on nothing.
    SUNKEN_DRIPSTONES.clear()
    for tones, n, thick, reach, columns in ((DRIPSTONE_BACK, 11, (7, 15), (0.16, 0.42), (2, 7)),
                                            (DRIPSTONE_NEAR, 6, (15, 30), (0.2, 0.46), (1, 4))):
        pitch = wide / n
        for i in range(n):
            cx, seed = int((i + rng.uniform(0.15, 0.85)) * pitch), rng.randrange(10000)
            half = rng.randrange(*thick)
            if i in columns:
                # A column: the two overlap past their waists, so it never narrows to a point.
                dripstone(img, cx, tall - 1, -1, int(tall * 0.86), int(half * 1.5), tones, seed, True)
                dripstone(img, cx, 0, 1, int(tall * 0.86), int(half * 1.3), tones, seed + 1, True)
                continue
            dripstone(img, cx, 0, 1, int(tall * rng.uniform(*reach)), half, tones, seed)
            at = cx + rng.randrange(-int(pitch * 0.3), int(pitch * 0.3))
            dripstone(img, at, tall - 1, -1, int(tall * rng.uniform(*reach)), int(half * 1.3), tones, seed + 1)
    # Specks drifting in the water.
    for _ in range(50):
        block(img, rng.randrange(wide), rng.randrange(tall), c(rng.choice(["sky-2", "sky-3", "stone-2"])))
    far_motes(img, rng, ["sky-2", "sky-3", "sky-1"], glows=5)
    return img


# The Sunken Spring's ridge and mid layers (design bible 12.266, pass 843): the drowned halls
# the first dwarves raised over the source, and two broken piers near at hand. They were a
# row of mounds in contour lines and an arcade of flat bars. Both are PixelLab pictures,
# painted over the blockouts in scene_paint.py.
HALLS = ROOT / "art" / "pixellab" / "scenery" / "drowned_halls" / "base.png"
PIERS = ROOT / "art" / "pixellab" / "scenery" / "drowned_piers" / "base.png"
HALLS_TOP = 16 * D             # the canvas row each picture starts at: a hall stands up to its roof
PIERS_TOP = BG_H - 384 * D
HALLS_VALUE = 0.56             # the pictures' values: both stay under the play plane's
PIERS_VALUE = 0.62
HALLS_LIGHTEST = 150           # no channel of either reaches this
HALLS_NEAR = (276, 30)         # the near plane starts under this picture row, where a patch's value first falls to this
HALLS_RAMPS = ("slate", "sky")  # no violet: it is the zone's cold water light
PIERS_RAMPS = ("slate", "sky", "umber", "moss")


def _spring_stone(path, value, names):
    """A Sunken Spring picture on the palette: its two ends joined, its key open."""
    from great_bud import onto, ramps
    art = seam_cut(np.array(Image.open(path).convert("RGBA")), BG_W // D)
    r, g, b = (art[..., i].astype(int) for i in range(3))
    solid = np.minimum(r, b) - g <= 40
    tones, back = np.unique(art[solid][:, :3], axis=0, return_inverse=True)
    shades = ramps(names)
    held = onto(tones.astype(float) * value, shades[shades.max(1) < HALLS_LIGHTEST])
    out = np.zeros_like(art)
    out[solid, :3] = held[back.reshape(-1)]
    out[solid, 3] = 255
    return art, out


def _on_canvas(out, top):
    """A picture laid on a layer's canvas from row `top` down."""
    big = out.repeat(D, 0).repeat(D, 1)
    px = np.zeros((BG_H, BG_W, 4), np.uint8)
    rows = min(len(big), BG_H - top)
    px[top:top + rows] = big[:rows]
    return px


def hall_range():
    """The Sunken Spring's ridge layer: a ruined wall, an aqueduct with one arch down, and what fell."""
    art, out = _spring_stone(HALLS, HALLS_VALUE, HALLS_RAMPS)
    solid = out[..., 3] > 0
    out[solid, 3] = RIDGE_A
    value = np.where(solid, art[..., :3].mean(-1), 255.0)
    patch = sum(np.roll(np.roll(value, dy, 0), dx, 1) for dy in range(-4, 5) for dx in range(-4, 5)) / 81
    near = patch < HALLS_NEAR[1]
    near[:HALLS_NEAR[0]] = False
    near[350:] = True
    out[np.maximum.accumulate(near, 0) & solid, 3] = 255
    px = _on_canvas(out, HALLS_TOP)
    px[HALLS_TOP + len(out) * D:] = c("night-0")
    return Image.fromarray(px)


def sunken_mid():
    """Nearer: two great broken piers with the Ylden's roots down them."""
    return Image.fromarray(_on_canvas(_spring_stone(PIERS, PIERS_VALUE, PIERS_RAMPS)[1], PIERS_TOP))


def trials_far():
    img = Image.new("RGBA", (BG_W, BG_H), c("night-0"))
    gradient(img, "night-0", "stone-1")
    rng = random.Random(113)
    # A void with great faint ring rings turning in it, each a circle of
    # broken strokes like letters seen from far off.
    for _ in range(7):
        cx, cy = rng.randrange(BG_W), rng.randrange(BG_H)
        r = rng.randrange(40, 140) * D
        for k in range(int(r * 0.9)):
            a = k / (r * 0.9) * math.tau
            if (k // (6 * D)) % 3 == 2:
                continue
            for w in range(D):
                put(img, cx + int(math.cos(a) * (r + w)), cy + int(math.sin(a) * (r + w)), c("stone-2"))
    far_motes(img, rng, ["sky-1", "stone-2", "gold-2"], glows=4)
    return img


def trials_mid():
    img = Image.new("RGBA", (BG_W, BG_H), CLEAR)
    rng = random.Random(114)
    # Nearer: pale slabs hanging in the void, each with a darker underside.
    for _ in range(18):
        w = rng.randrange(14, 60) * D
        h = rng.randrange(4, 10) * D
        x0, y0 = rng.randrange(BG_W), rng.randrange(BG_H - h)
        for y in range(h):
            for x in range(w):
                put(img, x0 + x, y0 + y, c("stone-3" if y < D else ("stone-2" if y < h - 2 * D else "night-1")))
    return img


def gym_far():
    img = Image.new("RGBA", (BG_W, BG_H), c("night-0"))
    gradient(img, "night-0", "night-1")
    return img


# --- Foreground silhouette layers (design bible 12.11) -------------------------
# A near-black silhouette band hugging the bottom of the view, drawn by Backdrop
# as a fast horizontal-parallax layer in front of the play field. Mostly
# transparent so the centre of the screen stays clear for combat; the shapes
# differ by zone material so each foreground belongs to its world. The solid band
# only backs the protrusion roots: Backdrop locks this layer vertically to the
# camera and seats the band's top (FORE_FLOOR - FORE_BAND, Backdrop.FORE_GROUND)
# on the view's bottom edge, so the band itself stays off screen (bible 12.25).
FORE_KIND = {
    "heartwood": "fern", "boughs": "fern",
    "haar": "reed", "sunken": "reed",
    "evercrown": "crystal", "vorrhallow": "flooded",
    "tower": "rubble", "trials": "rubble",
    "hearthroot": "masonry", "spires": "masonry",
}
FORE_BODY = "night-0"  # the darkest night shade: an unlit near-black silhouette
FORE_RIM = "night-1"   # one step up, a faint top/leading edge so a shape reads
# Each zone's near layers in its own hue (bible 12.132, pass 656). The pass 655
# grade saw the foot's masses as grey shapes that "belong to no zone": every
# zone drew them in the same night-0 and night-1. Now the body is the darkest
# step of the zone's own ramp, still near-black, and the lit edge one step up,
# so a fern bank reads green-black with a moss-green lip, a block heap stone,
# a timber pile warm. FORE_BODY and FORE_RIM are swapped to these while a
# zone's foreground or hanging frame is painted (`_zone_tones`).
FORE_TONES = {
    "heartwood": ("leaf-0", "leaf-1"), "boughs": ("leaf-0", "leaf-1"),
    "haar": ("sky-0", "sky-1"), "sunken": ("sky-0", "sky-1"),
    "evercrown": ("crystal-0", "crystal-1"), "vorrhallow": ("sky-0", "sky-1"),
    "tower": ("stone-0", "stone-1"), "trials": ("stone-0", "stone-1"),
    "hearthroot": ("ash-0", "ash-1"), "spires": ("ash-0", "ash-1"),
}
# The stone cities' foot is their own grey stone (bible 12.168, pass 691). The
# pass 690 grade named "flat red-brick foreground blocks in the plaza, the sky
# steps and the Spires hit": since pass 685 their near layer is fallen masonry
# (12.162), but it kept the bark ramp of the timber it replaced, and dressed
# stone drawn in bark-1 is red brick in front of grey floors. The fallen stone
# now wears the weathered ash ramp; the hanging frame is still timber rafters
# (12.121), so it keeps the bark (HANG_TONES).
HANG_TONES = dict(FORE_TONES, hearthroot=("bark-0", "bark-1"), spires=("bark-0", "bark-1"))


class _zone_tones:
    """Paint the near layers of `zone` in its own body and rim (FORE_TONES)."""

    def __init__(self, zone, tones=None):
        self.tones = (tones or FORE_TONES).get(zone, ("night-0", "night-1"))

    def __enter__(self):
        global FORE_BODY, FORE_RIM
        self.saved = (FORE_BODY, FORE_RIM)
        FORE_BODY, FORE_RIM = self.tones

    def __exit__(self, *exc):
        global FORE_BODY, FORE_RIM
        FORE_BODY, FORE_RIM = self.saved
FORE_FLOOR = 360 * D   # the view bottom in canvas pixels (bible: BASE_SIZE.y)
FORE_BAND = 16 * D     # solid ground strip above the floor line
BAND_A, PART_A, RIM_A = 242, 176, 196  # band / protrusion / rim alphas (see-through foreground)
BAND_RIM_A = 224  # the band's own top rim stays solid enough to mark FORE_GROUND
# The tallest a silhouette may rise above the band (world pixels; Backdrop.FORE_MAX_RISE).
# The grade of pass 535: posts and reeds up to 128 px tall stood over the play layer
# as black bars. The view's bottom 36 px is the ground the hero stands on when the
# camera rests (bible 12.29), so the silhouettes now stay a low fringe below that line.
FORE_MAX_RISE = 36


def _fore_fill(img):
    """The solid ground band, from the floor line down past the view bottom."""
    top = FORE_FLOOR - FORE_BAND
    for y in range(top, BG_H):
        col = c(FORE_RIM, BAND_RIM_A) if y < top + D else c(FORE_BODY, BAND_A)
        for x in range(BG_W):
            put(img, x, y, col)


def _fore_stalk(img, cx, base, h, w, lean, taper_to_point):
    """A tapering stalk/shard rising `h` from `base` at `cx`, leaning by `lean`.
    Width `w` at the base narrows to a point (shards/blades) or 1 px (stalks)."""
    for i in range(h):
        t = i / max(1, h)
        y = base - i
        half = max(0 if taper_to_point else 0, int((w * (1.0 - t)) / 2))
        x0 = cx + int(lean * t)
        for dx in range(-half, half + 1):
            put(img, x0 + dx, y, c(FORE_BODY, PART_A))
        put(img, x0 - half, y, c(FORE_RIM, RIM_A))
        if taper_to_point:
            put(img, x0 + half, y, c(FORE_RIM, RIM_A))


def _fore_fern(img, x, base, rng):
    spread = rng.randint(10, 20) * D
    for _ in range(rng.randint(3, 6)):
        cx = x + rng.randint(0, spread)
        h = rng.randint(14, 34) * D
        w = rng.choice([2, 3]) * D
        lean = rng.randint(-10, 10) * D
        _fore_stalk(img, cx, base, h, w, lean, False)
        for j in range(4 * D, h - 3 * D, 7 * D):  # leaflets off the frond
            t = j / h
            lx, ly = cx + int(lean * t), base - j
            d = rng.choice([-1, 1])
            for m in range(rng.randint(3, 6) * D):
                put(img, lx + d * m, ly + m // 2, c(FORE_BODY, PART_A))
    return spread + rng.randint(16, 34) * D


def _fore_reed(img, x, base, rng):
    spread = rng.randint(8, 16) * D
    for _ in range(rng.randint(2, 4)):
        cx = x + rng.randint(0, spread)
        h = rng.randint(18, 36) * D
        lean = rng.randint(-6, 6) * D
        _fore_stalk(img, cx, base, h, 2 * D, lean, False)
        if rng.random() < 0.5:  # a cattail tip, hung below the stalk's end
            tx, ty = cx + int(lean * 0.85), base - h + rng.randint(6, 9) * D
            for dy in range(-4 * D, 4 * D):
                for dx in range(-2 * D, 2 * D):
                    if (dx / (1.6 * D)) ** 2 + (dy / (4.0 * D)) ** 2 <= 1.0:
                        put(img, tx + dx, ty + dy, c(FORE_BODY, PART_A))
    return spread + rng.randint(16, 32) * D


def _fore_crystal(img, x, base, rng):
    spread = rng.randint(10, 18) * D
    for _ in range(rng.randint(2, 4)):
        cx = x + rng.randint(0, spread)
        h = rng.randint(12, 34) * D
        w = rng.randint(6, 12) * D
        _fore_stalk(img, cx, base, h, w, rng.randint(-5, 5) * D, True)
    return spread + rng.randint(18, 32) * D


def _fore_rubble(img, x, base, rng):
    span = rng.randint(24, 46) * D
    peak = rng.randint(10, 26) * D
    steps = rng.randint(4, 7)
    pts = [rng.randint(peak // 3, peak) for _ in range(steps + 1)]
    for i in range(span):
        fi = (i / span) * steps
        a = int(fi)
        b = min(a + 1, steps)
        f = fi - a
        hgt = int(pts[a] * (1 - f) + pts[b] * f)
        for j in range(hgt):
            put(img, x + i, base - j, c(FORE_BODY, PART_A))
        put(img, x + i, base - hgt, c(FORE_RIM, RIM_A))
    return span + rng.randint(8, 18) * D


def _fore_fence(img, x, base, rng):
    """A run of short timber stubs joined by a sagging rail (Hearthroot, the
    Spires): low and broken, so it never stands over the play layer as a bar."""
    stubs = rng.randint(2, 4)
    gap = rng.randint(12, 20) * D
    tops = []
    for k in range(stubs):
        sx = x + k * gap
        w = rng.choice([3, 4]) * D
        h = rng.randint(12, 30) * D
        lean = rng.randint(-2, 2) * D
        for i in range(h):
            t = i / h
            x0 = sx + int(lean * t)
            for dx in range(w):
                put(img, x0 + dx, base - i, c(FORE_BODY, PART_A))
            put(img, x0, base - i, c(FORE_RIM, RIM_A))
        tops.append((sx + int(lean) + w // 2, base - h))
    for (ax, ay), (bx, by) in zip(tops, tops[1:]):  # the rail sags between stubs
        rail_y = max(ay, by) + 3 * D
        for px in range(ax, bx + 1):
            f = (px - ax) / max(1, bx - ax)
            sag = int(4 * D * 4 * f * (1 - f))
            for dy in range(D):
                put(img, px, rail_y + sag + dy, c(FORE_BODY, PART_A))
    return (stubs - 1) * gap + rng.randint(40, 70) * D


def _fore_masonry(img, x, base, rng):
    """A run of fallen dressed stones (Hearthroot, the Spires; bible 12.162): two
    to four squared blocks, each wider than it is tall, set on the band with a
    seam of air between them and lit along the top. Since pass 685 it stands
    where the timber stubs of `_fore_fence` stood, which read as a row of
    stakes along the frame's foot."""
    n = rng.randint(2, 4)
    sx = x
    for _ in range(n):
        w = rng.randint(10, 18) * D
        h = rng.randint(6, min(16, w // D - 2)) * D
        chip = rng.randint(2, 4) * D if rng.random() < 0.6 else 0
        east = rng.random() < 0.5
        for dx in range(w):
            cut = chip if (east and dx >= w - chip) or (not east and dx < chip) else 0
            top = base - h + cut
            for y in range(top, base + 1):
                put(img, sx + dx, y, c(FORE_BODY, PART_A))
            put(img, sx + dx, top, c(FORE_RIM, RIM_A))
        sx += w + rng.randint(1, 3) * D
    return sx - x + rng.randint(20, 48) * D


# Vorrhallow's foot is its own drowned stone (bible 12.167, pass 690). The pass
# 685 grade named "the flooded hall's dark foreground": the hall shared the
# Evercrown's crystal fringe, and its dark pointed shards over the flooded floor
# read as a second row of the hall's spike traps. Now it is the broken stumps of
# the hall's columns standing in the flood, each wider than a stake and broken
# off in a slant, with the still water's line lit across every one of them.
FLOOD_LINE = 8   # world px over the band: the near water's surface on each stump


def _flood_line(img, x0, x1, top_of, base, putter):
    """The near water's surface: a lit line across every column of a piece that
    stands over FLOOD_LINE, a world pixel deep."""
    y = base - FLOOD_LINE * D
    for col in range(x0, x1):
        if (col // D) % 4 == 3:
            continue  # a broken glint on the water, not a joint in the stone
        if top_of(col) is not None and top_of(col) < y - 2 * D:
            for dy in range(D):
                putter(col, y + dy)


def _broken_top(rng, w, drop):
    """The tops of a stump broken off in a slant: falling `drop` across its
    width from its high side, with a ragged walk of a pixel or two."""
    high_west = rng.random() < 0.5
    tops, walk = [], 0
    # A bite out of the break, deepest at its middle, toward the low side.
    bite_w = max(2 * D, int(w * rng.uniform(0.2, 0.35)))
    bite_x = int(w * rng.uniform(0.35, 0.6)) - bite_w // 2
    bite_d = rng.randint(3, 5) * D if w >= 24 * D else 0
    for dx in range(w):
        if dx % D == 0:
            walk = max(-D, min(D, walk + rng.choice((-D, 0, 0, D))))
        f = dx / max(1, w - 1)
        t = int(drop * (f if high_west else 1 - f)) + (walk if 0 < dx < w - D else 0)
        u = (dx - bite_x) / max(1, bite_w)
        if 0 <= u <= 1:
            t += int(bite_d * (1 - abs(2 * u - 1)))
        tops.append(t)
    return tops


def _fluted(dx, w):
    """A column's light from the west (bible 12.167): its west edge and the
    flutes of its west half lit, a flute every six pixels, its east half dark."""
    return dx < D or (dx < w // 2 and (dx // D) % 6 == 3)


def _fore_flooded(img, x, base, rng):
    """Drowned column stumps (Vorrhallow; bible 12.167): one to three stumps 12
    to 20 px wide, broken off in a slant and lit on the high edge and the west
    face, with the near water's line across each. Never pointed, never a stake."""
    n = rng.randint(1, 3)
    sx = x
    for _ in range(n):
        w = rng.randint(12, 20) * D
        h = rng.randint(10, 26) * D
        tops = _broken_top(rng, w, rng.randint(2, 4) * D)
        top_y = {}
        for dx in range(w):
            top = base - h + max(0, tops[dx])
            top_y[sx + dx] = top
            for y in range(top, base + 1):
                lit = _fluted(dx, w)
                put(img, sx + dx, y, c(FORE_RIM if lit else FORE_BODY, RIM_A if lit else PART_A))
            put(img, sx + dx, top, c(FORE_RIM, RIM_A))
        _flood_line(img, sx, sx + w, top_y.get, base, lambda xx, yy: put(img, xx, yy, c(FORE_RIM, RIM_A)))
        sx += w + rng.randint(2, 6) * D
    return sx - x + rng.randint(26, 56) * D


FORE_SHAPE = {
    "fern": _fore_fern, "reed": _fore_reed, "crystal": _fore_crystal,
    "rubble": _fore_rubble, "fence": _fore_fence, "masonry": _fore_masonry,
    "flooded": _fore_flooded,
}


# --- Near masses at the foot of the view (design bible 12.127) -----------------
# The grade of pass 650: no foreground occluders at the screen's foot, the
# ground one slab with a straight top line. The low fringe above stays under
# FORE_MAX_RISE everywhere; on top of it each zone sets a few broad, dark masses
# of its own matter (a fern bank, a reed tussock, a crystal boulder, a heap of
# fallen blocks, a timber pile) that rise past the floor's top line, the frame's
# partner to the hanging one (12.121). Broad, never a bar (the pass 535 fault):
# no part of a mass above FORE_MAX_RISE is narrower than MOUND_MIN_SPAN, at most
# MOUND_MAX_COVER of the width is a mass, and a clear run of MOUND_CLEAR_RUN
# stays somewhere, so the middle of the screen is never walled off.
MOUND_RISE = 68          # world px above the band (Backdrop.FORE_MASS_RISE mirrors it)
# Opaque since pass 669 (12.146): at 236 and 216 the lit floor behind showed
# through, and a see-through dark shape over a lit floor reads as a stain.
MOUND_A, MOUND_RIM_A = 255, 255
MOUND_MIN_SPAN = 12      # world px: the narrowest a mass is anywhere above the fringe
MOUND_MAX_COVER = 0.4
MOUND_CLEAR_RUN = 200    # world px


# Since pass 661 (12.137) a mass is built of its matter, not a dome. The grade of
# pass 660 read the domes of 12.127 as "blobby stains at every frame's foot": a
# smooth half-ellipse 44 to 64 px tall in one flat tone, with a few blades on top.
# Now the body is a low bank (MOUND_BANK, under half the cap) and the height is
# carried by the matter itself (fronds, blades, shards, blocks, timbers), each
# piece lit on its west edge; the bank's top wears a broken lip and grit in the
# rim tone, so a mass reads as a thing standing near the lens, not a hole.
# Since pass 669 (12.146) the bank is a low foot (12 to 18 px, once 26 to 32): the
# pass 665 grade still saw "black blobs", and at 1x the bank was most of a mass.
MOUND_BANK = (12, 18)    # world px: how high the low bank under a mass rises
MOUND_GRIT = 0.07        # the share of the bank's upper third flecked in the rim tone
MOUND_OPEN = 0.6         # over the bank, the most of a mass's span solid in any row
MOUND_OPEN_BLOCKS = 0.85  # a heap of blocks stacks solid, with seams of air between them


def _mound_put(img, x, y, base, rim=False):
    if base - MOUND_RISE * D <= y:
        put(img, x, y, c(FORE_RIM if rim else FORE_BODY, MOUND_RIM_A if rim else MOUND_A))


def _mound_body(img, x0, w, rise, base, rng, lumps=None):
    """A ragged low bank on the band: overlapping half-ellipses at most `rise`
    high across `w`, its top wandering by a smoothed walk, a rim along it, a
    broken lip under the rim and grit in its upper third (12.137).
    Returns the bank's top y in each column."""
    lumps = lumps or max(2, w // (22 * D))
    top = {}
    for k in range(lumps):
        cx = x0 + int((k + 0.5) * w / lumps) + rng.randint(-3, 3) * D
        rx = max(10 * D, int(w / lumps * rng.uniform(0.85, 1.1)))
        ry = max(8 * D, int(rise * rng.uniform(0.8, 1.0)))
        for dx in range(-rx, rx + 1):
            if not x0 <= cx + dx < x0 + w:
                continue
            f = 1.0 - (dx / rx) ** 2
            if f > 0:
                top[cx + dx] = max(top.get(cx + dx, 0), int(ry * f ** 0.5))
    walk = 0.0
    for col in sorted(top):
        # The ends slope down to the band, so a mass is a mound, never a box.
        u = (col - x0) / max(1, w)
        env = math.sin(math.pi * min(1.0, max(0.0, u))) ** 0.45
        walk = max(-2.0 * D, min(2.0 * D, walk + rng.uniform(-0.8, 0.8) * D))
        top[col] = int(top[col] * env)
        if top[col] > 3 * D:
            top[col] = min(rise, max(D, top[col] + int(walk)))
    for col, h in top.items():
        for y in range(base - h, base + 1):
            _mound_put(img, col, y, base)
        _mound_put(img, col, base - h, base, rim=True)
    # The lip: a broken second line just under the rim, where the bank turns.
    lip_on = True
    for col in sorted(top):
        if rng.random() < 0.12:
            lip_on = not lip_on
        h = top[col]
        if lip_on and h > 8 * D:
            _mound_put(img, col, base - h + 3 * D, base, rim=True)
    # Grit: flecks of the rim tone in the bank's upper third, a pixel pair each.
    for col in range(x0, x0 + w, D):
        h = top.get(col, 0)
        if h <= 6 * D:
            continue
        for y in range(base - h + 2 * D, base - 2 * h // 3, D):
            if rng.random() < MOUND_GRIT:
                for dx in range(D):
                    _mound_put(img, col + dx, y, base, rim=True)
    return {col: base - h for col, h in top.items()}


def _bank(rng):
    return rng.randint(*MOUND_BANK) * D


def _fit_lean(cx, lean, x, w, pad):
    """`lean` cut so a piece rising at `cx` ends at least `pad` inside its mass's
    span: nothing of a mass strays over the fringe outside it (12.127)."""
    return max(x + pad - cx, min(x + w - pad - cx, lean))


def _mound_blade(img, cx, y0, h, w, lean, base, point=True, curve=1.0, facet=False):
    """A broad tapering blade or shard rising from (cx, y0), rimmed on its lit
    west edge, never narrower than a pixel pair until its tip. `curve` over 1
    arches it (a frond), `facet` lights its west half (a crystal's face). A blade
    is cut short to fit under MOUND_RISE, so its tip is never sheared off flat.
    Returns the blade's spine as (x, y) per row."""
    h = min(h, y0 - (base - MOUND_RISE * D))
    spine = []
    for i in range(h):
        t = i / max(1, h)
        half = max(D // 2, int(w * (1.0 - t) / 2)) if point else max(D, w // 2)
        x = cx + int(lean * t ** curve)
        spine.append((x, y0 - i))
        for dx in range(-half, half + 1):
            _mound_put(img, x + dx, y0 - i, base, rim=facet and -half + D < dx < 0)
        _mound_put(img, x - half, y0 - i, base, rim=True)
    return spine


def _mound_fern(img, x, w, base, rng):
    """A fern bank: a low mossy bank with broad fronds arching out of it, leaflets
    off both sides of each, every leaflet lit on its upper edge."""
    top = _mound_body(img, x, w, _bank(rng), base, rng)
    n = rng.randint(7, 10)
    for k in range(n):
        cx = x + int((k + 0.5) * w / n) + rng.randint(-4, 4) * D
        y0 = top.get(cx, base) + 2 * D
        lean = (1 if cx > x + w // 2 else -1) * rng.randint(10, 22) * D
        if rng.random() < 0.25:
            lean = -lean
        cx = max(x + 10 * D, min(x + w - 10 * D, cx))
        lean = _fit_lean(cx, lean, x, w, 10 * D)
        h = rng.randint(26, 44) * D
        spine = _mound_blade(img, cx, y0, h, rng.randint(4, 6) * D, lean, base, curve=1.8)
        for j in range(4 * D, len(spine) - 2 * D, 4 * D):  # leaflets off both sides
            sx, sy = spine[j]
            reach = int(rng.randint(4, 7) * D * (1.0 - j / max(1, len(spine))) + 2 * D)
            for d in (-1, 1):
                for m in range(reach):
                    yy = sy + m // 2
                    _mound_put(img, sx + d * m, yy, base)
                    _mound_put(img, sx + d * m, yy + 1, base)
                    _mound_put(img, sx + d * m, yy - 1, base, rim=True)


def _mound_reed(img, x, w, base, rng):
    """A reed tussock: a low bank with a dense sheaf of reed blades, some bent,
    and a few cattail heads on their own stalks."""
    top = _mound_body(img, x, w, _bank(rng), base, rng)
    n = rng.randint(11, 15)
    for k in range(n):
        cx = x + int((k + 0.5) * w / n) + rng.randint(-3, 3) * D
        y0 = top.get(cx, base) + 2 * D
        h = rng.randint(22, 42) * D
        cx = max(x + 4 * D, min(x + w - 4 * D, cx))
        lean = _fit_lean(cx, rng.randint(-10, 10) * D, x, w, 4 * D)
        _mound_blade(img, cx, y0, h, rng.randint(3, 5) * D, lean, base,
                     curve=rng.choice([1.0, 1.6, 2.2]))
    for _ in range(rng.randint(2, 3)):  # cattails: a stalk with a long head near its end
        cx = x + rng.randint(w // 5, 4 * w // 5)
        y0 = top.get(cx, base)
        h = min(rng.randint(30, 40) * D, y0 - (base - MOUND_RISE * D) - 6 * D)
        lean = rng.randint(-4, 4) * D
        for i in range(h):
            xx = cx + int(lean * i / h)
            for dx in range(D):
                _mound_put(img, xx + dx, y0 - i, base)
        hx, hy = cx + int(lean * 0.8), y0 - int(h * 0.8)
        for dy in range(-5 * D, 5 * D):
            for dx in range(-2 * D, 2 * D + 1):
                if (dx / (2.2 * D)) ** 2 + (dy / (5.0 * D)) ** 2 <= 1.0:
                    _mound_put(img, hx + dx, hy + dy, base, rim=dx < -D)


def _mound_crystal(img, x, w, base, rng):
    """A crystal cluster: a low rock bank with great shards grown out of it, each
    with a lit west face, and small shards at their feet."""
    top = _mound_body(img, x, w, _bank(rng), base, rng)
    n = rng.randint(3, 4)
    for k in range(n):
        cx = x + int((k + 0.5) * w / n) + rng.randint(-4, 4) * D
        cx = max(x + 10 * D, min(x + w - 10 * D, cx))
        y0 = top.get(cx, base) + 4 * D
        _mound_blade(img, cx, y0, rng.randint(34, 60) * D, rng.randint(12, 18) * D,
                     _fit_lean(cx, rng.randint(-8, 8) * D, x, w, 4 * D), base, facet=True)
    for _ in range(rng.randint(3, 5)):
        cx = x + rng.randint(w // 8, 7 * w // 8)
        y0 = top.get(cx, base) + 2 * D
        _mound_blade(img, cx, y0, rng.randint(10, 18) * D, rng.randint(6, 9) * D,
                     rng.randint(-6, 6) * D, base, facet=True)


def _mound_rubble(img, x, w, base, rng):
    """A heap of fallen blocks: a low rubble bank with squared blocks tumbled on
    it in two courses, chipped and askew, lit on top and west."""
    top = _mound_body(img, x, w, _bank(rng), base, rng, lumps=3)
    for course in range(2):
        bx = x + rng.randint(2, 8) * D + course * rng.randint(8, 14) * D
        laid = 0
        while bx < x + w - 18 * D:
            bw = rng.randint(16, 28) * D
            bh = rng.randint(16, 24) * D
            y1 = top.get(bx + bw // 2, base) + 3 * D - course * rng.randint(16, 22) * D
            chip = rng.randint(4, 8) * D
            east = rng.random() < 0.5  # one corner broken off, cut straight (12.146)
            shear = rng.randint(-7, 7) * D  # a fallen block sits askew
            bw = min(bw, x + w - bx - max(0, shear) - 2 * D)  # inside the mass's span
            if bx + min(0, shear) < x or bw < 10 * D or (course and laid and rng.random() < 0.35):
                bx += max(bw, 0) + 6 * D
                continue
            face = 3 * D  # the lit top face: a block, not a tombstone (12.146)
            for dy in range(bh + 1):
                sx = bx + shear * dy // bh
                for dx in range(bw):
                    cut = chip - (bh - dy)
                    if cut > 0 and ((east and dx >= bw - cut) or (not east and dx < cut)):
                        continue  # one chipped upper corner, a straight break
                    _mound_put(img, sx + dx, y1 - dy, base,
                               rim=bh - dy < face or dx < D
                               or (cut > 0 and dx == (bw - cut - 1 if east else cut)))
            laid += 1
            bx += bw + rng.randint(3, 7) * D  # a dark seam of air between blocks


def _mound_fence(img, x, w, base, rng):
    """A timber pile: a low bank of earth and splinters with a broken post, a
    plank leaning on it and a second board fallen against it from the far side."""
    top = _mound_body(img, x, w, _bank(rng), base, rng)
    px = x + rng.randint(w // 3, 2 * w // 3)
    _mound_blade(img, px, top.get(px, base) + 2 * D, rng.randint(36, 46) * D,
                 rng.randint(7, 9) * D, rng.randint(-2, 2) * D, base, point=False)
    for k, side in enumerate(rng.sample([w // 8, 7 * w // 8], 2)):
        # the first leans high on the post; the second has slid down it, so the
        # pile is no tent of two matched boards
        sx = x + side
        sy = top.get(sx, base)
        ex = px
        ey = top.get(px, base) - (rng.randint(24, 32) if k == 0 else rng.randint(4, 9)) * D
        n = max(abs(ex - sx), abs(ey - sy))
        for i in range(n):
            f = i / n
            for th in range(5 * D):
                _mound_put(img, sx + int((ex - sx) * f), sy + int((ey - sy) * f) + th, base,
                           rim=th < D)


def _mound_contour(img, x, w, base):
    """Light the top edge of every piece of a mass (12.146): each mass pixel
    with air above it takes the rim tone, one world pixel deep, so fronds,
    blades, shards, blocks and timbers part from each other and from the bank
    at 1x instead of merging into one dark shape."""
    a = img.getchannel("A").load()
    body = c(FORE_BODY, MOUND_A)
    edge = []
    for col in range(x - 8 * D, x + w + 8 * D):
        xx = col % BG_W
        for y in range(base - MOUND_RISE * D, base - 2 * D):
            if a[xx, y] >= MOUND_A and a[xx, y - D] < MOUND_A:
                edge.append((xx, y))
    px = img.load()
    for xx, y in edge:
        for dy in range(D):
            if px[xx, y + dy] == body:
                px[xx, y + dy] = c(FORE_RIM, MOUND_RIM_A)


STONE_FACE = 2  # world px: the dressed face under a wall stone's lit top and west edge


STONE_CRACK = 0.6  # the share of wall stones with a weathered crack


def _crack_tone():
    """Darker than the body: a crack's shadow, opaque."""
    b = c(FORE_BODY)
    return tuple(v * 3 // 5 for v in b[:3]) + (MOUND_A,)


def _half_tone():
    """Halfway between the zone's body and its lit edge, opaque."""
    b, r = c(FORE_BODY), c(FORE_RIM)
    return tuple((b[i] + r[i]) // 2 for i in range(3)) + (MOUND_A,)


def _mound_masonry(img, x, w, base, rng):
    """A broken stretch of wall (Hearthroot, the Spires; bible 12.162): courses
    of dressed stone in running bond rising from a low rubble bank, tallest at
    one end and crumbling down in ragged steps to the other, every stone lit
    along its top and west face with a dark joint between stones, and a stone
    or two fallen askew at its low end. Nothing in it stands up as a post or a
    stake, and its laid courses part it from the Tower's tumbled blocks."""
    top = _mound_body(img, x, w, _bank(rng), base, rng, lumps=3)
    pad = 6 * D
    x0, x1 = x + pad, x + w - pad
    wall_w = x1 - x0
    high_west = rng.random() < 0.5
    seat = min(top.get(c_, base) for c_ in range(x0, x1, D)) + 6 * D
    courses = rng.randint(4, 5)
    y = seat
    stagger = 0
    for k in range(courses):
        ch = rng.randint(10, 12) * D
        if y - ch < base - MOUND_RISE * D:
            break
        # the course's length from the high end: each one shorter, ragged
        frac = 1.0 - k * rng.uniform(0.16, 0.22)
        length = max(34 * D, int(wall_w * frac) - rng.randint(0, 6) * D)
        sx = 0 - stagger
        while sx < length:
            sw = rng.randint(14, 22) * D
            a0, a1 = max(0, sx), min(length, sx + sw - D)  # D of joint at its east
            if a1 - a0 >= 10 * D:  # no sliver of a stone at a course end
                for dx in range(a0, a1):
                    col = (x0 + dx) if high_west else (x1 - 1 - dx)
                    lit_west = (dx == a0) if high_west else (dx == a1 - 1)
                    for dy in range(ch - D):  # D of joint under the next course
                        _mound_put(img, col, y - dy, base,
                                   rim=lit_west)  # its top is lit by _mound_contour
                        # A dressed face (bible 12.168): the band under a
                        # stone's lit top and the strip in from its lit west
                        # edge take the half tone, so each stone is a block
                        # with a bevel, not a flat tile.
                        under_top = ch - D - (1 + STONE_FACE) * D <= dy < ch - 2 * D
                        in_west = (dx - a0 if high_west else a1 - 1 - dx) in range(D, (1 + STONE_FACE) * D)
                        if not lit_west and (under_top or in_west) and base - MOUND_RISE * D <= y - dy:
                            put(img, col, y - dy, _half_tone())
                # A weathered crack in most stones (bible 12.168): a dark line
                # walking down from its top, a lit pixel beside it on the west.
                # Its own seed per stone, so the wall's layout is the same as
                # before the cracks.
                crng = random.Random(x0 * 7919 + y * 31 + sx)
                if crng.random() < STONE_CRACK:
                    cx = crng.randint(a0 + 4 * D, a1 - 4 * D) // D * D
                    cy = y - (ch - 2 * D)
                    for _ in range(crng.randint(3, min(6, ch // D - 3))):
                        col = (x0 + cx) if high_west else (x1 - 1 - cx)
                        if base - MOUND_RISE * D <= cy:
                            for i in range(D):
                                for j in range(D):
                                    put(img, col + i, cy + j, _crack_tone())
                                    put(img, col - D + i, cy + j, c(FORE_RIM, MOUND_RIM_A))
                        cx += crng.choice((-D, 0, D))
                        cy += D
            sx += sw
        stagger = (stagger + rng.randint(7, 11) * D) % (18 * D)
        y -= ch
    # A stone or two fallen askew at the wall's low end.
    for _ in range(rng.randint(1, 2)):
        bw = rng.randint(12, 16) * D
        bh = rng.randint(8, 10) * D
        bx = (x1 - bw - rng.randint(0, 10) * D) if high_west else (x0 + rng.randint(0, 10) * D)
        by = top.get(bx + bw // 2, base) + 2 * D
        shear = rng.choice([-1, 1]) * rng.randint(2, 4) * D
        for dy in range(bh):
            ox = bx + shear * dy // bh
            for dx in range(bw):
                _mound_put(img, ox + dx, by - dy, base, rim=dy >= bh - 2 * D or dx < D)


def _mound_flooded(img, x, w, base, rng):
    """A drowned column (Vorrhallow; bible 12.167): a low bank of silt and fallen
    stone with the broken shaft of one of the hall's columns standing out of it,
    26 to 34 px wide, built of drums with a dark joint and a lit top between
    them, broken off in a slant; a shorter stump beside it and a slab fallen
    askew at its foot, and the near water's line lit across all of them."""
    top = _mound_body(img, x, w, _bank(rng), base, rng, lumps=3)
    tops = {}

    def piece(cx, cw, rise, drums):
        x0 = max(x + 4 * D, min(x + w - 4 * D - cw, cx - cw // 2))
        seat = max(top.get(col, base) for col in range(x0, x0 + cw, D)) + 3 * D
        broken = _broken_top(rng, cw, rng.randint(6, 12) * D)
        joints = []
        y = seat - rng.randint(10, 14) * D
        while drums and y > base - rise * D:
            joints.append(y)
            y -= rng.randint(16, 22) * D
        for dx in range(cw):
            col = x0 + dx
            t = max(base - MOUND_RISE * D, base - rise * D + max(0, broken[dx]))
            tops[col] = min(tops.get(col, base), t)
            for yy in range(t, seat + 1):
                joint = any(j - D < yy <= j for j in joints)
                lit = any(j < yy <= j + D for j in joints) or _fluted(dx, cw)
                if joint:
                    _mound_put(img, col, yy, base)
                else:
                    _mound_put(img, col, yy, base, rim=lit)
        return x0, x0 + cw

    col_w = rng.randint(26, 34) * D
    cx = x + rng.randint(w // 3, 2 * w // 3)
    a0, a1 = piece(cx, col_w, rng.randint(54, 64), True)
    # The shorter stump stays under the fringe's top, so over it the mass is one
    # shaft with air beside it (MOUND_OPEN).
    side = -1 if a0 - x > x + w - a1 else 1
    sw = rng.randint(16, 22) * D
    sx = (a0 - sw // 2 - rng.randint(4, 8) * D) if side < 0 else (a1 + sw // 2 + rng.randint(4, 8) * D)
    piece(sx, sw, rng.randint(24, FORE_MAX_RISE - 4), False)
    # A slab fallen askew at the far foot.
    bw, bh = rng.randint(14, 20) * D, rng.randint(6, 9) * D
    bx = (a1 + rng.randint(2, 6) * D) if side < 0 else (a0 - bw - rng.randint(2, 6) * D)
    bx = max(x + 4 * D, min(x + w - 4 * D - bw, bx))
    by = top.get(bx + bw // 2, base) + 2 * D
    shear = rng.choice([-1, 1]) * rng.randint(2, 4) * D
    for dy in range(bh):
        ox = bx + shear * dy // bh
        for dx in range(bw):
            _mound_put(img, ox + dx, by - dy, base, rim=dx < D)
            tops[ox + dx] = min(tops.get(ox + dx, base), by - bh)
    # The silt banks up over the feet of the stones, so they stand in it.
    for col, t in top.items():
        t = base - (base - t) // 2  # half the bank's height, so they stand clear of it
        t -= t % D
        if t < base - 3 * D:
            for yy in range(t + D, base + 1):
                _mound_put(img, col, yy, base)
            _mound_put(img, col, t, base, rim=True)
    _flood_line(img, x, x + w, tops.get, base, lambda xx, yy: _mound_put(img, xx, yy, base, rim=True))


MOUND_SHAPE = {
    "fern": _mound_fern, "reed": _mound_reed, "crystal": _mound_crystal,
    "rubble": _mound_rubble, "fence": _mound_fence, "masonry": _mound_masonry,
    "flooded": _mound_flooded,
}
# The matters that stack solid, with seams of air between their stones
# (MOUND_OPEN_BLOCKS rather than MOUND_OPEN over the fringe).
MOUND_STACKED = ("rubble", "masonry")


def mound_spans(zone):
    """Where the masses stand on the canvas, as (x, width) in canvas pixels:
    two or three, with air between them and a clear run of MOUND_CLEAR_RUN."""
    rng = random.Random(sum(ord(ch) for ch in zone) + 1271)
    spans = []
    x = rng.randint(20, 120) * D
    while len(spans) < 3:
        w = rng.randint(70, 110) * D
        if x + w > BG_W - 20 * D:
            break
        spans.append((x, w))
        x += w + rng.randint(150, 260) * D
    return spans


def foreground(zone):
    """The near-black foreground silhouette for `zone`: protrusions of the zone's
    material rising from a solid ground band at the view bottom, over a mostly
    transparent canvas (bible 12.11), and a few broad masses of the same matter
    rising higher (12.127)."""
    with _zone_tones(zone):
        return _foreground(zone)


def _foreground(zone):
    img = Image.new("RGBA", (BG_W, BG_H), CLEAR)
    shape = FORE_SHAPE[FORE_KIND[zone]]
    rng = random.Random(sum(ord(ch) for ch in zone) + 700)
    base = FORE_FLOOR - FORE_BAND
    x = -rng.randint(10, 30) * D
    while x < BG_W + 20 * D:
        x += shape(img, x, base, rng)
    mound = MOUND_SHAPE[FORE_KIND[zone]]
    mrng = random.Random(sum(ord(ch) for ch in zone) + 1272)
    for mx, mw in mound_spans(zone):
        mound(img, mx, mw, base, mrng)
        _mound_contour(img, mx, mw, base)
    _fore_fill(img)  # the band last, so it covers the protrusion roots cleanly
    return img


# --- The hanging frame (design bible 12.121) ------------------------------------
# The independent grade of pass 640: no foreground layer frames the rooms. The
# low fringe (12.11, 12.29) only edges the bottom of the view. This is its
# partner at the top: the zone's own material hanging into the view from above
# (root tangles, leaf clumps, moss beards, crystal stalactites, a broken lintel
# with chains, a rafter with ropes), in clusters with clear air between them, so
# the play field is seen through a near frame the way Hollow Knight and
# Blasphemous frame theirs. Backdrop locks it to the view's top edge and slides
# it a little slower than the low fringe (HANG_SCROLL), so the two near layers
# shear against each other. No band: nothing runs the width (Sean's note of
# 2026-11-09 on the dark band, 12.25), and nothing drops below HANG_MAX_DROP.
HANG_KIND = {
    "heartwood": "roots", "boughs": "leaves",
    "haar": "moss", "sunken": "moss",
    "evercrown": "shards", "vorrhallow": "shards",
    "tower": "chains", "trials": "chains",
    "hearthroot": "rafter", "spires": "rafter",
}
# The deepest a hanging shape reaches below the view's top, world pixels
# (Backdrop.HANG_MAX_DROP mirrors it): a sixth of the 360 px view.
HANG_MAX_DROP = 60
# The share of the top row the clusters may cover at most, so air shows between.
HANG_MAX_COVER = 0.5
# More solid than the low fringe (176): a frame is the darkest thing on screen,
# where a see-through fringe over the ground washed out into the fog.
MASS_A, STRAND_A, HANG_RIM_A = 224, 200, 212


def _hang_put(img, x, y, alpha=STRAND_A, rim=False):
    if 0 <= y < HANG_MAX_DROP * D:
        put(img, x, y, c(FORE_RIM if rim else FORE_BODY, HANG_RIM_A if rim else alpha))


def _hang_mass(img, x0, w, depth, rng, lumps=None):
    """An irregular clump hugging the top edge: overlapping half-ellipses at most
    `depth` deep across `w`, with a faint rim along its lower edge. Returns the
    lowest y of the mass in each column, for strands to hang from."""
    lumps = lumps or max(2, w // (14 * D))
    low = {}
    for k in range(lumps):
        cx = x0 + int((k + 0.5) * w / lumps) + rng.randint(-3, 3) * D
        rx = max(4 * D, int(w / lumps * rng.uniform(0.6, 0.95)))
        ry = max(3 * D, int(depth * rng.uniform(0.45, 1.0)))
        for dx in range(-rx, rx + 1):
            f = 1.0 - (dx / rx) ** 2
            if f <= 0:
                continue
            low[cx + dx] = max(low.get(cx + dx, 0), int(ry * f ** 0.5))
    # A ragged underside, not a clean scallop: the edge wanders by a smoothed
    # random walk, and short tips (hairs, leaf points, grit) hang off it.
    walk = 0.0
    for col in sorted(low):
        walk = max(-2.5 * D, min(2.5 * D, walk + rng.uniform(-0.9, 0.9) * D))
        if low[col] > 2 * D:
            low[col] = max(D, low[col] + int(walk))
            if rng.random() < 0.18:
                low[col] += rng.randint(1, 4) * D
    for col, yb in low.items():
        for y in range(yb):
            _hang_put(img, col, y, MASS_A)
        _hang_put(img, col, yb, rim=True)
    return low


def _hang_strand(img, x, y0, length, w, rng, sway=None, rim=True):
    """A tapering strand hanging from (x, y0), bending in one gentle curve."""
    sway = rng.uniform(-6, 6) * D if sway is None else sway
    for i in range(length):
        t = i / max(1, length)
        half = int(w * (1.0 - 0.75 * t) / 2)
        cx = x + int(sway * math.sin(t * math.pi * 0.5))
        for dx in range(-half, half + 1):
            _hang_put(img, cx + dx, y0 + i)
        if rim:
            _hang_put(img, cx + half + 1, y0 + i, rim=True)
    return x + int(sway)


def _hang_roots(img, x, rng):
    """A root tangle: a knotted clump with thick roots hanging out of it, some forked."""
    w = rng.randint(40, 90) * D
    low = _hang_mass(img, x, w, rng.randint(8, 16) * D, rng)
    for _ in range(rng.randint(3, 6)):
        cx = x + rng.randint(4, w // D - 4) * D
        top = low.get(cx, 0)
        length = rng.randint(16, 44) * D
        end = _hang_strand(img, cx, top, length, rng.randint(2, 4) * D, rng)
        if rng.random() < 0.5:  # a fork, thinner and shorter
            _hang_strand(img, (cx + end) // 2, top + length // 2, length // 2, 2 * D, rng,
                         sway=rng.choice([-1, 1]) * 5 * D)
    return w + rng.randint(60, 140) * D


def _hang_leaves(img, x, rng):
    """A leaf clump with vines hanging out of it, leaf pairs down each vine."""
    w = rng.randint(50, 100) * D
    low = _hang_mass(img, x, w, rng.randint(14, 26) * D, rng, lumps=rng.randint(4, 7))
    for _ in range(rng.randint(2, 4)):
        cx = x + rng.randint(6, w // D - 6) * D
        top = low.get(cx, 0)
        length = rng.randint(14, 34) * D
        sway = rng.uniform(-5, 5) * D
        _hang_strand(img, cx, top, length, D, rng, sway=sway, rim=False)
        side = rng.choice([-1, 1])
        for j in range(3 * D, length, 5 * D):  # leaves alternate down the vine, drooping
            lx = cx + int(sway * math.sin(j / length * math.pi * 0.5)) + side * 2 * D
            ly = top + j + 3 * D
            for dy in range(-4 * D, 4 * D + 1):
                for dx in range(-2 * D, 2 * D + 1):
                    if (dx / (2.2 * D)) ** 2 + (dy / (4.2 * D)) ** 2 <= 1.0:
                        _hang_put(img, lx + dx + (side * dy) // 3, ly + dy)
            side = -side
    return w + rng.randint(90, 160) * D  # wide clumps, so wider air between


def _hang_moss(img, x, rng):
    """A moss beard: a thin clump with many ragged strands, longest in its middle."""
    w = rng.randint(40, 80) * D
    low = _hang_mass(img, x, w, rng.randint(5, 11) * D, rng)
    for _ in range(rng.randint(8, 14)):
        cx = x + rng.randint(2, w // D - 2) * D
        mid = abs((cx - x) / w - 0.5)
        length = max(4 * D, int(rng.randint(8, 46) * D * (1.0 - mid)))
        _hang_strand(img, cx, low.get(cx, 0), length, rng.choice([1, 2, 2]) * D, rng,
                     sway=rng.uniform(-2, 2) * D, rim=False)
    return w + rng.randint(60, 140) * D


def _hang_shards(img, x, rng):
    """A rock lip with crystal stalactites: straight tapering points."""
    w = rng.randint(36, 70) * D
    low = _hang_mass(img, x, w, rng.randint(6, 12) * D, rng)
    for _ in range(rng.randint(2, 5)):
        cx = x + rng.randint(4, w // D - 4) * D
        top = low.get(cx, 0)
        length = rng.randint(12, 42) * D
        half0 = rng.randint(3, 7) * D
        lean = rng.randint(-3, 3) * D
        for i in range(length):
            t = i / length
            half = int(half0 * (1.0 - t))
            ox = cx + int(lean * t)
            for dx in range(-half, half + 1):
                _hang_put(img, ox + dx, top + i)
            _hang_put(img, ox - half - 1, top + i, rim=True)
    return w + rng.randint(60, 140) * D


def _hang_chains(img, x, rng):
    """A broken stone lintel at the top edge, with a chain or two hanging from it."""
    w = rng.randint(40, 80) * D
    depth = rng.randint(10, 16) * D
    chip_l, chip_r = rng.randint(2, 8) * D, rng.randint(2, 8) * D
    for i in range(w):  # flat underside, chipped at both ends
        yb = depth
        if i < chip_l:
            yb = int(depth * (0.3 + 0.7 * i / chip_l))
        elif i > w - chip_r:
            yb = int(depth * (0.3 + 0.7 * (w - i) / chip_r))
        for y in range(yb):
            _hang_put(img, x + i, y, MASS_A)
        _hang_put(img, x + i, yb, rim=True)
    for _ in range(rng.randint(1, 2)):
        cx = x + rng.randint(8, w // D - 8) * D
        length = rng.randint(16, 40) * D
        link = 5 * D
        for j in range(0, length, link):
            y = depth + j
            if (j // link) % 2 == 0:  # a link face on: an open oval
                for a in range(32):
                    ang = a / 32 * math.tau
                    _hang_put(img, cx + int(2 * D * math.cos(ang)), y + link // 2 + int(link / 2 * math.sin(ang)))
            else:  # a link edge on: a short bar
                for yy in range(link):
                    _hang_put(img, cx, y + yy)
                    _hang_put(img, cx + 1, y + yy)
        if rng.random() < 0.6:  # a hook at the end
            y = depth + length + D
            for a in range(20):
                ang = a / 20 * math.pi
                _hang_put(img, cx + int(3 * D * math.cos(ang)), y + int(3 * D * math.sin(ang)))
    return w + rng.randint(60, 140) * D


def _hang_rafter(img, x, rng):
    """A rafter's end slanting down out of the top edge, with ropes off it."""
    w = rng.randint(60, 110) * D
    drop = rng.randint(14, 26) * D
    thick = rng.randint(5, 8) * D
    d = rng.choice([-1, 1])
    for i in range(w):
        yc = int(drop * (i / w if d > 0 else 1.0 - i / w))
        for y in range(max(0, yc - thick), yc):
            _hang_put(img, x + i, y, MASS_A)
        _hang_put(img, x + i, yc, rim=True)
    for _ in range(rng.randint(1, 3)):  # ropes, frayed at the end
        i = rng.randint(8, w // D - 8) * D
        yc = int(drop * (i / w if d > 0 else 1.0 - i / w))
        length = rng.randint(10, 30) * D
        _hang_strand(img, x + i, yc, length, D, rng, sway=rng.uniform(-2, 2) * D, rim=False)
        for f in (-1, 0, 1):
            for m in range(3 * D):
                _hang_put(img, x + i + f * (m // 2), yc + length + m)
    return w + rng.randint(70, 150) * D


HANG_SHAPE = {
    "roots": _hang_roots, "leaves": _hang_leaves, "moss": _hang_moss,
    "shards": _hang_shards, "chains": _hang_chains, "rafter": _hang_rafter,
}


def hanging(zone):
    """The near frame hanging into the top of the view for `zone` (bible
    12.121): clusters of the zone's material over a transparent canvas the size
    of the other layers, wrapping sideways."""
    with _zone_tones(zone, HANG_TONES):
        return _hanging(zone)


def _hanging(zone):
    img = Image.new("RGBA", (BG_W, BG_H), CLEAR)
    shape = HANG_SHAPE[HANG_KIND[zone]]
    rng = random.Random(sum(ord(ch) for ch in zone) + 1211)
    x = rng.randint(0, 60) * D
    while x < BG_W - 40 * D:
        x += shape(img, x, rng)
    return img


# --- Ridge parallax layer (design bible 12.12) ---------------------------------
# A distant silhouette ridgeline between the far backdrop and the mid layer, so
# the parallax recedes through three depths instead of two (the independent
# grade's recurring "depth collapse"). Backdrop draws it with atmospheric-
# perspective knobs between far and mid (bible 12.5), so it sits back in the haze
# and never competes with the play field — a pure depth cue, behind everything
# the player touches, combat untouched. One parametrized painter (like the
# foreground, bible 12.11): a seamless rolling ridgeline whose crest profile is
# the zone's distant material — great crowns over the woods, jagged shards over the
# crystal halls, broken crags over the stone towers, battlemented roofs over the
# hearth towns, low mounds over the marsh springs.
RIDGE_KIND = {
    # The Heartwood stands on great arching roots of its own (pass 642, 12.118): it
    # shared the High Boughs' firs, and the pass 640 grade saw one pine band behind both.
    "heartwood": "root", "boughs": "crown",
    "haar": "mound", "sunken": "hall",
    "evercrown": "shard", "vorrhallow": "arcade",
    "tower": "works", "trials": "crag",
    # The Spires stand on ruined spires of their own (pass 601): with one roofline
    # each, the town's window-dotted skyline repeated in the storm (pass 600 grade).
    "hearthroot": "roof", "spires": "spire",
}
# Body silhouette and a one-step-lighter crest rim: a dark shade of each zone's
# dominant ramp, so the ridge belongs to its world even before the haze recedes
# it (the warm hearth and cold spring never share one ridge colour).
RIDGE_COLOR = {
    "heartwood": ("bark-1", "bark-2"), "boughs": ("leaf-1", "leaf-2"),
    "haar": ("sky-1", "sky-2"), "sunken": ("sky-1", "sky-2"),
    # The two crystal halls sit a shade deeper, each in its own hue (bible 12.48):
    # Vorrhallow's drowned blue, the Evercrown's wine.
    "evercrown": ("crystal-0", "crystal-1"), "vorrhallow": ("sky-0", "sky-1"),
    "tower": ("stone-1", "stone-2"), "trials": ("stone-1", "stone-2"),
    "hearthroot": ("stone-1", "stone-2"), "spires": ("stone-1", "stone-2"),
}
RIDGE_BASE = int(BG_H * 0.56)  # the ridgeline's resting canvas y (the horizon)
RIDGE_A = 236                  # a touch see-through, so the far sky grades through
RIDGE_RIM_A = 212


def _ridge_roll(rng):
    """A seamless rolling baseline, canvas px above RIDGE_BASE per column, summed
    from sines with whole-number cycle counts so the left and right edges meet
    (the layer repeats sideways)."""
    h = [0.0] * BG_W
    for cyc, lo, hi in ((rng.randint(2, 3), 10, 16), (rng.randint(4, 6), 5, 9), (rng.randint(8, 11), 2, 4)):
        amp = rng.uniform(lo, hi) * D
        ph = rng.uniform(0, 2 * math.pi)
        for x in range(BG_W):
            h[x] += amp * math.sin(2 * math.pi * cyc * x / BG_W + ph)
    return h


def _tri(teeth, cx, half, peak, lean=0):
    """A triangular crest `half` wide, `peak` tall, into `teeth` (indices wrap). A
    `lean` slides both feet that far sideways under the apex at `cx`. (Until pass 635
    each column was slid instead, which left gaps in a leaning shard's crest, and each
    gap drew a cleft: the crystal halls' ridge was striped.)"""
    left, right = min(-1, lean - half), max(1, lean + half)
    for o in range(left, right + 1):
        v = peak * (o - left) / -left if o <= 0 else peak * (right - o) / right
        i = (cx + o) % BG_W
        teeth[i] = max(teeth[i], v)


def _block(teeth, cx, half, peak):
    """A flat-topped block (a battlement), into `teeth` (indices wrap)."""
    for dx in range(-half, half + 1):
        teeth[(cx + dx) % BG_W] = max(teeth[(cx + dx) % BG_W], peak)


def _jag(teeth, cx, half, peak, rng):
    """A random-walk crest for broken rock, into `teeth` (indices wrap)."""
    steps = rng.randint(3, 6)
    pts = [rng.uniform(0.3, 1.0) * peak for _ in range(steps + 1)]
    for dx in range(-half, half + 1):
        f = (dx + half) / max(1, 2 * half) * steps
        a = int(f)
        fr = f - a
        v = pts[a] * (1 - fr) + pts[min(a + 1, steps)] * fr
        teeth[(cx + dx) % BG_W] = max(teeth[(cx + dx) % BG_W], v)


# The Spires' ruined towers (design bible 12.98, pass 622). Until then every spire
# was one pole 6 to 12 px wide under a point or a notched crown, in one tone, and the
# pass 615 grade read the storm ledge's skyline as a flat one-value silhouette (in the
# room, a row of fence posts). A spire now has a form of its own: a needle under a
# cone, a notched crown, a tower sheared off at a slant, or a keep (a broad base with
# a shaft standing on it); and some pairs are joined by a bridge, whole or fallen.
SPIRE_FORMS = (("needle", 0.3), ("crown", 0.16), ("broken", 0.27), ("keep", 0.27))
SPIRE_SPAN_SHARE = 0.5         # the share of near pairs of spires that a bridge joins (every other one still whole)
SPIRE_SPAN_GAP = (10 * D, 40 * D)  # how far apart two spires' walls may be for a bridge


def _spire(rng, cx, ground):
    """One ruined spire, standing level at `ground`: its form, its shaft's half
    width and wall height, its base (a keep's: half width and height) and its crest
    height per column offset (`roof`)."""
    r, form = rng.random(), "keep"
    for name, share in SPIRE_FORMS:
        if r < share:
            form = name
            break
        r -= share
    half, wall = rng.randint(3, 5) * D, rng.randint(34, 68) * D
    if form == "broken":
        half, wall = rng.randint(4, 7) * D, rng.randint(30, 58) * D
    top, base = form, None
    if form == "keep":
        base = (half + rng.randint(4, 6) * D, int(wall * rng.uniform(0.4, 0.58)))
        top = rng.choice(("needle", "broken"))
    lean, drop = rng.choice((-1, 1)), rng.randint(8, 15) * D
    roof = {}
    for dx in range(-half, half + 1):
        if top == "needle":
            v = wall + (half - abs(dx)) * 1.6
        elif top == "crown":
            v = wall - (2 * D if (dx + half) // (2 * D) % 2 else 0)
        else:
            # Sheared off at a slant, in ragged steps two pixels wide.
            t = (dx + half) / (2 * half)
            step = (dx + half) // (2 * D)
            v = wall - drop * (t if lean > 0 else 1 - t) + (hash2(cx // D, step, 131) - 0.5) * 6 * D
            v = D * round(v / D)
        roof[dx] = ground + v
    if base:
        for dx in range(-base[0], base[0] + 1):
            if abs(dx) > half:
                # The base's shoulder: a short slope up to the shaft.
                roof[dx] = ground + base[1] + min(3 * D, base[0] - abs(dx))
    return {"cx": cx, "half": half, "form": form, "top": top, "ground": ground, "wall": wall,
            "base": base, "roof": roof}


def _spire_span(rng, a, b, roll, roofs, whole):
    """A bridge from spire `a` to spire `b`, or None where none can stand: its deck's
    height, and per column its underside and the ground or masonry below it. A
    fallen bridge leaves a stub on each tower and open sky between."""
    x0, x1 = a["cx"] + a["half"] + 1, b["cx"] - b["half"] - 1
    # A spire carries one bridge at most: two make a cross of it.
    if a.get("bridged") or not SPIRE_SPAN_GAP[0] <= x1 - x0 <= SPIRE_SPAN_GAP[1] or rng.random() >= SPIRE_SPAN_SHARE:
        return None
    lowest = min(min(a["roof"][dx] for dx in range(-a["half"], a["half"] + 1)),
                 min(b["roof"][dx] for dx in range(-b["half"], b["half"] + 1)))
    solid = {x: roll[x % BG_W] if roofs[x % BG_W] is None else max(roll[x % BG_W], roofs[x % BG_W])
             for x in range(x0, x1 + 1)}
    floor = max(solid.values())
    deck = floor + (lowest - floor) * rng.uniform(0.45, 0.7)
    if lowest - deck < 6 * D or deck - floor < 9 * D:
        return None
    hole = (rng.uniform(0.3, 0.45), rng.uniform(0.55, 0.75))
    rise = min((x1 - x0) * 0.4, deck - floor - 5 * D)
    under = {}
    for x in range(x0, x1 + 1):
        t = (x - x0) / (x1 - x0)
        if not whole and hole[0] < t < hole[1]:
            continue
        # A pointed arch: thin at the crown, deep where it springs from a tower.
        under[x] = deck - 3 * D - rise * abs(2 * t - 1) ** 1.6
    return {"form": "span", "deck": deck, "under": under, "solid": solid, "whole": whole}


# The Heartwood's roots (bible 12.118, painted since 12.233, pass 811): great roots
# that climb out of the ground, lean over and dive back in, each its own height and
# reach, over a tangle of lesser ones. Three rows, each darker than the one behind it,
# and the far layer shows under the crest's arches.
# They stand right behind the play line, so their values are close together and none is
# as dark or as crisp as a platform's edge.
ROOT_ROWS = (  # bark and moss, lightest first
    (("umber-2", "umber-2", "bark-1", "umber-1", "umber-1"), ("moss-2", "moss-1", "moss-1", "umber-1", "umber-1")),
    (("umber-1", "umber-1", "bark-1", "stone-1", "umber-0"), ("moss-1", "moss-1", "slate-1", "stone-1", "umber-0")),
    (("bark-1", "bark-1", "bark-0", "umber-0", "umber-0"), ("slate-1", "stone-1", "leaf-0", "moss-0", "umber-0")),
    (("bark-1", "bark-0", "umber-0", "moss-0", "night-0"), ("stone-1", "leaf-0", "moss-0", "moss-0", "night-0")))
ROOT_REACH = {"arch": (56, 128), "low": (120, 230), "bent": (50, 96)}  # from foot to foot, px at 1x
ROOT_RISE = {"arch": (0.4, 0.74), "low": (0.12, 0.26), "bent": (0.5, 0.95)}  # its height, as a share of its reach
ROOT_SHAPES = ("arch", "low", "bent", "arch", "low")  # dealt in turn along a row, so no two arches of a size stand together
ROOT_HIGH = 74          # and the highest a crown stands over its feet
ROOT_WIDE = (6, 13)     # its half-width at the crown; its feet are up to twice that
ROOT_NEAR_DROPS = (30 * D, 100 * D)  # the near rows' resting y, below the near crest's
ROOT_FUNGUS = 9         # clusters of glowing fungus at the feet of the crest's roots


def _root_line(rng, shape, x, foot, reach, rise):
    """One great root from its west foot at `x`, or, half the time, its east: an arch
    goes up steeply, over a crown to one side of its middle and down in a long slope;
    a low one runs along the ground in two swells; a bent one leans up to a torn end."""
    crown = rng.uniform(0.24, 0.42)
    line = {"arch": [(0, -0.5), (0.05, 0.42), (crown, 1), (crown + 0.3, 0.72), (0.9, 0.22), (1.06, -0.5)],
            "low": [(0, -0.9), (0.14, 0.8), (0.34, 0.55), (0.6, 1), (0.84, 0.5), (1.02, -0.9)],
            "bent": [(0, -0.5), (0.06, 0.2), (0.2, 0.55), (0.46, 0.82), (0.74, 0.95), (1, 0.84)]}[shape]
    if rng.random() < 0.5:
        line = [(1 - u, v) for u, v in line]
    return [(x + u * reach, foot - (v + rng.uniform(-0.06, 0.06)) * rise) for u, v in line]


def _root_row(px, rng, ground, ramps, alpha, scale, gap, seed, moss, clear=None):
    """A row of great roots on `ground` (the row each column's feet stand on), the
    farther ones first; no crown rises past `clear`. Returns them, west to east."""
    colors, row, x = _colors(ramps), [], 0
    while x < BG_W - 24 * D:
        shape = ROOT_SHAPES[len(row) % len(ROOT_SHAPES)]
        reach = rng.uniform(*ROOT_REACH[shape]) * D * scale
        rise = min(reach * rng.uniform(*ROOT_RISE[shape]), ROOT_HIGH * D * scale)
        wide = min(rng.uniform(*ROOT_WIDE) * D * scale, reach * 0.14)
        foot = float(ground[int(x + reach / 2) % BG_W])
        line = _root_line(rng, shape, x, foot, reach, rise)
        ends = [wide * k for k in ((2.0, 1.6, 1.1, 0.8, 0.45, 0.06) if shape == "bent" else (2.0, 1.5, 1.0, 0.95, 1.2, 1.8))]
        row.append({"shape": shape, "x": x, "reach": reach, "rise": rise, "foot": foot, "wide": wide, "line": line, "ends": ends})
        x += reach * rng.uniform(*gap)
    for k in sorted(range(len(row)), key=lambda k: rng.random()):
        r = row[k]
        fade = lambda y, foot=r["foot"], rise=r["rise"]: 0.7 * np.clip((y - foot + 0.5 * rise) / max(1, rise), 0, 1)
        for j, (branch, thin) in enumerate(_strands(rng, r["line"], r["ends"], 0, 1)):
            rootwork.Limb(branch, thin, seed + 20 * k + j + 3, moss, -0.15, fade).blit(px, colors, alpha, clear, rootwork.SHADE)
        rootwork.Limb(r["line"], r["ends"], seed + 20 * k, moss, 0.0, fade).blit(px, colors, alpha, clear, rootwork.SHADE)
    return row


def root_range(zone):
    """The Heartwood's ridge layer: a crest of great roots with the far wall under
    their arches, a second row before it, and two near rows sinking into the dark."""
    seed = sum(ord(ch) for ch in zone)
    rng = random.Random(seed + 1300)
    light = RIDGE_LIGHT[zone]
    px = np.zeros((BG_H, BG_W, 4), np.uint8)
    y = np.arange(BG_H)[:, None]
    hill = np.array(_ridge_roll(random.Random(seed + 1300)))
    ground = RIDGE_BASE + 12 * D - hill
    # The ground: earth in torn clusters, darker as it goes down.
    earth = np.round(ground + 10 * D * (crag.noise(BG_W, 1, 22 * D, 8, seed + 3)[0] - 0.5)).astype(int)
    lit = crag.rock_light(BG_W, BG_H, 22 * D, seed + 4) - np.clip((y - earth[None]) / (70 * D), 0, 1.2) + 0.1
    tones = crag.gather(crag.cut(lit, (1.0, 0.35, -0.3)), 4, 1, 2)
    _lay(px, y >= earth[None], tones, ("umber-2", "umber-1", "bark-1", "umber-0"), RIDGE_A)
    crest = _root_row(px, rng, ground, ROOT_ROWS[0], RIDGE_A, 1.0, (0.42, 0.8), 2000, 0.55)
    top = (px[..., 3] > 0).argmax(0)
    _smoke_lies(px, ground + 16 * D, 40 * D, seed + 30, HOLLOW_SMOKE)
    _root_row(px, rng, ground + 34 * D, ROOT_ROWS[1], RIDGE_A, 0.8, (0.5, 0.95), 2300, 0.5, top + 8 * D)
    # Fungus glowing in clusters where a root goes into the ground.
    img = Image.fromarray(px, "RGBA")
    for r in rng.sample(crest, min(len(crest), ROOT_FUNGUS)):
        fx, fy = r["line"][rng.choice((1, 4))]
        for k in range(rng.randint(2, 4)):
            x, at, half = int(fx + rng.uniform(-9, 9) * D), int(fy + k * 4 * D), rng.randint(2, 4)
            for dx in range(-half, half + 1):
                for dy in range(0 if abs(dx) < half else 1, 2):
                    if 0 <= at + dy < BG_H and img.getpixel(((x + dx) % BG_W, at + dy))[3]:
                        put(img, x + dx, at + dy, c(light, RIDGE_A))
    px = np.array(img)
    base = RIDGE_BASE + RIDGE_NEAR_DROP
    near = np.array(_ridge_roll(random.Random(seed + 2600))) * RIDGE_NEAR_SCALE
    _smoke_lies(px, base - near, 44 * D, seed + 70, HOLLOW_SMOKE)
    for k, drop in enumerate(ROOT_NEAR_DROPS):
        floor = base + drop - near * (1 - 0.3 * k)
        torn = floor + 14 * D * (crag.noise(BG_W, 1, 18 * D, 8, seed + 80 + k)[0] - 0.5)
        px[y >= torn[None]] = c("night-0")
        _root_row(px, rng, floor + 6 * D, ROOT_ROWS[min(k + 2, 3)], 255, 1.15 + 0.25 * k, (0.5, 0.85), 2600 + 300 * k,
                  0.45, top + 26 * D)
    return Image.fromarray(px, "RGBA")


def _ridge_profile(kind, rng, houses=None, ground=None):
    """The crest height (canvas px above RIDGE_BASE) per column: a rolling
    baseline with the zone's teeth raised onto it, seamless across the seam.
    A roofline's houses (or a row of spires and their bridges) are added to `houses`
    when a list is given, and the bare baseline to `ground`."""
    roll = _ridge_roll(rng)
    if ground is not None:
        ground.extend(roll)
    if kind not in ("mound", "shard", "crag", "spire"):
        raise ValueError(f"no ridge profile of kind {kind}: it is painted by a function of its own")
    last = None
    teeth = [0.0] * BG_W
    roofs = [None] * BG_W
    x = rng.randint(0, 20) * D
    while x < BG_W:
        if kind == "mound":
            _tri(teeth, x, rng.randint(14, 26) * D, rng.randint(4, 10) * D)
            x += rng.randint(30, 60) * D
        elif kind == "shard":
            _tri(teeth, x, rng.randint(4, 9) * D, rng.randint(26, 54) * D, lean=rng.randint(-4, 4) * D)
            x += rng.randint(12, 24) * D
        elif kind == "crag":
            _jag(teeth, x, rng.randint(10, 22) * D, rng.randint(14, 40) * D, rng)
            x += rng.randint(14, 30) * D
        elif kind == "spire":
            # A ruined spire, standing level on the ground at its centre (12.98).
            spire = _spire(rng, x, roll[x % BG_W])
            for dx, v in spire["roof"].items():
                i = (x + dx) % BG_W
                roofs[i] = max(roofs[i] or 0.0, v)
            # (After the spire is raised, so a bridge clears no part of its base.)
            whole = houses is not None and sum(1 for h in houses if h["form"] == "span") % 2 == 0
            span = _spire_span(rng, last, spire, roll, roofs, whole) if houses is not None and last else None
            if span:
                spire["bridged"] = True
                for sx in span["under"]:
                    roofs[sx % BG_W] = max(roofs[sx % BG_W] or 0.0, span["deck"])
                houses.append(span)
            if houses is not None:
                houses.append(spire)
            last = spire
            x += rng.randint(24, 46) * D
    return [max(roll[i], roofs[i]) if roofs[i] is not None else roll[i] + teeth[i] for i in range(BG_W)]


# The ridge's body (design bible 12.83, pass 598). The grade after pass 595 read
# the ridge as a flat silhouette with an empty stretch under its crest (the plaza,
# the gear pit, the flooded hall): one colour from the crest to the bottom edge.
# Below the far crest a second, nearer crest of the same material now steps the
# ground into two planes, a band of valley mist parts them, each crest's west
# faces catch the light, and the zone's own distant detail sits in the far plane.
RIDGE_NEAR_DROP = 70 * D       # the near crest's resting y, below RIDGE_BASE
RIDGE_NEAR_SCALE = 0.55        # the near crest's height, as a share of the far one's
RIDGE_MIST = (3 * D, 3 * D, 3 * D, 4 * D)  # the mist bands above the near crest, nearest first
RIDGE_MIST_A = (88, 64, 42, 22)            # their rim alpha, thinning upward
RIDGE_FACE = 6 * D             # how far a lit west face reaches below its crest
RIDGE_FACE_A = 96
# Form in a natural ridge (bible 12.111, pass 635). The pass 630 grade still read the
# woods, mounds and crags as one-value cutouts: past the thin lit faces each plane was
# a single colour. Now the upper slopes catch the sky and fade, each east face falls
# into shadow. (The woods were rows of firs until pass 839, 12.262.)
RIDGE_FORMED = ("mound", "shard", "crag")
RIDGE_SKY = 26 * D             # how far the sky's light reaches below a crest
RIDGE_SKY_A = (78, 46)         # its alpha at the crest, on the far plane and the near one
RIDGE_SHADE = 8 * D            # how far an east face's shadow reaches below its crest
RIDGE_SHADE_A = 150
RIDGE_FOLD_DROP = (24 * D, 46 * D)  # the nearer folds of hills, crystal and crags, below the ground line
RIDGE_FOLD_SCALE = 0.45        # their height, as a share of the crest's
RIDGE_FOLD_FILL_A = (64, 104)  # each fold's body, the seam over the plane, darker nearer
RIDGE_FOLD_SKY = 12 * D        # the sky's light below a fold's crest
RIDGE_FOLD_SKY_A = 90
## The distant lights in a ridge's far plane, by zone: lit windows in the town and
## the Spires' halls, forge lamps in the Tower, crystal glints in the two crystal
## halls. Dark shades (index 2), so the ridge stays under the haze.
RIDGE_LIGHT = {
    "hearthroot": "gold-2", "spires": "ember-2", "tower": "ember-2", "trials": "gold-2",
    "vorrhallow": "crystal-2", "evercrown": "crystal-2",
    # Glowing fungus in the hollows under the Heartwood's roots (12.118).
    "heartwood": "sky-2",
}


def _over(img, x, y, name, alpha):
    """Lays palette colour `name` at `alpha` over what is there (wrapping sideways)."""
    if not 0 <= y < BG_H:
        return
    x = int(x) % BG_W
    under = img.getpixel((x, int(y)))
    img.putpixel((x, int(y)), blend(under, c(name), alpha) if under[3] else c(name, alpha))


def _ridge_shade(name):
    """One step darker on `name`'s ramp (index 0 stays itself)."""
    ramp, i = name.rsplit("-", 1)
    return f"{ramp}-{max(0, int(i) - 1)}"


def _ridge_plane(img, h, base, body, rim, body_a, faces=True, sky=0):
    """One crest plane: `h` (canvas px above `base` per column) filled down to the
    bottom edge in `body`, rimmed in `rim`, with each west face lit below the crest
    (unless `faces` is off: a roofline's houses light their walls instead). With
    `sky`, the upper slopes catch the sky's light at that alpha, fading downward, and
    each east face falls into shadow (12.111), so the plane is not one value."""
    seam = _ridge_shade(body)
    for x in range(BG_W):
        top = base - int(round(h[x]))
        for y in range(max(0, top), BG_H):
            put(img, x, y, c(body, body_a))
        if sky:
            for y in range(top + 1, min(BG_H, top + RIDGE_SKY)):
                _over(img, x, y, rim, sky * (top + RIDGE_SKY - y) // RIDGE_SKY)
            # (Over two columns a side, so a leaning shard's ragged edge shades whole.)
            fall = (h[x - 2] + h[x - 1] - h[x] - h[(x + 1) % BG_W]) / 2
            if fall > 0.5:
                depth = min(RIDGE_SHADE * 2, int(RIDGE_SHADE * (1 + min(fall, 4) / 4)))
                for y in range(top + 1, min(BG_H, top + depth)):
                    _over(img, x, y, seam, RIDGE_SHADE_A * (top + depth - y) // depth)
        # A face that rises to the east looks west, toward the light: it is lit
        # for RIDGE_FACE below the crest, deeper on a steep face.
        # (Over two columns a side since pass 635, so a leaning shard's ragged edge,
        # whose columns rise and fall in turn, lights whole instead of in stripes.)
        rise = (h[x] + h[(x + 1) % BG_W] - h[x - 1] - h[x - 2]) / 2
        if faces and rise > 0.5:
            depth = min(RIDGE_FACE * 2, int(RIDGE_FACE * (1 + min(rise, 4) / 4)))
            for y in range(top + 1, min(BG_H, top + depth)):
                _over(img, x, y, rim, RIDGE_FACE_A * (top + depth - y) // depth)
        put(img, x, top, c(rim, RIDGE_RIM_A))



# The Spires' ridge is painted (design bible 12.228, pass 806). The pass 805 grade read
# it as another art style: a smooth hill with contour lines ruled along it, towers
# shaded in a checker, and a flat black row of teeth in front. It is three planes of
# rock now, each lit as a solid from the upper left and cut into a few steps
# (`crag`), the ruins built of blocks, with cloud lying between the planes.
# A plane's ramp, lightest first: its lit edge, lit face, body, shadow, cleft. The
# farther the plane, the paler and the calmer, so the three stand apart in the haze.
RANGE_FAR = ("stone-3", "stone-2", "night-2", "stone-1", "stone-1")
RANGE_MID = ("stone-2", "stone-1", "night-1", "night-1", "stone-0")
RANGE_NEAR = ("stone-1", "night-1", "stone-0", "night-0", "night-0")
RANGE_CUTS = (0.55, -0.05, -0.6)       # where the light on a face is cut into steps
RANGE_MID_DROP = 34 * D                # the middle plane's resting y, below RIDGE_BASE
RANGE_CRAG = (10 * D, 26 * D, 20 * D)   # how far a plane's crags stand over its roll
RANGE_CLOUD = ("stone-2", "night-2")   # the cloud lying at the foot of the far and the middle plane
# What a far tower is built of: its lit edge, lit face, body and shadow.
SPIRE_STONE = (("stone-3", "stone-2", "stone-1", "stone-0"), ("slate-2", "slate-2", "slate-1", "slate-0"),
               ("ash-2", "ash-2", "ash-1", "ash-0"), ("stone-2", "night-2", "night-1", "night-0"))
SPIRE_NEAR = ("stone-1", "night-1", "stone-0", "night-0")
SPIRE_COURSE = (3 * D, 4 * D)          # a course's height on a far tower and on a near one


def _crag_tops(roll, base, rise, seed):
    """A crest of broken rock over `roll`: the canvas row each column's rock starts at.
    It climbs in ledges and falls off in steps, so no stretch of it is a curve."""
    w = BG_W
    big = crag.noise(w, 1, 46 * D, 8, seed)[0]
    small = crag.noise(w, 1, 13 * D, 8, seed + 1)[0]
    chip = crag.noise(w, 1, 3 * D, 8, seed + 2)[0]
    up = np.array(roll) + rise * (1.5 * (1 - np.abs(2 * big - 1)) ** 1.4 - 0.35) + rise * 0.6 * (small - 0.5)
    # Ledges: the height is held to steps whose edges the chips move.
    step = 5 * D
    held = np.floor((up + chip * step) / step) * step
    return np.round(base - (0.55 * held + 0.45 * up + (chip - 0.5) * 3 * D)).astype(int)


def _lay(px, mask, tones, ramp, alpha):
    """Lays the tone steps `tones` of `ramp` on the pixels of `mask`."""
    cols = np.array([c(n)[:3] for n in ramp], np.uint8)
    px[mask, :3] = cols[np.clip(tones, 0, len(ramp) - 1)][mask]
    px[mask, 3] = alpha


def _rock_plane(px, tops, ramp, size, seed, alpha, dim=0.7):
    """One plane of rock from `tops` down to the layer's foot: split faces in
    clusters, a lit edge that comes and goes along the crest, darker by up to `dim`
    toward its foot."""
    first = max(0, int(tops.min()))
    y = np.arange(first, BG_H)[:, None]
    deep = y - tops[None]
    # The rock under a crest faces the sky, and less light reaches down to the foot.
    lit = crag.rock_light(BG_W, BG_H - first, size, seed) + 0.5 * np.exp(-np.clip(deep, 0, None) / (12 * D))
    lit = lit - np.clip(deep / (110 * D), 0, dim)
    tones = crag.gather(1 + crag.cut(lit, RANGE_CUTS), 5)
    # The edge of the crest, wider where the rock faces the light, gone where it turns.
    slope = np.roll(tops, 2) - np.roll(tops, -2)
    edge = np.where(slope > 1, 2 * D, np.where(slope < -3, 0, D)) * (crag.noise(BG_W, 1, 9 * D, 8, seed + 5)[0] > 0.3)
    tones = np.where(deep < edge[None], 0, tones)
    _lay(px[first:], deep >= 0, tones, ramp, alpha)


def _cloud_bank(px, line, thick, seed, ramp):
    """Cloud lying along `line` (a canvas row per column) on what is already painted:
    long banks in two tones with torn edges, open here and there."""
    y = np.arange(BG_H)[:, None]
    body = 0.65 * crag.noise(BG_W, BG_H, 70 * D, 9 * D, seed) + 0.35 * crag.noise(BG_W, BG_H, 22 * D, 4 * D, seed + 1)
    near = 1 - np.abs(y - line[None]) / thick
    fill = body + 0.42 * np.clip(near, -1, 1)
    tones = crag.gather(crag.cut(fill, (0.93, 0.8)), 3, 2, 1)
    mask = (tones < 2) & (near > 0) & (px[..., 3] > 0)
    _lay(px, mask, tones, ramp, px[mask, 3])


def _tower(px, sp, tops, foot, stone, course, seed, alpha, light=None):
    """One ruined tower as it stands in the crest `tops`, down to `foot` (a row for
    each column): round, so its blocks turn from the light into shadow at no ruled line."""
    half, wide = sp["half"], sp["base"][0] if sp["base"] else sp["half"]
    ground = int(round(sp["at"] - sp["ground"]))
    eave = int(round(ground - sp["wall"]))
    shoulder = int(round(ground - sp["base"][1])) if sp["base"] else BG_H
    block, joint = crag.walling(BG_W, BG_H, course, seed)
    shaft = [dx for dx in sorted(sp["roof"]) if abs(dx) <= half]
    for dx in sorted(sp["roof"]):
        x = (sp["cx"] + dx) % BG_W
        top = sp["at"] - int(round(sp["roof"][dx]))
        if top > tops[x]:
            continue  # another tower stands in front here
        for y in range(max(0, top), min(int(foot[x]), BG_H)):
            reach = wide if y >= shoulder or abs(dx) > half else half
            u = (dx + reach) / (2 * reach)
            if sp["top"] == "needle" and y < eave and abs(dx) <= half:
                # The cone: slates in rows, lit on the west.
                u = 0.12 + 0.76 * (dx + 0.5 + max(1, (y - top) / 1.6)) / max(1, 2 * (y - top) / 1.6)
            v = u + 0.34 * (block[y, x] - 0.5)
            tone = 0 if v < 0.12 else 1 if v < 0.4 else 2 if v < 0.74 else 3
            if joint[y, x] and tone < 3 and block[y, x] > 0.35:
                tone += 1
            if y in (eave, eave + 1) and sp["top"] == "needle" or y in (shoulder - 1, shoulder - 2) and abs(dx) <= half:
                tone = 3  # the shade under an eave, and where the shaft meets its base
            elif y == top or y == shoulder:
                tone = min(tone, 1)
            px[y, x] = c(stone[tone], alpha)
    if light is None or len(shaft) < 3 * D:
        return
    # A slit or two high in the shaft, some of them lit.
    top = max(sp["at"] - int(round(sp["roof"][dx])) for dx in shaft)
    for n, wy in enumerate((max(top, eave) + 6 * D, max(top, eave) + 21 * D)):
        x = (sp["cx"] - D // 2) % BG_W
        if wy + 7 * D >= min(foot[x], shoulder) or (n and hash2(sp["cx"] // D, 7, 61) < 0.5):
            continue
        lit = hash2(sp["cx"] // D, n, 67) > 0.45
        for k in range(D):
            for y in range(wy, wy + 5 * D):
                px[y, (x + k) % BG_W] = c(light if lit else stone[3], alpha)


def spire_range(zone):
    """The Spires' ridge layer (design bible 12.98, 12.228): a far range with ruined
    towers and their bridges on it, a middle range of crags, and a near range with
    its own ruins, opaque from its crest down."""
    seed = sum(ord(ch) for ch in zone)
    light = RIDGE_LIGHT[zone]
    px = np.zeros((BG_H, BG_W, 4), np.uint8)
    things, ground = [], []
    far = _ridge_profile("spire", random.Random(seed + 1300), things, ground)
    hill = _crag_tops(ground, RIDGE_BASE, RANGE_CRAG[0], seed)
    tops = np.minimum(hill, [RIDGE_BASE - int(round(v)) for v in far])
    towers = [t for t in things if t["form"] != "span"]
    for k, sp in enumerate(towers):
        sp["at"] = RIDGE_BASE
        stone = SPIRE_STONE[int(hash2(sp["cx"] // D, k, 173) * len(SPIRE_STONE)) % len(SPIRE_STONE)]
        _tower(px, sp, tops, hill + 8 * D, stone, SPIRE_COURSE[0], seed + k, RIDGE_A, light)
    for span in (t for t in things if t["form"] == "span"):
        _span(px, span, far, seed)
    _rock_plane(px, hill, RANGE_FAR, 30 * D, seed + 20, RIDGE_A)
    _cloud_bank(px, hill + 26 * D, 16 * D, seed + 30, RANGE_CLOUD)
    # The middle range: crags alone, lower and darker.
    mid = _crag_tops(_ridge_roll(random.Random(seed + 1900)), RIDGE_BASE + RANGE_MID_DROP, RANGE_CRAG[1], seed + 40)
    _rock_plane(px, np.maximum(mid, hill + 6 * D), RANGE_MID, 38 * D, seed + 50, RIDGE_A)
    # The near range and its ruins.
    near_things, near_ground = [], []
    base = RIDGE_BASE + RIDGE_NEAR_DROP
    _ridge_profile("spire", random.Random(seed + 2600), near_things, near_ground)
    scale = RIDGE_NEAR_SCALE
    bank = _crag_tops([v * scale for v in near_ground], base, RANGE_CRAG[2], seed + 60)
    clear = hill + 14 * D  # nothing of the near range stands higher than this
    bank = np.maximum(bank, clear)
    _cloud_bank(px, bank - 8 * D, 18 * D, seed + 70, RANGE_CLOUD)
    for k, sp in enumerate(t for t in near_things if t["form"] != "span"):
        small = dict(sp, at=base, half=int(sp["half"] * 1.2), wall=sp["wall"] * scale, ground=sp["ground"] * scale,
                     base=sp["base"] and (int(sp["base"][0] * 1.2), sp["base"][1] * scale))
        small["roof"] = {dx: sp["roof"][max(-w, min(w, int(dx / 1.2)))] * scale for w in (max(sp["roof"]),)
                         for dx in range(-int(w * 1.2), int(w * 1.2) + 1)}
        small["roof"] = {dx: min(v, base - clear[(sp["cx"] + dx) % BG_W]) for dx, v in small["roof"].items()}
        _tower(px, small, np.full(BG_W, BG_H), bank + 6 * D, SPIRE_NEAR, SPIRE_COURSE[1], seed + 80 + k, 255)
    _rock_plane(px, bank, RANGE_NEAR, 46 * D, seed + 90, 255, 0.1)
    return Image.fromarray(px, "RGBA")


def _span(px, span, far, seed):
    """A bridge of the far range: its deck lit along the top, its arch dark beneath and
    open sky under that."""
    block, joint = crag.walling(BG_W, BG_H, SPIRE_COURSE[0], seed + 7)
    rim, lit, body, dark = SPIRE_STONE[0]
    for x, v in span["under"].items():
        i = x % BG_W
        if abs(far[i] - span["deck"]) > 0.5:
            continue
        top, foot = RIDGE_BASE - int(round(span["deck"])), RIDGE_BASE - int(round(v))
        for y in range(top, foot):
            if y == top:
                name = lit
            elif y >= foot - D or joint[y, i]:
                name = dark
            else:
                name = body
            px[y, i] = c(name, RIDGE_A)


# The town's ridge is painted (design bible 12.232, pass 810): three rows of houses,
# each a solid with a lit face, a face in shade and a roof of its own (`town`), and
# smoke lying between the rows. Each row is darker than the one behind it.
# A house's walls are one of these; its roof, a lit pane and a dark one follow.
TOWN_FAR_WALLS = (("stone-3", "stone-2", "stone-1", "night-1", "stone-0"), ("umber-3", "umber-2", "umber-1", "stone-1", "umber-0"),
                  ("ash-3", "ash-2", "ash-1", "stone-1", "ash-0"), ("slate-3", "slate-2", "slate-1", "night-1", "slate-0"))
TOWN_FAR_ROOFS = (("bark-2", "bark-2", "bark-1", "umber-1", "bark-0"), ("slate-2", "slate-1", "slate-1", "stone-0", "slate-0"),
                  ("umber-3", "umber-2", "umber-1", "umber-0", "umber-0"))
TOWN_MID_WALLS = (("stone-2", "stone-1", "night-1", "stone-0", "night-0"), ("umber-2", "umber-1", "stone-1", "umber-0", "umber-0"),
                  ("ash-2", "ash-1", "stone-1", "ash-0", "ash-0"))
TOWN_MID_ROOFS = (("bark-2", "bark-1", "umber-0", "bark-0", "bark-0"), ("stone-2", "slate-1", "slate-0", "slate-0", "night-0"))
TOWN_NEAR_WALLS = (  # and for each of the two near rows
    (("stone-1", "stone-1", "stone-0", "night-0", "night-0"), ("umber-1", "umber-1", "umber-0", "night-0", "night-0")),
    (("ash-0", "stone-0", "night-0", "night-0", "night-0"), ("umber-0", "slate-0", "night-0", "night-0", "night-0")))
TOWN_NEAR_ROOFS = (
    (("umber-1", "bark-0", "umber-0", "night-0", "night-0"), ("stone-1", "stone-0", "slate-0", "night-0", "night-0")),
    (("umber-0", "umber-0", "bark-0", "night-0", "night-0"), ("ash-0", "slate-0", "stone-0", "night-0", "night-0")))
TOWN_NEAR_DROPS = (48 * D, 118 * D)   # the near rows' resting y, below the near crest's
TOWN_SMOKE = (("umber-1", "stone-1"), ("stone-1", "umber-0"))
TOWN_MID_DROP = 34 * D         # the middle row's resting y, below RIDGE_BASE
TOWN_ROLL = 0.8                # how much of the ridge's roll the streets climb


def _town_row(px, rng, streets, walls, roofs, alpha, scale, step, seed, lit_share, light, clear=None, shut=0.0):
    """A row of houses along `streets` (the row each column's houses stand their eaves
    from), the farther ones first. `step` is the gap between two, in shares of a
    house's width: under 1 they stand into each other. `clear` is a row for each
    column that no roof may rise past. Returns the houses, west to east."""
    row, x = [], 0
    while x < BG_W - 10 * D:
        b, pad, wide, form = town.house(rng, seed + len(row), scale, lit_share)
        row.append({"form": form, "b": b, "pad": pad, "x": x, "wide": wide,
                    "wall": walls[int(rng.integers(len(walls)))], "roof": roofs[int(rng.integers(len(roofs)))]})
        x += int(wide * rng.uniform(*step))
    pane = ((light,) * 5, (walls[0][4],) * 5)
    for h in sorted(row, key=lambda h: rng.random()):
        b, mid = h["b"], (h["x"] + h["wide"] // 2) % BG_W
        foot = int(streets[mid])
        if clear is not None:
            foot = max(foot, int(clear[np.arange(h["x"], h["x"] + b.w) % BG_W].max()) + b.h)
        h["foot"] = foot
        b.blit(px, h["x"] - h["pad"], foot, _colors((h["wall"], h["roof"]) + pane), alpha)
    return row


def town_range(zone):
    """The town's ridge layer: two rows of houses on a hill with smoke at their feet,
    and a dark near row, opaque from its roofs to the layer's foot."""
    seed = sum(ord(ch) for ch in zone)
    rng = np.random.default_rng(seed + 1300)
    light = RIDGE_LIGHT[zone]
    px = np.zeros((BG_H, BG_W, 4), np.uint8)
    hill = np.array(_ridge_roll(random.Random(seed + 1300))) * TOWN_ROLL
    # Each house stands on the hill, and its walls run down behind the row before it.
    _town_row(px, rng, RIDGE_BASE + 26 * D - hill, TOWN_FAR_WALLS, TOWN_FAR_ROOFS, RIDGE_A, 1.0, (0.66, 0.98), 1000, 0.34, light)
    crest = (px[..., 3] > 0).argmax(0)
    for x in range(BG_W):
        # No sky shows under a house: the smoke of the lower town lies there.
        low = BG_H - 1 - int((px[::-1, x, 3] > 0).argmax())
        px[low:, x] = c(TOWN_SMOKE[1][0], RIDGE_A)
    _smoke_lies(px, RIDGE_BASE + 40 * D - hill, 74 * D, seed + 30, TOWN_SMOKE[0])
    lanes = RIDGE_BASE + TOWN_MID_DROP + 34 * D - 0.6 * hill
    _town_row(px, rng, lanes, TOWN_MID_WALLS, TOWN_MID_ROOFS, RIDGE_A, 0.9, (0.8, 1.35), 1100, 0.3, light, crest + 10 * D)
    base = RIDGE_BASE + RIDGE_NEAR_DROP
    near = np.array(_ridge_roll(random.Random(seed + 2600))) * RIDGE_NEAR_SCALE
    _smoke_lies(px, base - near, 62 * D, seed + 70, TOWN_SMOKE[1])
    # The near rows: the lower town, each row sinking into the dark of its street.
    y = np.arange(BG_H)[:, None]
    for k, drop in enumerate(TOWN_NEAR_DROPS):
        street = base + drop - near * (1 - 0.6 * k)
        px[y >= street[None] - 30 * D] = c("night-0")
        _town_row(px, rng, street, TOWN_NEAR_WALLS[k], TOWN_NEAR_ROOFS[k], 255, 1.05 + 0.2 * k, (0.8, 1.05), 1200 + 100 * k,
                  0.12, light, crest + 26 * D)
        torn = crag.noise(BG_W, BG_H, 12 * D, 10 * D, seed + 80 + k)
        dark = (px[..., 3] == 255) & ((y - street[None]) / (46 * D) + 1.1 * torn > 0.55)
        px[crag.gather(dark.astype(int), 2, 1, 1) == 1] = c("night-0")
    return Image.fromarray(px, "RGBA")


# Vorrhallow's ridge is painted (design bible 12.252, pass 833): two rows of the drowned
# city's arcades standing in the flood, where rows of flat spikes stood. The pass 832 grade
# named "a backdrop of flat cones" behind the Thane. An arch is seen through, so the hall
# behind it shows, and each row is darker than the one behind.
ARCADE_FAR = ("stone-2", "stone-1", "sky-1", "night-1", "sky-0")     # lit edge, stone, stone in shade, joint, deep shade
ARCADE_NEAR = ("sky-1", "night-1", "sky-0", "night-0", "night-0")
# Each row: its water (canvas y), a bay's width, a pier's, its springing over the water, the
# wall over the arch, and the share of bays that have fallen. The far row's arches all stand,
# so the near row's crest is always well under it (12.83).
ARCADE_ROWS = ((int(BG_H * 0.80), 104 * D, 20 * D, 80 * D, 34 * D, 0.0), (int(BG_H * 0.90), 150 * D, 30 * D, 40 * D, 24 * D, 0.5))
ARCADE_RING = 5 * D            # the least of a broken wall that is left over an arch
ARCADE_CLEAR = 14 * D          # how far under the far crest the near one stays, at the least


def _arcade_row(px, rng, row, ramp, alpha, seed, under=None):
    """One row of round arches on broad piers, broken along its top, its feet in the
    water. No column of it stands over the row `under` gives. Returns the highest row of
    each column."""
    water, bay, pier, spring, over, fallen = row
    cols = [np.array(c(n)[:3], np.uint8) for n in ramp]
    block, joint = crag.walling(BG_W, BG_H, 7 * D, seed)
    n = round(BG_W / bay)
    edges = [round(i * BG_W / n + rng.uniform(-0.1, 0.1) * bay) for i in range(n)]
    down = [rng.random() < fallen for _ in range(n)]
    if fallen and not any(down):
        down[0] = True
    chip = (crag.noise(BG_W, 1, 30 * D, 8, seed + 3)[0] - 0.5) * 34 * D + (crag.noise(BG_W, 1, 7 * D, 8, seed + 4)[0] - 0.5) * 12 * D
    # It broke along its joints: whole blocks are gone, so the top steps.
    step = np.arange(BG_W) // (9 * D) * (9 * D)
    chip = np.round(chip[step] / (7 * D)) * 7 * D + (crag.noise(BG_W, 1, 3 * D, 8, seed + 5)[0] - 0.5) * 2 * D
    tops = np.full(BG_W, water)
    for i in range(n):
        x0, x1 = edges[i], edges[(i + 1) % n] + (BG_W if i == n - 1 else 0)
        half = (x1 - x0 - pier) / 2
        lean = rng.uniform(0.25, 0.75)       # how far along a fallen bay its arch broke off
        for x in range(x0, x1):
            at, xx = x - x0, x % BG_W
            crown = water - spring - half * 0.92 - over + chip[xx]
            if at < pier:
                top, soffit = crown, None
                if down[i] and down[i - 1]:  # a pier alone between two fallen bays
                    top = water - spring * 0.7 + chip[xx]
            else:
                u = (at - pier) / half - 1
                soffit = water - spring - half * 0.92 * math.sqrt(max(0.0, 1 - u * u))
                top = crown
                if down[i]:
                    f = (at - pier) / (2 * half)
                    left = f / lean if f < lean else 9
                    right = (1 - f) / (1 - lean) if f > lean else 9
                    stub = min(left, right)
                    if stub > 0.42:          # the broken gap; what fell lies at its foot
                        heap = (1 - abs(f - 0.5) * 2) * 20 * D + chip[xx] * 0.6
                        top, soffit = water - max(0.0, heap), None
                    else:
                        top = crown + (stub / 0.42) ** 2 * half * 0.9
            if soffit is not None and not down[i]:
                top = min(top, soffit - ARCADE_RING)
            top = int(round(top))
            if under is not None:
                top = max(top, int(under[xx]))
            low = int(soffit) if soffit is not None else BG_H
            if low - top < 3 * D and soffit is not None:
                continue
            tops[xx] = min(tops[xx], top)
            for y in range(max(top, 0), min(low, BG_H)):
                tone = 1
                if y < top + 2:
                    tone = 0
                elif soffit is not None and y >= low - 2 * D:
                    tone = 4                 # the arch's own dark underside
                elif at < pier and at < 2 * D:
                    tone = 0 if at < D else 1
                elif at < pier and at >= pier * 0.62:
                    tone = 2
                elif joint[y % BG_H, xx] and block[y % BG_H, xx] < 0.55:
                    tone = 3
                elif block[y % BG_H, xx] > 0.86:
                    tone = 2
                if at < pier and abs(y - (water - spring)) < 3 * D and tone != 4:
                    tone = 0 if y < water - spring - D else 3    # the band an arch springs from
                px[y, xx, :3] = cols[tone]
                px[y, xx, 3] = alpha
    return tops


def arcade_range(zone):
    """Vorrhallow's ridge layer: two rows of arcades in still water (see ARCADE_ROWS)."""
    seed = sum(ord(ch) for ch in zone)
    rng = random.Random(seed + 1300)
    px = np.zeros((BG_H, BG_W, 4), np.uint8)
    tops = None
    for k, (row, ramp) in enumerate(zip(ARCADE_ROWS, (ARCADE_FAR, ARCADE_NEAR))):
        tops = _arcade_row(px, rng, row, ramp, RIDGE_A if k == 0 else 255, seed + 50 * k, None if k == 0 else tops + ARCADE_CLEAR)
        water = row[0]
        # The flood the row stands in: opaque to the row before it, a broken line of light on
        # its face, and the piers' own dark lying down in it.
        body, glint = ("sky-0", "sky-1") if k == 0 else ("night-0", "sky-0")
        px[water:] = c(body)
        run = crag.noise(BG_W, BG_H, 26 * D, 2 * D, seed + 70 + k)
        y = np.arange(BG_H)[:, None]
        lit = (y >= water) & (run > 0.62 + (y - water) / (70 * D)) & ((y - water) % (3 * D) < D)
        px[lit] = c(glint)
        px[water:water + D] = c(glint)
        light = [x for x in range(20 * D, BG_W, 170 * D)]
        for x in light if k == 0 else []:
            # A stillglass splinter in the water, here and there: the row's distant lights.
            x = (x + rng.randrange(80 * D)) % BG_W
            tall = rng.randrange(8, 18) * D
            for h in range(tall):
                w = max(1, int((1 - h / tall) * 3 * D))
                for d in range(-w, w):
                    px[water - h, (x + d + h // 3) % BG_W] = c(RIDGE_LIGHT[zone] if d < 0 else "crystal-1", RIDGE_A)
    return Image.fromarray(px, "RGBA")


def _ridge_folds(img, kind, ground, far_tops, rim, seam, rng):
    """Hills, crystal and crags (12.111): two nearer folds of the same material stand
    lower in the far plane, each darker than the last, with a lit crest line and the
    sky's light fading below it, so the plane steps back in depth instead of being
    one flat band."""
    for row, drop in enumerate(RIDGE_FOLD_DROP):
        h = [v * RIDGE_FOLD_SCALE for v in _ridge_profile(kind, rng)]
        for x in range(BG_W):
            top = RIDGE_BASE - int(round(ground[x] + h[x])) + drop
            for y in range(max(top, far_tops[x] + 1, 0), BG_H):
                if not img.getpixel((x, y))[3]:
                    continue
                _over(img, x, y, seam, RIDGE_FOLD_FILL_A[row])
                if y < top + RIDGE_FOLD_SKY:
                    _over(img, x, y, rim, RIDGE_FOLD_SKY_A * (top + RIDGE_FOLD_SKY - y) // RIDGE_FOLD_SKY)
            if far_tops[x] < top < BG_H and img.getpixel((x, top))[3]:
                _over(img, x, top, rim, 150)


def _ridge_detail(img, zone, far_h, near_tops, rng, houses=None, ground=None):
    """The zone's distant detail in the far plane, between its crest and the mist."""
    kind = RIDGE_KIND[zone]
    body, rim = RIDGE_COLOR[zone]
    seam = _ridge_shade(body)
    light = RIDGE_LIGHT.get(zone)
    far_tops = [RIDGE_BASE - int(round(v)) for v in far_h]
    if kind in RIDGE_FORMED:
        _ridge_folds(img, kind, ground, far_tops, rim, seam, rng)
    if kind == "crag":
        # Strata: short broken ledges slanting through the rock, each a dark
        # bedding line under a lit lip.
        for k in range(5):
            y0 = RIDGE_BASE - 24 * D + k * 18 * D + rng.randint(-5, 5) * D
            slope = rng.choice((-0.3, -0.2, 0.2, 0.3))
            for x in range(BG_W):
                y = int(y0 + slope * (((x + k * 97 * D) % (90 * D)) - 45 * D))
                if far_tops[x] + 6 * D < y < near_tops[x] - 12 * D and hash2(x // (14 * D), k, 41) > 0.5:
                    _over(img, x, y - D, rim, 56)
                    for th in range(D):
                        _over(img, x, y + th, seam, 170)
    elif kind == "shard":
        # Facets: a dark cleft down the middle of each spire of crystal.
        for x in range(1, BG_W - 1):
            if far_h[x] > far_h[x - 1] and far_h[x] >= far_h[x + 1] and far_h[x] > 18 * D:
                for y in range(far_tops[x] + 3 * D, min(near_tops[x] - 8 * D, far_tops[x] + int(far_h[x] * 0.8))):
                    _over(img, x, y, seam, 220)
                    _over(img, x + 1, y, seam, 140)
    if not light:
        return
    # Distant lights: small and few, a dark shade that the haze recedes further.
    count = 14
    placed = 0
    for _ in range(count * 20):
        if placed >= count:
            break
        x = rng.randrange(BG_W)
        y = rng.randrange(RIDGE_BASE - 100 * D, RIDGE_BASE + RIDGE_NEAR_DROP)
        if not (far_tops[x] + 6 * D < y < near_tops[x] - 12 * D):
            continue
        w, hh = (D, 2 * D) if kind == "shard" else (D, D)
        for yy in range(y, y + hh):
            for xx in range(x, x + w):
                _over(img, xx, yy, light, 230)
        placed += 1


# The crystal halls' near plane (design bible 12.124, pass 648). The pass 645 grade read
# the Evercrown's backdrop as a dead void of flat purple: under its shard crest the near
# plane was one fill to the layer's foot, and its lights did not show, since its body is
# the darkest step of the ramp and the plane's rim was that same step. The near plane is
# now lit in the next step up, and two rows of great crystal masses grow up through it
# from below, each a leader and lesser shards, lit on the west facet, dark on the east,
# with a lit west edge and a few glints, the nearer row darker.
NEAR_MASS_ROWS = (  # per row: the foot (canvas px below the near crest's base), height range, alpha of body, lit facet, edge, dark facet
    {"foot": 150 * D, "tall": (105 * D, 150 * D), "half": (16, 26), "step": (30, 52), "body": 34, "lit": 72, "edge": 120, "dark": 70},
    {"foot": 172 * D, "tall": (60 * D, 92 * D), "half": (18, 30), "step": (40, 70), "body": 16, "lit": 44, "edge": 84, "dark": 110},
)
NEAR_MASS_CLEAR = 8 * D   # a mass's tip stays this far under the near crest
NEAR_GLINT_SHARE = 0.5    # the share of masses with a glint on their lit facet


def _near_shard(img, fx, fy, half, length, ang, row, rim, seam, glint, tops, rng):
    """One great shard of the near plane, rooted at fx, fy (canvas px) and pointing
    along `ang` (radians from straight up, east positive): its west facet lit, its
    east facet dark, its west edge lit, laid in D-pixel blocks over the plane only."""
    ux, uy = math.sin(ang), -math.cos(ang)       # along the shard, foot to tip
    px, py = -uy, ux                              # across it, west to east (for a shard pointing up)
    tx, ty = fx + ux * length, fy + uy * length
    cut = []
    xs = [fx - px * half, fx + px * half, tx]
    ys = [fy - py * half, fy + py * half, ty]
    x0, x1 = int(min(xs)) // D * D, int(max(xs)) + D
    y0, y1 = max(0, int(min(ys)) // D * D), min(BG_H, int(max(ys)) + D)
    for by in range(y0, y1, D):
        for bx in range(x0, x1, D):
            cx, cy = bx + D / 2 - fx, by + D / 2 - fy
            along = cx * ux + cy * uy
            if not 0 <= along <= length:
                continue
            across = cx * px + cy * py
            w = half * (1 - along / length)
            if abs(across) > w:
                continue
            if by < tops[bx % BG_W] + NEAR_MASS_CLEAR:
                continue
            cut.append((bx, by, across, w))
    for bx, by, across, w in cut:
        name, alpha = (rim, row["lit"]) if across < 0 else (seam, row["dark"])
        if across < 0 and across < -w + D:
            alpha = row["edge"]                   # the lit west edge
        for yy in range(by, by + D):
            for xx in range(bx, bx + D):
                if img.getpixel((xx % BG_W, yy))[3]:
                    _over(img, xx, yy, rim, row["body"])
                    _over(img, xx, yy, name, alpha)
    if glint and cut and rng.random() < NEAR_GLINT_SHARE:
        lit = [k for k in cut if k[2] < -k[3] * 0.3]
        if lit:
            bx, by, _, _ = lit[rng.randrange(len(lit))]
            for yy in range(by, by + 2 * D):
                for xx in range(bx, bx + D):
                    _over(img, xx, yy, glint, 200)
    return len(cut)


def _near_crystal(img, near_tops, near_base, rim, seam, glint, rng):
    """Two rows of great crystal masses through the crystal halls' near plane (12.124).
    Returns each mass: its foot, lean, reach and how many blocks it laid."""
    masses = []
    for row in NEAR_MASS_ROWS:
        x = rng.randint(0, 20) * D
        while x < BG_W:
            fy = near_base + row["foot"] + rng.randint(-6, 6) * D
            lean = rng.uniform(-0.18, 0.18)
            # Its tip stays under the near crest rather than being cut off by it.
            room = (fy - near_tops[x % BG_W] - 2 * NEAR_MASS_CLEAR) / math.cos(lean)
            reach = min(rng.randint(*row["tall"]), int(room))
            half = rng.randint(*row["half"]) * D
            mass = {"x": x, "foot": fy, "lean": lean, "reach": reach, "blocks": 0}
            # The lesser shards first, fanned beside the leader, so it lies over them.
            for _ in range(rng.randint(1, 3)):
                f = lean + rng.choice((-1, 1)) * rng.uniform(0.2, 0.45)
                at = x + rng.randint(-half // D, half // D) * D
                mass["blocks"] += _near_shard(img, at, fy, half * rng.uniform(0.5, 0.75), reach * rng.uniform(0.45, 0.75),
                                              f, row, rim, seam, None, near_tops, rng)
            mass["blocks"] += _near_shard(img, x, fy, half, reach, lean, row, rim, seam, glint, near_tops, rng)
            masses.append(mass)
            x += rng.randint(*row["step"]) * D
    return masses


# The High Boughs' ridge (design bible 12.262, pass 839). It was rows of firs, a sawtooth
# of small points in a tree whose boughs carry a town. It is the crowns of far great trees
# now, a PixelLab picture in three planes, painted over the blockout in scene_paint.py.
CROWNS = ROOT / "art" / "pixellab" / "scenery" / "great_crowns" / "base.png"
CROWN_TOP = 144 * D            # the canvas row the picture starts at
CROWN_VALUE = 0.7              # the picture's value: a ridge stays under the play plane's
CROWN_LIGHTEST = 150           # and no channel of it reaches this
CROWN_NEAR = (225, 46)         # the near plane starts under this picture row, where the value first falls to this
CROWN_RAMPS = ("moss", "leaf", "slate")


def seam_cut(art, wide):
    """`art` cut to `wide` columns so that its two ends meet: what is over is laid across its
    west end, along the line where the two differ least, so no straight cut shows."""
    over = art.shape[1] - wide
    head, tail = art[:, :over].astype(int), art[:, wide:].astype(int)
    cost = np.abs(head - tail).sum(-1).astype(float)
    for y in range(1, len(cost)):
        up = np.pad(cost[y - 1], 1, constant_values=np.inf)
        cost[y] += np.minimum(np.minimum(up[:-2], up[1:-1]), up[2:])
    out = art[:, :wide].copy()
    x = int(cost[-1].argmin())
    for y in range(len(cost) - 1, -1, -1):
        if y < len(cost) - 1:
            low = max(0, x - 1)
            x = low + int(cost[y, low:x + 2].argmin())
        out[y, :x] = art[y, wide:wide + x]
    return out


def crown_range():
    """The High Boughs' ridge layer: three planes of great crowns with mist between them."""
    from great_bud import onto, ramps
    art = seam_cut(np.array(Image.open(CROWNS).convert("RGBA")), BG_W // D)
    r, g, b = (art[..., i].astype(int) for i in range(3))
    solid = np.minimum(r, b) - g <= 26
    solid = np.maximum.accumulate(solid, 0)  # only the sky over the crest is open
    tones = np.unique(art[solid][:, :3], axis=0, return_inverse=True)
    shades = ramps(CROWN_RAMPS)
    held = onto(tones[0].astype(float) * CROWN_VALUE, shades[shades.max(1) < CROWN_LIGHTEST])
    out = np.zeros_like(art)
    out[solid, :3] = held[tones[1].reshape(-1)]
    out[solid, 3] = RIDGE_A
    # The near plane is opaque, from its own crest down.
    dark = art[..., :3].mean(-1) < CROWN_NEAR[1]
    dark[:CROWN_NEAR[0]] = False
    out[np.maximum.accumulate(dark, 0), 3] = 255
    big = out.repeat(D, 0).repeat(D, 1)
    px = np.zeros((BG_H, BG_W, 4), np.uint8)
    rows = min(len(big), BG_H - CROWN_TOP)
    px[CROWN_TOP:CROWN_TOP + rows] = big[:rows]
    return Image.fromarray(px)


# The Hollin Tower's ridge (design bible 12.264, pass 841). It was a range of crags, inside a
# tower. It is the dwarves' dead ironworks now, a PixelLab picture in three planes, painted
# over the blockout in scene_paint.py: furnaces, smokestacks and hoists, a few still aglow.
WORKS = ROOT / "art" / "pixellab" / "scenery" / "dwarf_works" / "base.png"
WORKS_TOP = 112 * D            # the canvas row the picture starts at
WORKS_VALUE = 0.62             # the picture's value: a ridge stays under the play plane's
WORKS_LIGHTEST = 140           # and no channel of its walls reaches this
WORKS_NEAR = (236, 34)         # the near plane starts under this picture row, where a patch's value first falls to this
WORKS_FAR = (105, 134, 1.8)    # over the first value is the far plane: its tones spread from the second by this
WORKS_PALEST = 126             # but the haze behind it, which is paler still, falls back to this
WORKS_RAMPS = ("stone", "night")
WORKS_WINDOWS = ((315, 169, 8), (615, 139, 8))  # the round windows still lit from within: middle and radius, in the picture
WORKS_EMBER = (120, 50)        # a color is a furnace slot when its red is over the first, and stands this far over its blue


def works_range():
    """The Hollin Tower's ridge layer: three planes of furnaces and stacks with dust between them."""
    from great_bud import onto, ramps
    art = seam_cut(np.array(Image.open(WORKS).convert("RGBA")), BG_W // D)
    r, g, b = (art[..., i].astype(int) for i in range(3))
    solid = np.maximum.accumulate(np.minimum(r, b) - g <= 60, 0)  # only the dark over the roofs is open
    slots = (r > WORKS_EMBER[0]) & (r - b > WORKS_EMBER[1])
    tones = np.unique(art[solid][:, :3], axis=0, return_inverse=True)
    shades = ramps(WORKS_RAMPS)
    paint = tones[0].astype(float)
    over, middle, spread = WORKS_FAR
    far = paint.mean(-1) > over
    haze = paint.mean(-1) > 143
    paint[far] = middle + (paint[far] - middle) * spread
    paint[haze] = WORKS_PALEST
    held = onto(paint * WORKS_VALUE, shades[shades.max(1) < WORKS_LIGHTEST])
    out = np.zeros_like(art)
    out[solid, :3] = held[tones[1].reshape(-1)]
    row, col = np.indices(slots.shape)
    for x, y, wide in WORKS_WINDOWS:
        slots |= ((row - y) ** 2 + (col - x) ** 2 <= wide ** 2) & ((col - x) % 5 != 0)  # behind bars
    out[solid & slots, :3] = c(RIDGE_LIGHT["tower"])[:3]
    out[solid, 3] = RIDGE_A
    # The near plane is opaque, from its own roofs down.
    value = art[..., :3].mean(-1)
    patch = sum(np.roll(np.roll(value, dy, 0), dx, 1) for dy in range(-4, 5) for dx in range(-4, 5)) / 81
    dark = patch < WORKS_NEAR[1]
    dark[:WORKS_NEAR[0]] = False
    dark[300:] = True
    out[np.maximum.accumulate(dark, 0), 3] = 255
    big = out.repeat(D, 0).repeat(D, 1)
    px = np.zeros((BG_H, BG_W, 4), np.uint8)
    rows = min(len(big), BG_H - WORKS_TOP)
    px[WORKS_TOP:WORKS_TOP + rows] = big[:rows]
    return Image.fromarray(px)


def ridge(zone):
    """The distant ridgeline silhouette for `zone` (design bible 12.12): the
    zone's far crest filled from the horizon down, over a transparent sky, so
    Backdrop can recede it into the haze between the far and mid layers. Its
    body (12.83) is two planes, the near one under a band of valley mist, with
    lit west faces and the zone's distant detail. The Spires', the town's and the
    Heartwood's are painted (12.228, 12.232, 12.233)."""
    if RIDGE_KIND[zone] == "spire":
        return spire_range(zone)
    if RIDGE_KIND[zone] == "roof":
        return town_range(zone)
    if RIDGE_KIND[zone] == "arcade":
        return arcade_range(zone)
    if RIDGE_KIND[zone] == "root":
        return root_range(zone)
    if RIDGE_KIND[zone] == "crown":
        return crown_range()
    if RIDGE_KIND[zone] == "works":
        return works_range()
    if RIDGE_KIND[zone] == "hall":
        return hall_range()
    img = Image.new("RGBA", (BG_W, BG_H), CLEAR)
    body, rim = RIDGE_COLOR[zone]
    rng = random.Random(sum(ord(ch) for ch in zone) + 1300)
    houses, ground = [], []
    h = _ridge_profile(RIDGE_KIND[zone], rng, houses, ground)
    formed = RIDGE_KIND[zone] in RIDGE_FORMED
    _ridge_plane(img, h, RIDGE_BASE, body, rim, RIDGE_A, True, RIDGE_SKY_A[0] if formed else 0)
    # The nearer crest, of the same material and lower, and its own seed.
    near_rng = random.Random(sum(ord(ch) for ch in zone) + 2600)
    near = [v * RIDGE_NEAR_SCALE for v in _ridge_profile(RIDGE_KIND[zone], near_rng)]
    near_base = RIDGE_BASE + RIDGE_NEAR_DROP
    near_tops = [near_base - int(round(v)) for v in near]
    _ridge_detail(img, zone, h, near_tops, near_rng, houses, ground)
    # Valley mist over the far plane's foot, thinning upward from the near crest.
    for x in range(BG_W):
        y = near_tops[x]
        for band, alpha in zip(RIDGE_MIST, RIDGE_MIST_A):
            for yy in range(max(0, y - band), y):
                under = img.getpixel((x, yy))
                if under[3]:
                    img.putpixel((x, yy), blend(under, c(rim), alpha))
            y -= band
    # A body at the bottom of its ramp has no darker step, so the near plane's light is
    # the far plane's rim (12.124): until pass 648 the crystal halls' near plane was lit
    # in its own fill and showed nothing.
    near_body = _ridge_shade(body)
    near_rim = rim if near_body == body else body
    _ridge_plane(img, near, near_base, near_body, near_rim, 255, True, RIDGE_SKY_A[1] if formed else 0)
    if RIDGE_KIND[zone] == "shard":
        _near_crystal(img, near_tops, near_base, near_rim, "night-0", RIDGE_LIGHT.get(zone), near_rng)
    return img


# Posterized backdrops (design bible 12.203, pass 780). The painters above blend: a
# mote's glow, a ridge's light, a bank of fog. A blend of two master colours is not a
# master colour, so a far or ridge layer shipped 60 to 430 colours off the palette and
# read as an airbrush. `posterize` puts every blend back on the master palette:
#  - Only on the ramps the layer is painted in (POST_RAMPS; a ridge's own colour).
#    The nearest of all 104 swings a zone's hue: fog to olive, a stone ridge to violet.
#  - `accents` are the ramps of its lights, from their second step up, so a dark
#    blend can never turn into the near-black of one.
#  - A flat field takes its nearest solid step, however far that is. Dithered, it is a
#    screen door over the whole of a hill or a wall.
#  - Where the light turns, a checker of whole world pixels on the seam between two steps
#    of one ramp, and the solid steps either side of it. (A quarter and three quarters
#    were tried: a lattice of lone dots on every slope.)
#    A patch of dither thinner than POST_PATCH takes its nearest solid step instead,
#    or a wall's lit edge turns into a dashed line.
# A colour already on the palette, and every pixel's alpha, stays as it is.
POST_PATCH = 4       # world px: the least a dithered patch spans, each way
POST_FLAT = 4        # world px: a field of one colour this wide and tall is flat
POST_SEAM = 0.05     # a blend this much past a quarter of the way to the next step checkers
POST_RAMPS = {       # zone: (the far layer's ramps, its lights')
    "hearthroot": (("night", "stone", "bark"), ("gold", "ember")),
    "heartwood": (("night", "stone", "bark"), ("gold", "sky", "leaf")),
    "tower": (("night", "stone", "bark", "ember", "crystal"), ("gold",)),
    "haar": (("slate",), ("leaf", "gold", "sky")),
    "spires": (("night", "crystal"), ("gold", "sky")),
    "vorrhallow": (("night", "sky", "stone"), ("crystal",)),
    "evercrown": (("night", "crystal"), ("sky",)),
    "sunken": (("night", "sky", "stone"), ("gold", "leaf")),
    "trials": (("night", "stone", "crystal"), ("gold", "sky")),
}


def _oklab(rgb):
    """sRGB 0-255 to Oklab, where an even step looks even."""
    r, g, b = ((v / 255 / 12.92 if v <= 10.31475 else ((v / 255 + 0.055) / 1.055) ** 2.4) for v in rgb)
    lo = (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b) ** (1 / 3)
    me = (0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b) ** (1 / 3)
    sh = (0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b) ** (1 / 3)
    return (0.2104542553 * lo + 0.7936177850 * me - 0.0040720468 * sh,
            1.9779984951 * lo - 2.4285922050 * me + 0.4505937099 * sh,
            0.0259040371 * lo + 0.7827717662 * me - 0.8086757660 * sh)


def _gap(a, b):
    return sum((a[i] - b[i]) ** 2 for i in range(3))


def _wide(mask, n):
    """`mask` (numpy bools) less every part narrower or lower than `n` cells: a
    morphological opening with an n by n square, wrapping sideways as the layers do."""
    def slide(m, op, sign):
        out = m.copy()
        for dy in range(n):
            for dx in range(n):
                out = op(out, np.roll(m, (sign * dy, sign * dx), (0, 1)))
        return out
    return slide(slide(mask, np.logical_and, -1), np.logical_or, 1)


def posterize(img, ramps, accents=()):
    """`img` with every blended colour put back on the master palette (see above)."""
    lab = {n: _oklab(PAL[n][:3]) for n in PAL}
    solid = {PAL[n][:3]: n for n in PAL}
    picks = []                       # (one step, the next, their Oklab, what a checker costs)
    for n in PAL:
        ramp, i = n.rsplit("-", 1)
        if ramp not in ramps and not (ramp in accents and int(i) >= 1):
            continue
        picks.append((n, n, lab[n], 0.0))
        up = f"{ramp}-{int(i) + 1}"
        if up in PAL:
            half = tuple((lab[n][k] + lab[up][k]) / 2 for k in range(3))
            picks.append((n, up, half, POST_SEAM * _gap(lab[n], lab[up])))
    a = np.array(img)
    key = (a[..., 0].astype(int) << 16) | (a[..., 1].astype(int) << 8) | a[..., 2]
    found, inv = np.unique(key, return_inverse=True)
    inv = inv.reshape(key.shape)
    lo, hi, near = [], [], []
    for k in found:
        rgb = (int(k) >> 16, (int(k) >> 8) & 255, int(k) & 255)
        if rgb in solid:
            low = high = close = solid[rgb]
        else:
            at = _oklab(rgb)
            low, high = min(picks, key=lambda p: _gap(p[2], at) + p[3])[:2]
            close = min((low, high), key=lambda n: _gap(lab[n], at))
        lo.append(PAL[low][:3])
        hi.append(PAL[high][:3])
        near.append(PAL[close][:3])
    lo, hi, near = np.array(lo)[inv], np.array(hi)[inv], np.array(near)[inv]
    y, x = np.indices(key.shape)
    same = (key == np.roll(key, -1, 0)) & (key == np.roll(key, -1, 1))
    flat = _wide(same, POST_FLAT * D)
    dithered = _wide((lo != hi).any(-1) & ~flat & (a[..., 3] > 0), POST_PATCH * D)
    up = (x // D + y // D) % 2 == 1
    rgb = np.where(dithered[..., None], np.where(up[..., None], hi, lo), near)
    out = a.copy()
    out[..., :3] = np.where(a[..., 3:] > 0, rgb, a[..., :3])
    return Image.fromarray(out, "RGBA")


def far_layer(zone):
    """The far layer as it ships: painted, then on the master palette."""
    img = BACKGROUNDS[zone][0]()
    return posterize(img, *POST_RAMPS[zone]) if zone in POST_RAMPS else img


def mid_layer(zone):
    """The mid layer as it ships. The Haar's near fog lies over its limbs: the one mid that blends."""
    img = BACKGROUNDS[zone][1]()
    return posterize(img, ("slate",)) if zone == "haar" else img


def ridge_layer(zone):
    """The ridge as it ships, on its own ramp and its lights'."""
    light = RIDGE_LIGHT.get(zone)
    ramps = {n.rsplit("-", 1)[0] for n in RIDGE_COLOR[zone]}
    img = ridge(zone)
    if RIDGE_KIND[zone] in ("spire", "roof", "root", "crown", "works", "hall"):
        return img  # painted on the palette, step by step
    return posterize(img, ramps, (light.rsplit("-", 1)[0],) if light else ())


BACKGROUNDS = {
    "heartwood": (heartwood_far, heartwood_mid),
    "hearthroot": (hearthroot_far, hearthroot_mid),
    "tower": (tower_far, tower_mid),
    "haar": (haar_far, haar_mid),
    "boughs": (boughs_far, boughs_mid),
    "spires": (spires_far, spires_mid),
    "vorrhallow": (vorrhallow_far, vorrhallow_mid),
    "evercrown": (evercrown_far, evercrown_mid),
    "sunken": (sunken_far, sunken_mid),
    "trials": (trials_far, trials_mid),
    "gym": (gym_far, None),
}


def main():
    for zone in ZONES:
        build_tileset(zone)
    BG.mkdir(parents=True, exist_ok=True)
    for zone, (_, mid) in BACKGROUNDS.items():
        save_png(far_layer(zone), BG / f"{zone}_far.png")
        if mid:
            save_png(mid_layer(zone), BG / f"{zone}_mid.png")
    for zone in RIDGE_KIND:
        save_png(ridge_layer(zone), BG / f"{zone}_ridge.png")
    for zone in FORE_KIND:
        save_png(foreground(zone), BG / f"{zone}_fore.png")
    for zone in HANG_KIND:
        save_png(hanging(zone), BG / f"{zone}_hang.png")


if __name__ == "__main__":
    main()
