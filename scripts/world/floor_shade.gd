class_name FloorShade
extends Node2D
## A floor sinks into the ground under it (design bible 12.157, pass 680).
##
## The pass 675 grade named "uniform floor strips" in the Tower foot, the veins
## and the Source Hall: a room's floor is two to four tiles of ground between
## the walking line and the frame, so `DeepShade` (which starts 2.5 tiles from
## open air) never reaches it, and the strip stood at the walking tile's full
## value down to the frame, one tile repeated edge to edge.
##
## Now the ground under a floor falls into shadow below its walking tile:
##
## - only the foot of a column: the run of solid cells from the room's bottom
##   row up to the first open cell, at least `MIN_RUN` tiles deep, with open air
##   above it (a wall that runs from the room's top to its bottom is not a
##   floor) and no secret in it. A secret's columns take a shade of their own that
##   fades with the cover (pass 787, bible 12.209): left bare, they stood as a pale
##   slab with a hard edge in the shaded ground, and gave the secret away;
## - the walking tile stays lit (`FROM`), then the shade deepens on a
##   smoothstep to `MAX_ALPHA` over `SPAN` tiles, quantised to `LEVELS` steps
##   with `DeepShade`'s 4 x 4 ordered dither in `DeepShade.GRAIN`-pixel blocks
##   (design bible 12.183, pass 739), so the falloff is pixelled steps;
## - at each column edge the depth is measured from the lower of the two
##   floors' tops, so the shade is continuous across a bank or a slope and never
##   reaches into a walking tile.
##
## It draws over the tiles, `EdgeShade` and `DeepShade`, under the actors, once
## per room load and again when a guardian tears the floor.
##
## In a zone with a wall drawing (12.227) the wall is calm enough to show where this shade
## ends, so there it runs on under the fill past the room's edges and eases off over
## `FOOT` tiles toward the foot of a wall (`feet`).
##
## It never stacks on the deep shade (pass 681). The pass 680 grade read a
## heavy dark ellipse under the Source Hall's floor: where a floor runs over
## deep mass, `DeepShade` already darkens the ground, and this shade laid its
## own 0.7 over it (0.96 together). Now it only adds the darkness the deep shade
## has not already given, so the two together are as dark as the darker of them
## and no more: `1 - (1 - floor) (1 - deep) = max(floor shade, deep shade)`.

const TILE := 16
## Near-black with the same faint cool bias as `DeepShade`.
const COLOR := Color(0.0, 0.0, 0.02)
## Tiles under a floor's top that stay lit: the walking tile's upper half, its lip.
const FROM := 0.5
## Tiles from FROM to the full shade.
const SPAN := 2.0
## The shade's opacity at full: the ground still shows through.
const MAX_ALPHA := 0.7
## The fewest tiles of ground a floor needs to be shaded.
const MIN_RUN := 2
## Steps the falloff is quantised to. `DeepShade`'s, so one dither policy and
## one step size cover every shade in a room (pass 739).
const LEVELS := DeepShade.LEVELS

## Tiles over which the shade eases in from a wall's foot.
const FOOT := 4
## With `feet`, ground this many rows over the floor beside it is a wall, and no floor.
const CLIFF := 12

## Whether the shade eases off toward a wall's foot. Set before `setup`.
var feet := false
## How much of the shade each column boundary takes, 0 at a wall's foot to 1. Empty: all of it.
var _eases := PackedFloat32Array()
## Per column, the row of the floor's top, or -1 where the column has no floor.
var tops := PackedInt32Array()
## Every column's floor top, a secret's too: what a shaded column meets at its edges.
var _beside := PackedInt32Array()
var _size := Vector2i.ZERO
## The deep shade's field over the same grid (`DeepShade.field()`), or empty.
var _deep := PackedFloat32Array()
## The drawn rects, [Rect2, opacity], built once per setup.
var _rects: Array = []


## Reads the room's solid cells over the `size` tile grid; columns holding a
## cell in `skip` (a secret) are not shaded. `deep` is the deep shade's field
## (`DeepShade.field()`), which this shade eases off; empty for none. With `cover`,
## only the columns `skip` leaves out are shaded: the ground a secret's cover hides.
func setup(solids: Dictionary, size: Vector2i, skip := {}, deep := PackedFloat32Array(), cover := false) -> void:
	_size = size
	tops = floor_tops(solids, size, skip)
	_beside = floor_tops(solids, size)
	if feet:
		# The shade under a door's sill high over a floor was a dark slab with a ruled edge.
		# That is a wall, and the deep shade's (design bible 12.238).
		_beside = without_cliffs(_beside)
		for x in size.x:
			tops[x] = _beside[x] if tops[x] >= 0 else -1
	if cover:
		for x in size.x:
			tops[x] = _beside[x] if tops[x] < 0 else -1
	_deep = deep if deep.size() == size.x * size.y else PackedFloat32Array()
	_eases = _foot_eases(solids) if feet else PackedFloat32Array()
	_rects = build_rects()
	queue_redraw()


