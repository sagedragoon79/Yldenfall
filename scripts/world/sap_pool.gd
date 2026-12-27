class_name SapPool
extends Node2D
## Amber sap pools (Heartwood). Drawn over the player's feet so they read
## as sinking in. The slow-down itself is applied by the World. Sap with open
## air beside it and more sap below is a falls: drawn as a pouring stream that
## splashes into the pool it lands in.

## Three depths of honey: the lit skin, the body, and the dark under it. Dimmer
## than the lamps and the foes, so a pool is never the brightest thing in its room.
const SKIN := Color("cb8d16", 0.82)
const SAP := Color("8d4e16", 0.82)
const SAP_DEEP := Color("542512", 0.88)
const SURFACE := Color("edce6e")
## How solid a stream is, how high honey heaps where it lands and how far past the
## stream's sides the heap spreads (px).
const SAP_TONES: Array[Color] = [Color("6e3a14"), Color("8d4e16"), Color("a8691a")]
const STREAM_ALPHA := 0.94
const HEAP := 9.0
const HEAP_OUT := 12.0

## Tile -> true.
var falls := {}:
	set(value):
		falls = value
		streams = stream_blocks(value)
		_pour_streams()
## The falls as whole streams (tiles), one rectangle each.
var streams: Array[Rect2i] = []
## Whether a tile of the room is stone, set by Room before the falls: a stream
## under stone comes out of a split in it.
var stone := Callable()
## The split's dark, and the light a stream throws where it lands (12.234).
const SPLIT := Color("170d0a")
const LIGHT := Color("d98a2b")
const LIGHT_REACH := 96.0
const LIGHT_SHARE := 0.8

var _bodies: Array[FallBody] = []

## Tile -> true.
var cells := {}

var _t := 0.0


func _ready() -> void:
	z_index = 2


## One falling body a stream, under the pools, and its light where it lands.
func _pour_streams() -> void:
	for n in get_children():
		n.queue_free()
	_bodies.clear()
	for s in streams:
		var size := Vector2(s.size * Room.TILE)
		var body := FallBody.new()
		body.show_behind_parent = true
		body.position = Vector2(s.position * Room.TILE)
		body.setup(FallSheet.HONEY, size, size.y, 0.0, _split(s), STREAM_ALPHA)
		add_child(body)
		_bodies.append(body)
		if cells.has(Vector2i(s.position.x, s.end.y)):
			add_child(FallLight.new(body.position + Vector2(size.x * 0.5, size.y - 6.0), LIGHT, LIGHT_REACH, LIGHT_SHARE))


## True for a stream that comes out from under stone.
func _split(s: Rect2i) -> bool:
	return stone.is_valid() and stone.call(s.position + Vector2i.UP)


func _process(delta: float) -> void:
	_t += delta
	for body in _bodies:
		body.time = _t
	queue_redraw()


## The falls among `cells`: sap with sap below whose row run of sap ends in
## open air (not sap and not `solid(cell)`) on at least one side. Pools are
## walled in on both sides, so only streams qualify.
static func find_falls(sap: Dictionary, solid: Callable) -> Dictionary:
	var out := {}
	for c: Vector2i in sap:
		if not sap.has(c + Vector2i.DOWN):
			continue
		var l := c
		while sap.has(l + Vector2i.LEFT):
			l += Vector2i.LEFT
		var r := c
		while sap.has(r + Vector2i.RIGHT):
			r += Vector2i.RIGHT
		var open_l: bool = not solid.call(l + Vector2i.LEFT)
		var open_r: bool = not solid.call(r + Vector2i.RIGHT)
		if open_l or open_r:
			out[c] = true
	# What runs down a split in the stone into a stream as wide is the same stream.
	for c: Vector2i in out.keys():
		var up := c + Vector2i.UP
		while sap.has(up) and not out.has(up) and _same_run(sap, up):
			out[up] = true
			up += Vector2i.UP
	return out


## True if the sap at `c` reaches no farther to either side than the sap under it.
static func _same_run(sap: Dictionary, c: Vector2i) -> bool:
	for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT]:
		var x := c
		while sap.has(x) or sap.has(x + Vector2i.DOWN):
			if sap.has(x) != sap.has(x + Vector2i.DOWN):
				return false
			x += step
	return true


## `cells` as upright rectangles: runs across a row, joined to the same run above.
static func stream_blocks(cells_in: Dictionary) -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	var order := cells_in.keys()
	order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	for c: Vector2i in order:
		if cells_in.has(c + Vector2i.LEFT):
			continue
		var w := 1
		while cells_in.has(c + Vector2i(w, 0)):
			w += 1
		var joined := false
		for i in out.size():
			if out[i].position.x == c.x and out[i].size.x == w and out[i].end.y == c.y:
				out[i].size.y += 1
				joined = true
				break
		if not joined:
			out.append(Rect2i(c, Vector2i(w, 1)))
	return out


## True where a pool's cell meets the air, or a stream landing in it.
func is_surface(c: Vector2i) -> bool:
	var above := c + Vector2i.UP
	return not cells.has(above) or falls.has(above)


