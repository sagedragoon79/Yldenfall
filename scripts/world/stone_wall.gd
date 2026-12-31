class_name StoneWall
extends Node2D
## Masonry is not a tile grid (design bible 12.227, pass 805). In the laid-stone zones
## the inside of every wall comes from one large drawing (`tools/art/wallgen.py`,
## assets/tiles/<zone>_wall.png): great stones several tiles wide with small stone
## between, 40 by 24 tiles before it repeats. Each ground cell shows the part of the
## drawing under its place in the room, so a stone runs on through as many cells as it is
## wide, out to the wall's own face.
##
## - The atlas tiles keep what makes an edge: the cap and its course, the soffit, the dark
##   line down a face (`inset`). A ledge one tile thick is all edge, and keeps its tile.
## - Away from the edge the wall is darker and calmer. `tiers` (the tile tiers, 12.95) are
##   averaged at each cell's corners, so the change is a slope and never a stair of squares.
##   The drawing's calm half (the same stones, no light or wear) takes over with depth.
##
## - Here and there a blind arch is set in the wall, only where the whole of it is ground.
##
## One child per tile layer, so a secret's cover fades with its wall. It has no collision.
## Built as one mesh when the ground changes; no cost per frame.

const TILE := TilesetFactory.TILE
const DENSITY := TilesetFactory.DENSITY
## The wall drawing, in cells. The image holds it twice, lit above and calm below, and
## under them a strip of `ARCHES` arches, each `ARCH` cells.
const PERIOD := Vector2i(40, 24)
const ARCH := Vector2i(7, 5)
const ARCHES := 3
## No two arches stand nearer than this, in cells, and of the places left one in `ARCH_ODDS` has one.
const ARCH_APART := 15
const ARCH_ODDS := 2
## Hollows in bark are rarer: two in a frame at most, or the wall reads as a sieve.
const HOLLOW_APART := 30
## How light the wall stands at each tier, 1 (at the edge) to 3 (deep).
const TONES := [1.0, 0.74, 0.54]
## How much of the lit face shows at each tier; the rest is the calm half.
const DETAIL := [1.0, 0.55, 0.12]
## The world px of an edge tile that stay the tile's own.
const CAP := 10
const SOFFIT := 5
const FACE := 2
## Zones whose wall is grown, not laid (design bible 12.243): bark (`tools/art/barkgen.py`),
## the Everbloom's petals (`tools/art/fleshgen.py`, 12.250) and the Heartwood's roots
## (`tools/art/heartgen.py`, 12.259).
## The drawing runs on through a footing and up to a slope's own trim, since no joint has to
## meet the tile's, and the wall falls away faster behind the lit edge. Its hollows are holes, so they show at any depth.
const GROWN: Array[String] = ["boughs", "evercrown", "heartwood"]
const GROWN_TONES := [1.0, 0.7, 0.48]
## In the flower the walls stand a step under the shelves between them (design bible 12.281).
const QUIET_TONES := {"evercrown": [0.8, 0.6, 0.44]}

var _tex: Texture2D
var _mesh: ArrayMesh
var _quads := 0
var _grown := false
var _tones: Array = TONES
## The arches' boxes, in cells.
var arches: Array[Rect2i] = []

static var _has := {}


static func path(zone: String) -> String:
	return TilesetFactory.TILES_DIR + zone + "_wall.png"


static func stands_in(zone: String) -> bool:
	if not _has.has(zone):
		_has[zone] = zone != "" and ResourceLoader.exists(path(zone))
	return _has[zone]


## The wall over `layer`, or a new one laid on it.
static func on(layer: TileMapLayer, zone: String) -> StoneWall:
	var wall := layer.get_node_or_null("StoneWall") as StoneWall
	if wall == null:
		wall = StoneWall.new()
		wall.name = "StoneWall"
		wall._tex = load(path(zone))
		wall._grown = zone in GROWN
		wall._tones = QUIET_TONES.get(zone, GROWN_TONES if wall._grown else TONES)
		# The layer is drawn at the render density and scaled down; this is in world px.
		wall.scale = Vector2.ONE * DENSITY
		wall.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		layer.add_child(wall)
		layer.move_child(wall, 0)
	return wall


## Adds a layer's ground to `tiers`: cell -> how deep its tile is, 1 to 3.
static func read_tiers(layer: TileMapLayer, tiers: Dictionary) -> void:
	var known := {}
	for cell: Vector2i in layer.get_used_cells():
		var coords := layer.get_cell_atlas_coords(cell)
		if not known.has(coords):
			known[coords] = maxf(1.0, TilesetFactory.tier_of(coords)) if coords != TilesetFactory.ONE_WAY else 0.0
		if known[coords] > 0.0:
			tiers[cell] = known[coords]


