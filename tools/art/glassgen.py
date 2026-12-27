#!/usr/bin/env python3
"""The stillglass grown through the Evercrown's foes (design bible 12.236).

Each foe the Evercrown keeps has its own growth: where it breaks out, how many
shards, which way they lean and how large they are (GROWTHS). A growth is drawn
once at the foe's own pixel grain and follows its body through every frame of its
sheet: the patch of body round each root is found again in each frame, turned if
the body turns (`track`).

Writes, for each foe, two sheets laid out exactly as its own:
  assets/sprites/<foe>_glass_back.png   the shards, drawn behind the body
  assets/sprites/<foe>_glass_front.png  chips and red veins on the body, and the
                                        glass's light on the paint near a root;
                                        never a pixel off the body but a chip's tip

Usage: python3 tools/art/glassgen.py [--only=a,b] [--sheet OUT.png]
  --sheet also writes a picture to look at: every frame of each foe at 3x.
Rerun it after castgen.py changes one of these foes' sheets.
"""
import json
import math
import sys

import numpy as np
from PIL import Image

from pixelrig import PAL, SPRITES

# The glass, dark to light, and its outline and veins: master palette.
GLASS = [PAL[f"sky-{i}"] for i in (2, 3, 4, 5, 6)]
OUTLINE = PAL["night-0"]
VEIN = PAL["ember-2"]
VEIN_LIT = PAL["ember-3"]

# Per foe: the clip its roots are given on (frame 0), then its clusters. A cluster is
# one patch of the body: (root x, y in the cell, shards, vein). A shard is (dx, dy from
# the root, lean in degrees (0 up, + toward its front), length, width, layer): "b" stands
# behind the body, "f" is a chip on it. A vein is the way it runs (dx, dy), or None.
GROWTHS = {
    # The Shade Knight: splinters out through the shoulder of his sword arm.
    "shade_knight": ("idle", [
        (57, 49, [(-1, 1, -48, 17, 5, "b"), (2, -1, -22, 13, 4, "b")], (-3, 12))]),
    # The Crystal Dwarf is stillglass already: the Everbloom's tips his fist.
    "crystal_dwarf": ("idle", [
        (88, 72, [(0, 0, 28, 12, 4, "b"), (3, 3, 66, 10, 4, "b")], None)]),
    # The Glass Slug: a spire off the crown of its shell.
    "meteor_slug": ("idle", [
        (57, 40, [(0, 0, -14, 17, 6, "b"), (-6, 3, -44, 10, 4, "b")], (-4, 10))]),
    # The Lantern Ghost: a crown of thorns through the hood.
    "lantern_ghost": ("idle", [
        (78, 43, [(-6, 2, -42, 10, 3, "b"), (-1, 0, -10, 13, 4, "b"), (4, 1, 24, 9, 3, "b")], None)]),
    # The Hornet: its sting has turned to glass.
    "hornet": ("fly", [
        (24, 42, [(0, 0, -138, 14, 4, "b"), (1, -4, -76, 7, 3, "b")], None)]),
    # The Clockwork Hound: a row of short spines down its back.
    "clockwork_hound": ("idle", [
        (62, 54, [(-7, 2, -34, 9, 3, "b"), (-1, 0, -22, 13, 4, "b"), (6, 0, -12, 9, 3, "b")], (2, 8))]),
    # The Bog Puffcap: studs round the rim of its cap.
    "bog_puffcap": ("idle", [
        (24, 41, [(-1, 0, -72, 8, 4, "b"), (3, -8, -44, 10, 4, "b")], (3, 8)),
        (49, 30, [(0, 0, 30, 8, 4, "b")], None)]),
    # The Seed Bomber: its husk is split along the back.
    "seed_bomber": ("fly", [
        (48, 36, [(-3, 2, -56, 12, 5, "b"), (4, -3, -28, 9, 4, "b")], (3, 12))]),
    # The Leaf Mantis: a sail of plates down its folded wings.
    "leaf_mantis": ("idle", [
        (77, 77, [(-9, 3, -44, 9, 4, "b"), (-1, 0, -30, 14, 5, "b"), (6, -2, -16, 9, 4, "b")], (5, 5))]),
    # The Iron Dwarf: one thick slab has burst his back plate.
    "iron_dwarf": ("walk", [
        (57, 72, [(0, 0, -58, 17, 8, "b"), (0, 9, -88, 8, 4, "b")], (7, 6))]),
    # The Thunder Beetle: the seam between its wing cases has been forced open.
    "thunder_beetle": ("idle", [
        (70, 42, [(0, 0, -6, 14, 5, "b"), (-6, -2, -30, 9, 4, "b")], (0, 14))]),
    # The Storm Harpy: a comb of glass in her hair.
    "storm_harpy": ("hover", [
        (88, 38, [(0, -2, -52, 12, 4, "b"), (0, 4, -82, 9, 3, "b")], None)]),
    # The Gear Bat: one splinter out of its rump, one at the nape.
    "gear_bat": ("fly", [
        (61, 43, [(-2, -4, -26, 11, 4, "b")], None),
        (54, 58, [(0, 0, -128, 9, 4, "b")], None)]),
    # The Rot Dwarf: the back of his helm is broken open.
    "rot_dwarf": ("walk", [
        (49, 26, [(-1, 0, -58, 12, 5, "b"), (2, -5, -28, 10, 4, "b")], (-2, 7))]),
}

