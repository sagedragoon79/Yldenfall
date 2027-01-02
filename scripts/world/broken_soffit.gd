class_name BrokenSoffit
extends Node2D
## A ceiling is not a ruled line (design bible 12.223, pass 801). The top of the
## ground has had its mounds and drapes since pass 627 (`TopLip`), but every
## underside still ended on the tile grid: a flat roof was one straight edge the
## width of the room, and six grades running called the rooms boxes. Pieces of
## the zone's own wall now overlap that edge and hang below it:
##
## - **Large pieces.** Two to seven tiles wide, never two of a size side by side,
##   with bare edge between them. Each starts inside the ceiling's last course.
## - **Corners.** Where a roof meets a wall, rubble or root fills the angle.
## - **Material.** Laid stone breaks along its courses, brick by brick (`COURSES`);
##   bark, earth and crystal break ragged.
## - **Headroom.** A piece is only dressing, so it hangs where no head reaches:
##   its depth follows the open air under it (`depth_cap`).
## - **Diagonals.** A vault's haunches (12.78) ran at 45 degrees for up to twelve tiles
##   without a break. Laid stone now comes down them in corbels, level steps of one
##   to five courses; bark, earth and crystal come down in burls (12.225, pass 803).
##
## Drawn from the zone's own atlas, in shadow as the soffit is (12.102). Built once
## per room load as two meshes: what hangs in the air lies under every actor, and
## what overlaps the ceiling lies over its shades (`root`). No cost per frame.

const TILE := 16
const DENSITY := TilesetFactory.DENSITY
## The zones that take it. Hearthroot's vaults are kept whole by the people under
## them, and the Trials and the gym are bare blocks.
const ZONES: Array[String] = ["heartwood", "boughs", "haar", "sunken", "vorrhallow", "evercrown", "spires", "tower"]
## Laid stone: [courses to a tile, a block's width in world px].
const COURSES := {"sunken": [2, 16], "vorrhallow": [2, 16], "spires": [3, 12], "tower": [2, 16]}

## The deepest a piece hangs, world px, by the open cells under the edge.
const VAST := 40
const DEEP := 24
const MIDDLING := 10
const SHALLOW := 5
const VAST_ROOM := 14
const DEEP_ROOM := 11
const MIDDLING_ROOM := 8
## The deepest a piece hangs from a ledge one cell thick.
const LEDGE := 7
## A piece's width and the bare edge between two, world px.
const WIDE := Vector2i(30, 112)
const GAP := Vector2i(14, 76)
## A corner's reach along the roof, world px.
const CORNER := Vector2i(26, 58)
## How far up into the ceiling a piece starts, world px.
const ROOT := Vector2i(4, 11)
## The narrowest tooth of a laid wall, world px.
const NARROW := 7
## The least run of edge that takes a piece, world px.
const LEAST_RUN := 40
## How fast a ragged piece deepens away from a place nothing hangs in: world px down for each px along.
const CLEAR_SLOPE := 0.9

const LINE := Color(0.07, 0.06, 0.08)
const LIT := 0.86
const TOP := 0.62
const LOW := 0.44

## The least haunches in a row that are broken: a shorter one is already a step.
const LEAST_HAUNCHES := 3
## A burl's width on a diagonal and the edge between two, world px along the roof.
const BURL := Vector2i(22, 72)
const BURL_GAP := Vector2i(4, 22)
## How far a ragged diagonal frays between its burls, world px.
const FRAY := 3
## A corbel's height in world px, small and large by turns.
const SMALL_CORBEL := Vector2i(8, 20)
const LARGE_CORBEL := Vector2i(32, 40)

## Runs of edge: [first column, base y of each column, depth of each column].
var runs: Array = []
## The broken diagonals, in the same form.
var diagonals: Array = []
var root: Node2D
var _mesh: ArrayMesh
var _root_mesh: ArrayMesh
var _tex: Texture2D
## Whether `_tex` is the zone's wall drawing (12.227), whose stones run on into the pieces.
var _walled := false
var _quads := 0
var _grown := false


