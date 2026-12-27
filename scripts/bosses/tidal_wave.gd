class_name TidalWave
extends Node2D
## A wave the Drowned Warden raises (design bible 8.10): a wall of water that
## runs across the surface of the Wellspring. It hits anything at the surface or
## standing level with it, once, for DAMAGE; jump it, or dive under it. It can't
## be parried. The origin is on the surface at its foot.
##
## It does not stop at the pool's edge (pass 716): it breaks over the steps and
## washes across the ledge beyond, its foot on the stone, until it meets a wall.
## The ledges were out of reach of everything the Warden had.

const SPEED := 230.0
const HEIGHT := 40.0
## How far below the surface it reaches (a body deeper than this is safe).
const DEPTH := 24.0
const WIDTH := 28.0
## How high over the surface it can climb (the ledges stand 80 px over the Wellspring), and
## how fast its foot rises onto a step or falls back to the water.
const CLIMB_MAX := 96.0
const CLIMB_SPEED := 600.0
const DAMAGE := 16
## The water under its back, the sheet's own.
const DEEP := Color("185262")

## Its sheet: FRAMES cells in a row, DENSITY art pixels to a world pixel, its foot at FOOT.
const SHEET: Texture2D = preload("res://assets/vfx/tidal_wave.png")
const CELL := Vector2(232, 112)
const FOOT := Vector2(160, 100)
const DENSITY := 2.0
const FRAMES := 8
const FPS := 14.0
## The width of a column it is laid down in, and the run over which its back rises (world px).
const COLUMN := 2.0
const GROWS_OVER := 26.0

var dir := 1.0
## The run of the surface it can cross, in x (room pixels).
var lane := Vector2(0, 640)
var speed := SPEED
var _hit := false
var _t := 0.0
## The water's surface: where it was raised.
var _surface := INF
## Its animation's own clock, which a stopped time holds.
var _anim := 0.0
## Where it was raised (x), and the way its foot has come, as far back as its tail reaches.
var _from := 0.0
var _trail := PackedVector2Array()


func _ready() -> void:
	z_index = 2


func hit_rect() -> Rect2:
	return Rect2(global_position.x - WIDTH * 0.5, global_position.y - HEIGHT, WIDTH, HEIGHT + DEPTH)


func _physics_process(delta: float) -> void:
	_t += delta
	if TimeStop.active():
		queue_redraw()
		return
	_anim += delta
	if _surface == INF:
		_surface = global_position.y
		_from = global_position.x
	global_position.x += dir * speed * delta
	var foot := _ground()
	if foot == INF:
		# A wall: it breaks there.
		queue_free()
		return
	global_position.y = move_toward(global_position.y, foot, CLIMB_SPEED * delta)
	_trail.append(global_position)
	if (global_position.x - _trail[0].x) * dir > FOOT.x / DENSITY + 8.0:
		_trail.remove_at(0)
	# It rises out of the water over its first tenth of a second.
	if not _hit and _t > 0.1:
		var p := get_tree().get_first_node_in_group("player") as Player
		if p != null and not p.dead and hit_rect().intersects(p.body_rect()):
			_hit = true
			p.receive_attack(DAMAGE, self, false)
	if global_position.x < lane.x - WIDTH or global_position.x > lane.y + WIDTH:
		queue_free()
	queue_redraw()


## The top of whatever stands in the water under it: the surface, a step or a ledge. INF at a wall.
func _ground() -> float:
	return ground_at(global_position.x)


func ground_at(x: float) -> float:
	var room := get_parent() as Room
	if room == null:
		return _surface
	var y := _surface
	while room.is_solid_at(Vector2(x, y - 1.0)):
		y -= Room.TILE
		if y < _surface - CLIMB_MAX:
			return INF
	return y


## The frame of the sheet showing.
func frame() -> int:
	return int(_anim * FPS) % FRAMES


## Where the water stood in the column `behind` px back from its foot as it passed (room y).
func foot_behind(behind: float) -> float:
	if behind <= 0.0 or _trail.is_empty():
		return global_position.y
	var x := global_position.x - dir * behind
	for i in range(_trail.size() - 1, -1, -1):
		var a := _trail[i]
		if (a.x - x) * dir <= 0.0:
			var b := _trail[i + 1] if i + 1 < _trail.size() else global_position
			return a.y if is_equal_approx(a.x, b.x) else lerpf(a.y, b.y, clampf((x - a.x) / (b.x - a.x), 0.0, 1.0))
	return _trail[0].y


## How much of its height the column `behind` px back stands at: the back is drawn up out of
## the water from where the wave was raised, and never reaches back past that.
func grown_behind(behind: float) -> float:
	var ran := absf(global_position.x - _from)
	return smoothstep(0.0, 1.0, clampf((ran + WIDTH * 0.5 - behind) / GROWS_OVER, 0.0, 1.0))


## One painted surge (assets/vfx/tidal_wave.png, tools/art/wavegen.py; design bible 12.230),
## laid down in columns: the crest stands on its foot, and each column of the back on the
## water, the step or the ledge it has just run over, so it pours over an edge unbroken.
func _draw() -> void:
	var rise := minf(1.0, _t / 0.1)
	var cell := Rect2(frame() * CELL.x, 0.0, COLUMN * DENSITY, CELL.y)
	var x := 0.0
	while x < CELL.x / DENSITY:
		var ahead := x + COLUMN * 0.5 - FOOT.x / DENSITY
		var k := rise * grown_behind(-ahead)
		if k > 0.0:
			var foot := roundf(foot_behind(-ahead) - global_position.y)
			var left := ahead * dir - COLUMN * 0.5
			# Falling back off an edge, the water under it reaches down to the pool.
			var under := _under(global_position.x + ahead * dir) - global_position.y
			if ahead < WIDTH * 0.5 and under > foot + 1.0:
				draw_rect(Rect2(left, foot, COLUMN, under - foot), DEEP)
			cell.position.x = frame() * CELL.x + x * DENSITY
			var up := FOOT.y / DENSITY * k
			var down := (CELL.y - FOOT.y) / DENSITY
			# Mirrored by its width, so a wave running left is the same wave.
			draw_texture_rect_region(SHEET, Rect2(left, foot - up, COLUMN * dir, up), Rect2(cell.position, Vector2(cell.size.x, FOOT.y)))
			draw_texture_rect_region(SHEET, Rect2(left, foot, COLUMN * dir, down),
				Rect2(cell.position + Vector2(0.0, FOOT.y), Vector2(cell.size.x, CELL.y - FOOT.y)))
		x += COLUMN


## The top of the water or the stone at `x`, as `_ground` reads it; the surface at a wall.
func _under(x: float) -> float:
	var y := ground_at(x)
	return _surface if y == INF else y
