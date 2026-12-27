"""Painted roots and trunks for the Heartwood's backdrops (design bible 12.233).

A limb is a round solid along a curve: it is lit from the upper left wherever it
turns, its bark runs along it in plates and furrows, moss lies on what faces up, and
it lays a thin shade on whatever it crosses. It is worked out as tone steps gathered
into clusters (`crag`) and only then laid in its plane's colors. Every measure is in
canvas pixels, and every limb wraps sideways.
"""
import numpy as np

import crag

BARK, MOSS = 0, 1
EDGE, LIT, BODY, SHADE, CLEFT = range(5)
CUTS = (0.92, 0.3, -0.28, -0.86)     # where light is cut into the steps above
SUN = (-0.56, -0.62, 0.55)           # toward the light: up, to the west, and out
CLOSE = 3                            # how far a limb's own shade falls on what it crosses


def curve(points, steps=None):
    """A smooth line through `points`, sampled about once a pixel: its x and y, how
    far along it each sample is (0 to 1), and its direction."""
    p = np.array(points, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for a, b, c, d in zip(p, p[1:], p[2:], p[3:]):
        n = max(2, int(np.hypot(*(c - b)) * 1.15))
        t = np.linspace(0, 1, n, endpoint=False)[:, None]
        out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    line = np.vstack(out + [p[-2:-1]])
    way = np.gradient(line, axis=0)
    way /= np.maximum(1e-6, np.hypot(way[:, 0], way[:, 1]))[:, None]
    run = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(line, axis=0).T))])
    return line, run, way


def girth(run, ends, seed, knots=0.16):
    """A limb's half-width along `run`, through the widths `ends` at even steps, with
    knots and waists of its own: no limb is a ruled taper."""
    k = run / max(1e-6, run[-1])
    r = np.interp(k, np.linspace(0, 1, len(ends)), ends)
    n = max(8, int(run[-1]) + 1)
    swell = crag.noise(n, 1, 46, 8, seed)[0] - 0.5 + 0.5 * (crag.noise(n, 1, 17, 8, seed + 1)[0] - 0.5)
    return np.maximum(0.6, r * (1 + 2 * knots * swell[np.minimum(n - 1, run.astype(int))]))


class Limb:
    """One limb worked out in a picture of its own: tones, materials and where it
    stands. `points` run from its thick end to its tip, `ends` are its half-widths."""

    def __init__(self, points, ends, seed, moss=0.0, light=0.0, fade=None):
        line, run, way = curve(points)
        r = girth(run, ends, seed)
        pad = int(r.max() * 1.1) + CLOSE + 2
        self.x, self.y = int(line[:, 0].min()) - pad, int(line[:, 1].min()) - pad
        w, h = int(line[:, 0].max()) + pad - self.x + 1, int(line[:, 1].max()) + pad - self.y + 1
        near = np.full((h, w), 9.0)
        side, along = np.zeros((h, w)), np.zeros((h, w))
        nx, ny = np.zeros((h, w)), np.zeros((h, w))
        for (cx, cy), at, (tx, ty), rad in zip(line - (self.x, self.y), run, way, r):
            reach = rad + CLOSE + 1
            x0, x1, y0, y1 = max(0, int(cx - reach)), min(w, int(cx + reach) + 2), max(0, int(cy - reach)), min(h, int(cy + reach) + 2)
            yy, xx = np.ogrid[y0:y1, x0:x1]
            dx, dy = xx - cx, yy - cy
            # Past its rim a limb is measured in pixels, for the shade it lays round it.
            d = np.sqrt(dx * dx + dy * dy)
            d = np.where(d <= rad, d / rad, 1 + (d - rad) / CLOSE)
            cut = (slice(y0, y1), slice(x0, x1))
            hit = d < near[cut]
            near[cut][hit] = d[hit]
            u = (dx * -ty + dy * tx) / rad
            side[cut][hit] = u[hit]
            along[cut][hit] = at
            nx[cut][hit], ny[cut][hit] = (u * -ty)[hit], (u * tx)[hit]
        self.on = near <= 1
        self.round = (near > 1) & (near <= 2)
        side = np.clip(side, -1, 1)
        up = np.sqrt(np.clip(1 - side ** 2, 0, 1))
        lam = nx * SUN[0] + ny * SUN[1] + up * SUN[2]
        # Bark: plates that run along the limb and wind round it, so they close up at its sides.
        turn = np.arcsin(side) / np.pi + 0.5
        long, wide = max(16, int(run[-1]) + 1), max(8, int(r.max() * 3.2))
        plate = crag.noise(long, wide, 34, 5.5, seed + 2)
        fine = crag.noise(long, wide, 15, 3.2, seed + 3)
        a = np.minimum(long - 1, along.astype(int))
        b = np.clip((turn * r.max() * 2.6 + 6 * np.sin(along / 70.0 + seed) + 6).astype(int), 0, wide - 1)
        plate, fine = plate[b, a], fine[b, a]
        rough = min(1.0, r.max() / 8)     # a thin root is smooth: its bark would be lone dots
        self.lit = 1.55 * lam - 0.42 + rough * (0.85 * (plate - 0.5) + 0.35 * (fine - 0.5)) + light
        if fade is not None:
            self.lit = self.lit - fade(np.arange(h)[:, None] + self.y)
        self.tone = crag.gather(crag.cut(self.lit, CUTS), 5, 1, 1)
        if r.max() > 6:
            # The furrows between the plates, broken along their length.
            ridge = np.abs(2 * plate - 1)
            furrow = self.on & (ridge < 0.13) & (fine > 0.34) & (np.abs(side) < 0.9)
            furrow = crag.gather(furrow.astype(int), 2, 1, 1) == 1
            self.tone[furrow] = np.minimum(self.tone[furrow] + 1, CLEFT)
        self.stuff = np.zeros((h, w), int)
        if moss:
            grown = crag.noise(w, h, 24, 9, seed + 4)
            bed = self.on & (ny - 0.35 * np.abs(nx) + 0.9 * (grown - 0.5) < -1 + moss)
            self.stuff[crag.gather(bed.astype(int), 2, 1, 1) == 1] = MOSS

    def blit(self, px, ramps, alpha, below=None, rim=CLEFT):
        """Lays the limb on `px`: `ramps` are its bark and its moss, lightest first. Its
        shade, step `rim` of its bark, falls only on what is painted already. Nothing rises past `below`."""
        high, wide = px.shape[:2]
        table = np.array([[c for c in ramp] for ramp in ramps], np.uint8)
        for mask, own in ((self.round, False), (self.on, True)):
            rows, cols = np.nonzero(mask)
            yy, xx = rows + self.y, (cols + self.x) % wide
            keep = (yy >= 0) & (yy < high)
            keep[keep] &= True if below is None else yy[keep] >= below[xx[keep]]
            rows, cols, yy, xx = rows[keep], cols[keep], yy[keep], xx[keep]
            if own:
                px[yy, xx, :3] = table[self.stuff[rows, cols], self.tone[rows, cols]]
                px[yy, xx, 3] = alpha
            else:
                solid = px[yy, xx, 3] > 0
                px[yy[solid], xx[solid], :3] = table[0, rim]
