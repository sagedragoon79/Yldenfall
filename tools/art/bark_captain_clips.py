#!/usr/bin/env python3
"""Readies the Bark Knight Captain's PixelLab clips for the importer (design bible 8, pass 818): joins the two
halves of his walk, cuts a pole the generator drew into his crouch, stands his vault on his own feet, and writes
his entry in art/autosprite/manifest.json. His fist is empty in every clip that moves: the game turns the lance
(tools/art/bark_captain_cut.py) at that fist, behind his body, so each frame marks where the shaft passes
through it and which way the thorn points (0 forward, 90 down).
Run from the repository's root, then pixellab_sheets.py and castgen.py, both with --only=bark_captain, then
bark_captain_plates.py: python3 tools/art/bark_captain_clips.py [--sheet OUT.png]   (the lance in place)"""
import json
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

CLIPS = Path("art/pixellab/bosses/bark_captain/clips")
MANIFEST = Path("art/autosprite/manifest.json")
# The column under his chest as he stands, and the ground line, on every clip's canvas; the lance's shaft
# and the middle of his grip on its own.
MID, GROUND, SHAFT, GRIP = 100, 250, 144, 143
UP = -90
# Two takes make the walk: his near leg leads in the first, his far leg in the second.
MARCH = [("walk2", n) for n in range(1, 7)] + [("walk3", n) for n in (1, 2, 3, 5, 6, 7)]
# The row his soles hang at on each frame of the vault: off the ground he folds up over the lance, and
# its thorn hangs at his own feet's line, which is where he comes down.
VAULT = [(1, 250), (2, 248), (3, 236), (4, 216), (5, 204), (6, 200), (8, 200), (10, 200)]
VAULT_FISTS = {1: (124, 33), 2: (126, 18), 3: (135, 12), 4: (148, 18), 5: (167, 58), 6: (168, 59), 8: (170, 62), 10: (173, 64)}


def rgba(clip, n):
    return Image.open(CLIPS / clip / f"{n:02d}.png").convert("RGBA")


def fist(im):
    """The middle of the fist he holds out before him: the last columns of him."""
    a = np.array(im)[:, :, 3] > 0
    a[205:] = False
    x1 = int(np.argwhere(a.any(0)).max())
    rows = np.argwhere(a[:, x1 - 9:x1 - 1].any(1))
    return [x1 - 6, round(float(rows.min() + rows.max()) / 2)]


def make_march():
    (CLIPS / "march").mkdir(exist_ok=True)
    for i, (clip, n) in enumerate(MARCH):
        rgba(clip, n).save(CLIPS / "march" / f"{i:02d}.png")


def make_brace():
    """The crouch without the pole: only what is his is kept beyond his wrist."""
    (CLIPS / "brace").mkdir(exist_ok=True)
    for n in range(9):
        a = np.array(rgba("crouch", n))
        if n:
            a[:158, 160:] = 0
            a[176:, 165:] = 0
        Image.fromarray(a).save(CLIPS / "brace" / f"{n:02d}.png")


def make_vault():
    (CLIPS / "vault").mkdir(exist_ok=True)
    marks = []
    for i, (n, sole) in enumerate(VAULT):
        im = rgba("air", n)
        down = sole - im.getbbox()[3]
        out = Image.new("RGBA", im.size)
        out.paste(im, (0, down))
        out.save(CLIPS / "vault" / f"{i:02d}.png")
        x, y = VAULT_FISTS[n]
        marks.append([x, y + down, UP if n < 5 else 90])
    return marks


def specks():
    """The dust the generator threw off him as he reels."""
    (CLIPS / "reel").mkdir(exist_ok=True)
    for n in range(9):
        a = np.array(rgba("stagger", n))
        left = a[..., 3] > 0
        keep = np.zeros_like(left)
        todo = [(200, int(np.argwhere(left[200]).max()))]
        while todo:
            y, x = todo.pop()
            if 0 <= y < 256 and 0 <= x < 256 and left[y, x]:
                left[y, x] = False
                keep[y, x] = True
                todo += [(y + dy, x + dx) for dy in (-1, 0, 1) for dx in (-1, 0, 1)]
        a[~keep] = 0
        Image.fromarray(a).save(CLIPS / "reel" / f"{n:02d}.png")


