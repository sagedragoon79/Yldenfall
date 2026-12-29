#!/usr/bin/env python3
"""Draws the townspeople (design bible 12.212): one sheet per person in
data/npcs.json, "npc_<id>", at the hero's 2x pixel density.

A person stands turned three-quarters toward the camera, both feet on one ground
line, and is built from their "look":
  robe, trim, skin, hair  colors, each matched to a ramp of the master palette
  hat     none, crown, hood, cap or helm      beard, ears, build ("dwarf")
  garb    gown, robe, tunic or coat           over  a list: apron, shawl, cloak, plate, satchel
  style   hair: short, long, bun, braid or bald
  pose    rest, hip, clasp or hold            hold  what is in the leading hand (PROPS)
  tall    world pixels added to their height
Someone painted in PixelLab (people_paint.py, bible 12.251) is left alone here.

The figure is measured in body units, with a man 46 or 47 tall, and BODY makes him as
tall as the hero (bible 12.212). Give a `look` its lengths in body units.

Every part is shaded as a rounded form lit from the top left, in the steps of its
own ramp, and cloth hangs in folds from where it is gathered.

Usage: python3 tools/art/townsfolk.py [--sheet OUT.png] [--only=ID,ID]
"""
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from people_paint import painted  # noqa: E402
from pixelrig import OUTLINE, PAL, ROOT, SPRITES, Canvas, ik, neighbors4, shifted, write_sheet  # noqa: E402

## World pixels to a body unit: the hero grew from 46 to 59 and the people with him.
BODY = 1.25
CELL = (56, 60)
ORIGIN = (26, 58)
## Sheet pixels to a world pixel, the hero's density.
SCALE = 2
LIGHT = (-0.52, -0.58, 0.63)
RAMPS = list(dict.fromkeys(k.split("-")[0] for k in PAL))
GARBS = ("gown", "robe", "tunic", "coat")
OVERS = ("apron", "shawl", "cloak", "plate", "satchel")
POSES = ("rest", "hip", "clasp", "hold")
STYLES = ("short", "long", "bun", "braid", "bald")


# --- Color --------------------------------------------------------------------

def _lab(rgb):
    """OKLab, so a pale robe finds a pale ramp and not a pink one."""
    r, g, b = ((c / 255) ** 2.2 for c in rgb)
    l = (0.4122 * r + 0.5363 * g + 0.0515 * b) ** (1 / 3)
    m = (0.2119 * r + 0.6807 * g + 0.1074 * b) ** (1 / 3)
    s = (0.0883 * r + 0.2817 * g + 0.6300 * b) ** (1 / 3)
    return (0.2105 * l + 0.7936 * m - 0.0041 * s, 1.9780 * l - 2.4286 * m + 0.4506 * s,
            0.0259 * l + 0.7828 * m - 0.8087 * s)


def tone(hex_color, ramps=None, lo=2, hi=6):
    """(ramp, step) for a cloth: hue and chroma weigh more than lightness, and the
    ends of a ramp are left for its lights and its shadows."""
    h = hex_color.lstrip("#")
    want = _lab(tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)))

    def far(key):
        got = _lab(PAL[key])
        return (want[0] - got[0]) ** 2 + 6 * ((want[1] - got[1]) ** 2 + (want[2] - got[2]) ** 2)
    ramp, step = min((k for k in PAL if (ramps is None or k.split("-")[0] in ramps) and lo <= int(k[-1]) <= hi), key=far).split("-")
    return ramp, int(step)


def darker(t, by=1):
    return t[0], max(1, t[1] - by)


def lighter(t, by=1):
    return t[0], min(6, t[1] + by)


STEEL = ("slate", 4)
BRASS = ("gold", 3)
WOOD = ("bark", 2)
LEATHER = ("ochre", 2)
LINEN = ("ochre", 6)
PAPER = ("ochre", 6)


def sheet_cell():
    return tuple(int(c * BODY * SCALE) for c in CELL)


class Figure(Canvas):
    """A Canvas whose parts are lit as rounded forms."""

    def __init__(self):
        super().__init__(*CELL, ORIGIN, SCALE * BODY)

    def form(self, mask, t, round_=3.0, folds=None, gain=2.3, line=True, bias=0.0):
        """Paints `mask` in ramp `t[0]` around step `t[1]`. `round_` is how far in
        from its edge (world pixels) it curves; `folds` adds light and shade."""
        if not mask.any():
            return
        ramp, base = t
        if line:
            edge = neighbors4(mask) & ~mask & self.filled
            self.rgb[edge] = PAL[f"{ramp}-{max(0, base - 3)}"] if base > 3 else PAL[f"{ramp}-0"]
        steps = max(1, int(round(round_ * self.scale)))
        depth = np.zeros(mask.shape)
        m = mask.copy()
        for i in range(steps):
            depth[m] += 1
            m = m & shifted(m, 1, 0) & shifted(m, -1, 0) & (shifted(m, 0, 1) & shifted(m, 0, -1) if i % 2 == 0 else m)
        h = np.sqrt(np.clip(1 - (1 - depth / steps) ** 2, 0, 1)) * steps * 0.8
        for _ in range(2):
            h = (h * 2 + shifted_f(h, 1, 0) + shifted_f(h, -1, 0) + shifted_f(h, 0, 1) + shifted_f(h, 0, -1)) / 6
        gy, gx = np.gradient(h)
        n = np.sqrt(gx * gx + gy * gy + 1)
        light = (-gx * LIGHT[0] - gy * LIGHT[1] + LIGHT[2]) / n
        v = (light - 0.60) * gain + bias
        if folds is not None:
            v = v + folds
        step = np.clip(np.rint(base + v), max(0, base - 3), min(7, base + 2)).astype(int)
        table = np.array([PAL[f"{ramp}-{i}"][:3] for i in range(8)], np.uint8)
        self.rgb[mask] = table[step[mask]]
        self.filled |= mask

    def hang(self, waist, hem, cx, half, count, amp=1.0, phase=0.0):
        """Folds that fan out from `waist` down to `hem`: `half` is the cloth's
        half width at the hem. Deeper the farther they fall."""
        x = self.gx - self.origin[0] - cx
        y = self.gy - self.origin[1]
        fall = np.clip((y - waist) / (hem - waist), 0.0, 1.0)
        u = x / (half * (0.55 + 0.45 * fall))
        return np.cos(u * count * math.pi + phase + fall * 0.5) * amp * (0.25 + 0.75 * fall)

    def px(self, x, y, t, step=None):
        """One sheet pixel, at sheet-pixel offsets from the ground point."""
        X, Y = int(self.origin[0] * self.scale) + int(x), int(self.origin[1] * self.scale) + int(y)
        if 0 <= X < self.w and 0 <= Y < self.h:
            self.rgb[Y, X] = PAL[f"{t[0]}-{t[1] if step is None else step}"][:3]
            self.filled[Y, X] = True


