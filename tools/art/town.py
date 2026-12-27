"""Painted buildings for the town's backdrops (design bible 12.232).

A building is a solid seen a little from its west: a face turned to the light, a face
turned away, and a roof with a slope of its own. Each is painted in a small picture of
tone steps and materials, light first and then clusters (`crag`), and only then laid
on a layer in the colors its plane asks for. Every measure is in canvas pixels.
"""
import numpy as np

import crag

WALL, ROOF, GLOW, PANE = 0, 1, 2, 3   # what a pixel is made of; a glow is a lit pane
EDGE, LIT, BODY, SHADE, CLEFT = range(5)
CUTS = (0.86, 0.2, -0.32, -0.95)      # where light is cut into the steps above
FRONT, SIDE = 0.5, -0.62              # the light on a face turned to it, and on one turned away
HOUSES = (("gable", 0.36), ("long", 0.24), ("tower", 0.2), ("keep", 0.1), ("ruin", 0.1))


class Building:
    """A picture of tones and materials, `wide` by `tall`, its foot along the bottom."""

    def __init__(self, wide, tall, seed, course=6):
        self.w, self.h, self.seed = int(wide), int(tall), int(seed)
        self.tone = np.full((self.h, self.w), -1)
        self.stuff = np.zeros((self.h, self.w), int)
        self.y, self.x = np.indices((self.h, self.w))
        self.rng = np.random.default_rng(self.seed)
        self.block, self.joint = crag.walling(self.w, self.h, course, self.seed)
        # The stones show in patches, where the plaster is off, never over a whole wall.
        self.bare = crag.noise(self.w, self.h, 26, 20, self.seed + 1) > 0.56
        self.wear = crag.noise(self.w, self.h, 16, 30, self.seed + 2) - 0.5

    def lay(self, mask, lit, stuff=WALL):
        """Lays light `lit` on `mask`, cut to steps and gathered into clusters."""
        tones = crag.gather(crag.cut(np.broadcast_to(lit, mask.shape), CUTS), 5, 1, 1)
        self.tone[mask] = tones[mask]
        self.stuff[mask] = stuff

    def mark(self, mask, tone, stuff=None):
        """Sets a detail's own tone, on what is already built."""
        on = mask & (self.tone >= 0)
        self.tone[on] = tone
        if stuff is not None:
            self.stuff[on] = stuff

    def stone(self, mask, light, top):
        """A wall in `light` (a number, or one for each pixel): it dims toward its
        foot, and its stones and joints show where it is bare."""
        deep = np.clip((self.y - top) / 260.0, 0, 0.5)
        lit = light + 0.5 * self.wear - deep + np.where(self.bare, 0.75 * (self.block - 0.5), 0)
        self.lay(mask, lit)
        seam = mask & self.bare & self.joint & (self.block > 0.3)
        self.tone[seam] = np.minimum(self.tone[seam] + 1, CLEFT)

    def tiles(self, mask, light, course=5):
        """A tiled roof: courses that follow it down, broken where tiles have slipped."""
        slip = crag.noise(self.w, self.h, 9, 5, self.seed + 4)
        self.lay(mask, light + 0.9 * (slip - 0.5), ROOF)
        row = mask & (self.y % course == 0) & (slip > 0.38)
        self.tone[row] = np.minimum(self.tone[row] + 1, CLEFT)

    def box(self, x, top, front, side):
        """A block of two faces from row `top` down: `front` px lit, then `side` px in
        shade, with a lit west edge and a worn corner between them."""
        self.stone((self.x >= x) & (self.x < x + front) & (self.y >= top), FRONT, top)
        self.stone((self.x >= x + front) & (self.x < x + front + side) & (self.y >= top), SIDE, top)
        whole = crag.noise(self.h, 1, 13, 8, self.seed + 5)[0][:, None]
        self.mark((self.x >= x) & (self.x < x + 1 + (whole > 0.45)) & (self.y >= top) & (whole > 0.25), EDGE)

    def window(self, x, y, w, h, lit, arched=True):
        """A window: a dark reveal, its pane lit or not, and a lit sill."""
        inside = (self.x >= x) & (self.x < x + w) & (self.y >= y) & (self.y < y + h)
        reveal = (self.x >= x - 1) & (self.x < x + w) & (self.y >= y - 1) & (self.y < y + h)
        if arched and w > 2:
            corner = (self.y == y) & ((self.x == x) | (self.x == x + w - 1))
            inside &= ~corner
        self.mark(reveal, SHADE, WALL)
        self.mark(inside, BODY if lit else CLEFT, GLOW if lit else PANE)
        self.mark((self.y == y + h) & (self.x >= x - 1) & (self.x <= x + w), LIT, WALL)

    def windows(self, x0, x1, top, foot, size, share, lit_share, step):
        """A few windows on a face, storey by storey, never on one lattice."""
        w, h = size
        if x1 - x0 < w + 4:
            return
        y = top
        while y + h < foot:
            if self.rng.random() < share:
                x = int(self.rng.integers(x0 + 2, max(x0 + 3, x1 - w - 1)))
                self.window(x, int(y + self.rng.integers(0, 5)), w, h, self.rng.random() < lit_share)
            y += step + int(self.rng.integers(-3, 6))

    def battlements(self, x, top, front, side, tooth, drop):
        """A parapet on corbels: merlons, some of them gone, over a shadow."""
        out = 3
        x0, x1 = x - out, x + front + side + out
        n = int((x1 - x0) // tooth) + 1
        rise = np.where(np.arange(n) % 2 == 0, drop, 0)
        rise[self.rng.random(n) < 0.24] = 0
        chip = (self.rng.random(n) * 3).astype(int)
        which = np.clip((self.x - x0) // tooth, 0, n - 1)
        body = (self.x >= x0) & (self.x < x1) & (self.y < top + drop) & (self.y >= top - rise[which] + chip[which])
        light = np.where(self.x < x + front, FRONT + 0.15, SIDE)
        self.lay(body, light + 0.5 * self.wear)
        self.mark(body & ~np.roll(body, 1, 0) & (self.x < x + front), EDGE)
        # The corbels, and the shade of the parapet on the wall between them.
        under = (self.x >= x) & (self.x < x + front + side) & (self.y >= top + drop) & (self.y < top + drop + 5)
        self.mark(under, SHADE)
        self.mark(under & (self.x >= x + front), CLEFT)
        self.mark(under & (self.x % 7 < 3) & (self.y < top + drop + 4), LIT)
        self.mark(under & (self.x % 7 < 3) & (self.x >= x + front) & (self.y < top + drop + 4), SHADE)

    def break_top(self, x0, x1, top, depth):
        """Bites a broken line out of whatever stands between `x0` and `x1`: stones
        gone from its head, more of them to one side."""
        n = max(3, (x1 - x0) // 7)
        way = self.rng.choice((-1, 1))
        slope = np.linspace(0, 1, n)[::way]
        gone = (depth * np.clip(0.75 * slope + 0.5 * self.rng.random(n) - 0.2, 0, 1)) // 4 * 4
        which = np.clip((self.x - x0) * n // max(1, x1 - x0), 0, n - 1)
        cut = (self.x >= x0) & (self.x < x1) & (self.y < top + gone[which])
        self.tone[cut] = -1
        here = (self.x >= x0) & (self.x < x1) & (self.tone >= 0) & (np.roll(self.tone, 1, 0) < 0)
        self.mark(here, EDGE)

    def chimney(self, x, top, foot, w=6):
        shaft = (self.x >= x) & (self.x < x + w) & (self.y >= top) & (self.y < foot)
        self.lay(shaft, np.where(self.x < x + w // 2, FRONT, SIDE))
        cap = (self.x >= x - 1) & (self.x <= x + w) & (self.y >= top) & (self.y < top + 2)
        self.lay(cap, np.where(self.x < x + w // 2, 0.9, 0.0))

    def blit(self, px, x, foot, ramps, alpha, below=None, dim=0):
        """Lays the building on `px` with its west side at `x` and its foot on row
        `foot`, wrapping sideways. `ramps` are its colors: wall, roof, glow, pane, each
        lightest first. A pixel past `below` (a row for each column) is left out."""
        high, wide = px.shape[:2]
        rows, cols = np.nonzero(self.tone >= 0)
        yy, xx = rows + foot - self.h, (cols + x) % wide
        keep = (yy >= 0) & (yy < high)
        if below is not None:
            keep &= yy < below[xx]
        rows, cols, yy, xx = rows[keep], cols[keep], yy[keep], xx[keep]
        table = np.array([[r[min(t + (dim if k < GLOW else 0), len(r) - 1)] for t in range(5)] for k, r in enumerate(ramps)], np.uint8)
        px[yy, xx, :3] = table[self.stuff[rows, cols], self.tone[rows, cols]]
        px[yy, xx, 3] = alpha


def gable(rng, front, side, wall, pitch, seed, lit_share, pane=(4, 6), step=24, course=6):
    """A house with its gable to the light and its roof running back into the shade."""
    pad = 6
    b = Building(front + side + 2 * pad, wall + pitch + 24, seed, course)
    x, eave = pad, b.h - wall
    apex, ridge = x + front / 2, eave - pitch
    b.box(x, eave, front, side)
    # The gable's own wall, up under the roof.
    u = b.x + 0.5 - apex
    slope = ridge + np.abs(u) * pitch / (front / 2)
    b.stone((b.x >= x) & (b.x < x + front) & (b.y >= slope) & (b.y < eave), FRONT, ridge)
    # The roof: from the ridge, which sags a little, down to an eave past the wall.
    sag = 2.5 * np.sin(np.clip(u / max(1, side), 0, 1) * np.pi)
    top = np.where(u <= side, ridge + sag, ridge + (u - side) * pitch / (front / 2))
    foot = np.where(u < front / 2, slope, eave + 2 + (b.x // 5 % 2))
    roof = (u >= 0) & (u <= side + front / 2 + 3) & (b.y >= top - 2) & (b.y < foot)
    b.tiles(roof, -0.1 - 0.35 * np.clip((b.y - ridge) / max(1, pitch), 0, 1))
    b.mark(roof & (b.y < top) & (u <= side), LIT, ROOF)
    # The barge boards over the gable, the west one in the light.
    board = (np.abs(b.y - slope + 1) <= 2) & (np.abs(u) <= front / 2 + 3)
    b.lay(board, np.where(u < 0, 1.0, -0.2), ROOF)
    b.mark((b.y > slope + 1) & (b.y <= slope + 3) & (b.x >= x) & (b.x < x + front), SHADE)
    b.mark((b.y >= eave + 2) & (b.y < eave + 5) & (b.x >= x + front), CLEFT)
    if pitch > 22 and rng.random() < 0.6:
        b.window(int(apex) - 1, int(ridge + pitch * 0.55), 3, 4, rng.random() < 0.3)
    if rng.random() < 0.55 and side > 16:
        at = int(apex + side * rng.uniform(0.35, 0.8))
        b.chimney(at, int(ridge - rng.integers(7, 14)), int(ridge + 6))
    b.windows(x, x + front, eave + 8, b.h, pane, 0.72, lit_share, step)
    b.windows(x + front, x + front + side, eave + 12, b.h, (pane[0] - 1, pane[1]), 0.5, lit_share, step + 4)
    return b, pad


def long_house(rng, front, side, wall, pitch, seed, lit_share, pane=(4, 6), step=24, course=6):
    """A house with the long slope of its roof to the light and a gable in the shade."""
    pad = 6
    b = Building(front + side + 2 * pad, wall + pitch + 24, seed, course)
    x, eave = pad, b.h - wall
    b.box(x, eave, front, side)
    ridge = eave - pitch
    k = np.clip((eave - b.y) / pitch, 0, 1)              # 0 at the eave, 1 at the ridge
    left, right = x - 3 + k * side / 2, x + front + 1 - (1 - k) * 2 + k * side / 2
    sag = 2.5 * np.sin(np.clip((b.x - left) / np.maximum(1, right - left), 0, 1) * np.pi)
    b.stone((b.x >= x + front) & (b.x < x + front + side) & (b.y < eave) & (
        b.y >= eave - pitch * (1 - np.abs(b.x + 0.5 - x - front - side / 2) / (side / 2 + 0.5))), SIDE, ridge)
    roof = (b.x >= left) & (b.x < right) & (b.y >= ridge + sag) & (b.y < eave + 2 + (b.x // 5 % 2))
    b.tiles(roof, 0.45 + 0.3 * k)
    b.mark(roof & ~np.roll(roof, 1, 0), EDGE)
    b.mark((b.y >= eave + 3) & (b.y < eave + 6) & (b.x >= x) & (b.x < x + front), SHADE)
    # The far barge board down the gable's shaded side.
    fall = eave - pitch * (1 - (b.x - x - front - side / 2) / (side / 2 + 3))
    b.lay((b.x >= x + front + side / 2) & (b.x <= x + front + side + 3) & (np.abs(b.y - fall) <= 1), -0.5, ROOF)
    if front > 34 and rng.random() < 0.6:
        # A dormer in the slope.
        dx, dy = int(x + side / 2 + front * rng.uniform(0.2, 0.5)), int(eave - pitch * 0.55)
        head = (np.abs(b.x - dx) <= 6 - np.clip(dy - b.y, 0, 6)) & (b.y > dy - 6) & (b.y < dy + 9)
        b.lay(head, np.where(b.x < dx + 3, FRONT, SIDE))
        b.lay(head & (b.y <= dy), np.where(b.x < dx, 0.9, -0.3), ROOF)
        b.window(dx - 1, dy + 2, 3, 5, rng.random() < 0.6)
    if rng.random() < 0.6:
        at = int(x + side / 2 + front * rng.uniform(0.6, 0.85))
        b.chimney(at, int(ridge - rng.integers(8, 15)), int(ridge + 5))
    b.windows(x, x + front // 2, eave + 9, b.h, pane, 0.7, lit_share, step)
    b.windows(x + front // 2, x + front, eave + 14, b.h, pane, 0.6, lit_share, step + 3)
    return b, pad


def round_tower(rng, wide, wall, cone, seed, lit_share, pane=(3, 8), step=40, course=6, batter=0):
    """A drum, turning from the light into shade stone by stone, under a cone of
    tiles or, with no `cone`, a broken head."""
    pad = 8 + batter
    b = Building(wide + 2 * pad, wall + max(cone, 10) + 16, seed, course)
    x, eave, mid = pad, b.h - wall, pad + wide / 2
    spread = wide / 2 + batter * np.clip((b.y - b.h + wall * 0.42) / (wall * 0.42), 0, 1) ** 1.6
    u = (b.x + 0.5 - mid) / spread
    turn = 0.72 - 1.9 * np.clip((u + 0.72) / 1.72, 0, 1) - 0.5 * np.clip(-u - 0.86, 0, 1)
    b.stone((np.abs(u) <= 1) & (b.y >= eave), turn, eave)
    # String courses round the drum: a lit band over a line of shade.
    for at in (0.2, 0.55):
        row = int(eave + wall * at)
        band = (np.abs(u) <= 1) & (b.y >= row) & (b.y < row + 3)
        b.lay(band, turn + 0.45)
        b.mark((np.abs(u) <= 1) & (b.y == row + 3), CLEFT)
    if cone:
        half = wide / 2 + 5
        d = b.y - (eave + 3 - cone)
        reach = half * np.clip(d / cone, 0, 1) ** 1.12
        roof = (d >= 0) & (np.abs(b.x + 0.5 - mid) <= reach + 0.6) & (b.y < eave + 4 + (b.x // 4 % 2))
        v = (b.x + 0.5 - mid) / np.maximum(1, reach)
        b.tiles(roof, 0.75 - 1.5 * np.clip((v + 0.6) / 1.6, 0, 1))
        b.mark(roof & (v < -0.86), EDGE)
        b.mark((np.abs(u) <= 1) & (b.y >= eave + 5) & (b.y < eave + 9), SHADE)
        b.mark((u > 0.1) & (u <= 1) & (b.y >= eave + 5) & (b.y < eave + 9), CLEFT)
    else:
        b.break_top(x, x + wide, eave, int(min(wide * 0.9, wall * 0.3)))
    b.windows(int(mid - wide * 0.3), int(mid + wide * 0.3), eave + max(16, wall // 9), b.h, pane, 0.75, lit_share, step)
    return b, pad


def keep(rng, front, side, wall, seed, lit_share, pane=(4, 7), step=34, course=6, whole=True, tooth=7):
    """A square tower of two faces under a parapet, or, not `whole`, broken off."""
    pad = 8
    b = Building(front + side + 2 * pad, wall + 24, seed, course)
    x, top = pad, b.h - wall
    b.box(x, top, front, side)
    # Buttresses stand proud of the lit face, each with a shoulder and a shade.
    for at in (0, front - 7) if front > 40 else ():
        head = top + wall // 3
        post = (b.x >= x + at) & (b.x < x + at + 7) & (b.y >= head + (b.x - x - at) // 2)
        b.lay(post, FRONT + 0.3 + 0.5 * b.wear)
        b.mark((b.x >= x + at + 7) & (b.x < x + at + 9) & (b.y >= head + 4) & (b.x < x + front), SHADE)
    if whole:
        b.battlements(x, top, front, side, tooth, tooth)
    else:
        b.break_top(x, x + front + side, top, int(min(wall * 0.35, front)))
    b.windows(x + 6, x + front - 6, top + 20, b.h, pane, 0.7, lit_share, step)
    b.windows(x + front, x + front + side, top + 32, b.h, (pane[0] - 1, pane[1]), 0.4, lit_share, step + 9)
    return b, pad


def house(rng, seed, scale=1.0, lit_share=0.4, form=None):
    """One house of the town, of a form of its own: the building, how far its walls
    stand in from its picture's side, how wide they are, and its form."""
    if form is None:
        form = rng.choice([n for n, _ in HOUSES], p=[p for _, p in HOUSES])
    size = lambda lo, hi: int(rng.integers(lo, hi) * scale)
    if form == "gable":
        front, side = size(26, 42), size(16, 36)
        b, pad = gable(rng, front, side, size(56, 112), int(front * rng.uniform(0.62, 0.95)), seed, lit_share)
        return b, pad, front + side, form
    if form == "long":
        front, side = size(38, 66), size(18, 28)
        b, pad = long_house(rng, front, side, size(46, 88), size(22, 36), seed, lit_share)
        return b, pad, front + side, form
    if form == "tower":
        wide = size(22, 32)
        b, pad = round_tower(rng, wide, size(104, 150), int(wide * rng.uniform(1.2, 1.8)), seed, lit_share)
        return b, pad, wide, form
    front, side = size(22, 34), size(14, 22)
    b, pad = keep(rng, front, side, size(92, 134), seed, lit_share, whole=form == "keep")
    return b, pad, front + side, form
