"""Readies Thane Vorrund's PixelLab clips for the importer (design bible 8.7): writes his
entries in art/autosprite/manifest.json, and cuts the axe he drops out of the fall clip, so
the game can lay it on the stones. Run from the repository's root, then pixellab_sheets.py
and castgen.py: python3 tools/art/thane_clips.py"""
import json
from pathlib import Path

import numpy as np
from PIL import Image

CLIPS = Path("art/pixellab/bosses/thane_vorrund/clips")
MANIFEST = Path("art/autosprite/manifest.json")
# The column of his boots' middle on each clip's canvas: the clips with a long reach start
# with him further left, so the axe has room.
MID, LEFT, CRACKED_LEFT = 122, 83, 99
# animation: (clip, source frames, fps, loop, boots' column, anchor). Frames with a painted
# streak are passed over: the game draws its own effects.
KING = {
    "idle": ("idle", [1, 2, 3, 4, 5, 6, 7, 8], 6, True, MID),
    "front": ("intro", [0, 1, 2, 1], 3, True, MID),
    "intro": ("intro", [3, 5, 6, 7, 8, 9, 10, 11], 7, False, MID),
    "turn": ("turn", [1, 2, 3], 16, False, MID),
    "walk": ("walk", [1, 2, 3, 4, 5, 6, 7, 8], 9, True, MID),
    "chop_tell": ("chop", [1, 2, 3, 5], 12, False, LEFT),
    "chop": ("chop", [7, 8, 9], 24, False, LEFT),
    "slam": ("chop", [9, 10, 11, 12], 8, False, LEFT),
    "rise": ("recover", [9, 10, 11, 12], 12, False, LEFT),
    "sweep_tell": ("sweep2", [3, 5, 7, 8], 12, False, LEFT),
    "sweep": ("sweep2", [10, 11, 12], 16, False, LEFT),
    "leap_tell": ("leap_gather", [0, 1, 2, 3, 4], 14, False, MID),
    "leap": ("leap", [8, 9, 10, 11, 12], 12, False, MID, "ground"),
    "stagger": ("stagger", [2, 3, 4, 5, 6, 7, 8], 8, False, MID),
    "summon_tell": ("summon", [5, 6, 7, 8], 12, True, MID),
    "fall": ("fall", [2, 3, 4, 5, 6, 8, 9, 12], 13, False, MID),
    "axe": ("axe", [0], 1, False, 128, "ground"),
    "getup": ("getup", [1, 2, 3, 4, 6, 7], 12, False, MID),
    "possess": ("possess", [2, 4, 6, 7, 8, 9, 10, 11], 7, False, MID),
}
CRACKED = {
    "walk": ("c_walk", [1, 2, 3, 4, 5, 6, 7, 8], 16, True, MID),
    "chop_tell": ("c_chop", [1, 2, 3, 5], 14, False, CRACKED_LEFT),
    "chop": ("c_chop", [9, 10], 16, False, CRACKED_LEFT),
    "slam": ("c_chop", [10, 11, 12], 8, False, CRACKED_LEFT),
    "rise": ("c_rise", [2, 3, 4, 6], 12, False, CRACKED_LEFT),
    "sweep_tell": ("c_sweep", [4, 5, 6, 8], 14, False, CRACKED_LEFT),
    "sweep": ("c_sweep", [10, 11, 12], 16, False, CRACKED_LEFT),
    "burst_tell": ("c_burst", [2, 3, 4, 6], 14, False, MID),
    "burst": ("c_burst", [8, 9, 10, 11, 12], 12, False, MID),
    "wrench": ("c_wrench", [2, 3, 4, 5], 12, False, MID),
    "leap_tell": ("c_leap_gather", [0, 1, 2, 3, 4], 16, False, MID),
    "leap": ("c_leap", [8, 9], 10, False, MID, "ground"),
    "stagger": ("c_stagger", [2, 3, 4, 5, 6, 7, 8], 8, False, MID),
    "death": ("c_death", [1, 2, 4, 7, 8, 10, 11, 12], 7, False, MID),
}


def islands(mask):
    left, out = mask.copy(), []
    for y, x in np.argwhere(mask):
        if not left[y, x]:
            continue
        left[y, x] = False
        stack, part = [(y, x)], []
        while stack:
            b, e = stack.pop()
            part.append((b, e))
            for v in range(max(0, b - 1), min(mask.shape[0], b + 2)):
                for w in range(max(0, e - 1), min(mask.shape[1], e + 2)):
                    if left[v, w]:
                        left[v, w] = False
                        stack.append((v, w))
        out.append(np.array(part))
    return sorted(out, key=len, reverse=True)


