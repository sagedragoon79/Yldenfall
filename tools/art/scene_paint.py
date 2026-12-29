#!/usr/bin/env python3
"""Asks PixelLab for a large landmark or backdrop, painted over a flat blockout on a key (bible 12.251).

A blockout at the final size, on a flat key, with the background kept, holds a picture's size and
where its floors are; words alone do not. 25 generations a picture.

Usage: python3 tools/art/scene_paint.py --sheet OUT.png        draw the blockouts, spend nothing
       python3 tools/art/scene_paint.py --paint NAME [NAME...]  paint into art/pixellab/scenery/<name>/paint/
Copy the take you keep to art/pixellab/scenery/<name>/base.png and run that picture's own script.
"""
import base64
import io
import json
import math
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
KEY = (255, 0, 255, 255)
KEYED = (" Everything outside it is one perfectly flat pure magenta (#ff00ff) background, with no ground, no sky, no shadow and no glow on it.")
STYLE = (" Highly detailed pixel art, crisp one-pixel detail, selective dark outline, muted natural colours, light from the upper left, "
         "dark fantasy side-scroller, seen strictly from the side, flat orthographic view, no perspective. No people, no text.")


def mill():
    """The great mill of the Windward Climb. Its three floors are the room's own (great_mill.gd)."""
    im = Image.new("RGBA", (464, 576), KEY)
    d = ImageDraw.Draw(im)
    trunk, wood, silk, pane, door = (96, 74, 58, 255), (140, 104, 70, 255), (206, 200, 170, 255), (240, 190, 80, 255), (60, 44, 38, 255)
    d.polygon([(200, 60), (420, 60), (404, 300), (420, 470), (462, 575), (130, 575), (196, 470), (214, 300)], fill=trunk)
    hub = (186, 192)
    for a in (22, 112, 202, 292):
        u, v = math.cos(math.radians(a)), math.sin(math.radians(a))
        leaf = [(0, 0), (60, -30), (120, -36), (168, 0), (120, 14), (60, 10)]
        d.polygon([(hub[0] + x * u - y * v, hub[1] + x * v + y * u) for x, y in leaf], fill=silk)
        d.line([hub, (hub[0] + 176 * u, hub[1] + 176 * v)], fill=wood, width=8)
    d.ellipse((hub[0] - 24, hub[1] - 24, hub[0] + 24, hub[1] + 24), fill=wood)
    for x0, x1, y in ((24, 184, 376), (216, 440, 248), (280, 440, 24)):
        d.rectangle((x0, y, x1, y + 12), fill=wood)
    d.polygon([(130, 388), (200, 388), (200, 460)], fill=wood)
    d.rounded_rectangle((286, 290, 342, 364), 26, fill=pane)
    d.rounded_rectangle((270, 436, 344, 575), 34, fill=door)
    return im


def crowns():
    """The Boughs' ridge layer: the crowns of far great trees, three planes of them. Its two ends match."""
    im = Image.new("RGBA", (688, 384), KEY)
    d = ImageDraw.Draw(im)
    wide = 640
    planes = (((128, 164, 150, 255), 190, ((70, 40, 120, 74), (300, 14, 150, 90), (520, 60, 110, 66))),
              ((74, 116, 88, 255), 268, ((180, 150, 130, 70), (420, 128, 120, 80), (610, 170, 100, 60))),
              ((34, 62, 48, 255), 340, ((60, 262, 120, 60), (310, 250, 140, 66), (520, 274, 110, 56))))
    for col, foot, domes in planes:
        for cx, top, half, high in domes:
            for off in (-wide, 0, wide):
                x = cx + off
                d.ellipse((x - half, top, x + half, top + high * 2), fill=col)
                d.polygon([(x - 13, top + high), (x + 13, top + high), (x + 26, 384), (x - 26, 384)], fill=col)
        for off in range(0, 688, 4):
            d.rectangle((off, foot + 8 * math.sin(off * math.tau / 320), off + 4, 384), fill=col)
    return im


SPECS = {
    "great_mill": (mill,
        "An enormous ancient elven windmill grown from a living tree, painted exactly over the blockout, filling the canvas. "
        "Its tower is the hollow trunk of a great dead tree with deep ridged umber bark, wide roots flaring at the level base and green moss on them. "
        "On its left front stands one huge windmill wheel of four long leaf-shaped sails on wooden spars, joined at a carved round wooden hub. "
        "The sails are pale cream leaf-silk stretched on fine ribs like the veins of a leaf. They are weathered and torn: one is almost bare ribs, and ragged strips of silk hang from the others. "
        "Three straight level wooden plank balconies are exactly where the three brown bars are, each with short carved brackets under it and nothing standing on it. "
        "One arched window in the trunk glows warm amber. At the foot is one dark round-topped doorway." + KEYED + STYLE,
        "blockout at final size on a flat magenta key: keep the exact size and position of the trunk (dark brown), the four sails (cream), the three level balconies (light brown bars), the window (yellow) and the doorway (darkest), and paint the finished windmill over it"),
    "great_crowns": (crowns,
        "A misty distant forest of colossal ancient trees, a wide side-scroller parallax layer, painted exactly over the blockout. "
        "Three clearly separate planes, each one flat step of value apart: the farthest crowns are pale misty grey-green, the middle crowns are mid green, the nearest crowns are dark green. "
        "Each great tree has a broad rounded crown built of large grouped clumps of leaves, lit softly along its upper left, with a few thick curved limbs showing under the crown and a massive trunk. "
        "Large calm shapes, few small marks, soft pale mist lying between the planes. The planes run on past the left and the right edge and fill everything down to the bottom edge. "
        "Everything above the crowns is one perfectly flat pure magenta (#ff00ff) background, with no sky and no clouds on it." + STYLE,
        "blockout at final size on a flat magenta key: keep the crowns, the trunks and the three value steps where they are, and paint the finished forest over it"),
}


def request(name):
    make, words, usage = SPECS[name]
    picture = make()
    png = io.BytesIO()
    picture.save(png, "PNG")
    dims = {"width": picture.width, "height": picture.height}
    ref = {"image": {"type": "base64", "base64": base64.b64encode(png.getvalue()).decode(), "format": "png"}, "size": dims, "usage_description": usage}
    return {"description": words, "image_size": dims, "no_background": False, "reference_images": [ref]}


def main():
    if "--sheet" in sys.argv:
        pics = [make() for make, _, _ in SPECS.values()]
        out = Image.new("RGBA", (sum(p.width + 8 for p in pics), max(p.height for p in pics)), (60, 60, 80, 255))
        x = 0
        for p in pics:
            out.alpha_composite(p, (x, 0))
            x += p.width + 8
        out.save(sys.argv[sys.argv.index("--sheet") + 1])
    elif "--paint" in sys.argv:
        jobs = []
        for n in sys.argv[sys.argv.index("--paint") + 1:]:
            f = Path(tempfile.mkdtemp()) / "request.json"
            f.write_text(json.dumps(request(n)))
            jobs.append((n, subprocess.Popen([sys.executable, str(HERE / "pixellab.py"), "post", "generate-image-v2", str(f), f"scenery/{n}/paint",
                f"The Windward Climb, {n}, over a blockout on a magenta key. Subscription generations"])))
        for n, j in jobs:
            print(n, "ok" if j.wait() == 0 else "FAILED")
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