# Clips a patch can't be followed through (the part turns away or goes behind a wing):
# each cluster's root for the whole clip (x, y, turn), or None for no growth in it.
HELD = {
    "crystal_dwarf": {"windup": [(85, 42, -20)], "rooted": [(89, 97, 0)], "recover": [(89, 97, 0)]},
    "storm_harpy": {"throw": [(88, 38, 0)], "death": [None]},
}

LONG, WIDE = 1.65, 1.6   # the shards above are given small; this is their size on the sheet
PATCH = 7             # half the patch of body matched round a root
STEP_REACH = 9        # how far a root may move from one frame to the next
CLIP_REACH = 22       # and from the frame it is given on to the first of another clip
TURNS = (0, -20, 20, -40, 40, -65, 65, -90, 90)
FAR_COST = 0.0016     # what a pixel of movement costs a match, and a degree of turn
TURN_COST = 0.0009
LIGHT_REACH = 8.0     # the glass's light on the paint round a root, in sheet pixels
LIGHT_ALPHA = (0.42, 0.28, 0.14)


def cells(name):
    meta = json.loads((SPRITES / f"{name}.json").read_text(encoding="utf8"))
    img = np.asarray(Image.open(SPRITES / f"{name}.png").convert("RGBA")).astype(np.float32) / 255.0
    w, h = meta["cell"]
    return meta, {a: [img[c["row"] * h:(c["row"] + 1) * h, i * w:(i + 1) * w] for i in range(len(c["frames"]))]
                  for a, c in meta["animations"].items()}


def patch_at(frame, x, y, turn):
    """The patch of body round (x, y), turned: colour times alpha, and alpha."""
    h, w = frame.shape[:2]
    a = math.radians(turn)
    gy, gx = np.mgrid[-PATCH:PATCH + 1, -PATCH:PATCH + 1]
    sx = np.rint(x + gx * math.cos(a) - gy * math.sin(a)).astype(int)
    sy = np.rint(y + gx * math.sin(a) + gy * math.cos(a)).astype(int)
    ok = (sx >= 0) & (sx < w) & (sy >= 0) & (sy < h)
    out = np.zeros(gx.shape + (4,), np.float32)
    out[ok] = frame[sy[ok], sx[ok]]
    out[..., :3] *= out[..., 3:]
    return out


def find(frame, key, at, reach):
    """Where `key` (a patch) lies in `frame`, near `at` (x, y, turn): (x, y, turn)."""
    best = None
    for t in TURNS:
        for dy in range(-reach, reach + 1):
            for dx in range(-reach, reach + 1):
                x, y = at[0] + dx, at[1] + dy
                if not (0 <= x < frame.shape[1] and 0 <= y < frame.shape[0]) or frame[y, x, 3] < 0.5:
                    continue
                cost = FAR_COST * math.hypot(dx, dy) + TURN_COST * abs(t - at[2])
                if best is not None and cost >= best[0]:
                    continue
                cost += float(np.mean((patch_at(frame, x, y, t) - key) ** 2))
                if best is None or cost < best[0]:
                    best = (cost, x, y, t)
    if best is None:  # nothing of the body near: the nearest of it
        ys, xs = np.nonzero(frame[..., 3] > 0.5)
        if len(xs) == 0:
            return None
        i = int(np.argmin((xs - at[0]) ** 2 + (ys - at[1]) ** 2))
        return int(xs[i]), int(ys[i]), at[2]
    return best[1:]


def track(frames, clip, root):
    """The root in every frame: {clip: [(x, y, turn) or None]}."""
    first = frames[clip][0]
    key = patch_at(first, root[0], root[1], 0)
    out = {}
    for name, shots in frames.items():
        at, reach, found = (root[0], root[1], 0), CLIP_REACH, []
        for i, shot in enumerate(shots):
            got = at if name == clip and i == 0 else find(shot, key, at, reach)
            found.append(got)
            if got is not None:
                at, reach = got, STEP_REACH
        out[name] = found
    return out


