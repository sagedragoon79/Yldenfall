#!/usr/bin/env python3
"""Draws the swing's smear: assets/vfx/slash_smear.png, heavy_smear.png and
low_smear.png, the crouch's cut (design bible 12.239).

The smear was a crescent 9 world pixels thick and as tall as a foe, and the grades of
passes 815 to 819 all called a landed hit small. This one is broad: a crescent that tapers
to a point at both ends and swells toward the leading end of the cut, as far out as the
blade really reaches. It has two tones, a bright blue leading edge and a deeper blue behind
it, with bare streaks torn out of its trailing side, inside a near-black line one sheet
pixel wide so it reads on a pale sky.

Three frames at 30 fps, drawn for a cut facing right that sweeps from top to bottom:
the blade most of the way down, the whole sweep, and what is left of it as it breaks up.
SlashFx mirrors and turns it for the other cuts.

Since pass 848 (bible 12.271) a standing cut is about twice as long: its tail comes from
behind the hero, over his head (RY_UP, taller than the front, which still ends where the blade
does), and down to the floor. The back cut has sheets of its own (back_smear, back_heavy_smear),
swept from the floor up: the first cut's turned over would run its tail under the floor.

Usage: python3 tools/art/slashgen.py [--sheet OUT.png]
"""
import json
import math
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "vfx"

EDGE = (176, 220, 255, 255)
STEEL = (84, 140, 236, 255)
DEEP = (52, 78, 168, 255)
LINE = (18, 12, 22, 255)

# Per sheet, in sheet pixels (two to a world pixel): the cell, the pivot (the arc's
# centre), the outer ellipse (`rx_back` and `ry_up` behind and above the pivot) and the
# crescent's thickness at its widest.
SHEETS = {
    "slash_smear": {"cell": (124, 142), "pivot": (48, 92), "rx": 70.0, "rx_back": 44.0,
                    "ry": 42.0, "ry_up": 88.0, "thick": 27.0, "long": True},
    "heavy_smear": {"cell": (140, 162), "pivot": (56, 102), "rx": 78.0, "rx_back": 52.0,
                    "ry": 53.0, "ry_up": 98.0, "thick": 38.0, "long": True},
    # A crouch's cut, along the floor: as long as a side cut and no taller than its box.
    "low_smear": {"cell": (88, 48), "pivot": (12, 24), "rx": 70.0, "ry": 19.0, "thick": 20.0},
}
# Per frame: where the crescent starts and ends (degrees, y down), its thickness, how much
# of it is the bright edge, and how deep the torn streaks bite.
FRAMES = [
    {"from": -86.0, "to": 58.0, "thick": 1.0, "edge": 0.5, "tear": 0.0},
    {"from": -62.0, "to": 84.0, "thick": 0.92, "edge": 0.36, "tear": 0.5},
    {"from": -20.0, "to": 88.0, "thick": 0.5, "edge": 0.25, "tear": 1.0},
]
# A standing cut's, `long`: from behind the hero, over him and down.
LONG = [
    {"from": -158.0, "to": 52.0, "thick": 1.0, "edge": 0.5, "tear": 0.0},
    {"from": -138.0, "to": 84.0, "thick": 0.92, "edge": 0.36, "tear": 0.5},
    {"from": -66.0, "to": 88.0, "thick": 0.55, "edge": 0.25, "tear": 1.0},
]
# The back cut's: from the floor, up and over.
BACK = [
    {"from": 88.0, "to": -100.0, "thick": 1.0, "edge": 0.5, "tear": 0.0},
    {"from": 80.0, "to": -138.0, "thick": 0.92, "edge": 0.36, "tear": 0.5},
    {"from": 20.0, "to": -158.0, "thick": 0.55, "edge": 0.25, "tear": 1.0},
]
SHEETS["back_smear"] = dict(SHEETS["slash_smear"], back=True)
SHEETS["back_heavy_smear"] = dict(SHEETS["heavy_smear"], back=True)
# The torn streaks, as (where across the thickness, half width, where along they start).
# Across runs from 0 at the outer edge to 1 at the inner; along from 0, the tail, to 1.
STREAKS = [(0.62, 0.05, 0.62), (0.8, 0.05, 0.78), (0.46, 0.035, 0.42)]
# The crescent is widest this far along the sweep, past the middle: it leads with weight.
PEAK = 0.6
# A long cut thins to a whip over the hero, so it frames his head and never covers it.
LONG_TAIL = 1.7
MS = 33


def frames_of(spec):
    return BACK if spec.get("back") else LONG if spec.get("long") else FRAMES


