#!/usr/bin/env python3
"""Packs the painted townspeople (design bible 12.255).

A person in art/pixellab/people/<id>/ (f00.png on, one idle loop at the hero's 2x density,
144x160 a frame) takes the place of the one townsfolk.py draws in code, which leaves them
alone. They are made in PixelLab with the hero as the style image, four takes to a call,
and the kept take is animated back to its own first frame.

Usage: python3 tools/art/people_paint.py [--sheet OUT.png]
"""
import json
import sys
from pathlib import Path

from PIL import Image

from pixellab_objects import OUT, PAD, ROOT, limit_palette

SRC = ROOT / "art" / "pixellab" / "people"
DENSITY = 2
FPS = 5
# Rows taken out of a boot or a plain skirt, for someone a hair too tall for a door in their town.
SHORTER = {"lampwick_cartographer": (128, 132), "lampwick_keymaster": (134,), "lampwick_widow": (118,)}


def painted():
    """The ids of everyone who has a painting."""
    return sorted(d.name for d in SRC.iterdir() if (d / "f00.png").exists()) if SRC.exists() else []


def rhythm(npc_id, n):
    """The loop once, then a rest, starting at each person's own time."""
    seq = list(range(n)) + [0] * 5
    k = sum(ord(c) for c in npc_id) % len(seq)
    return seq[k:] + seq[:k]


def without(im, rows):
    """`im` with `rows` cut out and what stood over them let down."""
    for row in sorted(rows):
        top = im.crop((0, 0, im.width, row))
        im.paste((0, 0, 0, 0), (0, 0, im.width, row + 1))
        im.paste(top, (0, 1))
    return im


def pack(npc_id):
    frames = [without(Image.open(f).convert("RGBA"), SHORTER.get(npc_id, ())) for f in sorted((SRC / npc_id).glob("f*.png"))]
    boxes = [f.getbbox() for f in frames]
    mid = frames[0].width // 2
    half = max(max(mid - b[0], b[2] - mid) for b in boxes) + PAD
    top, ground = min(b[1] for b in boxes) - PAD, boxes[0][3]
    cell = (half * 2, ground - top + PAD)
    sheet = Image.new("RGBA", (cell[0] * len(frames), cell[1]))
    for i, f in enumerate(frames):
        sheet.paste(f.crop((mid - half, top, mid + half, top + cell[1])), (i * cell[0], 0))
    sheet = limit_palette(sheet)
    mask = Image.new("RGBA", sheet.size)
    mask.paste((255, 255, 255, 255), mask=sheet.getchannel("A"))
    manifest = {
        "cell": list(cell), "origin": [half, ground - top], "columns": len(frames), "density": DENSITY, "own_palette": True,
        "animations": {"idle": {"row": 0, "frames": [{} for _ in frames], "seq": rhythm(npc_id, len(frames)), "fps": FPS, "loop": True}},
    }
    sheet.save(OUT / f"npc_{npc_id}.png")
    mask.save(OUT / f"npc_{npc_id}_mask.png")
    with open(OUT / f"npc_{npc_id}.json", "w", newline="\n") as f:
        f.write(json.dumps(manifest, indent=1) + "\n")
    print(f"npc_{npc_id}: {cell[0] / 2} x {cell[1] / 2} px in the world, {len(frames)} frames")
    return sheet


def main():
    sheets = [pack(n) for n in painted()]
    if "--sheet" in sys.argv:
        out = Image.new("RGBA", (max(s.width for s in sheets), sum(s.height for s in sheets)), (74, 72, 92, 255))
        y = 0
        for s in sheets:
            out.alpha_composite(s, (0, y))
            y += s.height
        out.save(sys.argv[sys.argv.index("--sheet") + 1])


if __name__ == "__main__":
    main()