## The part of a cell the wall covers, in world px from the cell's corner. Empty for a
## tile that is all edge, or that carries a footing (12.47) through its corner.
static func inset(mask: int, grown := false) -> Rect2i:
	var m := TilesetFactory.reduce_mask(mask)
	var north := m & TilesetFactory.N != 0
	var south := m & TilesetFactory.S != 0
	if not north and not south:
		return Rect2i()
	if not grown and north and (m & TilesetFactory.E != 0 and m & TilesetFactory.NE == 0 or m & TilesetFactory.W != 0 and m & TilesetFactory.NW == 0):
		return Rect2i()
	var x0 := 0 if m & TilesetFactory.W else FACE
	var x1 := TILE if m & TilesetFactory.E else TILE - FACE
	var y0 := 0 if north else CAP
	var y1 := TILE if south else TILE - SOFFIT
	return Rect2i(x0, y0, x1 - x0, y1 - y0)


## A value of the tiers' table at a depth between two of them.
static func at_tier(table: Array, tier: float) -> float:
	var i := clampi(floori(tier) - 1, 0, 1)
	return lerpf(table[i], table[i + 1], clampf(tier - 1.0 - i, 0.0, 1.0))


## The depth at the corner where four cells meet: the mean of those that are ground.
static func corner(tiers: Dictionary, at: Vector2i) -> float:
	var sum := 0.0
	var n := 0
	for d: Vector2i in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i.ZERO]:
		var t: float = tiers.get(at + d, 0.0)
		if t > 0.0:
			sum += t
			n += 1
	return sum / n if n > 0 else 1.0


## Where a spot of the world, in world px, lies in the lit half of the drawing.
static func spot(world: Vector2i) -> Vector2i:
	return Vector2i(posmod(world.x, PERIOD.x * TILE), posmod(world.y, PERIOD.y * TILE)) * DENSITY


## Lays the wall over `layer`'s ground. `tiers` is every layer's (`read_tiers`), so two
## layers meet at one tone.
func lay(layer: TileMapLayer, tiers: Dictionary) -> void:
	var verts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var sheet := _tex.get_size()
	var calm := Vector2(0, PERIOD.y * TILE * DENSITY) / sheet
	var masks := TilesetFactory.blob_masks()
	var insets := {}
	var corners := {}
	_quads = 0
	var whole := {}
	for cell: Vector2i in layer.get_used_cells():
		var coords := layer.get_cell_atlas_coords(cell)
		if not insets.has(coords):
			insets[coords] = _covers(coords, masks, _grown)
		var r: Rect2i = insets[coords]
		if r.size.x <= 0:
			if TilesetFactory.is_haunch(coords):
				_haunch(cell, coords == TilesetFactory.HAUNCH_WEST, sheet, verts, uvs, cols)
			elif _grown and RAMPS.has(coords):
				_ramp(cell, RAMPS[coords], sheet, verts, uvs, cols)
			continue
		# (Not one with open air at a corner: an arch would touch it.)
		if r.size == Vector2i(TILE, TILE) and (coords.y >= 6 or masks[coords.y * TilesetFactory.COLUMNS + coords.x] == TilesetFactory.FULL):
			whole[cell] = true
		var t: Array[float] = []
		for d: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
			var at := cell + d
			if not corners.has(at):
				corners[at] = corner(tiers, at)
			t.append(corners[at])
		var from := cell * TILE + r.position
		var uv := Vector2(spot(from)) / sheet
		var span := Vector2(r.size * DENSITY) / sheet
		var flat: bool = t[0] == 1.0 and t[1] == 1.0 and t[2] == 1.0 and t[3] == 1.0
		for part in ([1] if flat else [0, 1]):
			for k: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
				var u := (Vector2(r.position) + Vector2(r.size) * k) / TILE
				var tier := lerpf(lerpf(t[0], t[1], u.x), lerpf(t[2], t[3], u.x), u.y)
				var tone := at_tier(_tones, tier)
				verts.append(Vector2(from) + Vector2(r.size) * k)
				uvs.append(uv + span * k + (calm if part == 0 else Vector2.ZERO))
				cols.append(Color(tone, tone, tone, 1.0 if part == 0 else at_tier(DETAIL, tier)))
			_quads += 1
	_set_arches(whole, tiers, corners, sheet, verts, uvs, cols)
	_mesh = BrokenSoffit._mesh_of([verts, uvs, cols])
	queue_redraw()


