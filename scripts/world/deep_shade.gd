class_name DeepShade
extends Node2D
## Solid mass falls off into darkness away from the walkable edge (design bible
## 12.38, pass 547). The tilesets have three depths of ground tile (the lit edge,
## one step in, and the interior), so every cell three or more tiles from open
## air drew the same interior tile: a big off-room mass read as one flat cobble
## field with its studs repeating to the frame. Now the interior sinks into
## shadow the deeper it lies, so the lit rock hugs the rooms and the rest of the
## mass reads as depth:
##
## - each solid cell's distance to the nearest open cell (8-way, in tiles) gives
##   a darkness, nothing within `START` tiles, near-black by `START + SPAN`;
## - the field is blended between cell centres, then quantised to `LEVELS`
##   steps with a 4 x 4 ordered dither in `GRAIN`-pixel blocks, so the falloff is
##   pixelled steps, never a smooth gradient or a hard ring;
## - the room's outer boundary counts as solid, so the mass past the frame sinks
##   too.
##
## It draws over the tiles and `EdgeShade`, under the actors, once per room load
## (and again when a guardian tears the floor), with no per-frame cost. Secret
## cells are left out of the main shade and drawn by a second shade parented to
## the secret layer, so it fades with the fake wall and a hidden room is never
## left dark once found.
##
## What the deep holds (design bible 12.123, pass 647): the deepest mass is not
## left a flat near-black. The pass 645 grade read the grub burrows' upper mass
## as "dead voids". Over the full shade each zone's buried matter shows faintly:
## roots in the woods and the marsh, seams of glass in the two crystal halls,
## broken bedding in the stone zones. They are pieces painted at the hero's grain
## (`tools/art/deepgen.py`, assets/tiles/<zone>_deep.png; bible 12.229, pass 807;
## they were strokes of 2-pixel blocks, four times as coarse as he is), stamped a
## tile at a time and faded by the shade's field, so they show only where the shade
## is at or near full and the lit rock round a room is never touched.

const TILE := 16
## Near-black with the same faint cool bias as `EdgeShade`.
const COLOR := Color(0.0, 0.0, 0.02)
## Distance in tiles where the falloff begins: the tilesets' own interior tile
## starts at 3, so the lit edge and the step in are never touched.
const START := 2.5
## Tiles from START to full darkness.
const SPAN := 4.0
## Opacity at full darkness: a trace of the rock still shows at the very back.
const MAX_ALPHA := 0.86
## Quantised steps of darkness.
const LEVELS := 5
## Dither block size, world px.
const GRAIN := 2

## The zones whose lit rock reaches unevenly into the dark (design bible 12.238, pass 816).
const UNEVEN: Array[String] = ["heartwood", "boughs", "haar", "sunken", "vorrhallow", "evercrown", "spires", "tower"]
## The most tiles the light reaches past where it did, and the width of one swell of it.
const REACH := 4.5
const SWELL := 17.0
## A swell never lifts a cell past this depth: the brightest stone stays at the edge.
const SWELL_FLOOR := 2.0
## Rows over the room's foot in which the swells die away: the ground is the floor shade's.
const FOOT := 5.0

const _BAYER := [
	[0, 8, 2, 10],
	[12, 4, 14, 6],
	[3, 11, 1, 9],
	[15, 7, 13, 5],
]

static var _swell: FastNoiseLite

const PLATE_SHADER := preload("res://shaders/plate_shade.gdshader")
## The shade itself where it falls by plates of bark; the rects draw it elsewhere.
var _plates: Node2D