def shifted_f(a, dx, dy):
    return np.roll(np.roll(a, dx, 1), dy, 0)


# --- Things in hand -------------------------------------------------------------

def _shaft(cv, x, top, foot=0.0, t=WOOD, r=0.7):
    cv.form(cv.capsule((x, foot - 0.8), (x + 0.3, top), r), t, 0.7, gain=3.0)


def p_staff(cv, h, t):
    _shaft(cv, h[0], h[1] - 17)
    cv.form(cv.capsule((h[0] + 0.3, h[1] - 17), (h[0] + 2.8, h[1] - 19.5), 0.8)
            | cv.capsule((h[0] + 2.8, h[1] - 19.5), (h[0] + 3.8, h[1] - 17.2), 0.7), WOOD, 0.8)
    cv.form(cv.ellipse((h[0] + 2.6, h[1] - 15.8), 1.5, 1.9), t, 1.4)


def p_cane(cv, h, t):
    _shaft(cv, h[0], h[1] - 0.5)
    cv.form(cv.capsule((h[0] - 1.4, h[1] - 0.9), (h[0] + 1.6, h[1] - 0.9), 0.8), WOOD, 0.8)


def p_spear(cv, h, t):
    _shaft(cv, h[0], h[1] - 18)
    cv.form(cv.polygon([(h[0] - 1.2, h[1] - 18), (h[0] + 0.3, h[1] - 23.5), (h[0] + 1.8, h[1] - 18), (h[0] + 0.3, h[1] - 16.5)]), STEEL, 1.0)
    cv.form(cv.capsule((h[0] - 0.4, h[1] - 16), (h[0] + 1.0, h[1] - 16), 0.7), t, 0.6)


def p_pole(cv, h, t):
    _shaft(cv, h[0], h[1] - 24, t=("ochre", 3))
    cv.form(cv.capsule((h[0], h[1] - 8), (h[0] + 0.1, h[1] - 6), 1.0), LEATHER, 0.6)


def p_hammer(cv, h, t):
    cv.form(cv.capsule((h[0] - 0.4, h[1] + 3), (h[0] + 0.6, h[1] - 7), 0.7), WOOD, 0.7)
    cv.form(cv.polygon([(h[0] - 2.6, h[1] - 10), (h[0] + 3.8, h[1] - 10), (h[0] + 3.8, h[1] - 6.4), (h[0] - 2.6, h[1] - 6.4)]), STEEL, 1.4)


def p_pick(cv, h, t):
    _shaft(cv, h[0], h[1] - 7)
    cv.form((cv.ellipse((h[0], h[1] - 4.5), 7, 5) & ~cv.ellipse((h[0], h[1] - 2.6), 7.4, 5)), STEEL, 1.0)


def p_lantern(cv, h, t):
    x, y = h[0] + 0.4, h[1] + 5
    cv.form(cv.capsule((x, h[1]), (x, y - 2), 0.4), STEEL, 0.4)
    cv.form(cv.polygon([(x - 2.2, y - 1.6), (x, y - 3.4), (x + 2.2, y - 1.6)]), darker(STEEL), 0.8)
    cv.form(cv.ellipse((x, y + 0.8), 1.8, 2.4), ("gold", 5), 1.6, bias=0.6)
    cv.form(cv.capsule((x - 1.8, y + 3.4), (x + 1.8, y + 3.4), 0.6), darker(STEEL), 0.5)


def p_lamp_pole(cv, h, t):
    _shaft(cv, h[0], h[1] - 23)
    cv.form(cv.capsule((h[0] + 0.3, h[1] - 23), (h[0] + 2.8, h[1] - 24), 0.5), STEEL, 0.5)
    cv.form(cv.ellipse((h[0] + 3.2, h[1] - 25.2), 1.1, 1.9), ("gold", 5), 1.0, bias=0.6)


def p_basket(cv, h, t):
    x, y = h[0] - 0.4, h[1] + 4.4
    ring = cv.ellipse((x, y - 1), 3.7, 4.2) & ~cv.ellipse((x, y - 1), 2.9, 3.4) & ~cv.below(y - 0.8)
    cv.form(ring, ("ochre", 3), 0.5)
    for i, f in enumerate((t, ("ember", 3), ("leaf", 3))):
        cv.form(cv.ellipse((x - 2.3 + i * 2.2, y - 0.9), 1.5, 1.4), f, 1.0)
    body = cv.polygon([(x - 4.2, y), (x + 4.2, y), (x + 3.2, y + 4.2), (x - 3.2, y + 4.2)])
    weave = np.where((np.floor(cv.gx) + np.floor(cv.gy)) % 2 == 0, 0.45, -0.35)
    cv.form(body, ("ochre", 3), 1.6, folds=weave)


