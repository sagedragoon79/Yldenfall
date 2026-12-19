class_name Rubble
extends Node2D
## A rock in the Foreman's fight. "thrown": a boulder he lobs in an arc.
## "fall": shaken loose from the ceiling. A falling rock first marks its spot
## (TELL seconds): it works loose at the ceiling, grit falls down the edges of its
## path, and the floor and any ledge under it are marked at its width. Then it drops.
## Either breaks on whatever it hits.

const GRAVITY := 700.0
const FALL_SPEED := 420.0
const TELL := 0.7
const RADIUS := 7.0
const DAMAGE := 16
const LIFETIME := 4.0
const ROCK := Color("aa6336")
const ROCK_LIGHT := Color("cd8c51")
const ROCK_DARK := Color("783c2b")
const OUTLINE := Color("120f19")
## The falling rock's tell: the bars and grit that mark where it lands.
const MARK := Color("f0c060")
const MARK_HEIGHT := 3.0
## How tall the flare at each end of a rock's mark stands: shorter than a guardian's own
## (`TellMark.POST`), because a rock is the smaller blow and several fall at once.
const MARK_POST := 8.0

var mode := "thrown"
var velocity := Vector2.ZERO
var room: Room
## For a falling rock: the floor height its shadow is drawn on.
var floor_y := 0.0
var _t := 0.0
var _spin := 0.0


## The launch velocity that carries a boulder from `from` to `to` in `flight` seconds.
static func launch(from: Vector2, to: Vector2, flight: float) -> Vector2:
	var d := to - from
	return Vector2(d.x / flight, d.y / flight - 0.5 * GRAVITY * flight)


func _ready() -> void:
	z_index = 1


func falling() -> bool:
	return mode == "fall" and _t >= TELL


func hit_rect() -> Rect2:
	return Rect2(global_position - Vector2(RADIUS, RADIUS), Vector2(RADIUS, RADIUS) * 2.0)


func _physics_process(delta: float) -> void:
	if TimeStop.active():
		return  # held still by the Stillstone
	_t += delta
	_spin += delta * 6.0
	if mode == "fall":
		if _t < TELL:
			queue_redraw()
			return
		velocity = Vector2(0, FALL_SPEED)
	else:
		velocity.y += GRAVITY * delta
	var next := global_position + velocity * delta
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null and not p.dead and Rect2(next - Vector2(RADIUS, RADIUS), Vector2(RADIUS, RADIUS) * 2.0).intersects(p.body_rect()):
		p.receive_attack(DAMAGE, self, false)
		_break(next)
		return
	# Falling rocks start inside the ceiling, so only the floor stops them.
	var blocked := room != null and room.is_solid_at(next)
	if mode == "fall":
		blocked = blocked and next.y >= floor_y - 4.0
	if blocked or _t > LIFETIME:
		_break(next)
		return
	global_position = next
	queue_redraw()


func _break(at: Vector2) -> void:
	var d := Dust.new()
	d.setup("debris")
	get_parent().add_child(d)
	d.global_position = at
	Sfx.play("crumble", 0.15, -6.0)
	queue_free()


## Where a falling rock is marked (pass 727): every place under it a hero can stand, the
## floor and any ledge on the way down (a rock falls through a ledge's planks). Each mark is
## as wide as the rock, from the tell's first frame: a hero whose body is outside it is missed.
func marks() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if mode != "fall":
		return out
	var x := global_position.x
	if room != null:
		var y := (floorf(global_position.y / Room.TILE) + 1.0) * Room.TILE
		while y < floor_y - 1.0:
			# The part of the rock's width that is over the ledge's planks.
			var from := INF
			var to := -INF
			for i in int(RADIUS * 2.0):
				var cx := x - RADIUS + i + 0.5
				if room.is_one_way_at(Vector2(cx, y + 1.0)):
					from = minf(from, cx - 0.5)
					to = maxf(to, cx + 0.5)
			if to > from:
				out.append(Rect2(from, y - MARK_HEIGHT, to - from, MARK_HEIGHT))
			y += Room.TILE
	out.append(Rect2(x - RADIUS, floor_y - MARK_HEIGHT, RADIUS * 2.0, MARK_HEIGHT))
	return out


func _draw_rock() -> void:
	var pts := PackedVector2Array()
	for i in 7:
		var a := i * TAU / 7.0
		pts.append(Vector2(cos(a), sin(a)) * (RADIUS + 1.0) * (0.85 + 0.15 * sin(i * 2.3)))
	draw_colored_polygon(pts, OUTLINE)
	var inner := PackedVector2Array()
	for v in pts:
		inner.append(v * 0.82)
	draw_colored_polygon(inner, ROCK)
	draw_circle(Vector2(-2, -2), RADIUS * 0.35, ROCK_LIGHT)
	draw_circle(Vector2(2, 2.5), RADIUS * 0.3, ROCK_DARK)


func _draw() -> void:
	if mode == "fall" and _t < TELL:
		# The tell (pass 727): the rock itself works loose at the ceiling, grit falls down the
		# two edges of its path, and every place under it a hero can stand is marked at the
		# rock's width from the first frame (a line of light and a flare at each end, drawn
		# through `TellMark` since pass 760; a shadow box, a bar and posts before).
		# Until then the tell was three specks of grit and a shadow that grew from 8 to 20 px
		# on the floor alone, black on a dark floor, under a 14 px rock: it could not be
		# seen, and a hero on a ledge had his mark on the floor beneath him.
		var k := _t / TELL
		var drop := floor_y - global_position.y
		for side: float in [-1.0, 1.0]:
			var ex := roundf(side * RADIUS) - (1.0 if side > 0.0 else 0.0)
			var y := RADIUS + fposmod(_t * 120.0, 10.0)
			while y < drop - 8.0:
				draw_rect(Rect2(ex, roundf(y), 1.0, 3.0), Color(MARK, 0.25 + 0.4 * k))
				y += 10.0
		for m in marks():
			var r := Rect2(m.position - global_position, m.size)
			TellMark.ground(self, r.position.x, r.end.y, r.size.x, MARK, k)
			if is_equal_approx(m.size.x, RADIUS * 2.0):
				for ex: float in [r.position.x + 1.0, r.end.x - 2.0]:
					TellMark.flare(self, ex, r.end.y, MARK_POST, MARK, k)
		# The rock, shaking harder as it comes free.
		var shake := Vector2(roundf(sin(_t * 70.0) * (0.5 + 1.5 * k)), roundf(2.0 * k))
		draw_set_transform(shake, sin(_t * 31.0) * 0.25 * k)
		_draw_rock()
		draw_set_transform(Vector2.ZERO)
		return
	draw_set_transform(Vector2.ZERO, _spin)
	_draw_rock()
	draw_set_transform(Vector2.ZERO)