## `floors` less the ground on top of a cliff: each run of columns that stands `CLIFF`
## rows or more over the column beside it.
static func without_cliffs(floors: PackedInt32Array) -> PackedInt32Array:
	var out := floors.duplicate()
	var n := floors.size()
	var first := 0
	while first < n:
		var last := first
		while last + 1 < n and (floors[last + 1] < 0) == (floors[last] < 0) and absi(floors[last + 1] - floors[last]) < CLIFF:
			last += 1
		var over_west := first > 0 and floors[first - 1] - floors[first] >= CLIFF
		var over_east := last + 1 < n and floors[last + 1] - floors[last] >= CLIFF
		if floors[first] >= 0 and (over_west or over_east):
			for x in range(first, last + 1):
				out[x] = -1
		first = last + 1
	return out


## A wall's foot is where a floor's column stands beside one that is ground above it too.
func _foot_eases(solids: Dictionary) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(_size.x + 1)
	out.fill(1.0)
	for x in _size.x:
		if _beside[x] < 0:
			continue
		for side: int in [0, 1]:
			var n := x + side * 2 - 1
			if n < 0 or n >= _size.x or _beside[n] >= 0 or not solids.has(Vector2i(n, _beside[x])):
				continue
			for i in range(-FOOT, FOOT + 1):
				var at := x + side + i
				if at >= 0 and at <= _size.x:
					out[at] = minf(out[at], smoothstep(0.0, 1.0, absf(i) / FOOT))
	return out


func _ease_at(x: int, u: float) -> float:
	return 1.0 if _eases.is_empty() else lerpf(_eases[x], _eases[x + 1], u)


## The row of each column's floor top: the top of the run of solid cells from
## the bottom row up, or -1 where the bottom cell is open, the run is under
## `MIN_RUN` tiles, it reaches the room's top, or it holds a cell in `skip`.
static func floor_tops(solids: Dictionary, size: Vector2i, skip := {}) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(size.x)
	for x in size.x:
		out[x] = -1
		var y := size.y - 1
		var hidden := false
		while y >= 0 and solids.has(Vector2i(x, y)):
			if skip.has(Vector2i(x, y)):
				hidden = true
			y -= 1
		var top := y + 1
		if hidden or y < 0 or size.y - top < MIN_RUN:
			continue
		out[x] = top
	return out


## The shade's opacity `depth` tiles under a floor's top.
static func alpha_at_depth(depth: float) -> float:
	var t := clampf((depth - FROM) / SPAN, 0.0, 1.0)
	return MAX_ALPHA * t * t * (3.0 - 2.0 * t)


## The opacity this shade adds over a deep shade of opacity `deep` so the two
## together reach `want` and never more: none where the deep is already as dark.
static func eased(want: float, deep: float) -> float:
	if deep >= want:
		return 0.0
	return (want - deep) / (1.0 - deep)


## The deep shade's opacity at world pixel `px`, its field unquantised.
func deep_alpha_at_pixel(px: Vector2) -> float:
	if _deep.is_empty():
		return 0.0
	# `DeepShade.field_at` inlined: this runs for every corner the shade draws.
	var qx := px.x / TILE - 0.5
	var qy := px.y / TILE - 0.5
	var x0 := floori(qx)
	var y0 := floori(qy)
	var tx := qx - x0
	var ty := qy - y0
	var w := _size.x
	var xa := clampi(x0, 0, w - 1)
	var xb := clampi(x0 + 1, 0, w - 1)
	var ra := clampi(y0, 0, _size.y - 1) * w
	var rb := clampi(y0 + 1, 0, _size.y - 1) * w
	var top := _deep[ra + xa] + (_deep[ra + xb] - _deep[ra + xa]) * tx
	var low := _deep[rb + xa] + (_deep[rb + xb] - _deep[rb + xa]) * tx
	return DeepShade.MAX_ALPHA * (top + (low - top) * ty)


## The floor top measured at the west edge of column `x` (in rows): the lower
## of this column's and its west neighbour's, so the shade meets itself there.
func _edge_top(x: int, edge: int) -> float:
	var own := tops[x]
	var n := x + edge
	if n < 0 or n >= _size.x:
		# The room's outer edge has no floor beyond it. A door's sill is a wall there, one
		# column wide: at its own top it stood as a dark strip down the frame (12.238).
		n = clampi(x - edge, 0, _size.x - 1)
	if _beside[n] < 0:
		return float(own)
	return float(maxi(own, _beside[n]))


