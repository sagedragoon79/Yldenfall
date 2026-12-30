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
    # A hall stands under a roof, so it fills the view up to it (bible 12.266): it has a test of its own.
    for z in tg.RIDGE_KIND:
        if tg.RIDGE_KIND[z] == "hall":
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
    # between each other; the pillars stop at capitals under arches, over the dark.
    # (Running any of them the full height again fails here.)
    for painter, top, bottom in ((_hollow_roots, None, None), (tg.tower_far, "night-0", "ember-0"),
                                 (tg.vorrhallow_far, "night-0", "sky-1")):
        run = _far_column_run(painter(), top, bottom)
        assert run <= tg.FAR_RUN_MAX, f"{painter.__name__}: a column runs {run:.2f} of the layer's height"
    # And the far layers still have their columns: something stands in most of the
    # width of each, so the fix is not an empty sky.
    for painter, top, bottom in ((_hollow_roots, None, None), (tg.tower_far, "night-0", "ember-0"),
                                 (tg.vorrhallow_far, "night-0", "sky-1")):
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


def test_a_leaning_shard_has_no_gaps():
    # A leaning shard slid each column sideways, leaving holes in its crest, and every
    # hole drew a cleft: the crystal halls' ridge was striped. It is whole now: from
    # foot to apex and apex to foot its crest never turns back.
    for lean in (-8, -3, 0, 5, 8):
        teeth = [0.0] * tg.BG_W
        tg._tri(teeth, 300, 10, 80, lean=lean)
        row = [teeth[i] for i in range(250, 350)]
        apex = row.index(max(row))
        assert all(a <= b for a, b in zip(row[:apex], row[1:apex + 1])), f"lean {lean}: the west side turns back"
        assert all(a >= b for a, b in zip(row[apex:], row[apex + 1:])), f"lean {lean}: the east side turns back"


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


def test_the_spires_stand_on_a_ridge_of_their_own():
    # The pass 600 grade found the town's window-dotted skyline repeated in the
    # Spires, which shared Hearthroot's roofline. The Spires' ridge is a row of
    # ruined spires: tall towers, a slit window or two, no rows of windows.
    # (Giving the Spires the roofline again fails it.) Since pass 622 (bible 12.98)
    # a spire may be a keep on a broad base, and a bridge may join two.
    assert tg.RIDGE_KIND["spires"] != tg.RIDGE_KIND["hearthroot"], "the Spires have a ridge kind of their own"
    far = _ridge_planes("spires")["far"]
    tall = [y < tg.RIDGE_BASE - 28 * tg.D for y in far]
    runs, run = [], 0
    for t in tall + [False]:
        if t:
            run += 1
        elif run:
            runs.append(run)
            run = 0
    narrow = [r for r in runs if r <= 14 * tg.D]
    assert len(narrow) >= 6 and max(runs) <= 26 * tg.D, f"the spires are tall and narrow ({sorted(runs)})"
    town = _ridge_planes("hearthroot")["lit"]
    spires = _ridge_planes("spires")["lit"]
    # (Since pass 617 the town shows a few windows a house, not rows: bible 12.94.)
    assert 30 <= spires < town * 2 // 3, f"a few slit windows ({spires} px), fewer than the town's ({town} px)"