func _draw() -> void:
	var tile := float(Room.TILE)
	for c: Vector2i in cells:
		if falls.has(c):
			continue
		var at := Vector2(c) * tile
		if not is_surface(c):
			draw_rect(Rect2(at, Vector2(tile, tile)), SAP_DEEP)
			continue
		# The skin rolls in a slow wave, and the light dies away under it unevenly.
		for i in 8:
			var x := c.x * 16 + i * 2
			var y := 1.0 + roundf(sin(_t * 1.4 + x * 0.21))
			var lit := y + 3.0 + roundf(1.5 * sin(x * 0.13 + 1.0))
			var dark := 11.0 + roundf(2.0 * sin(x * 0.09 + c.y))
			var px := at.x + i * 2
			draw_rect(Rect2(px, at.y + y, 2, lit - y), SKIN)
			draw_rect(Rect2(px, at.y + lit, 2, dark - lit), SAP)
			draw_rect(Rect2(px, at.y + dark, 2, tile - dark), SAP_DEEP)
			# The catchlight comes and goes along the crest.
			if sin(x * 0.17 - _t * 0.5) > 0.1:
				draw_rect(Rect2(px, at.y + y, 2, 1), SURFACE)
		# Slow bubbles.
		if (c.x * 7) % 3 == 0:
			var phase := fmod(_t * 0.6 + c.x * 0.37, 1.0)
			draw_rect(Rect2(at + Vector2(5 + (c.x % 5), 12 - phase * 10), Vector2(2, 2)), SURFACE)
	for s in streams:
		_draw_stream(s)


## The split a stream comes out of: broken bark, deepest at its middle, with
## honey beading along its edge.
func _draw_split(r: Rect2) -> void:
	var x := -6.0
	var i := 0
	while x < r.size.x + 6.0:
		var long := 3.0 + floorf(FallSheet.hash01(i, 61) * 5.0)
		var mid := 1.0 - absf((x + long * 0.5) / r.size.x * 2.0 - 1.0)
		var deep := roundf(2.0 + maxf(mid, 0.0) * 4.0 + FallSheet.hash01(i, 62) * 6.0)
		draw_rect(Rect2(r.position + Vector2(x, 0), Vector2(long, deep)), SPLIT)
		if i % 2 == 0:
			# A bead swells on the point, and lets go.
			var phase := fmod(_t * 0.13 + FallSheet.hash01(i, 63), 1.0)
			var hang := roundf(1.0 + phase * 4.0)
			draw_rect(Rect2(r.position + Vector2(x + 1.0, deep), Vector2(1, hang)), SAP_TONES[2])
			draw_rect(Rect2(r.position + Vector2(x, deep + hang - 1.0), Vector2(3, 2)), SAP_TONES[2])
			draw_rect(Rect2(r.position + Vector2(x, deep + hang - 1.0), Vector2(1, 1)), SURFACE)
		x += long
		i += 1


## A stream, and the heap it folds into where it lands in a pool.
func _draw_stream(s: Rect2i) -> void:
	var r := Rect2(Vector2(s.position * Room.TILE), Vector2(s.size * Room.TILE))
	if _split(s):
		_draw_split(r)
	if not cells.has(Vector2i(s.position.x, s.end.y)):
		return
	# A rounded heap, lit on its crown and creased where one fold lies on the last.
	var half := r.size.x * 0.5 + HEAP_OUT
	var mid := r.get_center().x
	var x := -half
	while x < half:
		var d := absf(x + 1.0) / half
		var high := roundf(HEAP * sqrt(maxf(0.0, 1.0 - d * d)) + 0.7 * sin(_t * 1.6 + x * 0.3))
		var foot := r.end.y + 4.0
		if high > 0.0:
			draw_rect(Rect2(mid + x, foot - high, 2, high), SAP_TONES[1])
			draw_rect(Rect2(mid + x, foot - high, 2, maxf(1.0, high * 0.45)), SAP_TONES[2])
			draw_rect(Rect2(mid + x, foot - high, 2, 1), FallSheet.HONEY.thread)
			var crease := roundf(high * 0.55 + sin(x * 0.4 - _t * 0.8))
			if crease > 1.0 and crease < high:
				draw_rect(Rect2(mid + x, foot - crease, 2, 1), SAP_TONES[0])
		x += 2.0
	# Rings run out slowly over the pool's skin.
	for i in 2:
		var phase := fmod(_t * 0.22 + i * 0.5, 1.0)
		var reach := HEAP_OUT + phase * 26.0
		for side: float in [r.position.x - reach - 6.0, r.end.x + reach]:
			if cells.has(Vector2i(((Vector2(side, r.end.y + 4.0)) / Room.TILE).floor())) and cells.has(Vector2i(((Vector2(side + 6.0, r.end.y + 4.0)) / Room.TILE).floor())):
				draw_rect(Rect2(roundf(side), r.end.y + 3.0, 6, 1), Color(SURFACE, 0.7 * (1.0 - phase)))
