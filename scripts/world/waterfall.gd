class_name Waterfall
extends Node2D
## Time-locked water (design bible 4.5, A8; legend `f`, a rectangle of cells).
## Flowing, it beats down on anything in it: no jumping or climbing up through
## it. While the Stillstone holds time still, the water stands frozen in the
## air, its droplets set into footholds every STEP rows up from the bottom, so a
## quick climber can go up it like a stair before time runs on.

## How hard the water bears down (px/s).
const PUSH := 260.0
## Rows between footholds.
const STEP := 3
const FOAM := Color("e2f3ef")
## The fall's colors held still: paler, as ice is (over 1 lifts a tone).
const HELD := Color(1.5, 1.3, 1.15)
const FROZEN := Color("b8e0f0")
const GLYPH := Color("f0e0a0")
## The broken stone it comes out of.
const MOUTH := Color("0d0f1a")

## The water's cells (tiles).
var cells := Rect2i()

var _body: StaticBody2D
var _shapes: Array[CollisionShape2D] = []
var _frozen := false
var _t := 0.0

## How solid the sheet is: whoever stands in it shows through.
const BODY_ALPHA := 0.72
## The boil's height where the water lands, and how far the mist climbs (px).
const BOIL := 9.0
const MIST_HIGH := 34.0
## Spray thrown up out of the boil, one drop to this many px of width.
const SPRAY_EVERY := 6.0

## Open rows under the cells that the water is drawn on down through, to the
## floor: a fall over a spike pit lands in the pit, behind its spikes.
var below := 0
## True where stone stands over the cells: the water comes out of a slot in it.
## In the open it comes over a lip.
var roofed := false
## Whether a tile of the room is stone, set by Room: where the water wets the
## stone beside it, runs in from a floor and spreads at its foot.
var stone := Callable()

## The most tiles of floor a stream runs over to reach the lip.
const FEED := 12
## How far the water spreads over open floor at its foot (px).
const RUNOFF := 30.0
## Its light, and how far that reaches (px): foam is pale, not a lamp.
const LIGHT := Color("5fa8b8")
const LIGHT_REACH := 80.0
const LIGHT_SHARE := 0.75
## A great fall (this wide, in tiles, or more) lights the banks beside it, and stands in a
## cloud of its own mist (design bible 12.248).
const GREAT := 6
const GREAT_REACH := 210.0
const GREAT_MIST := 1.7
const CLOUD_ALPHA := 0.42
## How far the crest has dropped by the far side of a lip fed from one side, as a share of
## the fall's width.
const CREST := 0.24

var _sheet: FallBody
var _under: Node2D
var _under_sheet: FallBody
## Tiles of floor level with the lip that feed it, to its left and right.
var _fed := Vector2i.ZERO
## Whether the floor at its foot is open on the left and right.
var _open := [false, false]
## Corners of stone it falls past: x is the side (0 or 1), y the row under the lip.
var _corners: Array[Vector2i] = []


func _ready() -> void:
	z_index = 2
	_body = StaticBody2D.new()
	_body.collision_layer = Player.LAYER_WORLD
	_body.collision_mask = 0
	add_child(_body)
	for row: int in foothold_rows():
		var s := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		r.size = Vector2(cells.size.x * Room.TILE, 4)
		s.shape = r
		s.one_way_collision = true
		s.position = Vector2(cells.size.x * Room.TILE * 0.5, (row - cells.position.y) * Room.TILE + 2)
		s.disabled = true
		_body.add_child(s)
		_shapes.append(s)
	position = Vector2(cells.position * Room.TILE)
	_read_stone()
	var w := float(cells.size.x * Room.TILE)
	var h := float(cells.size.y * Room.TILE)
	_sheet = FallBody.new()
	_sheet.show_behind_parent = true
	_sheet.setup(FallSheet.WATER, Vector2(w, h), foot(), 0.0, roofed, BODY_ALPHA)
	add_child(_sheet)
	if crest() > 0.0:
		_sheet.lean(crest(), 0 if _fed.x > 0 else 1)
	if below > 0:
		_under = Node2D.new()
		_under.z_index = -3  # behind the spikes
		_under.draw.connect(_draw_under)
		add_child(_under)
		_under_sheet = FallBody.new()
		_under_sheet.show_behind_parent = true
		_under_sheet.position.y = h
		_under_sheet.setup(FallSheet.WATER, Vector2(w, foot() - h), foot(), h, roofed, BODY_ALPHA)
		_under.add_child(_under_sheet)
	add_child(FallLight.new(Vector2(w * 0.5, foot() - 10.0), LIGHT, GREAT_REACH if great() else LIGHT_REACH + w * 0.4, LIGHT_SHARE))


