class_name GravityDrift
extends Node2D
## A pocket where the Everbloom's pull is wrong (the Evercrown, design bible 8.9; legend
## `v`, a rectangle of cells). Inside it the player weighs a fraction of what
## they should: they fall slowly, and a jump carries them about two and a half
## times as high, up ledges no jump could reach. Leave the pocket mid-flight
## and the true pull takes hold again. Drawn as air that rises in strands of light
## (`DriftAir`) from a broken seam in the floor, with motes riding up it (bible 12.237).

## How much of their weight the player keeps inside (gravity and top fall speed).
const PULL := 0.4
const MOTE := Color("a8f0ec")
const TAIL := Color("5a9cc0")
## A mote to every MOTE_EVERY square px of the pocket, rising at RISE px/s or a little
## more on a winding path, with a tail TAIL_STEPS steps of 2 px long under it.
const MOTE_EVERY := 900.0
const RISE := 34.0
const TAIL_STEPS := 7
## The seam's light over the floor: how high it stands (px), and the most of it that shows.
const POOL := 30.0
const POOL_A := 0.7

## The pocket's cells (tiles).
var cells := Rect2i()

var air: DriftAir

var _t := 0.0


func _ready() -> void:
	z_index = -1
	position = Vector2(cells.position * Room.TILE)
	_t = float(cells.position.x % 7) * 3.1
	air = DriftAir.new()
	air.size = pixel_rect().size
	air.seed_at = float(posmod(cells.position.x * 5 + cells.position.y * 11, DriftAir.GRAIN))
	air.show_behind_parent = true
	add_child(air)


func pixel_rect() -> Rect2:
	return Rect2(Vector2(cells.position * Room.TILE), Vector2(cells.size * Room.TILE))


func _physics_process(delta: float) -> void:
	_t += delta
	air.show_at(_t)
	var p := get_tree().get_first_node_in_group("player") as Player
	# The body's centre decides: half in, half out still floats.
	if p != null and not p.dead and pixel_rect().has_point(p.body_rect().get_center()):
		p.gravity_scale = PULL
	queue_redraw()


## The seam in the floor the air comes out of, as runs of broken light: each [x, length,
## share of the light], in half px, over a pocket `w` px wide. Longest near the middle.
static func seam(w: float) -> Array:
	var out := []
	var x := 3.0
	var i := 0
	while x < w - 3.0:
		var mid := 1.0 - absf(x / w * 2.0 - 1.0)
		var run := minf(2.0 + float((i * 7) % 5) + roundf(mid * 7.0), w - 3.0 - x)
		out.append([x, run, 0.35 + 0.65 * mid])
		x += run + 1.5 + float((i * 5) % 4)
		i += 1
	return out


## Where mote `i` of a pocket `w` by `h` px is after `t` seconds, `back` px down its path.
static func mote_at(i: int, w: float, h: float, t: float, back := 0.0) -> Vector2:
	var speed := RISE * (0.8 + float((i * 37) % 10) / 12.0)
	var y := h - fmod(t * speed + float((i * 131) % 977), h) + back
	var lane := 8.0 + fmod(float(i * 53 % 997), maxf(w - 16.0, 1.0))
	return Vector2(clampf(lane + sin(y * 0.045 + i * 1.9) * 7.0, 1.0, w - 2.0), y)


func _draw() -> void:
	var w := float(cells.size.x * Room.TILE)
	var h := float(cells.size.y * Room.TILE)
	_draw_seam(w, h)
	for i in int(w * h / MOTE_EVERY) + 3:
		var head := mote_at(i, w, h, _t)
		var k := clampf(minf(head.y, h - head.y) / 30.0, 0.0, 1.0)
		# The tail lies along the path it came up, so it leads the eye upward.
		for s in range(TAIL_STEPS, 0, -1):
			var at := mote_at(i, w, h, _t, s * 2.0)
			if at.y < h:
				draw_rect(Rect2(at.snapped(Vector2(0.5, 0.5)), Vector2(0.5 if s > 3 else 1.0, 2.0)), Color(TAIL, 0.6 * k * (1.0 - float(s) / (TAIL_STEPS + 1))))
		var big := 1.5 if i % 3 == 0 else 1.0
		draw_rect(Rect2(head.snapped(Vector2(0.5, 0.5)), Vector2(big, big)), Color(MOTE, 0.95 * k))


## The seam in the floor under the pocket, with its light standing over it. A pocket that
## ends in open air has none.
func _draw_seam(w: float, h: float) -> void:
	var room := get_parent() as Room
	if room == null or room.is_solid_at(position + Vector2(w * 0.5, h + 2.0)):
		# The upper half of a soft light centred on the seam (the texture FoeGlow falls off in).
		var half := Vector2(floorf(w * 0.55), POOL)
		draw_texture_rect_region(FoeGlow.texture_for(half), Rect2(w * 0.5 - half.x, h - POOL, half.x * 2.0, POOL),
				Rect2(0, 0, half.x * 2.0, POOL), Color(TAIL, POOL_A * (0.9 + 0.1 * sin(_t * 2.1))))
	for part: Array in seam(w):
		var x: float = part[0]
		if room != null and not room.is_solid_at(position + Vector2(x, h + 2.0)):
			continue
		var beat := 0.85 + 0.15 * sin(_t * 2.1 + x * 0.3)
		var k: float = part[2] * beat
		draw_rect(Rect2(x, h - 1.0, part[1], 1.0), Color(TAIL, k))
		draw_rect(Rect2(x + 0.5, h - 1.5, maxf(part[1] - 1.0, 0.5), 1.0), Color(MOTE, k))