def girth(u, tail=0.9):
    """The crescent's thickness along the sweep, 0 at both points and 1 at PEAK."""
    k = u / PEAK if u < PEAK else (1.0 - u) / (1.0 - PEAK)
    return math.sin(max(0.0, min(1.0, k)) * math.pi / 2.0) ** (tail if u < PEAK else 0.9)


def back_girth(u):
    """The back cut's: heavy as it leaves the floor, a whip by the time it is over his head."""
    return girth(1.0 - u, LONG_TAIL)


def tone(spec, f, dx, dy):
    """The color at a point off the pivot, or None outside the crescent."""
    rx = spec["rx"] if dx >= 0.0 else spec.get("rx_back", spec["rx"])
    ry = spec["ry"] if dy >= 0.0 else spec.get("ry_up", spec["ry"])
    ang = math.degrees(math.atan2(dy / ry, dx / rx))
    u = (ang - f["from"]) / (f["to"] - f["from"])
    if not 0.0 < u < 1.0:
        return None
    t = spec["thick"] * f["thick"] * (back_girth(u) if spec.get("back") else girth(u, LONG_TAIL if spec.get("long") else 0.9))
    # How far inside the outer edge, in sheet pixels.
    r = math.hypot(dx / rx, dy / ry)
    depth = (1.0 - r) * math.hypot(dx, dy) / max(r, 1e-6)
    if depth < 0.0 or depth > t:
        return None
    v = depth / max(t, 1e-6)
    for at, half, until in STREAKS:
        # Each narrows to a point where it ends, so the tear has no square end.
        left = 1.0 - u / max(until * f["tear"] + 0.12, 1e-6)
        if f["tear"] > 0.0 and left > 0.0 and abs(v - at) < (half + 0.12 * f["tear"]) * left ** 0.5:
            return None
    if v < f["edge"]:
        return EDGE
    return STEEL if v < f["edge"] + 0.34 else DEEP


def draw(spec):
    w, h = spec["cell"]
    px, py = spec["pivot"]
    img = Image.new("RGBA", (w * len(FRAMES), h))
    for i, f in enumerate(frames_of(spec)):
        lit = {}
        for y in range(h):
            for x in range(w):
                c = tone(spec, f, x + 0.5 - px, y + 0.5 - py)
                if c is not None:
                    lit[(x, y)] = c
        # A crumb with no neighbor on two sides is dirt, not a shape.
        lit = {p: c for p, c in lit.items() if sum((p[0] + dx, p[1] + dy) in lit
                for dx in (-1, 0, 1) for dy in (-1, 0, 1)) > 3}
        for (x, y), c in lit.items():
            for step in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                n = (x + step[0], y + step[1])
                if n not in lit and 0 <= n[0] < w and 0 <= n[1] < h:
                    img.putpixel((i * w + n[0], n[1]), LINE)
        for (x, y), c in lit.items():
            img.putpixel((i * w + x, y), c)
    return img


def meta(name, spec, size):
    w, h = spec["cell"]
    frames = [{
        "filename": f"{name} {i}.png",
        "frame": {"x": i * w, "y": 0, "w": w, "h": h},
        "rotated": False,
        "trimmed": False,
        "spriteSourceSize": {"x": 0, "y": 0, "w": w, "h": h},
        "sourceSize": {"w": w, "h": h},
        "pivot": {"x": spec["pivot"][0] / w, "y": spec["pivot"][1] / h},
        "duration": MS,
    } for i in range(len(FRAMES))]
    return {"frames": frames, "meta": {"app": "tools/art/slashgen.py", "image": f"{name}.png",
            "format": "RGBA8888", "size": {"w": size[0], "h": size[1]}, "scale": "1"}}


def main():
    sheets = []
    for name, spec in SHEETS.items():
        img = draw(spec)
        img.save(OUT / f"{name}.png")
        text = json.dumps(meta(name, spec, img.size), indent=1) + "\n"
        (OUT / f"{name}.json").write_text(text, encoding="utf-8", newline="\n")
        sheets.append(img)
        print(f"{name}: {img.size}")
    if "--sheet" in sys.argv:
        out = sys.argv[sys.argv.index("--sheet") + 1]
        page = Image.new("RGBA", (max(s.width for s in sheets), sum(s.height for s in sheets)), (58, 52, 74, 255))
        y = 0
        for s in sheets:
            page.alpha_composite(s, (0, y))
            y += s.height
        page.resize((page.width * 4, page.height * 4), Image.NEAREST).save(out)


if __name__ == "__main__":
    main()
