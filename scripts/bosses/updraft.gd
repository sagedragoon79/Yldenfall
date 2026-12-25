class_name Updraft
extends Node2D
## The wind under Skyrend's wings in its third phase (design bible 8.6): a
## column of rising air from the floor up past the hovering roc. While `active`
## and the centre of the player's body is in it, the player rides it up
## (Player.updraft; holding Down drops out) and their air moves come back.
## The column tops out above the bird's head, so a rider rises past it, hangs
## at the top and falls back onto its head: the pogo the duel is built on.
## Before it is active it only stirs the dust on the floor, the tell for where
## it will rise. Placed with its origin at the column's foot (on the floor).

## The speed (px/s) it carries a rider up at.
const LIFT := 240.0
const HALF_WIDTH := 28.0
const WIND := Color("c8e8ff")
const DUST := Color("9a96c4")
const DOWN := Color("ece8ed")
## The gusts that wind up the column (bible 12.217): how many, how much of the column each
## trails over, the steps it is drawn in, and the height of one turn (px).
const GUSTS := 16
const TRAIL := 0.5
const GUST_STEPS := 44
const PITCH := 96.0
const LITTER := 14

## Height of the column above its foot (px).
var height := 200.0
var active := false
var _t := 0.0


func _ready() -> void:
	z_index = -1


## The column, in world space.
func column_rect() -> Rect2:
	return Rect2(global_position.x - HALF_WIDTH, global_position.y - height, HALF_WIDTH * 2.0, height)


func _physics_process(delta: float) -> void:
	_t += delta
	if active:
		var p := get_tree().get_first_node_in_group("player") as Player
		if p != null and not p.dead and column_rect().has_point(p.body_rect().get_center()):
			p.updraft = LIFT
	queue_redraw()


func _draw() -> void:
	if not active:
		# Dust stirring on the floor where the wind will rise.
		for i in 8:
			var k := fmod(_t * 1.8 + i * 0.13, 1.0)
			var x := (float(i) / 7.0 - 0.5) * HALF_WIDTH * 1.8 + sin(_t * 5.0 + i) * 3.0
			draw_rect(Rect2(x, -k * 18.0 - 2.0, 2, 2), Color(DUST, 0.9 * (1.0 - k)))
		return
	# The air in the column, thickest up its middle, with no edge to it.
	for k in 4:
		var w := HALF_WIDTH * (1.9 - k * 0.42)
		for j in 10:
			var u := (j + 0.5) / 10.0
			draw_rect(Rect2(-w * 0.5, -(j + 1) * height / 10.0, w, height / 10.0), Color(WIND, 0.028 * body_at(u)))
	# The gusts behind the column first, then those before it.
	for front: bool in [false, true]:
		for i in GUSTS:
			_draw_gust(i, front)
	_draw_litter()


## Where a gust is `u` of the way up the column, on its winding path: x from the middle, and
## how near it is (-1 at the back of the column, 1 at the front).
func gust_at(i: int, u: float) -> Vector2:
	var a := u * height / PITCH * TAU + i * TAU * 0.382 + _t * 2.0
	# It gathers in off the floor, and spreads again where it tops out.
	var r := (HALF_WIDTH - 2.0) * (0.72 + 0.28 * absf(u * 2.0 - 1.0))
	return Vector2(sin(a) * r, cos(a))


## How far up the column gust `i`'s head is; past 1 its tail is still leaving. The heads are
## spread over the whole cycle, tails and all, so no stretch of the column is ever still.
func head_of(i: int) -> float:
	return fmod(_t * LIFT / height + i * (1.0 + TRAIL) / GUSTS, 1.0 + TRAIL)


## How solid the wind is `u` of the way up: it rises out of the dust and thins at the top.
static func body_at(u: float) -> float:
	return smoothstep(0.0, 0.05, u) * (1.0 - smoothstep(0.8, 1.0, u))


## One gust: a ribbon of air winding up the column, thin at its tail, pale at its head, and
## fainter where it passes behind. Drawn in steps on the art's own half-pixel grid.
func _draw_gust(i: int, front: bool) -> void:
	var head := head_of(i)
	for k in GUST_STEPS:
		var back := k / float(GUST_STEPS)
		var u := head - back * TRAIL
		if u <= 0.0 or u >= 1.0:
			continue
		var at := gust_at(i, u)
		if (at.y > 0.0) != front:
			continue
		var a := (1.0 - back) * body_at(u) * (0.95 if front else 0.4)
		var thick := 2.0 if front and back < 0.5 else (1.0 if front else 0.5)
		var tone := WIND if back < 0.6 else DUST
		draw_rect(Rect2(snappedf(at.x - 1.0 - thick * 0.5, 0.5), snappedf(-u * height, 0.5), 2.0 + thick, thick + 0.5), Color(tone, a))


## What the wind has picked up off the floor: grit, and down shaken from the roc's wings.
func _draw_litter() -> void:
	for i in LITTER:
		var u := fmod(_t * (0.7 + 0.06 * (i % 4)) + i * 0.37, 1.0)
		var at := gust_at(i + GUSTS, u)
		var o := Vector2(snappedf(at.x * 0.85, 0.5), snappedf(-u * height, 0.5))
		var a := body_at(u) * (0.9 if at.y > 0.0 else 0.45)
		if i % 3 == 0:
			var tip := Vector2(1.5, -1.0) if at.y > 0.0 else Vector2(-1.5, -1.0)
			draw_rect(Rect2(o, Vector2(2.5, 1.0)), Color(DOWN, a))
			draw_rect(Rect2(o + tip, Vector2(1.5, 1.0)), Color(DOWN, a))
		else:
			draw_rect(Rect2(o, Vector2(1.0, 1.0)), Color(DUST, a))