## The room cell at the grid's corner, and whether the lit rock reaches unevenly.
var origin := Vector2i.ZERO
var uneven := false
## The row under the room's last, where the swells have died away.
var foot := 1 << 30
var _solids: Dictionary
var _size: Vector2i
var _only: Dictionary
var _skip: Dictionary
var _field: PackedFloat32Array
## The rects to fill, built once per setup: [Rect2, alpha] pairs.
var _rects: Array = []
var _zone := ""
var _seed := 0
## The deep's forms, built once per setup and drawn over the shade: one quad for each
## tile a piece shows in, [where, in world px; which texels; the most its corners show].
var _motif: Array = []
var _motif_tex: Texture2D
var _points := PackedVector2Array()
var _uvs := PackedVector2Array()
var _fades := PackedColorArray()
## Whether the ground under a floor stops at the floor shade's full darkness (pass 681).
var _floors := false
## The box each piece is stamped in.
var _strokes: Array[Rect2] = []

## The forms each zone's deep mass holds.
const MOTIF := {
	"heartwood": "roots", "boughs": "roots", "haar": "roots",
	"evercrown": "veins", "vorrhallow": "veins",
	"tower": "strata", "trials": "strata", "hearthroot": "strata", "spires": "strata", "sunken": "strata",
}
## The sheet's pieces, and one piece's cell in world px, by kind (`deepgen.CELL`).
const FORMS := 5
const CELLS := {"roots": Vector2i(96, 224), "veins": Vector2i(144, 128), "strata": Vector2i(176, 48)}
## A form is drawn only where the shade's field is at least this (full is 1).
const MOTIF_FROM := 0.8
## Deep cells per form.
const MOTIF_CELLS := 6
## The most forms one room builds: the rooms with the most deep mass (the
## Trials, the Proving Scar) load closest to the 500 ms budget (bible 14).
const MOTIF_MAX := 60
## Roots hang one to so many columns of deep mass.
const ROOT_SPACING := 3


## Reads the room's solid cells (`solids`) over the `size` tile grid. When
## `only` is not empty, only those cells are shaded; cells in `skip` never are.
## `zone` picks the forms the deepest mass holds (none for a zone not in MOTIF);
## `motif_seed` makes them the room's own. With `floors`, the ground under a
## floor (`FloorShade.floor_tops`) sinks no darker than the floor shade's full.
func setup(solids: Dictionary, size: Vector2i, only := {}, skip := {}, zone := "", motif_seed := 0, floors := false) -> void:
	_floors = floors
	_solids = solids
	_size = size
	_only = only
	_skip = skip
	_zone = zone
	_seed = motif_seed
	rebuild()


## Recomputes the field and the rects (after the solid cells change).
func rebuild() -> void:
	_field = darkness_field(_solids, _size, origin, uneven, _seed, foot, not plated(_zone))
	if _floors:
		cap_under_floors(_field, _size, FloorShade.floor_tops(_solids, _size))
	if plated(_zone):
		_rects.clear()
		_lay_plates()
	else:
		_rects = build_rects(_field, _size, _only, _skip)
	_build_motif()
	queue_redraw()


## The darkness field (0..1 per cell, row major), unquantised: `FloorShade`
## eases off it so the two never stack (pass 681).
func field() -> PackedFloat32Array:
	return _field


## The distance in tiles from each cell to the nearest open cell, 8-way, row
## major. Open cells are 0; the room's outside counts as solid and is never a
## source, so a room with no open cell is all `INF`.
## Two sweeps, down and back up, each cell a step past the nearest of the four
## neighbours already swept: the same distances a search outward from the open
## cells finds, in a fraction of the time (pass 787).
static func distance_field(solids: Dictionary, size: Vector2i) -> PackedInt32Array:
	const FAR := 1 << 30
	var w := size.x
	var n := w * size.y
	var dist := PackedInt32Array()
	dist.resize(n)
	for c: Vector2i in solids:
		if c.x >= 0 and c.y >= 0 and c.x < w and c.y < size.y:
			dist[c.y * w + c.x] = FAR
	for i in n:
		if dist[i] == 0:
			continue
		var x := i % w
		var d := FAR
		if x > 0:
			d = dist[i - 1]
		if i >= w:
			d = mini(d, dist[i - w])
			if x > 0:
				d = mini(d, dist[i - w - 1])
			if x < w - 1:
				d = mini(d, dist[i - w + 1])
		dist[i] = mini(FAR, d + 1)
	for i in range(n - 1, -1, -1):
		if dist[i] == 0:
			continue
		var x := i % w
		var d := dist[i] - 1
		if x < w - 1:
			d = mini(d, dist[i + 1])
		if i < n - w:
			d = mini(d, dist[i + w])
			if x > 0:
				d = mini(d, dist[i + w - 1])
			if x < w - 1:
				d = mini(d, dist[i + w + 1])
		dist[i] = d + 1
	return dist


