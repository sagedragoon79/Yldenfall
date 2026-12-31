#!/usr/bin/env python3
"""The review picture for the Everbloom's core (design bible 12.277): two bases for Sean to choose from.

Each is laid at the game's own scale where the core hangs, in a captured frame of the Veins, and at 3x.
The core has no side view and never turns, so there is no profile to show.

Usage: python3 tools/art/core_review.py FRAME.png OUT.png
FRAME.png is the workbench's fights/core-beam-tell.png (two canvas pixels to a world pixel).
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

from base_review import BG, DIM, INK, PANEL, font

ROOT = Path(__file__).resolve().parents[2]
BASES = ROOT / "art" / "pixellab" / "bosses" / "everbloom_core"
CORE = (318, 206)                 # the middle of the core in the frame
STALK_AT = (126, 128)             # the stalk's picture in the frame, its top on the vault
VIEW = (90, 100, 830, 460)
OPTIONS = (("A: the eye", "base_eye"), ("B: the seed", "base_seed"))


def keyed(im):
    """The picture off its green key, with the green its edges were stained by taken out."""
    px = np.array(im.convert("RGBA"))
    r, g, b = (px[..., i].astype(int) for i in range(3))
    out = (g > 150) & (g - np.maximum(r, b) > 60)
    px[..., 1] = np.where(~out & (g > np.maximum(r, b) + 8), np.maximum(r, b), g)
    px[out] = 0
    return Image.fromarray(px)


def hung(frame, base):
    """The base in place of the core that hangs there now, its vessels behind the stalk's two limbs."""
    out = frame.copy()
    x0, x1 = CORE[0] - 104, CORE[0] + 104
    clear = frame.crop((x0, 262, x1, 264)).resize((x1 - x0, 252 - 140), Image.NEAREST)
    out.paste(clear, (x0, 140))
    out.alpha_composite(base, (CORE[0] - base.width // 2, CORE[1] - base.height // 2))
    limbs = Image.open(ROOT / "assets" / "scenery" / "bloom_stalk.png").convert("RGBA").crop((0, 0, 384, 520))
    keep = Image.new("L", frame.size, 0)
    keep.paste(limbs.getchannel("A").point(lambda a: 255 if a > 127 else 0), STALK_AT)
    ImageDraw.Draw(keep).rectangle((0, 0, frame.width, STALK_AT[1]), fill=255)
    out.paste(frame, (0, 0), keep)
    return out.crop(VIEW)


def main():
    frame = Image.open(sys.argv[1]).convert("RGBA")
    wide = VIEW[2] - VIEW[0]
    out = Image.new("RGBA", (wide * 2 + 48, 1230), BG)
    d = ImageDraw.Draw(out)
    d.text((16, 10), "The Everbloom's core: two bases for approval. No animation until you OK one.", font=font(17), fill=INK)
    d.text((16, 34), "Top: in the Veins at 2x, beside the hero (a mock-up). Below: 3x. The old core is at the bottom right.", font=font(13), fill=DIM)
    for i, (name, folder) in enumerate(OPTIONS):
        x = 16 + i * (wide + 16)
        base = keyed(Image.open(BASES / folder / "00.png"))
        out.paste(hung(frame, base), (x, 60))
        d.text((x, 428), name, font=font(16), fill=INK)
        d.rectangle((x, 454, x + wide - 1, 1214), fill=PANEL)
        big = base.resize((base.width * 3, base.height * 3), Image.NEAREST).crop((110, 0, 850, 720))
        out.alpha_composite(big, (x, 474))
    now = frame.crop((CORE[0] - 104, 140, CORE[0] + 104, 254))
    out.paste(now, (out.width - 16 - now.width, 1214 - now.height))
    out.convert("RGB").save(sys.argv[2])


if __name__ == "__main__":
    main()
