#!/usr/bin/env python3
"""Readies the Clockwork Alpha's PixelLab clips for the importer (design bible 8, pass 819): stands every frame on
the ground line, clears the splinters and the knob the generator drew, puts his eyes out as he runs down, and
writes his entry in art/autosprite/manifest.json. His key is cut from every clip (tools/art/alpha_cut.py): the game
turns it, so each frame marks the socket on his back and the way the key stands in it (-90 up, less leaning back).
Run from the repository's root, then pixellab_sheets.py and castgen.py, both with --only=clockwork_alpha:
python3 tools/art/alpha_clips.py [--sheet OUT.png]   (every picked frame, the key in place)"""
import json
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

CLIPS = Path("art/pixellab/bosses/clockwork_alpha/clips")
MANIFEST = Path("art/autosprite/manifest.json")
# The column under the middle of him as he stands, and the ground line, on every clip's canvas; the key's shaft
# and its foot on its own.
MID, GROUND, SHAFT, FOOT = 120, 250, 128, 199
# The socket on each frame of a generated clip, from its first: [column, row, lean]. 0 where he lies on the key.
SOCKETS = {
    "idle": [[111, 137, 0], [113, 137, 0], [114, 137, 0], [115, 137, 0], [115, 137, 0], [113, 137, 0], [112, 137, 0], [111, 137, 0]],
    "trot": [[111, 136, 0], [112, 136, 0], [111, 136, 0], [111, 137, 0], [111, 138, 0], [111, 138, 0], [111, 138, 0],
             [112, 137, 0], [112, 136, 0], [112, 136, 0], [111, 137, 0], [111, 138, 0], [111, 138, 0], [111, 137, 0]],
    "crouch": [[109, 140, 0], [105, 145, 0], [104, 148, 0], [104, 148, 0], [104, 147, 0], [104, 149, 0], [104, 148, 0], [104, 147, 0]],
    "leap": [[89, 128, -35], [104, 102, -22], [111, 90, -15], [116, 82, -8], [118, 80, -4], [120, 80, 0],
             [121, 80, 0], [123, 81, 0], [124, 84, 0], [125, 88, 2], [127, 92, 5], [129, 99, 10]],
    "brace": [[108, 135, 0], [106, 134, 0], [109, 135, 0], [111, 135, 0], [109, 135, 0], [107, 134, 0],
              [105, 134, 0], [103, 133, 0], [102, 133, 0], [106, 134, 0], [108, 134, 0], [106, 134, 0]],
    "gallop": [[112, 136, 0], [115, 130, 0], [114, 131, 0], [115, 137, 0], [119, 139, 0], [118, 136, 0], [116, 131, 0],
               [114, 130, 0], [114, 134, 0], [117, 139, 0], [120, 139, 0], [117, 133, 0], [115, 130, 0]],
    "howl": [[108, 136, -16]] * 8,
    "stun": [[105, 135, 0], [106, 141, 0], [110, 143, 0], [112, 143, 0], [114, 142, 0], [114, 142, 0],
             [113, 142, 0], [113, 142, 0], [113, 142, 0], [113, 142, 0], [113, 142, 0], [113, 142, 0]],
    "flip": [[108, 136, -5], [85, 124, -40], [79, 102, -45], [76, 111, -45]] + [0] * 12,
    "death": [[113, 137, 3], [110, 138, 3], [108, 137, 5], [109, 149, 8], [110, 169, 8], [107, 181, 5],
              [106, 182, 3], [106, 183, 3], [106, 183, 3], [106, 184, 3], [106, 184, 3], [106, 184, 3]],
    "front": [[118, 132, 0], [119, 132, 0], [121, 133, 0], [120, 133, 0], [119, 132, 0], [117, 132, 0], [116, 132, 0], [116, 132, 0]],
    "turn": [[113, 135, 0], [111, 137, 0], [111, 137, 0], [111, 137, 0]],
}
# How he comes down from a leap: his front paws, his weight, and up again.
LAND = [("leap", 12), ("crouch", 3), ("crouch", 5), ("crouch", 4), ("crouch", 2), ("crouch", 1)]
# From this frame of the death his spring is spent, and his eyes are out.
SPENT = 9
# animation: (packed clip, source frames, fps, loop)
ANIMS = {
    "front": ("front", [1, 2, 3, 4, 5, 6, 7, 8], 7, False),
    "turn": ("turn", [1, 2, 3], 14, False),
    "idle": ("idle", [1, 2, 3, 4, 5, 6, 7, 8], 6, True),
    "walk": ("trot", list(range(1, 15)), 14, True),
    "pounce_tell": ("crouch", [1, 2, 3, 4, 5, 6, 7, 8], 14, False),
    "pounce": ("spring", list(range(1, 13)), 36, False),
    "skid": ("land", list(range(len(LAND))), 11, False),
    "charge_tell": ("brace", list(range(1, 13)), 18, False),
    "charge": ("run", list(range(2, 14)), 16, True),
    "jammed": ("dazed", [1, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12], 7, False),
    "howl_tell": ("howl", [1, 2, 3, 4, 5, 6, 7, 8], 12, False),
    "howl": ("howl", [3, 4, 5, 6, 7, 8], 12, True),
    "flip": ("thrown", [2, 3, 4, 5, 6, 7, 8, 9], 18, False),
    "on_back": ("thrown", [10, 11, 12, 13, 14, 15, 16], 10, True),
    "roll_up": ("thrown", [5, 4, 3, 2, 1], 16, False),
    "death": ("spent", [1, 2, 3, 4, 5, 6, 7, 9, 12], 8, False),
    "key": ("key", list(range(12)), 12, True),
}