def p_book(cv, h, t):
    """Open on the palm, its two leaves toward the reader."""
    x, y = h[0] + 0.6, h[1] - 1.4
    cv.form(cv.polygon([(x - 4.6, y - 3.4), (x, y - 1.6), (x + 4.6, y - 4.2), (x + 4.6, y + 0.4), (x, y + 2.6), (x - 4.6, y + 1.2)]), darker(t), 1.0)
    cv.form(cv.polygon([(x - 4.0, y - 4.2), (x - 0.2, y - 2.6), (x - 0.2, y + 1.4), (x - 4.0, y + 0.2)]), PAPER, 1.0)
    cv.form(cv.polygon([(x + 0.4, y - 2.6), (x + 4.0, y - 4.8), (x + 4.0, y - 0.6), (x + 0.4, y + 1.4)]), PAPER, 1.0)
    for i in range(2):
        cv.flat(cv.capsule((x - 3.0, y - 2.2 + i * 1.4), (x - 1.2, y - 1.5 + i * 1.4), 0.28), PAL["ochre-3"])
        cv.flat(cv.capsule((x + 1.4, y - 1.6 + i * 1.4), (x + 3.0, y - 2.5 + i * 1.4), 0.28), PAL["ochre-3"])


def p_scroll(cv, h, t):
    cv.form(cv.polygon([(h[0] - 2.4, h[1] - 6), (h[0] + 3.2, h[1] - 7), (h[0] + 3.4, h[1] + 1.4), (h[0] - 2.0, h[1] + 2)]), PAPER, 1.2)
    cv.form(cv.capsule((h[0] - 2.8, h[1] - 6.2), (h[0] + 3.6, h[1] - 7.3), 0.8), lighter(LEATHER, 2), 0.7)
    for i in range(3):
        y = h[1] - 4.4 + i * 1.7
        cv.flat(cv.capsule((h[0] - 1.0, y), (h[0] + (2.0 if i != 1 else 1.0), y - 0.35), 0.3), PAL["ochre-3"])


def p_mug(cv, h, t):
    cv.form(cv.ellipse((h[0] + 2.6, h[1] - 1.0), 1.6, 1.6) & ~cv.ellipse((h[0] + 2.6, h[1] - 1.0), 0.7, 0.7), WOOD, 0.5)
    cv.form(cv.polygon([(h[0] - 1.6, h[1] - 3.2), (h[0] + 2.0, h[1] - 3.2), (h[0] + 1.8, h[1] + 1.2), (h[0] - 1.4, h[1] + 1.2)]), ("bark", 3), 1.2)
    cv.form(cv.capsule((h[0] - 1.2, h[1] - 3.6), (h[0] + 1.6, h[1] - 3.6), 0.8), ("umber", 6), 0.7)


def p_pipes(cv, h, t):
    for i in range(5):
        x = h[0] - 2.0 + i * 1.25
        cv.form(cv.capsule((x, h[1] - 2.6), (x, h[1] + 2.8 - i * 0.9), 0.62), ("ochre", 4 if i % 2 else 5), 0.6)
    cv.form(cv.capsule((h[0] - 2.2, h[1] - 0.6), (h[0] + 3.2, h[1] - 0.6), 0.5), t, 0.4)


def p_reeds(cv, h, t):
    for i, dx in enumerate((-3.4, -1.8, -0.4, 1.0, 2.6)):
        cv.form(cv.capsule((h[0] - dx * 0.3, h[1] + 7), (h[0] + dx, h[1] - 13 + abs(dx)), 0.6), ("moss", 3 + i % 2), 0.6)
        cv.form(cv.capsule((h[0] + dx, h[1] - 13 + abs(dx)), (h[0] + dx * 1.1, h[1] - 10 + abs(dx)), 0.9), ("bark", 3), 0.8)
    cv.form(cv.capsule((h[0] - 1.3, h[1] + 1.6), (h[0] + 1.3, h[1] + 1.6), 0.8), ("ochre", 4), 0.6)


def p_keys(cv, h, t):
    ring = cv.ellipse((h[0] + 0.4, h[1] + 2.2), 2.4, 2.4) & ~cv.ellipse((h[0] + 0.4, h[1] + 2.2), 1.6, 1.6)
    cv.form(ring, BRASS, 0.5)
    for dx, n in ((-1.4, 4.0), (0.5, 5.2), (2.2, 4.0)):
        x = h[0] + dx
        cv.form(cv.capsule((x, h[1] + 4), (x, h[1] + 4 + n), 0.55) | cv.capsule((x, h[1] + 3.6 + n), (x + 1.2, h[1] + 3.6 + n), 0.5), lighter(BRASS), 0.5)


def p_bell(cv, h, t):
    cv.form(cv.capsule((h[0], h[1] - 1), (h[0], h[1] + 1.4), 0.7), WOOD, 0.6)
    cv.form(cv.ellipse((h[0], h[1] + 3.6), 2.0, 2.4) | cv.polygon([(h[0] - 1.8, h[1] + 3.4), (h[0] + 1.8, h[1] + 3.4), (h[0] + 2.9, h[1] + 6.6), (h[0] - 2.9, h[1] + 6.6)]), BRASS, 1.8)


def p_flask(cv, h, t):
    cv.form(cv.capsule((h[0], h[1] - 4.6), (h[0], h[1] - 2.6), 0.8), ("slate", 5), 0.7)
    cv.form(cv.ellipse((h[0], h[1] - 0.8), 2.2, 2.2), t, 1.8, bias=0.5)
    cv.form(cv.capsule((h[0] - 0.6, h[1] - 5.2), (h[0] + 0.6, h[1] - 5.2), 0.6), WOOD, 0.5)