def shard(canvas, x, y, lean, length, width):
    """One shard from its root, faceted: lit on its upper left, a dark root, a bright tip."""
    a = math.radians(lean)
    ux, uy = math.sin(a), -math.cos(a)
    px, py = -uy, ux                       # across it
    if px * -0.6 + py * -0.8 < 0:          # to the side the light comes from
        px, py = -px, -py
    h, w = canvas.shape[:2]
    r = int(length + width + 3)
    body = {}
    for gy in range(max(0, int(y) - r), min(h, int(y) + r + 1)):
        for gx in range(max(0, int(x) - r), min(w, int(x) + r + 1)):
            dx, dy = gx - x, gy - y
            t = (dx * ux + dy * uy) / length
            s = dx * px + dy * py
            if t < -0.12 or t > 1.0:
                continue
            half = width * 0.5 * (0.75 + 0.8 * max(t, 0.0) if t < 0.3 else (1.0 - t) / 0.7 * 0.99)
            if abs(s) > max(half, 0.45):
                continue
            tone = 3 if s > half * 0.15 else 1        # the lit facet, the far one
            if s > half * 0.55 and t > 0.3:
                tone = 4
            if t < 0.28:
                tone = max(0, tone - 2)               # it sinks to the skin
            elif t < 0.5:
                tone = max(1, tone - 1)
            body[gx, gy] = GLASS[tone]
    for gx, gy in body:
        for ox, oy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx, ny = gx + ox, gy + oy
            if (nx, ny) not in body and 0 <= nx < w and 0 <= ny < h and canvas[ny, nx, 3] == 0:
                canvas[ny, nx] = (*OUTLINE, 255)
    for (gx, gy), c in body.items():
        canvas[gy, gx] = (*c, 255)


def turned(dx, dy, turn):
    a = math.radians(turn)
    return dx * math.cos(a) - dy * math.sin(a), dx * math.sin(a) + dy * math.cos(a)


def grow(frame, clusters, places):
    """(back, front) of one frame: `places` is each cluster's root in it."""
    h, w = frame.shape[:2]
    back, front = np.zeros((h, w, 4), np.uint8), np.zeros((h, w, 4), np.uint8)
    solid = frame[..., 3] > 0.5
    luma = frame[..., :3] @ np.array([0.299, 0.587, 0.114], np.float32)
    for (_, _, shards, vein), at in zip(clusters, places):
        if at is None:
            continue
        x, y, turn = at
        # The glass's light on the body's own paint, never on its outline or off it.
        gy, gx = np.mgrid[0:h, 0:w]
        d = np.hypot(gx - x, gy - y) / LIGHT_REACH
        for i, alpha in enumerate(LIGHT_ALPHA):
            ring = solid & (luma > 0.12) & (d >= i / 3.0) & (d < (i + 1) / 3.0)
            front[ring] = (*GLASS[3], int(alpha * 255))
        if vein is not None:
            vx, vy = turned(*vein, turn)
            n = max(2, int(math.hypot(vx, vy)))
            for i in range(n):
                k = i / (n - 1)
                bend = math.sin(k * 7.0) * 1.2
                qx, qy = int(round(x + vx * k + bend)), int(round(y + vy * k))
                if 0 <= qx < w and 0 <= qy < h and solid[qy, qx] and luma[qy, qx] > 0.06:
                    front[qy, qx] = (*(VEIN_LIT if k < 0.4 else VEIN), 255)
        for dx, dy, lean, length, width, layer in shards:
            ox, oy = turned(dx, dy, turn)
            shard(back if layer == "b" else front, x + ox, y + oy, lean + turn, length * LONG, width * WIDE)
    return back, front


def build(name):
    meta, frames = cells(name)
    clip, clusters = GROWTHS[name]
    places = [track(frames, clip, c) for c in clusters]
    for anim, roots in HELD.get(name, {}).items():
        for p, root in zip(places, roots):
            p[anim] = [root] * len(frames[anim])
    w, h = meta["cell"]
    size = (len(meta["animations"]) * h, meta["columns"] * w, 4)
    back, front = np.zeros(size, np.uint8), np.zeros(size, np.uint8)
    for anim, shots in frames.items():
        row = meta["animations"][anim]["row"] * h
        for i, shot in enumerate(shots):
            b, f = grow(shot, clusters, [p[anim][i] for p in places])
            back[row:row + h, i * w:(i + 1) * w] = b
            front[row:row + h, i * w:(i + 1) * w] = f
    for layer, img in (("back", back), ("front", front)):
        Image.fromarray(img).save(SPRITES / f"{name}_glass_{layer}.png")
    return name


def look(names, out):
    """Every frame of each foe with its growth, at 3x on the Evercrown's dark."""
    rows = []
    for name in names:
        im = Image.new("RGBA", Image.open(SPRITES / f"{name}.png").size, (36, 20, 40, 255))
        for part in (f"{name}_glass_back", name, f"{name}_glass_front"):
            im.alpha_composite(Image.open(SPRITES / f"{part}.png").convert("RGBA"))
        rows.append(im.resize((im.width * 3, im.height * 3), Image.NEAREST))
    sheet = Image.new("RGB", (max(r.width for r in rows), sum(r.height for r in rows)))
    y = 0
    for r in rows:
        sheet.paste(r.convert("RGB"), (0, y))
        y += r.height
    sheet.save(out)


def main():
    names = list(GROWTHS)
    out = None
    args = sys.argv[1:]
    for i, a in enumerate(args):
        if a.startswith("--only="):
            names = a.split("=", 1)[1].split(",")
        if a == "--sheet":
            out = args[i + 1]
    from concurrent.futures import ProcessPoolExecutor
    with ProcessPoolExecutor(max_workers=8) as pool:
        for n in pool.map(build, names):
            print(f"{n}: grown through")
    if out:
        look(names, out)


if __name__ == "__main__":
    main()
