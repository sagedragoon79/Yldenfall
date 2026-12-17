class_name HydraGeyser
extends Node2D
## The Haar Wyrm's roaring geyser (design bible 8.4): a pressurised jet of boiling
## water and steam forced out of one head's jaws in a straight line. It is not a
## cone: it shoots out from the mouth at one width, holds with pressure surges
## and rolling vortices running down it, and breaks into rising steam where it
## strikes. The line is locked before it fires, so you dodge it by leaving the
## line. It hits once, hard, and throws you back; it can't be parried.
##
## Where it strikes the ground, boiling water sheets along it downstream (pass 741):
## a low, brief wash, so a hero with his back to a wall, who has no ground to step
## onto away from the head, is answered by jumping it.

## What its blow is made of (design bible 5.6).
const DAMAGE_KIND := DamageKind.FIRE
const WIDTH := 18.0
## How fast the jet shoots out, and how long it holds and retracts.
const EXTEND_SPEED := 1100.0
const HOLD := 1.4
const RETRACT := 0.3
const DAMAGE := 18
## The wash where it strikes the ground (pass 741): boiling water sheeting along the
## ground downstream of the strike. It is a front that runs out and is gone, not a pool
## that lies there: 14 px tall, so a jump (68.6 px) clears it, and it passes any one
## place in a few hundredths, so the jump is timed to the jet landing, not held.
const WASH_REACH := 64.0
const WASH_HEIGHT := 14.0
const WASH_SPEED := 800.0
const WASH_FRONT := 26.0
const WASH_HOLD := WASH_REACH / WASH_SPEED
const WASH_DAMAGE := 10
const CORE := Color("f6fbff")
const WATER := Color("9fd4f2")
const WATER_DEEP := Color("4a8fc4")
const STEAM := Color("e8eef0")
const STEAM_HOT := Color("fff3e0")

## Where it comes from (the head, so it stays on the jaws) and its line.
var head: Node2D
var mouth := Vector2.ZERO
var dir := Vector2.DOWN
## The arena it is cut off by (world px).
var bounds := Rect2(0, 0, 960, 320)
## The cistern's pit, sunk under the arena's floor: a line that comes down on its mouth
## runs on into it, so the pit is no shelter from the jet (no size: no pit).
var pit := Rect2()

var _time := 0.0
var _hit := false
var _wash_hit := false
var _max := 600.0


func _ready() -> void:
	z_index = 4
	dir = dir.normalized()
	_place()
	_max = _reach()


## How far the line runs before it leaves the arena, or the pit under it.
func _reach() -> float:
	return reach_of(mouth, dir, bounds, pit)


## How far a line from `from` along `along` runs before it leaves `arena`, or the `sunk`
## pit under it when it comes down on the pit's mouth. The Wyrm's tell marks where the
## jet will strike with this (pass 725).
static func reach_of(from: Vector2, along: Vector2, arena: Rect2, sunk: Rect2) -> float:
	var best := exit_of(from, along, arena)
	var at := from + along * best
	if sunk.size.x > 0.0 and along.y > 0.0 and absf(at.y - sunk.position.y) < 1.0 and at.x > sunk.position.x and at.x < sunk.end.x:
		best = exit_of(from, along, sunk)
	return best


## How far along the line it leaves `r`.
static func exit_of(from: Vector2, along: Vector2, r: Rect2) -> float:
	var best := 2000.0
	for axis in 2:
		var d := along[axis]
		if absf(d) < 0.0001:
			continue
		var edge := r.end[axis] if d > 0.0 else r.position[axis]
		var t := (edge - from[axis]) / d
		if t > 0.0:
			best = minf(best, t)
	return best


func _place() -> void:
	if is_instance_valid(head) and head.has_method("mouth_point"):
		mouth = head.mouth_point()
	global_position = mouth
	rotation = dir.angle()


## How far out the jet reaches now.
func length() -> float:
	if _time < HOLD:
		return minf(_time * EXTEND_SPEED, _max)
	return _max


## Where the jet begins: once it stops, it lets go of the jaws and runs off.
func _start() -> float:
	if _time < HOLD:
		return 0.0
	return _max * clampf((_time - HOLD) / RETRACT, 0.0, 1.0)


func done() -> bool:
	return _time >= HOLD + RETRACT


