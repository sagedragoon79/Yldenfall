"""Painted rock and old walling for the backdrops (design bible 12.228).

Everything here works on whole pictures of tone steps (0 the lightest), never on
colors, so a painter chooses the ramp. A form is lit as a solid: rock splits along
flat faces, each turned to or from one light at the upper left, the light is cut into
a few steps, and each step is gathered into clusters, so a face ends in a broken edge
and never in a ruled line, a dither or a lone dot. Every picture repeats sideways.
"""
import numpy as np


def noise(w, h, cell_w, cell_h, seed):
    """Smooth noise from 0 to 1, `cell_w` by `cell_h` px a cell, repeating every `w`."""
    nx, ny = max(2, round(w / cell_w)), int(h / cell_h) + 3
    grid = np.random.default_rng(seed).random((ny, nx))
    x, y = np.arange(w) * nx / w, np.arange(h) / cell_h
    ix, iy = x.astype(int), y.astype(int)
    fx, fy = x - ix, y - iy
    fx, fy = (fx * fx * (3 - 2 * fx))[None], (fy * fy * (3 - 2 * fy))[:, None]
    right = (ix + 1) % nx
    top = grid[iy][:, ix] * (1 - fx) + grid[iy][:, right] * fx
    low = grid[iy + 1][:, ix] * (1 - fx) + grid[iy + 1][:, right] * fx
    return top * (1 - fy) + low * fy


def facets(w, h, cell_w, cell_h, seed, lean=0.35):
    """Rock split along flat faces: for each pixel its face's tilt to the light, -1
    (away) to 1, and its place across the face, -1 (west) to 1. A face is a rough
    polygon about `cell_w` by `cell_h` px, leaning by up to `lean`."""
    nx, ny = max(3, round(w / cell_w)), int(h / cell_h) + 3
    cw = w / nx
    rng = np.random.default_rng(seed)
    sx, sy = rng.uniform(0.05, 0.95, (ny, nx)), rng.uniform(0.05, 0.95, (ny, nx))
    tilt, slant = rng.uniform(-1, 1, (ny, nx)), rng.uniform(-lean, lean, (ny, nx))
    y, x = np.indices((h, w)).astype(np.float32)
    best = np.full((h, w), 1e9, np.float32)
    out, across = np.zeros((h, w), np.float32), np.zeros((h, w), np.float32)
    gx, gy = (x // cw).astype(int), (y // cell_h).astype(int) + 1
    for oy in (-1, 0, 1):
        for ox in (-1, 0, 1):
            iy, ix = np.clip(gy + oy, 0, ny - 1), gx + ox
            jx = ix % nx
            dy = (y - (iy - 1 + sy[iy, jx]) * cell_h) / cell_h
            dx = (x - (ix + sx[iy, jx]) * cw) / cw + slant[iy, jx] * dy
            far = np.abs(dx) + np.abs(dy) * 0.8 + 0.35 * np.maximum(np.abs(dx), np.abs(dy))
            hit = far < best
            best = np.where(hit, far, best)
            out = np.where(hit, tilt[iy, jx], out)
            across = np.where(hit, np.clip(dx * 1.4, -1, 1), across)
    return out, across


def rock_light(w, h, size, seed):
    """The light on a broken rock face, about -1 to 1: great faces about `size` px
    wide and twice as tall, split into lesser ones, each lit toward its west side."""
    out = np.zeros((h, w), np.float32)
    for k, (scale, tilt, turn) in enumerate(((1.0, 0.55, 0.45), (0.38, 0.4, 0.2))):
        t, u = facets(w, h, size * scale, size * scale * 1.9, seed + k)
        out += tilt * t - turn * u
    return out


def gather(tones, steps, reach=1, times=2):
    """Each pixel takes the tone most of its neighbors have, so no tone is a lone dot
    or a hair: the clusters a painter would lay."""
    for _ in range(times):
        votes = []
        for t in range(steps):
            m = (tones == t).astype(np.int16)
            s = sum(np.roll(m, dx, 1) for dx in range(-reach, reach + 1))
            pad = np.pad(s, ((reach, reach), (0, 0)), mode="edge")
            votes.append(sum(pad[reach + dy:pad.shape[0] - reach + dy] for dy in range(-reach, reach + 1)))
        votes = np.stack(votes)
        # A tie keeps the pixel's own tone.
        own = np.take_along_axis(votes, tones[None], 0)[0]
        tones = np.where(own == votes.max(0), tones, votes.argmax(0))
    return tones


def cut(lit, edges):
    """Light to tone steps: 0 above the first of `edges`, one more past each after it."""
    return sum((lit < e).astype(int) for e in edges)


def walling(w, h, course, seed):
    """Laid stone, a value from 0 to 1 for each block: rows of blocks about twice as
    wide as `course`, broken from row to row. Its joints are the picture's second part."""
    rng = np.random.default_rng(seed)
    block, joint = np.zeros((h, w)), np.zeros((h, w), bool)
    for row, y in enumerate(range(0, h, course)):
        n = max(2, round(w / (course * 2.1)))
        cuts = np.sort((np.arange(n) + rng.uniform(-0.25, 0.25, n) + 0.5 * (row % 2)) * w / n).astype(int) % w
        which = np.zeros(w, int)
        which[cuts] = 1
        which = np.cumsum(which) % n
        block[y:y + course] = rng.random(n)[which]
        joint[y:y + course, cuts] = True
        joint[y] = True
    return block, joint
