class_name WallLight
extends Node2D
## The stone a room's lamps light (design bible 12.211). The pass 785 grade: the
## lamps "light nothing". `RoomLight` lays a faint pool on the air and the tiles
## alike; what says "lamp" to the eye is the lit edge of what stands round it.
## Every face of the ground that looks at a fixed light, near enough and with
## nothing between, takes that light's color along its lip: whole where the face
## is square to the light, less as it turns away or lies farther off, and down
## in steps into the stone behind. A ramp's top is a face too, and a haunch's underside;
## the square faces behind them are inside the stone, and take none (12.249).
##
## It lies over the edge and floor shades (a light undoes a shadow) and under
## every actor. A second one on the secret layer lights the covers, so a lit wall
## has no dark patch where a secret is. Built when the room's lights are gathered
## and drawn as one mesh: no cost per frame.

## The light at the lip, square to a light and close to it.
const PEAK := 0.8
## [first pixel, pixels, share of the lip's light] for each step into the stone.
const DEPTH := [[0, 1, 1.0], [1, 2, 0.62], [3, 3, 0.42], [6, 4, 0.3], [10, 4, 0.2], [14, 5, 0.12], [19, 5, 0.05]]
## The length of one lit piece along a face, in pixels.
const RUN := 2
## A face edge-on to its light still takes this share of what one square to it does.
const GRAZE := 0.35
## Less light than this is not drawn.
const LEAST := 0.012
const TILE := 16
const FACES: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]

var _solid := {}
var _slopes := {}
## The only cells to light (the secret covers), or empty for all but `_skip`.
var _only := {}
var _skip := {}
## [cell, face, place along it] to the light there: a color, its alpha the strength.
var _lit := {}


func _ready() -> void:
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat


## `solid` is the room's ground by cell, and `slopes` its sloped cells: true for a
## ramp that rises to the east, false for one that rises to the west, and the grid's
## own mark for a haunch (`` ` `` or `'`). Light passes over them all.
func setup(solid: Dictionary, slopes: Dictionary, only := {}, skip := {}) -> void:
	_solid = solid
	_slopes = slopes
	_only = only
	_skip = skip


## Lights the ground from `pools` ([center, color, reach, share of PEAK]).
func light(pools: Array) -> void:
	_lit.clear()
	for pool: Array in pools:
		_add(pool[0], pool[1], pool[2], pool[3])
	queue_redraw()


## Whether nothing solid stands between two points.
static func sees(from: Vector2, to: Vector2, solid: Dictionary, slopes: Dictionary) -> bool:
	var steps := maxi(1, ceili(from.distance_to(to) / 4.0))
	for i in range(1, steps):
		var cell := Vector2i((from.lerp(to, float(i) / steps) / TILE).floor())
		if solid.has(cell) and not slopes.has(cell):
			return false
	return true


## Whether light at `from` reaches `at` past this room's ground.
func reaches(from: Vector2, at: Vector2) -> bool:
	return sees(from, at, _solid, _slopes)


## The share of a light a face takes at `at`, looking along `face`: 0 with its
## back to the light or out of its reach.
static func share(from: Vector2, reach: float, at: Vector2, face: Vector2) -> float:
	var way := from - at
	var d := way.length()
	if d >= reach or d < 0.01:
		return 0.0
	var square := way.dot(face) / d
	if square <= 0.0:
		return 0.0
	return RoomLight.falloff(d / reach) * lerpf(GRAZE, 1.0, square)


