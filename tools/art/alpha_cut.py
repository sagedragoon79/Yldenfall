#!/usr/bin/env python3
"""Takes the winding key off the Clockwork Alpha's approved base (design bible 8, pass 819): the base without it,
on the 256 px canvas his clips are made on, and the key on its own, which the game turns in the socket on his back.
The key turns about its own shaft, so each step of a half turn is the same key seen narrower, down to its edge.
Run from the repository's root: python3 tools/art/alpha_cut.py"""
from pathlib import Path

import numpy as np
from PIL import Image

HERE = Path("art/pixellab/bosses/clockwork_alpha")
SIZE, GROUND = 256, 250
# Per view: the boxes the key fills on its base (its bow, then its shaft down to the socket), and how far right
# the figure is moved on the wide canvas.
VIEWS = {"east": ([(62, 0, 115, 60), (84, 60, 97, 76)], 22), "south-east": ([(54, 0, 107, 60), (75, 60, 91, 72)], 32)}
# The steps of a half turn, and how thick the key is edge on (source pixels).
STEPS, EDGE = 12, 7


def cut(view):
    a = np.array(Image.open(HERE / "base" / f"{view}.png").convert("RGBA"))
    key = np.zeros_like(a)
    for x0, y0, x1, y1 in VIEWS[view][0]:
        key[y0:y1, x0:x1] = a[y0:y1, x0:x1]
        a[y0:y1, x0:x1] = 0
    return Image.fromarray(a), Image.fromarray(key)


def stand(im, right):
    """On the wide canvas, his paws on the ground line."""
    out = Image.new("RGBA", (SIZE, SIZE))
    out.paste(im, (right, GROUND - im.getbbox()[3]))
    return out


def turned(key, step):
    """The key `step` of STEPS through a half turn: every row drawn in toward the shaft, darker as it turns away."""
    a = np.array(key)
    x0, y0, x1, y1 = key.getbbox()
    mid = (x0 + x1 - 1) / 2
    way = np.cos(np.pi * step / STEPS)
    out = np.zeros((SIZE, SIZE, 4), np.uint8)
    foot = 200 - y1
    # Below this row there is only the shaft, and from STEM down the bow's own neck, as thick from every side.
    shaft, stem, neck = 60, 50, 6
    for y in range(y0, y1):
        # The shaft is round: it looks the same from every side.
        k = 1.0 if y >= shaft else max(abs(way), EDGE / (x1 - x0))
        half = (x1 - x0) / 2 * k
        for x in range(int(np.ceil(-half)), int(np.floor(half)) + 1):
            sx = int(round(mid + (x / k) * (1 if way >= 0 or y >= shaft else -1)))
            if x0 <= sx < x1 and a[y, sx, 3]:
                p = a[y, sx].astype(float)
                if y < shaft:
                    p[:3] *= 0.72 + 0.28 * k
                out[y + foot, SIZE // 2 + x] = p.astype(np.uint8)
    for y in range(max(y0, stem), shaft):
        for x in range(-neck, neck + 1):
            p = a[y, int(round(mid)) + x]
            if p[3]:
                out[y + foot, SIZE // 2 + x] = p
    if abs(way) < 0.5:
        # Edge on, the holes in its bow close up.
        for y in range(y0 + foot, shaft + foot):
            row = np.flatnonzero(out[y, :, 3])
            if len(row) > 1:
                for x in range(row[0], row[-1]):
                    if not out[y, x, 3]:
                        out[y, x] = out[y, x - 1]
    return Image.fromarray(out)


if __name__ == "__main__":
    for view, name in (("east", "bare"), ("south-east", "bare-se")):
        body, key = cut(view)
        stand(body, VIEWS[view][1]).save(HERE / "base" / f"{name}.png")
        if view == "east":
            (HERE / "clips" / "key").mkdir(parents=True, exist_ok=True)
            for i in range(STEPS):
                turned(key, i).save(HERE / "clips" / "key" / f"{i:02d}.png")