def test_a_spire_has_a_form_of_its_own():
    # The pass 615 grade read the storm ledge's skyline as a flat one-value
    # silhouette: every spire was one pole in one tone, through a hill of one tone.
    # Bible 12.98 (pass 622): four forms, bridges whole and fallen, a keep's shaft
    # on a broader base, and a far plane no one colour holds. (Putting the poles
    # back leaves `things` empty and fails the first check.)
    import random
    from collections import Counter
    things, ground = [], []
    tg._ridge_profile("spire", random.Random(sum(ord(ch) for ch in "spires") + 1300), things, ground)
    spires = [t for t in things if t["form"] != "span"]
    spans = [t for t in things if t["form"] == "span"]
    assert len(spires) >= 14, f"only {len(spires)} spires"
    assert {t["form"] for t in spires} == {name for name, _ in tg.SPIRE_FORMS}, "every form stands in the row"
    assert any(t["whole"] for t in spans) and any(not t["whole"] for t in spans), "bridges stand whole and fallen"
    assert len(ground) == tg.BG_W, "the bare hill is handed back"
    for t in spires:
        assert abs(t["roof"][-t["half"]] - t["roof"][t["half"]]) < 16 * tg.D, "a spire stands level"
        if t["base"]:
            assert t["base"][0] > t["half"] and t["base"][1] < t["wall"], "a keep's shaft stands on a broader, lower base"
    for t in spans:
        assert all(v <= t["deck"] - 3 * tg.D + 1e-6 for v in t["under"].values()), "a bridge's deck is three px thick at least"
        assert all(t["solid"][x] < t["deck"] for x in t["under"]), "and clears what stands under it"
    # The picture: no one colour holds three tenths of the far plane, and sky shows
    # under the bridges.
    img = tg.ridge("spires")
    raw = img.tobytes()
    count = Counter(raw[i:i + 4] for i in range(0, len(raw), 4) if raw[i + 3])
    near = max(count.values())
    rest = sum(count.values()) - near
    most = max(v for k, v in count.items() if v != near and k[3] < 255)
    assert most * 10 < rest * 3, f"one colour holds {most / rest:.2f} of the far plane"
    px = img.load()
    under = 0
    for x in range(tg.BG_W):
        y = 0
        while y < tg.BG_H and px[x, y][3] == 0:
            y += 1
        gap = 0
        while y < tg.BG_H and px[x, y][3] != 255:
            gap += px[x, y][3] == 0
            y += 1
        under += gap >= 4
    assert under >= 60, f"only {under} columns of sky under a bridge"
    # The layer still repeats sideways: the rock's faces meet at the seam.
    assert all(abs(px[0, y][3] - px[tg.BG_W - 1, y][3]) <= 40 for y in range(tg.RIDGE_BASE, tg.BG_H)), "the seam is closed"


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
    # and 515 (vorrhallow_far; sunken_mid is painted since pass 843).
    import inspect

    for name in (
        "tower_far", "tower_mid", "vorrhallow_mid",
        "vorrhallow_far",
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

    assert lum(tg.FAR_BOLT) < 0.5, f"the far bolt's core is too bright ({lum(tg.FAR_BOLT):.2f})"
    assert lum(tg.FAR_BOLT_GLOW) < lum(tg.FAR_BOLT), "the halo is darker than the core"
    assert tg.FAR_BOLT_GLOW_ALPHA <= 100
    assert lum(tg.SPIRES_SKY[1]) < lum("crystal-2"), "the storm sky is a step darker than it was"
    img = tg.spires_far().convert("RGB")
    top = max(0.2126 * r + 0.7152 * g + 0.0722 * b for r, g, b in img.get_flattened_data()) / 255
    assert top < 0.6, f"the far sky's brightest pixel is {top:.2f}"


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


def test_evercrown_mid_tendrils_read_against_the_ribbed_far_wall():
    # The nearer stillglass tendrils used to be painted in the far wall's own two
    # rib colours (night-1 / crystal-1), so they camouflaged into it (the grade's
    # 'ambiguous translucent blocks / mid tendrils unclear against the ribbed far
    # wall', pass 503/520, bible 12.20). They now carry a lit crystal body
    # (crystal-2/-3) and a dark night-0 silhouette rim, a clear step brighter than
    # the wall. (Reverting the body to night-1/crystal-1 drops crystal-2/-3 and the
    # brightness margin, so this fails.)
    mid = tg.evercrown_mid()
    px = mid.load()
    w, h = mid.size
    cols = [px[x, y] for y in range(h) for x in range(w) if px[x, y][3] != 0]
    present = set(cols)
    for shade in ("crystal-2", "crystal-3", "night-0"):
        assert tg.c(shade) in present, f"evercrown tendrils carry {shade}"
    body = [col for col in cols if col in (tg.c("crystal-2"), tg.c("crystal-3"))]
    assert body, "tendrils have a lit crystal body"
    body_lum = sum(_lum(col) for col in body) / len(body)
    wall_lum = max(_lum(tg.c("crystal-1")), _lum(tg.c("night-1")))
    assert body_lum > wall_lum + 20, (
        f"tendril body (lum {body_lum:.0f}) reads a clear step brighter than the far "
        f"wall ribs (lum {wall_lum:.0f})")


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



# --- Sky islands (design bible 12.33) ---------------------------------------------------

def _island_image(cx=300, cy=200, w=160, seed=3):
    import math
    img = tg.Image.new("RGBA", (tg.BG_W, tg.BG_H), tg.CLEAR)
    tg.far_island(img, cx * tg.D, cy * tg.D, w * tg.D, _r.Random(seed))
    return img


def _island_pixels(img):
    return {(x, y): img.getpixel((x, y)) for x in range(0, tg.BG_W) for y in range(0, tg.BG_H)
            if img.getpixel((x, y))[3]}


def test_island_is_shaded_on_a_ramp_not_one_fill():
    # The pass 540 grade called the Spires' sky islands "flat single-fill props". The
    # rock is cut into a rim, a lit face, a middle tone and a shadow at least, each of
    # them seen. (Painting the rock in one tone fails.)
    from collections import Counter
    px = _island_pixels(_island_image())
    seen = Counter(col[:3] for col in px.values())
    ramp = [tg.PAL[n][:3] for n in tg.MID_ISLAND_ROCK]
    assert set(seen) <= set(ramp), "a tone off the island's ramp"
    assert all(seen[t] > 0.015 * len(px) for t in ramp[:4]), [seen[t] for t in ramp]


def test_island_is_lit_from_the_upper_left():
    # The rock's left half is brighter than its right, and its top band brighter than
    # its hanging spurs. (Dropping the light's `u` term fails the first, its `v` the second.)
    px = _island_pixels(_island_image())
    xs = sorted(x for x, _ in px)
    ys = sorted(y for _, y in px)
    xm, ym = xs[len(xs) // 2], ys[0] + (ys[-1] - ys[0]) // 3

    def lum(sel):
        v = [sum(c[:3]) for p, c in px.items() if sel(p)]
        return sum(v) / max(1, len(v))
    assert lum(lambda p: p[0] < xm) > lum(lambda p: p[0] >= xm) + 10, "the left flank is not the lit one"
    assert lum(lambda p: p[1] < ym) > lum(lambda p: p[1] >= ym) + 10, "the spurs are as bright as the top"


def test_island_is_closed_on_its_shadow_side_only():
    # Nearly every rock pixel with open sky to its right is in shadow, and most with
    # open sky to their left are not. (A dark line all round fails the second.)
    px = _island_pixels(_island_image())
    dark = {tg.PAL[n][:3] for n in tg.MID_ISLAND_ROCK[3:]}
    right = [c[:3] in dark for (x, y), c in px.items() if (x + 1, y) not in px]
    left = [c[:3] in dark for (x, y), c in px.items() if (x - 1, y) not in px]
    assert sum(right) / len(right) > 0.75, f"the shadow side is open ({sum(right) / len(right):.2f})"
    assert sum(left) / len(left) < 0.5, f"the lit flank is closed ({sum(left) / len(left):.2f})"


def test_islands_are_not_one_stamp():
    # Each island's silhouette comes from its own seed: a belly and a cluster of
    # spurs, so two islands of one width differ, and the underside hangs in more
    # than one point. (Dropping the lesser spurs fails the point count.)
    a = tg.island_cells(300 * tg.D, 200 * tg.D, 160 * tg.D, 120 * tg.D, 11)
    b = tg.island_cells(300 * tg.D, 200 * tg.D, 160 * tg.D, 120 * tg.D, 12)
    assert a != b, "two seeds drew the same island"
    for cells in (a, b):
        bottoms = {}
        for x, y in cells:
            bottoms[x] = max(bottoms.get(x, y), y)
        def side(x, a, b):
            return [bottoms[v] for v in range(x + a, x + b + 1) if v in bottoms] or [0]
        # A tip is the deepest column within three of it and hangs at least four world
        # pixels below a column within eight on each side, so a bump of noise on the
        # sloping belly is not a spur.
        tips = [x for x in sorted(bottoms) if bottoms[x] - 200 > 10
                and bottoms[x] == max(side(x, -3, 3)) and bottoms.get(x + 1, 0) < bottoms[x]
                and bottoms[x] - min(side(x, -8, -1)) >= 4 and bottoms[x] - min(side(x, 1, 8)) >= 4]
        assert len(tips) >= 2, f"the underside hangs in only {len(tips)} point(s)"


def main():
    tests = [v for k, v in sorted(globals().items()) if k.startswith("test_") and callable(v)]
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


def _seated(painter, key, lit, reach):
    """Paints a Vorrhallow layer and returns its pixels, pillars and seats, after
    checking that every pixel of the shards' lit rim lies within `reach` world
    pixels of a seat: no stillglass hangs in the open."""
    img = painter()
    px = img.load()
    rec = tg.STILLGLASS_SEATS[key]
    seats, D, W = rec["seats"], tg.D, tg.BG_W // tg.D
    assert len(seats) >= 6, f"{key} has only {len(seats)} growths"
    rim = tg.c(lit)
    n = 0
    for y in range(0, tg.BG_H, D):
        for x in range(0, tg.BG_W, D):
            if px[x, y] != rim:
                continue
            n += 1
            wx, wy = x // D, y // D
            near = min(max(min(abs(wx - rx), W - abs(wx - rx)), abs(wy - ry)) for rx, ry, _ in seats)
            assert near <= reach, f"{key}: stillglass at {wx},{wy} is {near} px from any seat"
    assert n > 40 * len(seats) // 4, f"{key}: the shards have no lit rim ({n} px)"
    return px, rec


def test_vorrhallows_stillglass_is_seated_on_the_stone():
    # Design bible 12.51: the independent grade (pass 560) saw "floating spears,
    # attached to no rock". Every growth in both backdrops has a seat on a pillar's
    # face, leans away from that pillar, and no shard lies far from a seat.
    D, W = tg.D, tg.BG_W // tg.D
    for painter, key, lit, reach in ((tg.vorrhallow_far, "vorrhallow_far", tg.FAR_STILLGLASS[0], 34),
                                     (tg.vorrhallow_mid, "vorrhallow_mid", "crystal-6", 40)):
        px, rec = _seated(painter, key, lit, reach)
        glass = {tg.c(n) for n in (lit, "crystal-3", "crystal-4", "crystal-2", "crystal-1")}
        for rx, ry, side in rec["seats"]:
            edges = {(x0 % W) if side < 0 else ((x0 + w - 1) % W) for x0, w in rec["pillars"]}
            assert rx % W in edges, f"{key}: the seat at {rx},{ry} is on no pillar's face"
            # Broad at the root: glass runs along the face, just outside it, for
            # 8 world pixels or more (the old needle crossed it in 3 or 4).
            run = sum(1 for dy in range(-16, 17)
                      if 0 <= ry + dy < tg.BG_H // D and px[((rx + side) % W) * D, (ry + dy) * D] in glass)
            assert run >= 8, f"{key}: the growth at {rx},{ry} is {run} px across at its root"
            # It leans away from its pillar: glass stands 4 px out from the face.
            out = sum(1 for dy in range(-30, 6)
                      if 0 <= ry + dy < tg.BG_H // D and px[((rx + side * 4) % W) * D, (ry + dy) * D] in glass)
            assert out >= 3, f"{key}: the growth at {rx},{ry} does not leave its pillar"


def test_vorrhallows_stillglass_lights_its_own_stone():
    # Design bible 12.82 (pass 597): the pass 595 grade still read the hall's crystals
    # as unanchored, the pillar behind each one dark right up to the glass. The glass
    # now lights the stone round its root, and chips of stone burst off the face.
    D, W = tg.D, tg.BG_W // tg.D
    img = tg.vorrhallow_mid()
    px = img.load()
    rec = tg.STILLGLASS_SEATS["vorrhallow_mid"]
    lit = {tg.c("crystal-1"), tg.c("crystal-2")}
    chip = tg.c("stone-2")
    total = 0
    for rx, ry, side in rec["seats"]:
        # Inside the pillar, 3 to 10 world px back from the face, round the root.
        pool = sum(1 for dy in range(-10, 11) for back in range(3, 11)
                   if 0 <= ry + dy < tg.BG_H // D and px[((rx - side * back) % W) * D, (ry + dy) * D] in lit)
        assert pool >= 30, f"the growth at {rx},{ry} lights only {pool} px of its stone"
        total += pool
    # The crust and the shards' roots alone come to about 10 px a growth.
    assert total >= 50 * len(rec["seats"]), f"the growths light {total} px of stone in all"
        # Far from any seat the stone keeps its own dark: the light is a pool, not a wash.
    far = [(x0 + w // 2, y) for x0, w in rec["pillars"] for y in range(60, tg.BG_H // D - 10, 7)
           if all(abs(y - ry) > 40 or abs((x0 + w // 2) - rx) > 40 for rx, ry, _ in rec["seats"])]
    share = sum(1 for x, y in far if px[(x % W) * D, y * D] in lit) / max(1, len(far))
    assert far and share < 0.05, f"stone far from the glass is lit too ({share:.2f})"
    # Chips: grey stone just off the face beside at least most growths.
    chipped = 0
    for rx, ry, side in rec["seats"]:
        if any(px[((rx + side * out) % W) * D, (ry + dy) * D] == chip
               for out in range(1, 6) for dy in range(-30, 31) if 0 <= ry + dy < tg.BG_H // D):
            chipped += 1
    assert chipped >= len(rec["seats"]) * 2 // 3, f"only {chipped} of {len(rec['seats'])} growths break their stone"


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


def _growth_box(habit, seed):
    """One growth of `habit` on a bare right-hand face: (how far it stands out of
    the face, how far it runs along it, how much glass it is, how far its furthest
    point lies from its root), in world pixels."""
    import math
    import random
    from PIL import Image
    img = Image.new("RGBA", (tg.BG_W, tg.BG_H), tg.CLEAR)
    tg.stillglass_growth(img, 100, 200, math.pi / 2, 0.75, random.Random(seed), 30, 14,
                         ("crystal-6", "crystal-4", "crystal-2"), habit=habit)
    glass = {tg.c(n) for n in ("crystal-6", "crystal-4", "crystal-2")}
    pts = [(x // tg.D, y // tg.D) for y in range(0, tg.BG_H, tg.D) for x in range(0, tg.BG_W, tg.D)
           if img.getpixel((x, y)) in glass]
    assert pts, f"a {habit} growth draws no glass"
    out = max(x for x, _ in pts) - 100
    along = max(y for _, y in pts) - min(y for _, y in pts) + 1
    far = max(math.hypot(x - 100, y - 200) for x, y in pts)
    return out, along, len(pts), far


def test_stillglass_grows_in_four_habits():
    # Design bible 12.100 (pass 624): the pass 620 grade read the hall's stillglass as
    # "one crystal cluster at several angles". A growth has one of four habits, and
    # they differ in outline, not in the turn of one outline.
    assert len(set(tg.STILLGLASS_HABITS)) == 4
    for seed in range(6):
        box = {h: _growth_box(h, seed) for h in tg.STILLGLASS_HABITS}
        # The blade stands furthest out of the face, and is less glass than the twin.
        assert box["blade"][0] > box["spray"][0] and box["blade"][0] > box["twin"][0], f"seed {seed}: the blade is not the longest {box}"
        # The twin is the fullest: two broad shards, where the blade is one.
        assert box["twin"][2] > box["spray"][2] and box["twin"][2] > box["blade"][2] * 1.3, f"seed {seed}: the twin is one shard {box}"
        # The druse is a low mound: no point of it lies further from the root than
        # three quarters of any other habit's, and it is wider along the face than
        # it stands out of it.
        for other in ("spray", "blade", "twin"):
            assert box["druse"][3] < box[other][3] * 0.75, f"seed {seed}: the druse is not low {box}"
        assert box["druse"][1] > box["druse"][0], f"seed {seed}: the druse is not a mound {box}"


def test_no_two_growths_in_a_row_share_a_habit():
    # 12.100: both of the hall's backdrops deal the habits out, every habit before
    # any comes again, and no two growths in a row alike.
    import random
    for seed in range(20):
        deal = tg.stillglass_habits(random.Random(seed), 13)
        assert len(deal) == 13 and set(deal[:4]) == set(tg.STILLGLASS_HABITS), deal
        assert all(a != b for a, b in zip(deal, deal[1:])), f"seed {seed}: {deal}"
    for painter, key in ((tg.vorrhallow_far, "vorrhallow_far"), (tg.vorrhallow_mid, "vorrhallow_mid")):
        painter()
        rec = tg.STILLGLASS_SEATS[key]
        assert len(rec["habits"]) == len(rec["seats"])
        assert set(rec["habits"]) == set(tg.STILLGLASS_HABITS), f"{key} grows only {set(rec['habits'])}"
        assert all(a != b for a, b in zip(rec["habits"], rec["habits"][1:])), f"{key}: {rec['habits']}"


def test_the_shipped_vorrhallow_backdrops_are_fresh():
    from PIL import Image
    for painter, name in ((tg.far_layer, "vorrhallow_far"), (tg.mid_layer, "vorrhallow_mid")):
        shipped = Image.open(tg.BG / f"{name}.png").convert("RGBA")
        assert shipped.tobytes() == painter("vorrhallow").convert("RGBA").tobytes(), f"assets/bg/{name}.png is stale"


def _island_runs(cells, share):
    """The separate runs of columns in which an island hangs past `share` of its
    deepest point, left to right, as (first column, last column)."""
    y0 = min(y for _, y in cells)
    deepest = max(y for _, y in cells) - y0 + 1
    bottoms = {}
    for x, y in cells:
        bottoms[x] = max(bottoms.get(x, 0), y - y0 + 1)
    runs = []
    for x in sorted(bottoms):
        if bottoms[x] >= deepest * share:
            if runs and runs[-1][1] == x - 1:
                runs[-1][1] = x
            else:
                runs.append([x, x])
    return runs


def test_a_sky_island_comes_in_four_builds():
    # 12.101: the pass 620 grade named "floating islands" among the copied props.
    # Every island was a wedge. A shelf is shallow, a fang hangs on one tooth deeper
    # than a wedge of its width, a twin hangs two points apart.
    assert set(tg.ISLAND_HABITS) == {"wedge", "shelf", "fang", "twin"}
    for seed in range(12):
        shape = {}
        for habit in tg.ISLAND_HABITS:
            depth = int(160 * 0.75 * tg.ISLAND_DEPTH[habit])
            cells = tg.island_cells(400, 300, 160, depth, seed, habit)
            xs = [x for x, _ in cells]
            ys = [y for _, y in cells]
            shape[habit] = (max(xs) - min(xs) + 1, max(ys) - min(ys) + 1, cells)
        w, h, cells = shape["shelf"]
        assert h <= w * 0.4, f"seed {seed}: a shelf is a slab ({w} by {h})"
        assert len(_island_runs(cells, 0.55)) >= 2 or _island_runs(cells, 0.55)[0][1] - _island_runs(cells, 0.55)[0][0] > w * 0.4,             f"seed {seed}: a shelf has no one leader"
        w, h, cells = shape["fang"]
        runs = _island_runs(cells, 0.6)
        assert h > shape["wedge"][1] and len(runs) == 1 and runs[0][1] - runs[0][0] < w * 0.35,             f"seed {seed}: a fang hangs on one long tooth ({w} by {h}, {runs})"
        w, h, cells = shape["twin"]
        runs = _island_runs(cells, 0.62)
        assert len(runs) == 2 and runs[1][0] - runs[0][1] > w * 0.15, f"seed {seed}: a twin hangs two points apart ({runs})"
        w, h, cells = shape["wedge"]
        assert len(_island_runs(cells, 0.8)) == 1, f"seed {seed}: a wedge has one leader"
        assert h > shape["shelf"][1] * 1.5, f"seed {seed}: and hangs deeper than a shelf"


def test_the_spires_sky_holds_every_build_of_island():
    import random
    for seed in range(20):
        deal = tg.deal_habits(random.Random(seed), 6, tg.ISLAND_HABITS)
        assert set(deal[:4]) == set(tg.ISLAND_HABITS) and all(a != b for a, b in zip(deal, deal[1:])), deal
    tg.spires_mid()
    habits = [isl[3] for isl in tg.SPIRES_ISLANDS]
    assert len(habits) == 6 and set(habits) == set(tg.ISLAND_HABITS), f"the Spires' sky holds only {set(habits)}"
    assert all(a != b for a, b in zip(habits, habits[1:] + habits[:1])), f"two islands side by side share a build, the wrap included ({habits})"


def test_the_shipped_spires_islands_are_fresh():
    from PIL import Image
    shipped = Image.open(tg.BG / "spires_mid.png").convert("RGBA")
    assert shipped.tobytes() == tg.spires_mid().convert("RGBA").tobytes(), "assets/bg/spires_mid.png is stale"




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


def test_vorrhallows_far_glass_sits_as_deep_as_its_pillars():
    # Design bible 12.115 (pass 639): the pass 635 grade still read the hall's shards
    # as floating. The far glass was drawn a step brighter than anything round it, so
    # it stood in front of its own pillars. Every tone of the far ramp is now darker
    # than the near ramp's tone in the same place, and the far glass lights its own
    # stone but never the sky between the pillars.
    for far, mid in zip(tg.FAR_STILLGLASS, tg.MID_STILLGLASS):
        assert _lum(tg.c(far)) + 15 < _lum(tg.c(mid)), f"far {far} is as bright as near {mid}"
    # The far rim is no brighter than the near glass's body.
    assert _lum(tg.c(tg.FAR_STILLGLASS[0])) <= _lum(tg.c(tg.MID_STILLGLASS[1]))
    # Painted with and without its glow (the glow draws nothing on the rng, so the
    # two layers differ only where the glow fell).
    img = tg.vorrhallow_far()
    rec = tg.STILLGLASS_SEATS["vorrhallow_far"]
    keep = tg.FAR_STILLGLASS_GLOW
    try:
        tg.FAR_STILLGLASS_GLOW = None
        bare = tg.vorrhallow_far()
    finally:
        tg.FAR_STILLGLASS_GLOW = keep
    px, bx = img.load(), bare.load()
    D, W = tg.D, tg.BG_W // tg.D
    stone = {tg.c("stone-1"), tg.c("night-1")}  # the far pillars' and arches' lit tones
    sky_cols = {tg.c(n) for n in ("sky-1",)}
    lit, stray = 0, 0
    for y in range(0, tg.BG_H // D):
        for x in range(W):
            was = bx[x * D, y * D]
            if px[x * D, y * D] != was:
                if was in stone:
                    lit += 1
                elif was not in {tg.c(n) for n in tg.FAR_STILLGLASS + ("crystal-1", "night-0")}:
                    stray += 1
    assert lit >= 15 * len(rec["seats"]), f"the far glass lights only {lit} px of its stone"
    # The open air between the pillars keeps its own gradient: the glow falls only on
    # stone (the glass and its crust cover their own pixels either way).
    assert stray == 0, f"the far glow falls on {stray} px of open air"


def test_vorrhallows_near_glass_grows_through_its_stone():
    # Design bible 12.115 (pass 639): each near growth met its column at one dark
    # crust and the stone a hand's width off was untouched. Lit seams of glass now
    # run from every root back into the column, up and down it, past the crust.
    import math
    img = tg.Image.new("RGBA", (400 * tg.D, 400 * tg.D), (0, 0, 0, 0))
    for face, nx in ((math.pi / 2, 1), (-math.pi / 2, -1)):
        lit = tg.stillglass_veins(img, 200, 200, face, tg.MID_STILLGLASS_VEIN)
        assert len(lit) >= tg.VEIN_COUNT * 8, f"the seams are only {len(lit)} px of glass"
        # Every lit pixel lies in the stone: behind the face, never out in the air.
        assert all((200 - x) * nx >= 1 for x, _ in lit), "a seam runs out of the face"
        # Their lit bodies run along the column both up and down from the root, and
        # with their dark ends they reach past where the crust ends (about 14 px).
        assert min(y for _, y in lit) <= 200 - 6 and max(y for _, y in lit) >= 200 + 6, "the seams stay at the root"
        edge = tg.c(tg.MID_STILLGLASS_VEIN[1])
        ys = [y for y in range(150, 251) for x in range(190, 211) if img.getpixel((x * tg.D, y * tg.D)) == edge]
        assert ys and min(ys) <= 200 - 14 and max(ys) >= 200 + 14, "the seams end inside the crust"
        img = tg.Image.new("RGBA", (400 * tg.D, 400 * tg.D), (0, 0, 0, 0))
    # Seeded by the seat, so they never shift a layer's other draws.
    a = tg.Image.new("RGBA", (400 * tg.D, 400 * tg.D), (0, 0, 0, 0))
    b = tg.Image.new("RGBA", (400 * tg.D, 400 * tg.D), (0, 0, 0, 0))
    tg.stillglass_veins(a, 120, 90, math.pi / 2, tg.MID_STILLGLASS_VEIN)
    tg.stillglass_veins(b, 120, 90, math.pi / 2, tg.MID_STILLGLASS_VEIN)
    assert a.tobytes() == b.tobytes()
    # In the hall's near layer every growth shows its seams: their lit tone (no other
    # glass in the layer takes it) in the column, deeper than the crust lies (it is
    # laid at most 3 px into the face).
    mid = tg.vorrhallow_mid()
    px = mid.load()
    D, W = tg.D, tg.BG_W // tg.D
    vein = tg.c(tg.MID_STILLGLASS_VEIN[0])
    assert vein not in {tg.c(n) for n in tg.MID_STILLGLASS + tg.MID_STILLGLASS_GLOW}
    rec = tg.STILLGLASS_SEATS["vorrhallow_mid"]
    for rx, ry, side in rec["seats"]:
        far_seam = sum(1 for back in range(4, 12) for dy in range(-40, 41)
                       if 0 <= ry + dy < tg.BG_H // D and px[((rx - side * back) % W) * D, (ry + dy) * D] == vein)
        assert far_seam >= 3, f"the growth at {rx},{ry} has no seam past its crust ({far_seam} px)"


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


def test_the_crystal_halls_near_plane_holds_crystal_masses():
    # The pass 645 grade read the Evercrown's backdrop as a dead void of flat purple:
    # its ridge's near plane was one fill from under its crest to the layer's foot, and
    # its light was its own fill. Now it is lit a step up the ramp and great crystal
    # masses grow up through it (bible 12.124, pass 648), each lit on its west facet and
    # dark on its east. (No masses fails the first check; masses with no facets the
    # third; the near plane lit in its own fill, the last.)
    # Vorrhallow's ridge is arcades since pass 833 (12.252), so this is the Evercrown's alone.
    for zone in ("evercrown",):
        img, tops, rows = _near_band(zone)
        px = img.load()
        fill = tg.c(tg._ridge_shade(tg.RIDGE_COLOR[zone][0]))[:3]
        cells = [(x, y) for y in rows for x in range(0, tg.BG_W, tg.D)]
        off = [p for p in cells if px[p][:3] != fill]
        share = len(off) / len(cells)
        assert 0.25 <= share <= 0.9, f"{zone}: {share:.2f} of the near plane's band differs from its fill"
        # The forms reach into the band's top half, not only the layer's foot.
        upper = [p for p in off if p[1] < rows.start + (rows.stop - rows.start) // 2]
        assert len(upper) > len(off) * 0.15, f"{zone}: the masses keep to the foot ({len(upper)} of {len(off)})"
        # Lit facets and dark ones: some of the forms well over the fill, and some (the
        # east facets, laid in the night's darkest step) no lighter than it.
        lum = lambda col: col[0] * 3 + col[1] * 6 + col[2]
        lighter = sum(1 for p in off if lum(px[p]) > lum(fill) + 60)
        darker = sum(1 for p in off if lum(px[p]) < lum(fill) + 20)
        assert lighter > len(cells) * 0.05 and darker > len(cells) * 0.05, \
            f"{zone}: lit {lighter}, dark {darker} of {len(cells)}"
        # The near crest catches the light: just under it the plane is lighter than its fill.
        lit = sum(1 for x in range(0, tg.BG_W, tg.D) if lum(px[x, tops[x] + 2 * tg.D]) > lum(fill) + 20)
        assert lit > tg.BG_W // tg.D // 3, f"{zone}: the near crest is lit in only {lit} columns"
    # Every mass's tip stays under the near crest: no mass is cut off by it.
    import random
    rng = random.Random(7)
    from PIL import Image
    img = Image.new("RGBA", (tg.BG_W, tg.BG_H), tg.c("crystal-0"))
    tops = [tg.RIDGE_BASE + tg.RIDGE_NEAR_DROP + 60 * tg.D] * tg.BG_W  # a low crest, under the tallest reach
    masses = tg._near_crystal(img, tops, tg.RIDGE_BASE + tg.RIDGE_NEAR_DROP, "crystal-1", "night-0", "crystal-2", rng)
    assert len(masses) >= 20, f"only {len(masses)} masses"
    for m in masses:
        tip = m["foot"] - m["reach"] * math.cos(m["lean"])
        assert tip >= tops[0] + tg.NEAR_MASS_CLEAR, f"a mass's tip ({tip:.0f}) rises into the crest ({tops[0]})"
        assert m["blocks"] > 0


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
    tg.stillglass_growth(img, 100, 200, math.pi / 2, 0.75, _r.Random(3), 30, 14, tg.MID_STILLGLASS)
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


def test_the_evercrowns_tendrils_are_painted_in_whole_world_pixels():
    img = tg.evercrown_mid()
    names = {tg.c(n)[:3] for n in ("night-0", "crystal-2", "crystal-3", "sky-3", "sky-6")}
    seen = {p[:3] for p in img.getdata() if p[3]}
    assert seen and seen <= names, f"tendril tones {seen - names}"
    _blocks_are_whole(img, "the Evercrown's mid layer")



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
    # The Boughs' and the Haar's limbs started in open air, each with a square sawn end.
    for name, fn, tones in (("boughs", tg.boughs_mid, tg.BOUGH_BARK), ("haar", tg.haar_mid, ("night-0",))):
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


def _painted_tops(img, cx, w):
    """The first painted row of each world-pixel column of an island at `cx`."""
    d, px = tg.D, img.load()
    out = []
    for x in range((cx - w // 2) // d + 3, (cx + w // 2) // d - 3):
        col = (x * d) % tg.BG_W
        out.append(next(y for y in range(tg.BG_H // d) if px[col, y * d][3]))
    return out


def test_a_far_island_has_no_level_top_to_land_on():
    # Bible 12.209 (pass 787): the pass 785 grade saw the Spires' backdrop islands
    # "carry the same grass line as real platforms, so they invite false jumps".
    # (Leaving `island_crags` off fails this.)
    import random as _r
    from PIL import Image

    for habit in tg.ISLAND_HABITS:
        for seed in range(6):
            w = 160 * tg.D // 2
            img = Image.new("RGBA", (tg.BG_W, tg.BG_H), (0, 0, 0, 0))
            tg.far_island(img, 400 + seed, 400, w, _r.Random(seed), habit)
            tops = _painted_tops(img, 400 + seed, w)
            assert _longest_level_run(tops) <= 10, f"{habit} {seed}: {_longest_level_run(tops)} px of its top are level"
            assert max(tops) - min(tops) >= 6, f"{habit} {seed}: its crown rises only {max(tops) - min(tops)} px"


def test_the_shipped_spires_islands_are_crags():
    from PIL import Image
    img = Image.open(tg.BG / "spires_mid.png").convert("RGBA")
    tg.spires_mid()  # fills SPIRES_ISLANDS
    for cx, _cy, w, habit in tg.SPIRES_ISLANDS:
        run = _longest_level_run(_painted_tops(img, int(cx), int(w)))
        assert run <= 10, f"the {habit} at {cx:.0f} has {run} px of level top"
    moss = {tg.c(n) for n in ("moss-1", "moss-2", "leaf-1", "leaf-2", "leaf-3")}
    assert not moss & {p for _, p in img.getcolors(1 << 20)}, "a far island wears a green line"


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


def test_the_spires_planes_recede():
    # Each plane is darker than the one behind it, so they stand apart in the haze.
    # (One ramp for all three merges them, as the first draft did.)
    lum = lambda ramp: sum(sum(w * v for w, v in zip((0.3, 0.59, 0.11), tg.c(n))) for n in ramp[1:4]) / 3
    far, mid, near = lum(tg.RANGE_FAR), lum(tg.RANGE_MID), lum(tg.RANGE_NEAR)
    assert far > mid + 12 and mid > near + 12, f"far {far:.0f}, middle {mid:.0f}, near {near:.0f}"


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
    for name, layer in (("ridge", tg.ridge_layer), ("far", tg.far_layer)):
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
    for zone in ("hearthroot", "haar"):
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


def test_vorrhallows_ridge_is_arcades_and_not_spikes():
    """The far city stands in arches seen through (bible 12.252), where rows of flat spikes stood."""
    import numpy as np
    from PIL import Image
    import tilegen
    a = np.array(Image.open(tilegen.BG / "vorrhallow_ridge.png").convert("RGBA"))[..., 3] > 0
    crest = np.where(a.any(0), a.argmax(0), len(a))
    water = tilegen.ARCADE_ROWS[0][0]
    # Under its crest an arch is open: the share of columns with air between the crest and the water.
    through = np.mean([not a[crest[x]:water, x].all() for x in range(a.shape[1])])
    assert through > 0.3, f"{through:.2f} of the ridge is seen through"
    # A broken wall is level for a block at a time; a spike never is.
    level = np.mean(np.abs(np.diff(crest)) <= 1)
    assert level > 0.85, f"the crest is level along {level:.2f} of its length"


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
