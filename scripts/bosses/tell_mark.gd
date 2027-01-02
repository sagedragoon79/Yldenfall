class_name TellMark
## How a guardian's mark is drawn (pass 759, design bible 8.0). A mark says where a blow
## will land before it comes. Until this pass each guardian drew its own: a hard bar in a
## black box, a square post at each end and square beads on black squares, which the
## pass 755 grade read as debug overlays laid over the art. A mark is light now, and it
## comes from somewhere:
##
## - `ground`: a hot line lying on the surface, exactly as wide as what lands, with a glow
##   standing off it that thins as it rises and draws in at its ends.
## - `flare`: a blade of light standing where a blow ends (the old post): wide and bright
##   at its foot, one pixel and faint at its tip.
## - `motes`: sparks running from the guardian to the mark (the old beads): a pixel where
##   they leave it, a small cross of light where they arrive, along an arc when the blow
##   is one.
##
## Every part is a list of (rect, colour) so a test can read what will be drawn.

## The alpha of each row of the ground's glow, from the row on the hot line upward.
const GLOW: Array[float] = [0.62, 0.46, 0.33, 0.22, 0.14, 0.08, 0.04]
## How far each row of glow draws in at each end, a row.
const TAPER := 2.0
## The hot line's depth.
const CORE := 2.0
## The dark seam under the hot line, so a pale floor or lit water does not swallow it.
const SEAM := 0.6
## How tall the flare at a mark's end stands.
const POST := 12.0
## How far a mark's light is lifted toward white along its hot middle.
const HOT := 0.55
## A flare's four steps from foot to tip: (share of its height, width, alpha).
const FLARE: Array[Vector3] = [Vector3(0.3, 3.0, 1.0), Vector3(0.25, 3.0, 0.8), Vector3(0.25, 1.0, 0.6), Vector3(0.2, 1.0, 0.32)]


## The one gold of what is about to hurt (bible 12.291): dull where the time has not run yet, the tell's
## own where it has, and hotter as it runs out. `SEAM_GOLD` keys it off pale stone and lit water.
const GOLD_WAITING := Color(0.84, 0.62, 0.26)
const GOLD := Color(1.0, 0.82, 0.38)
const GOLD_HOT := Color(1.0, 0.92, 0.57)
const SEAM_GOLD := Color(0.1, 0.05, 0.08, 0.85)
## What is inside the outline of a blow to come: a low dark, so it reads as one shape and not as lines
## (pass 867, bible 12.292).
const SHADE := Color(0.1, 0.05, 0.08, 0.35)
const SHADE_FAR := Color(0.1, 0.05, 0.08, 0.7)
## The earth a blow from under is about to throw, in its own shadow and by the gold beneath it (pass 874, bible 12.299).
const EARTH_DARK := Color(0.12, 0.07, 0.1, 0.9)
const EARTH := Color(0.25, 0.15, 0.15)
const EARTH_LIT := Color(0.4, 0.25, 0.17)
## An outline stands with the room's decor, behind the hero and the foes, so it never crosses his legs.
const BEHIND := -1


## The gold at `k` of the tell.
static func gold(k: float) -> Color:
	return GOLD.lerp(GOLD_HOT, clampf(k, 0.0, 1.0))


## The light a mark is drawn in at `k` of its tell (0 to 1): it comes up as the blow nears.
static func strength(k: float) -> float:
	return 0.7 + 0.3 * clampf(k, 0.0, 1.0)


## A mark on the ground: `w` wide from `x`, lying on the surface at `y`.
static func ground_parts(x: float, y: float, w: float, col: Color, k: float) -> Array:
	var out: Array = []
	if w <= 0.0:
		return out
	var s := strength(k)
	out.append([Rect2(x, y - 1.0, w, 2.0), Color(0, 0, 0, SEAM * s)])
	out.append([Rect2(x, y - CORE - 1.0, w, CORE), Color(col, 0.85 + 0.15 * clampf(k, 0.0, 1.0))])
	if w > 6.0:
		out.append([Rect2(x + 2.0, y - CORE - 1.0, w - 4.0, 1.0), Color(col.lerp(Color.WHITE, HOT), 1.0)])
	for i in GLOW.size():
		var inset := TAPER * (i + 1)
		if w - inset * 2.0 < 2.0:
			break
		out.append([Rect2(x + inset, y - CORE - 2.0 - i, w - inset * 2.0, 1.0), Color(col, GLOW[i] * s)])
	return out