def p_cloth(cv, h, t):
    """A length of dyed cloth, over the forearm."""
    m = cv.polygon([(h[0] - 4.8, h[1] - 1.6), (h[0] + 0.6, h[1] - 1.8), (h[0] + 1.0, h[1] + 8.6), (h[0] - 2.0, h[1] + 7.8), (h[0] - 5.0, h[1] + 9.2)])
    cv.form(m, t, 1.4, folds=cv.hang(h[1] - 2, h[1] + 9, h[0] - 2, 3.0, 2.2, 1.1))


def p_eel(cv, h, t):
    pts = [(0, -0.4), (0.8, 2.6), (-0.6, 5.4), (0.7, 8.2), (-0.2, 10.2)]
    m = None
    for a, b in zip(pts, pts[1:]):
        c = cv.capsule((h[0] + a[0], h[1] + a[1]), (h[0] + b[0], h[1] + b[1]), 1.1)
        m = c if m is None else m | c
    cv.form(m, ("slate", 3), 1.0, gain=3.2)


def p_leash(cv, h, t):
    m = cv.ellipse((h[0] + 0.6, h[1] + 3.6), 1.9, 3.6) & ~cv.ellipse((h[0] + 0.6, h[1] + 3.6), 1.1, 2.8)
    cv.form(m, ("bark", 3), 0.6)


def p_chisel(cv, h, t):
    cv.form(cv.capsule((h[0], h[1] - 1), (h[0], h[1] - 6), 0.7), STEEL, 0.6)
    cv.form(cv.capsule((h[0], h[1] - 1.6), (h[0], h[1] + 1.8), 0.9), ("bark", 3), 0.8)


def p_shovel(cv, h, t):
    _shaft(cv, h[0], h[1] - 8, foot=-4)
    cv.form(cv.capsule((h[0] - 1.4, h[1] - 8.4), (h[0] + 1.8, h[1] - 8.4), 0.8), WOOD, 0.7)
    cv.form(cv.polygon([(h[0] - 2.4, -6.5), (h[0] + 2.4, -6.5), (h[0] + 2.0, -2.2), (h[0], -0.8), (h[0] - 2.0, -2.2)]) & ~cv.below(-0.02), STEEL, 1.6)


PROPS = {n[2:]: f for n, f in list(globals().items()) if n.startswith("p_") and callable(f)}
## Things that stand on the ground, so their hand grips them higher and farther out.
STANDING = ("staff", "cane", "spear", "pole", "lamp_pole", "pick", "shovel")


# --- The figure -----------------------------------------------------------------

