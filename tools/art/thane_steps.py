#!/usr/bin/env python3
"""Thane Vorrund's three masses of value (design bible 12.293). PixelLab painted his glass, his beard, his
robe and his axe at one middle value, and cracked he wore the same raw magenta on all four. This sets each
frame of both kings on the same steps: his head, his hands and the axe's steel are light, his robe and his
gold sit under them, and the glass is the darkest thing on him, with magenta kept for the ends of the shards.
Nothing is added or taken away: his outline and every facet are where they were painted.

pixellab_sheets.py runs it on every frame as it packs his strips; the raw clips are not touched.
Look at it: python3 tools/art/thane_steps.py OUT.png   (each clip's middle frame, painted over stepped)"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from warden_steps import grow, label

# Glass: hue (degrees) from and to, and the least saturation. Paler pink than that is his beard, flushed.
GLASS_HUE, GLASS_SAT, FLUSH_SAT = (283, 342), 0.36, 0.06
# A patch of glass is a shard or a fist; anything smaller is a crack, a vein or a chip.
SHARD_MIN = 110
# The glass: its darkest and lightest facet, and its hue and saturation. Under FoeLight's accent, which would light it.
DEEP, FACET, PLUM = 0.13, 0.43, (300.0, 0.5)
# The end of a shard: where it starts and where it is whole, in sheet pixels from what the shard grows out of.
# The great ones on the cracked king's back are twice as long, and he grows them in "possess".
TIP, LONG_TIP = (15, 26), (27, 42)
GREAT = 1200  # a patch of glass this large (sheet pixels) is his back
# Pale paint that holds together over this many pixels is his head, a hand or the axe; less is a glint on glass.
PALE_MIN = 45
# The cuffs of his glass fists came out salmon: this hue and saturation, as the rest of his gold.
CUFF = (38.0, 0.62, 0.8)
# A crack in his robe and a vein in his beard: what is left of them.
CRACK, VEIN = (300.0, 0.46, 0.4), 0.72
EYE = 5
# The gold's step down (a scale on value, and on saturation).
GOLD = (0.84, 0.95)
# The robe is three flat planes (12.294): where one painted value ends and the next starts, and each plane's own
# value. His hall is the robe's old value, so the folds are under it and the open cloth is over it.
FOLDS, PLANES = (0.355, 0.44), (0.22, 0.41, 0.52)
# The cloth's hue is pulled this far to a greener teal than the hall's blue, and its saturation scaled.
TEAL, TEAL_PULL, CLOTH_SAT = 178.0, 0.5, 0.92
# The beard, the hands and the steel: their values, each pixel on the nearest. Fewer and flatter than painted.
PALES = (0.34, 0.48, 0.62, 0.8, 0.95)


def to_hsv(rgb):
    mx, mn = rgb.max(-1), rgb.min(-1)
    d = mx - mn
    r, g, b = (rgb[..., i] for i in range(3))
    n = np.where(d > 0, d, 1)
    h = np.where(mx == r, (g - b) / n % 6, np.where(mx == g, (b - r) / n + 2, (r - g) / n + 4)) * 60
    return np.where(d > 0, h, 0), np.where(mx > 0, d / np.where(mx > 0, mx, 1), 0), mx


def from_hsv(h, s, v):
    k = (np.array((5.0, 3.0, 1.0)) + np.asarray(h)[..., None] / 60) % 6
    return v[..., None] * (1 - np.asarray(s)[..., None] * np.clip(np.minimum(k, 4 - k), 0, 1))


def masses(a):
    """(solid, shards, cracks and veins, flushed beard, all that is pale, cloth, gold) masks of a frame."""
    solid = a[..., 3] > 127
    h, s, v = to_hsv(a[..., :3] / 255.0)
    pink = solid & (h >= GLASS_HUE[0]) & (h <= GLASS_HUE[1])
    glass = pink & (s >= GLASS_SAT)
    lab = label(glass)
    size = np.bincount(lab.ravel())
    size[0] = 0
    shards = size[lab] >= SHARD_MIN
    # The pale facets and the black seams inside a shard are glass too.
    held = ~grow(~grow(shards, 2), 2) & pink
    shards |= held
    cloth = solid & (h >= 160) & (h <= 225) & (s >= 0.25) & (v > 0.12)
    gold = solid & (h >= 28) & (h <= 52) & (s >= 0.45) & (v > 0.3)
    flush = pink & ~glass & ~shards & (s >= FLUSH_SAT)
    lab = label(solid & ~shards & (s < GLASS_SAT) & (v > 0.35))
    size = np.bincount(lab.ravel())
    size[0] = 0
    head = size[lab] >= PALE_MIN
    fleck = solid & ~shards & ~glass & ~head & (s < GLASS_SAT) & (v > 0.62)
    shards |= (fleck | glass) & grow(shards, 3)
    glint = fleck & ~shards & grow(glass & ~shards, 2)
    return solid, shards, (glass | glint) & ~shards, flush & head, head, cloth, gold


def calm(v, m, n):
    """`v` with each pixel of `m` at the middle value of its neighbors in `m`, `n` pixels round: a speck goes, an edge stays."""
    pad = np.pad(np.where(m, v, np.nan), n, constant_values=np.nan)
    near = np.lib.stride_tricks.sliding_window_view(pad, (2 * n + 1, 2 * n + 1))
    out = v.copy()
    out[m] = np.nanmedian(near[m].reshape(m.sum(), -1), axis=1)
    return out


def planes(v, cloth):
    """The robe's value, in PLANES: calmed twice, so a fold has one clean edge."""
    return np.array(PLANES)[np.digitize(calm(calm(v, cloth, 3), cloth, 2), FOLDS)]