static func _covers(coords: Vector2i, masks: Array[int], grown := false) -> Rect2i:
	if not TilesetFactory.is_ground(coords):
		return Rect2i()
	if coords == TilesetFactory.UNDER_EAST or coords == TilesetFactory.UNDER_WEST:
		return Rect2i()  # its trim shows, as a footing's does
	if coords.y < 6:
		return inset(masks[coords.y * TilesetFactory.COLUMNS + coords.x], grown)
	if coords in TilesetFactory.TOP_VARIANTS:
		return inset(TilesetFactory.EDGE_TOP)
	if coords in TilesetFactory.BOTTOM_VARIANTS:
		return inset(TilesetFactory.EDGE_BOTTOM)
	if coords in TilesetFactory.WEST_VARIANTS:
		return inset(TilesetFactory.EDGE_WEST)
	if coords in TilesetFactory.EAST_VARIANTS:
		return inset(TilesetFactory.EDGE_EAST)
	return inset(TilesetFactory.FULL)


## What a grown wall covers of a slope's tile and of the one under it: all that lies past the
## slope's trim, in world px from the cell's corner.
const RAMPS := {
	TilesetFactory.SLOPE_EAST: [Vector2(16, 10), Vector2(16, 16), Vector2(10, 16)],
	TilesetFactory.SLOPE_WEST: [Vector2(0, 10), Vector2(6, 16), Vector2(0, 16)],
	TilesetFactory.UNDER_EAST: [Vector2(10, 0), Vector2(16, 0), Vector2(16, 16), Vector2(0, 16), Vector2(0, 10)],
	TilesetFactory.UNDER_WEST: [Vector2(0, 0), Vector2(6, 0), Vector2(16, 10), Vector2(16, 16), Vector2(0, 16)],
}


func _ramp(cell: Vector2i, points: Array, sheet: Vector2, verts: PackedVector2Array, uvs: PackedVector2Array, cols: PackedColorArray) -> void:
	var at := Vector2(cell * TILE)
	var uv := Vector2(spot(cell * TILE))
	for i in range(1, points.size() - 1):
		for p: Vector2 in [points[0], points[i], points[i + 1]]:
			verts.append(at + p)
			uvs.append((uv + p * DENSITY) / sheet)
			cols.append(Color.WHITE)


## The solid half of a haunch, short of its soffit.
func _haunch(cell: Vector2i, west: bool, sheet: Vector2, verts: PackedVector2Array, uvs: PackedVector2Array, cols: PackedColorArray) -> void:
	var leg := float(TILE - SOFFIT - 1)
	var at := Vector2(cell * TILE)
	var uv := Vector2(spot(cell * TILE))
	var points := [Vector2.ZERO, Vector2(leg, 0), Vector2(0, leg)] if west \
		else [Vector2(TILE - leg, 0), Vector2(TILE, 0), Vector2(TILE, leg)]
	for p: Vector2 in points:
		verts.append(at + p)
		uvs.append((uv + p * DENSITY) / sheet)
		cols.append(Color.WHITE)


## Sets the arches: where all of one lies in whole cells of this layer, and some of it
## near enough to the edge to be seen.
func _set_arches(whole: Dictionary, tiers: Dictionary, corners: Dictionary, sheet: Vector2, verts: PackedVector2Array, uvs: PackedVector2Array, cols: PackedColorArray) -> void:
	arches.clear()
	for at: Vector2i in whole:
		if posmod(TilesetFactory.scatter(at), ARCH_ODDS) != 0 or not whole.has(at + ARCH - Vector2i.ONE):
			continue
		var fits := true
		var seen := false
		for y in ARCH.y:
			for x in ARCH.x:
				var c := at + Vector2i(x, y)
				fits = fits and whole.has(c)
				seen = seen or float(tiers.get(c, 3.0)) <= 2.0
			if not fits:
				break
		if not fits or not seen:
			continue
		if arches.any(func(r: Rect2i) -> bool: return Vector2(r.position - at).length() < (HOLLOW_APART if _grown else ARCH_APART)):
			continue
		arches.append(Rect2i(at, ARCH))
		var strip := Vector2i(posmod(TilesetFactory.scatter(at) >> 8, ARCHES) * ARCH.x, PERIOD.y * 2)
		for y in ARCH.y:
			for x in ARCH.x:
				var d := Vector2i(x, y)
				for k: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.ONE, Vector2i.ZERO, Vector2i.ONE, Vector2i.DOWN]:
					var tier: float = corners[at + d + k]
					var tone := at_tier(_tones, tier)
					verts.append(Vector2((at + d + k) * TILE))
					uvs.append(Vector2((strip + d + k) * TILE * DENSITY) / sheet)
					cols.append(Color(tone, tone, tone, 1.0 if _grown else at_tier(DETAIL, tier)))
				_quads += 1


func quad_count() -> int:
	return _quads


func _draw() -> void:
	if _mesh != null:
		draw_mesh(_mesh, _tex)