static func breaks_in(zone: String) -> bool:
	return zone in ZONES


static func _hash(a: int, b: int, c: int) -> float:
	var h := (a * 73856093) ^ (b * 19349663) ^ (c * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0xffff) / 65536.0


static func _between(range_px: Vector2i, roll: float) -> int:
	return range_px.x + int(roll * (range_px.y - range_px.x + 1))


## How deep a piece may hang with `room` open cells under the edge. The hero stands
## three cells tall and jumps about four, so the deep ones are out of a plain leap's way.
static func depth_cap(room: int) -> int:
	if room >= VAST_ROOM:
		return VAST
	if room >= DEEP_ROOM:
		return DEEP
	return MIDDLING if room >= MIDDLING_ROOM else SHALLOW


## The undersides, as runs of joined columns: [first column, bases, caps, west wall,
## east wall]. `solids` is the ground, `haunches` its ceiling slopes (cell -> true for a west one),
## `slopes` the other half-open cells, `bare` the open cells nothing hangs in.
static func edge_runs(solids: Dictionary, haunches: Dictionary, slopes: Dictionary, bare: Dictionary, stops: Dictionary, size: Vector2i) -> Array:
	var out: Array = []
	for y in size.y:
		var x := 0
		while x < size.x:
			if not _is_edge(solids, haunches, slopes, size, Vector2i(x, y)):
				x += 1
				continue
			var first := x
			var bases := PackedInt32Array()
			var caps := PackedInt32Array()
			while x < size.x and _is_edge(solids, haunches, slopes, size, Vector2i(x, y)):
				var room := 0
				var below := Vector2i(x, y + 1)
				while below.y < size.y and not solids.has(below) and not stops.has(below):
					room += 1
					below.y += 1
				var cap := 0 if bare.has(Vector2i(x, y + 1)) else depth_cap(room)
				if not solids.has(Vector2i(x, y - 1)) and y > 0:
					cap = mini(cap, LEDGE)
				for i in TILE:
					bases.append((y + 1) * TILE)
					caps.append(cap)
				x += 1
			var under := y + 1
			out.append([first * TILE, bases, caps,
				_wall(solids, haunches, slopes, Vector2i(first - 1, under)),
				_wall(solids, haunches, slopes, Vector2i(x, under))])
	return out


static func _is_edge(solids: Dictionary, haunches: Dictionary, slopes: Dictionary, size: Vector2i, cell: Vector2i) -> bool:
	return _wall(solids, haunches, slopes, cell) and cell.y + 1 < size.y and not solids.has(cell + Vector2i.DOWN)


static func _wall(solids: Dictionary, haunches: Dictionary, slopes: Dictionary, cell: Vector2i) -> bool:
	return solids.has(cell) and not haunches.has(cell) and not slopes.has(cell)


## The long diagonals of the ceiling: [first column, base y of each column, caps, true
## for a run that climbs to the east (a west wall's)].
static func haunch_runs(solids: Dictionary, haunches: Dictionary, bare: Dictionary, stops: Dictionary, size: Vector2i) -> Array:
	var out: Array = []
	for cell: Vector2i in haunches:
		var west: bool = haunches[cell]
		var step := Vector2i(1, -1) if west else Vector2i(1, 1)
		if haunches.get(cell - step) == west:
			continue
		var bases := PackedInt32Array()
		var caps := PackedInt32Array()
		var at := cell
		while haunches.get(at) == west:
			var room := 0
			var below := at + Vector2i.DOWN
			while below.y < size.y and not solids.has(below) and not haunches.has(below) and not stops.has(below):
				room += 1
				below.y += 1
			var cap := 0 if room == 0 or bare.has(at + Vector2i.DOWN) else depth_cap(room)
			for i in TILE:
				bases.append(at.y * TILE + (TILE - i if west else i + 1))
				caps.append(cap)
			at += step
		if bases.size() >= LEAST_HAUNCHES * TILE:
			out.append([cell.x * TILE, bases, caps, west])
	return out


