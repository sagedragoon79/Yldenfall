#!/usr/bin/env python3
"""Readies the Drowned Warden's PixelLab clips for the importer (design bible 8.10): writes his entry
in art/autosprite/manifest.json. In every clip that swings the trident his fist is empty: the game
turns the trident (tools/art/warden_cut.py) at that fist, behind his body, so HANDS marks on each
source frame where the shaft passes through it and which way the tines point (0 forward, 90 down).
Run from the repository's root, then pixellab_sheets.py and castgen.py:
python3 tools/art/warden_clips.py [--sheet OUT.png]   (a contact sheet with the trident in place)"""
import json
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

CLIPS = Path("art/pixellab/bosses/drowned_warden/clips")
MANIFEST = Path("art/autosprite/manifest.json")
# The column of his soles' middle on every clip's canvas, and the trident's shaft on its own.
MID, SHAFT = 110, 179
# animation: (clip, source frames, fps, loop, {frame: [x, y, tines' angle]}, slide). `slide` moves the
# trident along itself through his grip, in world pixels. The thrust's angle is the game's own aim. The
# script borrows poses across states (DrownedWarden.pose), so no frame is on the sheet twice.
ANIMS = {
    "front": ("front", [0, 1, 2, 3, 4, 5, 6, 8], 5.5, False),
    "turn": ("turn", [1, 2, 3], 14, False),
    "wade": ("wade", [1, 2, 3, 4, 5, 6, 7, 8], 7, True),
    "thrust_tell": ("thrust", [1, 2, 3, 4], 12, False, {1: [158, 107, -60], 2: [141, 93, -30], 3: [134, 86, 0], 4: [134, 85, 0]}),
    "thrust": ("thrust2", [1, 2], 5, False, {1: [235, 104, 0], 2: [219, 105, 0]}),
    "wave_tell": ("raise", [1, 2, 3, 4, 5, 6], 12, False,
                  {1: [182, 134, -90], 2: [182, 109, -92], 3: [177, 88, -95], 4: [172, 73, -98], 5: [171, 63, -100], 6: [171, 58, -100]}),
    "wave": ("wave", [10, 11, 12], 10, False, {10: [197, 181, -25], 11: [195, 180, -20], 12: [195, 180, -18]}),
    "undertow_tell": ("undertow", [1, 4], 6, False, {1: [168, 131, -85], 4: [198, 142, -72]}),
    "undertow": ("undertow", [5, 6, 7, 8], 8, True, {5: [198, 142, -70], 6: [198, 142, -70], 7: [199, 141, -70], 8: [198, 141, -70]}),
    "slam_tell": ("slam", [1, 2, 3], 10, False, {1: [186, 84, -10], 2: [172, 41, 60], 3: [167, 38, 88]}),
    "slam": ("slam", [4, 6], 14, False, {4: [183, 233, 90], 6: [182, 235, 90]}, -44),
    "exposed": ("exposed", [2, 3, 4, 5, 6, 5, 4, 3], 6, True,
                {2: [191, 139, -58], 3: [189, 139, -58], 4: [192, 139, -56], 5: [191, 137, -54], 6: [191, 136, -52]}),
    "staggered": ("stagger", [1, 2, 3, 4, 5, 6, 7, 8], 8, False,
                  {1: [167, 129, -110], 2: [156, 146, -120], 3: [160, 184, -85], 4: [169, 208, -52], 5: [175, 208, -44],
                   6: [173, 208, -42], 7: [170, 208, -42], 8: [169, 208, -42]}),
    "roar": ("roar", [1, 2, 3, 4, 5, 6, 7, 8], 9, False,
             {1: [174, 142, -90], 2: [170, 136, -92], 3: [200, 159, -72], 4: [197, 157, -74], 5: [198, 158, -72], 6: [198, 158, -74],
              7: [196, 156, -72], 8: [198, 158, -74]}),
    "death": ("death_dark", [2, 3, 4, 5, 6, 7, 9, 12], 5, False,
              {2: [178, 148, -88], 3: [182, 146, -80], 4: [188, 152, -70], 5: [185, 222, -35], 6: [178, 235, -12], 7: [176, 236, -4],
               9: [176, 236, 0], 12: [176, 236, 0]}),
    "trident": ("trident", [0], 1, False),
}
# How bright his lamp still is in each frame of his death: the generator put out his eyes and left it lit.
LAMP = {6: 0.75, 7: 0.55, 8: 0.45, 9: 0.35, 10: 0.3, 11: 0.25, 12: 0.2}


