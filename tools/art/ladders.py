#!/usr/bin/env python3
"""Packs the painted ladders (design bible 6.11 and 12.253).

Each style is one PixelLab picture of five rungs (art/pixellab/scenery/ladders/<style>/base.png), at
the hero's 2x density. Its rungs are set exactly PITCH apart, so the hero's hands always close on
one, and it is cut into three pieces, stacked in one column of the sheet:

  the posts, TOP rows: the rails standing above the plank, with no rungs, to hold while stepping off
  the run, four rungs: it repeats down the ladder, and is one full cycle of the climb
  the foot, FOOT rows: the rails' cut ends, for a ladder that hangs in the air

Usage: python3 tools/art/ladders.py [--sheet OUT.png]
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from great_bud import onto, ramps

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "art" / "pixellab" / "scenery" / "ladders"
OUT = ROOT / "assets" / "scenery" / "ladders.png"
WIDTH = 76                      # a style's column in the sheet, the ladder in its middle
PITCH = 24                      # rows from one rung to the next: 12 world pixels
RUNGS = 4
TOP, FOOT = 56, 12
LEAD = 6                        # rows of bare rail over a rung's own top
# "rungs": the first row of each rung. "in": the columns between the rails, kept clear in the posts.
# "narrow": columns cut out (the dwarves' ladder is painted too wide for its hands).
STYLES = {
    "wood": {"rungs": (15, 37, 60, 82, 104), "in": (48, 80), "ramps": ("night", "bark", "umber", "stone")},
    "weathered": {"rungs": (17, 39, 61, 83, 106), "in": (49, 80), "ramps": ("night", "stone", "slate", "umber")},
    "iron": {"rungs": (18, 39, 60, 80, 101), "in": (45, 83), "ramps": ("night", "umber", "stone", "slate"), "bare": True,
             "narrow": ((27, 34), (56, 63), (66, 73), (93, 100))},
    "grown": {"rungs": (18, 41, 63, 86, 108), "in": (46, 82), "ramps": ("night", "bark", "umber", "leaf", "moss")},
}


def spaced(art, rungs):
    """The four spans between the rungs, each made PITCH rows by doubling (or dropping) bare-rail rows."""
    out = []
    for a, b in zip(rungs, rungs[1:]):
        rows = list(range(a - LEAD, b - LEAD))
        bare = a + 13 - (a - LEAD)              # a row under the rung, where the rail is plain
        while len(rows) < PITCH:
            rows.insert(bare, rows[bare])
        while len(rows) > PITCH:
            del rows[bare]
        out.append(art[rows])
    return out


def column(name):
    spec = STYLES[name]
    art = np.array(Image.open(SRC / name / "base.png").convert("RGBA"))
    solid = art[..., 3] > 127
    art[~solid] = 0
    art[solid, :3] = onto(art[solid][:, :3].astype(float), ramps(spec["ramps"])).astype(np.uint8)
    art[solid, 3] = 255
    spans = spaced(art, spec["rungs"])
    run = np.concatenate(spans)
    # The posts: the rails' own tops, then two spans with the rungs taken out.
    lo, hi = spec["in"]
    head = art[max(spec["rungs"][0] - LEAD - (TOP - 2 * PITCH), 0):spec["rungs"][0] - LEAD]
    posts = np.concatenate([head, spans[0], spans[1]])[-TOP:].copy()
    posts[:, lo:hi] = 0
    if spec.get("bare"):                        # no empty brackets: the plain rail between two rungs
        plain = spans[0][20]
        edge = [x for x in range(plain.shape[0]) if plain[x, 3] == 0]
        posts[:, [x for x in edge if lo - 8 <= x < hi + 8]] = 0
    last = spec["rungs"][-1] + 9
    foot = art[last:min(last + FOOT, len(art) - 2)].copy()
    foot[:, lo:hi] = 0
    foot = np.concatenate([foot, np.zeros((FOOT - len(foot),) + foot.shape[1:], np.uint8)])
    whole = np.concatenate([np.zeros((TOP - len(posts),) + posts.shape[1:], np.uint8), posts, run, foot])
    keep = np.ones(whole.shape[1], bool)
    for a, b in spec.get("narrow", ()):
        keep[a:b] = False
    whole = whole[:, keep]
    # Its rails even about the middle of the column. A leaf that sticks out does not count.
    often = np.nonzero((whole[TOP:TOP + PITCH * RUNGS, :, 3] > 0).mean(0) > 0.5)[0]
    mid = (often.min() + often.max() + 1) // 2
    out = np.zeros((whole.shape[0], WIDTH, 4), np.uint8)
    for x in range(WIDTH):
        at = mid - WIDTH // 2 + x
        if 0 <= at < whole.shape[1]:
            out[:, x] = whole[:, at]
    return out


def main():
    cols = [column(n) for n in STYLES]
    if "--sheet" in sys.argv:
        look = Image.new("RGBA", (WIDTH * len(cols), TOP + PITCH * RUNGS * 2 + FOOT), (52, 58, 70, 255))
        for i, c in enumerate(cols):
            run = c[TOP:TOP + PITCH * RUNGS]
            im = Image.fromarray(np.concatenate([c[:TOP], run, run, c[TOP + PITCH * RUNGS:]]))
            look.alpha_composite(im, (WIDTH * i, 0))
        look.resize((look.width * 3, look.height * 3), Image.Resampling.NEAREST).save(sys.argv[sys.argv.index("--sheet") + 1])
        return
    Image.fromarray(np.concatenate(cols, 1)).save(OUT, optimize=True)
    print(OUT, (WIDTH * len(cols), cols[0].shape[0]))


if __name__ == "__main__":
    main()
