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
## How far to either side of the line the lance burns a standing body (pass 736): what the
## hit check below allows, so the mark on the ground is as wide as what burns.
const REACH := WIDTH * 0.5 + 6.0
## The stretch of ground the lance burns is marked from the tell's first frame (pass 736).
## At a steep line that is a patch 2 * REACH wide under him; the shallower the line, the
## longer the stretch, so a nearly flat line along a ledge says a step will not leave it.
## MARK_MAX caps it (a line within a few degrees of the ledge would run the shaft's length),
## and MARK_DROP is how far under an airborne hero the ground is looked for.
const MARK_MAX := 220.0
const MARK_DROP := 240.0
const LIGHT := Color("e8fffc")
const CYAN := Color("4ae0d8")
const RED := Color("ff4060")

## Unit direction it fires along.
var direction := Vector2.DOWN
var tell := 0.6
## The stretch of the hero's own ground the lance burns, set on the tell's first frame and
## held there: it does not follow him (`ground_mark`).
var mark := Rect2()
## The sparks that run down a lance's tell from the eye to its mark (pass 760), and how
## far over the ground the last of them stops.
const MARK_SPARKS := 6
const MARK_SPARK_LIFT := 4.0
var _t := 0.0
var _hit := false
var _measured := false


func _ready() -> void:
	z_index = 3
	add_to_group("enemy_projectile")
	add_to_group(Player.MAGIC)


func firing() -> bool:
	return _t >= tell and _t < tell + FIRE


## How far through its tell it is, 0 as it is drawn and 1 as the lance fires.
func tell_fraction() -> float:
	return clampf(_t / tell, 0.0, 1.0)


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


## The stretch of ground a standing body is burned on, measured once on the tell's first
## frame: the surface the hero stands on (or the first ground under him if he is in the air),
## from one end to the other of where a body standing on it comes within REACH of the line,
## clipped to the ground that is actually there. Measured at a standing body's own middle, not
## at its feet, because that is the height the lance burns him at: a shallow line crossing the
## floor a body's length away still passes through a body standing here. An empty rect means
## there is nothing to mark: no hero, no crossing ahead of the eye, or nothing under him.
func ground_mark() -> Rect2:
	var pl := get_tree().get_first_node_in_group("player") as Player
	if pl == null or pl.dead:
		return Rect2()
	var sin_t := absf(direction.y)
	if sin_t < 0.001:
		return Rect2()
	var room := get_parent() as Room
	var feet := pl.global_position.y
	var at_x := pl.body_rect().get_center().x
	## How high a standing body's middle rides over its feet.
	var rise := maxf(0.0, feet - pl.body_rect().get_center().y)
	if not pl.is_on_floor():
		if room == null:
			return Rect2()
		var y := feet
		var found := false
		while y <= feet + MARK_DROP:
			if room.is_solid_at(Vector2(at_x, y + 2.0)) or room.is_one_way_at(Vector2(at_x, y + 2.0)):
				found = true
				break
			y += 4.0
		if not found:
			return Rect2()
		feet = y
	var along := (feet - rise - global_position.y) / direction.y
	if along <= 0.0 or along > LENGTH:
		return Rect2()
	var cross := global_position.x + direction.x * along
	var half := minf(REACH / sin_t, MARK_MAX)
	# Out to whole pixels, so the bar is drawn on the grid and never narrower than the burn.
	var x0 := floorf(cross - half)
	var x1 := ceilf(cross + half)
	var start := clampf(at_x, x0, x1)
	if room == null:
		return Rect2(x0, feet - 3.0, x1 - x0, 3.0)
	if not (room.is_solid_at(Vector2(start, feet + 2.0)) or room.is_one_way_at(Vector2(start, feet + 2.0))):
		return Rect2()
	var west := _along_ground(room, start, x0, feet)
	var east := _along_ground(room, start, x1, feet)
	return Rect2(west, feet - 3.0, maxf(2.0, east - west), 3.0)


## How far along the surface at `feet` the ground holds, walking from `from` toward `to`:
## `to` itself if it does all the way, otherwise the last point before it gives out.
func _along_ground(room: Room, from: float, to: float, feet: float) -> float:
	var step := signf(to - from) * 4.0
	var at := from
	while not is_equal_approx(at, to):
		var next := to if absf(to - at) <= 4.0 else at + step
		if not (room.is_solid_at(Vector2(next, feet + 2.0)) or room.is_one_way_at(Vector2(next, feet + 2.0))):
			return at
		at = next
	return to


func _physics_process(delta: float) -> void:
	if TimeStop.active():
		return
	if not _measured:
		_measured = true
		mark = ground_mark()
	var was := _t
	_t += delta
	if was < tell and _t >= tell:
		Sfx.play(FIRE_SOUND, 0.05, -2.0)
	if _t >= tell + FIRE:
		queue_free()
		return
	if firing() and not _hit:
		var pl := get_tree().get_first_node_in_group("player") as Player
		if pl != null and not pl.dead and distance_to(pl.body_rect().get_center()) <= REACH:
			_hit = pl.receive_attack(DAMAGE, self, false) != ""
	queue_redraw()


## The mark on the ground: a line of the core's own light with a flare standing at each
## end, from the tell's first frame, brightening into the lance (drawn through `TellMark`
## since pass 760; a bar and posts in black boxes before). While the lance is still a
## tell, sparks run down it from the eye to the ground it will burn, so the mark has a
## source.
func _draw_mark(k: float) -> void:
	if mark.size.x <= 0.0:
		return
	var o := Vector2(mark.position.x, mark.end.y) - global_position
	var c := LIGHT if _t >= tell else CYAN
	TellMark.ground(self, o.x, o.y, mark.size.x, c, k)
	for ex: float in [o.x + 1.0, o.x + mark.size.x - 2.0]:
		TellMark.flare(self, ex, o.y, TellMark.POST, c, k)
	if _t < tell and absf(direction.y) > 0.001:
		var reach := (o.y - MARK_SPARK_LIFT) / direction.y
		if reach > 0.0:
			TellMark.motes(self, Vector2.ZERO, direction * reach, MARK_SPARKS, fposmod(_t * 5.0, 1.0), c, k)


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
		_draw_mark(k)
		return
	var k := 1.0 - (_t - tell) / FIRE
	draw_line(Vector2.ZERO, end, Color(CYAN, 0.6 * k), WIDTH + 6.0)
	draw_line(Vector2.ZERO, end, Color(LIGHT, k), WIDTH * 0.5)
	_draw_mark(k)