def rgba(clip, n):
    return Image.open(CLIPS / clip / f"{n:02d}.png").convert("RGBA")


def main_piece(a):
    """Clears what isn't joined to the biggest piece of the figure."""
    left = a[..., 3] > 0
    best = []
    for y, x in np.argwhere(left):
        if not left[y, x]:
            continue
        left[y, x] = False
        patch, todo = [], [(y, x)]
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
    out = np.zeros_like(a)
    ys, xs = np.array(best).T
    out[ys, xs] = a[ys, xs]
    return out


def no_knob(a, at):
    """The knob on a stem that grew out of the socket as he sinks: cut down to the back's own line beside it."""
    x, y, _ = at
    solid = a[..., 3] > 0
    beside = [int(np.argmax(solid[:, c])) for c in list(range(x - 16, x - 11)) + list(range(x + 12, x + 17)) if solid[:, c].any()]
    line = int(np.median(beside))
    a[:line - 1, x - 11:x + 12] = 0
    return a, [x, line + 2, at[2]]


def eyes_out(a):
    r, g, b = (a[..., i].astype(int) for i in range(3))
    lit = (a[..., 3] > 0) & (r > 110) & (r > g * 2) & (r > b * 2)
    # And the glow about each.
    near = np.zeros_like(lit)
    for y, x in np.argwhere(lit):
        near[y - 2:y + 3, x - 2:x + 3] = True
    lit |= near & (r > 140)
    a[lit, :3] = (a[lit, :3] * [0.28, 0.45, 0.55]).astype(np.uint8)
    return a


def stand(a):
    """His lowest pixel on the ground line, and how far he moved."""
    im = Image.fromarray(a)
    down = GROUND - im.getbbox()[3]
    out = Image.new("RGBA", im.size)
    out.paste(im, (0, down))
    return out, down