## The floor split open along `w` from `x`, for a blow that comes up out of it (pass 874, bible 12.299): a
## jagged line of gold as wide as what comes, to the pixel, and no two stretches of it alike.
static func split_parts(x: float, y: float, w: float, k: float) -> Array:
	var out: Array = []
	var at := 0.0
	var i := 0
	var high := 0.0
	while at < w:
		var n := minf(w - at, 1.0 + floorf(TellStuff.chance(i, 50) * 5.0))
		var next := clampf(high + (0.5 if TellStuff.chance(i, 51) > 0.5 else -0.5), 0.0, 1.5)
		out.append([Rect2(x + at, y - 2.5 - maxf(high, next), n, 2.5 + maxf(high, next)), SEAM_GOLD])
		out.append([Rect2(x + at, y - 1.5 - next, n, 1.0 if n > 2.0 else 0.5), gold(k)])
		high = next
		at += n
		i += 1
	return out


## A flare standing `h` tall on the surface at `y`, centred on `x`.
static func flare_parts(x: float, y: float, h: float, col: Color, k: float) -> Array:
	var out: Array = []
	var s := strength(k)
	var top := y - 1.0
	for step: Vector3 in FLARE:
		var sh := maxf(1.0, roundf(h * step.x))
		var wd := step.y
		out.append([Rect2(roundf(x) - floorf(wd * 0.5), top - sh, wd, sh), Color(col, step.z * s)])
		top -= sh
	# The hot heart of its foot.
	out.append([Rect2(roundf(x), y - 1.0 - maxf(2.0, roundf(h * 0.3)), 1.0, maxf(2.0, roundf(h * 0.3))), Color(col.lerp(Color.WHITE, HOT), 1.0)])
	return out


## One mote at `p`, `t` of the way from where it left the guardian to the mark.
static func mote_parts(p: Vector2, t: float, col: Color, k: float) -> Array:
	var out: Array = []
	var s := strength(k)
	var c := p.round()
	if t < 0.34:
		out.append([Rect2(c.x, c.y, 1.0, 1.0), Color(col, 0.75 * s)])
		return out
	# A dark cross a pixel wider than the light, so rain and dust don't swallow it; a
	# cross, never a square.
	var arm := 1.0 if t < 0.67 else 2.0
	out.append([Rect2(c.x - arm - 1.0, c.y, arm * 2.0 + 3.0, 1.0), Color(0, 0, 0, 0.4 * s)])
	out.append([Rect2(c.x, c.y - arm - 1.0, 1.0, arm * 2.0 + 3.0), Color(0, 0, 0, 0.4 * s)])
	out.append([Rect2(c.x - arm, c.y, arm * 2.0 + 1.0, 1.0), Color(col, (0.7 if arm > 1.0 else 0.9) * s)])
	out.append([Rect2(c.x, c.y - arm, 1.0, arm * 2.0 + 1.0), Color(col, (0.7 if arm > 1.0 else 0.9) * s)])
	if arm > 1.0:
		out.append([Rect2(c.x - 1.0, c.y, 3.0, 1.0), Color(col.lerp(Color.WHITE, HOT), 1.0)])
		out.append([Rect2(c.x, c.y - 1.0, 1.0, 3.0), Color(col.lerp(Color.WHITE, HOT), 1.0)])
	return out


## Where a mote is, `t` of the way from `a` to `b`, on an arc that stands `lift` over the
## straight line at its middle (0 for a straight run).
static func along(a: Vector2, b: Vector2, t: float, lift := 0.0) -> Vector2:
	return a.lerp(b, t) + Vector2(0.0, -4.0 * lift * t * (1.0 - t))


## `n` motes running from `a` to `b`, `run` (0 to 1) of a step on from where they stood.
static func motes_parts(a: Vector2, b: Vector2, n: int, run: float, col: Color, k: float, lift := 0.0) -> Array:
	var out: Array = []
	for i in maxi(1, n):
		var t := (i + run) / maxi(1, n)
		out.append_array(mote_parts(along(a, b, t, lift), t, col, k))
	return out


static func paint(cv: CanvasItem, parts: Array) -> void:
	for part: Array in parts:
		cv.draw_rect(part[0], part[1])


static func ground(cv: CanvasItem, x: float, y: float, w: float, col: Color, k: float) -> void:
	paint(cv, ground_parts(x, y, w, col, k))


static func flare(cv: CanvasItem, x: float, y: float, h: float, col: Color, k: float) -> void:
	paint(cv, flare_parts(x, y, h, col, k))


static func motes(cv: CanvasItem, a: Vector2, b: Vector2, n: int, run: float, col: Color, k: float, lift := 0.0) -> void:
	paint(cv, motes_parts(a, b, n, run, col, k, lift))
