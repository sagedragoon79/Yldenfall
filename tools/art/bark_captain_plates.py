#!/usr/bin/env python3
"""What is under the Bark Knight Captain's five plates (design bible 8, pass 818): the pale heartwood that shows
where a plate has been struck off. Each frame of his finished sheet is parted into his plates by points marked
on his key poses (SEEDS), which spread as far as the bark's own dark lines and pale joints; a frame between is
parted as the one before it. A plate's bark is then painted again in the heartwood's colors, light for light.

Writes assets/bosses/bark_captain/plates.png, the pieces packed close, and plates.json: for each animation and
frame, per plate, [x, y in the picture, width, height, x, y in the sheet's cell], or null where it isn't seen.
Rerun it after castgen.py changes his sheet: python3 tools/art/bark_captain_plates.py [--sheet OUT.png]"""
import heapq
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image

from bark_captain_clips import GROUND, MID, VAULT, anims

ROOT = Path(__file__).resolve().parents[2]
SHEET = ROOT / "assets" / "sprites" / "bark_captain"
OUT = ROOT / "assets" / "bosses" / "bark_captain"
# The order they go in: shoulders, arms, shins, skirt, and his chest last. X is what he never loses.
PLATES = "SAGKC"
# A clip's canvas to the sheet's cell: his feet are at the cell's origin.
_ORIGIN = json.loads(SHEET.with_suffix(".json").read_text())["origin"]
TO_CELL = (_ORIGIN[0] - MID, _ORIGIN[1] - GROUND + 0.5)
# The heartwood as his base is painted, dark to light, and the bark's own values that are laid on it.
HEART = ["3a2218", "6e4a36", "a07a58", "c8a884", "e4ceb0", "f6ead6"]
VALUES = (0.05, 0.42)

