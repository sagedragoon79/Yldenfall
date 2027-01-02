#!/usr/bin/env python3
"""Guards for the backdrop gradient (bible 12.6), the moss cap (bible 12.7), the
tileset variant row (bible 12.8), the foreground silhouette (bible 12.11), the
distant ridge layer (bible 12.12) and the Spires' sky islands (bible 12.33).

These cover the pure tilegen helpers that shape every far layer's sky (so the
moire dot-grid the independent grade flagged at passes 497/500/501 stays fixed)
and the grass fringe (`cap_moss`), so the flat bright-green band the pass-500
grade flagged keeps its shaded ramp, dark root line and per-tile variation. The
game test suite is Godot-only and CI does not run Python unit tests; run this
guard with `python tools/art/test_tilegen.py` after touching either. Exit code
is non-zero on the first failure, so it mutation-checks by a plain re-run.
"""
import functools
import math
import random as _r
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import numpy as np  # noqa: E402
import tilegen as tg  # noqa: E402

# A dozen tests read the same ridges, and nothing here changes one: draw each once.
tg.ridge = functools.lru_cache(maxsize=None)(tg.ridge)


def _nearest(name):
    """The palette name nearest in RGB to `name` (identity for a palette name)."""
    target = tg.c(name)[:3]
    return min(tg.PAL, key=lambda n: sum((tg.PAL[n][i] - target[i]) ** 2 for i in range(3)))


def test_ramp_is_palette_locked():
    ramp = tg.gradient_ramp("night-0", "crystal-1")
    assert ramp, "ramp is non-empty"
    for name in ramp:
        assert name in tg.PAL, f"{name} is a master-palette colour"


def test_ramp_has_several_steps_between_far_apart_ends():
    # The whole point: far-apart endpoints get intermediate palette steps, not a
    # two-colour field. (Mutating gradient_ramp back to [top, bottom] fails here.)
    for top, bottom in [("night-0", "sky-2"), ("night-1", "crystal-2"), ("sky-5", "sky-7")]:
        ramp = tg.gradient_ramp(top, bottom)
        assert len(ramp) >= 3, f"{top}->{bottom} ramps through >=3 palette steps, got {ramp}"


def test_ramp_ends_sit_on_the_endpoints():
    ramp = tg.gradient_ramp("night-0", "sky-2")
    assert ramp[0] == _nearest("night-0"), f"ramp starts at the top colour, got {ramp[0]}"
    assert ramp[-1] == _nearest("sky-2"), f"ramp ends at the bottom colour, got {ramp[-1]}"


def test_ramp_keeps_to_the_saturated_ramps():
    # The muted material ramps (pass 506) never enter a sky: their near-blacks are
    # closer to neutral, and picking them turned the Tower's violet night brown.
    import palette
    for top, bottom in [("night-0", "sky-2"), ("night-1", "crystal-2"), ("night-0", "stone-1"), ("night-0", "bark-2")]:
        for name in tg.gradient_ramp(top, bottom):
            assert name.split("-")[0] not in palette.MUTED, f"{top}->{bottom} uses muted {name}"


def test_ramp_has_no_repeated_neighbours():
    ramp = tg.gradient_ramp("night-0", "stone-1")
    assert all(a != b for a, b in zip(ramp, ramp[1:])), f"adjacent ramp steps differ, got {ramp}"


def test_a_solid_band_is_fully_solid():
    # At the very top the gradient is one flat colour (no stray dither pixels).
    ramp = ["night-0", "stone-0", "sky-2"]
    row = {tg.gradient_pixel(ramp, x, 0, 300) for x in range(400)}
    assert row == {ramp[0]}, f"the top row is solid, got {row}"


def test_a_seam_dithers_between_adjacent_steps_only():
    ramp = ["night-0", "stone-0", "sky-2"]
    # p = y/(h-1)*(n-1); pick y so the seam between ramp[0] and ramp[1] is active.
    h = 300
    y = round((0.5 / (len(ramp) - 1)) * (h - 1))  # frac ~ 0.5 in the first seam
    row = [tg.gradient_pixel(ramp, x, y, h) for x in range(600)]
    assert set(row) == {ramp[0], ramp[1]}, f"a seam mixes only its two neighbours, got {set(row)}"


def test_the_dither_is_noise_not_a_rigid_grid():
    # The moire signature is a fixed small period in x (the old ordered dither
    # repeated every 4 px). Value-noise dither has no such period. Mutating
    # gradient_pixel back to an ordered grid pushes a shift's match rate to ~1.0.
    ramp = ["night-0", "stone-0", "sky-2"]
    h = 300
    y = round((0.5 / (len(ramp) - 1)) * (h - 1))
    row = [tg.gradient_pixel(ramp, x, y, h) for x in range(2000)]
    for shift in (1, 2, 4, 8):
        matches = sum(1 for x in range(len(row) - shift) if row[x] == row[x + shift])
        rate = matches / (len(row) - shift)
        assert rate < 0.9, f"shift {shift}: {rate:.2f} of pixels repeat — reads as a grid, not grain"


def test_masonry_shade_lays_a_running_bond_not_a_column_grid():
    # The mid column/pier fields (sunken, vorrhallow) and the far brick fields draw
    # their stones with masonry_shade. It used to key on (x // cell, y // cell), so
    # every cell boundary fell on the same vertical line for every row — same-value
    # stones stacked into straight columns and the field read as one stamped lattice
    # (independent grade, pass 504). A running bond shifts each course horizontally,
    # so no single x carries a shade transition on more than a fraction of rows.
    cell, seed, span = 16, 560, 16 * 40
    rows = [[tg.masonry_shade(x, y, seed, "night-0", "night-1", "stone-2", cell)
             for x in range(span)] for y in range(16 * 40)]
    n = len(rows)
    peak = max(sum(1 for r in rows if r[x] != r[x - 1]) / n for x in range(1, span))
    # Running bond holds the peak near 0.15; reverting to the aligned grid
    # (dropping the per-course offset) pushes it to ~0.48 and fails.
    assert peak < 0.30, f"a vertical seam carries transitions on {peak:.2f} of rows — reads as a stacked column grid, not a bond"


def _moss_indices(seed, light="leaf", top=5):
    """Every (x, y, shade-index) of `light` painted by one cap_moss tile."""
    img = tg.Image.new("RGBA", (tg.T, tg.T), tg.CLEAR)
    tg.cap_moss(img, 0, 0, seed, 0, tg.T, light, None, top)
    names = {v[:3]: k for k, v in tg.PAL.items()}
    out = []
    for x in range(tg.T):
        for y in range(tg.T):
            px = img.getpixel((x, y))
            if px[3] == 0:
                continue
            name = names.get(px[:3])
            if name is None:
                continue
            ramp, i = name.rsplit("-", 1)
            if ramp == light:
                out.append((x, y, int(i)))
    return out


def test_cap_moss_is_a_shaded_ramp():
    # The fringe must span several shades, not paint one flat bright band
    # (mutating the body to a single shade fails here).
    idx = {k for _, _, k in _moss_indices(11)}
    assert len(idx) >= 3, f"the moss cap ramps through >=3 shades, got {sorted(idx)}"


def test_cap_moss_darkens_to_a_root_line():
    # Grass is lit at the tips and dark where it roots into the soil: the lowest
    # painted row is darker than the highest. (Flattening the ramp fails this.)
    px = _moss_indices(11)
    top_y = min(y for _, y, _ in px)
    bot_y = max(y for _, y, _ in px)
    top_mean = sum(k for _, y, k in px if y == top_y) / sum(1 for _, y, _ in px if y == top_y)
    bot_mean = sum(k for _, y, k in px if y == bot_y) / sum(1 for _, y, _ in px if y == bot_y)
    assert bot_mean < top_mean, f"the root line ({bot_mean:.1f}) is darker than the tips ({top_mean:.1f})"


def test_cap_moss_varies_per_tile():
    # The per-tile value shift must actually change a tile's overall brightness,
    # so a run of ground tiles reads as patches, not one stripe. Across a dozen
    # seeds the mean shade should span ~2 steps; setting tilt to 0 fails this.
    means = []
    for seed in range(11, 11 + 12):
        px = _moss_indices(seed)
        means.append(sum(k for _, _, k in px) / len(px))
    assert max(means) - min(means) >= 1.0, f"per-tile brightness barely moves: {min(means):.2f}..{max(means):.2f}"


def _moss_top_clear(seed, sculpt):
    """How many top-row (y==0) columns a cap_moss tile leaves transparent."""
    img = tg.Image.new("RGBA", (tg.T, tg.T), tg.CLEAR)
    tg.cap_moss(img, 0, 0, seed, 0, tg.T, "leaf", None, 4, sculpt)
    return sum(1 for x in range(tg.T) if img.getpixel((x, 0))[3] == 0)


def test_cap_moss_sculpt_carves_the_silhouette():
    # The sculpted crown (heartwood / haar) carves dips the flat cap never had,
    # so the ledge top is not a razor-straight shelf. Across seeds the sculpted
    # tile leaves strictly more top-row pixels transparent than the flat one.
    # (Dropping the `crown` carve makes the two equal and fails here.)
    more = 0
    for seed in range(11, 11 + 12):
        if _moss_top_clear(seed, True) > _moss_top_clear(seed, False):
            more += 1
    assert more >= 10, f"the sculpted crown carves more top-row dips on {more}/12 seeds"


def test_cap_moss_sculpt_is_a_deeper_fringe():
    # The muted sculpt runs the upper fringe a shade deeper (less neon), so the
    # grass trim reads closer to the dressed-stone lip. The mean leaf shade of a
    # sculpted tile is lower (darker) than the flat one. (Dropping `mute` ties
    # them and fails here.)
    lower = 0
    for seed in range(11, 11 + 12):
        flat = _moss_indices(seed, top=4)
        scu = tg.Image.new("RGBA", (tg.T, tg.T), tg.CLEAR)
        tg.cap_moss(scu, 0, 0, seed, 0, tg.T, "leaf", None, 4, True)
        names = {v[:3]: k for k, v in tg.PAL.items()}
        svals = []
        for x in range(tg.T):
            for y in range(tg.T):
                px = scu.getpixel((x, y))
                if px[3] == 0:
                    continue
                nm = names.get(px[:3])
                if nm and nm.rsplit("-", 1)[0] == "leaf":
                    svals.append(int(nm.rsplit("-", 1)[1]))
        fmean = sum(k for _, _, k in flat) / len(flat)
        if svals and sum(svals) / len(svals) < fmean:
            lower += 1
    assert lower >= 10, f"the sculpted fringe is deeper than the flat one on {lower}/12 seeds"


def _wood_shades(seed, ramp="bark"):
    img = tg.Image.new("RGBA", (tg.T, tg.T), tg.CLEAR)
    tg.paint_wood(img, 0, 0, seed, ramp)
    names = {v[:3]: k for k, v in tg.PAL.items()}
    seen = {}
    for x in range(tg.T):
        for y in range(tg.T):
            nm = names.get(img.getpixel((x, y))[:3])
            if nm and nm.rsplit("-", 1)[0] == ramp:
                seen[int(nm.rsplit("-", 1)[1])] = seen.get(int(nm.rsplit("-", 1)[1]), 0) + 1
    return seen


def test_paint_wood_has_surface_value_variation():
    # The wood face must span several shades with no single shade swamping it, so
    # it reads as mottled heartwood, not a flat grain field. (Removing the patch
    # term collapses it toward two shades and fails the spread or the dominance.)
    seen = _wood_shades(11)
    assert len(seen) >= 3, f"the wood face spans >=3 shades, got {sorted(seen)}"
    total = sum(seen.values())
    assert max(seen.values()) / total < 0.80, "no single wood shade swamps the face"


def _bough(seed):
    img = tg.Image.new("RGBA", (tg.T, tg.T), tg.CLEAR)
    tg.paint_bough(img, 0, 0, seed, "bark")
    return img


def _longest_run(cells, step):
    """The longest straight run in a wrapping tile's set of cells, along `step`."""
    T, best = tg.T, 0
    for x, y in cells:
        if ((x - step[0]) % T, (y - step[1]) % T) in cells:
            continue
        n = 1
        while n < T and ((x + step[0] * n) % T, (y + step[1] * n) % T) in cells:
            n += 1
        best = max(best, n)
    return best or (T if cells else 0)


def test_bough_bark_is_plates_not_stripes():
    # The pass 610 grade read the High Boughs' terrain as "flat vertical brown
    # stripes": paint_wood's strands, a column of one value from the top of a wall
    # to its foot. A bough is now plates of one body value between furrows that
    # fork (bible 12.92). (Painting the boughs with paint_wood again fails the
    # body share: the strands were two values, about half a tile each.)
    T = tg.T
    furrow = {(x, y) for x in range(T) for y in range(T) if tg.bough_furrow(x, y)}
    share = len(furrow) / (T * T)
    assert 0.10 < share < 0.22, f"furrows are lines, not a field: {share:.3f} of the tile"
    assert _longest_run(furrow, (0, 1)) <= 2 * T // 3, "no furrow runs straight down for more than two thirds of a tile"
    assert _longest_run(furrow, (1, 0)) <= T // 4, "no furrow runs straight across for more than a quarter"
    sizes = [sum(tg.bough_plate(x, y) == i for x in range(T) for y in range(T)) for i in range(len(tg.BOUGH_PLATES))]
    assert min(sizes) >= 60, f"no plate is a sliver: {sizes}"
    assert max(sizes) >= 1.5 * min(sizes), f"the plates are uneven (even ones made a honeycomb): {sizes}"
    body = tg.c("bark-4")
    for seed in (11, 58, 201, 202, 203):
        img = _bough(seed)
        n = sum(img.getpixel((x, y)) == body for x in range(T) for y in range(T))
        assert n / (T * T) > 0.7, f"seed {seed}: one body value fills the plates, got {n / (T * T):.2f}"
        dark = {(x, y) for x in range(T) for y in range(T) if img.getpixel((x, y)) == tg.c("bark-2")}
        assert len(furrow - dark) <= 12, f"seed {seed}: every furrow is drawn (a sprig may cover a few pixels)"
        assert _longest_run(dark, (0, 1)) <= 2 * T // 3, f"seed {seed}: a check does not turn a furrow into a stripe"


def test_bough_plates_run_on_across_every_seam():
    # The layout is the same in every tile and wraps, so no seam cuts a plate:
    # across a seam the two pixels are one plate's unless a furrow runs there,
    # exactly as inside the tile. The seed changes no pixel in the two rows and
    # columns at a tile's edge except a mark that stays on its own plate.
    T = tg.T
    for k in range(T):
        assert tg.bough_plate(T, k) == tg.bough_plate(0, k) and tg.bough_plate(k, T) == tg.bough_plate(k, 0), "the layout wraps"
    a, b = _bough(201), _bough(203)
    for k in range(T):
        for x, y in ((0, k), (T - 1, k), (k, 0), (k, T - 1)):
            if tg.bough_furrow(x, y):
                assert a.getpixel((x, y)) == b.getpixel((x, y)), f"a furrow at the seam is the same in every tile ({x},{y})"
    assert a.tobytes() != b.tobytes(), "the seed still varies the marks"


def test_bough_trim_is_notched_at_a_furrow():
    # The rind under a bough's cap was notched where two of paint_wood's strands
    # met. It is notched where a furrow of the bark below meets it.
    T, D = tg.T, tg.D
    img = tg.Image.new("RGBA", (T, T), tg.CLEAR)
    tg.paint_tile(img, 0, 0, tg.EDGE_TOP, "boughs", 61)
    y = tg.COURSE_TOP * D + D   # the band, between the lit line and the shadow line
    row = tg.COURSE_TOP * D + 3 * D
    notched = {x for x in range(T) if img.getpixel((x, y)) == tg.c(tg.TRIM_TONES["boughs"][0][2])}
    meets = {x for x in range(T) if tg.bough_plate(x, row) != tg.bough_plate((x - 1) % T, row)}
    assert notched and meets <= notched, f"a notch at every furrow: {sorted(meets)} in {sorted(notched)}"
    assert len(notched) <= 3 * len(meets), "and nowhere else"


def test_shipped_boughs_atlas_is_fresh():
    shipped = tg.Image.open(tg.TILES / "boughs.png").convert("RGBA")
    assert shipped.tobytes() == _build_atlas("boughs").tobytes(), "assets/tiles/boughs.png is stale"


def _build_atlas(zone="gym"):
    """Builds `zone`'s atlas into a temp dir and returns the PIL image."""
    import tempfile
    from pathlib import Path as _P
    orig = tg.TILES
    try:
        tg.TILES = _P(tempfile.mkdtemp()) / "tiles"
        tg.build_tileset(zone)
        return tg.Image.open(tg.TILES / f"{zone}.png").convert("RGBA")
    finally:
        tg.TILES = orig


def _tile(img, cx, cy):
    T = tg.T
    return img.crop((cx * T, cy * T, cx * T + T, cy * T + T))


def _differ(a, b):
    return a.tobytes() != b.tobytes()


def test_atlas_has_the_variant_row():
    # The atlas must carry row 7 (8 rows of 32 px tiles), or the factory's variant
    # coords would point past the texture. (Leaving the atlas at 7 rows fails here.)
    img = _build_atlas()
    assert img.size[1] == tg.T * 10, f"atlas is 10 rows tall (the variant row, the edge row (12.53) and the haunch row (12.78)), got {img.size}"