def person(look, breath=0.0, blink=False):
    dwarf = look.get("build") == "dwarf"
    robe, trim = tone(look.get("robe", "#6b6380")), tone(look.get("trim", "#c9b98f"), hi=5)
    skin = tone(look.get("skin", "#e8c9a0"), ["bark"], 4, 5)
    hair = tone(look.get("hair", "#3a2a1e"), hi=6)
    garb, over = look.get("garb", "robe"), look.get("over", [])
    pose, held = look.get("pose", "rest"), look.get("hold", "")
    hat, style = look.get("hat", "none"), look.get("style", "short")
    beard = look.get("beard", False) or dwarf
    tall = float(look.get("tall", 0))
    legs_t = darker(("umber", 2) if robe[0] != "umber" else ("slate", 2), 0)
    boot = ("bark", 2) if robe[0] != "bark" else ("umber", 2)
    # Heights are negative: up. Everything above the hip rises with the breath.
    if dwarf:
        hip, waist, sh = -11.0 - tall * 0.4, -14.5 - tall * 0.5, -23.2 - tall
        w_sh, w_wa, w_hip, limb = 6.6, 5.6, 6.0, 2.5
        rx, ry, foot_n, foot_f = 4.0, 4.0, -3.6, 3.4
        hem = {"gown": -1.2, "robe": -1.2, "coat": -5.0, "tunic": -7.6}[garb]
        flare = {"gown": 7.6, "robe": 7.2, "coat": 7.4, "tunic": 6.9}[garb]
    else:
        hip, waist, sh = -21.0 - tall * 0.5, -25.6 - tall * 0.6, -34.0 - tall
        w_sh, w_wa, w_hip, limb = 4.7, 3.5, 4.2, 1.7
        rx, ry, foot_n, foot_f = 3.2, 3.9, -2.5, 2.5
        hem = {"gown": -1.4, "robe": -1.2, "coat": -10.0, "tunic": -15.0}[garb]
        flare = {"gown": 7.0, "robe": 5.9, "coat": 5.9, "tunic": 5.2}[garb]
    lift = -0.5 * breath
    sh += lift
    waist += lift * 0.5
    head = (0.6, sh - ry - (0.6 if dwarf else 1.4))
    near, far = (-w_sh + 0.6, sh + 1.6), (w_sh - 0.4, sh + 1.6)
    reach_ = (waist - sh) * 0.95
    arm_r = limb * (0.82 if dwarf and pose == "clasp" and not held else 1.0)

    def render(_):
        cv = Figure()
        stands = held in STANDING
        # Where the hands are.
        if stands:
            grip = (w_sh + (3.8 if dwarf else 4.6), sh + reach_ * (0.75 if held not in ("cane", "pick", "shovel") else 1.15))
            if held == "cane":
                grip = (w_sh + 3.4, (hip + waist) / 2)
        elif held:
            grip = (w_sh + (2.4 if dwarf else 3.2), waist + 0.4)
        elif pose == "clasp":
            grip = (1.8, waist + 1.0)
        else:
            grip = (w_sh + 1.4, hip + 1.4)
        if pose == "clasp" and not held:
            off = (0.2, waist + 1.6)
        elif pose == "hip":
            off = (-w_wa - 0.2, waist + 0.8)
        else:
            off = (-w_sh - 1.2, hip + 1.6)
        # A cloak hangs behind everything.
        if "cloak" in over:
            low = -3.5 if dwarf else -6.0
            c = cv.polygon([(-w_sh, sh + 0.6), (w_sh, sh + 0.6), (flare + 1.6, low), (0, low + 1.4), (-flare - 2.0, low)])
            cv.form(c, darker(trim if trim[1] < 5 else robe), 2.0, folds=cv.hang(sh, low, 0, flare + 2, 3.0, 0.9))
        # Hair behind the shoulders.
        if style == "long" and hat != "hood":
            cv.form(cv.polygon([(head[0] - rx - 0.3, head[1] - 1), (head[0] + 1, head[1] - 1), (head[0] + 0.6, sh + 3.0), (head[0] - rx - 1.2, sh + 5.2)]), darker(hair), 1.6)
        # Legs and boots, both soles on the ground line.
        if garb in ("tunic", "coat"):
            for x, k in ((foot_f, 1), (foot_n, 0)):
                knee = (x * 0.98 + 0.3, hip * 0.5)
                leg = cv.capsule((x * 0.72, hip + 1), knee, limb) | cv.capsule(knee, (x, -3), limb * 0.8)
                cv.form(leg, darker(legs_t, k), 1.5, bias=0.2)
        for x, k in ((foot_f, 1), (foot_n, 0)):
            top = -7.5 if not dwarf else -5.0
            b = cv.capsule((x, -1.8), (x + (1.9 if k else 2.4), -1.05), 1.1) & ~cv.below(-0.02)
            if garb in ("tunic", "coat"):
                b = (b | cv.capsule((x, top), (x, -1.6), limb * 0.92)) & ~cv.below(-0.02)
            cv.form(b, darker(boot, k), 1.3, bias=0.3)
            if garb in ("tunic", "coat"):
                cv.form(cv.capsule((x - limb * 0.7, top - 0.2), (x + limb * 0.7, top - 0.2), 0.7), lighter(boot, 1 - k), 0.6)
        # The far arm is the leading one: behind the body, its hand forward.
        wide = garb == "robe"
        if grip[0] > w_sh:
            if held:
                PROPS[held](cv, grip, trim)
            arm(cv, far, grip, robe, skin, trim, arm_r, reach_, wide, 1, front=True)
        # The body: cloth from the shoulders to the hem.
        chest = [(-w_sh * 0.55, sh - 0.3), (w_sh * 0.6, sh - 0.3), (w_sh, sh + 1.6), (w_wa + 0.5, waist)]
        back = [(-w_wa - 0.1, waist), (-w_sh, sh + 1.6)]
        skirt = [(w_hip + 0.6, hip), (flare, hem - 0.6), (flare * 0.45, hem + 0.35), (-flare * 0.5, hem + 0.35), (-flare, hem - 0.6), (-w_hip - 0.4, hip)]
        n_folds = {"gown": 4.0, "robe": 3.2, "coat": 2.6, "tunic": 2.6}[garb]
        low = cv.polygon([(w_wa + 0.4, waist - 0.6)] + skirt + [(-w_wa, waist - 0.6)])
        folds = cv.hang(waist, hem, 0.4, flare, n_folds, 1.15, 0.7)
        cv.form(low, robe, 2.6, folds=folds, bias=0.05)
        band = low & cv.below(hem - (1.7 if garb in ("gown", "robe") else 1.1))
        cv.form(band, darker(trim), 1.0, folds=folds, line=False)
        up = cv.polygon(chest + back)
        cv.form(up, robe, 2.8, line=False, folds=cv.hang(sh, waist, 1.0, w_sh, 1.4, 0.35))
        if garb == "coat":
            # Open down the front, on a shirt.
            v = cv.polygon([(-0.6, sh - 0.3), (2.6, sh - 0.3), (2.7, waist), (3.2, hem - 0.4), (0.6, hem), (0.4, waist)])
            shirt = cv.polygon([(-0.6, sh - 0.3), (2.6, sh - 0.3), (2.7, hip), (0.4, hip)])
            cv.form(v, darker(robe, 2), 1.2)
            cv.form(shirt, darker(trim) if trim[1] > 4 else trim, 1.4)
            for i in range(3):
                y = sh + 2.4 + i * (waist - sh - 2.0) / 2.6
                cv.flat(cv.ellipse((3.5, y), 0.42, 0.42), PAL["gold-5"])
        elif garb == "robe":
            # Two bands down the front, meeting where the robe is wrapped.
            for a, b in (((-1.8, sh), (1.4, waist)), ((3.2, sh), (1.6, waist)), ((1.5, waist), (2.2, hem - 0.8))):
                cv.form(cv.capsule(a, b, 0.62) & (up | low), trim, 0.6, gain=1.6)
        else:
            neck = cv.polygon([(-1.4, sh - 0.4), (3.0, sh - 0.4), (1.4, sh + 2.8)])
            cv.form(neck, trim, 1.0)
            cv.form(cv.polygon([(-0.4, sh - 0.4), (2.3, sh - 0.4), (1.2, sh + 1.7)]), skin, 1.0, line=False)
            if garb == "gown":
                for i in range(3):
                    y = sh + 3.8 + i * 1.5
                    if y < waist - 0.6:
                        cv.flat(cv.capsule((0.8, y), (2.2, y + 0.3), 0.3), PAL[f"{trim[0]}-{trim[1]}"])
        if "plate" in over:
            plate = cv.polygon([(-w_sh * 0.7, sh + 0.8), (w_sh * 0.8, sh + 0.8), (w_wa + 0.7, waist - 0.8), (0.8, waist + 0.6), (-w_wa, waist - 0.8)])
            cv.form(plate, STEEL, 2.8, gain=3.2)
            cv.flat(cv.capsule((1.2, sh + 1.8), (1.0, waist - 0.6), 0.3), PAL["slate-2"])
        if "apron" in over:
            a_low = hem - (3.4 if garb in ("gown", "robe") else -1.0)
            at = LINEN if robe[0] != "ochre" and look.get("apron", "linen") == "linen" else ("bark", 3)
            bib = cv.polygon([(-1.6, sh + 2.6), (3.2, sh + 2.6), (w_wa + 0.1, waist), (w_hip * 0.95, a_low - 0.4), (0.8, a_low + 0.3), (-w_hip * 0.6, a_low - 0.4), (-w_wa * 0.6, waist)])
            cv.form(bib, at, 1.8, folds=cv.hang(waist, a_low, 1, w_hip, 2.4, 0.9, 0.4), bias=-0.3)
            for a, b in (((-1.4, sh + 2.8), (-1.0, sh)), ((3.0, sh + 2.8), (2.6, sh))):
                cv.form(cv.capsule(a, b, 0.45), at, 0.5, line=False)
        # A belt, with a buckle or the ends of a sash.
        belt = (cv.capsule((-w_wa - 0.4, waist), (w_wa + 0.8, waist + 0.3), 0.95)) & (up | low)
        bt = trim if garb == "robe" else (("bark", 2) if robe[0] != "bark" else ("ochre", 3))
        if garb != "coat":
            cv.form(belt, bt, 0.8, gain=2.0)
            if garb == "robe":
                cv.form(cv.capsule((2.0, waist + 0.6), (2.9, waist + 6.5), 0.75) | cv.capsule((1.6, waist + 0.6), (1.2, waist + 5.2), 0.7), trim, 0.8)
            else:
                cv.form(cv.polygon([(0.7, waist - 0.8), (2.5, waist - 0.8), (2.5, waist + 1.1), (0.7, waist + 1.1)]), lighter(BRASS), 0.6)
        if "satchel" in over:
            cv.form(cv.capsule((w_sh * 0.45, sh + 0.2), (-w_wa - 0.4, hip - 1.2), 0.6) & (up | low), ("ochre", 3), 0.6)
            cv.form(cv.polygon([(-w_wa - 2.8, hip - 1.6), (-w_wa + 2.2, hip - 1.6), (-w_wa + 2.0, hip + 3.4), (-w_wa - 2.6, hip + 3.4)]), ("ochre", 3), 1.4)
            cv.form(cv.polygon([(-w_wa - 2.9, hip - 1.8), (-w_wa + 2.3, hip - 1.8), (-w_wa - 0.2, hip + 1.4)]), ("ochre", 2), 0.8)
        # The head on its neck.
        cv.form(cv.capsule((0.5, head[1] + 2), (0.7, sh + 0.8), 1.5 if not dwarf else 2.4), darker(skin), 1.2)
        if "shawl" in over:
            s = cv.polygon([(-w_sh * 0.5, sh - 1.0), (w_sh * 0.7, sh - 1.0), (w_sh + 0.9, sh + 2.6), (1.4, sh + 6.4), (-w_sh - 0.8, sh + 3.6)])
            cv.form(s, trim, 1.8, folds=cv.hang(sh - 1, sh + 6, 1, w_sh, 2.4, 0.9))
        paint_head(cv, head, rx, ry, sh, skin, hair, robe, trim, hat, style, beard, dwarf, look, blink)
        # The near arm is over the body.
        if grip[0] <= w_sh:
            arm(cv, far, grip, robe, skin, trim, arm_r, reach_, wide, 0, front=True)
        arm(cv, near, off, robe, skin, trim, arm_r, reach_, wide, 0, front=pose == "clasp")
        if "plate" in over:
            cv.form(cv.ellipse((near[0] - 0.4, near[1] + 0.3), limb + 0.9, limb + 0.7), STEEL, 1.6, gain=3.0)
        img, mask = cv.finish()
        return img, mask, {"head": [round(v * BODY, 2) for v in head]}
    return render