def eye(veins, hsv):
    """His eye among the veins of his face: the largest patch that burns, as far as EYE from its middle."""
    _, s, v = hsv
    lab = label(veins)
    best, out = 0, np.zeros_like(veins)
    for k in range(1, lab.max() + 1):
        m = lab == k
        burns = m.sum() * v[m].mean()
        if s[m].max() > 0.7 and burns > best:
            y, x = (i.mean() for i in np.nonzero(m))
            yy, xx = np.mgrid[0:m.shape[0], 0:m.shape[1]]
            best, out = burns, m & ((yy - y) ** 2 + (xx - x) ** 2 <= EYE ** 2)
    return out


def reach(solid, shards):
    """How far each pixel of glass is from what it grows out of, through the glass."""
    root = solid & ~shards
    root = grow(~grow(~root, 2), 2) & root  # a seam between two shards is no root
    far, seen = np.zeros(solid.shape), grow(root, 2)
    near = seen & shards
    step = 0
    while near.any():
        far[near] = step
        seen |= near
        step += 1
        near = grow(near) & shards & ~seen
    return far


def stepped(im, frame=None):
    """`im` on his steps. `frame` is (clip, number)."""
    a = np.array(im.convert("RGBA"))
    solid, shards, cracks, flush, head, cloth, gold = masses(a)
    h, s, v = to_hsv(a[..., :3] / 255.0)
    out = a[..., :3] / 255.0
    out[gold] = from_hsv(h[gold], np.clip(s[gold] * GOLD[1], 0, 1), v[gold] * GOLD[0])
    hue = h + (TEAL - h) * TEAL_PULL
    out[cloth] = from_hsv(hue[cloth], np.clip(s[cloth] * CLOTH_SAT, 0, 1), planes(v, cloth)[cloth])
    pales = np.array(PALES)
    flat = pales[np.abs(calm(v, head, 1)[..., None] - pales).argmin(-1)]
    out[head] = from_hsv(h[head], s[head], flat[head])
    cuff = solid & ~shards & ~cracks & ((h > 342) | (h < 28)) & (s > 0.3) & (v > 0.62)
    out[cuff] = from_hsv(np.full(cuff.sum(), CUFF[0]), np.full(cuff.sum(), CUFF[1]), v[cuff] * CUFF[2])
    light = a[..., :3] @ np.array((0.3, 0.59, 0.11)) / 255.0
    body = from_hsv(np.full(h.shape, PLUM[0]), np.full(h.shape, PLUM[1]), DEEP + (FACET - DEEP) * np.clip((light - 0.1) / 0.6, 0, 1))
    cracked = bool(frame) and (frame[0].startswith("c_") or frame[0] == "possess")
    far = reach(solid, shards)
    end = np.clip((far - TIP[0]) / (TIP[1] - TIP[0]), 0, 1)
    if cracked:
        lab = label(shards)
        great = shards & (np.bincount(lab.ravel())[lab] >= GREAT)
        end[great] = np.clip((far[great] - LONG_TIP[0]) / (LONG_TIP[1] - LONG_TIP[0]), 0, 1)
    end = np.round(end * 3)[..., None] / 3  # in steps, as the facets are
    out[shards] = (body * (1 - end) + out * end)[shards]
    # In the beard a vein is a shade of the beard; anywhere else it is a dull crack.
    vein = cracks & grow(head, 2)
    # The king has no veins: what is pink in his face is his eye, and in his crown its gems.
    kept = eye(vein, (h, s, v)) if cracked else vein
    flush &= ~grow(kept, 1)
    cracks, vein = cracks & ~kept, vein & ~kept
    grey = np.array((1.0, 0.97, 0.94))
    out[vein] = (light[vein] * VEIN)[:, None] * grey
    out[flush] = light[flush][:, None] * grey
    rest = cracks & ~vein
    out[rest] = from_hsv(np.full(rest.sum(), CRACK[0]), np.full(rest.sum(), CRACK[1]), np.minimum(v[rest], CRACK[2]))
    a[..., :3] = (out * 255).round().clip(0, 255)
    return Image.fromarray(a)


def contact(path):
    import thane_clips as tc
    clips = list(dict.fromkeys((s[0], s[1][len(s[1]) // 2]) for who in (tc.KING, tc.CRACKED) for s in who.values()))
    wide = 9
    out = Image.new("RGBA", (wide * 256, -(-len(clips) // wide) * 512), (45, 52, 70, 255))
    for i, (clip, n) in enumerate(clips):
        im = Image.open(Path(tc.CLIPS) / clip / f"{n:02d}.png").convert("RGBA")
        x, y = i % wide * 256, i // wide * 512
        out.alpha_composite(im, (x, y))
        out.alpha_composite(stepped(im, (clip, n)), (x, y + 256))
    out.save(path)


if __name__ == "__main__":
    contact(sys.argv[1])