def darken_lamp():
    (CLIPS / "death_dark").mkdir(exist_ok=True)
    for n in range(13):
        a = np.array(Image.open(CLIPS / "death" / f"{n:02d}.png").convert("RGBA"))
        r, g, b = (a[..., i].astype(int) for i in range(3))
        k = LAMP.get(n, 1.0)
        # The lamp's own cyan, and the white glint at its heart.
        lit = (a[..., 3] > 0) & (b > 110) & (b >= g - 12) & (b - r > 60)
        for _ in range(3):
            near = lit.copy()
            near[1:] |= lit[:-1]
            near[:-1] |= lit[1:]
            near[:, 1:] |= lit[:, :-1]
            near[:, :-1] |= lit[:, 1:]
            lit |= near & (a[..., 3] > 0) & (a[..., :3].min(-1) > 150) & (b > 190)
        dark = np.array([22, 52, 58])
        a[lit, :3] = (a[lit, :3] * k + dark * (1 - k)).astype(np.uint8)
        Image.fromarray(a).save(CLIPS / "death_dark" / f"{n:02d}.png")


# The wave's wind-up (bible 12.231). In the clip both his fists come up before his helm and hide his
# face, so his arms, shoulder and helm were one lump for half the tell. "raise" is cut from the
# clip's own frames: he keeps the body of frame 2, his face clear and his near fist clenched at his
# chest, and only the arm with the trident goes up, behind him. FAR is that arm in a frame, BODY_OUT
# where it hung in frame 2; RAISE is {frame: (the frame its arm is from, how far that is moved,
# how far his chest is drawn up)}, all in the clip's pixels.
BODY = 2
BODY_OUT = [(157, 90), (157, 107), (160, 111), (161, 120), (161, 138), (158, 143), (154, 146), (154, 152), (205, 152), (205, 90)]
FAR = {3: [(161, 70), (161, 90), (161, 100), (156, 108), (148, 114), (148, 126), (151, 134), (151, 142), (205, 142), (205, 70)],
       5: [(145, 45), (145, 69), (148, 72), (146, 80), (143, 88), (140, 94), (140, 97), (145, 106), (146, 126), (200, 126), (200, 45)]}
RAISE = {3: (3, (2, 0), 0), 4: (5, (8, 7), 1), 5: (5, (8, -3), 2), 6: (5, (8, -8), 3)}
# The row of his belly that is drawn out as his chest comes up.
BELLY = 158


def cut(im, poly, keep):
    """`im` with only what is inside `poly` (keep), or without it."""
    m = Image.new("L", im.size)
    ImageDraw.Draw(m).polygon(poly, fill=255)
    a = np.array(im)
    a[(np.array(m) > 0) != keep] = 0
    return Image.fromarray(a)