# clip: {source frame: {plate: points on the clip's canvas}}
SEEDS = {
    "idle": {1: {"S": [(86, 131), (116, 134)], "C": [(104, 136), (106, 149)], "A": [(81, 169), (129, 146)],
                 "K": [(99, 174), (101, 191), (111, 174), (113, 191)], "G": [(91, 221), (105, 221)],
                 "X": [(104, 111), (106, 121), (101, 101), (84, 186), (144, 143), (89, 244), (111, 244)]}},
    "thrust_tell": {
        1: {"S": [(111, 143), (146, 149)], "C": [(126, 154), (126, 169)], "A": [(90, 159), (156, 176)],
            "K": [(116, 186), (114, 196), (126, 194), (141, 191)], "G": [(101, 221), (154, 221)],
            "X": [(139, 129), (144, 134), (139, 119), (98, 174), (168, 180), (91, 245), (166, 244)]},
        2: {"S": [(152, 153), (174, 181)], "C": [(157, 171), (147, 186)], "A": [(125, 169), (193, 191)],
            "K": [(132, 204), (129, 214), (146, 214), (164, 204)], "G": [(107, 229), (169, 226)],
            "X": [(176, 159), (179, 166), (174, 146), (133, 178), (196, 181), (88, 244), (169, 244)]}},
    "thrust": {2: {"S": [(141, 167), (174, 174)], "C": [(151, 184), (139, 189)], "A": [(116, 177), (206, 177)],
                   "K": [(120, 208), (111, 216), (126, 223), (151, 211)], "G": [(79, 226), (159, 229)],
                   "X": [(165, 164), (169, 172), (165, 154), (119, 193), (224, 179), (56, 234), (59, 246), (161, 244)]}},
    "brace": {1: {"S": [(111, 169), (143, 171)], "C": [(111, 186), (126, 184)], "A": [(78, 176), (164, 170)],
                  "K": [(95, 199), (104, 206), (124, 204)], "G": [(96, 229), (121, 226)],
                  "X": [(135, 163), (136, 171), (131, 151), (76, 195), (180, 166), (90, 244), (121, 244)]}},
    "kneel": {1: {"S": [(122, 168), (145, 186)], "C": [(130, 189), (121, 195)], "A": [(107, 204), (164, 191)],
                  "K": [(135, 206), (127, 221), (116, 229)], "G": [(95, 238), (149, 224)],
                  "X": [(146, 174), (149, 178), (152, 163), (107, 216), (176, 186), (77, 236), (150, 244)]}},
    "air": {
        1: {"S": [(104, 90), (128, 79)], "C": [(121, 96), (121, 109)], "A": [(96, 129), (128, 44)], "K": [(116, 131), (116, 144), (130, 134)],
            "G": [(101, 176), (118, 179)], "X": [(115, 66), (121, 71), (109, 61), (98, 146), (124, 33), (95, 206), (114, 209)]},
        2: {"S": [(107, 76), (127, 64)], "C": [(124, 81), (124, 94)], "A": [(98, 114), (131, 31)], "K": [(117, 116), (117, 131), (133, 121)],
            "G": [(104, 164), (121, 166)], "X": [(116, 54), (123, 58), (113, 48), (99, 133), (126, 18), (97, 189), (116, 191)]},
        3: {"S": [(105, 63), (132, 54)], "C": [(122, 74), (122, 84)], "A": [(92, 96), (142, 24)], "K": [(120, 104), (127, 116), (140, 111)],
            "G": [(115, 149), (137, 146)], "X": [(121, 43), (126, 48), (117, 35), (104, 106), (135, 11), (105, 166), (125, 169)]},
        4: {"S": [(110, 51), (142, 49)], "C": [(122, 64), (123, 74)], "A": [(103, 75), (154, 34)], "K": [(120, 94), (133, 94), (140, 86)],
            "G": [(130, 119), (150, 116)], "X": [(130, 31), (135, 36), (127, 24), (119, 81), (148, 18), (123, 136), (143, 136)]},
        5: {"S": [(125, 49)], "C": [(136, 63)], "A": [(136, 73), (166, 66)], "K": [(121, 89), (131, 81)], "G": [(136, 104), (153, 104)],
            "X": [(146, 44), (147, 49), (148, 34), (148, 68), (166, 51), (135, 126), (152, 124)]}},
    "reel": {
        1: {"S": [(51, 138), (83, 139)], "C": [(71, 143), (71, 156)], "A": [(39, 164), (109, 141)], "K": [(81, 176), (84, 191), (104, 184), (96, 176)],
            "G": [(76, 224), (108, 224)], "X": [(60, 125), (66, 126), (54, 114), (45, 176), (119, 128), (68, 243), (110, 243)]},
        2: {"S": [(42, 144), (73, 139)], "C": [(64, 146), (64, 159)], "A": [(22, 166), (88, 139)], "K": [(71, 179), (78, 193), (92, 179), (97, 189)],
            "G": [(69, 221), (102, 221)], "X": [(52, 129), (57, 131), (42, 119), (17, 183), (92, 121), (64, 244), (109, 244)]},
        5: {"S": [(55, 141), (82, 134)], "C": [(72, 141), (72, 156)], "A": [(36, 169), (102, 149)], "K": [(76, 179), (76, 193), (89, 189), (96, 186)],
            "G": [(67, 224), (104, 224)], "X": [(67, 121), (71, 125), (60, 114), (31, 190), (116, 141), (62, 244), (107, 244)]},
        6: {"S": [(71, 134), (100, 138)], "C": [(89, 142), (89, 157)], "A": [(56, 167), (111, 162)], "K": [(81, 177), (81, 192), (93, 192), (104, 184)],
            "G": [(69, 224), (105, 222)], "X": [(89, 122), (93, 128), (89, 109), (53, 189), (129, 169), (61, 244), (109, 244)]},
        8: {"S": [(84, 132), (112, 141)], "C": [(97, 142), (97, 154)], "A": [(72, 167), (112, 169)], "K": [(87, 177), (84, 192), (96, 192), (107, 187)],
            "G": [(69, 219), (104, 222)], "X": [(104, 124), (106, 131), (109, 113), (74, 184), (119, 184), (62, 244), (109, 244)]}},
    "death": {
        1: {"S": [(100, 143), (129, 151)], "C": [(114, 151), (111, 166)], "A": [(81, 169), (143, 161)], "K": [(106, 184), (111, 201), (126, 191)],
            "G": [(99, 224), (119, 224)], "X": [(115, 125), (119, 131), (114, 118), (86, 186), (151, 149), (91, 241), (111, 241)]},
        2: {"S": [(117, 174), (149, 191)], "C": [(132, 186), (122, 196)], "A": [(91, 191), (161, 204)], "K": [(112, 219), (122, 229), (132, 224)],
            "G": [(107, 236)], "X": [(138, 164), (143, 170), (141, 155), (97, 208), (174, 191), (82, 236), (81, 244), (96, 245)]},
        3: {"S": [(124, 184), (154, 204)], "C": [(132, 196), (120, 204)], "A": [(101, 209), (165, 229)], "K": [(112, 219), (120, 226), (130, 226)],
            "G": [(110, 239)], "X": [(152, 181), (152, 188), (152, 169), (179, 243), (84, 236), (77, 244), (95, 245)]},
        4: {"S": [(133, 197), (156, 209)], "C": [(119, 209), (141, 209)], "A": [(134, 229), (169, 234)], "K": [(110, 217), (116, 227)],
            "G": [(106, 239)], "X": [(159, 192), (156, 197), (159, 179), (151, 239), (179, 243), (84, 234), (76, 246), (95, 244)]},
        6: {"S": [(140, 217)], "C": [(125, 214)], "A": [(142, 242), (160, 239)], "K": [(107, 222)], "G": [(100, 242)],
            "X": [(157, 217), (160, 224), (165, 209), (182, 243), (170, 244), (85, 237), (72, 244)]}},
}
# The walk: his upper half rides on the standing pose's points, moved with his crown, and the rest is marked.
WALK = [  # near arm, near fist, skirt, shins, boots
    [(80, 174), (80, 189), [(102, 176), (106, 192), (115, 176)], [(95, 223), (111, 220)], [(92, 243), (113, 241)]],
    [(79, 169), (78, 191), [(104, 179), (117, 189)], [(91, 221), (122, 221)], [(87, 244), (132, 239)]],
    [(77, 171), (76, 191), [(106, 179), (119, 189), (127, 186)], [(89, 221), (127, 219)], [(82, 243), (142, 240)]],
    [(82, 171), (80, 193), [(107, 179), (118, 189), (128, 189)], [(93, 216), (123, 221)], [(80, 236), (135, 244)]],
    [(86, 172), (85, 192), [(109, 177), (116, 189), (125, 187)], [(99, 212), (118, 219)], [(85, 229), (126, 244)]],
    [(90, 174), (90, 189), [(108, 176), (116, 192), (126, 181)], [(100, 215), (113, 225)], [(94, 230), (121, 243)]],
    [(98, 171), (102, 188), [(110, 176), (111, 189), (121, 184), (133, 187)], [(103, 223), (124, 212)], [(101, 243), (124, 238)]],
    [(100, 173), (110, 186), [(105, 191), (123, 191), (133, 181)], [(94, 222), (139, 220)], [(88, 245), (140, 242)]],
    [(106, 175), (117, 184), [(106, 194), (123, 199), (133, 184)], [(85, 220), (144, 217)], [(79, 244), (162, 237)]],
    [(96, 175), (105, 187), [(104, 197), (121, 194), (131, 187)], [(81, 221), (133, 220)], [(67, 233), (140, 243)]],
    [(90, 174), (100, 188), [(106, 177), (112, 189), (123, 182)], [(92, 210), (123, 218)], [(72, 233), (126, 241)]],
    [(88, 171), (89, 188), [(103, 174), (111, 189), (120, 179)], [(93, 215), (111, 218)], [(84, 233), (114, 243)]],
]