## The darkness this floor wants at world pixel `px`, before easing: 0 off a floor.
func want_at_pixel(px: Vector2) -> float:
	var x := floori(px.x / TILE)
	if x < 0 or x >= _size.x or tops.is_empty() or tops[x] < 0:
		return 0.0
	if px.y >= _size.y * TILE:
		return 0.0
	var u := px.x / TILE - x
	var top := lerpf(_edge_top(x, -1), _edge_top(x, 1), u)
	return alpha_at_depth(px.y / TILE - top) * _ease_at(x, u)


## The opacity this shade wants at world pixel `px` before it is quantised, over
## the deep shade's unquantised field: the continuous ideal the dither follows.
func alpha_at_pixel(px: Vector2) -> float:
	return eased(want_at_pixel(px), deep_alpha_at_pixel(px))


## This shade and the deep shade together at world pixel `px`, both unquantised.
func combined_alpha_at_pixel(px: Vector2) -> float:
	return 1.0 - (1.0 - alpha_at_pixel(px)) * (1.0 - deep_alpha_at_pixel(px))


## The opacity of step `level`.
static func alpha_for(level: int) -> float:
	return MAX_ALPHA * float(level) / LEVELS


## The quantised step 0..LEVELS this shade wants at block `b`, whose darkness
## before quantising is `want`. `DeepShade.dither` is the one threshold grid.
static func level_at(want: float, b: Vector2i) -> int:
	if want <= 0.0:
		return 0
	return clampi(roundi(want / MAX_ALPHA * LEVELS + DeepShade.dither(b)), 0, LEVELS)