## When the jet's tip arrives at the end of its line.
func struck_at() -> float:
	return _max / EXTEND_SPEED


## The ground a line from `from` along `along` ends on, if it ends on ground at all: the
## arena's floor, or the sunken cistern's bed where the line comes down into the pit.
## A line that runs out through a wall strikes no ground and washes nowhere (-1).
static func ground_of(from: Vector2, along: Vector2, arena: Rect2, sunk: Rect2) -> float:
	if along.y <= 0.0:
		return -1.0
	var at := from + along * reach_of(from, along, arena, sunk)
	if sunk.size.x > 0.0 and absf(at.y - sunk.end.y) < 1.0:
		return sunk.end.y
	if absf(at.y - arena.end.y) < 1.0:
		return arena.end.y
	return -1.0


## Where the wash lies at its full run (pass 741): along the ground from where the line
## strikes, downstream of it, or to both sides of a line that comes down near straight.
## The Wyrm's tell marks this from the first frame it locks. Empty where nothing lands.
static func wash_of(from: Vector2, along: Vector2, arena: Rect2, sunk: Rect2) -> Rect2:
	var y := ground_of(from, along, arena, sunk)
	if y < 0.0:
		return Rect2()
	var x := (from + along * reach_of(from, along, arena, sunk)).x
	var side := signf(along.x) if absf(along.x) > 0.25 else 0.0
	var a := x - (0.0 if side > 0.0 else WASH_REACH)
	var b := x + (0.0 if side < 0.0 else WASH_REACH)
	a = maxf(a, arena.position.x)
	b = minf(b, arena.end.x)
	return Rect2(a, y - WASH_HEIGHT, maxf(b - a, 0.0), WASH_HEIGHT)


## True if the jet's line, as long as it is now, touches `r`.
func touches(r: Rect2) -> bool:
	var a := _start()
	var b := length()
	var d := a
	while d <= b:
		var pt := mouth + dir * d
		if Rect2(pt - Vector2(WIDTH, WIDTH) * 0.5, Vector2(WIDTH, WIDTH)).intersects(r):
			return true
		d += 6.0
	return false


## The front of boiling water running along the ground from where it strikes (pass 741),
## where it has reached now. Empty before it lands and once it has run out.
func wash_rect() -> Rect2:
	var full := wash_of(mouth, dir, bounds, pit)
	if full.size.x <= 0.0:
		return Rect2()
	var age := _time - struck_at()
	if age < 0.0 or age > WASH_HOLD:
		return Rect2()
	var x := (mouth + dir * _max).x
	var run := WASH_SPEED * age
	var a := x - run
	var b := x + run
	if full.position.x >= x - 1.0:
		a = maxf(b - WASH_FRONT, x)
	elif full.end.x <= x + 1.0:
		b = minf(a + WASH_FRONT, x)
	else:
		# A line that comes down near straight sheets both ways: two fronts, one rect.
		a = maxf(a, full.position.x)
		b = minf(b, full.end.x)
	a = maxf(a, full.position.x)
	b = minf(b, full.end.x)
	return Rect2(a, full.position.y, maxf(b - a, 1.0), full.size.y)


func _physics_process(delta: float) -> void:
	if TimeStop.active():
		return  # held still by the Stillstone
	_time += delta
	_place()
	var p := get_tree().get_first_node_in_group("player") as Player
	if not _hit and p != null and not p.dead and _time < HOLD and touches(p.body_rect()):
		_hit = true
		p.receive_attack(DAMAGE, self, false)
	if not _wash_hit and p != null and not p.dead:
		var wash := wash_rect()
		if wash.size.x > 1.0 and wash.intersects(p.body_rect()):
			_wash_hit = true
			p.receive_attack(WASH_DAMAGE, self, false)
	if done():
		queue_free()
	queue_redraw()