func _add(from: Vector2, color: Color, reach: float, strength: float) -> void:
	var low := Vector2i(((from - Vector2(reach, reach)) / TILE).floor())
	var high := Vector2i(((from + Vector2(reach, reach)) / TILE).floor())
	for y in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			var cell := Vector2i(x, y)
			if not _solid.has(cell) or _skip.has(cell):
				continue
			if not _only.is_empty() and not _only.has(cell):
				continue
			if _slopes.has(cell):
				_add_slant(cell, from, color, reach, strength)
				continue
			for face: Vector2i in FACES:
				if _solid.has(cell + face) and (not _slopes.has(cell + face) or backs(_slopes[cell + face], face)):
					continue
				var middle := Vector2(cell * TILE) + Vector2(8, 8) + Vector2(face) * 8.0
				if (from - middle).dot(Vector2(face)) <= 0.0 or not sees(from, middle + Vector2(face), _solid, _slopes):
					continue
				var along := Vector2(absi(face.y), absi(face.x))
				for i in TILE / RUN:
					var at := middle + along * ((i + 0.5) * RUN - 8.0)
					_hold([cell, face, i], color, PEAK * strength * share(from, reach, at, Vector2(face)))


## The way a slope's diagonal looks: up from a ramp, down from a haunch.
static func looks(slope: Variant) -> Vector2:
	if slope is bool:
		return Vector2(-1.0 if slope else 1.0, -1.0)
	return Vector2(1.0 if slope == "`" else -1.0, 1.0)


## Whether a slope's stone half covers the face of the cell that looks `face` at it.
static func backs(slope: Variant, face: Vector2i) -> bool:
	return looks(slope).dot(Vector2(face)) > 0.0


## A ramp's top or a haunch's underside, lit along its diagonal.
func _add_slant(cell: Vector2i, from: Vector2, color: Color, reach: float, strength: float) -> void:
	var out := looks(_slopes[cell]).normalized()
	if not sees(from, Vector2(cell * TILE) + Vector2(8, 8) + out, _solid, _slopes):
		return
	for i in TILE / RUN:
		var at := Vector2(cell * TILE) + slant(i, _slopes[cell]) + Vector2(RUN * 0.5, 0.0)
		_hold([cell, Vector2i(0, int(signf(out.y))), i], color, PEAK * strength * share(from, reach, at, out))


## The left end of piece `i` of a slope's diagonal, in its cell, on its stone side.
static func slant(i: int, slope: Variant) -> Vector2:
	if slope is bool:
		return ramp_top(i, slope)
	return Vector2(i * RUN, TILE - (i + 1) * RUN if slope == "`" else i * RUN)


## The top left of piece `i` of a ramp's top, in its cell.
static func ramp_top(i: int, east: bool) -> Vector2:
	return Vector2(i * RUN, TILE - (i + 1) * RUN if east else i * RUN)


## The strongest light holds a piece, so a row of candles never adds up to a glare.
func _hold(key: Array, color: Color, a: float) -> void:
	if a >= LEAST and (not _lit.has(key) or a > (_lit[key] as Color).a):
		_lit[key] = Color(color, a)


## The light on the lip at a cell's face, or none (for the tests).
func lip(cell: Vector2i, face: Vector2i) -> float:
	var most := 0.0
	for i in TILE / RUN:
		most = maxf(most, (_lit.get([cell, face, i], Color(0, 0, 0, 0)) as Color).a)
	return most


func _draw() -> void:
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for key: Array in _lit:
		var face: Vector2i = key[1]
		var out := Vector2(face)
		var along := Vector2(absi(face.y), absi(face.x))
		var start := Vector2((key[0] as Vector2i) * TILE) + Vector2(8, 8) + out * 8.0 + along * (int(key[2]) * RUN - 8.0)
		if _slopes.has(key[0]):
			start = Vector2((key[0] as Vector2i) * TILE) + slant(key[2], _slopes[key[0]])
		var c: Color = _lit[key]
		for step: Array in DEPTH:
			var a := c.a * float(step[2])
			if a < LEAST * 0.5:
				break
			var near := start - out * float(step[0])
			var far := near - out * float(step[1])
			var n := points.size()
			points.append_array([near, near + along * RUN, far + along * RUN, far])
			indices.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
			for k in 4:
				colors.append(Color(c, a))
	if not indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, points, colors)
