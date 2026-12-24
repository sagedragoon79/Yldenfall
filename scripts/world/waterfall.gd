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

var _under: Node2D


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
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	if below > 0:
		_under = Node2D.new()
		_under.z_index = -3  # behind the spikes
		_under.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		_under.draw.connect(_draw_under)
		add_child(_under)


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
	queue_redraw()
	if _under != null:
		_under.queue_redraw()


## Where the water lands, under its cells' top left corner (px).
func foot() -> float:
	return float((cells.size.y + below) * Room.TILE)


func _draw() -> void:
	var w := cells.size.x * Room.TILE
	var h := cells.size.y * Room.TILE
	FallSheet.draw(self, FallSheet.WATER, Rect2(0, 0, w, h), _t, HELD if _frozen else Color.WHITE, BODY_ALPHA)
	_draw_lip(w)
	if below == 0:
		_draw_boil(self, w, h, FOAM)
	_draw_mist(w)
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


## Where it leaves the stone: a dark slot with the water bulging out of it, or in
## the open a crest of foam that rolls over the edge. Uneven either way.
func _draw_lip(w: float) -> void:
	if roofed:
		draw_rect(Rect2(0, 0, w, 3), Color("0d131c"))
		draw_rect(Rect2(0, 3, w, 5), Color("0d131c", 0.5))
		draw_rect(Rect2(0, 8, w, 6), Color("0d131c", 0.25))
	var x := 0.0
	var i := 0
	while x < w:
		var long := minf(3.0 + floorf(FallSheet.hash01(i, 41) * 8.0), w - x)
		var top := roundf(FallSheet.hash01(i, 42) * 4.0)
		if not roofed:
			# The crest stands highest in the middle.
			top = roundf(top * 0.5 - 2.0 + absf((x + long * 0.5) / w * 2.0 - 1.0) * 3.0)
		top += roundf(0.5 + 0.5 * sin(_t * 5.0 + i * 1.7))
		if roofed:
			if x >= 3.0 and x + long <= w - 3.0:
				draw_rect(Rect2(x, top + 2.0, long, 1), Color("4590a0", 0.7))
		else:
			draw_rect(Rect2(x, top, long, 2), Color(FOAM, 0.9))
			draw_rect(Rect2(x, top + 2.0, long - 1.0, 1.0 + FallSheet.hash01(i, 43) * 4.0), Color("84cbd6", 0.7))
		x += long
		i += 1


## The water on its way through a pit's open rows, and where it lands in it.
func _draw_under() -> void:
	var w := float(cells.size.x * Room.TILE)
	var h := float(cells.size.y * Room.TILE)
	# The sheet carries on where the one above it stops.
	FallSheet.draw(_under, FallSheet.WATER, Rect2(0, h, w, foot() - h), _t - h / FallSheet.WATER.speed, HELD if _frozen else Color.WHITE, BODY_ALPHA)
	# Dimmer than open foam, so the spikes stand out from it.
	_draw_boil(_under, w, foot(), Color("4590a0"))


## Heaving lumps of white water, shaded under and lit on top.
func _draw_boil(on: CanvasItem, w: float, y: float, top: Color) -> void:
	var n := maxi(4, int(w / 6.0))
	for i in n:
		var c := FallSheet.lump(i, n, w, BOIL, _t)
		var left := maxf(c.x, 0.0)
		var right := minf(c.x + c.y, w)
		FallSheet.blob(on, Rect2(left, y - c.z, right - left, c.z), Color("2e6a7a"))
		FallSheet.blob(on, Rect2(left, y - c.z, right - left - 1.0, maxf(2.0, c.z * 0.55)), Color(top, 0.92))


## Mist climbing off the foot in flat steps, and spray thrown out of it on arcs.
func _draw_mist(w: float) -> void:
	var y := foot()
	var out := 10.0
	for layer in 3:
		var x := -out
		while x < w + out:
			# Low and thin past the sides, uneven across the top.
			var past := clampf(maxf(-x, x + 4.0 - w) / out, 0.0, 1.0)
			var high := MIST_HIGH * (1.0 - layer * 0.28) * (1.0 - past)
			high *= 0.72 + 0.28 * sin(x * 0.19 + layer * 2.0 + _t * (0.7 + layer * 0.3))
			high = roundf(high)
			if high > 0.0:
				draw_rect(Rect2(x, y - high, 4, high), Color(FOAM, 0.06))
			x += 4.0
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