## The rects that paint the shade: runs of `DeepShade.GRAIN`-pixel blocks along
## each row, each at a quantised step, merged while the step holds. A block
## takes the darkness its centre wants, stepped, then eases off the step the
## deep shade has drawn under it, so the two together land on one step grid and
## nothing between them is a smooth ramp (pass 739).
##
## Everything a block needs that does not change down its column - the floor top
## over it, where its shade begins and ends, and the deep field's two columns
## and weight - is read once per column before the rows are scanned, the rows
## stop where the last column's shade does, and the opacity of a (floor, deep)
## pair of steps is a table (pass 746). This is the same saving `DeepShade`
## already makes, and for the same reason: built a block at a time this was
## 230 of the 560 ms it took to load the gym.
func build_rects() -> Array:
	var out: Array = []
	if tops.is_empty():
		return out
	var g := DeepShade.GRAIN
	var bottom := _size.y * TILE
	var blocks := _size.x * TILE / g
	var covered := covered_from()
	var steps := DeepShade.LEVELS + 1
	# The opacity of every (floor step, deep step) pair, and 0 for no shade.
	var table := PackedFloat32Array()
	table.resize((LEVELS + 1) * steps)
	for level in LEVELS + 1:
		for deep in steps:
			var a := eased(alpha_for(level), DeepShade.alpha_for(deep))
			table[level * steps + deep] = a if a > 0.002 else 0.0
	# Per block column, held down the column: the rows its shade spans, the
	# floor top over its centre, and the deep field's west and east columns
	# with the weight between them (`DeepShade.field_at`'s x half).
	var col_from := PackedInt32Array()
	var col_to := PackedInt32Array()
	# In doubles, as the rule itself is worked out: a tie between two steps falls one way.
	var col_top := PackedFloat64Array()
	var col_ease := PackedFloat64Array()
	var col_west := PackedInt32Array()
	var col_east := PackedInt32Array()
	var col_tx := PackedFloat64Array()
	col_from.resize(blocks)
	col_to.resize(blocks)
	col_top.resize(blocks)
	col_ease.resize(blocks)
	col_west.resize(blocks)
	col_east.resize(blocks)
	col_tx.resize(blocks)
	var first := bottom
	var last := 0
	for bx in blocks:
		var px := bx * g
		var x := px / TILE
		col_from[bx] = bottom
		if tops[x] < 0:
			continue
		var west := _edge_top(x, -1)
		var east := _edge_top(x, 1)
		# The first block whose centre can be past the lit lip, and the first
		# the deep shade covers to the bottom.
		var from := maxi(0, int((minf(west, east) + FROM) * TILE) / g * g)
		var to := bottom if covered[x] < 0 else mini(bottom, covered[x] * TILE)
		if to <= from:
			continue
		var cx := px + g * 0.5
		col_from[bx] = from
		col_to[bx] = to
		col_top[bx] = lerpf(west, east, cx / TILE - x)
		col_ease[bx] = _ease_at(x, cx / TILE - x)
		var qx := cx / TILE - 0.5
		var x0 := floori(qx)
		col_tx[bx] = qx - x0
		col_west[bx] = clampi(x0, 0, _size.x - 1)
		col_east[bx] = clampi(x0 + 1, 0, _size.x - 1)
		first = mini(first, from)
		last = maxi(last, to)
	# `deep_alpha_at_pixel` is `DeepShade.MAX_ALPHA` times the field, and
	# `DeepShade.level_at` divides that back out again: the field's own steps.
	var has_deep := not _deep.is_empty()
	# Only the columns with a shade are scanned; `tail` ends the last one's run.
	var scan := PackedInt32Array()
	for bx in blocks:
		if col_from[bx] < bottom:
			scan.append(bx)
			if bx + 1 == blocks or col_from[bx + 1] >= bottom:
				scan.append(bx + 1)
	var y := first
	while y < last:
		var cy := y + g * 0.5
		var depth := cy / TILE
		var bay := DeepShade.dither_row(y / g)
		# `DeepShade.field_at`'s y half, held across the row.
		var qy := depth - 0.5
		var y0 := floori(qy)
		var ty := qy - y0
		var row_a := clampi(y0, 0, _size.y - 1) * _size.x
		var row_b := clampi(y0 + 1, 0, _size.y - 1) * _size.x
		# A run holds while both steps do, so the opacity over it is one value.
		var run_start := 0
		var run_key := 0
		var run_alpha := 0.0
		for bx in scan:
			var key := 0
			var alpha := 0.0
			if bx < blocks and y >= col_from[bx] and y < col_to[bx]:
				# `alpha_at_depth`, inlined: this runs for every block.
				var s := clampf((depth - col_top[bx] - FROM) / SPAN, 0.0, 1.0)
				var want := MAX_ALPHA * s * s * (3.0 - 2.0 * s) * col_ease[bx]
				if want > 0.0:
					var d := bay[bx & 3]
					var level := clampi(roundi(want / MAX_ALPHA * LEVELS + d), 0, LEVELS)
					if level > 0:
						var deep := 0
						if has_deep:
							var xa := col_west[bx]
							var xb := col_east[bx]
							var tx := col_tx[bx]
							var hi: float = _deep[row_a + xa]
							hi += (_deep[row_a + xb] - hi) * tx
							var lo: float = _deep[row_b + xa]
							lo += (_deep[row_b + xb] - lo) * tx
							var v := (hi + (lo - hi) * ty) * DeepShade.LEVELS
							if v > 0.0:
								deep = clampi(roundi(v + d), 0, DeepShade.LEVELS)
						var slot := level * steps + deep
						alpha = table[slot]
						if alpha > 0.0:
							key = slot + 1
			if key != run_key:
				if run_key > 0:
					out.append([Rect2(Vector2(run_start * g, y),
							Vector2((bx - run_start) * g, g)), run_alpha])
				run_start = bx
				run_key = key
				run_alpha = alpha
		y += g
	return out


## The opacity drawn at world pixel `px` (for tests): 0 where nothing is drawn.
func drawn_alpha_at_pixel(px: Vector2) -> float:
	for r: Array in _rects:
		if (r[0] as Rect2).has_point(px - position):
			return float(r[1])
	return 0.0


func rect_count() -> int:
	return _rects.size()


func _draw() -> void:
	for r: Array in _rects:
		draw_rect(r[0], Color(COLOR, r[1]))


## Per column, the row from which the deep shade holds every cell down to the
## bottom, in this column and its neighbours, at least as dark as the floor
## shade's full; -1 where it never does or there is no deep shade. Nothing is
## drawn from that row down: the deep shade has given the ground everything this
## one would, and the easing's own rounding would otherwise leave a sliver of a
## step over it (pass 746 names this; pass 681 is the rule).
func covered_from() -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(_size.x)
	out.fill(-1)
	if _deep.is_empty():
		return out
	var need := MAX_ALPHA / DeepShade.MAX_ALPHA - 0.001
	var from := PackedInt32Array()
	from.resize(_size.x)
	for x in _size.x:
		var y := _size.y
		while y > 0 and _deep[(y - 1) * _size.x + x] >= need:
			y -= 1
		from[x] = y
	for x in _size.x:
		var y := from[x]
		if x > 0:
			y = maxi(y, from[x - 1])
		if x < _size.x - 1:
			y = maxi(y, from[x + 1])
		# The field blends between cell centres: a cell further down is safe.
		if y < _size.y - 1:
			out[x] = y + 1
	return out
