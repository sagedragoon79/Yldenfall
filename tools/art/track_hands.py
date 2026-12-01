#!/usr/bin/env python3
"""Tracks the 128 px hero's sword fist through a clip and writes the points back to the
manifest's "hands" (art/autosprite/manifest.json, sheet "hero128").

The fist is marked by hand on a clip's first picked frame (the anchor). Each later frame
is searched near the previous frame's point for the patch that best matches the anchor's
fist, so the blade the game draws through "hand" follows the arm (Sean, 2026-11-28: "the
weapon in hand doesn't move with all the animations"). The blade angle is kept as marked.

Usage:
    python3 tools/art/track_hands.py idle walk drink        # track, write, print the drift
    python3 tools/art/track_hands.py idle --dry             # print only
    python3 tools/art/track_hands.py hurt --at=106,170 --deg=150  # re-anchor, new blade angle
    python3 tools/art/track_hands.py idle --sheet OUT.png   # contact sheet with the points

Then rerun tools/art/autosprite_import.py (or spritegen.py) to rebuild the sheet.
"""
import argparse
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
MANIFEST = ROOT / "art" / "autosprite" / "manifest.json"
SHEET = "hero128"

## Half the patch, in source pixels: the fist and the end of the forearm (the source is
## drawn at twice the game's detail, so a fist is about 10 px across). A fist alone is too
## plain to tell from a knee or a belt buckle.
HALF = 11
## How far the fist may move between two frames, in source pixels.
REACH = 10


def frames_of(spec, src_dir):
    im = Image.open(src_dir / spec["file"]).convert("RGBA")
    fs, cols = spec["frame_size"], spec["columns"]
    return {k: np.asarray(im.crop(((k % cols) * fs, (k // cols) * fs, (k % cols + 1) * fs, (k // cols + 1) * fs)), dtype=np.float32)
            for k in range(spec["count"])}


def patch(a, x, y):
    return a[y - HALF:y + HALF + 1, x - HALF:x + HALF + 1]


def score(tpl, cand):
    """Mean squared colour difference over the template's opaque pixels; a pixel that is
    opaque in one and clear in the other costs the most."""
    ta, ca = tpl[..., 3] > 0, cand[..., 3] > 0
    both = ta & ca
    miss = (ta ^ ca).sum()
    d = ((tpl[..., :3] - cand[..., :3]) ** 2).sum(-1)
    return (d[both].sum() + miss * 3 * 255.0 ** 2) / max(1, ta.sum())


def track(frames, picks, start):
    """The fist's point on each picked frame, following it from `start` on the first."""
    ref = patch(frames[picks[0]], *start)
    out = {picks[0]: start}
    prev = start
    for k in picks[1:]:
        a = frames[k]
        # Matched against the last frame's fist (it changes little from frame to frame) and
        # the anchor's (so small errors don't pile up), half each.
        last = patch(frames[picks[picks.index(k) - 1]], *prev)
        best, at = None, prev
        for dy in range(-REACH, REACH + 1):
            for dx in range(-REACH, REACH + 1):
                x, y = prev[0] + dx, prev[1] + dy
                c = patch(a, x, y)
                if c.shape != ref.shape:
                    continue
                # A small pull toward the last point keeps a tie from wandering.
                s = 0.5 * score(last, c) + 0.5 * score(ref, c) + 20.0 * (dx * dx + dy * dy)
                if best is None or s < best:
                    best, at = s, (x, y)
        out[k] = at
        prev = at
    return out


def contact(frames, picks, hands, path):
    Z, cw = 3, 96
    sheet = Image.new("RGBA", (cw * Z * len(picks), cw * Z), (40, 40, 60, 255))
    for i, k in enumerate(picks):
        x, y, deg = hands[k][:3]
        img = Image.fromarray(frames[k].astype(np.uint8)).crop((x - cw // 2, y - cw // 2, x + cw // 2, y + cw // 2))
        img = img.resize((cw * Z, cw * Z), Image.NEAREST)
        d = ImageDraw.Draw(img)
        c = cw * Z / 2
        r = math.radians(deg)
        d.line([(c, c), (c + math.cos(r) * 60, c + math.sin(r) * 60)], fill=(255, 60, 60, 255), width=2)
        d.ellipse([c - 4, c - 4, c + 4, c + 4], outline=(255, 255, 0, 255))
        sheet.alpha_composite(img, (i * cw * Z, 0))
    sheet.save(path)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("clips", nargs="+")
    ap.add_argument("--dry", action="store_true")
    ap.add_argument("--at", help="X,Y: re-anchor the first picked frame's fist")
    ap.add_argument("--deg", type=float, help="set the blade angle on every frame of the clip")
    ap.add_argument("--sheet", help="write a contact sheet of the (first) clip here")
    args = ap.parse_args()
    text = MANIFEST.read_text(encoding="utf-8")
    cfg = json.loads(text)[SHEET]
    src_dir = MANIFEST.parent / cfg["dir"]
    for name in args.clips:
        spec = cfg["animations"][name]
        hands = [list(h) if h else h for h in spec["hands"]]
        picks = list(spec.get("pick", range(spec["count"])))
        frames = frames_of(spec, src_dir)
        start = tuple(int(v) for v in args.at.split(",")) if args.at else tuple(hands[picks[0]][:2])
        found = track(frames, picks, start)
        for k, (x, y) in found.items():
            old = hands[k][:2]
            hands[k][0], hands[k][1] = x, y
            if args.deg is not None:
                hands[k][2] = args.deg
            print(f"{name}[{k}]: {old} -> {[x, y]}")
        if args.sheet:
            contact(frames, picks, hands, args.sheet)
        if args.dry:
            continue
        # Rewrite only this clip's "hands" array in place, keeping the file's layout.
        at = text.index(f'"{name}": {{', text.index(f'"{SHEET}": {{'))
        at = text.index('"hands": ', at) + len('"hands": ')
        _, end = json.JSONDecoder().raw_decode(text, at)
        text = text[:at] + json.dumps(hands) + text[end:]
    if not args.dry:
        with open(MANIFEST, "w", encoding="utf-8", newline="") as f:
            f.write(text)


if __name__ == "__main__":
    main()