## A diagonal of laid stone comes down in corbels. Each is a level step on a course of the
## wall, one to five courses high, and its open face steps back course by course: so
## the line climbs by uneven stairs of whole blocks. World px, one a column.
static func corbels(laid: Array, first: int, bases: PackedInt32Array, caps: PackedInt32Array, climbs_east: bool, seed_value: int) -> PackedInt32Array:
	var n := bases.size()
	var out := PackedInt32Array()
	out.resize(n)
	var high := float(TILE) / int(laid[0])
	var half: int = int(laid[1]) / 2
	var s := first * 31 + bases[0] * 7 + seed_value % 9973
	var big := _hash(s, 5, 1) > 0.5
	var k := 0
	var i := 0
	# From the low end up, whichever way the run climbs.
	while i < n:
		var at := i if climbs_east else n - 1 - i
		var line := floori(bases[at] / high)
		# A step starts where the diagonal crosses a course.
		if roundi(line * high) != bases[at]:
			i += 1
			continue
		var tall := _between(LARGE_CORBEL if big else SMALL_CORBEL, _hash(s, k, 6))
		var courses := maxi(1, roundi(tall / high))
		while courses > 0:
			var most := roundi(courses * high)
			var least := VAST
			for j in range(i, mini(i + most, n)):
				least = mini(least, caps[j if climbs_east else n - 1 - j])
			if most <= least:
				break
			courses -= 1
		if courses == 0:
			i += roundi(high)
			continue
		var wide := mini(roundi(courses * high), n - i)
		# The open face stands sheer but for a course in three, which stops half a block short.
		var ends := PackedInt32Array()
		var end := wide
		for c in courses:
			ends.append(end)
			end -= half if _hash(s, k * 16 + c, 7) < 0.34 and end - half >= half * 2 else 0
		# A large one has lost a block from its foot.
		var gone := -1
		if courses >= 3 and ends[-1] >= half * 4 and _hash(s, k, 8) < 0.6:
			gone = half * (1 + int(_hash(s, k, 9) * (ends[-1] / half - 2)))
		for j in wide:
			var x := i + j if climbs_east else n - 1 - i - j
			for c in courses:
				var foot := roundi((line - courses + c + 1) * high)
				if j < ends[c] and foot > bases[x] and not (c == courses - 1 and gone >= 0 and j >= gone and j < gone + half):
					out[x] = foot - bases[x]
		i += wide
		big = not big
		k += 1
	return out


## A diagonal of bark, earth or crystal: burls by turns large and small, and a frayed edge between.
static func burls(zone: String, first: int, bases: PackedInt32Array, caps: PackedInt32Array, seed_value: int) -> PackedInt32Array:
	var share := profile(first, bases[0], caps, false, false, seed_value, BURL, BURL_GAP)
	var out := broken(zone, first, bases, caps, share)
	for i in out.size():
		var fray := int(_hash((first + i) / 3, bases[0], 23) * (FRAY + 1))
		out[i] = maxi(out[i], mini(fray, caps[i]))
	return out


