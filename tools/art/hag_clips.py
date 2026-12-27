#!/usr/bin/env python3
"""Readies the Marsh Hag Matriarch's PixelLab clips for the importer (design bible 8, pass 817): makes the
frames in which the bog takes her, and writes her entry in art/autosprite/manifest.json. Every frame marks
the great wisp in her staff's crook ("hand" in the sheet's metadata), where the game lights it.
Run from the repository's root, then pixellab_sheets.py and castgen.py, both with --only=hag_matriarch:
python3 tools/art/hag_clips.py [--sheet OUT.png]   (a contact sheet with the wisp marked)"""
import json
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

CLIPS = Path("art/pixellab/bosses/hag_matriarch/clips")
MANIFEST = Path("art/autosprite/manifest.json")
# The column under the middle of her shawl, and the ground line, on every clip's canvas.
MID, GROUND = 104, 250
# How deep she is in the bog (source pixels) on each frame she goes under: SINK from her crouch, FALL
# after she has slid down her staff. They are cut at the mud, and the rise is the sink backward.
SINK = [("crouch", 1, 0), ("crouch", 2, 10), ("crouch", 3, 30), ("crouch", 4, 56), ("crouch", 5, 84), ("crouch", 6, 112), ("crouch", 7, 138), ("crouch", 8, 156)]
FALL = [("death", 13, 14), ("death", 14, 32), ("death", 15, 52), ("death", 16, 70)]
# animation: (clip, source frames, fps, loop, source pixels it is lowered)
ANIMS = {
    "front": ("front", [1, 2, 3, 4, 5, 6, 7, 8], 8, False),
    "turn": ("turn", [1, 2, 3], 14, False),
    "idle": ("idle", [1, 2, 3, 4, 5, 6, 7, 8], 6, True),
    "walk": ("walk", [1, 2, 3, 4, 5, 6, 7, 8], 7, True),
    "hex_tell": ("hex", [2, 3, 4, 5, 6], 12, False),
    "cast": ("cast_clean", [1, 2, 3, 4, 5, 6], 16, False),
    "fumble": ("fumble", [1, 2, 3, 4, 5, 6], 14, False, -3),
    "grope": ("grope", [1, 2, 3, 4, 5, 6, 7, 8], 8, True, -3),
    "sink": ("sink", list(range(len(SINK))), 16, False),
    "call_tell": ("call", [1, 2, 3, 4, 5, 6], 12, False),
    "stagger": ("stagger", [1, 2, 3, 4, 5, 6, 7, 8], 9, False),
    "death": ("fall", list(range(9 + len(FALL))), 9.5, False),
}
# The death's frames before the bog takes her.
DEATH = [2, 4, 5, 6, 8, 9, 10, 11, 12]


def rgba(clip, n):
    return Image.open(CLIPS / clip / f"{n:02d}.png").convert("RGBA")


def sunk(im, depth):
    """`im` moved down by `depth` and cut where the mud closes over it, on an uneven lip."""
    out = Image.new("RGBA", im.size)
    out.paste(im, (0, depth))
    if depth:
        a = np.array(out)
        for x in range(a.shape[1]):
            lip = round(1.6 * np.sin(x * 0.31) + 1.1 * np.sin(x * 0.83 + 1.0))
            a[GROUND - 1 + min(lip, 0):, x] = 0
        out = Image.fromarray(a)
    return out


def bog():
    (CLIPS / "sink").mkdir(exist_ok=True)
    (CLIPS / "fall").mkdir(exist_ok=True)
    for i, (clip, n, depth) in enumerate(SINK):
        sunk(rgba(clip, n), depth).save(CLIPS / "sink" / f"{i:02d}.png")
    for i, n in enumerate(DEATH):
        rgba("death", n).save(CLIPS / "fall" / f"{i:02d}.png")
    for i, (clip, n, depth) in enumerate(FALL):
        sunk(rgba(clip, n), depth).save(CLIPS / "fall" / f"{len(DEATH) + i:02d}.png")