## Darkness 0..1 per cell from its distance to open air.
static func darkness_for(distance: float) -> float:
	return clampf((distance - START) / SPAN, 0.0, 1.0)


## How deep a cell `distance` tiles from open air is drawn (design bible 12.238). Every
## tone of a wall followed its edge at one distance, so each room had a lit border of one
## width, like a picture frame. The lit rock now swells into the dark by up to `REACH`
## tiles and draws back again, on a slow noise. The two cells at the edge stay as they were,
## nothing is drawn deeper than it lies, and the steps are halves, so the shade's patterns
## repeat. `foot` is the row under the room's last: there is no swell there or below.
static func drawn_depth(distance: int, cell: Vector2i, room_seed: int, foot: int) -> float:
	if distance <= 2 or cell.y >= foot:
		return float(distance)
	if _swell == null:
		_swell = FastNoiseLite.new()
		_swell.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_swell.frequency = 1.0 / SWELL
		_swell.fractal_octaves = 2
		_swell.fractal_gain = 0.4
	var at := cell + Vector2i(room_seed & 1023, (room_seed >> 10) & 1023)
	var swell := smoothstep(-0.2, 0.5, _swell.get_noise_2d(at.x, at.y)) * minf(1.0, (foot - cell.y) / FOOT)
	return maxf(SWELL_FLOOR, distance - snappedf(REACH * swell, 0.5))


static func darkness_field(solids: Dictionary, size: Vector2i, from := Vector2i.ZERO, swells := false, room_seed := 0, foot := 1 << 30, holds := true) -> PackedFloat32Array:
	var dist := distance_field(solids, size)
	var f := PackedFloat32Array()
	f.resize(dist.size())
	for i in dist.size():
		if swells and dist[i] > START:
			var cell := from + Vector2i(i % size.x, i / size.x)
			f[i] = darkness_for(drawn_depth(dist[i], cell, room_seed, foot))
			if holds and cell.y < 0:
				# Past the room's top the soffit's shade (12.102) has ended: a swell there is no
				# lighter than the hanging mass under it. (Behind bark that shade runs on up, 12.243.)
				f[i] = maxf(f[i], SoffitShade.HOLD * SoffitShade.MAX_ALPHA / MAX_ALPHA)
		else:
			f[i] = darkness_for(dist[i])
	return f


## Under a floor the ground is the frame's foreground, cut by the screen's
## edge, not mass deep in the world (pass 681). The pass 680 grade read a heavy
## dark ellipse under the Source Hall's floor: eight tiles of ground under the
## walking line sank radially from the pool and the floor into a near-black
## blob, with the floor shade's band laid over it. Now each cell at or under a
## floor's top (`tops`, -1 for none) is held at the floor shade's full darkness,
## so `FloorShade` grades that ground by its depth under the walking line and
## the two read as one fall into shadow. Walls and hanging mass are untouched.
static func cap_under_floors(field: PackedFloat32Array, size: Vector2i, tops: PackedInt32Array) -> void:
	var cap := FloorShade.MAX_ALPHA / MAX_ALPHA
	for x in mini(size.x, tops.size()):
		if tops[x] < 0:
			continue
		for y in range(tops[x], size.y):
			var i := y * size.x + x
			field[i] = minf(field[i], cap)