func great() -> bool:
	return cells.size.x >= GREAT


## How far the water's crest has dropped by the side away from the floor that feeds it (px).
func crest() -> float:
	return cells.size.x * Room.TILE * CREST if (_fed.x > 0) != (_fed.y > 0) else 0.0


## How far under the lip the crest is, `x` px across the fall.
func crest_at(x: float) -> float:
	var out := x / float(cells.size.x * Room.TILE)
	if _fed.x == 0:
		out = 1.0 - out
	return floorf(crest() * out * out)


## What stone stands round the fall.
func _read_stone() -> void:
	if not stone.is_valid():
		return
	var last := cells.end.y + below - 1
	for side in 2:
		var x := cells.position.x - 1 if side == 0 else cells.end.x
		var step := -1 if side == 0 else 1
		_open[side] = not stone.call(Vector2i(x, last)) and stone.call(Vector2i(x, last + 1))
		for y in range(cells.position.y + 1, cells.end.y):
			if stone.call(Vector2i(x, y)) and not stone.call(Vector2i(x, y - 1)):
				_corners.append(Vector2i(side, y - cells.position.y))
		if roofed:
			continue
		var fed := 0
		while fed < FEED and stone.call(Vector2i(x + fed * step, cells.position.y)) and not stone.call(Vector2i(x + fed * step, cells.position.y - 1)):
			fed += 1
		_fed[side] = fed


## The rows (tiles) whose tops are footholds while frozen.
func foothold_rows() -> Array[int]:
	var out: Array[int] = []
	var bottom := cells.end.y - 1
	var y := bottom - STEP
	while y >= cells.position.y:
		out.append(y)
		y -= STEP
	return out


func pixel_rect() -> Rect2:
	return Rect2(Vector2(cells.position * Room.TILE), Vector2(cells.size * Room.TILE))


func frozen() -> bool:
	return _frozen


func _physics_process(delta: float) -> void:
	var stopped := TimeStop.active()
	if stopped != _frozen:
		_frozen = stopped
		for s in _shapes:
			s.set_deferred("disabled", not _frozen)
	if not _frozen:
		_t += delta
		var p := get_tree().get_first_node_in_group("player") as Player
		if p != null and not p.dead and pixel_rect().intersects(p.body_rect()):
			p.water_push = PUSH
	_sheet.time = _t
	_sheet.tint = HELD if _frozen else Color.WHITE
	if _under_sheet != null:
		_under_sheet.time = _t
		_under_sheet.tint = _sheet.tint
	queue_redraw()
	if _under != null:
		_under.queue_redraw()


## Where the water lands, under its cells' top left corner (px).
func foot() -> float:
	return float((cells.size.y + below) * Room.TILE)


func _draw() -> void:
	var w := cells.size.x * Room.TILE
	var h := cells.size.y * Room.TILE
	_draw_lip(w)
	_draw_feed(w)
	for at in _corners:
		_draw_corner(at, w)
	if below == 0:
		_draw_runoff(w, h)
		_draw_boil(self, w, h, FOAM)
	if great():
		# The cloud it stands in, lit from inside: its middle is level with the banks.
		var bank := float(_corners[0].y * Room.TILE) if not _corners.is_empty() else foot()
		var reach := Vector2(w * 0.5 + 84.0, 74.0)
		draw_texture_rect(GreatBud.air(), Rect2(Vector2(w * 0.5, bank + 6.0) - reach, reach * 2.0), false, Color(LIGHT, CLOUD_ALPHA))
	_draw_mist(w, foot())
	# Out of a pit the mist drifts up over the floor on both sides.
	if not _corners.is_empty():
		_draw_mist(w, float(_corners[0].y * Room.TILE), 34.0, true)
	# Clock-glyph droplets drifting down: the sign that time holds this water.
	for j in 3:
		var gy := fmod(_t * 40.0 + j * h / 3.0, h)
		var gx := w * (0.25 + 0.25 * j)
		_glyph(Vector2(gx, gy), Color(GLYPH, 0.75 if _frozen else 0.45))
	if _frozen:
		# The footholds: droplets set into pale ledges.
		for row: int in foothold_rows():
			var fy := float(row - cells.position.y) * Room.TILE
			draw_rect(Rect2(0, fy, w, 2.0), Color(FOAM, 0.9))
			draw_rect(Rect2(0, fy + 2.0, w, 1.0), Color(FROZEN, 0.6))
			for i in int(w / 4.0):
				draw_rect(Rect2(i * 4.0 + 1.0, fy + 3.0, 1.0, 1.5), Color(FOAM, 0.7))


