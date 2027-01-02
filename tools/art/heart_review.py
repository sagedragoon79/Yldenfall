#!/usr/bin/env python3
"""The review picture for a larger Everbloom heart with a face (design bible 12.302), for Sean to approve.

The base at 1x and 4x, in the room beside the hero at the game's own scale, and the heart that is in the game now.

Usage: python3 tools/art/heart_review.py FLOAT.png OUT.png
FLOAT.png is a capture of the heart's room with the heart in the air (the workbench's `--when=state:gather`).
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

from base_review import BG, DIM, INK, PANEL, font
from core_review import keyed

BASE = Path(__file__).resolve().parents[2] / "art" / "pixellab" / "bosses" / "everbloom_heart" / "face" / "2" / "00.png"
VIEW = (560, 260, 1160, 900)      # the heart and the hero in the capture


def main():
    room = Image.open(sys.argv[1]).convert("RGBA").crop(VIEW)
    base = keyed(Image.open(BASE))
    out = Image.new("RGBA", (16 * 4 + 600 + 340 + 1024, 1140), BG)
    d = ImageDraw.Draw(out)
    d.text((16, 10), "The Everbloom's heart: a larger body with a face, for your OK. Nothing is animated until you approve it.", font=font(17), fill=INK)
    d.text((16, 34), "Left: the heart in the game now, the eye torn loose, beside the hero. Middle: the base at 1x on the same scale. Right: 4x. Its side vessels would be torn off to points.", font=font(13), fill=DIM)
    out.paste(room, (16, 70))
    d.rectangle((632, 70, 971, 709), fill=PANEL)
    out.alpha_composite(base, (632 + (340 - base.width) // 2, 200))
    d.rectangle((988, 70, 988 + 1023, 70 + 1023), fill=PANEL)
    out.alpha_composite(base.resize((base.width * 4, base.height * 4), Image.NEAREST), (988, 70))
    out.convert("RGB").save(sys.argv[2])


if __name__ == "__main__":
    main()
