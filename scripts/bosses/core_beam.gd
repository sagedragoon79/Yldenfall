class_name CoreBeam
extends Node2D
## A beam the Everbloom's core fires down the Veins at you (the Everbloom, phase 2,
## design bible 8.9). A thin flickering line marks where it will strike for
## `tell` seconds (never under Enemy.MIN_TELEGRAPH) between two edges that close on it
## (`edge`), then a lance of light burns
## along it for FIRE seconds. Unparryable: get out of the line. The Stillstone
## holds it, line and all. The origin is where it is fired from.

const FIRE := 0.35
## The lance striking (pass 244): the core's `zap` marks the line as it is
## drawn, and this sears as the light fires, so the ear has the dodge's beat.
const FIRE_SOUND := "core_beam"
const LENGTH := 1400.0
const WIDTH := 12.0
const DAMAGE := 16
## The tell closes on its line (pass 718): two edges stand EDGE_OPEN px to either side of
## the line as it is drawn and close to the lance's own half width as it fires, so the
## tell shows how wide the lance burns and counts down to it.
const EDGE_OPEN := 22.0
const LIGHT := Color("e8fffc")
const CYAN := Color("4ae0d8")
const RED := Color("ff4060")

## Unit direction it fires along.
var direction := Vector2.DOWN
var tell := 0.6
var _t := 0.0
var _hit := false


func _ready() -> void:
	z_index = 3
	add_to_group("enemy_projectile")
	add_to_group(Player.MAGIC)


func firing() -> bool:
	return _t >= tell and _t < tell + FIRE


## How far the point `p` is from the beam's line (only ahead of the origin).
func distance_to(p: Vector2) -> float:
	var along := clampf((p - global_position).dot(direction), 0.0, LENGTH)
	return (global_position + direction * along).distance_to(p)


## How far to either side of the line the tell's edges stand, `t` seconds after the beam
## is drawn: EDGE_OPEN at first, the lance's half width (WIDTH / 2) as it fires. They
## close faster toward the end, like the flicker.
func edge(t: float) -> float:
	var k := clampf(t / tell, 0.0, 1.0)
	return lerpf(EDGE_OPEN, WIDTH * 0.5, k * k)


func _physics_process(delta: float) -> void:
	if TimeStop.active():
		return
	var was := _t
	_t += delta
	if was < tell and _t >= tell:
		Sfx.play(FIRE_SOUND, 0.05, -2.0)
	if _t >= tell + FIRE:
		queue_free()
		return
	if firing() and not _hit:
		var pl := get_tree().get_first_node_in_group("player") as Player
		if pl != null and not pl.dead and distance_to(pl.body_rect().get_center()) <= WIDTH * 0.5 + 6.0:
			_hit = pl.receive_attack(DAMAGE, self, false) != ""
	queue_redraw()


func _draw() -> void:
	var end := direction * LENGTH
	if _t < tell:
		var on := int(_t * (10.0 + 20.0 * _t / tell)) % 2 == 0
		var k := _t / tell
		var side := direction.orthogonal() * edge(_t)
		# The band the lance will burn, closing on it.
		draw_colored_polygon(PackedVector2Array([side, end + side, end - side, -side]), Color(CYAN, 0.05 + 0.1 * k))
		draw_line(side, end + side, Color(CYAN, 0.25 + 0.45 * k), 1.0)
		draw_line(-side, end - side, Color(CYAN, 0.25 + 0.45 * k), 1.0)
		draw_line(Vector2.ZERO, end, Color(RED if on else CYAN, 0.35 + 0.4 * k), 1.0)
		return
	var k := 1.0 - (_t - tell) / FIRE
	draw_line(Vector2.ZERO, end, Color(CYAN, 0.6 * k), WIDTH + 6.0)
	draw_line(Vector2.ZERO, end, Color(LIGHT, k), WIDTH * 0.5)