## The field blended between cell centres at `p`, in tiles (a cell's centre is
## at its index + 0.5). Off the grid it holds the edge value.
static func field_at(field: PackedFloat32Array, size: Vector2i, p: Vector2) -> float:
	var q := p - Vector2(0.5, 0.5)
	var x0 := floori(q.x)
	var y0 := floori(q.y)
	var tx := q.x - x0
	var ty := q.y - y0
	var a := _cell(field, size, x0, y0)
	var b := _cell(field, size, x0 + 1, y0)
	var c := _cell(field, size, x0, y0 + 1)
	var d := _cell(field, size, x0 + 1, y0 + 1)
	return lerpf(lerpf(a, b, tx), lerpf(c, d, tx), ty)


static func _cell(field: PackedFloat32Array, size: Vector2i, x: int, y: int) -> float:
	return field[clampi(y, 0, size.y - 1) * size.x + clampi(x, 0, size.x - 1)]


## The dither threshold at block `b`, -0.5..0.5.
static func dither(b: Vector2i) -> float:
	return (float(_BAYER[posmod(b.y, 4)][posmod(b.x, 4)]) + 0.5) / 16.0 - 0.5


## The four thresholds of block row `by`, west to east, so a scan over a row
## reads them once instead of calling `dither` at every block (pass 746). The
## threshold at block `b` is `dither_row(b.y)[posmod(b.x, 4)]`.
static func dither_row(by: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(4)
	for i in 4:
		out[i] = (float(_BAYER[posmod(by, 4)][i]) + 0.5) / 16.0 - 0.5
	return out


## The quantised step 0..LEVELS of darkness `v` at block `b`.
static func level_at(v: float, b: Vector2i) -> int:
	if v <= 0.0:
		return 0
	return clampi(roundi(v * LEVELS + dither(b)), 0, LEVELS)


## The opacity of step `level`.
static func alpha_for(level: int) -> float:
	return MAX_ALPHA * float(level) / LEVELS


## The rects that paint the shade: whole cells where the step is the same over
## the cell, otherwise runs of `GRAIN`-pixel blocks along each row. Each cell
## samples the field as field_at does, from the 3x3 cells round it, read once per
## cell (a room's fill past its edges made this the cost of loading it).
static func build_rects(field: PackedFloat32Array, size: Vector2i, only := {}, skip := {}) -> Array:
	var out: Array = []
	var per := TILE / GRAIN
	var thresholds := PackedFloat32Array()
	for row: Array in _BAYER:
		for b: int in row:
			thresholds.append((float(b) + 0.5) / 16.0 - 0.5)
	# Where each block's centre falls between cell centres, as field_at finds it:
	# the near cell (0 the one before, 1 this one) and how far toward the next.
	var at := PackedInt32Array()
	var t := PackedFloat32Array()
	for b in per:
		var q := (Vector2(b, b) + Vector2(0.5, 0.5)) * GRAIN / TILE - Vector2(0.5, 0.5)
		at.append(floori(q.x) + 1)
		t.append(q.x - floori(q.x))
	var near := PackedFloat32Array()
	near.resize(9)
	# A cell's runs, [from, size, opacity], by the nine values that make them.
	# The dither repeats with every cell and the field takes few values, so most
	# cells repeat a pattern already worked out (pass 798).
	assert(per % 4 == 0)
	var patterns := {}
	# A cell's blend along x, for each block column of the three rows round it: a
	# block then blends once, down, not three times.
	var across := PackedFloat64Array()
	across.resize(3 * per)
	for y in size.y:
		var up := maxi(y - 1, 0) * size.x
		var mid := y * size.x
		var down := mini(y + 1, size.y - 1) * size.x
		for x in size.x:
			var west := maxi(x - 1, 0)
			var east := mini(x + 1, size.x - 1)
			near[0] = field[up + west]
			near[1] = field[up + x]
			near[2] = field[up + east]
			near[3] = field[mid + west]
			near[4] = field[mid + x]
			near[5] = field[mid + east]
			near[6] = field[down + west]
			near[7] = field[down + x]
			near[8] = field[down + east]
			# Open air, and ground too near it to darken: most of a room.
			if near[4] <= 0.0 and near.count(0.0) == 9:
				continue
			var cell := Vector2i(x, y)
			if skip.has(cell) or (not only.is_empty() and not only.has(cell)):
				continue
			# The cell's corners sit midway between the centres round them.
			var lo := INF
			var hi := -INF
			for k: int in [0, 1, 3, 4]:
				var v := lerpf(lerpf(near[k], near[k + 1], 0.5), lerpf(near[k + 3], near[k + 4], 0.5), 0.5)
				lo = minf(lo, v)
				hi = maxf(hi, v)
			if hi <= 0.0:
				continue
			var origin := Vector2(cell * TILE)
			if lo >= 1.0:
				out.append([Rect2(origin, Vector2(TILE, TILE)), alpha_for(LEVELS)])
				continue
			# Ground held under a floor (pass 681) is one flat value over the cell:
			# one rect at the floor shade's full, not 64 dithered blocks.
			if lo == hi and lo >= FloorShade.MAX_ALPHA / MAX_ALPHA - 0.0001:
				out.append([Rect2(origin, Vector2(TILE, TILE)), MAX_ALPHA * lo])
				continue
			if patterns.has(near):
				for run: Array in patterns[near]:
					out.append([Rect2(origin + run[0], run[1]), run[2]])
				continue
			var runs: Array = []
			patterns[near.duplicate()] = runs
			for bx in per:
				var k := at[bx]
				var tx := t[bx]
				across[bx] = lerpf(near[k], near[k + 1], tx)
				across[per + bx] = lerpf(near[k + 3], near[k + 4], tx)
				across[per * 2 + bx] = lerpf(near[k + 6], near[k + 7], tx)
			for by in per:
				var row := at[by] * per
				var ty := t[by]
				var bayer := (by & 3) * 4
				var run_start := 0
				var run_level := -1
				for bx in per + 1:
					var lvl := -1
					if bx < per:
						var v := lerpf(across[row + bx], across[row + per + bx], ty)
						lvl = 0 if v <= 0.0 else clampi(roundi(v * LEVELS + thresholds[bayer + (bx & 3)]), 0, LEVELS)
					if lvl != run_level:
						if run_level > 0:
							var from := Vector2(run_start * GRAIN, by * GRAIN)
							var span := Vector2((bx - run_start) * GRAIN, GRAIN)
							runs.append([from, span, alpha_for(run_level)])
							out.append([Rect2(origin + from, span), alpha_for(run_level)])
						run_start = bx
						run_level = lvl
	return out


## True where the shade falls by plates of bark (design bible 12.243).
static func plated(zone: String) -> bool:
	return zone in StoneWall.GROWN


static func plates_path(zone: String) -> String:
	return TilesetFactory.TILES_DIR + zone + "_plates.png"


## The shade as one quad under the forms: a plate of bark takes the darkness at its middle,
## so the dark ends at a furrow. Ground held under a floor (pass 681) is the floor shade's,
## and keeps the field as it lies.
func _lay_plates() -> void:
	var dark := PackedByteArray()
	var how := PackedByteArray()
	dark.resize(_field.size())
	how.resize(_field.size())
	var tops := FloorShade.floor_tops(_solids, _size) if _floors else PackedInt32Array()
	for i in _field.size():
		var cell := Vector2i(i % _size.x, i / _size.x)
		dark[i] = roundi(_field[i] * 255.0)
		if _solids.has(cell) and not _skip.has(cell) and (_only.is_empty() or _only.has(cell)):
			how[i] = 128 if cell.x < tops.size() and tops[cell.x] >= 0 and cell.y >= tops[cell.x] else 255
	if _plates == null:
		_plates = Node2D.new()
		_plates.name = "Plates"
		_plates.show_behind_parent = true
		var mat := ShaderMaterial.new()
		mat.shader = PLATE_SHADER
		mat.set_shader_parameter("plates", load(plates_path(_zone)))
		mat.set_shader_parameter("shade", Color(COLOR, MAX_ALPHA))
		mat.set_shader_parameter("levels", float(LEVELS))
		mat.set_shader_parameter("tile", float(TILE))
		_plates.material = mat
		_plates.draw.connect(func() -> void: _plates.draw_rect(Rect2(Vector2.ZERO, Vector2(_size * TILE)), Color.WHITE))
		add_child(_plates)
	var on := _plates.material as ShaderMaterial
	on.set_shader_parameter("field", ImageTexture.create_from_image(Image.create_from_data(_size.x, _size.y, false, Image.FORMAT_R8, dark)))
	var cells := ImageTexture.create_from_image(Image.create_from_data(_size.x, _size.y, false, Image.FORMAT_R8, how))
	on.set_shader_parameter("cells", cells)
	on.set_shader_parameter("soft", cells)
	on.set_shader_parameter("from", Vector2(origin * TILE))
	_plates.queue_redraw()


## The step drawn at world pixel `px` (for tests): 0 where nothing is drawn. By plates, the
## step of the field there.
func level_at_pixel(px: Vector2) -> int:
	px -= position
	if plated(_zone):
		var cell := Vector2i((px / TILE).floor())
		return roundi(field_at(_field, _size, px / TILE) * LEVELS) if _solids.has(cell) and not _skip.has(cell) else 0
	for r: Array in _rects:
		if (r[0] as Rect2).has_point(px):
			return roundi(float(r[1]) / MAX_ALPHA * LEVELS)
	return 0


func rect_count() -> int:
	return _rects.size()


## The box of each piece the deep holds.
func motif_strokes() -> Array[Rect2]:
	return _strokes


## Every tile the forms show in: [Rect2 in world px, Rect2 in texels, fade] each.
func motif_blocks() -> Array:
	return _motif


static func motif_path(zone: String) -> String:
	return TilesetFactory.TILES_DIR + zone + "_deep.png"


## The deep's forms: painted pieces stamped over the deep cells.
func _build_motif() -> void:
	_motif.clear()
	_strokes.clear()
	_points.clear()
	_uvs.clear()
	_fades.clear()
	var kind: String = MOTIF.get(_zone, "")
	if kind == "":
		return
	var deep: Array[Vector2i] = []
	for y in _size.y:
		for x in _size.x:
			var cell := Vector2i(x, y)
			if _skip.has(cell) or (not _only.is_empty() and not _only.has(cell)):
				continue
			if _field[y * _size.x + x] >= 1.0:
				deep.append(cell)
	if deep.is_empty():
		return
	_motif_tex = load(motif_path(_zone))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_seed, _size, deep.size()])
	var box := CELLS[kind] as Vector2i
	# The pieces are dealt out in turn from a place of the room's own, so two alike
	# never stand side by side.
	var piece := rng.randi_range(0, FORMS - 1)
	var corners := {}
	if kind == "roots":
		# Roots hang from the top of the deep mass, one every ROOT_SPACING tiles
		# across it, each set a little off its slot, so they never cross in a tangle.
		var tops := {}
		for c: Vector2i in deep:
			if not tops.has(c.x) or c.y < int(tops[c.x]):
				tops[c.x] = c.y
		var xs: Array = tops.keys()
		xs.sort()
		var slots := clampi(xs.size() / ROOT_SPACING, 1, MOTIF_MAX)
		for i in slots:
			var x: int = xs[mini(xs.size() - 1, int((i + rng.randf_range(0.1, 0.9)) * xs.size() / slots))]
			_stamp(Vector2i(x * TILE + rng.randi_range(0, TILE) - box.x / 2, int(tops[x]) * TILE), box, (piece + i * 2) % FORMS, corners)
		return
	# Veins a third as many as the roots; seams half as many (they run long, and
	# the stone halls hold the most deep mass, so this keeps the load lean).
	var count := clampi(deep.size() / (MOTIF_CELLS * (3 if kind == "veins" else 2)), 1, MOTIF_MAX)
	for i in count:
		var at := deep[rng.randi_range(0, deep.size() - 1)] * TILE + Vector2i(rng.randi_range(0, TILE), rng.randi_range(0, TILE)) - box / 2
		# One piece never lies over the heart of another.
		var heart := Rect2(at, box).grow_individual(-box.x * 0.2, -box.y * 0.2, -box.x * 0.2, -box.y * 0.2)
		if _strokes.any(func(r: Rect2) -> bool: return r.intersects(heart)):
			continue
		_stamp(at, box, (piece + i * 2) % FORMS, corners)