## Where it leaves the stone: a broken mouth in the roof, or in the open a crest
## of foam that rolls over the edge. Uneven either way.
func _draw_lip(w: float) -> void:
	var x := 0.0
	var i := 0
	while x < w:
		var long := minf(3.0 + floorf(FallSheet.hash01(i, 41) * 8.0), w - x)
		if roofed:
			# Teeth of dark stone, deepest in the middle where the roof has given way.
			var mid := 1.0 - absf((x + long * 0.5) / w * 2.0 - 1.0)
			var deep := roundf(4.0 + 9.0 * sqrt(mid) + FallSheet.hash01(i, 42) * 3.0)
			draw_rect(Rect2(x, 0, long, deep), MOUTH)
		else:
			var top := roundf(FallSheet.hash01(i, 42) * 4.0)
			# The crest stands highest in the middle.
			top = roundf(top * 0.5 - 2.0 + absf((x + long * 0.5) / w * 2.0 - 1.0) * 3.0)
			top += roundf(0.5 + 0.5 * sin(_t * 5.0 + i * 1.7))
			top += crest_at(x + long * 0.5)
			# White where it breaks, and glass between.
			var broken := crest() == 0.0 or FallSheet.hash01(i, 47) > 0.45
			draw_rect(Rect2(x, top, long, 2.0 if broken else 1.0), Color(FOAM if broken else Color("84cbd6"), 0.9 if broken else 0.6))
			draw_rect(Rect2(x, top + 2.0, long - 1.0, 1.0 + FallSheet.hash01(i, 43) * (9.0 if broken and crest() > 0.0 else 4.0)), Color("84cbd6", 0.7 if broken else 0.35))
		x += long
		i += 1


## The shallow stream that runs over the floor to an open lip.
func _draw_feed(w: float) -> void:
	for side in 2:
		var long := float(_fed[side] * Room.TILE)
		if long <= 0.0:
			continue
		var out := -1.0 if side == 0 else 1.0
		var edge := 0.0 if side == 0 else w
		var d := 0.0
		while d < long:
			# It thins away from the lip, and breaks up at its far end.
			var near := 1.0 - d / long
			var x := edge + out * d - (4.0 if side == 0 else 0.0)
			if near > 0.35 or FallSheet.hash01(int(d), 44) < near * 2.4:
				draw_rect(Rect2(x, 0, 4, 2), Color(FallSheet.WATER.tones[2], 0.35 + 0.5 * near))
				# Light runs along it toward the lip.
				if FallSheet.hash01(int((d + _t * 70.0) / 9.0), 45) > 0.55:
					draw_rect(Rect2(x, 0, 4, 1), Color(FallSheet.WATER.thread, 0.25 + 0.6 * near))
			d += 4.0


## Water breaking on a corner of stone it falls past, and running down its face.
func _draw_corner(at: Vector2i, w: float) -> void:
	var y := float(at.y * Room.TILE)
	var out := -1.0 if at.x == 0 else 1.0
	var edge := 0.0 if at.x == 0 else w
	for i in 6:
		var d := i * 4.0
		var x := edge + out * d - (4.0 if at.x == 0 else 0.0)
		var beat := 0.5 + 0.5 * sin(_t * (5.0 + i % 3) + i * 1.9 + at.x)
		var high := roundf((1.0 - i / 6.0) * (2.0 + 3.0 * beat))
		if high > 0.0:
			draw_rect(Rect2(x, y - high, 4, high), Color(FallSheet.WATER.tones[3], 0.75))
			draw_rect(Rect2(x, y - high, 3, 1), Color(FOAM, 0.9 - 0.1 * i))
	# Drops thrown off it.
	for i in 3:
		var phase := fmod(_t * (1.1 + 0.2 * i) + i * 0.37 + at.x * 0.21, 1.0)
		draw_rect(Rect2(roundf(edge + out * (3.0 + phase * (12.0 + 5.0 * i))), roundf(y - 3.0 - 40.0 * phase * (1.0 - phase)), 1, 1), Color(FOAM, 1.0 - phase))