## The share of its cap each column of a run hangs, before the material breaks it: 0 on bare edge.
static func profile(first: int, row: int, caps: PackedInt32Array, west: bool, east: bool, seed_value: int, sizes := WIDE, gaps := GAP) -> PackedFloat32Array:
	var n := caps.size()
	var out := PackedFloat32Array()
	out.resize(n)
	if n < LEAST_RUN:
		return out
	var s := first * 31 + row * 7 + seed_value % 9973
	var from := 0
	var to := n
	if west:
		var reach := mini(_between(CORNER, _hash(s, 1, 1)), n / 3)
		for i in reach:
			out[i] = (0.7 + 0.3 * _hash(s, 1, 2)) * pow(1.0 - float(i) / reach, 0.8)
		from = reach
	if east:
		var reach := mini(_between(CORNER, _hash(s, 2, 1)), n / 3)
		for i in reach:
			out[n - 1 - i] = (0.7 + 0.3 * _hash(s, 2, 2)) * pow(1.0 - float(i) / reach, 0.8)
		to = n - reach
	var at := from + _between(gaps, _hash(s, 3, 0)) / (1 if west else 2)
	var k := 0
	var big := _hash(s, 3, 1) > 0.5
	while at < to - sizes.x / 2:
		# Large and small by turns, so no two of a size stand side by side.
		var half := (sizes.x + sizes.y) / 2
		var span := Vector2i(half, sizes.y) if big else Vector2i(sizes.x, half - 16)
		var wide := mini(_between(span, _hash(s, k, 4)), to - at)
		var deep := (0.62 + 0.38 * _hash(s, k, 5)) * (1.0 if big else 0.55)
		# A slab with its low point off its middle, and a second, shorter tooth.
		var peak := 0.25 + 0.5 * _hash(s, k, 6)
		var tooth := 0.15 + 0.7 * _hash(s, k, 7)
		for i in wide:
			var u := (i + 0.5) / wide
			var d := minf(1.0, (u / peak if u < peak else (1.0 - u) / (1.0 - peak)) * 1.7)
			d *= 0.62 + 0.38 * maxf(0.0, 1.0 - absf(u - tooth) * 4.0)
			out[at + i] = maxf(out[at + i], d * deep)
		at += wide + _between(gaps, _hash(s, k, 8))
		big = not big
		k += 1
	return out