def anims():
    """animation: (clip, source frames, fps, loop, {source frame: [x, y, thorn's angle]})"""
    vault = make_vault()
    held = {n: fist(rgba("march", n)) + [UP + 4] for n in range(len(MARCH))}
    knelt = {n: fist(rgba("kneel", n)) + [84] for n in range(1, 13)}
    return {
        "front": ("front", [1, 2, 3, 4, 5, 6, 7, 8], 7, False, {}),
        "turn": ("turn", [1, 2, 3], 14, False, {}),
        # Planted before him: the lance does not breathe, he does.
        "idle": ("idle", [1, 2, 3, 4, 5, 6, 7, 8], 6, True, {n: [144, 143, UP] for n in range(9)}),
        "walk": ("march", list(range(len(MARCH))), 8, True, held),
        "thrust_tell": ("thrust_tell", [1, 2, 3, 4, 5, 6, 7, 8], 14, False, {1: [167, 181, -32], **{n: [130, 174, 0] for n in range(2, 9)}}),
        "thrust": ("thrust", [2], 10, False, {2: [221, 178, 0]}),
        "rooted": ("thrust", [3, 4, 5, 6, 7, 8], 7, False, {n: [218, 178, 0] for n in range(3, 9)}),
        "vault_tell": ("brace", [1, 2, 3, 4, 5, 6, 7, 8], 12, False, {1: [181, 166, -86], **{n: [176, 167, UP] for n in range(2, 9)}}),
        "vault": ("vault", list(range(len(VAULT))), 14, False, dict(enumerate(vault))),
        "planted": ("kneel", list(range(1, 13)), 8, True, knelt),
        "stagger": ("reel", [1, 2, 3, 4, 5, 6, 7, 8], 7, False,
                    {1: [119, 128, -100], 2: [92, 121, -118], 3: [88, 122, -118], 4: [93, 122, -114], 5: [117, 141, -98], 6: [130, 170, -80],
                     7: [124, 183, -72], 8: [119, 187, -70]}),
        "death": ("death", [1, 2, 3, 4, 5, 6, 8, 12], 9, False,
                  {1: [151, 148, -70], 2: [171, 192, -38], 3: [178, 243, -4], **{n: [181, 245, 0] for n in (4, 5, 6, 8, 12)}}),
        "lance": ("lance", [0], 1, False, {}),
    }


def entry(rows):
    out = {}
    for anim, (clip, pick, fps, loop, marks) in rows.items():
        n = len(list((CLIPS / clip).glob("*.png")))
        row = {"file": clip + ".png", "frame_size": 256, "columns": n, "count": n, "pick": pick, "fps": fps, "loop": loop,
               "feet_x": SHAFT if anim == "lance" else MID, "anchor": "fixed"}
        if marks:
            row["hands"] = [marks.get(i, 0) for i in range(n)]
        row["pixellab"] = "animate_image_pixminimax from the approved base (art/pixellab-ledger.csv)"
        out[anim] = row
    b = rgba("idle", 1).getbbox()
    return {"dir": "../pixellab/sheets/bark_captain", "colors": 56, "density": 2, "ramps": [], "min_island": 30,
            # The Boughs' air turns every brown toward its green (by 17 degrees): his bark is painted that much
            # redder, as his knights' is, and reads as the brown of his base.
            "recolor": {"hue": [10, 62], "from": 37, "to": 19, "spread": 0.3, "sat": 1.15, "val": 1.12},
            "own_meta": True, "height": (b[3] - b[1]) / 2, "reference": "idle", "animations": out}


def contact(path, rows):
    """Every picked frame, the lance turned at the marked fist behind him."""
    lance = rgba("lance", 0)
    rows = [(a, s) for a, s in rows.items() if s[4]]
    out = Image.new("RGBA", (12 * 320, len(rows) * 320), (60, 70, 90, 255))
    d = ImageDraw.Draw(out)
    for j, (anim, s) in enumerate(rows):
        for i, n in enumerate(s[1]):
            x, y, deg = s[4][n]
            big = Image.new("RGBA", (800, 800))
            big.paste(lance, (400 - SHAFT, 400 - GRIP))
            big = big.rotate(-(deg + 90), Image.NEAREST, center=(400, 400))
            cell = big.crop((400 - x - 20, 400 - y - 50, 720 - x - 20, 720 - y - 50))
            cell.alpha_composite(rgba(s[0], n), (20, 50))
            out.alpha_composite(cell, (i * 320, j * 320))
        d.text((4, j * 320 + 4), anim, fill="white")
        d.line((0, j * 320 + 50 + GROUND, out.width, j * 320 + 50 + GROUND), fill=(120, 130, 150, 255))
    out.save(path)


if __name__ == "__main__":
    make_march()
    make_brace()
    specks()
    rows = anims()
    if "--sheet" in sys.argv:
        contact(sys.argv[sys.argv.index("--sheet") + 1], rows)
    # As text, first in the manifest, which is laid out by hand (hag_clips.py does the same).
    e = entry(rows)
    text = MANIFEST.read_text(encoding="utf-8")
    text = re.sub(r'\n "bark_captain": .*?\n  }},', "", text, flags=re.S)
    lines = ",\n".join(f"   {json.dumps(k)}: {json.dumps(v)}" for k, v in e.pop("animations").items())
    text = "{" + f'\n "bark_captain": {json.dumps(e)[:-1]}, "animations": {{\n{lines}\n  }}}},' + text[1:]
    MANIFEST.write_text(text, encoding="utf-8", newline="")
    json.loads(text)