def raise_arm():
    (CLIPS / "raise").mkdir(exist_ok=True)
    wave = [Image.open(CLIPS / "wave" / f"{n:02d}.png").convert("RGBA") for n in range(7)]
    body = cut(wave[BODY], BODY_OUT, False)
    for n in range(7):
        im = wave[n]
        if n in RAISE:
            src, (dx, dy), up = RAISE[n]
            im = Image.new("RGBA", body.size)
            im.alpha_composite(cut(wave[src], FAR[src], True).transform(im.size, Image.AFFINE, (1, 0, -dx, 0, 1, -dy)))
            chest = Image.new("RGBA", body.size)
            chest.paste(body.crop((0, BELLY, body.width, body.height)), (0, BELLY))
            for y in range(up):
                chest.paste(body.crop((0, BELLY, body.width, BELLY + 1)), (0, BELLY - 1 - y))
            chest.paste(body.crop((0, up, body.width, BELLY)), (0, 0))
            im.alpha_composite(chest)
        im.save(CLIPS / "raise" / f"{n:02d}.png")


def entry():
    out = {}
    for anim, spec in ANIMS.items():
        clip, pick, fps, loop = spec[:4]
        n = len(list((CLIPS / clip).glob("*.png")))
        row = {"file": clip + ".png", "frame_size": 256, "columns": n, "count": n, "pick": sorted(set(pick), key=pick.index), "fps": fps,
               "loop": loop, "feet_x": SHAFT if anim == "trident" else MID, "anchor": "ground" if anim == "trident" else "fixed"}
        if len(row["pick"]) < len(pick):
            row["seq"] = [row["pick"].index(p) for p in pick]
        if len(spec) > 4:
            row["hands"] = [spec[4].get(i, 0) for i in range(n)]
        if len(spec) > 5:
            row["meta"] = {"slide": spec[5]}
        row["pixellab"] = "animate_image_pixminimax from the polished base (art/pixellab-ledger.csv)"
        out[anim] = row
    b = Image.open(CLIPS / "wade" / "01.png").convert("RGBA").getbbox()  # the trident too, as the importer measures it
    return {"dir": "../pixellab/sheets/drowned_warden", "colors": 72, "density": 2, "ramps": [], "min_island": 90,
            "own_meta": True, "height": (b[3] - b[1]) / 2, "reference": "wade", "animations": out}


def contact(path):
    """Every picked frame at sheet size, the trident turned at the marked fist behind him."""
    tri = Image.open(CLIPS / "trident" / "00.png").convert("RGBA")
    rows = [(a, s) for a, s in ANIMS.items() if len(s) > 4]
    out = Image.new("RGBA", (8 * 300, len(rows) * 330), (60, 70, 90, 255))
    for j, (anim, s) in enumerate(rows):
        for i, n in enumerate(s[1]):
            x, y, deg = s[4][n]
            slide = (s[5] if len(s) > 5 else 0) * 2
            big = Image.new("RGBA", (600, 600))
            big.paste(tri, (300 - SHAFT, 300 - 149 - slide))
            big = big.rotate(-(deg + 90), Image.NEAREST, center=(300, 300))
            cell = Image.new("RGBA", (300, 330))
            cell.alpha_composite(big.crop((300 - x - 20, 300 - y - 60, 600 - x - 20, 630 - y - 60)))
            cell.alpha_composite(Image.open(CLIPS / s[0] / f"{n:02d}.png").convert("RGBA"), (20, 60))
            out.alpha_composite(cell, (i * 300, j * 330))
    out.save(path)


if __name__ == "__main__":
    darken_lamp()
    raise_arm()
    if "--sheet" in sys.argv:
        contact(sys.argv[sys.argv.index("--sheet") + 1])
    # The manifest is laid out by hand, so his entry is written as text, first in it: Thane
    # Vorrund's script rewrites everything from his own entry to the end.
    text = MANIFEST.read_text(encoding="utf-8")
    text = re.sub(r'\n "drowned_warden": .*?\n  }},', "", text, flags=re.S)
    e = entry()
    rows = ",\n".join(f"   {json.dumps(k)}: {json.dumps(v)}" for k, v in e.pop("animations").items())
    text = "{" + f'\n "drowned_warden": {json.dumps(e)[:-1]}, "animations": {{\n{rows}\n  }}}},' + text[1:]
    MANIFEST.write_text(text, encoding="utf-8", newline="")
    json.loads(text)