def test_full_variants_differ_from_the_base_and_each_other():
    # The three surface variants (row 7, cols 0-2) must each be a distinct masonry
    # pattern, else scattering them would still read as one repeated tile.
    img = _build_atlas()
    masks = tg.blob_masks()
    full_i = masks.index(255)
    base = _tile(img, full_i % 8, full_i // 8)
    v = [_tile(img, k, 7) for k in range(3)]
    for k, var in enumerate(v):
        assert _differ(base, var), f"FULL variant {k} differs from the base FULL tile"
    assert _differ(v[0], v[1]) and _differ(v[1], v[2]), "the three FULL variants differ from each other"


def test_mid_and_deep_variants_are_darker_than_their_surface():
    # The row-7 MID/DEEP variants (cols 3-4, 5-6) carry the same darkening as the
    # row-6 interiors, so a darkened field does not mix bright and dark tiles.
    img = _build_atlas()

    def mean(t):
        data = t.tobytes()  # RGBA bytes
        tot = cnt = 0
        for i in range(0, len(data), 4):
            if data[i + 3]:
                tot += data[i] + data[i + 1] + data[i + 2]
                cnt += 1
        return tot / max(1, cnt)

    surface = mean(_tile(img, 0, 7))  # a bright FULL variant
    mid = mean(_tile(img, 3, 7))
    deep = mean(_tile(img, 5, 7))
    assert mid < surface, f"MID variant ({mid:.0f}) is darker than the surface ({surface:.0f})"
    assert deep < mid, f"DEEP variant ({deep:.0f}) is darker than the MID variant ({mid:.0f})"


def _fore(zone):
    """One zone's foreground image and its alpha-band measurements (bible 12.11)."""
    img = tg.foreground(zone)
    w, h = img.size
    q = h // 4
    a = img.getchannel("A")

    def opaque(region):
        return sum(region.histogram()[1:])  # alpha > 0

    top = opaque(a.crop((0, 0, w, q)))
    bot = opaque(a.crop((0, h - q, w, h)))
    bottom_row = a.crop((0, h - 1, w, h)).histogram()
    maxch = max(ch[1] for ch in img.convert("RGB").getextrema())
    return {"w": w, "h": h, "q": q, "top": top, "bot": bot,
            "bottom_clear": bottom_row[0], "maxch": maxch}


def test_foreground_exists_for_every_shipped_zone():
    # Every playable zone gets a foreground silhouette; the gym and any new zone
    # has none (Backdrop falls back to no fore layer).
    shipped = ["hearthroot", "heartwood", "tower", "haar", "boughs",
               "vorrhallow", "evercrown", "sunken", "spires"]
    for z in shipped:
        assert z in tg.FORE_KIND, f"{z} has a foreground silhouette kind"
    assert "gym" not in tg.FORE_KIND, "the gym has no foreground"


def test_foreground_is_bottom_weighted_and_clear_up_top():
    # The silhouette hugs the view bottom; the top of the frame stays clear so the
    # centre of the screen is readable in combat. (Filling the top band instead of
    # the bottom — mutating _fore_fill's range — fails the bottom-weighting.)
    for z in tg.FORE_KIND:
        m = _fore(z)
        assert m["bot"] > m["top"] * 5, f"{z}: bottom ({m['bot']}) far outweighs top ({m['top']})"
        top_frac = m["top"] / (m["w"] * m["q"])
        assert top_frac < 0.05, f"{z}: top quarter is {top_frac:.3f} opaque — not clear enough"


def test_foreground_band_reaches_the_very_bottom():
    # The ground band must fill the bottom edge, or the foreground would float.
    for z in tg.FORE_KIND:
        m = _fore(z)
        assert m["bottom_clear"] == 0, f"{z}: the bottom row has {m['bottom_clear']} transparent pixels"


def test_foreground_is_a_dark_silhouette():
    # An unlit near-black silhouette: no opaque pixel is brighter than the night
    # shades it is drawn in. (Painting it in a lit colour fails here.)
    for z in tg.FORE_KIND:
        m = _fore(z)
        # Under 76: the lit edge is step 1 of the zone's ramp (12.132), 72 at most.
        assert m["maxch"] < 76, f"{z}: brightest channel {m['maxch']} is too light for a silhouette"


def test_near_layers_wear_their_zones_hue():
    # Design bible 12.132 (pass 656): the pass 655 grade saw the foot's masses as
    # grey shapes that "belong to no zone"; every zone drew them in night-0. Each
    # zone's foreground and hanging frame are now the darkest step of its own ramp
    # with a lit edge one step up: the woods lean green, the Haar blue, the
    # Evercrown wine, the hearth zones warm. The mass's opaque pixels lean the
    # zone's way on average, and its lit edge is brighter than its body.
    lean = {
        "leaf": lambda r, g, b: g > r + 4 and g > b + 4,
        "sky": lambda r, g, b: b > r + 4,
        "crystal": lambda r, g, b: r > g + 4 and b > g + 4,
        "bark": lambda r, g, b: r > b + 4 and r > g + 4,
        "stone": lambda r, g, b: b >= r,
        # Weathered stone (12.168): a warm grey, never brick red.
        "ash": lambda r, g, b: r >= b and r - min(g, b) <= 8,
    }
    want = {"heartwood": "leaf", "boughs": "leaf", "haar": "sky", "sunken": "sky",
            "vorrhallow": "sky", "evercrown": "crystal", "tower": "stone", "trials": "stone",
            "hearthroot": "ash", "spires": "ash"}
    # The stone cities' rafters are timber (12.121), their foot fallen stone.
    want_frame = dict(want, hearthroot="bark", spires="bark")
    for z in tg.FORE_TONES:
        for name, img, ramp, (body, rim) in (
                ("foreground", tg.foreground(z), want[z], tg.FORE_TONES[z]),
                ("frame", tg.hanging(z), want_frame[z], tg.HANG_TONES[z])):
            px = [p for p in img.getdata() if p[3] >= 150]
            assert px, f"{z} {name}: nothing opaque"
            r = sum(p[0] for p in px) / len(px)
            g = sum(p[1] for p in px) / len(px)
            b = sum(p[2] for p in px) / len(px)
            assert lean[ramp](r, g, b), f"{z} {name}: mean ({r:.0f}, {g:.0f}, {b:.0f}) does not lean {ramp}"
            bright = max(max(p[:3]) for p in px)
            body_max = max(tg.c(body)[:3])
            assert bright > body_max + 20, f"{z} {name}: no lit edge over the body ({bright} vs {body_max})"
    assert set(tg.FORE_TONES) == set(tg.FORE_KIND), "every fringe zone has its tones"


def test_foreground_stays_a_low_fringe():
    # The grade of pass 535: posts and reeds up to 128 px tall stood over the play
    # layer as black bars. No silhouette rises more than FORE_MAX_RISE world pixels
    # above the band (bible 12.29; Backdrop.FORE_MAX_RISE mirrors it), except the
    # broad near masses of 12.127, which stay under MOUND_RISE and inside their spans.
    base = tg.FORE_FLOOR - tg.FORE_BAND
    for z in tg.FORE_KIND:
        img = tg.foreground(z)
        bbox = img.getchannel("A").getbbox()
        rise = (base - bbox[1]) / tg.D
        assert rise <= tg.MOUND_RISE, f"{z}: silhouettes rise {rise:.1f} px, over {tg.MOUND_RISE}"
        spans = tg.mound_spans(z)
        a = img.getchannel("A").load()
        for y in range(base - tg.MOUND_RISE * tg.D, base - tg.FORE_MAX_RISE * tg.D):
            for x in range(tg.BG_W):
                if a[x, y] and not any(sx <= x < sx + sw for sx, sw in spans):
                    raise AssertionError(f"{z}: a fringe shape rises over FORE_MAX_RISE at x {x}")


def test_the_foot_of_the_view_holds_broad_masses():
    # The grade of pass 650: no foreground occluders at the screen's foot, and the
    # ground's top line straight across the frame (bible 12.127). Every zone sets
    # two or more broad masses of its matter that rise well past the low fringe;
    # each is a mound, solid across MOUND_MIN_SPAN * 3 at least at half its bank's
    # height (never a post; half the fringe's until pass 669 lowered the bank, 12.146), at most MOUND_MAX_COVER of the width carries anything
    # above the fringe, and a clear run of MOUND_CLEAR_RUN stays there.
    base = tg.FORE_FLOOR - tg.FORE_BAND
    for z in tg.FORE_KIND:
        img = tg.foreground(z)
        a = img.getchannel("A").load()
        spans = tg.mound_spans(z)
        assert len(spans) >= 2, f"{z}: {len(spans)} masses at the foot, want two or more"
        for sx, sw in spans:
            peak = min((y for x in range(sx, sx + sw) for y in range(base - tg.MOUND_RISE * tg.D, base)
                        if a[x % tg.BG_W, y] >= tg.MOUND_RIM_A - 1), default=base)
            assert (base - peak) / tg.D >= tg.FORE_MAX_RISE + 8,                 f"{z}: the mass at {sx} rises {(base - peak) / tg.D:.0f} px, not past the fringe"
            row = base - (tg.MOUND_BANK[0] // 2) * tg.D
            run = best = 0
            for x in range(sx, sx + sw):
                run = run + 1 if a[x % tg.BG_W, row] >= tg.MOUND_RIM_A - 1 else 0
                best = max(best, run)
            assert best >= 3 * tg.MOUND_MIN_SPAN * tg.D, f"{z}: the mass at {sx} is no mound ({best} px solid)"
        over = [any(a[x, y] for y in range(base - tg.MOUND_RISE * tg.D, base - tg.FORE_MAX_RISE * tg.D))
                for x in range(tg.BG_W)]
        cover = sum(over) / tg.BG_W
        assert cover <= tg.MOUND_MAX_COVER, f"{z}: {cover:.2f} of the width rises over the fringe"
        doubled = over + over
        run = best = 0
        for o in doubled:
            run = 0 if o else run + 1
            best = max(best, run)
        assert min(best, tg.BG_W) >= tg.MOUND_CLEAR_RUN * tg.D, f"{z}: the clearest run is {best // tg.D} px"


def test_a_near_mass_is_built_of_its_matter():
    # The grade of pass 660: the foot's masses read as "blobby stains", smooth
    # domes in one flat tone (bible 12.137). Now each is a low bank with its matter
    # carrying the height: over the bank, a mass is pieces with air between them
    # (at most MOUND_OPEN of its span solid in any row there), the pieces still
    # rise past the fringe, and they are lit on their edges in the rim tone. A
    # heap of blocks is the one matter that stacks solid (MOUND_OPEN_BLOCKS).
    assert tg.MOUND_BANK[1] < tg.FORE_MAX_RISE, "the bank under a mass stays under the fringe's top"
    base = tg.FORE_FLOOR - tg.FORE_BAND
    for z in tg.FORE_KIND:
        img = tg.foreground(z)
        a = img.getchannel("A").load()
        px = img.load()
        rim = tg.c(tg.FORE_TONES[z][1], tg.MOUND_RIM_A)
        most = tg.MOUND_OPEN_BLOCKS if tg.FORE_KIND[z] in tg.MOUND_STACKED else tg.MOUND_OPEN
        for sx, sw in tg.mound_spans(z):
            lit = 0
            for wy in range(tg.FORE_MAX_RISE, tg.MOUND_RISE):  # over the fringe, over the bank
                y = base - wy * tg.D
                solid = sum(1 for x in range(sx, sx + sw) if a[x % tg.BG_W, y] >= tg.MOUND_RIM_A - 1)
                assert solid <= most * sw,                     f"{z}: the mass at {sx} is {solid / sw:.2f} solid {wy} px up, a dome not its matter"
                lit += sum(1 for x in range(sx, sx + sw) if px[x % tg.BG_W, y] == rim)
            assert lit >= 5 * tg.D, f"{z}: the pieces of the mass at {sx} carry {lit} lit pixels"


def _stakes(img, base):
    """World columns of the foot whose top stands STAKE_RISE px or more over the
    top STAKE_REACH px to both sides: a post, a stub or a spike, not a mound."""
    a = img.getchannel("A").load()
    tops = []
    for wx in range(tg.BG_W // tg.D):
        h = 0
        for y in range(base - tg.MOUND_RISE * tg.D, base):
            if a[wx * tg.D, y]:
                h = (base - y) // tg.D
                break
        tops.append(h)
    n = len(tops)
    # a joint one or two pixels wide between stones is not a gap in the mass
    tops = [max(tops[(wx + d) % n] for d in (-1, 0, 1)) for wx in range(n)]
    return [wx for wx in range(n)
            if tops[wx] - max(tops[(wx - 5) % n], tops[(wx + 5) % n]) >= 8]


def test_the_town_foot_is_fallen_masonry_not_stakes():
    # The grade of pass 680 named "foreground stakes along the bottom edge": in
    # Hearthroot and the Spires the low fringe was a row of thin timber stubs on
    # a sagging rail, and each near mass a broken post with planks leaning on it,
    # so the frame's foot read as stakes (bible 12.162). Both are now fallen
    # dressed stone: blocks wider than tall along the fringe, and a broken stretch
    # of wall laid in courses over each mass. No column of the foot stands 8 px or
    # more over the ground 5 px to both sides of it.
    base = tg.FORE_FLOOR - tg.FORE_BAND
    for z in ("hearthroot", "spires"):
        assert tg.FORE_KIND[z] == "masonry", f"{z}: the foot is {tg.FORE_KIND[z]}, not masonry"
        img = tg.foreground(z)
        st = _stakes(img, base)
        assert not st, f"{z}: {len(st)} columns of the foot stand up as stakes (first at {st[:5]})"
        # The wall is laid in courses: over the fringe each mass shows joints, so
        # more than one lit top edge crosses a column of it.
        a = img.getchannel("A").load()
        px = img.load()
        rim = tg.c(tg.FORE_TONES[z][1], tg.MOUND_RIM_A)
        for sx, sw in tg.mound_spans(z):
            coursed = 0
            for x in range(sx, sx + sw, tg.D):
                edges, prev = 0, False
                for y in range(base - tg.MOUND_RISE * tg.D, base - tg.MOUND_BANK[1] * tg.D):
                    lit = px[x % tg.BG_W, y] == rim
                    edges += lit and not prev
                    prev = lit
                coursed += edges >= 3
            assert coursed >= 20, f"{z}: the mass at {sx} shows {coursed} coursed columns, no laid wall"


def test_the_stone_cities_foot_is_grey_stone_not_red_brick():
    # The grade of pass 690 named "flat red-brick foreground blocks in the plaza,
    # the sky steps and the Spires hit": the fallen masonry of 12.162 kept the
    # bark ramp of the timber it replaced. It is now the weathered ash ramp, and
    # every wall stone has a dressed face (bible 12.168): a half tone under its
    # lit top and in from its lit west edge, so it reads as a block, not a tile.
    for z in ("hearthroot", "spires"):
        img = tg.foreground(z)
        px = [p for p in img.getdata() if p[3] >= 150]
        red = [p for p in px if p[0] > max(p[1], p[2]) + 10]
        assert not red, f"{z}: {len(red)} pixels of the foot are brick red (first {red[:3]})"
        body, rim = tg.c(tg.FORE_TONES[z][0]), tg.c(tg.FORE_TONES[z][1])
        half = tuple((body[i] + rim[i]) // 2 for i in range(3))
        n = sum(1 for p in px if p[:3] == half)
        n_rim = sum(1 for p in px if p[:3] == rim[:3])
        assert 2 * n >= n_rim, f"{z}: {n} dressed-face pixels against {n_rim} lit ones, the stones are flat"
    # The rafters overhead are still timber.
    for z in ("hearthroot", "spires"):
        assert tg.HANG_TONES[z][0].startswith("bark"), f"{z}: the rafters are not timber"


def _points(img, base):
    """World columns of the foot that end in a point: their top stands 3 px or
    more over the top 2 px to both sides (a shard's tip; a broken stump's slant
    or a bite out of its break never does both)."""
    a = img.getchannel("A").load()
    tops = []
    for wx in range(tg.BG_W // tg.D):
        h = 0
        for y in range(base - tg.MOUND_RISE * tg.D, base):
            if a[wx * tg.D, y]:
                h = (base - y) // tg.D
                break
        tops.append(h)
    n = len(tops)
    return [wx for wx in range(n) if tops[wx] > 4
            and tops[wx] - tops[(wx - 2) % n] >= 3 and tops[wx] - tops[(wx + 2) % n] >= 3]


def test_the_flooded_halls_foot_is_drowned_columns_not_spikes():
    # The grade of pass 685 named "the flooded hall's dark foreground" (bible
    # 12.167): Vorrhallow shared the Evercrown's crystal fringe, and its dark
    # pointed shards over the flooded floor read as a second row of the hall's
    # spike traps. Its foot is now the broken stumps of the hall's columns: no
    # column of it ends in a point or stands up as a stake, every stump and
    # column is fluted (lit flutes on its west half), and the near water's line
    # is lit across them FLOOD_LINE px over the band.
    base = tg.FORE_FLOOR - tg.FORE_BAND
    assert tg.FORE_KIND["vorrhallow"] == "flooded", f"the hall's foot is {tg.FORE_KIND['vorrhallow']}"
    assert tg.FORE_KIND["evercrown"] == "crystal", "the Evercrown keeps its crystal"
    img = tg.foreground("vorrhallow")
    pts = _points(img, base)
    assert not pts, f"{len(pts)} columns of the hall's foot end in a point (first at {pts[:5]})"
    st = _stakes(img, base)
    assert not st, f"{len(st)} columns of the hall's foot stand up as stakes (first at {st[:5]})"
    px = img.load()
    body, rim = tg.FORE_TONES["vorrhallow"]
    rim_rgb = tg.c(rim)[:3]
    # The water's line: over most of the foot's stone it is lit, not the body.
    wy = base - tg.FLOOD_LINE * tg.D
    stone = [x for x in range(0, tg.BG_W, tg.D) if px[x, wy - 3 * tg.D][3]]
    lit = [x for x in stone if px[x, wy][:3] == rim_rgb]
    assert len(stone) > 40 and len(lit) >= 0.5 * len(stone),         f"the water's line is lit on {len(lit)} of {len(stone)} columns of stone"
    # Each mass is a fluted shaft: over the fringe, rows cross three or more lit
    # flutes (or edges) within it.
    for sx, sw in tg.mound_spans("vorrhallow"):
        fluted = 0
        for wy2 in range(tg.FORE_MAX_RISE + 2, tg.FORE_MAX_RISE + 14):
            y = base - wy2 * tg.D
            runs, prev = 0, False
            for x in range(sx, sx + sw, tg.D):
                on = px[x % tg.BG_W, y][:3] == rim_rgb and px[x % tg.BG_W, y][3] == 255
                runs += on and not prev
                prev = on
            fluted += runs >= 3
        assert fluted >= 8, f"the mass at {sx} is fluted in {fluted} rows, no column"
    # The old crystal fringe would fail: it is pointed.
    old = tg.Image.new("RGBA", (tg.BG_W, tg.BG_H), (0, 0, 0, 0))
    import random
    rng = random.Random(3)
    x = 0
    while x < tg.BG_W:
        x += tg._fore_crystal(old, x, base, rng)
    assert _points(old, base), "the point check finds a shard's tip"


def test_a_near_mass_is_solid_low_banked_and_lit_along_its_top():
    # The grade of pass 665 still saw "black foreground blobs at the frame's foot"
    # (bible 12.146): each mass was see-through (alpha 236), so the lit floor showed
    # through it like a stain, its bank 26 to 32 px tall was most of it at 1x, and
    # its pieces merged into one dark shape. Now a mass is opaque, its bank a low
    # foot, already open above it, and every piece is lit along its top edge.
    assert tg.MOUND_A == 255 and tg.MOUND_RIM_A == 255, "a near mass is opaque"
    assert tg.MOUND_BANK[1] <= 18, f"the bank rises to {tg.MOUND_BANK[1]} px, not a low foot"
    base = tg.FORE_FLOOR - tg.FORE_BAND
    for z in tg.FORE_KIND:
        img = tg.foreground(z)
        a = img.getchannel("A").load()
        px = img.load()
        body = tg.c(tg.FORE_TONES[z][0], 255)
        rim = tg.c(tg.FORE_TONES[z][1], 255)
        most = tg.MOUND_OPEN_BLOCKS if tg.FORE_KIND[z] in tg.MOUND_STACKED else tg.MOUND_OPEN
        for sx, sw in tg.mound_spans(z):
            for wy in range(tg.MOUND_BANK[1] + 4, tg.MOUND_RISE):
                y = base - wy * tg.D
                xs = [x % tg.BG_W for x in range(sx, sx + sw)]
                if wy > tg.FORE_MAX_RISE:  # over the fringe only the mass draws
                    half = [x for x in xs if 0 < a[x, y] < 255]
                    assert not half, f"{z}: the mass at {sx} is see-through {wy} px up"
                solid = sum(1 for x in xs if a[x, y] == 255)
                assert solid <= most * sw,                     f"{z}: the mass at {sx} is {solid / sw:.2f} solid {wy} px up, a dome over a low bank"
            dark_tops = 0
            for x in range(sx, sx + sw):
                xx = x % tg.BG_W
                for y in range(base - tg.MOUND_RISE * tg.D, base - tg.FORE_MAX_RISE * tg.D):
                    if a[xx, y] == 255:
                        dark_tops += px[xx, y] == body
                        break
            assert dark_tops == 0, f"{z}: {dark_tops} columns of the mass at {sx} end in an unlit top"


def test_the_hanging_frame_frames_the_top_without_a_band():
    # The grade of pass 640: no foreground layer frames the rooms. Every zone with
    # a low fringe also has a frame hanging into the top of the view (bible
    # 12.121): it reaches the top edge, drops no deeper than HANG_MAX_DROP, is a
    # dark silhouette, and leaves air between its clusters (no band across the
    # width, Sean's 2026-11-09 note, 12.25): at most HANG_MAX_COVER of the top row
    # is covered, and somewhere a run of 80 world px is clear.
    assert set(tg.HANG_KIND) == set(tg.FORE_KIND), "every fringe zone has a frame"
    for z in tg.HANG_KIND:
        img = tg.hanging(z)
        a = img.getchannel("A")
        bbox = a.getbbox()
        assert bbox is not None and bbox[1] == 0, f"{z}: the frame hangs from the top edge"
        drop = bbox[3] / tg.D
        assert 20 < drop <= tg.HANG_MAX_DROP, f"{z}: drops {drop:.1f} px (over 20, at most {tg.HANG_MAX_DROP})"
        row = [a.getpixel((x, 0)) > 0 for x in range(img.width)]
        cover = sum(row) / len(row)
        assert 0.1 <= cover <= tg.HANG_MAX_COVER, f"{z}: covers {cover:.2f} of the top row"
        best = run = 0
        for v in row + row:  # the layer wraps sideways
            run = 0 if v else run + 1
            best = max(best, run)
        assert best >= 80 * tg.D, f"{z}: the widest clear run is {best / tg.D:.0f} px"
        maxch = max(ch[1] for ch in img.convert("RGB").getextrema())
        assert maxch < 76, f"{z}: brightest channel {maxch} is too light for a silhouette"


def _ridge(zone):
    """One zone's ridge image (bible 12.12) and its silhouette measurements: the
    first opaque y per column (the crest line), the sky clear above, the band at
    the very bottom, the brightest channel, and the seam jump against the roughest
    interior join."""
    img = tg.ridge(zone)
    w, h = img.size
    q = h // 4
    a = img.getchannel("A")
    firsts = [h] * w
    seen = 0
    data = a.tobytes()  # row-major alpha bytes
    for y in range(h):
        base = y * w
        for x in range(w):
            if firsts[x] == h and data[base + x]:
                firsts[x] = y
                seen += 1
        if seen == w:
            break
    jumps = [abs(firsts[x] - firsts[x - 1]) for x in range(1, w)]
    return {
        "w": w, "h": h, "q": q,
        "top": sum(a.crop((0, 0, w, q)).histogram()[1:]),
        "bottom_clear": a.crop((0, h - 1, w, h)).histogram()[0],
        "maxch": max(ch[1] for ch in img.convert("RGB").getextrema()),
        "horizon": sum(firsts) / w,
        "wrap_jump": abs(firsts[0] - firsts[-1]),
        "max_interior_jump": max(jumps),
    }


def test_ridge_exists_for_every_shipped_zone():
    # Every playable zone gets a distant ridge layer; the gym and any new zone has
    # none (Backdrop falls back to no ridge layer).
    shipped = ["hearthroot", "heartwood", "tower", "haar", "boughs",
               "vorrhallow", "evercrown", "sunken", "spires"]
    for z in shipped:
        assert z in tg.RIDGE_KIND, f"{z} has a ridge kind"
        assert z in tg.RIDGE_COLOR, f"{z} has a ridge colour"
    assert "gym" not in tg.RIDGE_KIND, "the gym has no ridge"


def test_ridge_is_horizon_weighted_and_clear_above():
    # The ridgeline sits at the horizon (RIDGE_BASE), its crest rising above and a
    # solid distant ground filled below; the sky above the crest stays clear so
    # the far layer grades through. (Filling from the top instead fails this.)
    # A hall stands under a roof, so it fills the view up to it (bible 12.266, 12.269, 12.276): each has a test of its own.
    for z in tg.RIDGE_KIND:
        if tg.RIDGE_KIND[z] in ("hall", "kings", "bloom"):
            continue
        m = _ridge(z)
        top_frac = m["top"] / (m["w"] * m["q"])
        assert top_frac < 0.02, f"{z}: top quarter is {top_frac:.3f} opaque — the sky is not clear"
        assert tg.RIDGE_BASE - 120 * tg.D < m["horizon"] < tg.RIDGE_BASE + 8 * tg.D, \
            f"{z}: crest line {m['horizon']:.0f} is not around the horizon {tg.RIDGE_BASE}"


def test_ridge_reaches_the_bottom_edge():
    # The distant ground fills to the bottom edge, so the ridge never floats with a
    # hard lower seam. (Clipping the fill short fails this.)
    for z in tg.RIDGE_KIND:
        assert _ridge(z)["bottom_clear"] == 0, f"{z}: the bottom row has transparent pixels"


def test_ridge_is_a_dark_tinted_silhouette():
    # A receded silhouette in a dark shade of the zone's ramp: darker than the lit
    # gameplay layer, so the haze can push it back without it competing. (Painting
    # it in a lit colour fails here.)
    for z in tg.RIDGE_KIND:
        m = _ridge(z)
        assert m["maxch"] < 150, f"{z}: brightest channel {m['maxch']} is too light for a receding ridge"


def test_ridge_colours_are_dark_palette_shades():
    # The body and rim are master-palette names, the body a dark shade (index <= 2)
    # and the rim one step lighter, so the ridge reads as a crest-lit silhouette.
    for z, (body, rim) in tg.RIDGE_COLOR.items():
        assert body in tg.PAL and rim in tg.PAL, f"{z}: ridge colours are palette names"
        bi = int(body.rsplit("-", 1)[1])
        ri = int(rim.rsplit("-", 1)[1])
        assert bi <= 2, f"{z}: ridge body {body} is a dark shade"
        assert ri == bi + 1, f"{z}: ridge rim {rim} is one step lighter than the body {body}"


def test_ridge_is_seamless_at_the_seam():
    # The layer repeats sideways, so the crest at column 0 must continue from the
    # last column with no cut: the roll is built from whole-cycle sines and the
    # teeth wrap, so the seam join is no rougher than the roughest interior join.
    # (Clamping the teeth to the edge instead of wrapping fails this.)
    for z in tg.RIDGE_KIND:
        m = _ridge(z)
        assert m["wrap_jump"] <= m["max_interior_jump"], \
            f"{z}: the seam jump {m['wrap_jump']} exceeds the roughest interior join {m['max_interior_jump']}"


# --- A run leaves unchanged pictures alone (pass 600) ------------------------------
def test_a_run_leaves_an_unchanged_picture_alone():
    # Pillow on this PC encodes an unchanged picture to other bytes than the
    # committed one, so every whole run rewrote five mid layers that no painter had
    # touched (passes 563 and 584). save_png writes only when the pixels change.
    # (Saving unconditionally fails the second and third checks.)
    import tempfile
    from PIL import Image
    with tempfile.TemporaryDirectory() as d:
        p = Path(d) / "picture.png"
        img = Image.new("RGBA", (8, 8), (10, 20, 30, 255))
        assert tg.save_png(img, p), "a new picture is written"
        # The committed file: the same pixels, encoded another way.
        img.save(p, optimize=True, compress_level=1)
        committed = p.read_bytes()
        assert not tg.save_png(img.copy(), p), "the same pixels are not written again"
        assert p.read_bytes() == committed, "and the committed bytes are left as they are"
        changed = img.copy()
        changed.putpixel((0, 0), (200, 0, 0, 255))
        assert tg.save_png(changed, p), "a changed picture is written"
        with Image.open(p) as back:
            assert back.convert("RGBA").getpixel((0, 0)) == (200, 0, 0, 255), "with its change"


# --- The ridge's body (bible 12.83, pass 598) --------------------------------------
def _ridge_planes(zone):
    """One zone's ridge, measured per column: the far crest y, the y where the
    opaque near plane starts, the far plane's pixels between them that are not
    the flat body, and the far plane's distant-light pixels."""
    img = tg.ridge(zone)
    a = img.getchannel("A").load()
    px = img.load()
    w, h = img.size
    body, _ = tg.RIDGE_COLOR[zone]
    flat = tg.c(body)[:3]
    light = tg.RIDGE_LIGHT.get(zone)
    # A light is laid at 230 over the body or a wall's tone: it stays within a few steps of its colour.
    lit_rgb = tg.c(light)[:3] if light else None
    far, near = [], []
    varied = total = lit = 0
    for x in range(w):
        y = 0
        while y < h and a[x, y] == 0:
            y += 1
        far.append(y)
        y += 2 * tg.D
        while y < h and a[x, y] != 255:
            y += 1
        near.append(y)
        for yy in range(far[-1] + 1, y):
            total += 1
            rgb = px[x, yy][:3]
            varied += rgb != flat
            lit += lit_rgb is not None and max(abs(a_ - b_) for a_, b_ in zip(rgb, lit_rgb)) <= 16
    return {"far": far, "near": near, "varied": varied / max(1, total), "lit": lit}


def test_ridge_steps_into_two_planes():
    # The grade after pass 595 read the ridge as a flat silhouette with an empty
    # stretch below its crest. A second, nearer crest now runs the whole width,
    # well below the far one, and opaque to the bottom. (Painting one plane, as
    # before pass 598, fails here: nothing below the crest is opaque.)
    for z in tg.RIDGE_KIND:
        m = _ridge_planes(z)
        gaps = [n - f for f, n in zip(m["far"], m["near"])]
        assert min(gaps) >= 12 * tg.D, f"{z}: the near crest comes within {min(gaps) / tg.D:.0f} px of the far one"
        assert sum(gaps) / len(gaps) >= 50 * tg.D, f"{z}: the near crest sits only {sum(gaps) / len(gaps) / tg.D:.0f} px below"
        assert max(m["near"]) < tg.BG_H, f"{z}: the near plane does not reach every column"


def test_ridge_far_plane_is_not_one_flat_colour():
    # Mist, lit faces and the zone's distant detail break the far plane: at least
    # an eighth of it is something other than the flat body. (Removing the mist,
    # the faces and the detail leaves it flat and fails here.)
    for z in tg.RIDGE_KIND:
        share = _ridge_planes(z)["varied"]
        assert share >= 0.12, f"{z}: only {share:.3f} of the far plane differs from the flat body"


# --- Form in a natural ridge (bible 12.111, pass 635) -----------------------------
def _far_plane_lumas(zone):
    """The luma of every other column's far-plane pixels, between the crest and the
    opaque near plane."""
    img = tg.ridge(zone)
    a = img.getchannel("A").load()
    px = img.load()
    w, h = img.size
    vals = []
    for x in range(0, w, 2):
        y = 0
        while y < h and a[x, y] == 0:
            y += 1
        top = y
        y += 2 * tg.D
        while y < h and a[x, y] != 255:
            y += 1
        for yy in range(top + 1, y):
            r, g, b, _ = px[x, yy]
            vals.append(0.299 * r + 0.587 * g + 0.114 * b)
    return sorted(vals)


def test_a_natural_ridge_is_not_one_value():
    # The pass 630 grade read the woods, hills and crags as "muddy one-value cutouts":
    # past the thin lit faces each far plane was one colour (its middle 80 percent
    # spanned 4 to 8 steps of luma, an eighth of its lightest value). The sky's light
    # on the upper slopes, shaded east faces, and rows of trees or nearer folds now
    # spread it over at least three tenths. (Without the folds and the sky light the
    # hills and crags fall back to a tenth; without the tree rows, the woods to a fifth.)
    for z, kind in tg.RIDGE_KIND.items():
        if kind not in tg.RIDGE_FORMED:
            continue
        v = _far_plane_lumas(z)
        lo, hi = v[len(v) // 10], v[len(v) * 9 // 10]
        assert (hi - lo) / hi >= 0.3, f"{z}: the far plane spans only {hi - lo:.1f} of {hi:.1f} in luma"


def test_the_boughs_stand_over_great_crowns():
    # Bible 12.262 (pass 839). The Boughs' ridge was rows of firs, a sawtooth of small
    # points, and grades called the backdrop flat. It is three planes of great crowns:
    # pale, middle and dark, broad and not pointed. (A crest of teeth fails the first
    # check, one value for all three planes the second, a straight cut the last.)
    assert tg.RIDGE_KIND["boughs"] == "crown"
    a = np.array(tg.ridge("boughs")).astype(int)
    crest = (a[..., 3] > 0).argmax(0)[:: tg.D]
    peaks = sum(crest[x] == crest[max(0, x - 40):x + 41].min() and crest[x] < crest[max(0, x - 40):x + 41].max() - 20 for x in range(len(crest)))
    assert 0 < peaks <= 40, f"{peaks} columns of the crest are a peak: a row of teeth, not crowns"
    luma = a[..., :3] @ np.array([0.299, 0.587, 0.114])
    far, mid, near = (np.median(luma[tg.CROWN_TOP + r0 * tg.D:tg.CROWN_TOP + r1 * tg.D][a[tg.CROWN_TOP + r0 * tg.D:tg.CROWN_TOP + r1 * tg.D, :, 3] > 0])
                      for r0, r1 in ((50, 110), (175, 225), (280, 330)))
    assert far > mid * 1.25 and mid > near * 1.25, f"the planes stand at {far:.0f}, {mid:.0f} and {near:.0f}"
    # Where the ends meet, columns differ no more than neighbours do at the roughest places inside.
    steps = np.abs(np.diff(luma[:, :: tg.D], axis=1, append=luma[:, :1])).mean(0)
    assert steps[-1] <= np.percentile(steps[:-1], 99), f"the seam shows: {steps[-1]:.1f}"


def test_the_tower_stands_before_its_dead_works():
    # Bible 12.264 (pass 841). The Tower's ridge was a range of crags, inside a tower, in one
    # flat value. It is the dwarves' ironworks in three planes, far to near each a step darker.
    # (The crags fail the first check, one value for every plane the second.)
    assert tg.RIDGE_KIND["tower"] == "works" != tg.RIDGE_KIND["trials"]
    a = np.array(tg.ridge("tower")).astype(int)
    luma = a[..., :3] @ np.array([0.299, 0.587, 0.114])
    far, mid, near = (np.median(luma[tg.WORKS_TOP + r0 * tg.D:tg.WORKS_TOP + r1 * tg.D][a[tg.WORKS_TOP + r0 * tg.D:tg.WORKS_TOP + r1 * tg.D, :, 3] > 0])
                      for r0, r1 in ((60, 115), (200, 235), (330, 365)))
    assert far > mid * 1.2 and mid > near * 1.2, f"the planes stand at {far:.0f}, {mid:.0f} and {near:.0f}"
    steps = np.abs(np.diff(luma[:, :: tg.D], axis=1, append=luma[:, :1])).mean(0)
    assert steps[-1] <= np.percentile(steps[:-1], 99), f"the seam shows: {steps[-1]:.1f}"


def test_the_sunken_spring_stands_before_its_drowned_halls():
    # Bible 12.266 (pass 843). The ridge was mounds in contour lines and the mid an arcade of flat
    # bars. They are a ruined wall, an aqueduct and what fell, each a step darker, and two broken
    # piers. (The mounds fail the first check, one value for every plane the second.)
    assert tg.RIDGE_KIND["sunken"] == "hall" != tg.RIDGE_KIND["haar"]
    a = np.array(tg.ridge("sunken")).astype(int)
    luma = a[..., :3] @ np.array([0.299, 0.587, 0.114])

    def plane(r0, r1):
        rows = slice(tg.HALLS_TOP + r0 * tg.D, tg.HALLS_TOP + r1 * tg.D)
        return np.median(luma[rows][a[rows][..., 3] > 0])

    far, mid, near = plane(60, 160), plane(170, 190), plane(330, 380)
    assert far > mid * 1.2 and mid > near * 1.2, f"the planes stand at {far:.0f}, {mid:.0f} and {near:.0f}"
    # The wall stands to the roof, but it is broken, and its windows are open to the cavern.
    open_ = a[tg.HALLS_TOP:tg.HALLS_TOP + 160 * tg.D, :, 3] == 0
    assert 0.1 < open_.mean() < 0.45, f"{open_.mean():.2f} of the wall is open"
    for layer in (tg.ridge("sunken"), tg.sunken_mid()):
        px = np.array(layer).astype(int)
        ink = px[..., 3] > 0
        assert not (ink & (np.minimum(px[..., 0], px[..., 2]) - px[..., 1] > 20)).any(), "the key is on it"
    steps = np.abs(np.diff(luma[:, :: tg.D], axis=1, append=luma[:, :1])).mean(0)
    assert steps[-1] <= np.percentile(steps[:-1], 99), f"the seam shows: {steps[-1]:.1f}"
    # Two piers stand clear of each other, so most of the hall is seen between them.
    piers = np.array(tg.sunken_mid())[..., 3] > 0
    assert 0.1 < piers.mean() < 0.4, f"the piers cover {piers.mean():.2f} of the view"


def _isle_tops(a, box, at):
    """The first painted row in each column of an island laid at `at`, or None where there is none."""
    part = a[at[1]:at[1] + box[3] - box[1], at[0]:at[0] + box[2] - box[0], 3] > 0
    return [int(col.argmax()) if col.any() else None for col in part.T]


def test_the_spires_stand_before_the_elves_dead_lightning_works():
    # Bible 12.267 (pass 844). The ridge was rows of small brick posts on a hill in smears. It is
    # whole spires and a long bridge, broken towers and an arch, then crags, each plane a step
    # darker. (One value for every plane fails the first check, the fill run down from the eaves the second.)
    assert tg.RIDGE_KIND["spires"] == "storm" != tg.RIDGE_KIND["hearthroot"], "the Spires have a ridge of their own"
    a = np.array(tg.ridge("spires")).astype(int)
    luma = a[..., :3] @ np.array([0.299, 0.587, 0.114])

    def tone(r0, r1, c0, c1):
        at = (slice(tg.STORM_TOP + r0 * tg.D, tg.STORM_TOP + r1 * tg.D), slice(c0 * tg.D, c1 * tg.D))
        return np.median(luma[at][a[at][..., 3] > 0])

    far, mid, near = tone(215, 260, 40, 120), tone(300, 330, 100, 180), tone(340, 380, 150, 280)
    assert far > mid * 1.2 and mid > near * 1.2, f"the planes stand at {far:.0f}, {mid:.0f} and {near:.0f}"
    assert not ((a[..., :3].sum(-1) == 0) & (a[..., 3] > 0)).any(), "a hole in the paint is filled with black"
    # Sky stands between the spires, and nothing in it is as pale as the play plane.
    over = a[tg.STORM_TOP + 20 * tg.D:tg.STORM_TOP + 90 * tg.D, :, 3] > 0
    assert 0.04 < over.mean() < 0.35, f"{over.mean():.2f} of the sky is spires"
    lamp = (a[..., :3] == tg.c(tg.RIDGE_LIGHT["spires"])[:3]).all(-1)
    assert a[~lamp][:, :3].max() < tg.STORM_LIGHTEST and lamp.sum() < 1000
    steps = np.abs(np.diff(luma[:, :: tg.D], axis=1, append=luma[:, :1])).mean(0)
    assert steps[-1] <= np.percentile(steps[:-1], 99), f"the seam shows: {steps[-1]:.1f}"


def test_the_spires_stand_against_a_break_in_the_storm():
    # Bible 12.268 (pass 845). The pass 844 grade: "dark spires, islands, arches, and rain merge into
    # one brown-violet mass". The sky was one wine from top to foot. (That sky, or the break shut, fails this.)
    weigh = np.array([0.299, 0.587, 0.114])
    sky = np.array(tg.spires_far()).astype(int)[..., :3]
    luma = sky @ weigh
    row, reach = tg.SPIRES_BREAK
    storm, lit = luma[:row - 2 * reach].mean(), luma[row - 40:row + 40]
    assert lit.mean() > 2.5 * storm, f"the break is {lit.mean():.0f} over a storm of {storm:.0f}"
    assert np.percentile(lit.mean(0), 5) > 1.5 * storm, "it shuts somewhere along the horizon"
    red = sky[row - 40:row + 40].reshape(-1, 3).mean(0)
    assert red[2] > red[0], f"its light is cold ({red.round()})"
    # What stands before it is darker, and the nearer the darker.
    ridge, isles = np.array(tg.ridge("spires")).astype(int), np.array(tg.spires_mid()).astype(int)
    spire = np.median((ridge[..., :3] @ weigh)[300:500][ridge[300:500, :, 3] > 0])
    isle = np.median((isles[..., :3] @ weigh)[isles[..., 3] > 0])
    assert lit.mean() > 1.25 * spire > 1.25 * 1.2 * isle, f"break {lit.mean():.0f}, spires {spire:.0f}, islands {isle:.0f}"
    seam = np.abs(luma[:, 0] - luma[:, -1]).mean()
    assert seam < 12, f"the sky's two ends differ by {seam:.0f}"


def test_the_shipped_bearer_is_fresh_and_stands_under_the_play_plane():
    """The Fallen Bridge's landmark (bible 12.268) is what its script makes, with no key left on it, dark
    enough that a ledge is the lighter thing; its light lies on its edges alone."""
    from PIL import Image
    import bridge_bearer as bb
    shipped = np.array(Image.open(bb.OUT).convert("RGBA"))
    assert shipped.tobytes() == bb.sheet().tobytes(), "bridge_bearer.png is stale: run bridge_bearer.py"
    r, g, b, a = (shipped[..., i].astype(int) for i in range(4))
    assert not ((a > 0) & (np.minimum(r, b) - g > 40)).any(), "its key is on it"
    dark, light = np.split(shipped, 2, axis=1)
    assert dark[dark[..., 3] > 0][:, :3].max() < bb.LIGHTEST
    share = (light[..., 3] > 0).sum() / (dark[..., 3] > 0).sum()
    assert 0.02 < share < 0.25, f"the light covers {share:.2f} of it"


def test_the_spires_islands_are_torn_rock_far_off():
    # Bible 12.209 and 12.267: no island in the backdrop has a level top to land on, a green
    # line, or the play plane's grain; and most of the spires are seen between the three of them.
    img = tg.spires_mid()
    a = np.array(img).astype(int)
    for layer in (a, np.array(tg.ridge("spires")).astype(int)):
        ink = layer[..., 3] > 0
        assert not (ink & (np.minimum(layer[..., 0], layer[..., 2]) - layer[..., 1] > 40)).any(), "the key is on it"
    for box, at in tg.ISLES_AT:
        tops = [t for t in _isle_tops(a, box, at) if t is not None]
        assert len(tops) > 100, f"no island stands at {at}"
        assert _longest_level_run(tops) <= 10 * tg.D, f"{_longest_level_run(tops)} px of the top at {at} are level"
    moss = {tg.c(n) for n in ("moss-1", "moss-2", "leaf-1", "leaf-2", "leaf-3")}
    assert not moss & {p for _, p in img.getcolors(1 << 20)}, "a far island wears a green line"
    assert 0.05 < (a[..., 3] > 0).mean() < 0.2, f"the islands cover {(a[..., 3] > 0).mean():.2f} of the view"


def test_the_sunken_springs_painted_layers_are_fresh():
    from PIL import Image
    for name, layer in (("ridge", tg.ridge_layer), ("mid", tg.mid_layer)):
        shipped = Image.open(tg.BG / f"sunken_{name}.png").convert("RGBA")
        assert shipped.tobytes() == layer("sunken").convert("RGBA").tobytes(), f"assets/bg/sunken_{name}.png is stale"


def test_still_mist_has_no_grain():
    # Bible 12.266: the Sunken Spring's far sky was a seam of single-pixel grain, which read as
    # speckle over the whole hall. (`gradient` fails this: about a third of its seam pixels stand alone.)
    a = np.array(tg.still_mist("night-0", "sky-2", 86))[:: tg.D, :: tg.D, :3].astype(int).sum(-1)
    same = sum((np.roll(a, s, ax) == a).astype(int) for s in (1, -1) for ax in (0, 1))
    assert len(np.unique(a)) >= 4, "it still goes from dark to light"
    assert (same[1:-1] == 0).mean() < 0.001, f"{(same[1:-1] == 0).mean():.3f} of it is grain"


def test_a_seam_cut_joins_two_ends():
    # A picture whose ends don't match is joined along the line where they differ least.
    rng = np.random.default_rng(5)
    art = rng.integers(0, 255, (40, 60, 4), dtype=np.uint8)
    art[:, 50:] = art[:, :10]           # the ten columns over the width are the first ten again...
    art[:, 55:, :3] ^= 255              # ...but for the last five
    out = tg.seam_cut(art, 50)
    assert out.shape == (40, 50, 4)
    assert (out == art[:, :50]).all(), "what already meets is left as it is"


def _great_roots(px=None, ground=None, gap=(0.42, 0.8)):
    """The crest's row of great roots, laid on an empty layer."""
    import random
    px = np.zeros((tg.BG_H, tg.BG_W, 4), np.uint8) if px is None else px
    ground = np.full(tg.BG_W, float(tg.RIDGE_BASE)) if ground is None else ground
    return tg._root_row(px, random.Random(7), ground, tg.ROOT_ROWS[0], 255, 1.0, gap, 2000, 0.5), px


def test_the_heartwood_stands_on_roots_of_its_own():
    # Bible 12.118 (pass 642) and 12.233 (pass 811). The pass 810 grade read the row of
    # arches as "plain arcs". A row holds roots of three shapes now, thicker at the feet
    # than the crown, with the far layer showing under the crest. (One shape in
    # ROOT_SHAPES fails the first check, a root of one width the second, ground drawn up
    # to the crest the last.)
    assert tg.RIDGE_KIND["heartwood"] == "root" != tg.RIDGE_KIND["boughs"], "the Heartwood has a ridge of its own"
    roots, _ = _great_roots()
    assert {r["shape"] for r in roots} == {"arch", "low", "bent"}, "every shape stands in the row"
    for r in roots:
        assert r["ends"][0] > r["ends"][2] * 1.5, "a root flares toward its foot"
    aspect = [r["rise"] / r["reach"] for r in roots]
    assert max(aspect) > 3 * min(aspect), f"the roots are of unlike height for their reach ({min(aspect):.2f} to {max(aspect):.2f})"
    a = np.array(tg.ridge("heartwood"))[..., 3]
    top = (a > 0).argmax(0)
    open_under = sum(1 for x in range(tg.BG_W) if (a[top[x]:tg.RIDGE_BASE + 40 * tg.D, x] == 0).any())
    assert open_under > tg.BG_W * 0.2, f"the far layer shows under the crest in only {open_under} columns"


def test_a_limb_is_a_solid_lit_from_the_upper_left():
    # Upright, it is light on the west and dark on the east; lying, light on its back and
    # dark on its belly. (A light with no way to it, SUN = (0, 0, 1), fails this.)
    up = tg.rootwork.Limb([(100, 300), (100, 200), (100, 100)], (24, 24, 24), 3)
    flat = tg.rootwork.Limb([(100, 100), (200, 100), (300, 100)], (24, 24, 24), 3)
    for limb, turn in ((up, False), (flat, True)):
        tone, on = (limb.tone.T, limb.on.T) if turn else (limb.tone, limb.on)
        lit, shade = [], []
        for row, there in zip(tone[40:-40], on[40:-40]):
            line = row[there]
            lit.append(line[:len(line) // 3].mean())
            shade.append(line[-len(line) // 3:].mean())
        assert np.mean(shade) > np.mean(lit) + 1, f"lit side at tone {np.mean(lit):.1f}, shaded at {np.mean(shade):.1f}"


def test_a_limb_wraps_at_the_seam():
    # The layers repeat sideways: a limb over the seam goes on at the other side.
    ramps = tg._colors(tg.HOLLOW_NEAR)
    px, moved = (np.zeros((tg.BG_H, tg.BG_W, 4), np.uint8) for _ in range(2))
    line = [(-60, 200), (0, 260), (60, 200)]
    tg.rootwork.Limb(line, (12, 12, 12), 5).blit(px, ramps, 255)
    tg.rootwork.Limb([(x + 300, y) for x, y in line], (12, 12, 12), 5).blit(moved, ramps, 255)
    assert (np.roll(px, 300, 1) == moved).all(), "the same limb, whole, on both sides of the seam"
    assert px[:, 0, 3].any() and px[:, -1, 3].any()


def test_the_heartwoods_planes_part_by_value():
    # The near rows sink: each row of roots is darker than the one behind it.
    lum = lambda ramp: sum(sum(w * v for w, v in zip((0.3, 0.59, 0.11), tg.c(n))) for n in ramp[:3]) / 3
    rows = [lum(bark) for bark, _ in tg.ROOT_ROWS]
    assert all(a > b + 5 for a, b in zip(rows, rows[1:])), f"the rows stand at {[round(r) for r in rows]}"
    # And they stay behind the play line, soft within each row. (The first ramps, from
    # umber-3 to night-0, fail this: the pass 811 grade read those roots as platforms.)
    for bark, _ in tg.ROOT_ROWS:
        spread = lum(bark[:1] * 3) - lum(bark[-1:] * 3)
        assert spread < 45, f"a row's lightest and darkest are {spread:.0f} apart"


def test_the_heartwoods_backdrop_is_laid_in_clusters():
    # On the palette, with no dither and hardly a lone dot. (Bark of single px, or no
    # `gather`, fails this.)
    solid = {v[:3] for v in tg.PAL.values()}
    # (The hanging roots of the mid run out to one px, so it has a few more.)
    for name, img, most in (("ridge", tg.ridge_layer("heartwood"), 0.004), ("mid", tg.mid_layer("heartwood"), 0.01)):
        a = np.array(img).astype(int)
        on = a[..., 3] > 0
        assert {tuple(int(v) for v in p[:3]) for p in np.unique(a[on], axis=0)} <= solid, f"{name}: a color off the palette"
        key = a[..., 0] * 65536 + a[..., 1] * 256 + a[..., 2]
        alike = sum((np.roll(key, (dy, dx), (0, 1)) == key).astype(int) for dy in (-1, 0, 1) for dx in (-1, 0, 1)) - 1
        lone = ((alike == 0) & on).sum() / on.sum()
        assert lone < most, f"{name}: {lone:.4f} of it is lone dots"


def test_the_shipped_heartwood_backdrop_is_fresh():
    from PIL import Image
    for name, layer in (("ridge", tg.ridge_layer), ("far", tg.far_layer), ("mid", tg.mid_layer)):
        shipped = Image.open(tg.BG / f"heartwood_{name}.png").convert("RGBA")
        assert shipped.tobytes() == layer("heartwood").convert("RGBA").tobytes(), f"assets/bg/heartwood_{name}.png is stale"


def _far_sky(top, bottom):
    """A far layer's bare sky: the painted air of the Heartwood's hollow, or a gradient."""
    from PIL import Image
    if top is None:
        return Image.fromarray(tg._hollow_air(), "RGBA")
    sky = Image.new("RGBA", (tg.BG_W, tg.BG_H))
    tg.gradient(sky, top, bottom)
    return sky


def _hollow_roots():
    """The far roots of the Heartwood over its bare air, with no smoke or motes."""
    from PIL import Image
    px = tg._hollow_air()
    tg._hollow_limbs(px, tg.HOLLOW_FAR_LIMBS, tg.HOLLOW_FAR, 920, 0.25, 2)
    tg._hollow_limbs(px, tg.HOLLOW_NEAR_LIMBS, tg.HOLLOW_NEAR, 960, 0.5, 2)
    return Image.fromarray(px, "RGBA")


def _far_column_run(img, top, bottom):
    """The longest vertical run, as a share of the layer's height, of anything drawn
    over a far layer's sky (`_far_sky`) in one column of
    pixels, bridging gaps of up to 12 world px (mortar courses, a grain's breaks)."""
    sky = _far_sky(top, bottom)
    a, b = img.load(), sky.load()
    longest = 0
    for x in range(0, tg.BG_W, 2):
        run = gap = 0
        for y in range(tg.BG_H):
            if a[x, y] != b[x, y]:
                run = run + gap + 1 if run else 1
                gap = 0
                longest = max(longest, run)
            else:
                gap += 1
                if gap > 12 * tg.D:
                    run = gap = 0
    return longest / tg.BG_H


def test_no_far_column_runs_the_height_of_its_layer():
    # The pass 640 grade saw "the same trunk columns behind five areas": the far
    # fibres of the Heartwood, the far pillars of Vorrhallow and the far shafts of the
    # Tower each ran the full height of the layer. Now none does (bible 12.119, pass
    # 643): the fibres hang or rise, lean and end; the shafts stand in storeys set
    # between each other; the pillars stop at capitals (held by
    # test_vorrhallow_stands_before_the_dwarf_kings since pass 846).
    # (Running any of them the full height again fails here.)
    for painter, top, bottom in ((_hollow_roots, None, None), (tg.tower_far, "night-0", "ember-0")):
        run = _far_column_run(painter(), top, bottom)
        assert run <= tg.FAR_RUN_MAX, f"{painter.__name__}: a column runs {run:.2f} of the layer's height"
    # And the far layers still have their columns: something stands in most of the
    # width of each, so the fix is not an empty sky.
    for painter, top, bottom in ((_hollow_roots, None, None), (tg.tower_far, "night-0", "ember-0")):
        sky = _far_sky(top, bottom)
        a, b = painter().load(), sky.load()
        y = int(tg.BG_H * 0.55)
        stood = sum(1 for x in range(0, tg.BG_W, 2) if any(a[x, yy] != b[x, yy] for yy in range(y - 4, y + 4)))
        assert stood > tg.BG_W // 2 * 0.25, f"{painter.__name__}: columns stand in only {stood} of the width"


def _mid_column_run(img):
    """The longest vertical run, as a share of the layer's height, of anything drawn
    on a (transparent) mid layer in one column of pixels, bridging gaps of up to 12
    world px."""
    a = img.getchannel("A").load()
    longest = 0
    for x in range(0, tg.BG_W, 2):
        run = gap = 0
        for y in range(tg.BG_H):
            if a[x, y]:
                run = run + gap + 1 if run else 1
                gap = 0
                longest = max(longest, run)
            else:
                gap += 1
                if gap > 12 * tg.D:
                    run = gap = 0
    return longest / tg.BG_H


def test_no_mid_column_runs_the_height_of_the_room():
    # After the far columns broke (pass 643), the mid layers' columns still ran the
    # room's height: the Tower's girders roof to floor, Vorrhallow's colonnade from
    # high in the hall to the water. Now the Tower's trusses hang to their own depths
    # and its posts rise to beams, and Vorrhallow's columns are broken off lower
    # (bible 12.120, pass 644). Running any of them the height again fails here.
    for painter in (tg.tower_mid, tg.vorrhallow_mid):
        img = painter()
        run = _mid_column_run(img)
        assert run <= tg.MID_RUN_MAX, f"{painter.__name__}: a column runs {run:.2f} of the layer's height"
        # And the layer still has its columns: something stands at the hall's
        # middle height, or near the floor, in a good share of the width.
        a = img.getchannel("A").load()
        stood = sum(1 for x in range(0, tg.BG_W, 2) if any(a[x, y] for y in range(int(tg.BG_H * 0.7), int(tg.BG_H * 0.75))))
        assert stood > tg.BG_W // 2 * 0.06, f"{painter.__name__}: columns stand in only {stood} of the width"


def test_ridge_carries_the_zones_distant_lights():
    # Lit windows in the town and the Spires, forge lamps in the Tower and the
    # Trials, crystal glints in the two crystal halls; none in the woods and mists.
    for z in tg.RIDGE_KIND:
        lit = _ridge_planes(z)["lit"]
        if z not in tg.RIDGE_LIGHT:
            assert lit == 0, f"{z} has no distant lights"
        elif tg.RIDGE_KIND[z] == "roof":
            assert lit >= 600, f"{z}: only {lit} px of lit windows"
        else:
            assert lit >= 30, f"{z}: only {lit} px of distant lights"
    for z, name in tg.RIDGE_LIGHT.items():
        assert max(tg.c(name)[:3]) < 150, f"{z}: the light {name} is too bright for a receding ridge"


def _town_houses(seed=11, count=60):
    rng = np.random.default_rng(seed)
    return [tg.town.house(rng, 2000 + k) for k in range(count)]


def test_a_town_house_is_a_solid_lit_from_the_west():
    # Bible 12.232 (pass 810). The pass 809 grade: "the plaza's skyline is flat boxes
    # (towers with a lit side, a shadow side, broken rooflines)". Every form of house
    # stands in the town, and its walls are light on the west and dark on the east.
    # (One light for both faces, `SIDE = FRONT`, fails this.)
    houses = _town_houses()
    assert {form for *_, form in houses} == {name for name, _ in tg.town.HOUSES}
    for b, pad, wide, form in houses:
        rows = slice(b.h - 40, b.h - 4)
        wall = np.where(b.stuff[rows] == tg.town.WALL, b.tone[rows], -1)
        west, east = wall[:, pad:pad + wide // 4], wall[:, pad + wide - wide // 5:pad + wide]
        west, east = west[west >= 0].mean(), east[east >= 0].mean()
        assert east > west + 0.7, f"a {form}: its west is tone {west:.1f} and its east {east:.1f}"


def test_the_towns_roofs_are_broken_and_unlike():
    # A row of roofs is no ruler line: over the far crest no level stretch runs long,
    # and it climbs and falls. (A row of `long` houses of one size fails this.)
    for layer, least in ((tg.ridge_layer("hearthroot"), 40),):
        top = (np.array(layer)[..., 3] > 0).argmax(0)
        run = best = 0
        for a, b in zip(top, top[1:]):
            run = run + 1 if a == b else 0
            best = max(best, run)
        assert best <= least, f"the crest runs level for {best} px"
        assert top.max() - top.min() > 60, "the town climbs and falls"
        assert (np.abs(np.diff(top)) > 0).mean() > 0.3, "three columns in ten of the crest are a slope or a break"


def test_the_town_and_its_far_city_recede():
    # Each row is darker than the one behind it, so smoke and value part them.
    lum = lambda ramp: sum(sum(w * v for w, v in zip((0.3, 0.59, 0.11), tg.c(n))) for n in ramp[:3]) / 3
    rows = [sum(map(lum, walls)) / len(walls) for walls in (tg.TOWN_FAR_WALLS, tg.TOWN_MID_WALLS, *tg.TOWN_NEAR_WALLS)]
    assert all(a > b + 8 for a, b in zip(rows, rows[1:])), f"the rows stand at {[round(r) for r in rows]}"


def test_the_towns_backdrop_is_laid_in_clusters():
    # On the palette, with no dither and hardly a lone dot. (Blending the smoke in by
    # alpha, or a grain of single pixels in a wall's light, fails this.)
    solid = {v[:3] for v in tg.PAL.values()}
    a = np.array(tg.ridge_layer("hearthroot"))
    assert {tuple(int(v) for v in p[:3]) for p in np.unique(a[a[..., 3] > 0], axis=0)} <= solid, "a color off the palette"
    a = a.astype(int)
    key = a[..., 0] * 65536 + a[..., 1] * 256 + a[..., 2]
    alike = sum((np.roll(key, (dy, dx), (0, 1)) == key).astype(int) for dy in (-1, 0, 1) for dx in (-1, 0, 1)) - 1
    on = a[..., 3] > 0
    lone = ((alike == 0) & on).sum() / on.sum()
    assert lone < 0.004, f"{lone:.4f} of it is lone dots"


def test_the_shipped_town_backdrop_is_fresh():
    from PIL import Image
    for name, layer in (("ridge", tg.ridge_layer), ("far", tg.far_layer)):
        shipped = Image.open(tg.BG / f"hearthroot_{name}.png").convert("RGBA")
        assert shipped.tobytes() == layer("hearthroot").convert("RGBA").tobytes(), f"assets/bg/hearthroot_{name}.png is stale"


def test_hearthroot_town_is_lit_and_roofed():
    # The grade's "flat grey city" (pass 597): the far city catches the light and wears
    # warm tiled roofs. (Every tower one dark grey under grey roofs fails both.)
    from collections import Counter
    img = tg.hearthroot_far()
    w, h = img.size
    px = img.load()
    seen = Counter(px[x, y] for x in range(w) for y in range(h // 3, h))
    assert seen[tg.c("bark-2")] >= 4000 and seen[tg.c("bark-3")] >= 400, "the towers wear tiled roofs"
    assert seen[tg.c("stone-2")] >= 30000, f"the west faces are lit ({seen[tg.c('stone-2')]} px)"


def _course_gaps(spacing, seed=7, top=0, bottom=4000):
    """Gaps between consecutive mortar-course starts from tg.masonry_courses, with
    the 1-2px course thickness collapsed to one start per course (bible 12.14)."""
    rows = sorted(tg.masonry_courses(top, bottom, seed, spacing))
    starts = [r for i, r in enumerate(rows) if i == 0 or r - rows[i - 1] > 1]
    return [b - a for a, b in zip(starts, starts[1:])]


def test_masonry_courses_have_no_fixed_period():
    # The old lattice drew a course every `spacing` pixels on the dot (the grade's
    # "repeated stamp", passes 497/502/504). The weathered courses jitter, so the
    # gaps take several distinct values instead of one. (Removing the jitter term
    # collapses every gap to `spacing` and fails this.)
    for spacing in (24, 48, 60):
        gaps = _course_gaps(spacing)
        assert len(set(gaps)) >= 4, f"spacing {spacing}: only gaps {sorted(set(gaps))} — too regular"


def test_masonry_courses_are_partly_worn_away():
    # Roughly one course in six is missing, so some gaps run to two courses or
    # more — a gap wider than the widest a jitter alone allows (1.5x spacing).
    # (Dropping the wear test in masonry_courses keeps every course and fails this.)
    for spacing in (24, 48, 60):
        gaps = _course_gaps(spacing)
        assert max(gaps) > spacing * 1.6, \
            f"spacing {spacing}: widest gap {max(gaps)} shows no worn-away course"


def test_masonry_courses_never_overlap():
    # However the gaps jitter or a course wears away, two courses never fall on
    # top of each other: every gap stays at least half the spacing. (A jitter
    # term that could go fully negative would collapse a gap and fail this.)
    for spacing in (24, 48, 60):
        gaps = _course_gaps(spacing)
        assert min(gaps) >= spacing * 0.5, f"spacing {spacing}: a gap {min(gaps)} is too tight"


def test_masonry_shade_varies_across_a_field():
    # A masonry field draws all three values — body, a darker stone and a lighter
    # one — so it reads as varied stone, not one flat colour (the grade's flat
    # "stamp"). (Making masonry_shade always return `body` fails this.)
    seen = set()
    for x in range(0, 640, 4):
        for y in range(0, 480, 4):
            seen.add(tg.masonry_shade(x, y, 3, "night-0", "night-1", "stone-2"))
    assert {"night-0", "night-1", "stone-2"} <= seen, f"field is not varied: {seen}"


def test_masonry_shade_is_mostly_body():
    # The body colour dominates; the dark and light stones are the minority accents
    # (thresholds >0.93 and <0.16), so the field reads as stone with variation, not
    # noise. (Widening the accent bands past this balance fails.)
    counts = {"night-0": 0, "night-1": 0, "stone-2": 0}
    total = 0
    for x in range(0, 1600, 2):
        for y in range(0, 960, 2):
            counts[tg.masonry_shade(x, y, 11, "night-0", "night-1", "stone-2")] += 1
            total += 1
    assert counts["night-1"] / total > 0.6, f"body is only {counts['night-1'] / total:.2f} of the field"
    assert counts["stone-2"] / total < 0.12, f"light stone is {counts['stone-2'] / total:.2f} — too busy"


def _accent_field(seed=560, cell=16, w=640, h=480):
    """A masonry_shade field with sentinel names: D(ark), B(ody), L(ight)."""
    return [[tg.masonry_shade(x, y, seed, "D", "B", "L", cell) for x in range(w)] for y in range(h)]


def test_proud_stones_are_bricks_with_a_shadowed_foot():
    # The accent stones used to be flat squares a shade lighter or darker than the
    # body, with no edge of their own, which the pass-529 grade read as random
    # "missing pixel" blocks in the tower, Vorrhallow and Hearthroot ruins (bible
    # 12.27). A proud stone is now a brick half as tall as it is wide, its lit face
    # ending on a shadow along its foot. (Reverting to the flat square fails: its
    # light runs are a whole cell tall and end on the body.)
    cell = 16
    f = _accent_field(cell=cell)
    runs = 0
    for x in range(len(f[0])):
        y = 1
        while y < len(f) - 1:
            if f[y][x] == "L" and f[y - 1][x] != "L":
                n = 0
                while y + n < len(f) and f[y + n][x] == "L":
                    n += 1
                if n >= 3 and y + n < len(f):
                    runs += 1
                    assert n <= cell // 2, f"a lit stone {n} px tall at x={x} — a square, not a brick"
                    assert f[y + n][x] == "D", f"a lit stone at x={x} ends on {f[y + n][x]}, not its shadow"
                y += max(n, 1)
            else:
                y += 1
    assert runs > 50, f"only {runs} proud stones in the field"


def test_recessed_stones_carry_a_lit_sill():
    # A darker stone is a recess (a slot window or a missing stone): dark inside
    # with a lit sill along its foot, so it reads as an opening and not a hole in
    # the picture. Many lit pixels sit right under a dark one. (Dropping the sill
    # leaves the recess flat dark and the share falls to a few percent.)
    f = _accent_field()
    lit = sill = 0
    for y in range(1, len(f)):
        for x in range(len(f[0])):
            if f[y][x] == "L":
                lit += 1
                if f[y - 1][x] == "D":
                    sill += 1
    assert sill / lit > 0.15, f"only {sill / lit:.2f} of the lit pixels are sills under a recess"


def test_flagged_backdrop_fields_use_weathered_courses():
    # Every brick/column/pier field the grade called a "regular mortar lattice"
    # (passes 497/502/504; the town's far city is laid by `town` since pass 810) now draws its courses through masonry_courses (jittered,
    # partly worn) instead of a fixed `y % spacing` period. Reverting any one of
    # these painters to the old on-the-dot course (dropping its masonry_courses
    # call) fails this. Swept over passes 514 (tower/vorrhallow_mid/hearthroot_far)
    # and 515 (sunken_mid is painted since pass 843, Vorrhallow's layers since pass 846).
    import inspect

    for name in (
        "tower_far", "tower_mid",
    ):
        src = inspect.getsource(getattr(tg, name))
        assert "masonry_courses(" in src, f"{name} no longer uses weathered courses"
        # No vertical-period course lattice (`y % spacing`); a horizontal `dx %`
        # window/bolt stride is fine.
        assert "y % (" not in src and "- deck) % (" not in src, (
            f"{name} still draws a course on a fixed vertical period"
        )


def _mote_count(img, x0, y0, x1, y1, floor):
    """Pixels in a box whose RGB sum exceeds `floor` — the motes/glows far_motes lit."""
    n = 0
    for x in range(x0, x1, 2):
        for y in range(y0, y1, 2):
            if sum(img.getpixel((x, y))[:3]) > floor:
                n += 1
    return n


def test_far_motes_lift_the_dark_sky():
    # far_motes dresses a dark far sky with faint depth (design bible 12.15): over a
    # flat near-black field it adds a scatter of brighter motes and soft glows, so
    # the far backdrop reads as atmosphere with particles, not one dead dark band.
    # (A no-op far_motes — drawing nothing — fails this.)
    from PIL import Image
    import random as _r

    base = tg.c("night-0")
    img = Image.new("RGBA", (tg.BG_W, tg.BG_H), base)
    before = _mote_count(img, 0, 0, tg.BG_W, tg.BG_H, sum(base[:3]) + 8)
    tg.far_motes(img, _r.Random(1), ["sky-3", "gold-3", "sky-4"], glows=5)
    after = _mote_count(img, 0, 0, tg.BG_W, tg.BG_H, sum(base[:3]) + 8)
    assert before == 0, "the bare night-0 field has no lit pixels before"
    assert after > 150, f"far_motes barely lit the dark sky: {after} pixels"


def test_far_motes_are_biased_to_the_top():
    # The motes weight to the upper far sky — where a tall room shows only backdrop —
    # so the depth lands in the band that read as dead, not down in the structured
    # lower sky. (Dropping the top-weighting spreads them evenly and fails this.)
    from PIL import Image
    import random as _r

    base = tg.c("night-0")
    img = Image.new("RGBA", (tg.BG_W, tg.BG_H), base)
    tg.far_motes(img, _r.Random(4), ["sky-3", "gold-4", "sky-4"], glows=6)
    floor = sum(base[:3]) + 8
    top = _mote_count(img, 0, 0, tg.BG_W, tg.BG_H // 2, floor)
    bottom = _mote_count(img, 0, tg.BG_H // 2, tg.BG_W, tg.BG_H, floor)
    assert top > bottom, f"motes are not top-weighted: top {top} vs bottom {bottom}"


def test_far_motes_spare_a_bright_feature():
    # The motes are gated to dark pixels, so they never speck over a lit backdrop
    # feature (a glowing fungus, a window). The upper sky — where the motes
    # concentrate — is filled bright here, so a working gate leaves it untouched.
    # (Removing the dark gate lets the top-weighted motes land on it and fails this.)
    from PIL import Image
    import random as _r

    img = Image.new("RGBA", (tg.BG_W, tg.BG_H), tg.c("night-0"))
    bright = tg.c("gold-6")
    for x in range(tg.BG_W):
        for y in range(tg.BG_H // 2):
            img.putpixel((x, y), bright)
    tg.far_motes(img, _r.Random(9), ["sky-3", "gold-3", "sky-4"], glows=6)
    changed = 0
    for x in range(0, tg.BG_W, 2):
        for y in range(0, tg.BG_H // 2, 2):
            if img.getpixel((x, y))[:3] != bright[:3]:
                changed += 1
    assert changed == 0, f"far_motes drew over the bright upper sky in {changed} spots"


def test_dark_far_fields_dress_their_sky():
    # Every shipped dark-sky far layer calls far_motes so its far sky gets depth; the
    # daylit boughs canopy is deliberately left out (a bright sky needs no motes).
    import inspect

    for name in (
        "heartwood_far", "hearthroot_far", "tower_far", "haar_far", "vorrhallow_far",
        "evercrown_far", "sunken_far", "trials_far", "spires_far",
    ):
        src = inspect.getsource(getattr(tg, name))
        assert "far_motes(" in src, f"{name} no longer dresses its far sky with depth"
    assert "far_motes(" not in inspect.getsource(tg.boughs_far), (
        "boughs is a daylit canopy and should not get dark-sky motes"
    )


def test_carillons_far_lightning_is_dim():
    # Bible 12.71 (pass 584): the bolts baked into the Spires' far layer never go
    # out, so they are drawn as far weather, darker than a foe's accent or a tell.
    def lum(name):
        r, g, b, _ = tg.c(name)
        return (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255

    # It was held under 0.5 while the sky was all dark; since the storm broke (12.268) it is held under the break.
    assert lum(tg.FAR_BOLT) < lum(tg.SPIRES_SKY[-1]), f"the far bolt's core is too bright ({lum(tg.FAR_BOLT):.2f})"
    assert lum(tg.FAR_BOLT_GLOW) < lum(tg.FAR_BOLT), "the halo is darker than the core"
    assert tg.FAR_BOLT_GLOW_ALPHA <= 100
    assert lum(tg.SPIRES_SKY[2]) < 0.3, "the storm over the break stays dark"
    img = tg.spires_far().convert("RGB")
    top = max(0.2126 * r + 0.7152 * g + 0.0722 * b for r, g, b in img.get_flattened_data()) / 255
    assert top < 0.75, f"the far sky's brightest pixel is {top:.2f}"


def _shrine_tile(seed):
    from PIL import Image

    img = Image.new("RGBA", (tg.T, tg.T), (0, 0, 0, 0))
    tg.paint_shrine(img, 0, 0, seed, "stone")
    return img


def test_shrine_gold_inlay_is_sparse():
    # The Spires ashlar's gold inlay is a rare, scattered accent, never a groove
    # marching across every course — the regular gold cadence read as a repeated
    # stamp (independent grade pass 515: "Spires brick field reads as one repeated
    # stamp", bible 12.8). (Lowering the inlay threshold back toward the old 0.62
    # gilds far more blocks and fails this.)
    gold = {tg.c("gold-4"), tg.c("gold-5")}
    seeds = range(200, 224)
    total = 0.0
    for seed in seeds:
        img = _shrine_tile(seed)
        g = sum(1 for y in range(tg.T) for x in range(tg.T) if img.getpixel((x, y)) in gold)
        total += g / (tg.T * tg.T)
    mean = total / len(list(seeds))
    assert mean < 0.02, f"Spires gold inlay is not sparse: {mean:.4f} of the field"


def test_shrine_courses_run_through_the_tile_seams():
    # The ashlar's bed joints sit at the same rows for every seed, and no head
    # joint is within 4 world px of the tile's edge, so the factory's scattered
    # variants join into one wall (bible 12.70, pass 583). The older painter keyed
    # the block size to the seed, and every tile was a patch with a straight edge.
    # (A course height keyed to the seed, or a joint at x 0, fails this.)
    stone1 = tg.c("stone-1")
    beds = None
    joints = set()
    for seed in range(200, 224):
        img = _shrine_tile(seed)
        rows = tuple(
            y for y in range(tg.T)
            if sum(1 for x in range(tg.T) if img.getpixel((x, y)) == stone1) > 0.8 * tg.T
        )
        assert beds is None or rows == beds, f"seed {seed}: bed joints at {rows}, not {beds}"
        beds = rows
        for course in range(len(tg.SHRINE_COURSES)):
            js = tg.shrine_joints(seed, course)
            joints.add(tuple(js))
            for j in js:
                assert 4 * tg.D <= j <= tg.T - 4 * tg.D, f"seed {seed}: a head joint at {j}"
    assert len(beds) == len(tg.SHRINE_COURSES)
    assert len(joints) > 8, "the head joints do not vary with the seed"


def test_hearthroot_city_varies_its_towers():
    # The pass 515 grade: "Hearthroot background buildings are the same two silhouettes".
    # The far city's skyline is cones, parapets, gables and broken heads.
    import inspect
    src = inspect.getsource(tg.hearthroot_far)
    for kind in ("drum", "keep", "hall", "stump", "ruin"):
        assert src.count(f'("{kind}"') >= 2, f"the far city has a {kind} in one row at most"


# --- One-way plank material and support (bible 12.20, pass 521) ----------------
def _one_way_tile(zone):
    """The one-way plank tile (atlas col 0, row 6) for `zone`."""
    return _tile(_build_atlas(zone), 0, 6)


def _ramp_of(px):
    """The master-palette ramp family nearest in RGB to an opaque pixel."""
    best = min(tg.PAL, key=lambda n: sum((tg.PAL[n][i] - px[i]) ** 2 for i in range(3)))
    return best.rsplit("-", 1)[0]


def _dominant_board_ramp(zone):
    """The ramp family most of a zone's plank BOARD (its top 6 world px) is painted
    in, ignoring the dark grooves and night-0 outline."""
    from collections import Counter
    t = _one_way_tile(zone)
    px = t.load()
    counts = Counter()
    for y in range(3, 6 * tg.D):  # the board body, below the catch-light rows
        for x in range(tg.T):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            fam = _ramp_of((r, g, b))
            if fam != "night" or tg.PLANK[zone]["wood"] == "night":  # skip the groove/outline shadow
                counts[fam] += 1
    return counts.most_common(1)[0][0] if counts else None


def test_one_way_plank_differs_across_the_graded_trio():
    # The grade (pass 520) named heartwood, haar and spires as sharing one copy-
    # pasted plank. Each now carries its own material, so the three tiles differ.
    # (Reverting paint_one_way to the hardcoded single `bark` board makes all three
    # byte-identical and fails this.)
    planks = {z: _one_way_tile(z) for z in ("heartwood", "haar", "spires")}
    pairs = [("heartwood", "haar"), ("haar", "spires"), ("heartwood", "spires")]
    for a, b in pairs:
        assert _differ(planks[a], planks[b]), f"{a} and {b} planks are distinct materials"


def test_one_way_plank_board_uses_its_zone_material():
    # Each plank's board is painted in its zone's own wood/stone ramp, not one
    # shared bark. (Hardcoding `wood = "bark"` turns haar's board bark, not umber,
    # and spires' bark, not ochre, so the dominant ramp no longer matches the spec
    # and this fails.)
    for zone in ("heartwood", "haar", "spires", "evercrown", "tower"):
        want = tg.PLANK[zone]["wood"]
        got = _dominant_board_ramp(zone)
        assert got == want, f"{zone} plank board is {got!r}, expected its {want!r} material"


def test_one_way_plank_rests_on_a_trestle_below_the_board():
    # The stub bracket became a drawn trestle whose legs reach into the lower half
    # of the tile, so the ledge reads as carried, not floating. Opaque pixels must
    # appear below the old bracket depth (10 world px). (Dropping the leg-drawing
    # loop leaves nothing that deep and fails this.)
    deep = 11 * tg.D  # render row below the former stub (which stopped at 10*D)
    # (The Evercrown's shelf is grown, not built, since pass 542: tendrils, not a
    # trestle, hang under it; test_evercrown_shelf_* cover it.)
    for zone in ("heartwood", "haar", "sunken"):
        t = _one_way_tile(zone)
        px = t.load()
        opaque = sum(1 for y in range(deep, tg.T) for x in range(tg.T) if px[x, y][3] != 0)
        assert opaque > 0, f"{zone} plank has no trestle below the board (row >= {deep})"


def _underside(zone):
    """The set of drawn pixels under a zone's plank board."""
    px = _one_way_tile(zone).load()
    return {(x, y) for y in range(tg.UNDER_TOP, tg.T) for x in range(tg.T) if px[x, y][3] != 0}


BUILT_PLANKS = [z for z in tg.PLANK if z not in ("hearthroot", "evercrown")]


def test_every_zone_carries_its_plank_its_own_way():
    # Bible 12.207 (pass 785): the pass 780 grade named "the same trestles in every zone". The
    # undersides differed by colour alone; now their shapes do. (Giving any two zones one painter
    # fails this, whatever their colours.)
    shapes = {z: _underside(z) for z in BUILT_PLANKS}
    for i, a in enumerate(BUILT_PLANKS):
        assert shapes[a], f"nothing carries {a}'s plank"
        for b in BUILT_PLANKS[i + 1:]:
            same = len(shapes[a] & shapes[b]) / len(shapes[a] | shapes[b])
            assert same < 0.8, f"{a} and {b} carry their planks in one shape ({same:.2f} shared)"


def test_no_stone_iron_or_lime_underside_ends_in_a_point():
    # A hard point under a deck reads as a spike, and spikes hurt. (Moss, weed and leaves may taper.)
    # The first Sunken Spring drips and Tower gussets came to points and fail this.
    for zone in ("sunken", "tower", "vorrhallow", "spires", "trials"):
        shape = _underside(zone)
        low = max(y for _, y in shape)
        run = best = 0
        for x in range(2 * tg.T):  # across the seam
            run = run + 1 if (x % tg.T, low) in shape else 0
            best = max(best, run)
        assert best >= 3, f"{zone}'s underside ends {best} px wide"


def test_the_shipped_planks_are_the_painted_ones():
    from PIL import Image
    for zone in BUILT_PLANKS:
        shipped = _tile(Image.open(tg.TILES / f"{zone}.png").convert("RGBA"), 0, 6)
        assert shipped.tobytes() == _one_way_tile(zone).tobytes(), f"assets/tiles/{zone}.png is stale"


def _lum(col):
    return 0.299 * col[0] + 0.587 * col[1] + 0.114 * col[2]


def test_the_evercrown_stands_before_the_inside_of_its_flower():
    # Bible 12.276 (pass 851). The ridge was rows of flat crystal teeth and the near layer eight tendrils that
    # ended in a level cut. (Either one back fails the grain check; the bed out, or a thing out, the shares.)
    assert tg.RIDGE_KIND["evercrown"] == "bloom"
    ridge, mid = np.array(tg.ridge("evercrown")), np.array(tg.evercrown_mid())
    for name, a, least in (("ridge", ridge, 0.12), ("mid", mid, 0.05)):
        cells = a.reshape(tg.BG_H // 2, 2, tg.BG_W // 2, 2, 4).swapaxes(1, 2).reshape(-1, 4, 4)
        cells = cells[(cells[..., 3] > 0).any(1)]
        fine = (cells != cells[:, :1]).any((1, 2)).mean()
        assert fine > least, f"{name}: only {fine:.3f} of its 2 px cells hold finer detail"
        assert set(np.unique(a[..., 3])) <= {0, tg.RIDGE_A, 255}, f"{name} is cut out, not faded"
        steps = np.abs(np.diff(_luma(Image_of(a)), axis=1, append=_luma(Image_of(a))[:, :1])).mean(0)
        assert steps[-1] <= np.percentile(steps, 99.5), f"{name}: its two ends meet in a line ({steps[-1]:.1f})"
    assert (ridge[576 + 300:, :, 3] == 255).all(), "the drift of petals fills the ridge's foot"
    drift = ridge[720:576 + 300]
    assert (drift[..., 3] > 0).mean() > 0.97 and len(np.unique(drift.reshape(-1, 4), axis=0)) >= 6, "it is a heap of petals, not a fill"
    air = (ridge[150:600, :, 3] == 0).mean()
    assert 0.3 < air < 0.8, f"{air:.2f} of the air over it is open"
    assert 0.08 < (mid[120:840, :, 3] > 0).mean() < 0.35, "the near vessels leave the ridge to be seen"
    lum = lambda a: _luma(Image_of(a))[a[..., 3] > 0].mean()
    assert lum(ridge[150:600]) > lum(mid) * 1.3, "the near layer stands darker than the ridge"


def Image_of(a):
    from PIL import Image
    return Image.fromarray(a)


def test_an_evercrown_shelf_is_a_whole_shape_with_a_pale_level_tread():
    # Bible 12.281 (pass 856): four shapes, each cut to every length a run has. Its first row runs the whole
    # length, because feet stand on it, and its tread is far lighter than anything under it.
    import bloom_shelves as bs
    picture, at = bs.sheet()
    px = np.array(picture)
    lum = px[..., :3] @ np.array([0.2126, 0.7152, 0.0722])
    for name in bs.SHELVES:
        for cells in bs.LENGTHS:
            # What the game never lays (GrownShelf.SMALL and TINY): a deep shape that short, a petal shorter still.
            if cells < 4 and name in ("calyx", "scales") or cells < 3 and name == "petal":
                continue
            x, y, w, h = at[name][str(cells)]
            assert w == cells * bs.CELL, f"{name} at {cells} cells is {w} px long"
            part, light = px[y:y + h, x:x + w, 3] > 0, lum[y:y + h, x:x + w]
            # A petal's curled tip is all it may lack.
            assert (~part[1]).sum() <= 16, f"{name} at {cells} cells: its tread has a gap"
            assert part[h // 2:].any(), f"{name} at {cells} cells has nothing under its tread"
            under = light[bs.TREAD + 2:][part[bs.TREAD + 2:]]
            assert light[1][part[1]].mean() > 2 * np.median(under), f"{name} at {cells} cells: tread and body are one value"
    looks = {name: (at[name]["8"][3], int((px[at[name]["8"][1]:, at[name]["8"][0]:][:at[name]["8"][3], :256, 3] > 0).sum())) for name in bs.SHELVES}
    assert len(set(looks.values())) == 4, f"four silhouettes, not one: {looks}"


def test_the_shipped_evercrown_shelves_are_fresh():
    import json
    import bloom_shelves as bs
    import support_paint as sp
    picture, at = bs.sheet()
    assert tg.Image.open(bs.OUT / "bloom_shelves.png").convert("RGBA").tobytes() == picture.tobytes(), "bloom_shelves.png is stale: run bloom_shelves.py"
    assert json.loads((bs.OUT / "bloom_shelves.json").read_text(encoding="utf8")) == at, "bloom_shelves.json is stale"
    stands, _ = sp.sheet("evercrown")
    assert tg.Image.open(sp.OUT / "supports_evercrown.png").convert("RGBA").tobytes() == stands.tobytes(), "supports_evercrown.png is stale: run support_paint.py"


def test_the_hearts_vault_is_whole_and_fresh():
    # Bible 12.308 (pass 883): two stems on the floor, and roots that cross the whole chamber with no cut in them.
    import heart_vault as hv
    picture = hv.sheet()
    assert tg.Image.open(hv.OUT).convert("RGBA").tobytes() == picture.tobytes(), "heart_vault.png is stale: run heart_vault.py"
    solid = np.array(picture)[..., 3] > 0
    stems, light = solid[:hv.STEMS_TALL], solid[hv.STEMS_TALL:hv.STEMS_TALL * 2]
    for _, middle in hv.STEMS:
        assert stems[-2, middle - 232:middle + 232].sum() > 40, "a stem stands on the floor"
    assert not (light & ~stems).any(), "light lies on the flesh alone"
    roots = solid[hv.STEMS_TALL * 2:hv.STEMS_TALL * 2 + hv.VAULT_TALL]
    inside = roots[:, hv.END_FADE:-hv.END_FADE]
    assert (inside.sum(0) > 40).all(), "no gap in the vault's roots"


def test_the_springs_buds_are_whole_and_fresh():
    # Bible 12.282 (pass 857): three buds, shut over open, hung by their stems from the top of their cells.
    import bloom_sockets as bk
    picture = bk.sheet()
    assert tg.Image.open(bk.OUT).convert("RGBA").tobytes() == picture.tobytes(), "bloom_sockets.png is stale: run bloom_sockets.py"
    px = np.array(picture).astype(int)
    w, h = bk.CELL
    shapes = set()
    for opened in range(2):
        for i in range(3):
            cell = px[opened * h:(opened + 1) * h, i * w:(i + 1) * w]
            solid = cell[..., 3] > 0
            assert solid[0, w // 2 - 12:w // 2 + 12].any(), "it hangs by its stem"
            assert not (solid[:, 0].any() or solid[:, -1].any() or solid[-1].any()), f"bud {i} is cut off at its cell's edge"
            # A bud the canvas cut has a ruled side: no edge column of one is long.
            cols = np.flatnonzero(solid.any(0))
            assert max(solid[:, cols[0]].sum(), solid[:, cols[-1]].sum()) < 20, f"bud {i} has a ruled side"
            shapes.add(solid.tobytes())
            if opened:
                # The hollow the game fills with light (HeartLight.MOUTH, GAPE), dark in the picture.
                assert cell[112:128, w // 2 - 20:w // 2 + 20, :3].mean() < 35, "the open bud's mouth is dark"
    assert len(shapes) == 6, "six silhouettes"


def test_no_vessel_of_the_evercrown_ends_in_a_level_cut():
    # The old tendrils ended in one, over the floor of a tall room. Every one that hangs narrows to a tip, and
    # every one that rises runs off the layer's foot.
    solid = np.array(tg.evercrown_mid())[..., 3] > 0
    for y in range(140, tg.BG_H - 1):
        ends = solid[y] & ~solid[y + 1]
        run = best = 0
        for on in ends:
            run = run + 1 if on else 0
            best = max(best, run)
        assert best < 26, f"a level cut {best} px wide at row {y}"
    assert solid[-1].any(), "the one that rises comes from under the layer"


def test_the_shipped_evercrown_backdrops_and_stalk_are_fresh():
    from PIL import Image
    import bloom_stalk
    for painter, name in ((tg.far_layer, "evercrown_far"), (tg.ridge_layer, "evercrown_ridge"), (tg.mid_layer, "evercrown_mid")):
        shipped = Image.open(tg.BG / f"{name}.png").convert("RGBA")
        assert shipped.tobytes() == painter("evercrown").convert("RGBA").tobytes(), f"assets/bg/{name}.png is stale"
    shipped = Image.open(bloom_stalk.OUT).convert("RGBA")
    assert shipped.tobytes() == bloom_stalk.sheet().tobytes(), "assets/scenery/bloom_stalk.png is stale: run bloom_stalk.py"


def test_the_shipped_core_eye_is_fresh():
    from PIL import Image
    import core_eye
    for name, want in core_eye.build().items():
        shipped = Image.open(core_eye.OUT / f"{name}.png").convert("RGBA")
        assert shipped.tobytes() == want.tobytes(), f"assets/bosses/everbloom_core/{name}.png is stale: run core_eye.py"


def test_the_shipped_heart_is_fresh():
    from PIL import Image
    import heart_eye
    for name, want in heart_eye.build().items():
        shipped = Image.open(heart_eye.OUT / f"{name}.png").convert("RGBA")
        assert shipped.tobytes() == want.tobytes(), f"assets/bosses/everbloom_heart/{name}.png is stale: run heart_eye.py"


def _solid_body_warmth(zone):
    """Mean (R - B) of a fully-solid interior tile for `zone`: positive is warm,
    negative cool. Covers the whole tile (body, sides, outline, cap)."""
    img = tg.Image.new("RGBA", (tg.T, tg.T), tg.CLEAR)
    tg.paint_tile(img, 0, 0, 255, zone, 101)
    rs = bs = n = 0
    for y in range(tg.T):
        for x in range(tg.T):
            p = img.getpixel((x, y))
            if p[3] == 0:
                continue
            rs += p[0]
            bs += p[2]
            n += 1
    return (rs - bs) / n


def test_haar_and_sunken_play_tiles_read_warm_against_their_cool_backdrop():
    # The independent grade (pass 505) read haar and sunken as a low-contrast
    # grey-green / grey-teal where the play field merged into the backdrop and mist.
    # Pass 524 warms their solid tiles from the cool "stone" lavender to "umber", so
    # the standable geometry (paint_limb "old bone", paint_spring "pale limestone")
    # reads warm against each zone's cool backdrop. Backdrop.ZONE_HAZE for both is
    # cool (haar Color8(74,84,98) and sunken Color8(56,62,80), each R-B = -24), so a
    # warm play tile is a clear temperature split. (Reverting either ramp to "stone"
    # makes the body cool, R-B negative, and fails this.)
    for zone in ("haar", "sunken"):
        warmth = _solid_body_warmth(zone)
        assert warmth >= 10.0, (
            f"{zone} play tile reads warm (R-B {warmth:+.1f} >= +10) against its "
            f"cool backdrop (haze R-B -24)")


def _scatter_seed(cx, cy):
    # Mirror TilesetFactory.ground(): four FULL variants (base tile + row-7 cols
    # 0-2) scattered across a solid field by a per-cell hash.
    full_idx = tg.blob_masks().index(255)
    h = abs((cx * 73856093) ^ (cy * 19349663))
    k = h % 4
    return (11 + full_idx) if k == 0 else 201 + (k - 1)


def test_paint_bricks_does_not_stack_its_vertical_joints_across_a_field():
    # The independent grade (pass 525) read the gameplay brick columns as one 32 px
    # tile copy-pasted down a pier. paint_bricks now carries a per-tile vertical
    # phase and a per-course horizontal jitter (running bond, bible 12.23), so the
    # vertical joints no longer land at the same x in every scattered tile. Over a
    # tall scattered field, no single interior pixel column is a vertical colour
    # edge (a joint) in most of its rows. The tile-seam columns (x % T == 0) are
    # skipped: adjacent atlas tiles are independent there, so an edge is inherent
    # and not the stacking the fix targets. Mutation: dropping the vertical phase
    # and the horizontal jitter (the old fixed half-brick bond) re-aligns the
    # interior joints (peak ~0.52) and fails.
    cols, rows = 6, 16
    img = tg.Image.new("RGBA", (cols * tg.T, rows * tg.T), tg.CLEAR)
    for cy in range(rows):
        for cx in range(cols):
            tg.paint_bricks(img, cx * tg.T, cy * tg.T, _scatter_seed(cx, cy), "stone")
    W, H = img.size
    peak = 0.0
    for x in range(1, W):
        if x % tg.T == 0:
            continue
        edges = sum(1 for y in range(H)
                    if img.getpixel((x, y))[:3] != img.getpixel((x - 1, y))[:3])
        peak = max(peak, edges / H)
    assert peak < 0.45, f"brick joints still stack into a column (peak interior edge share {peak:.2f})"


def _spring_lum_col(seed, x):
    img = tg.Image.new("RGBA", (tg.T, tg.T), tg.CLEAR)
    tg.paint_spring(img, 0, 0, seed, "umber")
    return [sum(img.getpixel((x, y))[:3]) / 3.0 for y in range(tg.T)]


def test_paint_spring_wraps_across_the_tile_width():
    # The sunken ashlar (bible 12.39) places its head joints modulo the tile width
    # and gives every block one body value, so a tile's right edge flows into its
    # own left edge (the seam guard of bible 12.23 still holds). The mean
    # luminance step across that wrap seam (col T-1 -> col 0) is no worse than a
    # typical interior step.
    for seed in (201, 202, 203):
        left, right = _spring_lum_col(seed, 0), _spring_lum_col(seed, tg.T - 1)
        seam = sum(abs(a - b) for a, b in zip(left, right)) / tg.T
        interior = 0.0
        for x in (tg.T // 4, tg.T // 2, 3 * tg.T // 4):
            a, b = _spring_lum_col(seed, x), _spring_lum_col(seed, x - 1)
            interior += sum(abs(p - q) for p, q in zip(a, b)) / tg.T
        interior /= 3.0
        assert seam <= interior * 1.6 + 6.0, (
            f"sunken ashlar does not wrap (seed {seed}): wrap seam {seam:.1f} vs "
            f"interior step {interior:.1f}")


def test_paint_spring_is_ashlar_not_stripes():
    # The pass 545 grade read the Sunken pillars as "striped wallpaper": the old
    # strata alternated two body values layer by layer at the same heights in
    # every tile. The ashlar gives every course the same body value (the most
    # common colour in each course is one palette name), and the head joints land
    # at different x across the scattered variants, so no joint runs down a
    # pillar. (Alternating the course value, or fixing the joint x, fails.)
    T, ch = tg.T, tg.SPRING_COURSE * tg.D
    seeds = (11 + tg.blob_masks().index(255), 201, 202, 203)
    joints = set()
    for seed in seeds:
        img = tg.Image.new("RGBA", (T, T), tg.CLEAR)
        tg.paint_spring(img, 0, 0, seed, "umber")
        bodies = []
        for course in range(T // ch):
            counts = {}
            for y in range(course * ch, course * ch + ch):
                for x in range(T):
                    p = img.getpixel((x, y))
                    counts[p] = counts.get(p, 0) + 1
            bodies.append(max(counts, key=counts.get))
            joints.update(tg.spring_joints(seed, course))
        assert len(set(bodies)) == 1, f"seed {seed}: the courses alternate body value {bodies}"
        assert bodies[0] == tg.c("umber-4"), f"seed {seed}: the body is umber-4"
    assert len(joints) >= 5, f"the head joints line up across the variants: {sorted(joints)}"
    for seed in range(300, 340):
        for course in range(T // ch):
            js = sorted(tg.spring_joints(seed, course))
            assert all(4 * tg.D <= j <= 12 * tg.D for j in js), f"a joint strays near the tile edge: {js}"
            if len(js) == 2:
                assert js[1] - js[0] >= 6 * tg.D, f"two joints make a sliver: {js}"


def _fill_busyness(zone, seed):
    """The share of neighbouring pixel pairs (right and below, wrapping) in one
    zone's full interior tile that change colour, and the share of pixels that
    differ from all four neighbours (single-pixel static)."""
    T = tg.T
    img = tg.Image.new("RGBA", (T, T), tg.CLEAR)
    tg.paint_tile(img, 0, 0, 255, zone, seed)
    px = lambda x, y: img.getpixel((x % T, y % T))[:3]
    diff = iso = 0
    for y in range(T):
        for x in range(T):
            p = px(x, y)
            n = [px(x + 1, y), px(x - 1, y), px(x, y + 1), px(x, y - 1)]
            diff += (p != n[0]) + (p != n[2])
            iso += all(p != q for q in n)
    return diff / (2 * T * T), iso / (T * T)


def test_graded_play_fill_is_calm():
    # The independent grade (pass 529) read the play tiles' interior fill as noisy
    # high-frequency texture: static-like dirt in the Haar and the Heartwood,
    # zig-zag strata in the Sunken, busy cobble in the Evercrown. Pass 534 rebuilt
    # those painters from long, flat marks (bible 12.28). Over the full tile and its
    # scattered variants, fewer than 23% of neighbouring pixel pairs change colour
    # (the old painters ran 26% to 33%) and almost no pixel stands alone. (Restoring
    # the old wood grain, strata or small cells fails the share.)
    for zone in ("haar", "heartwood", "sunken", "evercrown", "boughs"):  # boughs: pass 555
        seeds = (11 + tg.blob_masks().index(255), 201, 202, 203)
        edge = sum(_fill_busyness(zone, s)[0] for s in seeds) / len(seeds)
        iso = sum(_fill_busyness(zone, s)[1] for s in seeds) / len(seeds)
        assert edge < 0.23, f"{zone} fill is busy: {edge:.3f} of neighbour pairs change"
        assert iso < 0.01, f"{zone} fill has single-pixel static: {iso:.3f}"


def test_wood_strands_run_on_from_tile_to_tile():
    # With the noise gone, a layout drawn per tile cut a hard seam across every
    # tile row of the Heartwood walls. The shared grain (WOOD_GRAIN, 12.126) wraps
    # over the tile and a tile's own streaks stay inside it, so any two tiles have
    # the same pixels along all four edges: whatever lies next to a tile, the
    # grain runs on across the seam. (Keying the shared layout on the seed again,
    # or letting a tile's own streaks reach its edge, breaks the match.)
    T = tg.T
    for a, b in ((201, 202), (57, 203), (101, 211)):
        one = tg.Image.new("RGBA", (T, T), tg.CLEAR)
        two = tg.Image.new("RGBA", (T, T), tg.CLEAR)
        tg.paint_wood(one, 0, 0, a, "bark")
        tg.paint_wood(two, 0, 0, b, "bark")
        edge = [(k, 0) for k in range(T)] + [(k, T - 1) for k in range(T)] + [(0, k) for k in range(T)] + [(T - 1, k) for k in range(T)]
        same = sum(one.getpixel(p) == two.getpixel(p) for p in edge)
        assert same == len(edge), f"wood grain breaks at the tile seam ({a}->{b}): {same}/{len(edge)}"
        assert one.tobytes() != two.tobytes(), "the seed still varies the tile's own streaks"


def _wood_wall(painter_zone="heartwood", cols=4, rows=4):
    T = tg.T
    img = tg.Image.new("RGBA", (cols * T, rows * T), tg.CLEAR)
    for j in range(rows):
        for i in range(cols):
            tg.paint_tile(img, i * T, j * T, 255, painter_zone, 201 + (i * 7 + j * 13) % 40)
    return img


def test_wood_is_no_barcode():
    # The grade of pass 645 read the Heartwood's wood as "barcode stripes":
    # strands of two values running from the top of a wall to its foot on a fixed
    # beat (bible 12.28). The face is now one body value cut by grain streaks that
    # end (12.126). Over a wall of 4 x 4 fill tiles, no column keeps the grain's
    # shade for two tiles running, every column carries some grain (a bare column
    # at the tile's edge would draw a seam every tile), and none is all grain.
    # (The old strands ran the whole wall: a run of 128, columns of all grain
    # beside columns of none.)
    T = tg.T
    for zone, ramp in (("heartwood", "bark"), ("haar", "umber")):
        img = _wood_wall(zone)
        grain = tg.c(f"{ramp}-1")[:3]
        W, H = img.size
        longest, shares = 0, []
        for x in range(W):
            run = n = 0
            for y in range(H):
                if img.getpixel((x, y))[:3] == grain:
                    run += 1
                    n += 1
                    longest = max(longest, run)
                else:
                    run = 0
            shares.append(n / H)
        assert longest < 2 * T, f"{zone}: a grain streak runs {longest} px down the wall"
        assert min(shares) > 0 and max(shares) < 0.8, f"{zone}: grain columns beside bare ones ({min(shares):.2f} to {max(shares):.2f})"
        body = sum(img.getpixel((x, y))[:3] == tg.c(f"{ramp}-2")[:3] for x in range(W) for y in range(H)) / (W * H)
        assert 0.45 < body < 0.85, f"{zone}: one body value holds the face, got {body:.2f}"


def test_wood_trim_is_notched_where_grain_meets_it():
    # The rind under a wood floor's cap was notched where two strands met; it is
    # notched where a shared grain streak reaches the row under it, and only there.
    starts = tg.wood_strand_starts()
    assert 1 <= len(starts) <= 5, f"a few notches a tile, got {starts}"


def test_evercrown_cells_join_across_tile_edges():
    # The broad Evercrown cells (pass 534) were first drawn per tile, so every
    # one-tile ledge broke into the same cut-off cells every 32 px. The cells now
    # wrap over the tile (two across, two down, the points outside the tile copied
    # from the cells inside it) and share one layout (MEAT_CELLS), so any two
    # tiles meet with their seams joined (checked by eye on the drift_well ledges).
    # Held as: tiles of different seeds draw the same cells and differ only in the
    # rare pores. (Keying the cell centres on the seed again drops the agreement
    # to about half.)
    T = tg.T
    for a, b in ((201, 202), (57, 203), (101, 221)):
        ia = tg.Image.new("RGBA", (T, T), tg.CLEAR)
        ib = tg.Image.new("RGBA", (T, T), tg.CLEAR)
        tg.paint_meteor(ia, 0, 0, a, "night")
        tg.paint_meteor(ib, 0, 0, b, "night")
        same = sum(ia.getpixel((x, y)) == ib.getpixel((x, y)) for x in range(T) for y in range(T))
        assert same / (T * T) >= 0.95, (
            f"evercrown tiles {a} and {b} draw different cells ({same}/{T * T} agree)")


def _one(name):
    """Runs one test by name: (its name, what it said if it failed)."""
    import traceback
    try:
        globals()[name]()
    except Exception:
        return name, traceback.format_exc()
    return name, None


def main():
    """`--jobs=N` runs the tests in N processes, for they share nothing, and reports every failure."""
    tests = [v for k, v in sorted(globals().items()) if k.startswith("test_") and callable(v)]
    jobs = next((int(a.split("=")[1]) for a in sys.argv if a.startswith("--jobs=")), 1)
    if jobs > 1:
        from concurrent.futures import ProcessPoolExecutor
        with ProcessPoolExecutor(jobs) as pool:
            failed = [(n, why) for n, why in pool.map(_one, [t.__name__ for t in tests]) if why]
        for n, why in failed:
            print(f"FAILED  {n}\n{why}")
        print(f"\n{len(tests) - len(failed)} checks passed, {len(failed)} failed")
        sys.exit(1 if failed else 0)
    for t in tests:
        t()
        print(f"ok  {t.__name__}")
    print(f"\n{len(tests)} checks passed")


# --- The Evercrown's grown shelf (bible 12.34, pass 542) -------------------------
def _shelf():
    t = _one_way_tile("evercrown")
    return t, t.load()


def test_evercrown_shelf_is_grown_from_the_zone_not_hot_stillglass():
    # The grade (pass 540) read the old crystal-ramp board as a flat hot-magenta
    # prop. The shelf is now night-ramp matter with only a glaze of crystal-3.
    # (Restoring PLANK["evercrown"]["wood"] = "crystal" fails this.)
    t, px = _shelf()
    hot = {tg.c(f"crystal-{i}")[:3] for i in (4, 5, 6, 7)}
    names = {tg.c(n)[:3]: n for n in tg.PAL}
    seen = {}
    for y in range(t.height):
        for x in range(t.width):
            p = px[x, y]
            if p[3]:
                assert p[:3] not in hot, f"hot stillglass at {x},{y}"
                # The sinew in the notches is crystal-1 (wine, bible 12.48); the
                # glaze on the lit rim is the lighter crystal.
                n = "sinew" if names[p[:3]] == "crystal-1" else names[p[:3]].rsplit("-", 1)[0]
                seen[n] = seen.get(n, 0) + 1
    total = sum(seen.values())
    assert seen.get("night", 0) > 0.7 * total, f"the shelf is mostly night matter: {seen}"
    assert 0 < seen.get("crystal", 0) < 0.08 * total, f"crystal is only a glaze: {seen}"
    assert seen.get("sinew", 0) > 0, "sinew shows in the notches"


def test_evercrown_shelf_sits_on_the_world_pixel_grain():
    t, px = _shelf()
    D = tg.D
    for y in range(0, t.height, D):
        for x in range(0, t.width, D):
            block = {px[x + i, y + j] for i in range(D) for j in range(D)}
            assert len(block) == 1, f"block {x},{y} is split: {block}"


def test_evercrown_shelf_has_an_unbroken_lit_top_and_a_shadowed_underside():
    # The top band runs the whole tile, so a run of shelves reads as one ledge;
    # the top is lit and the underside closes in night-0, the top never does.
    # (Shading the lobes from below, or outlining all round, fails this.)
    t, px = _shelf()
    W = tg.T // tg.D
    top = [px[x * tg.D, 0] for x in range(W)]
    assert all(p[3] for p in top), "the top band is unbroken"
    assert tg.c("night-0") not in top, "no outline along the lit top"
    lum_top = sum(_lum(p) for p in top) / W
    skip = {tg.c(n)[:3] for n in ("night-0", "crystal-1", "sky-4", "sky-6")}
    under = [px[x * tg.D, y * tg.D] for x in range(W) for y in (2, 3, 4)
             if px[x * tg.D, y * tg.D][3] and px[x * tg.D, y * tg.D][:3] not in skip]
    assert lum_top > sum(_lum(p) for p in under) / len(under) + 20, "the top is lit, the lobes fall into shade"
    for x in range(W):
        col = [px[x * tg.D, y * tg.D] for y in range(6)]
        body = [i for i, p in enumerate(col) if p[3] and p[:3] != tg.c("crystal-1")[:3]]
        if body:
            assert col[body[-1]][:3] == tg.c("night-0")[:3], f"column {x} closes in night-0"


def test_evercrown_shelf_tiles_seamlessly():
    # Lobes sum to the tile width and the top band meets itself across the seam.
    t, px = _shelf()
    assert sum(tg.SHELF_SEGS) == tg.T // tg.D
    for y in range(2):
        assert px[0, y * tg.D] == px[t.width - 1, y * tg.D] or (px[0, y * tg.D][3] and px[t.width - 1, y * tg.D][3])


def _ember():
    return {tg.c(f"ember-{i}")[:3] for i in range(8)}


def _uses(img, colours):
    """How many opaque pixels of `img` are one of `colours` (RGB triples)."""
    px = img.convert("RGBA").load()
    w, h = img.size
    return sum(1 for y in range(h) for x in range(w) if px[x, y][3] and px[x, y][:3] in colours)


def test_the_evercrown_keeps_red_for_what_hurts():
    # Design bible 12.48: in the Evercrown the ember ramp belongs to what hurts
    # (thorn bulbs, fire seals, a foe's tell). Its tiles, backdrops and decor
    # carry none, so a red thing on screen is a threat. (Putting the ember seam
    # back in paint_meteor, the red bead on a tendril or the red core glow fails.)
    ember = _ember()
    tile = tg.Image.new("RGBA", (tg.T * 4, tg.T), tg.CLEAR)
    for i in range(4):
        tg.paint_tile(tile, i * tg.T, 0, 255, "evercrown", 101 + i)
    assert _uses(tile, ember) == 0, "the Evercrown's solid tiles carry no ember"
    assert _uses(tg.evercrown_far(), ember) == 0, "the Evercrown's far wall carries no ember"
    assert _uses(tg.evercrown_mid(), ember) == 0, "the Evercrown's tendrils carry no ember"
    root = Path(__file__).resolve().parents[2]
    for rel in ("assets/tiles/evercrown.png", "assets/bg/evercrown_far.png",
                "assets/bg/evercrown_mid.png", "assets/decor/evercrown.png"):
        assert _uses(tg.Image.open(root / rel), ember) == 0, f"{rel} carries no ember"


def _hue(rgb):
    import colorsys
    return colorsys.rgb_to_hls(rgb[0] / 255, rgb[1] / 255, rgb[2] / 255)[0] * 360


def test_the_evercrown_cells_are_lit_by_their_pores():
    # Design bible 12.50 (pass 560): the Evercrown's tiles were violet on a wine
    # backdrop, a smaller hue step than Vorrhallow's. The cells keep a black-violet
    # body (the night ramp), and their lit rim and cool seams are on the sky ramp
    # (sky-3, sky-1): the cyan pores' light. The warm seams stay wine. (Putting the
    # rim back on night-3 or the seam on night-1 fails; so does a blue body.)
    T = tg.T
    tile = tg.Image.new("RGBA", (T, T), tg.CLEAR)
    tg.paint_meteor(tile, 0, 0, 101, "night")
    n = T * T
    body = _uses(tile, {tg.c("night-2")[:3]})
    rim = _uses(tile, {tg.c("sky-3")[:3]})
    cool = _uses(tile, {tg.c("sky-1")[:3]})
    warm = _uses(tile, {tg.c("crystal-1")[:3]})
    assert body / n >= 0.5, f"the cells' body is black-violet ({body}/{n})"
    assert 0.08 <= rim / n <= 0.3, f"the lit rim is the pores' blue, a line not a fill ({rim}/{n})"
    assert cool > 0 and warm > 0, "the seams are cool shadow and wine sinew"
    assert _uses(tile, {tg.c("night-3")[:3], tg.c("night-1")[:3]}) == 0, "no violet rim or seam is left"
    # The fill's mean hue leaves the night ramp's violet (about 255) for indigo,
    # away from the wine haze (about 295).
    px = tile.load()
    mean = [sum(px[x, y][i] for x in range(T) for y in range(T)) / n for i in range(3)]
    assert _hue(mean) <= 250, f"the fill's mean hue is indigo ({_hue(mean):.0f})"
    assert _hue(tg.c("night-2")) - _hue(mean) >= 4, "the fill is cooler than its body"
    # Only whole world pixels (12.28) and the committed atlas agrees.
    root = Path(__file__).resolve().parents[2]
    atlas = tg.Image.open(root / "assets/tiles/evercrown.png")
    assert _uses(atlas, {tg.c("sky-3")[:3]}) > 0, "the committed atlas carries the cool rim"


def test_evercrown_floor_stubs_do_not_pass_for_spikes():
    # Design bible 12.48: the floor's crystal stubs were tall bright splinters, the
    # shape and brightness of a row of spikes. They are short (under a spike's 10
    # world pixels) and no brighter than their night-3 rim.
    import random
    import decorgen as dg
    assert dg.EVERCROWN_STUB < 10, "a stub is shorter than a floor spike"
    cap = _lum(tg.c("night-3"))
    for seed in range(12):
        cell = dg.evercrown_shards(random.Random(seed))
        px = cell.img.load()
        w, h = cell.img.size
        rows = [y for y in range(h) if any(px[x, y][3] for x in range(w))]
        assert rows, "a stub is drawn"
        tall = (max(rows) - min(rows) + 1) / dg.D  # world pixels, with the outline
        assert tall <= dg.EVERCROWN_STUB + 2, f"seed {seed}: a stub stands {tall} px tall"
        for y in rows:
            for x in range(w):
                if px[x, y][3]:
                    assert _lum(px[x, y]) <= cap + 1, f"seed {seed}: a stub pixel is brighter than its rim"


def test_the_crystal_halls_ridges_sit_deep_in_their_own_hue():
    # Design bible 12.48: both halls shared one crystal-1 ridge, the value and hue
    # of their play tiles' shadows. Each ridge is now the darkest shade of its
    # zone's own hue: Vorrhallow's drowned blue, the Evercrown's wine.
    assert tg.RIDGE_COLOR["vorrhallow"] == ("sky-0", "sky-1")
    assert tg.RIDGE_COLOR["evercrown"] == ("crystal-0", "crystal-1")
    for z in ("vorrhallow", "evercrown"):
        body = tg.c(tg.RIDGE_COLOR[z][0])
        assert _lum(body) < 25, f"{z}: the ridge body (lum {_lum(body):.0f}) sits deep"
    v, e = tg.c("sky-0"), tg.c("crystal-0")
    assert v[2] > v[0] and e[0] > e[1], "blue for Vorrhallow, wine for the Evercrown"


def test_the_core_glow_is_a_fine_dither_not_blocks():
    # Design bible 12.48: the glow at the foot of the Evercrown's far wall was
    # random 4 px blocks, a band of checker noise behind the floor. It is an ordered
    # dither one world pixel fine that thickens downward to CORE_GLOW.
    far = tg.evercrown_far()
    px = far.load()
    glow = tg.c("crystal-2")
    def share(y0, y1):
        n = sum(1 for y in range(y0, y1) for x in range(0, tg.BG_W) if px[x, y] == glow)
        return n / ((y1 - y0) * tg.BG_W)
    top, foot = int(tg.BG_H * 0.8), tg.BG_H
    upper, lower = share(top, top + 8 * tg.D), share(foot - 8 * tg.D, foot)
    assert upper < 0.15 < lower <= tg.CORE_GLOW + 0.1, f"the glow thickens downward ({upper:.2f} to {lower:.2f})"
    # No lit run longer than two world pixels along the foot row: a dither, not blocks.
    y, run, longest = foot - tg.D, 0, 0
    for x in range(tg.BG_W):
        run = run + 1 if px[x, y] == glow else 0
        longest = max(longest, run)
    assert longest <= 2 * tg.D, f"the foot row has a lit run {longest} px long"


def test_a_stillglass_shard_has_two_facets_and_a_lit_rim():
    # 12.51: a shard is a prism, not a flat spear: a lit facet with a bright rim
    # toward the top-left light, and a facet in shade.
    from PIL import Image
    img = Image.new("RGBA", (tg.BG_W, tg.BG_H), tg.CLEAR)
    tg.stillglass_shard(img, 100, 200, 0.7, 30, 12, ("crystal-6", "crystal-4", "crystal-2"))
    counts = {}
    for y in range(0, tg.BG_H, tg.D):
        for x in range(0, tg.BG_W, tg.D):
            p = img.getpixel((x, y))
            if p[3]:
                counts[p] = counts.get(p, 0) + 1
    rim, body, shade = (counts.get(tg.c(n), 0) for n in ("crystal-6", "crystal-4", "crystal-2"))
    total = rim + body + shade
    assert total == sum(counts.values()) and total > 120, "the shard is drawn in its three colours only"
    assert shade > total * 0.3 and body > total * 0.2, f"two facets ({body} lit, {shade} in shade)"
    assert 0 < rim < body + shade, f"a rim, not a fill ({rim})"
    # The rim is on the side toward the light: its mean lies up and left of the shade's.
    def mean(col):
        pts = [(x, y) for y in range(0, tg.BG_H, tg.D) for x in range(0, tg.BG_W, tg.D) if img.getpixel((x, y)) == tg.c(col)]
        return sum(x + y for x, y in pts) / len(pts)
    assert mean("crystal-6") < mean("crystal-2"), "the rim faces the top-left light"


# --- Wear on the Sunken Spring's ashlar (bible 12.55, pass 568) --------------------
def _spring_wear(seed):
    """What spring_wear alone draws for one seed: {(x, y): colour} in render px."""
    img = tg.Image.new("RGBA", (tg.T, tg.T), tg.CLEAR)
    tg.spring_wear(img, 0, 0, seed, "umber")
    px = img.load()
    return {(x, y): px[x, y] for y in range(tg.T) for x in range(tg.T) if px[x, y] != tg.CLEAR}


def _moss_run(marks):
    """The longest run of the moss's body colour along one row, in world px."""
    body, best = tg.c(f"{tg.SPRING_MOSS}-3"), 0
    for y in range(0, tg.T, tg.D):
        run = 0
        for x in range(0, tg.T, tg.D):
            run = run + 1 if marks.get((x, y)) == body else 0
            best = max(best, run)
    return best


def test_sunken_wear_is_on_tiles_that_have_variants_only():
    # A mark on a tile with no variants repeats down every pier (12.47): the 47
    # blob tiles (seeds 11 to 57) and the top and bottom edge variants stay
    # clean. The scattered field variants and the two face variants carry wear.
    for seed in list(range(11, 58)) + [61, 62, 63, 71, 72, 73]:
        assert not _spring_wear(seed), f"seed {seed} has no variants and must stay clean"
    worn = [seed for seed in (201, 202, 203, 211, 212, 221, 222, 81, 82) if _spring_wear(seed)]
    assert len(worn) >= 6, f"most of the variants carry a mark: {worn}"


def test_sunken_moss_sits_in_a_bed_joint_of_the_lit_tiles():
    # A clump is a run of four world pixels or more of moss along a bed joint
    # (the drips of 12.39 are one world pixel wide). Two of the three surface
    # variants and both face variants grow one; the third surface variant and
    # the darkened tiers grow none.
    beds = {(tg.SPRING_COURSE - 1) * tg.D, (2 * tg.SPRING_COURSE - 1) * tg.D}
    body = tg.c(f"{tg.SPRING_MOSS}-3")
    for seed in tg.SPRING_MOSS_SEEDS:
        marks = _spring_wear(seed)
        assert _moss_run(marks) >= 4, f"seed {seed}: a clump of moss ({_moss_run(marks)} world px)"
        rows = {}
        for (x, y), col in marks.items():
            if col == body:
                rows[y] = rows.get(y, 0) + 1
        assert max(rows, key=rows.get) in beds, f"seed {seed}: the clump lies along a bed joint"
        xs = [x for (x, y), col in marks.items() if col[:3] in [tg.c(f"{tg.SPRING_MOSS}-{k}")[:3] for k in (2, 3, 4)]]
        assert min(xs) >= 2 * tg.D and max(xs) < tg.T - 2 * tg.D, f"seed {seed}: the moss clears the face's outline"
    for seed in (202, 211, 212, 221, 222):
        assert _moss_run(_spring_wear(seed)) == 0, f"seed {seed} grows no moss"


def test_sunken_blocks_chip_at_a_head_joint():
    # A chip is the block's lit corner broken away, in the joint's colour, right
    # of a head joint and under a bed joint. Between a third and four fifths of
    # the variants carry one, so a pier is worn but not peppered.
    joint, chipped = tg.c("umber-1"), 0
    seeds = range(300, 400)
    for seed in seeds:
        marks = _spring_wear(seed)
        found = False
        for course in range(tg.T // (tg.SPRING_COURSE * tg.D)):
            j = tg.spring_joints(seed, course)[0]
            y0 = course * tg.SPRING_COURSE * tg.D
            corner = [marks.get((j + tg.D + dx, y0 + dy)) for dx in range(tg.D) for dy in range(tg.D)]
            if all(col == joint for col in corner):
                # Two world pixels along the top, one fewer on the next row down.
                assert marks.get((j + 2 * tg.D, y0)) == joint, f"seed {seed}: the chip is two wide at the top"
                found = True
        chipped += found
    share = chipped / len(seeds)
    assert 0.33 < share < 0.8, f"the share of variants with a chipped block: {share:.2f}"


def test_sunken_deep_tiers_are_calm_and_its_patch_is_great_blocks():
    # Bible 12.181 (pass 704): "the source hall's noisy brick". The darkened tiers
    # have two to four tiles each, so a mark on one came back every other tile: a
    # deep wall was a grid of the same crack, pore and drip. They keep their
    # joints, lit edges and chips, and nothing else. The patch is one course of
    # great blocks, never smaller than the usual courses (the old thin courses read
    # as brick at another pixel scale).
    T, D = tg.T, tg.D
    ch = tg.SPRING_COURSE * D
    chip_most = 9 * D * D                       # a three-pixel chip and its shade
    calm = (101, 102, 103, 104, 211, 212, 221, 222, 231, 232, 233, 234, 235, 236)
    stains = {tg.c("sky-3"), tg.c("moss-3")}
    for seed in calm:
        assert tg.spring_calm(seed), f"seed {seed} is a darkened tier"
        assert len(_spring_wear(seed)) <= chip_most, f"seed {seed}: a deep tile carries a crack or moss"
        img = tg.Image.new("RGBA", (T, T), tg.CLEAR)
        tg.paint_spring(img, 0, 0, seed, "umber")
        shade = tg.c("umber-3")
        for course in range(T // ch):
            joints = tg.spring_joints(seed, course)
            for ly in range(2 * D, ch - 2 * D):
                for x in range(T):
                    px = img.getpixel((x, course * ch + ly))
                    assert px not in stains, f"seed {seed}: a drip at {x},{course * ch + ly}"
                    rx = min((j - x - 1) % T for j in joints)
                    lx = min((x - j) % T for j in joints)
                    if px == shade and rx >= D and lx >= 2 * D:
                        # Only a chip's broken face may shade a block's middle.
                        assert (x, course * ch + ly) in _spring_wear(seed), f"seed {seed}: a pore at {x},{course * ch + ly}"
    cracked = [s for s in tg.SPRING_SURFACE_SEEDS if len(_spring_wear(s)) > chip_most]
    assert cracked, "the surface field still cracks"
    spec = tg.PATCHES["sunken"]
    assert min(spec["courses"]) >= tg.SPRING_COURSE, f"the patch's courses {spec['courses']} are smaller than the wall's"


def test_sunken_wear_is_drawn_in_whole_world_pixels():
    # 12.28: the chip and the moss are blocks of whole world pixels. (The crack
    # is a hairline one render pixel wide, as in the other masonry, so the tiles
    # that carry one are left out.)
    D = tg.D
    checked = 0
    for seed in list(range(101, 131)) + list(tg.SPRING_MOSS_SEEDS):
        if seed >= tg.INTERIOR_SEED and tg.hash2(seed, 0, 31) > tg.FIELD_CRACK:
            continue
        marks = _spring_wear(seed)
        for (x, y), col in marks.items():
            bx, by = x - x % D, y - y % D
            assert all(marks.get((bx + dx, by + dy)) == col for dx in range(D) for dy in range(D)), (
                f"seed {seed}: a mark at {(x, y)} is not a whole world pixel")
        checked += 1
    assert checked >= 10


def _fill_pair():
    from PIL import Image
    src = Image.open(tg.PIXELLAB_SETS["hearthroot"]["fill"]).convert("RGBA")
    return src, tg.grown_fill(src)


def test_a_fill_grows_in_patches():
    # Bible 12.90: the growth is alive in some copies of the texture and carved
    # stone in others, so a wall does not wear one overlay on every block.
    # (FILL_BARE and FILL_MOSS at 0 leave every copy alive and fail here.)
    src, out = _fill_pair()
    w = src.width
    assert out.size == (w * tg.FILL_REPEAT, w * tg.FILL_REPEAT)
    assert out.width >= 16 * tg.T, "the fill repeats no sooner than every 16 tiles"
    spx, opx = src.load(), out.load()
    whole = sum(tg.is_growth(spx[x, y]) for x in range(w) for y in range(w))
    alive = []
    for by in range(tg.FILL_REPEAT):
        for bx in range(tg.FILL_REPEAT):
            n = sum(tg.is_growth(opx[bx * w + x, by * w + y]) for x in range(w) for y in range(w))
            alive.append(n / whole)
    assert min(alive) < 0.2, f"some copy is nearly bare, got {min(alive):.2f}"
    assert max(alive) > 0.7, f"some copy is mostly alive, got {max(alive):.2f}"
    share = sum(alive) / len(alive)
    assert 0.3 <= share <= 0.6, f"between a third and six tenths of the growth lives, got {share:.2f}"


def test_a_carved_root_is_stone_and_the_stone_is_untouched():
    src, out = _fill_pair()
    w = src.width
    spx, opx = src.load(), out.load()
    stone = {spx[x, y] for x in range(w) for y in range(w) if not tg.is_growth(spx[x, y])}
    for y in range(out.height):
        for x in range(out.width):
            a, b = spx[x % w, y % w], opx[x, y]
            if not tg.is_growth(a):
                assert a == b, f"stone at {(x, y)} changed"
            elif b != a:
                assert b in stone, f"a carved root at {(x, y)} is not one of the stone's colours"
                assert tg._lum(b) <= tg._lum(a) + 8, f"a carved root at {(x, y)} is brighter than the root was"


def test_a_fills_patches_wrap():
    # The fill tiles sideways and down, so the patches must meet across its edge.
    size = 128 * tg.FILL_REPEAT
    for k in range(0, size, 7):
        assert abs(tg._loop_noise(0, k, 5, tg.FILL_PATCH, size // tg.FILL_PATCH)
                   - tg._loop_noise(size, k, 5, tg.FILL_PATCH, size // tg.FILL_PATCH)) < 1e-9
        assert abs(tg._loop_noise(k, 0, 5, tg.FILL_PATCH, size // tg.FILL_PATCH)
                   - tg._loop_noise(k, size, 5, tg.FILL_PATCH, size // tg.FILL_PATCH)) < 1e-9
    # And the shipped file is what the generator makes.
    from PIL import Image
    shipped = Image.open(tg.TILES / "hearthroot_fill.png").convert("RGBA")
    assert shipped.tobytes() == _fill_pair()[1].tobytes(), "assets/tiles/hearthroot_fill.png is stale"


def test_a_patch_is_another_coursing_in_the_zones_own_tones():
    # Bible 12.91: each patch zone's second coursing sums to a tile, differs from
    # the zone's usual one, runs its blocks through the tile seams, and uses only
    # the colours the zone's own stone has.
    T, D = tg.T, tg.D
    usual = {"vorrhallow": (8, 8), "spires": tg.SHRINE_COURSES, "sunken": (tg.SPRING_COURSE,) * 2}
    for zone, spec in tg.PATCHES.items():
        assert sum(spec["courses"]) * D == T, f"{zone}: the courses do not fill a tile"
        assert tuple(spec["courses"]) != tuple(usual[zone]), f"{zone}: the patch is the usual coursing"
        ramp = tg.ZONES[zone]["ramp"]
        allowed = {tg.c(spec["joint"])} | {tg.c(f"{ramp}-{i}") for i in range(spec["body"] - 1, spec["body"] + 2)}
        for v in range(tg.PATCH_VARIANTS):
            seed = tg.PATCH_SEED + v
            for course in range(len(spec["courses"])):
                for j in tg.patch_joints(spec, seed, course):
                    assert 2 * D <= j <= T - 2 * D, f"{zone}: a joint {j} sits at the tile's edge"
            img = tg.Image.new("RGBA", (T, T), tg.CLEAR)
            tg.paint_patch(img, 0, 0, zone, seed)
            seen = {img.getpixel((x, y)) for y in range(T) for x in range(T)}
            assert seen <= allowed, f"{zone}: a patch tile has colours that are not its stone's"
            # No joint at either edge: a block passes into the next patch tile.
            joint = tg.c(spec["joint"])
            for x in (0, T - 1):
                column = [img.getpixel((x, y)) for y in range(T)]
                assert column.count(joint) < T, f"{zone}: column {x} is a joint with no end asked for"
            ended = tg.Image.new("RGBA", (T, T), tg.CLEAR)
            tg.paint_patch(ended, 0, 0, zone, seed, True, True)
            for x in (0, T - 1):
                assert all(ended.getpixel((x, y)) == joint for y in range(T)), f"{zone}: an end has no joint at column {x}"
    # A bond: no head joint of the small brick stands over the one below it.
    spec = tg.PATCHES["vorrhallow"]
    for v in range(tg.PATCH_VARIANTS):
        rows = [tg.patch_joints(spec, tg.PATCH_SEED + v, k) for k in range(4)]
        for a, b in zip(rows, rows[1:]):
            assert not set(a) & set(b), f"the small brick stacks its joints: {rows}"


def test_the_shipped_atlases_carry_their_patches():
    from PIL import Image
    T = tg.T
    for zone in tg.ZONES:
        if zone in tg.PIXELLAB_SETS:
            continue
        shipped = Image.open(tg.TILES / f"{zone}.png").convert("RGBA")
        if zone not in tg.PATCHES:
            assert shipped.height == 10 * T, f"{zone}: an atlas without patches is ten rows"
            continue
        assert shipped.height == 13 * T, f"{zone}: the atlas has no patch rows"
        fresh = Image.new("RGBA", (T * tg.COLS, 13 * T), tg.CLEAR)
        tg.paint_patches(fresh, zone)
        box = (0, tg.PATCH_ROW * T, T * tg.COLS, 13 * T)
        assert shipped.crop(box).tobytes() == fresh.crop(box).tobytes(), f"assets/tiles/{zone}.png is stale"


def test_a_blend_holds_two_tiers_block_by_block():
    # Bible 12.99: a blend is a field tile whose blocks stand in one of two
    # neighbouring tiers, half the tile each, in the whole tile and in each half.
    T = tg.T
    names = {v[:3]: k for k, v in tg.PAL.items()}
    for zone in tg.ZONES:
        if zone in tg.PIXELLAB_SETS:
            continue
        taken = []
        for v in range(tg.BLEND_VARIANTS):
            seed = tg.BLEND_SEED + v
            plain = tg.Image.new("RGBA", (T, T), tg.CLEAR)
            tg.paint_tile(plain, 0, 0, 255, zone, seed)
            blocks = tg.tile_blocks(plain, 0, 0, seed, tg.zone_has_joints(zone))
            assert len(blocks) == T * T, f"{zone}: every pixel belongs to a block"
            assert len(set(blocks.values())) >= 2, f"{zone}: a field tile is one block"
            img = tg.Image.new("RGBA", (T, T), tg.CLEAR)
            dark = tg.paint_blend(img, 0, 0, zone, seed, 0, taken)
            taken.append(dark)
            # A block is dark or it is not: none is cut by the choice.
            for lab in set(blocks.values()):
                cells = {q for q, b in blocks.items() if b == lab}
                assert cells <= dark or not cells & dark, f"{zone}: a block stands in both tiers"
            # A dark pixel is one step down its ramp; the rest are untouched.
            for (x, y) in blocks:
                was, now = plain.getpixel((x, y)), img.getpixel((x, y))
                if (x, y) not in dark:
                    assert was == now, f"{zone}: a light block changed"
                    continue
                name = names.get(was[:3])
                if name is None:
                    continue
                ramp, i = name.rsplit("-", 1)
                want = tg.c("night-0") if int(i) == 0 else tg.c(f"{ramp}-{int(i) - 1}")
                assert now == want, f"{zone}: a dark block is not one step down"
            h = T // 2
            parts = {"tile": lambda q: True, "west": lambda q: q[0] < h, "east": lambda q: q[0] >= h,
                     "upper": lambda q: q[1] < h, "lower": lambda q: q[1] >= h}
            for name, inside in parts.items():
                area = sum(1 for q in blocks if inside(q))
                share = sum(1 for q in dark if inside(q)) / area
                assert 0.1 <= share <= 0.9, f"{zone}: the {name} of blend {v} is {share:.2f} dark"
        for a in range(len(taken)):
            for b in range(a):
                assert len(taken[a] ^ taken[b]) >= tg.BLEND_APART * T * T, f"{zone}: blends {a} and {b} are one tile"


def test_the_shipped_atlases_carry_their_blends():
    from PIL import Image
    T = tg.T
    for zone in tg.ZONES:
        if zone in tg.PIXELLAB_SETS:
            continue
        shipped = Image.open(tg.TILES / f"{zone}.png").convert("RGBA")
        fresh = Image.new("RGBA", (T * tg.COLS, 10 * T), tg.CLEAR)
        tg.paint_blends(fresh, zone)
        box = (tg.BLEND_COL * T, tg.BLEND_ROW * T, T * tg.COLS, (tg.BLEND_ROW + 1) * T)
        assert shipped.crop(box).tobytes() == fresh.crop(box).tobytes(), f"assets/tiles/{zone}.png is stale"


def test_vorrhallow_stands_before_the_dwarf_kings():
    # Bible 12.269 (pass 846). The ridge was two rows of round arches, the mid six thin columns and
    # the far seven more, all at one value. It is two colossal kings, the city at their feet and what
    # fell, each a step darker, behind two pillars darker than the kings. (The arcade fails the first
    # check; the pillars at the kings' own value fail the last.)
    assert tg.RIDGE_KIND["vorrhallow"] == "kings", "the hall has its kings"
    a = np.array(tg.ridge("vorrhallow")).astype(int)
    weigh = np.array([0.299, 0.587, 0.114])
    luma = a[..., :3] @ weigh

    def plane(r0, r1, c0=0, c1=640):
        at = (slice(tg.KINGS_TOP + r0 * tg.D, tg.KINGS_TOP + r1 * tg.D), slice(c0 * tg.D, c1 * tg.D))
        return np.median(luma[at][a[at][..., 3] > 0])

    king, city, fallen = plane(110, 200, 110, 230), plane(270, 300, 260, 380), plane(368, 384)
    assert king > city * 1.25 and city > fallen * 1.5, f"the planes stand at {king:.0f}, {city:.0f} and {fallen:.0f}"
    assert (a[..., 2] >= a[..., 0])[a[..., 3] > 0].mean() > 0.99, "the hall is cold: no warm stone in it"
    open_ = a[tg.KINGS_TOP:tg.KINGS_TOP + 220 * tg.D, :, 3] == 0
    assert 0.3 < open_.mean() < 0.7, f"{open_.mean():.2f} of the hall is open between them"
    steps = np.abs(np.diff(luma[:, :: tg.D], axis=1, append=luma[:, :1])).mean(0)
    assert steps[-1] <= np.percentile(steps[:-1], 99), f"the seam shows: {steps[-1]:.1f}"
    # The back pillars stop at their capitals, well under the layer's top.
    assert all(1 - top * tg.D / tg.BG_H <= tg.FAR_RUN_MAX for _, _, top in tg.BACK_PILLARS)
    mid = np.array(tg.vorrhallow_mid()).astype(int)
    ink = mid[..., 3] > 0
    glass = ink & (mid[..., 0] - mid[..., 1] > 34)
    assert 0.08 < ink.mean() < 0.3, f"the pillars cover {ink.mean():.2f} of the view"
    assert 0.05 < glass.sum() / ink.sum() < 0.35, "each is split by stillglass, and is stone first"
    assert not (ink & (mid[..., 1] - np.maximum(mid[..., 0], mid[..., 2]) > 20)).any(), "the green key is on it"
    stone = np.median((mid[..., :3] @ weigh)[ink & ~glass])
    assert stone < king * 0.75, f"the near stone ({stone:.0f}) stands a step under the kings ({king:.0f})"


def test_one_light_lies_in_the_still_mist():
    # Bible 12.270 (pass 847): the far layer was one blue from side to side. The mist has one lit place now, and
    # the kings and the pillars before it are darker. (The light out, warm, or as dim as the kings fails this.)
    weigh = np.array([0.299, 0.587, 0.114])
    sky = np.array(tg.vorrhallow_far()).astype(int)[..., :3]
    luma = sky @ weigh
    cx, cy, rx, ry = (v * tg.D for v in tg.STILL_LIGHT)
    heart = luma[cy - ry // 3:cy + ry // 3, cx - rx // 4:cx + rx // 4]
    away = luma[cy - ry // 3:cy + ry // 3, :rx // 3]
    assert np.median(heart) > 2.5 * np.median(away), f"the light is {np.median(heart):.0f} in a mist of {np.median(away):.0f}"
    assert (luma > 130).mean() < 0.2, "it is one place, not the whole sky"
    red = sky[cy - ry // 3:cy + ry // 3, cx - rx // 4:cx + rx // 4].reshape(-1, 3).mean(0)
    assert red[2] > red[0], f"its light is cold ({red.round()})"
    ridge = np.array(tg.ridge("vorrhallow")).astype(int)
    assert np.median(heart) > 1.5 * np.percentile((ridge[..., :3] @ weigh)[ridge[..., 3] > 0], 90), "the kings stand dark on it"
    seam = np.abs(luma[:, 0] - luma[:, -1]).mean()
    assert seam < 12, f"the sky's two ends differ by {seam:.0f}"


def test_vorrhallows_glass_comes_to_a_point():
    # Bible 12.269: the picture's key had eaten the tips of the west pillar's shards, which left them cut flat. No shard
    # starts flat, and the lowest narrows to its root (12.296: it ran on under the picture's foot, and ended in a level cut).
    a = np.array(tg.vorrhallow_mid()).astype(int)
    glass = (a[..., 3] > 0) & (a[..., 0] - a[..., 1] > 34)
    assert glass.any(), "the pillars are split by stillglass"
    for side in (glass[:, :640], glass[:, 640:]):
        rows = np.flatnonzero(side.any(1))
        for row, most in ((rows[0], 4), (rows[-1], 8)):
            assert side[row].sum() <= most, f"a shard ends {side[row].sum()} px wide at row {row}"


def test_vorrhallows_backdrop_is_at_the_canvass_own_grain():
    # Bible 12.296. The pass 870 grade: "coarse backdrops behind fine sprites". Both layers were half a canvas laid in
    # 2 px blocks. (Either laid that way again has no finer detail at all, and fails.)
    for name, layer in (("ridge", tg.ridge_layer), ("mid", tg.mid_layer)):
        a = np.array(layer("vorrhallow").convert("RGBA"))
        cells = a.reshape(tg.BG_H // 2, 2, tg.BG_W // 2, 2, 4).swapaxes(1, 2).reshape(-1, 4, 4)
        cells = cells[(cells[..., 3] > 0).any(1)]
        broken = (cells != cells[:, :1]).any((1, 2)).mean()
        assert broken > 0.05, f"{name}: only {broken:.3f} of its painted 2 px cells hold any finer detail"


def test_vorrhallows_planes_narrow_as_they_recede():
    # Bible 12.296: depth by value. The kings wore near-black outlines, as the play plane does. No line on a king is darker
    # than the city's lit walls now, and no plane holds more range than the one before it.
    import kings_hall as hall
    luma = lambda tone: np.array(tg.c(tone)[:3]) @ hall.WEIGH
    spans = [[luma(t) for _, t in plane] for plane in (hall.KING, hall.CITY, hall.FALLEN)]
    king, city, fallen = spans
    assert min(king) >= max(city) and min(city) >= min(fallen), f"the planes cross: {spans}"
    a = np.array(tg.ridge("vorrhallow")).astype(int)
    high = a[300:560]                                       # over the city's roofs
    assert (high[high[..., 3] > 0][:, :3] @ hall.WEIGH).min() >= min(king) - 1, "a line on the kings is darker than their plane"
    assert (a[-1] == (*tg.c("night-0")[:3], 255)).all(), "what fell is solid to the layer's foot"


def test_the_shipped_vorrhallow_backdrops_are_fresh():
    for name, layer in (("ridge", tg.ridge_layer), ("mid", tg.mid_layer)):
        shipped = np.array(Image.open(tg.BG / f"vorrhallow_{name}.png").convert("RGBA"))
        assert (shipped == np.array(layer("vorrhallow").convert("RGBA"))).all(), f"vorrhallow_{name}.png is stale: run tilegen.py"


def _luma(img):
    return np.array(img).astype(int)[..., :3] @ np.array([0.299, 0.587, 0.114])


def test_the_haar_stands_before_its_drowned_wood():
    # Bible 12.272 (pass 849). The ridge was mounds in contour lines. It is far trees, then the chapel and
    # the oaks, then a bank of reeds, each a step darker. (The mounds fail the first check, one value the second.)
    assert tg.RIDGE_KIND["haar"] == "marsh", "the marsh has its wood"
    img = tg.ridge("haar")
    a, luma = np.array(img).astype(int), _luma(img)

    def plane(x0, x1, y0, y1):
        at = (slice(tg.MARSH_TOP + y0, tg.MARSH_TOP + y1), slice(x0, x1))
        return np.mean(luma[at][a[at][..., 3] > 0])

    far, oak, mud = plane(600, 625, 100, 180), plane(380, 420, 180, 300), plane(0, 1280, 470, 500)
    assert far > oak * 1.25 and oak > mud * 1.5, f"the planes stand at {far:.0f}, {oak:.0f} and {mud:.0f}"
    open_ = a[tg.MARSH_TOP:tg.MARSH_TOP + 290, :, 3] == 0
    assert 0.5 < open_.mean() < 0.85, f"{open_.mean():.2f} of the air is open between the trees"
    steps = np.abs(np.diff(luma, axis=1, append=luma[:, :1])).mean(0)
    assert steps[-1] <= np.percentile(steps[:-1], 99), f"the seam shows: {steps[-1]:.1f}"
    assert steps[511] <= np.percentile(steps, 99), f"the chapel's stretch ends in a line: {steps[511]:.1f}"


def test_the_haars_backdrop_is_at_the_canvass_own_grain():
    # Most grades since pass 846 name backdrops "in coarser pixels than the sprites". These three layers hold
    # detail one canvas pixel wide. (Laid in 2 px blocks, as the other zones' are, none does.)
    for name, layer in (("far", tg.far_layer), ("ridge", tg.ridge_layer), ("mid", tg.mid_layer)):
        a = np.array(layer("haar").convert("RGBA"))
        cells = a.reshape(tg.BG_H // 2, 2, tg.BG_W // 2, 2, 4).swapaxes(1, 2).reshape(-1, 4, 4)
        broken = (cells != cells[:, :1]).any((1, 2)).mean()
        assert broken > 0.02, f"{name}: only {broken:.3f} of its 2 px cells hold any finer detail"


def test_one_pale_break_lies_in_the_haars_fog():
    # Bible 12.272, after 12.268's rule: the fog was one murk from side to side. (The break out, or as dim as
    # the wood before it, fails this.)
    luma = _luma(tg.haar_far())
    cx, cy, rx, ry = tg.HAAR_BREAK
    heart = np.median(luma[cy - ry // 4:cy + ry // 4, cx - rx // 4:cx + rx // 4])
    away = np.median(np.roll(luma, tg.BG_W // 2, 1)[cy - ry // 4:cy + ry // 4, cx - rx // 4:cx + rx // 4])
    assert heart > 1.8 * away, f"the break is {heart:.0f} in a fog of {away:.0f}"
    assert (luma > 130).mean() < 0.2, "it is one place, not the whole sky"
    wood = np.array(tg.ridge("haar"))
    assert heart > 1.5 * np.percentile(_luma(tg.ridge("haar"))[wood[..., 3] > 0], 90), "the wood stands dark on it"
    seam = np.abs(luma[:, 0] - luma[:, -1]).mean()
    assert seam < 12, f"the sky's two ends differ by {seam:.0f}"


def test_the_haars_near_trees_leave_the_wood_open():
    a = np.array(tg.haar_mid())
    ink = a[tg.NEAR_TREES_AT[0][1]:tg.MARSH_TOP + tg.REEDS_LOWER + 330, :, 3] > 0
    assert 0.12 < ink.mean() < 0.4, f"the near trees cover {ink.mean():.2f} of the air"
    assert (a[-170:, :, 3] == 255).all(), "and stand in mud to the layer's foot"


def test_no_scrap_of_the_hut_grows_with_the_reeds():
    # Bible 12.272: the hut's boards share the reeds' ink, and its shards came along when the bank was laid on.
    import marsh_wood
    _, _, grown = marsh_wood.bank()
    for x0, y0, x1, y1 in marsh_wood.HUT:
        assert not grown[y0:y1, x0:x1].any() and not grown[y0:y1, 1024 - x1:1024 - x0].any()
    assert grown[380:440].mean() > 0.3, "the reeds are there"


def test_the_shipped_haar_backdrops_are_fresh():
    from PIL import Image
    for painter, name in ((tg.far_layer, "haar_far"), (tg.ridge_layer, "haar_ridge"), (tg.mid_layer, "haar_mid")):
        shipped = Image.open(tg.BG / f"{name}.png").convert("RGBA")
        assert shipped.tobytes() == painter("haar").convert("RGBA").tobytes(), f"assets/bg/{name}.png is stale"


def test_the_shipped_vorrhallow_backdrops_are_fresh():
    from PIL import Image
    for painter, name in ((tg.far_layer, "vorrhallow_far"), (tg.ridge_layer, "vorrhallow_ridge"), (tg.mid_layer, "vorrhallow_mid")):
        shipped = Image.open(tg.BG / f"{name}.png").convert("RGBA")
        assert shipped.tobytes() == painter("vorrhallow").convert("RGBA").tobytes(), f"assets/bg/{name}.png is stale"


def test_the_heartwoods_plank_is_old_grey_timber():
    # Pass 637 (bible 12.113): the pass 635 grade saw "the same orange A-frame trestle"
    # in the Heartwood and the town. The Heartwood's boards are now grey, moss-toned
    # timber, so its plank differs from the town's bark one and is half as saturated.
    # (Restoring PLANK["heartwood"]["wood"] = "bark" fails this.)
    import colorsys
    assert tg.PLANK["heartwood"]["wood"] != tg.PLANK["hearthroot"]["wood"]
    assert tg.PLANK["heartwood"]["strut"] != tg.PLANK["boughs"]["strut"]
    assert _dominant_board_ramp("heartwood") == "moss"

    def mean_sat(zone):
        t = _one_way_tile(zone).load()
        sats = []
        for y in range(2, 8 * tg.D):
            for x in range(tg.T):
                r, g, b, a = t[x, y]
                if a:
                    sats.append(colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)[1])
        return sum(sats) / len(sats)

    assert mean_sat("heartwood") < 0.32 < mean_sat("gym"), (mean_sat("heartwood"), mean_sat("gym"))


def _near_band(zone):
    """The crystal hall's near plane below its crest: the ridge, the near crest's tops
    and the band's rows (from the lowest crest top's clearance to the layer's foot)."""
    import random
    img = tg.ridge(zone)
    rng = random.Random(sum(ord(ch) for ch in zone) + 2600)
    near = [v * tg.RIDGE_NEAR_SCALE for v in tg._ridge_profile(tg.RIDGE_KIND[zone], rng)]
    near_base = tg.RIDGE_BASE + tg.RIDGE_NEAR_DROP
    tops = [near_base - int(round(v)) for v in near]
    return img, tops, range(max(tops) + 20 * tg.D, tg.BG_H)


# --- Backdrop limbs and tendrils in whole world pixels (bible 12.186, pass 761) ---
def _blocks_are_whole(img, what):
    px = img.load()
    for by in range(0, tg.BG_H, tg.D):
        for bx in range(0, tg.BG_W, tg.D):
            first = px[bx, by]
            for dy in range(tg.D):
                for dx in range(tg.D):
                    assert px[bx + dx, by + dy] == first, f"{what}: the world pixel at {bx},{by} is split"


def _split_blocks(img):
    """The share of the painted world pixels (2 by 2 texels) that are not one flat color:
    0 for a picture laid in whole world pixels, twice as coarse as the hero."""
    px = np.asarray(img.convert("RGBA")).astype(int)
    h, w = px.shape[0] // tg.D * tg.D, px.shape[1] // tg.D * tg.D
    cells = px[:h, :w].reshape(h // tg.D, tg.D, w // tg.D, tg.D, 4).transpose(0, 2, 1, 3, 4).reshape(h // tg.D, w // tg.D, -1, 4)
    painted = cells[..., 3].any(axis=2)
    split = (cells != cells[:, :, :1]).any(axis=(2, 3))
    return (split & painted).sum() / max(1, painted.sum())


def test_a_backdrop_limb_is_barked_at_the_heros_grain():
    # Bible 12.229 (pass 807): in whole world pixels (12.186) a limb was twice as coarse
    # as the hero. At his grain it must not fall back to a smooth even line, which the
    # pass 760 grade read as vector art: it has a lit side, broken, and a ragged flank.
    from PIL import Image
    img = Image.new("RGBA", (tg.BG_W, tg.BG_H), tg.CLEAR)
    path = tg.dead_limb(img, 300, 400, 240 * tg.D, 10 * tg.D, 0.0, "bark-2", _r.Random(42), forks=0)
    assert _split_blocks(img) > 0.25, f"the limb is laid in coarse blocks ({_split_blocks(img):.2f})"
    px = img.load()
    body, lit = tg.c("bark-2"), tg.c("bark-3")
    seen = {p for p in img.getdata() if p[3]}
    assert seen == {body, lit}, "a limb is its bark and its lit bark"
    up = low = 0
    girths, broken = [], 0
    for x, y in path[20:300]:
        col = [yy for yy in range(int(y) - 20, int(y) + 21) if px[int(x), yy][3]]
        girths.append(len(col))
        up += sum(1 for yy in col if yy < y and px[int(x), yy] == lit)
        low += sum(1 for yy in col if yy > y and px[int(x), yy] == lit)
        broken += px[int(x), col[0]] != lit
    assert up > 4 * max(1, low), f"the light is above ({up} up, {low} below)"
    assert 20 < broken < 260, f"the lit side is broken into streaks ({broken} of 280)"
    steps = sum(1 for a, b in zip(girths, girths[1:]) if a != b)
    assert steps > 60, f"the flank steps in and out ({steps})"


def test_the_glass_is_cut_at_the_heros_grain():
    # 12.229: the hall's crystals were laid in whole world pixels, chunkier than Vorrund.
    from PIL import Image
    img = Image.new("RGBA", (tg.BG_W, tg.BG_H), tg.CLEAR)
    tg.stillglass_shard(img, 100, 200, 0.7, 30, 12, ("crystal-6", "crystal-4", "crystal-2"))
    assert _split_blocks(img) > 0.2, f"the glass is laid in coarse blocks ({_split_blocks(img):.2f})"


def test_the_deep_forms_are_whole_pieces_at_the_heros_grain():
    # 12.229: DeepShade walked its roots and seams in blocks of four texels.
    import deepgen
    from PIL import Image
    for zone, (kind, body, lit) in deepgen.ZONES.items():
        sheet = deepgen.sheet(zone)
        shipped = Image.open(tg.TILES / f"{zone}_deep.png").convert("RGBA")
        assert shipped.tobytes() == sheet.tobytes(), f"assets/tiles/{zone}_deep.png is stale: run deepgen.py"
        assert _split_blocks(sheet) > 0.5, f"{zone}: the forms are laid in coarse blocks"
        w, h = (n * tg.D for n in deepgen.CELL[kind])
        assert sheet.size == (w * deepgen.FORMS, h)
        pieces = [sheet.crop((k * w, 0, (k + 1) * w, h)) for k in range(deepgen.FORMS)]
        assert len({p.tobytes() for p in pieces}) == deepgen.FORMS, f"{zone}: two pieces are one"
        for k, p in enumerate(pieces):
            a = np.asarray(p)[..., 3]
            assert not a[:, 0].any() and not a[:, -1].any() and not a[-1].any(), f"{zone}: piece {k} is cut by its cell"
            assert a.any() and (a > 0).mean() < 0.12, f"{zone}: piece {k} is a fill, not a stroke"


# --- The boughs' great leaves in whole world pixels (bible 12.188, pass 763) ---
def test_a_great_leaf_is_painted_in_whole_world_pixels():
    from PIL import Image
    img = Image.new("RGBA", (tg.BG_W, tg.BG_H), tg.CLEAR)
    tg.leaf_shape(img, 301, 403, 70 * tg.D, 24 * tg.D, 1.1, "leaf-2", "leaf-1", _r.Random(1))
    seen = {p[:3] for p in img.getdata() if p[3]}
    assert seen == {tg.c("leaf-2")[:3], tg.c("leaf-1")[:3]}, "a leaf is its blade and its vein tone, no more"
    _blocks_are_whole(img, "a great leaf")


def test_a_great_leaf_is_a_closed_blade_with_a_rim_a_midrib_and_side_veins():
    cells = tg.leaf_cells(301, 403, 70 * tg.D, 24 * tg.D, 1.1)
    assert len(cells) > 600, f"the blade is {len(cells)} world pixels"
    # No holes: the stamped leaf left a texel-fine dither across the blade.
    xs = [x for x, _ in cells]
    ys = [y for _, y in cells]
    for y in range(min(ys), max(ys) + 1):
        row = sorted(x for x, yy in cells if yy == y)
        assert row == list(range(row[0], row[-1] + 1)), f"row {y} of the blade has a hole"
    # Every cell on the rim is the vein tone, and the blade inside it is mostly body.
    for (x, y), tone in cells.items():
        if any(n not in cells for n in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1))):
            assert tone == "vein", f"the rim at {x},{y} is open"
    body = sum(1 for t in cells.values() if t == "body")
    assert 0.45 < body / len(cells) < 0.8, f"{body} of {len(cells)} cells are blade"
    # The midrib runs tip to tip through the middle; side veins leave it on both sides.
    assert cells[(150, 201)] == "vein", "the midrib crosses the leaf's middle"
    inner = {k for k, t in cells.items() if t == "vein"
             and all(n in cells for n in ((k[0] - 1, k[1]), (k[0] + 1, k[1]), (k[0], k[1] - 1), (k[0], k[1] + 1)))}
    assert len(inner) > 70 + 40, f"{len(inner)} vein cells inside the rim: a midrib and no side veins"
    # A narrow leaf (the far layer's) carries a midrib only.
    small = tg.leaf_cells(301, 403, 30 * tg.D, 8 * tg.D, 0.4)
    inner_small = [k for k, t in small.items() if t == "vein"
                   and all(n in small for n in ((k[0] - 1, k[1]), (k[0] + 1, k[1]), (k[0], k[1] - 1), (k[0], k[1] + 1)))]
    assert 0 < len(inner_small) <= 30, f"{len(inner_small)} inner vein cells on a narrow leaf"


def test_the_shipped_bough_layers_carry_the_gridded_leaves():
    from PIL import Image
    for name, fn in (("boughs_far", tg.boughs_far), ("boughs_mid", tg.boughs_mid)):
        shipped = Image.open(tg.BG / f"{name}.png").convert("RGBA")
        assert shipped.tobytes() == fn().convert("RGBA").tobytes(), f"{name}.png is stale: rerun tilegen.py"
    _blocks_are_whole(tg.boughs_mid(), "the boughs' mid layer")


# --- Nothing in a backdrop is cut off square (design bible 12.214, pass 792) ---
def _pieces(cells):
    """The connected pieces of a set of cells, largest first."""
    left, out = set(cells), []
    while left:
        stack, piece = [left.pop()], []
        while stack:
            x, y = stack.pop()
            piece.append((x, y))
            for q in ((x + a, y + b) for a in (-1, 0, 1) for b in (-1, 0, 1)):
                if q in left:
                    left.remove(q)
                    stack.append(q)
        out.append(piece)
    return sorted(out, key=len, reverse=True)


def test_a_cloud_is_one_mass_with_a_belly_of_its_own():
    for seed in range(24):
        rng = _r.Random(seed)
        w, h = rng.randrange(50, 130) * tg.D, rng.randrange(24, 54) * tg.D
        cells = tg.cloud_cells(600, 500, w, h, rng)
        pieces = _pieces(cells)
        assert len(pieces[0]) > 0.97 * len(cells), f"cloud {seed} has puffs adrift: {[len(p) for p in pieces[:4]]}"
        assert {0, 1, 2} == set(cells.values()), f"cloud {seed} is flat"
        # Its foot steps: a cloud cut off flat has one row under nearly all of it.
        foot = {}
        for x, y in cells:
            foot[x] = max(foot.get(x, -1), y)
        rows = list(foot.values())
        most = max(rows.count(y) for y in set(rows)) / len(rows)
        assert most < 0.6, f"cloud {seed} is cut off flat along {most:.0%} of its foot"


def test_a_bough_tapers_to_its_twigs():
    cells, tips = tg.bough_cells(600, -20, 330 * tg.D, 20 * tg.D, 1.2, -0.9, _r.Random(3))
    assert len(tips) >= 4, f"{len(tips)} twigs"
    for x, y, _ in tips:
        wx, wy = int(x / tg.D), int(y / tg.D)
        near = sum(1 for a in range(-4, 5) for b in range(-4, 5) if (wx + a, wy + b) in cells)
        assert near <= 30, f"the twig at {wx},{wy} ends {near} cells thick"
    assert {0, 1, 2, 3} == set(cells.values()), "bark has a lit edge, a shaded side and furrows"


def test_every_bough_of_a_near_layer_grows_in_from_an_edge():
    # The Boughs' limbs started in open air, each with a square sawn end. (So did the Haar's, until its
    # near trees were painted whole in pass 849.)
    for name, fn, tones in (("boughs", tg.boughs_mid, tg.BOUGH_BARK),):
        # Without the fog, which lies over a limb in bands and would part it in two.
        fog, tg.fog_band = tg.fog_band, lambda *a: None
        try:
            img = fn()
        finally:
            tg.fog_band = fog
        wood = {tg.c(t)[:3] for t in tones}
        px = img.load()
        w, h = tg.BG_W // tg.D, tg.BG_H // tg.D
        cells = {(x, y) for y in range(h) for x in range(w) if px[x * tg.D, y * tg.D][3] and px[x * tg.D, y * tg.D][:3] in wood}
        big = [p for p in _pieces(cells) if len(p) > 700]
        assert big, f"no boughs found in {name}"
        for piece in big:
            ys, xs = [y for _, y in piece], [x for x, _ in piece]
            # A bough that crosses the layer's side comes back in on the other.
            assert min(ys) == 0 or max(ys) == h - 1 or min(xs) == 0 or max(xs) == w - 1, (
                f"a limb of {name} starts in open air at {min(xs)}-{max(xs)},{min(ys)}-{max(ys)}")


def test_a_far_fibre_runs_out_to_a_point():
    # Bible 12.214: the far fibres' ends were cut off square. A limb painted since 12.233
    # tapers to its tip. (A tip of 6 px in the test's girths fails this.)
    limb = tg.rootwork.Limb([(100, 0), (110, 150), (90, 300)], (20, 14, 0.6), 4)
    widths = limb.on.sum(1)[np.nonzero(limb.on.any(1))[0]]
    assert widths[-1] <= 4, f"its tip is {widths[-1]} px wide"
    assert widths[-40] > widths[-12] > widths[-3], "and it narrows all the way to it"
    for line, wide in tg.HOLLOW_FAR_LIMBS + tg.HOLLOW_NEAR_LIMBS:
        assert wide[-1] < 1, "every great root of the far wall runs out to a point"


# --- Posterized backdrops (design bible 12.203, pass 780) ----------------------


def _mixed(a, b, t):
    pa, pb = tg.c(a), tg.c(b)
    return tuple(round(pa[i] + (pb[i] - pa[i]) * t) for i in range(3)) + (236,)


def _names(img, box):
    names = {v[:3]: k for k, v in tg.PAL.items()}
    return [names[img.getpixel((x, y))[:3]] for y in range(box[1], box[3]) for x in range(box[0], box[2])]


def test_a_posterized_flat_field_is_solid_and_keeps_its_ramp():
    # Halfway between two steps, where a dither would lay a screen door over the hill.
    img = tg.Image.new("RGBA", (128, 128), _mixed("stone-0", "stone-1", 0.5))
    out = tg.posterize(img, ("stone",), ("gold",))
    assert len(set(_names(out, (0, 0, 128, 128)))) == 1, "a flat field is one solid step"
    assert _names(out, (0, 0, 1, 1))[0].startswith("stone-"), "on the layer's own ramp"
    assert {p[3] for p in out.get_flattened_data()} == {236}, "with its alpha as it was"


def test_a_posterized_slope_checkers_on_the_seam_only():
    img = tg.Image.new("RGBA", (128, 128))
    for y in range(128):
        for x in range(128):
            img.putpixel((x, y), _mixed("stone-1", "stone-2", y / 127))
    out = tg.posterize(img, ("stone",))
    top, bottom = _names(out, (0, 0, 128, 24)), _names(out, (0, 104, 128, 128))
    assert set(top) == {"stone-1"} and set(bottom) == {"stone-2"}, "the ends of a slope are solid"
    d = tg.D
    seam = [[_names(out, (x, y, x + 1, y + 1))[0] for x in range(0, 32, d)] for y in range(60 // d * d, 60 // d * d + 4 * d, d)]
    assert all(row[i] != row[i + 1] for row in seam for i in range(len(row) - 1)), "the seam is a checker of world pixels"


def test_a_thin_blended_line_is_not_dashed():
    img = tg.Image.new("RGBA", (128, 128), tg.c("stone-1"))
    for x in range(128):
        for y in range(60, 62):
            img.putpixel((x, y), _mixed("stone-1", "stone-2", 0.5)[:3] + (255,))
    line = set(_names(tg.posterize(img, ("stone",)), (0, 60, 128, 62)))
    assert len(line) == 1, f"a thin line takes one solid step, got {line}"


def test_posterizing_keeps_a_fog_out_of_the_lights_near_blacks():
    # A light's ramp is only taken from its second step up; palette colours stay put.
    img = tg.Image.new("RGBA", (64, 64), (24, 30, 26, 255))
    assert set(_names(tg.posterize(img, ("slate",), ("leaf",)), (0, 0, 64, 64))) <= {"slate-0", "slate-1"}
    kept = tg.Image.new("RGBA", (64, 64), tg.c("ember-4"))
    assert set(_names(tg.posterize(kept, ("slate",)), (0, 0, 64, 64))) == {"ember-4"}, "a palette colour stays"


def test_only_the_haars_sky_is_slate():
    # (A night over leaf is where its dark steps would creep in.)
    for top, bottom in [("night-0", "stone-1"), ("night-0", "sky-2"), ("night-0", "leaf-1"), ("night-1", "leaf-2")]:
        assert not [n for n in tg.gradient_ramp(top, bottom) if n.startswith("slate-")], f"{top}->{bottom} took slate"


def _longest_level_run(tops):
    """The longest run of neighbouring columns whose tops share one row."""
    best = run = 1
    for a, b in zip(tops, tops[1:]):
        run = run + 1 if a == b else 1
        best = max(best, run)
    return best


# --- The Spires' backdrop is painted (bible 12.228, pass 806) ----------------------
def _longest_hairline(a):
    """The longest run of columns that a thin line crosses: a stroke at most 3 px
    thick between two like tones, moving a row or two at most from column to column."""
    lum = a[..., :3].astype(int).sum(-1)
    thin = np.zeros(lum.shape, bool)
    for t in (1, 2, 3):
        up, down = np.roll(lum, 1, 0), np.roll(lum, -t, 0)
        same = np.ones(lum.shape, bool)
        for k in range(1, t):
            same &= np.roll(lum, -k, 0) == lum
        start = same & (up == down) & (lum < up)
        for k in range(t):
            thin |= np.roll(start, k, 0)
    run = np.zeros(lum.shape[0], int)
    best = 0
    for x in range(lum.shape[1]):
        reach = np.max([np.roll(run, k) for k in (-2, -1, 0, 1, 2)], 0)
        run = np.where(thin[:, x], reach + 1, 0)
        best = max(best, run.max())
    return best


def test_the_spires_rock_has_no_ruled_lines():
    # The pass 805 grade: "flat hard-edged shapes", the "striped hills". Terrace lines
    # ran along the whole hill. (Drawing one back over the rock fails this.)
    a = np.array(tg.ridge_layer("spires"))[tg.RIDGE_BASE + 24 * tg.D:]
    assert _longest_hairline(a) <= 60, f"a line runs {_longest_hairline(a)} px along the rock"
    for x in range(0, 200):
        a[60 + x // 20:62 + x // 20, x, :3] = 0
    a[58:72, 0:200, :3] = np.where(a[58:72, 0:200, :3].any(-1, keepdims=True), 90, 0)
    assert _longest_hairline(a) >= 180, "the measure sees a ruled line"


def test_the_spires_rock_is_laid_in_clusters():
    # No dither, no lone dots, and three tones at least in each plane.
    a = np.array(tg.ridge_layer("spires")).astype(int)
    key = a[..., 0] * 65536 + a[..., 1] * 256 + a[..., 2]
    for name, rows, alpha in (("the far planes", slice(tg.RIDGE_BASE + 8 * tg.D, tg.RIDGE_BASE + 50 * tg.D), tg.RIDGE_A),
                              ("the near plane", slice(tg.RIDGE_BASE + 90 * tg.D, tg.BG_H - 40), 255)):
        k, on = key[rows], a[rows][..., 3] == alpha
        alike = sum((np.roll(k, (dy, dx), (0, 1)) == k).astype(int) for dy in (-1, 0, 1) for dx in (-1, 0, 1)) - 1
        lone = ((alike <= 1) & on)[1:-1].sum() / on[1:-1].sum()
        assert lone < 0.01, f"{name}: {lone:.3f} of it is lone dots"
        _, n = np.unique(k[on], return_counts=True)
        assert (n > 0.05 * on.sum()).sum() >= 3, f"{name}: {(n / on.sum()).round(2)} is not three tones"


def test_the_far_islands_are_painted_at_the_layers_own_grain():
    # The pass 805 grade: "the Spires' floating rocks are chunkier than the hero". They
    # were laid in blocks of D px. (Laying them with `block` fails this.)
    a = np.array(tg.spires_mid()).astype(int)
    cells = a.reshape(tg.BG_H // 2, 2, tg.BG_W // 2, 2, 4).transpose(0, 2, 1, 3, 4).reshape(-1, 4, 4)
    cells = cells[cells[..., 3].any(-1)]
    broken = (cells != cells[:, :1]).any((1, 2)).mean()
    assert broken > 0.12, f"only {broken:.2f} of the islands' 2 px cells hold any finer detail"


def test_the_shipped_spires_backdrop_is_fresh():
    from PIL import Image
    for name, layer in (("ridge", tg.ridge_layer), ("mid", tg.mid_layer), ("far", tg.far_layer)):
        shipped = Image.open(tg.BG / f"spires_{name}.png").convert("RGBA")
        assert shipped.tobytes() == layer("spires").convert("RGBA").tobytes(), f"assets/bg/spires_{name}.png is stale"


def test_the_sunken_far_stone_grows_from_the_roof_or_the_floor():
    # Bible 12.209 (pass 787): the Source Hall's "wavy brick strips end in midair".
    # Every dripstone is rooted on an edge of the picture, and all the stone in it is
    # one mass with an edge. (A strip painted across the sky fails this.)
    d, wide, tall = tg.D, tg.BG_W // tg.D, tg.BG_H // tg.D
    img = tg.sunken_far()
    assert len(tg.SUNKEN_DRIPSTONES) >= 20
    for cx, root, way, length, _half in tg.SUNKEN_DRIPSTONES:
        assert (root, way) in ((0, 1), (tall - 1, -1)), f"the stone at {cx} is rooted at row {root}"
    # The lit face's grey is no tone of the sky, so it marks the stone. Walk it in from
    # the edges; a few pixels stand alone (specks).
    px, grey = img.load(), {tg.c("stone-1"), tg.c("stone-2")}
    stone = {(x, y) for y in range(tall) for x in range(wide) if px[x * d, y * d] in grey}
    rooted = {(int(cx + dx) % wide, y) for cx, root, way, length, half in tg.SUNKEN_DRIPSTONES
              for y in range(max(0, root if way == 1 else root - length), min(tall, root + length if way == 1 else root + 1))
              for dx in range(-int(half * 1.3) - 12, int(half * 1.3) + 13)}
    loose = len(stone - rooted)
    assert len(stone) > 4000, f"the cavern holds only {len(stone)} px of lit stone"
    assert loose < 0.02 * len(stone), f"{loose} px of stone hang on nothing"


def test_the_shipped_sunken_far_layer_is_fresh():
    from PIL import Image
    shipped = Image.open(tg.BG / "sunken_far.png").convert("RGBA")
    assert shipped.tobytes() == tg.far_layer("sunken").convert("RGBA").tobytes(), "assets/bg/sunken_far.png is stale"


def test_a_hanging_lantern_lights_the_air_with_no_ring():
    # Bible 12.211 (pass 789): two dotted circles round each lantern read as rings.
    # Out from the lantern the light only ever falls, a little at a time, to nothing.
    from PIL import Image
    img = Image.new("RGBA", (tg.BG_W, tg.BG_H), tg.CLEAR)
    tg.lamplight(img, 200, 200, 34)
    for dx, dy in ((1, 0), (0, 1), (-1, 0), (0, -1)):
        row = [img.getpixel((200 + dx * i, 200 + dy * i))[3] for i in range(36)]
        assert row[0] > 80 and row[-1] == 0, f"it is lit at the lantern and dark past its reach ({row[0]}, {row[-1]})"
        assert all(0 <= a - b <= 6 for a, b in zip(row, row[1:])), f"a step in the light: {row}"


def test_the_shipped_lantern_layers_are_fresh():
    from PIL import Image
    for zone in ("hearthroot",):
        shipped = Image.open(tg.BG / f"{zone}_mid.png").convert("RGBA")
        assert shipped.tobytes() == tg.mid_layer(zone).convert("RGBA").tobytes(), f"assets/bg/{zone}_mid.png is stale"


def test_the_shipped_bark_wall_is_fresh():
    # The High Boughs' wood as one drawing (bible 12.243, pass 824).
    from PIL import Image
    import barkgen
    for name, made in zip(("wall", "plates"), barkgen.sheet()):
        shipped = Image.open(tg.TILES / f"boughs_{name}.png").convert(made.mode)
        assert shipped.tobytes() == made.tobytes(), f"assets/tiles/boughs_{name}.png is stale: run barkgen.py"


def test_the_shipped_great_bud_is_fresh():
    # The Threshold's landmark, packed from its PixelLab picture (bible 12.244, pass 825).
    from PIL import Image
    import great_bud
    shipped = Image.open(great_bud.OUT).convert("RGBA")
    assert shipped.tobytes() == great_bud.sheet().tobytes(), "assets/scenery/great_bud.png is stale: run great_bud.py"


def test_the_shipped_root_cradle_is_fresh():
    # The Root Shrine's landmark, packed from its PixelLab picture (bible 12.245, pass 826).
    from PIL import Image
    import root_cradle
    shipped = Image.open(root_cradle.OUT).convert("RGBA")
    assert shipped.tobytes() == root_cradle.sheet().tobytes(), "assets/scenery/root_cradle.png is stale: run root_cradle.py"


def test_the_shipped_scribes_punt_is_fresh():
    # The Marsh Road's landmark, packed from its PixelLab picture (bible 12.246, pass 827).
    from PIL import Image
    import scribes_punt
    shipped = Image.open(scribes_punt.OUT).convert("RGBA")
    assert shipped.tobytes() == scribes_punt.sheet().tobytes(), "assets/scenery/scribes_punt.png is stale: run scribes_punt.py"


def test_the_shipped_lesser_heart_is_fresh():
    # The Heart Stair's landmark, packed from its two PixelLab pictures (bible 12.247, pass 828).
    from PIL import Image
    import lesser_heart
    shipped = Image.open(lesser_heart.OUT).convert("RGBA")
    assert shipped.tobytes() == lesser_heart.sheet().tobytes(), "assets/scenery/lesser_heart.png is stale: run lesser_heart.py"


def test_the_shipped_great_scale_is_fresh():
    # The Drowned Market's landmark, packed from its PixelLab picture (bible 12.248, pass 829).
    from PIL import Image
    import great_scale
    shipped = Image.open(great_scale.OUT).convert("RGBA")
    assert shipped.tobytes() == great_scale.sheet().tobytes(), "assets/scenery/great_scale.png is stale: run great_scale.py"


def test_the_shipped_belfry_and_towers_are_fresh():
    """The Sky Steps' three ruins (bible 12.251) are what their scripts make, with no green key left on them."""
    from PIL import Image
    import broken_towers
    import great_belfry
    pics = {great_belfry.OUT: great_belfry.sheet()}
    pics.update({broken_towers.OUT / f"broken_tower_{n}.png": broken_towers.picture(n) for n in broken_towers.NAMES})
    for path, made in pics.items():
        shipped = Image.open(path).convert("RGBA")
        assert shipped.tobytes() == made.tobytes(), f"{path.name} is stale: run its script"
        green = sum(n for n, (r, g, b, a) in shipped.getcolors(1 << 20) if a and g - max(r, b) > 30)
        assert green == 0, f"{path.name} has {green} px of its key on it"


def test_the_shipped_mill_is_fresh_and_its_beams_lie_on_rows():
    """The Windward Climb's great mill (bible 12.262) is what its script makes, with no key left on it,
    and each of its beams starts on the canvas row of a floor of the room."""
    from PIL import Image
    import great_mill
    shipped = np.array(Image.open(great_mill.OUT).convert("RGBA"))
    assert shipped.tobytes() == great_mill.sheet().tobytes(), "great_mill.png is stale: run great_mill.py"
    r, g, b, a = (shipped[..., i].astype(int) for i in range(4))
    assert not ((a > 0) & (np.minimum(r, b) - g > 40)).any(), "its key is on it"
    ground = len(shipped) - 26          # GreatMill.SUNK, at two canvas pixels to a world pixel
    for x, tiles in ((60, 5), (395, 9)):
        beam = ground - tiles * 32
        assert a[beam + 1, x] and not a[beam - 2, x], f"no beam starts {tiles} tiles over the ground"


def test_the_shipped_crucible_and_furnace_are_fresh():
    """The Smelter's crucible and furnace (bible 12.264) are what their script makes, with no key left on
    them, and with their fire out nothing on them is as bright as the fire."""
    from PIL import Image
    import smelter_hall
    for name in smelter_hall.NAMES:
        shipped = np.array(Image.open(smelter_hall.shipped(name)).convert("RGBA"))
        assert shipped.tobytes() == smelter_hall.sheet(name).tobytes(), f"{name}.png is stale: run smelter_hall.py"
        r, g, b, a = (shipped[..., i].astype(int) for i in range(4))
        assert not ((a > 0) & (np.minimum(r, b) - g > 40)).any(), f"{name}: its key is on it"
        wide = shipped.shape[1] // 2
        fire = shipped[:, wide:, 3] > 0
        assert fire.sum() > 4000, f"{name} holds only {fire.sum()} px of fire"
        assert shipped[:, :wide, :3][fire].max() < 130, f"{name} glows with its fire out"


def test_the_shipped_three_mouths_are_fresh_and_keyed():
    """The Fountain Plaza's back wall (bible 12.263) is what its script makes, with no key left on it, and its
    dry streaks are duller than the stone round the arches, so they do not read as water."""
    from PIL import Image
    import three_mouths
    shipped = np.array(Image.open(three_mouths.OUT).convert("RGBA"))
    assert shipped.tobytes() == three_mouths.sheet().tobytes(), "three_mouths.png is stale: run three_mouths.py"
    r, g, b, a = (shipped[..., i].astype(int) for i in range(4))
    assert not ((a > 0) & (np.minimum(r, b) - g > 40)).any(), "its key is on it"
    left = three_mouths.BOX[0]
    for cx in three_mouths.MOUTHS:
        streak = shipped[386:440, cx - left - 12:cx - left + 13, :3].astype(int)
        warm = ((streak.max(-1) >= 170) | (streak[..., 0] - streak[..., 2] >= 45)).sum()
        assert warm < 10, f"the streak under mouth {cx} glows ({warm} px)"


def _roottown():
    from PIL import Image
    import town_backdrop as town
    return town, {k: np.array(Image.open(town.BG / f"roottown_{k}.png").convert("RGBA")) for k in ("far", "ridge", "mid")}


def test_the_shipped_hearthroot_streets_backdrop_is_fresh():
    """What stands behind Hearthroot's streets (bible 12.275) is what its script makes."""
    town, shipped = _roottown()
    for name, im in town.street("hearthroot").items():
        assert shipped[name].tobytes() == im.convert("RGBA").tobytes(), f"roottown_{name}.png is stale: run town_backdrop.py"


def test_the_yldens_roots_stand_over_hearthroots_roofs():
    """The upper half of the view, flat dusk until pass 850, holds the roots, and one wide gap of open sky (bible 12.275)."""
    town, shipped = _roottown()
    ridge = shipped["ridge"][..., 3] > 0
    air = ridge[164:480]       # from under the vault's crown to the roofs, in canvas rows
    assert air.mean() > 0.35, f"the roots fill {air.mean():.2f} of the air"
    open_sky = ~air.any(0)
    twice, run, widest = np.concatenate([open_sky, open_sky]), 0, 0
    for o in twice:
        run = run + 1 if o else 0
        widest = max(widest, run)
    assert 300 <= widest <= 600, f"one gap of open sky, {widest} px wide"
    # Nothing of it ends in the air: every column of root at the vault runs down from behind the stone.
    assert ridge[110:164].any(1).all(), "the roots go up behind the vault"


def test_hearthroots_windows_are_its_light():
    """Its lit panes are the one color the haze leaves alone, and no sunlit roof tile is painted in it (bible 12.275)."""
    town, shipped = _roottown()
    pane = {k: (shipped[k][..., :3] == town.PANE).all(-1) & (shipped[k][..., 3] > 0) for k in ("ridge", "mid")}
    assert pane["ridge"].sum() > 1500 and pane["mid"].sum() > 200, "windows are lit in both rows"
    assert max(p.mean() for p in pane.values()) < 0.004, "and they are windows, not walls or roofs"
    text = (town.ROOT / "shaders" / "atmosphere.gdshader").read_text(encoding="utf8")
    assert "vec3({:.1f}, {:.1f}, {:.1f})".format(*town.PANE) in text, "the shader keeps that color lit"


def test_the_shipped_hearth_doors_are_fresh_and_keyed():
    """The Reeve's Hall's and the temple's doors (bible 12.275) are what their script makes, on their sills, with no key left."""
    from PIL import Image
    import hearth_doors
    shipped = np.array(Image.open(hearth_doors.OUT).convert("RGBA"))
    assert shipped.tobytes() == hearth_doors.sheet().tobytes(), "hearth_doors.png is stale: run hearth_doors.py"
    r, g, b, a = (shipped[..., i].astype(int) for i in range(4))
    assert not ((a > 0) & (np.minimum(r, b) - g > 40)).any(), "their key is on them"
    wide = hearth_doors.CELL[0]
    for i in range(2):
        assert (a[-1, wide * i:wide * (i + 1)] > 0).sum() > wide * 0.5, f"door {i} stands on its sill"


def test_the_shipped_still_flood_and_throne_are_fresh():
    """Thane Vorrund's window and throne (bible 12.252) are what their script makes, with no key left on them."""
    from PIL import Image
    import still_flood
    for name, make in still_flood.PICTURES.items():
        shipped = Image.open(still_flood.OUT[name]).convert("RGBA")
        assert shipped.tobytes() == make().tobytes(), f"{still_flood.OUT[name].name} is stale: run still_flood.py"
        for n, (r, g, b, a) in shipped.getcolors(1 << 20):
            assert not a or (g - max(r, b) <= 40 and min(r, b) - g <= 120), f"{name}: {n} px of its key ({r}, {g}, {b})"
    # Dry, the window has none of the torrent in it: its middle is one dark.
    window = Image.open(still_flood.OUT["window"]).convert("RGBA")
    assert len(window.crop((160, 250, 290, 500)).getcolors(1 << 20)) <= 2, "the dry window still shows the water"


def test_the_shipped_landing_of_the_thane_is_fresh():
    """Thane Vorrund in gold where his leap lands (bible 12.290) is what its script draws."""
    from PIL import Image
    import leap_ghost
    shipped = Image.open(leap_ghost.OUT).convert("RGBA")
    assert shipped.tobytes() == leap_ghost.sheet().tobytes(), f"{leap_ghost.OUT} is stale: run leap_ghost.py"


def test_the_landing_thane_is_one_clean_shape():
    """Where he lands he is a few long strokes with flat shade inside (bible 12.297), as large as he is."""
    import leap_ghost
    for name, frame in leap_ghost.SHEETS.items():
        rim, solid, pale = leap_ghost.drawn(name)
        him = leap_ghost.pose(name, frame)[..., 3] > 127
        both = (solid & him).sum() / (solid | him).sum()
        assert both >= 0.75, f"{name}: he lies over {both:.2f} of the leap he is drawn from"
        # How often his edge turns a corner: cut from his sheet it was 878 and 918 times.
        k = solid.astype(int)
        turns = (np.abs(k[1:, 1:] - k[1:, :-1] - k[:-1, 1:] + k[:-1, :-1]) % 2).sum()
        assert turns <= 700, f"{name}: his edge turns {turns} times"
        cell = leap_ghost.ghost((rim, solid, pale), 3)
        inside = {tuple(c) for c in cell[solid & ~rim]}
        assert len(inside) == 2, f"{name}: {len(inside)} tones inside him"
        out = np.zeros(solid.shape, bool)
        out[0] = True
        while (more := (leap_ghost.near(out) & ~solid) | out).sum() > out.sum():
            out = more
        assert (out | solid).all(), f"{name}: there is a hole in him"


def test_the_stopped_floods_splash_is_dark():
    """The foot of Thane Vorrund's window is darker than its fall (bible 12.297), and its strands are kept."""
    from PIL import Image
    import still_flood
    a = np.array(Image.open(still_flood.OUT["window"]).convert("RGBA")).astype(float)
    a = a[:, a.shape[1] // 2:]
    light, wet, h = a[..., :3] @ np.array((0.3, 0.59, 0.11)), a[..., 3] > 0, len(a)
    fall, foot = (light[int(h * y):int(h * z)][wet[int(h * y):int(h * z)]] for y, z in ((0.4, 0.6), (0.85, 0.97)))
    assert foot.mean() <= fall.mean() * 0.75, f"its splash is {foot.mean():.0f} and its fall {fall.mean():.0f}"
    assert foot.std() >= 8, f"its splash is one flat slab ({foot.std():.1f})"


def test_both_thanes_stand_on_one_set_of_steps():
    """Thane Vorrund's packed strips are thane_steps.py's (bible 12.293), every pixel he was painted with is still
    there, and magenta burns in his eye and at the ends of his glass alone."""
    from PIL import Image
    import thane_clips
    import thane_steps
    strips = Path("art/pixellab/sheets")
    for sheet, clip, n in (("thane_vorrund", "walk", 3), ("thane_vorrund_cracked", "c_walk", 3)):
        raw = Image.open(thane_clips.CLIPS / clip / f"{n:02d}.png").convert("RGBA")
        made = np.array(thane_steps.stepped(raw, (clip, n)))
        was = np.array(raw)
        assert (was[..., 3] == made[..., 3]).all(), f"{clip}: a pixel was added or lost"
        solid, shards, cracks, _, head, _, _ = thane_steps.masses(was)
        h, s, v = thane_steps.to_hsv(made[..., :3] / 255.0)
        loud = solid & (h > 283) & (h < 342) & (s > 0.6) & (v > 0.5)
        far = thane_steps.reach(solid, shards)
        assert loud[shards].sum() > 100, f"{clip}: no end of his glass burns"
        assert not (loud & shards & (far <= thane_steps.TIP[0])).any(), f"{clip}: his glass burns at its root"
        face = loud & ~shards & thane_steps.grow(head, 2)
        assert 3 <= face.sum() <= 40, f"{clip}: {face.sum()} px of magenta in his face, where his eye is"
        strip = np.array(Image.open(strips / sheet / f"{clip}.png").convert("RGBA"))[:, n * 256:n * 256 + 256]
        assert (made[made[..., 3] > 0] == strip[made[..., 3] > 0]).all(), f"{sheet} is stale: run pixellab_sheets.py"


def test_the_crystal_dwarf_wears_rust_and_bronze():
    """Design bible 12.298: his packed strips are dwarf_rust.py's. His cloth and steel are warm, and his glass,
    his outline and every pixel's alpha are as PixelLab painted them."""
    from PIL import Image
    import dwarf_rust
    import pixellab_sheets
    for name, folder in pixellab_sheets.ENEMY_SHEETS["crystal_dwarf"].items():
        paths = pixellab_sheets.frames_of(folder)
        was = np.array(pixellab_sheets.pack(paths))
        made = np.array(pixellab_sheets.pack(paths, True, dwarf_rust.stepped))
        strip = np.array(Image.open(Path("art/pixellab/sheets/crystal_dwarf") / name).convert("RGBA"))
        solid = was[..., 3] > 128
        assert (made[solid] == strip[solid]).all(), f"{name} is stale: run pixellab_sheets.py --only=crystal_dwarf"
        assert (was[..., 3] == made[..., 3]).all(), f"{name}: a pixel was added or lost"
        h, s, v = dwarf_rust.hsv(was[..., :3] / 255.0)
        glass = solid & (np.abs(h - 318) < 20) & (s > 0.5) & (v > 0.3)
        line = solid & (v < dwarf_rust.LINE[0] - 0.005)
        assert glass.sum() > 500 and (np.abs(was[glass].astype(int) - made[glass]) <= 1).all(), f"{name}: his glass changed"
        assert (np.abs(was[line].astype(int) - made[line]) <= 1).all(), f"{name}: his outline changed"
        teal = solid & (np.abs(h - 192) < 15) & (s > 0.45) & (v > 0.25)
        assert teal.sum() > 500, f"{name}: no cloth found"
        r, b = made[teal][:, 0].astype(int), made[teal][:, 2].astype(int)
        assert (r > b * 1.8).mean() > 0.97, f"{name}: {(r > b * 1.8).mean():.2f} of his cloth is rust"


def test_the_thanes_robe_is_three_flat_planes():
    """Design bible 12.294: his robe is the plane values and no others, and they lie in patches, not specks."""
    from PIL import Image
    import thane_clips
    import thane_steps
    for clip, n in (("walk", 3), ("idle", 0), ("c_walk", 3)):
        raw = Image.open(thane_clips.CLIPS / clip / f"{n:02d}.png").convert("RGBA")
        cloth = thane_steps.masses(np.array(raw))[5]
        value = (np.array(thane_steps.stepped(raw, (clip, n)))[..., :3].max(-1) / 255.0).round(2)
        seen = value[cloth & ~thane_steps.masses(np.array(raw))[6]]
        on = np.isin(seen, np.round(thane_steps.PLANES, 2)).mean()
        assert on > 0.97, f"{clip}: {1 - on:.0%} of his robe is on no plane"
        side = cloth[:, 1:] & cloth[:, :-1]
        jumps = (value[:, 1:] != value[:, :-1])[side].mean()
        assert jumps < 0.08, f"{clip}: his robe is specks ({jumps:.0%} of its pixels differ from the next)"


def test_the_shipped_platform_supports_are_fresh():
    """What the platforms stand on (bible 12.253) is what its script makes, with no key left on it, and dark under the deck."""
    import json
    from PIL import Image
    import support_paint
    where = json.loads((support_paint.OUT / "supports.json").read_text(encoding="utf8"))
    for zone in support_paint.ZONES:
        made, at = support_paint.sheet(zone)
        shipped = Image.open(support_paint.OUT / f"supports_{zone}.png").convert("RGBA")
        assert shipped.tobytes() == made.tobytes() and where[zone] == at, f"{zone} is stale: run support_paint.py"
        for n, (r, g, b, a) in shipped.getcolors(1 << 20):
            assert not a or (g - max(r, b) <= 90 and min(r, b) - g <= 90), f"{zone}: {n} px of its key ({r}, {g}, {b})"
        for name, cuts in at.items():
            x, y, w, h = cuts["3"]
            art = np.array(shipped.crop((x, y, x + w, y + h))).astype(float)
            top, body = (art[a:z][art[a:z][..., 3] > 250][:, :3].mean() for a, z in ((0, 8), (40, 100)))
            assert top < body * 0.75, f"{zone} {name}: no shade of the deck on its top ({top:.0f}, {body:.0f})"


def test_the_shipped_ladders_are_fresh_and_evenly_runged():
    """Design bible 12.257: the packed ladders are the script's, and a rung is every 24 rows."""
    from PIL import Image
    import ladders
    shipped = np.array(Image.open(ladders.OUT).convert("RGBA"))
    made = np.concatenate([ladders.column(n) for n in ladders.STYLES], 1)
    assert shipped.tobytes() == made.tobytes(), "assets/scenery/ladders.png is stale: run ladders.py"
    for i, name in enumerate(ladders.STYLES):
        col = shipped[:, i * ladders.WIDTH:(i + 1) * ladders.WIDTH, 3] > 0
        mid = col[:, ladders.WIDTH // 2 - 3:ladders.WIDTH // 2 + 3].all(1)
        assert not mid[:ladders.TOP].any(), f"{name}: the posts have a rung"
        run = mid[ladders.TOP:ladders.TOP + ladders.PITCH * ladders.RUNGS]
        tops = [y for y in range(1, len(run)) if run[y] and not run[y - 1]]
        assert len(tops) == ladders.RUNGS, f"{name}: rungs at {tops}"
        assert all(abs(b - a - ladders.PITCH) <= 1 for a, b in zip(tops, tops[1:])), f"{name}: uneven rungs {tops}"


def test_the_shipped_hung_shard_is_fresh():
    # The Drift Well's landmark, packed from its PixelLab picture (bible 12.249, pass 830).
    from PIL import Image
    import hung_shard
    shipped = Image.open(hung_shard.OUT).convert("RGBA")
    assert shipped.tobytes() == hung_shard.sheet().tobytes(), "assets/scenery/hung_shard.png is stale: run hung_shard.py"


def test_no_line_on_the_evercrowns_far_wall_is_ruled():
    # Bible 12.249 (pass 830): the far wall was ribs crossed by one ruled diagonal every 22
    # world pixels, behind every room of the zone. It is petals now, whose veins curve.
    img = tg.evercrown_far()
    px = img.load()
    wide, high = tg.BG_W // tg.D, tg.BG_H // tg.D
    at = [[px[x * tg.D, y * tg.D] for x in range(wide)] for y in range(int(high * 0.8))]
    longest = 0
    for way in (-1, 1):
        for x0 in range(wide):
            run = 0
            for y in range(1, len(at)):
                x = (x0 + way * y) % wide
                here = at[y][x]
                # A line: unlike the wall on both its sides, which are alike.
                line = at[y][(x - 2) % wide] == at[y][(x + 2) % wide] != here
                run = run + 1 if line else 0
                longest = max(longest, run)
    assert longest < 24, f"a ruled diagonal runs {longest} world pixels"
    # Three values at least hold large parts of it, so its rows stand apart.
    tones = {}
    for row in at:
        for col in row:
            tones[col] = tones.get(col, 0) + 1
    large = [n for n in tones.values() if n > 0.08 * wide * len(at)]
    assert len(large) >= 4, f"the wall holds {len(large)} large tones"


def test_the_shipped_petal_wall_is_fresh():
    # The Evercrown's flesh as one drawing (bible 12.250, pass 831).
    from PIL import Image
    import fleshgen
    for name, made in zip(("wall", "plates"), fleshgen.sheet()):
        shipped = Image.open(tg.TILES / f"evercrown_{name}.png").convert(made.mode)
        assert shipped.tobytes() == made.tobytes(), f"assets/tiles/evercrown_{name}.png is stale: run fleshgen.py"


def test_the_shipped_root_wall_is_fresh():
    # The Heartwood's grown-together roots as one drawing (bible 12.259, pass 836).
    from PIL import Image
    import heartgen
    for name, made in zip(("wall", "plates"), heartgen.sheet()):
        shipped = Image.open(tg.TILES / f"heartwood_{name}.png").convert(made.mode)
        assert shipped.tobytes() == made.tobytes(), f"assets/tiles/heartwood_{name}.png is stale: run heartgen.py"


def test_few_pores_open_along_the_evercrowns_edges():
    # A white dot in every other cell ran the length of each floor (bible 12.250).
    T = tg.T
    pore = tg.c("sky-6")
    seeds = [s for s in range(tg.EDGE_SEED, tg.INTERIOR_SEED)][:60]
    dots = 0
    for seed in seeds:
        img = tg.Image.new("RGBA", (T, T), tg.CLEAR)
        tg.paint_meteor(img, 0, 0, seed, "night")
        dots += sum(img.getpixel((x, y)) == pore for x in range(T) for y in range(T))
    a_pore = 12     # pixels, about
    assert dots / a_pore < len(seeds) * 1.0, f"{dots} pore pixels in {len(seeds)} edge tiles"


def test_the_shops_pictures_are_fresh():
    """The keepers, the wares, the counters, the menus' frame and the hard amber (bible 12.265) are what their
    scripts make, with no key left on them, and each icon that is a painting made small is that painting's."""
    import json
    from PIL import Image
    import ambergen
    import icongen
    import shop_pictures as shop
    def shipped(path):
        return Image.open(path).convert("RGBA")
    people, wares = shop.ids("keepers"), shop.ids("wares")
    made = {"portraits": shop.pack([shop.bust(p) for p in people], shop.FACE), "wares": shop.pack([shop.ware(w) for w in wares], shop.WARE),
            "menu_frame": shop.frame(), **{f"counter_{k}": shop.counter(k) for k in shop.SCENES}}
    for name, im in made.items():
        art = np.array(shipped(shop.UI / f"{name}.png"))
        assert art.tobytes() == np.array(im).tobytes(), f"{name}.png is stale: run shop_pictures.py"
    frame = np.array(made["menu_frame"]).astype(int)
    assert not ((frame[..., 3] > 0) & (np.minimum(frame[..., 0], frame[..., 2]) - frame[..., 1] > 40)).any(), "the frame's key is on it"
    assert json.loads((shop.UI / "portraits.json").read_text())["people"] == {p: i for i, p in enumerate(people)}
    assert np.array(shipped(ambergen.OUT)).tobytes() == np.array(ambergen.paint().convert("RGBA")).tobytes(), "hard_amber.png is stale: run ambergen.py"
    index = json.loads((shop.UI / "item_icons.json").read_text())
    icons = shipped(shop.UI / "item_icons.png")
    for item in icongen.SHRUNK:
        n, cell = index["items"][item], index["cell"]
        x, y = n % index["columns"] * cell, n // index["columns"] * cell
        assert icons.crop((x, y, x + cell, y + cell)).tobytes() == icongen.shrunk(item).tobytes(), f"{item}'s icon is stale: run icongen.py"


if __name__ == "__main__":
    main()