## Stamps piece `piece` with its cell's corner at world pixel `at`, a tile at a time:
## each quad is faded at its corners by the shade's field there.
func _stamp(at: Vector2i, box: Vector2i, piece: int, corners: Dictionary) -> void:
	var whole := Rect2i(at, box)
	var sheet := Vector2(box.x * FORMS, box.y)
	var shown := false
	for cy in range(floori(float(at.y) / TILE), ceili(float(whole.end.y) / TILE)):
		for cx in range(floori(float(at.x) / TILE), ceili(float(whole.end.x) / TILE)):
			var cell := Vector2i(cx, cy)
			if not _solids.has(cell) or _skip.has(cell) or (not _only.is_empty() and not _only.has(cell)):
				continue
			var a := _corner(cell, corners)
			var b := _corner(cell + Vector2i(1, 0), corners)
			var c := _corner(cell + Vector2i(1, 1), corners)
			var d := _corner(cell + Vector2i(0, 1), corners)
			var most := maxf(maxf(a, b), maxf(c, d))
			if most <= 0.0:
				continue
			# A tile the piece fills only in part is cut to it, its fades read at the cut.
			var full := Rect2(cell * TILE, Vector2(TILE, TILE))
			var part := full.intersection(Rect2(whole))
			var from := Vector2(at) - Vector2(piece * box.x, 0)
			var fades := [a, b, c, d]
			var ends := [part.position, Vector2(part.end.x, part.position.y), part.end, Vector2(part.position.x, part.end.y)]
			for k: int in [0, 1, 2, 0, 2, 3]:
				var p := ends[k] as Vector2
				var u := (p - full.position) / TILE
				_points.append(p)
				_uvs.append((p - from) / sheet)
				_fades.append(Color(1, 1, 1, lerpf(lerpf(fades[0], fades[1], u.x), lerpf(fades[3], fades[2], u.x), u.y)))
			_motif.append([part, Rect2((part.position - from) * TilesetFactory.DENSITY, part.size * TilesetFactory.DENSITY), most])
			shown = true
	if shown:
		_strokes.append(Rect2(whole))


## How much of a form shows at a cell's upper left corner: none under MOTIF_FROM, all
## where the shade is full.
func _corner(cell: Vector2i, corners: Dictionary) -> float:
	if not corners.has(cell):
		corners[cell] = clampf((field_at(_field, _size, Vector2(cell)) - MOTIF_FROM) / (1.0 - MOTIF_FROM), 0.0, 1.0)
	return corners[cell]


func _draw() -> void:
	for r: Array in _rects:
		draw_rect(r[0], Color(COLOR, r[1]))
	if not _points.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), PackedInt32Array(range(_points.size())),
				_points, _fades, _uvs, PackedInt32Array(), PackedFloat32Array(), _motif_tex.get_rid())