def cut_axe():
    """The axe alone, from the frame of the fall where it hangs level."""
    a = np.array(Image.open(CLIPS / "fall" / "05.png").convert("RGBA"))
    axe = islands(a[..., 3] > 127)[1]
    keep = np.zeros(a.shape[:2], bool)
    keep[tuple(axe.T)] = True
    a[~keep] = 0
    # Turned until it rests on its spike and the end of its haft, as it would lie.
    i = Image.fromarray(a).rotate(10, Image.NEAREST)
    b = i.getbbox()
    out = Image.new("RGBA", (256, 256))
    out.paste(i.crop(b), ((256 - b[2] + b[0]) // 2, 252 - b[3] + b[1]))
    (CLIPS / "axe").mkdir(exist_ok=True)
    out.save(CLIPS / "axe" / "00.png")
    # He falls without it: the clip's own flying axe would vanish as he lands.
    for n in range(13):
        f = np.array(Image.open(CLIPS / "fall" / f"{n:02d}.png").convert("RGBA"))
        body = islands(f[..., 3] > 127)[0]
        k = np.zeros(f.shape[:2], bool)
        k[tuple(body.T)] = True
        f[~k] = 0
        (CLIPS / "fall_bare").mkdir(exist_ok=True)
        Image.fromarray(f).save(CLIPS / "fall_bare" / f"{n:02d}.png")


# The leap's deep crouch (bible 12.290), put together from its takes: (take, frame). Frames where a
# streak is painted over him are passed over; the king's second only trails one off the blade.
GATHER = {
    "leap_gather": [("leap_sink_b", 2), ("leap_sink_b", 3), ("leap_sink", 5), ("leap_sink", 6), ("leap_sink", 8)],
    "c_leap_gather": [("c_leap_sink_b", 2), ("c_leap_sink_b", 3), ("c_leap_sink_b", 6), ("c_leap_sink_b", 7), ("c_leap_sink_b", 8)],
}
STREAK_FROM = 210


def gather():
    for clip, frames in GATHER.items():
        (CLIPS / clip).mkdir(exist_ok=True)
        for i, (take, n) in enumerate(frames):
            f = np.array(Image.open(CLIPS / take / f"{n:02d}.png").convert("RGBA"))
            if (take, n) == ("leap_sink_b", 3):
                r, g, b = (f[..., c].astype(int) for c in range(3))
                streak = (r - g > 50) & (b - g > 40)
                streak[:, :STREAK_FROM] = False
                f[streak] = 0
            Image.fromarray(f).save(CLIPS / clip / f"{i:02d}.png")


def entry(name, anims, reference):
    first = anims[reference]
    img = Image.open(CLIPS / first[0] / f"{first[1][0]:02d}.png").convert("RGBA")
    b = img.getbbox()
    out = {}
    for anim, spec in anims.items():
        clip, pick, fps, loop, feet = spec[:5]
        n = len(list((CLIPS / clip).glob("*.png")))
        out[anim] = {"file": clip + ".png", "frame_size": 256, "columns": n, "count": n, "pick": pick, "fps": fps,
                     "loop": loop, "feet_x": feet, "anchor": spec[5] if len(spec) > 5 else "fixed",
                     "pixellab": "animate_image_pixminimax from the polished base (art/pixellab-ledger.csv)"}
    return {"dir": "../pixellab/sheets/" + name, "colors": 72, "density": 2, "ramps": [], "min_island": 90,
            "own_meta": True, "height": (b[3] - b[1]) / 2, "reference": reference, "animations": out}


if __name__ == "__main__":
    cut_axe()
    gather()
    # The manifest is laid out by hand, so his two entries are written as text at its end.
    text = MANIFEST.read_text(encoding="utf-8").rstrip()
    cut = text.find(',\n "thane_vorrund"')
    text = text[:cut] if cut >= 0 else text[:-1].rstrip()
    for name, anims, ref in (("thane_vorrund", KING, "idle"), ("thane_vorrund_cracked", CRACKED, "walk")):
        e = entry(name, anims, ref)
        rows = ",\n".join(f"   {json.dumps(k)}: {json.dumps(v)}" for k, v in e.pop("animations").items())
        text += f',\n {json.dumps(name)}: {json.dumps(e)[:-1]}, "animations": {{\n{rows}\n  }}}}'
    MANIFEST.write_text(text + "\n}\n", encoding="utf-8", newline="")
    json.loads(MANIFEST.read_text(encoding="utf-8"))