def clean_cast():
    """The generator drew a flame over the crook as the staff comes down. Effects are the game's."""
    (CLIPS / "cast_clean").mkdir(exist_ok=True)
    for n in range(9):
        a = np.array(rgba("cast", n))
        if n == 1:
            r, g, b = (a[..., i].astype(int) for i in range(3))
            flame = (a[..., 3] > 0) & (g > 90) & (g - b > 40)
            flame[:, :185] = False
            wisp = orb(a)
            flame[int(wisp[1]) - 5:] = False
            a[flame] = 0
        Image.fromarray(a).save(CLIPS / "cast_clean" / f"{n:02d}.png")


def orb(im):
    """The middle of the wisp: the largest patch of its yellow-green, or None where it can't be seen."""
    a = np.array(im)
    r, g, b = (a[..., i].astype(int) for i in range(3))
    lit = (a[..., 3] > 0) & (g > 165) & (g - b > 75) & (g >= r)
    best = []
    left = lit.copy()
    for y, x in np.argwhere(lit):
        if not left[y, x]:
            continue
        patch, todo = [], [(y, x)]
        left[y, x] = False
        while todo:
            cy, cx = todo.pop()
            patch.append((cy, cx))
            for ny in range(max(cy - 1, 0), min(cy + 2, a.shape[0])):
                for nx in range(max(cx - 1, 0), min(cx + 2, a.shape[1])):
                    if left[ny, nx]:
                        left[ny, nx] = False
                        todo.append((ny, nx))
        if len(patch) > len(best):
            best = patch
    if len(best) < 25:
        return None
    y, x = np.mean(best, axis=0)
    return [round(float(x), 1), round(float(y), 1)]


def entry():
    out = {}
    for anim, spec in ANIMS.items():
        clip, pick, fps, loop = spec[:4]
        n = len(list((CLIPS / clip).glob("*.png")))
        row = {"file": clip + ".png", "frame_size": 256, "columns": n, "count": n, "pick": pick, "fps": fps, "loop": loop,
               "feet_x": MID, "anchor": "fixed"}
        if len(spec) > 4:
            row["lower"] = spec[4]
        marks = [orb(rgba(clip, i)) if i in pick else None for i in range(n)]
        row["hands"] = [m + [0] if m else 0 for m in marks]
        row["pixellab"] = "animate_image_pixminimax from the approved base (art/pixellab-ledger.csv)"
        out[anim] = row
        print(f"{anim:10} wisp", [m and [round(v) for v in m] for m in marks if m or True][:14])
    b = rgba("idle", 1).getbbox()
    return {"dir": "../pixellab/sheets/hag_matriarch", "colors": 64, "density": 2, "ramps": [], "min_island": 30,
            "own_meta": True, "height": (b[3] - b[1]) / 2, "reference": "idle", "animations": out}


def contact(path, e):
    rows = list(ANIMS.items())
    out = Image.new("RGBA", (13 * 256, len(rows) * 256), (60, 70, 90, 255))
    d = ImageDraw.Draw(out)
    for j, (anim, s) in enumerate(rows):
        for i, n in enumerate(s[1]):
            out.alpha_composite(rgba(s[0], n), (i * 256, j * 256))
            m = e["animations"][anim]["hands"][n]
            if m:
                x, y = i * 256 + m[0], j * 256 + m[1]
                d.ellipse((x - 9, y - 9, x + 9, y + 9), outline="red")
        d.text((4, j * 256 + 4), anim, fill="white")
        d.line((0, j * 256 + GROUND, out.width, j * 256 + GROUND), fill=(120, 130, 150, 255))
    out.save(path)


if __name__ == "__main__":
    clean_cast()
    bog()
    e = entry()
    if "--sheet" in sys.argv:
        contact(sys.argv[sys.argv.index("--sheet") + 1], e)
    # As text, first in the manifest, which is laid out by hand (warden_clips.py does the same).
    text = MANIFEST.read_text(encoding="utf-8")
    text = re.sub(r'\n "hag_matriarch": .*?\n  }},', "", text, flags=re.S)
    rows = ",\n".join(f"   {json.dumps(k)}: {json.dumps(v)}" for k, v in e.pop("animations").items())
    text = "{" + f'\n "hag_matriarch": {json.dumps(e)[:-1]}, "animations": {{\n{rows}\n  }}}},' + text[1:]
    MANIFEST.write_text(text, encoding="utf-8", newline="")
    json.loads(text)