def arm(cv, shoulder, hand, robe, skin, trim, limb, length, wide, dim, front):
    """Sleeve, cuff and hand. The elbow falls behind the body, or ahead of it."""
    l1, l2 = length * 0.62, length * 0.62
    d = math.hypot(hand[0] - shoulder[0], hand[1] - shoulder[1])
    if front:
        l1 = l2 = min(l1, d * 0.56)  # a bent arm comes toward the viewer, so it is foreshortened
    if d > l1 + l2:
        l1 = l2 = d / 2 + 0.05
    if front:
        # The lower of the two bends: a raised forearm has its elbow at the side.
        a, b = ik(shoulder, hand, l1, l2, 1), ik(shoulder, hand, l1, l2, -1)
        elbow = a if a[1] > b[1] else b
    else:
        elbow = ik(shoulder, hand, l1, l2, -1)
    t = darker(robe, dim)
    ux, uy = hand[0] - elbow[0], hand[1] - elbow[1]
    n = max(0.01, math.hypot(ux, uy))
    wrist = (hand[0] - ux / n * 1.3, hand[1] - uy / n * 1.3)
    cv.form(cv.ellipse(hand, 1.25 if limb < 2 else 1.6, 1.35 if limb < 2 else 1.7), skin, 1.2)
    sleeve = cv.capsule(shoulder, elbow, limb) | cv.capsule(elbow, wrist, limb * 0.82)
    if wide:
        drop = (wrist[0] - 0.5, wrist[1] + 2.6)
        sleeve = sleeve | cv.polygon([(elbow[0], elbow[1] - limb * 0.8), wrist, (wrist[0] + 0.4, wrist[1] + 0.6), drop, (elbow[0] - 0.6, elbow[1] + limb)])
    cv.form(sleeve, t, 1.6, gain=2.5)
    side = (-uy / n, ux / n)
    r = limb * 0.78
    cv.form(cv.capsule((wrist[0] + side[0] * r, wrist[1] + side[1] * r), (wrist[0] - side[0] * r, wrist[1] - side[1] * r), 0.6), darker(trim, dim), 0.6)