## What runs off over the open floor at its foot: a thin skin of water with foam
## carried outward on it.
func _draw_runoff(w: float, y: float) -> void:
	for side in 2:
		if not _open[side]:
			continue
		var out := -1.0 if side == 0 else 1.0
		var edge := 0.0 if side == 0 else w
		var d := 0.0
		while d < RUNOFF:
			var near := 1.0 - d / RUNOFF
			var x := edge + out * d - (3.0 if side == 0 else 0.0)
			var high := 1.0 + roundf(near * (2.5 + sin(_t * 4.0 + d * 0.5)))
			draw_rect(Rect2(x, y - high, 3, high), Color(FallSheet.WATER.tones[3], 0.3 + 0.55 * near))
			if FallSheet.hash01(int((d - _t * 26.0) / 5.0), 46 + side) > 0.5:
				draw_rect(Rect2(x, y - high, 3, 1), Color(FOAM, 0.25 + 0.7 * near))
			d += 3.0


## The water on its way through a pit's open rows, and where it lands in it.
func _draw_under() -> void:
	var w := float(cells.size.x * Room.TILE)
	# Dimmer than open foam, so the spikes stand out from it.
	_draw_boil(_under, w, foot(), Color("4590a0"))


## Heaving lumps of white water, shaded under and lit on top.
func _draw_boil(on: CanvasItem, w: float, y: float, top: Color) -> void:
	# It heaps up past the sheet's sides where the floor is open.
	var from := -6.0 if _open[0] else 0.0
	var to := w + (6.0 if _open[1] else 0.0)
	var n := maxi(4, int((to - from) / 6.0))
	for i in n:
		var c := FallSheet.lump(i, n, to - from, BOIL, _t)
		var left := maxf(from + c.x, from)
		var right := minf(from + c.x + c.y, to)
		FallSheet.blob(on, Rect2(left, y - c.z, right - left, c.z), Color("2e6a7a"))
		FallSheet.blob(on, Rect2(left, y - c.z, right - left - 1.0, maxf(2.0, c.z * 0.55)), Color(top, 0.92))


## Mist climbing off the foot in flat steps, and spray thrown out of it on arcs.
func _draw_mist(w: float, y: float, out := 10.0, beside := false) -> void:
	for layer in 3:
		var x := -out
		while x < w + out:
			# Low and thin past the sides, uneven across the top.
			var past := clampf(maxf(-x, x + 4.0 - w) / out, 0.0, 1.0)
			var high := MIST_HIGH * (GREAT_MIST if great() else 1.0) * (1.0 - layer * 0.28) * (1.0 - past)
			high *= 0.72 + 0.28 * sin(x * 0.19 + layer * 2.0 + _t * (0.7 + layer * 0.3))
			high = roundf(high)
			if high > 0.0 and not (beside and x > -4.0 and x < w):
				draw_rect(Rect2(x, y - high, 4, high), Color(FOAM, 0.06))
			x += 4.0
	if beside:
		return
	for i in int(w / SPRAY_EVERY):
		var phase := fmod(_t * (0.9 + 0.2 * (i % 4)) + FallSheet.hash01(i, 51), 1.0)
		var x := FallSheet.hash01(i, 52) * w + (phase - 0.5) * 16.0 * (1.0 if i % 2 == 0 else -1.0)
		var up := 8.0 + 18.0 * FallSheet.hash01(i, 53)
		var size := 1.5 if i % 3 == 0 else 1.0
		draw_rect(Rect2(roundf(x), roundf(y - 3.0 - 4.0 * up * phase * (1.0 - phase)), size, size), Color(FOAM, 1.0 - phase * phase))


## A tiny clock face: a ring of four dots and two hands.
func _glyph(at: Vector2, c: Color) -> void:
	for d: Vector2 in [Vector2(0, -2), Vector2(2, 0), Vector2(0, 2), Vector2(-2, 0)]:
		draw_rect(Rect2(at + d - Vector2(0.25, 0.25), Vector2(0.5, 0.5)), c)
	draw_rect(Rect2(at + Vector2(-0.25, -1.5), Vector2(0.5, 1.5)), c)
	draw_rect(Rect2(at + Vector2(0, -0.25), Vector2(1.0, 0.5)), c)