def rgb(h):
    return [int(h[i:i + 2], 16) for i in (0, 2, 4)]


def luma(a):
    return (a[..., 0] * 0.299 + a[..., 1] * 0.587 + a[..., 2] * 0.114) / 255.0


def crown(a):
    """The middle of his crown: the bright green in the top of him."""
    c = a.astype(int)
    top = np.argwhere(a[..., 3] > 0)[:, 0].min()
    green = (c[..., 3] > 0) & (c[..., 1] - c[..., 2] > 70) & (c[..., 1] > c[..., 0])
    green[top + 22:] = False
    return np.argwhere(green).mean(0)[::-1]


def points(anim, clip, n, cell, stand):
    """The marks for a frame, in the cell's pixels, or None where it is parted as the frame before."""
    if anim == "walk":
        arm, hand, skirt, shins, boots = WALK[n]
        dx, dy = crown(cell) - stand
        out = {p: [(x + dx, y + dy) for x, y in SEEDS["idle"][1][p]] for p in "SC"}
        up = SEEDS["idle"][1]
        out["A"] = [arm, (up["A"][1][0] + dx, up["A"][1][1] + dy)]
        out["K"], out["G"] = skirt, shins
        out["X"] = [(x + dx, y + dy) for x, y in up["X"][:3] + up["X"][4:5]] + [hand] + boots
    elif clip == "vault":
        src, sole = VAULT[n]
        if src not in SEEDS["air"]:
            return None
        down = sole - Image.open(ROOT / f"art/pixellab/bosses/bark_captain/clips/air/{src:02d}.png").convert("RGBA").getbbox()[3]
        out = {p: [(x, y + down) for x, y in at] for p, at in SEEDS["air"][src].items()}
    else:
        # What he holds while rooted is the drive's own pose.
        out = SEEDS[clip].get(n)
    return out and {p: [(x + TO_CELL[0], y + TO_CELL[1]) for x, y in at] for p, at in out.items()}