## The run's depths in the zone's own break: blocks fallen from a laid wall, or a
## ragged edge. World px, one a column, never over the column's cap.
static func broken(zone: String, first: int, bases: PackedInt32Array, caps: PackedInt32Array, share: PackedFloat32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(share.size())
	var laid: Array = COURSES.get(zone, [])
	var clear := BrokenSoffit.from_bare(caps) if laid.is_empty() else PackedInt32Array()
	for i in share.size():
		if share[i] <= 0.0:
			continue
		var x := first + i
		if laid.is_empty():
			# Ragged: two or three columns to a splinter, and the odd one longer.
			var splinter := _hash(x / 3, bases[i], 21)
			var d := share[i] * caps[i] * (0.72 + 0.28 * splinter) + (3.0 if splinter > 0.86 else 0.0)
			# It thins out toward a place nothing hangs in, where it was cut off square (12.308).
			out[i] = mini(mini(int(d), caps[i]), int(clear[i] * (CLEAR_SLOPE + 0.5 * splinter)))
			continue
		out[i] = _courses(laid, x, i, bases[i], caps, share)
	return out if laid.is_empty() else _settled(out, first)


## How far each column is from the nearest one nothing hangs in, world px.
static func from_bare(caps: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(caps.size())
	var far := 9999
	for i in caps.size():
		far = 0 if caps[i] <= 0 else far + 1
		out[i] = far
	far = 9999
	for i in range(caps.size() - 1, -1, -1):
		far = 0 if caps[i] <= 0 else far + 1
		out[i] = mini(out[i], far)
	return out


## No splinter of a block hangs alone: a tooth narrower than `NARROW` falls to its
## deeper neighbour, and a block's foot loses its corners.
static func _settled(depths: PackedInt32Array, first: int) -> PackedInt32Array:
	var out := depths.duplicate()
	var n := out.size()
	for pass_number in 4:
		var i := 0
		while i < n:
			var j := i
			while j < n and out[j] == out[i]:
				j += 1
			var west := out[i - 1] if i > 0 else 0
			var east := out[j] if j < n else 0
			if j - i < NARROW and out[i] > maxi(west, east):
				for k in range(i, j):
					out[k] = maxi(west, east)
			i = j
	var cut := out.duplicate()
	for i in n:
		for side: int in [-1, 1]:
			for step in [1, 2]:
				var k: int = i + side * step
				if k >= 0 and k < n and out[k] < out[i]:
					var chip: int = int(_hash(first + (i if step == 1 else i + side), out[i], 43 + side) * 4.0) - step + 1
					cut[i] = mini(cut[i], maxi(out[k], out[i] - maxi(0, chip)))
					break
	return cut


## How far the blocks still hold in one column of a laid wall. Each course is cut in
## halves of a block, its joints half a block off the course above, and each half has
## its own hold: so the break climbs and falls by uneven steps and not as a battlement.
static func _courses(laid: Array, x: int, i: int, base: int, caps: PackedInt32Array, share: PackedFloat32Array) -> int:
	var high := float(TILE) / int(laid[0])
	var wide: int = laid[1]
	var depth := 0
	var course := 0
	while true:
		var foot := roundi((course + 1) * high)
		if foot > caps[i]:
			break
		var shift := wide / 2 if course % 2 == 1 else 0
		var block := floori(float(x + shift) / wide)
		var into := x + shift - block * wide
		# Two blocks in five have lost a half.
		var split := _hash(block, base + course, 41) < 0.4
		var piece := block * 2 + (1 if split and into >= wide / 2 else 0)
		var from := block * wide - shift + (wide / 2 if split and into >= wide / 2 else 0)
		var across := wide / 2 if split else wide
		var mid := clampi(from + across / 2 - (x - i), 0, share.size() - 1)
		var hold := 0.2 + 0.6 * _hash(piece, base + course, 42)
		if share[mid] * caps[mid] < (course + hold) * high:
			break
		depth = foot
		course += 1
	return depth


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## `bare` is the open cells nothing hangs in, and `stops` the planks a body can stand on.
func setup(zone: String, solids: Dictionary, haunches: Dictionary, slopes: Dictionary, bare: Dictionary, stops: Dictionary, size: Vector2i, seed_value: int) -> void:
	runs.clear()
	diagonals.clear()
	_mesh = null
	_root_mesh = null
	_quads = 0
	if BrokenSoffit.breaks_in(zone):
		_walled = StoneWall.stands_in(zone)
		_grown = zone in StoneWall.GROWN
		_tex = load(StoneWall.path(zone)) if _walled else TilesetFactory._atlas(zone)
		var hang := [PackedVector2Array(), PackedVector2Array(), PackedColorArray()]
		var over := [PackedVector2Array(), PackedVector2Array(), PackedColorArray()]
		for run: Array in BrokenSoffit.edge_runs(solids, haunches, slopes, bare, stops, size):
			var bases: PackedInt32Array = run[1]
			var share := BrokenSoffit.profile(run[0], bases[0], run[2], run[3], run[4], seed_value)
			var depths := BrokenSoffit.broken(zone, run[0], bases, run[2], share)
			runs.append([run[0], bases, depths])
			_build(run[0], bases, depths, COURSES.has(zone), hang, over)
		for run: Array in BrokenSoffit.haunch_runs(solids, haunches, bare, stops, size):
			var laid: Array = COURSES.get(zone, [])
			var depths := BrokenSoffit.burls(zone, run[0], run[1], run[2], seed_value) if laid.is_empty() \
				else BrokenSoffit.corbels(laid, run[0], run[1], run[2], run[3], seed_value)
			diagonals.append([run[0], run[1], depths])
			_build(run[0], run[1], depths, not laid.is_empty(), hang, over)
		_mesh = _mesh_of(hang)
		_root_mesh = _mesh_of(over)
	queue_redraw()
	if root != null:
		root.queue_redraw()


## The part that overlaps the ceiling, for the room to lay over the ceiling's shades.
func make_root() -> Node2D:
	root = Node2D.new()
	root.name = "BrokenSoffitRoot"
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.draw.connect(func() -> void:
		if _root_mesh != null:
			root.draw_mesh(_root_mesh, _tex))
	return root


func _build(first: int, bases: PackedInt32Array, depths: PackedInt32Array, laid: bool, hang: Array, over: Array) -> void:
	var n := depths.size()
	for i in n:
		var d := depths[i]
		if d <= 0:
			continue
		var x := first + i
		var y := bases[i]
		# Its neighbours' feet, from this column's base: on a diagonal the bases differ.
		var west := bases[i - 1] + depths[i - 1] - y if i > 0 else d
		var east := bases[i + 1] + depths[i + 1] - y if i < n - 1 else d
		# How far up into the ceiling it starts: a block's height, or a ragged edge.
		var up := _between(ROOT, _hash(x / (8 if laid else 3), y, 31))
		if d <= SHALLOW and bases[0] == bases[n - 1]:
			up = 2
		if _walled and bases[0] != bases[n - 1]:
			# A corbel is one with the wall behind it: the haunch's soffit runs behind it unseen.
			up = StoneWall.SOFFIT + 2
		if _grown:
			# Bark hangs from the bark over it: its root thins out into the ceiling's shade.
			up = 12
			_span(over, x, y - up, y, TOP, 0.0)
		else:
			_span(over, x, y - up, y, TOP)
		# The side that faces the key light, up and to the left (12.3).
		# On a grown wall's quiet face that came out as stripes, column by column, so a piece
		# there hangs in one shade (12.250).
		var body := LIT if west < d and i > 0 and not laid and not _grown else TOP
		var half := d - maxi(2, d / 3)
		_span(hang, x, y, y + half, body)
		_span(hang, x, y + half, y + d - 1, LOW)
		_span(hang, x, y + d - 1, y + d, 0.0)
		# A step's side is a dark line, from its neighbour's foot to its own.
		for side: int in [west, east]:
			if side < d - 1:
				_span(hang, x, y + maxi(side, 0), y + d - 1, 0.0)


## One column of the zone's wall, `from` to `to` in world px, at `tone` of its light (0: the outline).
## `fade` is its opacity at the top; it is whole at its foot.
func _span(into: Array, x: int, from: int, to: int, tone: float, fade := 1.0) -> void:
	var color := Color(tone, tone, tone) if tone > 0.0 else LINE
	var verts: PackedVector2Array = into[0]
	var uvs: PackedVector2Array = into[1]
	var cols: PackedColorArray = into[2]
	var sheet := _tex.get_size()
	var y := from
	while y < to:
		var cell := Vector2i(floori(float(x) / TILE), floori(float(y) / TILE))
		var stop := mini(to, (cell.y + 1) * TILE)
		var k := TilesetFactory.scatter(cell) % TilesetFactory.FULL_VARIANTS.size()
		var at := StoneWall.spot(Vector2i(x, y)) if _walled \
			else (TilesetFactory.FULL_VARIANTS[k] * TILE + Vector2i(x, y) - cell * TILE) * DENSITY
		var uv := Rect2(Vector2(at) / sheet, Vector2(1, stop - y) * DENSITY / sheet)
		var r := Rect2(x, y, 1, stop - y)
		for corner: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
			verts.append(r.position + r.size * corner)
			uvs.append(uv.position + uv.size * corner)
			cols.append(color if fade == 1.0 else Color(color, lerpf(fade, 1.0, (r.position.y + r.size.y * corner.y - from) / (to - from))))
		_quads += 1
		y = stop
	into[0] = verts
	into[1] = uvs
	into[2] = cols


static func _mesh_of(from: Array) -> ArrayMesh:
	if (from[0] as PackedVector2Array).is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = from[0]
	arrays[Mesh.ARRAY_TEX_UV] = from[1]
	arrays[Mesh.ARRAY_COLOR] = from[2]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## How far the edge at row `row` hangs at world x `x`, in world px (0: bare edge).
func depth_at(x: int, row: int) -> int:
	for run: Array in runs:
		var i: int = x - int(run[0])
		if i >= 0 and i < (run[2] as PackedInt32Array).size() and int(run[1][i]) == (row + 1) * TILE:
			return run[2][i]
	return 0


func quad_count() -> int:
	return _quads


func _draw() -> void:
	if _mesh != null:
		draw_mesh(_mesh, _tex)