def paint_head(cv, head, rx, ry, sh, skin, hair, robe, trim, hat, style, beard, dwarf, look, blink):
    hx, hy = head
    if style == "bun" and hat != "hood":
        cv.form(cv.ellipse((hx - rx - 0.9, hy - 2.0), 1.9, 2.0), hair, 1.6)
    face = cv.ellipse((hx, hy - 0.4), rx, ry - 0.3) | cv.polygon(
        [(hx - rx + 0.8, hy), (hx + rx - 0.1, hy), (hx + rx - 0.5, hy + ry * 0.62), (hx + 1.4, hy + ry), (hx, hy + ry - 0.2)])
    cv.form(face, skin, 2.2, gain=2.0, bias=0.15)
    # The nose stands out of the far side of the face.
    cv.form(cv.capsule((hx + rx * 0.62, hy - 0.2), (hx + rx * 0.62 + 0.7, hy + 0.8), 0.6 if not dwarf else 0.9), lighter(skin), 0.8, line=False)
    # Features, in single sheet pixels.
    X, Y = (int(math.floor(v * cv.scale)) for v in (hx, hy))
    shade = max(1, skin[1] - 2)
    brow = hair if hair[1] < 5 else darker(hair, 2)
    for x in (0, 1, 2, 6, 7):
        cv.px(X + x, Y - 4, brow, max(1, brow[1] - 1))
    if blink:
        for x in (0, 1, 2, 6):
            cv.px(X + x, Y - 1, skin, shade)
    else:
        cv.px(X, Y - 1, ("umber", 7))
        cv.px(X, Y - 2, ("umber", 7))
        for x in (1, 6):
            cv.px(X + x, Y - 1, ("night", 0))
            cv.px(X + x, Y - 2, ("night", 0))
    cv.px(X + 4, Y + 2, skin, shade)
    cv.px(X + 5, Y + 2, skin, shade)
    if look.get("old"):
        cv.px(X - 1, Y + 1, skin, skin[1] - 1)
        cv.px(X, Y + 1, skin, skin[1] - 1)
        cv.px(X + 1, Y + 3, skin, skin[1] - 1)
    if not beard:
        for x in (2, 3, 4, 5):
            cv.px(X + x, Y + 5, ("ember", 3) if look.get("lips") else skin, None if look.get("lips") else shade)
    # Beard: a dwarf's is long and full; a tall man's is close.
    if beard:
        n = 8.0 if dwarf else (5.6 if look.get("beard") == "long" else 2.6)
        w = rx - 0.1
        b = cv.polygon([(hx - rx + 0.2, hy + 0.2), (hx - 0.6, hy + 1.5), (hx + rx - 0.4, hy + 1.3), (hx + w, hy + 2.8),
                        (hx + w * 0.75, hy + ry + n * 0.5), (hx + 1.0, hy + ry + n), (hx - w * 0.55, hy + ry + n * 0.45), (hx - rx + 0.1, hy + 2.6)])
        cv.form(b, hair, 1.8, folds=cv.hang(hy + 1, hy + ry + n, hx + 0.6, w, 2.6, 0.95))
        cv.form(cv.capsule((hx - 0.2, hy + 1.9), (hx + rx - 0.6, hy + 1.8), 0.62), lighter(hair), 0.6, line=False)
        if dwarf:
            cv.form(cv.capsule((hx - 0.2, hy + ry + n * 0.62), (hx + 1.9, hy + ry + n * 0.62), 0.55), lighter(BRASS), 0.5)
    # Hair over the skull, and its fall at the near side.
    if hat != "hood" and style != "bald":
        cap = cv.ellipse((hx - 0.4, hy - 1.0), rx + 0.7, ry + 0.2)
        brow_line = cv.polygon([(hx - 1.0, hy + 8), (hx - 1.0, hy - 0.8), (hx - 0.2, hy - 2.1), (hx + rx + 3, hy - 2.5), (hx + rx + 3, hy + 8)])
        nape = cv.below(hy + (1.6 if style == "short" else 2.6))
        strands = cv.hang(hy - ry - 1, hy + 3, hx - 2, rx, 2.6, 0.8, 1.0)
        cv.form(cap & ~brow_line & ~nape, hair, 1.8, folds=strands)
        if style in ("long", "braid"):
            cv.form(cv.capsule((hx - rx + 0.3, hy), (hx - rx + 0.1, sh + (3.4 if style == "long" else 0.6)), 1.15), hair, 1.1, folds=strands)
        if style == "braid":
            for i in range(5):
                cv.form(cv.ellipse((hx - rx + 0.5 + i * 0.25, sh + 1.4 + i * 1.5), 1.15, 1.0), hair, 0.9)
            cv.form(cv.capsule((hx - rx + 1.2, sh + 8.8), (hx - rx + 2.4, sh + 8.8), 0.5), trim, 0.5)
    elif style == "bald":
        cv.form(cv.capsule((hx - rx + 0.2, hy - 0.6), (hx - rx + 0.4, hy + 1.6), 1.0), hair, 0.9)
    if hat != "hood":
        if look.get("ears"):
            cv.form(cv.polygon([(hx - 1.6, hy + 1.4), (hx - 0.7, hy - 0.4), (hx - 1.6, hy - 1.4), (hx - rx - 3.0, hy - 3.4)]), skin, 0.9)
        elif style not in ("long", "braid"):
            cv.form(cv.ellipse((hx - 1.3, hy + 0.3), 0.7, 1.0), skin, 0.8)
    if hat == "crown":
        top = hy - ry - 0.2
        pts = [(hx - rx - 0.5, top + 1.6), (hx - rx - 0.7, top - 2.2), (hx - 1.7, top - 0.5), (hx + 0.1, top - 3.2), (hx + 1.8, top - 0.5),
               (hx + rx + 0.6, top - 2.2), (hx + rx + 0.4, top + 1.6)]
        cv.form(cv.polygon(pts), ("gold", 4), 1.0, gain=3.0)
        cv.flat(cv.ellipse((hx + 0.2, top + 0.4), 0.6, 0.6), PAL["ember-3"])
    elif hat == "hood":
        outer = cv.ellipse((hx - 0.7, hy - 0.7), rx + 1.5, ry + 1.4) | cv.polygon(
            [(hx - rx - 2.2, hy - 1), (hx - rx - 3.4, hy + 0.4), (hx - rx - 2.8, sh + 1.6), (hx + 1.0, sh + 3.0), (hx + rx + 1.0, sh + 1.0), (hx + rx - 0.6, hy + ry - 0.4), (hx, hy)])
        opening = cv.ellipse((hx + 1.2, hy + 0.2), rx - 0.5, ry - 0.2) | (cv.right_of(hx + 1.4) & cv.below(hy - ry + 1.6) & ~cv.below(hy + ry - 0.6))
        shell = outer & ~opening
        # Shade inside the hood, on the brow.
        lip = shifted(shell, 0, 2) & opening & ~cv.below(hy - 1.6)
        for y, x in zip(*np.nonzero(lip)):
            cv.rgb[y, x] = PAL[f"{hair[0]}-{max(1, hair[1] - 1)}"]
            cv.filled[y, x] = True
        cv.form(shell, robe, 2.0, folds=cv.hang(hy - ry, sh + 3, hx - 2, rx + 2, 1.8, 0.6, 0.8))
        rim = shell & (shifted(opening, -1, 0) | shifted(opening, 0, -1) | shifted(opening, 1, 0))
        cv.rgb[rim] = PAL[f"{trim[0]}-{trim[1]}"]
    elif hat == "cap":
        crown = cv.ellipse((hx - 0.7, hy - ry + 0.8), rx + 1.4, 2.5) & ~cv.below(hy - ry + 2.3)
        cv.form(crown | cv.ellipse((hx - rx, hy - ry + 1.4), 1.8, 1.5), trim if trim[1] < 6 else darker(trim), 1.8)
        cv.form(cv.capsule((hx - rx - 0.2, hy - ry + 2.2), (hx + rx + 1.9, hy - ry + 2.0), 0.7), darker(trim), 0.7)
    elif hat == "helm":
        dome = cv.ellipse((hx - 0.2, hy - 1.6), rx + 1.0, ry - 0.2) & ~cv.below(hy - 1.8)
        cv.form(dome, STEEL, 2.4, gain=3.2)
        cv.form(cv.capsule((hx - rx - 1.4, hy - 1.9), (hx + rx + 1.6, hy - 2.1), 0.75), lighter(STEEL), 0.7)
        cv.form(cv.capsule((hx - rx + 0.2, hy - 1), (hx - rx + 0.9, hy + 2.2), 0.5), LEATHER, 0.5)