def spread(a, marks):
    """Every pixel's plate: the mark it is nearest, going round the dark lines and pale joints between them."""
    solid, v = a[..., 3] > 0, luma(a.astype(float))
    cost = 1.0 + 9.0 * (v < 0.085) + 7.0 * (v > 0.52)
    out = np.full(solid.shape, " ")
    best = np.full(solid.shape, 1e9)
    todo = []
    for p, at in marks.items():
        for x, y in at:
            ys, xs = np.nonzero(solid)
            i = np.argmin((xs - x) ** 2 + (ys - y) ** 2)
            heapq.heappush(todo, (0.0, int(ys[i]), int(xs[i]), p))
    while todo:
        d, y, x, p = heapq.heappop(todo)
        if d >= best[y, x]:
            continue
        best[y, x], out[y, x] = d, p
        for dy, dx in ((0, 1), (1, 0), (0, -1), (-1, 0)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < solid.shape[0] and 0 <= nx < solid.shape[1] and solid[ny, nx] and d + cost[ny, nx] < best[ny, nx]:
                heapq.heappush(todo, (d + cost[ny, nx], ny, nx, p))
    return out


def follow(a, was, labels):
    """`a` parted as the frame before it, `was`, by the nearest pixel there of its own color."""
    ys, xs = np.nonzero(a[..., 3] > 0)
    out = np.full(labels.shape, " ")
    best = np.full(len(ys), 1e9)
    got = np.full(len(ys), " ")
    col = a[ys, xs, :3].astype(float)
    for dy in range(-7, 8):
        for dx in range(-7, 8):
            y, x = np.clip(ys + dy, 0, a.shape[0] - 1), np.clip(xs + dx, 0, a.shape[1] - 1)
            near = (dx * dx + dy * dy) * 1.0 + ((was[y, x, :3] - col) ** 2).sum(1) / 90.0
            near[labels[y, x] == " "] = 1e9
            take = near < best
            best[take], got[take] = near[take], labels[y, x][take]
    out[ys, xs] = got
    return out


def heartwood(a, mask):
    """The plate's own light and shade in the heartwood's colors. His outline and pale joints are left."""
    solid = a[..., 3] > 0
    v = luma(a.astype(float))
    inside = solid.copy()
    for ax, by in ((0, 1), (0, -1), (1, 1), (1, -1)):
        inside &= np.roll(solid, by, ax)
    paint = mask & inside & (v < 0.6)
    ramp = np.array([rgb(h) for h in HEART])
    k = np.clip((v - VALUES[0]) / (VALUES[1] - VALUES[0]), 0, 1) ** 0.8
    out = np.zeros_like(a)
    out[..., :3] = ramp[np.rint(k * (len(HEART) - 1)).astype(int)]
    out[..., 3] = paint * 255
    out[~paint] = 0
    return out


def main():
    info = json.loads(SHEET.with_suffix(".json").read_text())
    img = np.array(Image.open(SHEET.with_suffix(".png")).convert("RGBA"))
    w, h = info["cell"]
    cells = lambda anim, i: img[info["animations"][anim]["row"] * h:][:h, i * w:(i + 1) * w]
    stand = crown(cells("idle", 0))
    pieces, table, bare = [], {}, {}
    for anim, (clip, pick, *_rest) in anims().items():
        if anim in ("front", "turn", "lance"):
            continue
        table[anim] = []
        was = labels = None
        if anim == "rooted":
            was, labels = held
        for i, n in enumerate(pick):
            a = cells(anim, i)
            marks = points(anim, clip, n, a, stand)
            labels = spread(a, marks) if marks else follow(a, was, labels)
            was = a.astype(float)
            row = []
            whole = a.copy()
            for p in PLATES:
                cut = heartwood(a, labels == p)
                whole[cut[..., 3] > 0] = cut[cut[..., 3] > 0]
                box = Image.fromarray(cut).getbbox()
                row.append(None)
                if box:
                    pieces.append((cut[box[1]:box[3], box[0]:box[2]], row, len(row) - 1, box))
            table[anim].append(row)
            bare[anim, i] = (whole, labels)
        if anim == "thrust":
            held = was, labels
    # Packed in shelves, the tallest first.
    wide, x, y, shelf = 1024, 0, 0, 0
    places = []
    for cut, row, k, box in sorted(pieces, key=lambda p: -p[0].shape[0]):
        ph, pw = cut.shape[:2]
        if x + pw + 1 > wide:
            x, y, shelf = 0, y + shelf + 1, 0
        places.append((cut, x, y))
        row[k] = [x, y, pw, ph, box[0], box[1]]
        x, shelf = x + pw + 1, max(shelf, ph)
    out = np.zeros((y + shelf, wide, 4), np.uint8)
    for cut, x, y in places:
        out[y:y + cut.shape[0], x:x + cut.shape[1]] = cut
    OUT.mkdir(parents=True, exist_ok=True)
    Image.fromarray(out).save(OUT / "plates.png")
    (OUT / "plates.json").write_text(json.dumps(table, separators=(",", ":")), encoding="utf-8", newline="")
    print(f"plates: {len(pieces)} pieces, {out.shape[1]} by {out.shape[0]}")
    if "--sheet" in sys.argv:
        tint = {"S": (230, 60, 60), "A": (60, 140, 255), "G": (60, 220, 90), "K": (240, 200, 40), "C": (220, 80, 230), "X": (90, 90, 90)}
        big = Image.new("RGBA", (12 * w, len(table) * 2 * h), (60, 70, 90, 255))
        for j, anim in enumerate(table):
            for i in range(len(table[anim])):
                whole, labels = bare[anim, i]
                big.alpha_composite(Image.fromarray(whole), (i * w, 2 * j * h))
                key = cells(anim, i).copy()
                for p, c in tint.items():
                    m = labels == p
                    key[m, :3] = (key[m, :3] * 0.4 + np.array(c) * 0.6).astype(np.uint8)
                big.alpha_composite(Image.fromarray(key), (i * w, (2 * j + 1) * h))
        big.save(sys.argv[sys.argv.index("--sheet") + 1])


if __name__ == "__main__":
    main()