def make():
    """Writes the mended clips. Returns the socket on each of their frames."""
    marks = {c: [0] + s for c, s in SOCKETS.items()}
    marks["key"] = [0] * 12
    for new, old in (("spring", "leap"), ("run", "gallop"), ("dazed", "stun"), ("thrown", "flip"), ("spent", "death")):
        (CLIPS / new).mkdir(exist_ok=True)
        marks[new] = [0]
        for n in range(len(SOCKETS[old]) + 1):
            a = np.array(rgba(old, n))
            at = SOCKETS[old][n - 1] if n else 0
            if old in ("stun", "flip"):
                a = main_piece(a)
            if old == "death" and n >= 2:
                a, at = no_knob(a, at)
                if n >= SPENT:
                    a = eyes_out(a)
            # A gallop's own flight is its own: only what hangs in a leap, a fall or a tumble is stood.
            im, down = stand(a) if old != "gallop" else (Image.fromarray(a), 0)
            im.save(CLIPS / new / f"{n:02d}.png")
            if n:
                marks[new].append([at[0], at[1] + down, at[2]] if at else 0)
    (CLIPS / "land").mkdir(exist_ok=True)
    marks["land"] = []
    for i, (clip, n) in enumerate(LAND):
        src = "spring" if clip == "leap" else clip
        rgba(src, n).save(CLIPS / "land" / f"{i:02d}.png")
        marks["land"].append(marks[src][n])
    return marks


def entry(marks):
    out = {}
    for anim, (clip, pick, fps, loop) in ANIMS.items():
        n = len(list((CLIPS / clip).glob("*.png")))
        row = {"file": clip + ".png", "frame_size": 256, "columns": n, "count": n, "pick": pick, "fps": fps, "loop": loop,
               "feet_x": SHAFT if anim == "key" else MID, "anchor": "fixed"}
        at = [marks[clip][i] if i in pick and i < len(marks[clip]) else 0 for i in range(n)]
        if any(at):
            row["hands"] = [[m[0], m[1], m[2] - 90] if m else 0 for m in at]
        row["pixellab"] = "animate_image_pixminimax from the approved base (art/pixellab-ledger.csv)"
        out[anim] = row
    b = rgba("idle", 1).getbbox()
    return {"dir": "../pixellab/sheets/clockwork_alpha", "colors": 64, "density": 2, "ramps": [], "min_island": 30,
            "own_meta": True, "height": (b[3] - b[1]) / 2, "reference": "idle", "animations": out}


def contact(path, marks):
    rows = [(a, s) for a, s in ANIMS.items() if a != "key"]
    out = Image.new("RGBA", (14 * 256, len(rows) * 256), (60, 70, 90, 255))
    d = ImageDraw.Draw(out)
    for j, (anim, (clip, pick, _, _)) in enumerate(rows):
        for i, n in enumerate(pick):
            cell = Image.new("RGBA", (256, 256))
            m = marks[clip][n]
            if m:
                key = rgba("key", i % 12).rotate(-m[2], Image.NEAREST, center=(SHAFT, FOOT))
                big = Image.new("RGBA", (768, 768))
                big.paste(key, (256 + m[0] - SHAFT, 256 + m[1] - FOOT))
                cell = big.crop((256, 256, 512, 512))
            cell.alpha_composite(rgba(clip, n))
            out.alpha_composite(cell, (i * 256, j * 256))
        d.text((4, j * 256 + 4), anim, fill="white")
        d.line((0, j * 256 + GROUND, out.width, j * 256 + GROUND), fill=(120, 130, 150, 255))
    out.save(path)


if __name__ == "__main__":
    marks = make()
    if "--sheet" in sys.argv:
        contact(sys.argv[sys.argv.index("--sheet") + 1], marks)
    # As text, first in the manifest, which is laid out by hand (hag_clips.py does the same).
    e = entry(marks)
    text = MANIFEST.read_text(encoding="utf-8")
    text = re.sub(r'\n "clockwork_alpha": .*?\n  }},', "", text, flags=re.S)
    lines = ",\n".join(f"   {json.dumps(k)}: {json.dumps(v)}" for k, v in e.pop("animations").items())
    text = "{" + f'\n "clockwork_alpha": {json.dumps(e)[:-1]}, "animations": {{\n{lines}\n  }}}},' + text[1:]
    MANIFEST.write_text(text, encoding="utf-8", newline="")
    json.loads(text)