# --- Sheets ---------------------------------------------------------------------

## A breath takes two seconds; a blink comes every few breaths, at each person's own time.
BREATH = [0, 0, 1, 1, 2, 2, 1, 1]
FPS = 4


def rhythm(npc_id):
    k = sum(ord(c) for c in npc_id)
    seq = BREATH * 3
    seq = seq[k % 8:] + seq[:k % 8]
    at = next(i for i in range(k % 5 + 8, len(seq)) if seq[i] == 0)
    seq[at] = 3
    return seq


def frames(look):
    return [person(look, 0), person(look, 1), person(look, 2), person(look, 0, blink=True)]


def write(npc_id, info):
    world = [[v * BODY for v in p] for p in (CELL, ORIGIN)]
    write_sheet("npc_" + npc_id, [int(v) for v in world[0]], world[1], [("idle", frames(info.get("look", {})), rhythm(npc_id), FPS, True)],
                lambda r: r(None), density=SCALE)


def people():
    return json.loads((ROOT / "data" / "npcs.json").read_text(encoding="utf-8"))


def contact(ids, out, k=3, cols=12):
    rows = (len(ids) + cols - 1) // cols
    w, h = sheet_cell()
    im = Image.new("RGBA", (cols * w, rows * h), (74, 72, 92, 255))
    for i, n in enumerate(ids):
        im.alpha_composite(Image.open(SPRITES / f"npc_{n}.png").convert("RGBA").crop((0, 0, w, h)), (i % cols * w, i // cols * h))
    im.resize((im.width * k, im.height * k), Image.NEAREST).save(out)


def main(argv=()):
    only = next((a[7:].split(",") for a in argv if a.startswith("--only=")), None)
    folk = {n: i for n, i in people().items() if only is None or n in only}
    for npc_id, info in folk.items():
        if npc_id not in painted():
            write(npc_id, info)
    if "--sheet" in argv:
        contact(list(folk), argv[argv.index("--sheet") + 1], cols=min(8, len(folk)))


if __name__ == "__main__":
    main(sys.argv[1:])