func _draw() -> void:
	var a := _start()
	var b := length()
	if b <= a:
		return
	var t := _time
	# Pressure surges: the jet swells a little in pulses as it holds.
	var surge := 1.0 + 0.12 * maxf(0.0, sin(t * 14.0))
	var hw := WIDTH * 0.5 * surge
	# Turbulence held tight around the stream, then the stream, then its core.
	draw_rect(Rect2(a, -hw - 3.0, b - a, hw * 2.0 + 6.0), Color(STEAM, 0.35))
	draw_rect(Rect2(a, -hw, b - a, hw * 2.0), Color(WATER_DEEP, 0.85))
	draw_rect(Rect2(a, -hw + 2.0, b - a, hw * 2.0 - 4.0), Color(WATER, 0.95))
	draw_rect(Rect2(a, -2.0, b - a, 4.0), CORE)
	# Rolling vortices of steam riding down the jet, always moving downstream.
	var spacing := 22.0
	var x := a + fmod(t * EXTEND_SPEED * 0.35, spacing)
	var i := 0
	while x < b:
		var side := 1.0 if i % 2 == 0 else -1.0
		var r := 4.0 + 2.0 * sin(x * 0.07 + t * 9.0)
		draw_circle(Vector2(x, side * (hw - 1.0)), r + 1.0, Color(STEAM, 0.55))
		draw_circle(Vector2(x - 1.0, side * (hw - 2.0)), r * 0.6, Color(Color.WHITE, 0.6))
		x += spacing
		i += 1
	# Heavy droplets thrown off the stream.
	for k in 10:
		var ph := fmod(t * 2.5 + k * 0.173, 1.0)
		var dx := a + fmod(k * 53.0 + t * 400.0, maxf(b - a, 1.0))
		var dy := (hw + 2.0 + ph * 10.0) * (1.0 if k % 2 == 0 else -1.0)
		draw_rect(Rect2(dx, dy, 2, 2), Color(WATER, 1.0 - ph))
	# At the jaws: the emission, a hot white flare.
	if a <= 0.0:
		draw_circle(Vector2(2, 0), hw + 3.0, Color(STEAM_HOT, 0.8))
		draw_circle(Vector2(2, 0), hw * 0.6, Color(CORE, 0.95))
	# The wash running along the ground from where it strikes (pass 741): a front of
	# boiling water with steam coming off it, and a thinning tail behind it, drawn
	# upright in the world from the strike.
	var wash := wash_rect()
	if wash.size.x > 1.0:
		draw_set_transform(Vector2(_max, 0), -rotation)
		var o := mouth + dir * _max
		var x0 := wash.position.x - o.x
		var x1 := wash.end.x - o.x
		var base := wash.end.y - o.y
		var fade := 1.0 - pow(clampf((_time - struck_at()) / WASH_HOLD, 0.0, 1.0), 2.0)
		# The tail: what has already passed, lying thin and draining.
		draw_rect(Rect2(minf(x0, 0.0), base - 3.0, maxf(absf(x1), absf(x0)), 3.0), Color(WATER_DEEP, 0.35 * fade))
		# The front itself.
		draw_rect(Rect2(x0, base - 5.0, x1 - x0, 5.0), Color(WATER_DEEP, 0.95 * fade))
		draw_rect(Rect2(x0, base - 8.0, x1 - x0, 3.0), Color(WATER, 0.95 * fade))
		var step := 7.0
		var wx := x0 + fmod(t * 120.0, step)
		while wx < x1:
			var hh := 5.0 + 6.0 * absf(sin(wx * 0.09 + t * 7.0))
			draw_rect(Rect2(wx, base - 8.0 - hh, 3.0, hh), Color(STEAM, 0.6 * fade))
			draw_rect(Rect2(wx, base - 6.0, 2.0, 2.0), Color(CORE, 0.8 * fade))
			wx += step
		draw_set_transform(Vector2.ZERO)
	# Where it strikes: spray and steam breaking up and rising (drawn upright).
	if _time < HOLD and b >= _max - 1.0:
		draw_set_transform(Vector2(b, 0), -rotation)
		for k in 7:
			var ph := fmod(t * 1.8 + k * 0.141, 1.0)
			draw_circle(Vector2(sin(k * 2.3) * 14.0 * ph, -ph * 46.0), 4.0 + ph * 9.0, Color(STEAM, (1.0 - ph) * 0.7))
		for k in 6:
			var ph := fmod(t * 3.0 + k * 0.2, 1.0)
			draw_rect(Rect2(cos(k * 1.1) * 18.0 * ph, -sin(k * 0.7 + 0.5) * 20.0 * ph, 2, 2), Color(WATER, 1.0 - ph))
		draw_set_transform(Vector2.ZERO)
