class_name CoreBeam
extends Node2D
## A beam the Everbloom's core fires down the Veins at you (the Everbloom, phase 2,
## design bible 8.9). The air it will strike goes dark for `tell` seconds (never under
## Enemy.MIN_TELEGRAPH), closing on the line (`edge`), with a file of gold strokes down it
## that brightens from the eye to the rock (12.305). Then a lance of light burns along it for FIRE seconds. Unparryable: get out of the line. The
## Stillstone holds it, line and all. The origin is where it is fired from.
##
## It ends on the first rock behind the hero it was aimed at (`run`, pass 852, design bible
## 12.277), and burns nobody past that. shaders/core_beam.gdshader paints it.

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
## How tall the glass at the mark's ends stands: under a standing hero's knee.
const MARK_TALL := 13.0
## The mark's light as it burns, the lens's own (sky-6). Until then it is the tell's gold (pass 879, bible 12.304).
const LIGHT := Color("b5e3e1")
const SHADER := preload("res://shaders/core_beam.gdshader")
## How finely the line is walked for the rock it ends on, and how far round the line the
## shader paints: the eye's halo and the cracks where it lands.
const RUN_STEP := 2.0
const PAINTED := 60.0
## Its light is stepped like the core's own.
const STEP_FPS := 20.0
## The air the tell will burn goes dark first, behind the hero and every foe, so its light is read against
## that and not against the room's own blue (pass 878, bible 12.303).
const SHADE_Z := -1

## Unit direction it fires along.
var direction := Vector2.DOWN
var tell := 0.6
## The stretch of the hero's own ground the lance burns, set on the tell's first frame and
## held there: it does not follow him (`ground_mark`).
var mark := Rect2()
## How far it runs from the eye, set on the tell's first frame (`measured_run`), and whether
## it ends on rock there.
var run := LENGTH
var lands := false
var _t := 0.0
var _hit := false
var _measured := false
var _light: Node2D
var _shade: Node2D
## How far along the line it struck the hero, or -1: the light breaks on him there.
var struck := -1.0


func _ready() -> void:
	z_index = 3
	add_to_group("enemy_projectile")
	add_to_group(Player.MAGIC)
	_shade = _painted("Shade", true)
	_shade.z_as_relative = false
	_shade.z_index = SHADE_Z
	_light = _painted("Light", false)
	_stand()


## The warning stands behind the hero, over its own dark, and never crosses his body (bible 12.291).
## The lance burns in front of him.
func _stand() -> void:
	_light.z_as_relative = _t >= tell
	_light.z_index = 0 if _t >= tell else SHADE_Z


## A strip along the line that the shader paints: the light, or the dark under its tell.
func _painted(called: String, dark: bool) -> Node2D:
	var n := Node2D.new()
	n.name = called
	n.material = ShaderMaterial.new()
	(n.material as ShaderMaterial).shader = SHADER
	(n.material as ShaderMaterial).set_shader_parameter("dark", 1.0 if dark else 0.0)
	n.show_behind_parent = true
	n.draw.connect(_draw_strip.bind(n))
	add_child(n)
	return n


func firing() -> bool:
	return _t >= tell and _t < tell + FIRE


## How far through its tell it is, 0 as it is drawn and 1 as the lance fires.
func tell_fraction() -> float:
	return clampf(_t / tell, 0.0, 1.0)


## How far the point `p` is from the beam (only ahead of the origin, and only as far as it runs).
func distance_to(p: Vector2) -> float:
	var along := clampf((p - global_position).dot(direction), 0.0, run)
	return (global_position + direction * along).distance_to(p)


## How far to either side of the line the tell's edges stand, `t` seconds after the beam
## is drawn: EDGE_OPEN at first, the lance's half width (WIDTH / 2) as it fires. They
## close faster toward the end, like the flicker.
func edge(t: float) -> float:
	var k := clampf(t / tell, 0.0, 1.0)
	return lerpf(EDGE_OPEN, WIDTH * 0.5, k * k)


## How far the beam runs: to the first rock its middle meets past the hero it is aimed at.
## Rock between the eye and him doesn't stop it, so there is no hiding from it that the
## picture doesn't show. A one-way ledge never stops it. LENGTH if it meets none.
func measured_run() -> float:
	var room := get_parent() as Room
	if room == null:
		return LENGTH
	var pl := get_tree().get_first_node_in_group("player") as Player
	var s := 0.0
	if pl != null and not pl.dead:
		s = maxf(0.0, (pl.body_rect().get_center() - global_position).dot(direction))
	while s < LENGTH:
		if room.is_solid_at(global_position + direction * s):
			return s
		s += RUN_STEP
	return LENGTH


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
		run = measured_run()
		lands = run < LENGTH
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
			var met := pl.receive_attack(DAMAGE, self, false)
			_hit = met != ""
			# A hero who dashes through it is not struck, and it doesn't break on him.
			if _hit and met != "ignored":
				struck = clampf((pl.body_rect().get_center() - global_position).dot(direction), 0.0, run)
	_stand()
	queue_redraw()
	_light.queue_redraw()
	_shade.queue_redraw()


## The mark on the ground: split in the tell's gold from its first frame, exactly as wide as what
## burns, with the ledge's stillglass splitting up through it at each end and along it
## (`TellStuff`). It is the core's own light only while the lance burns.
func _draw_mark(k: float) -> void:
	if mark.size.x <= 0.0:
		return
	var o := Vector2(mark.position.x, mark.end.y) - global_position
	var c := LIGHT if _t >= tell else TellMark.gold(k)
	if _t < tell:
		TellMark.paint(self, TellMark.split_parts(o.x, o.y, mark.size.x, k))
	else:
		TellMark.ground(self, o.x, o.y, mark.size.x, c, k)
	TellStuff.dress(self, TellStuff.CRYSTAL, o.x, o.y, mark.size.x, c, k, _t, MARK_TALL)


## What is left of the lance, 1 as it fires to 0 as it dies; -1 while it is a tell.
func burn() -> float:
	return -1.0 if _t < tell else clampf(1.0 - (_t - tell) / FIRE, 0.0, 1.0)


## Tells the shader what burns, and when.
func _tell_light(on: Node2D = _light) -> void:
	var mat := on.material as ShaderMaterial
	mat.set_shader_parameter("dir", direction)
	mat.set_shader_parameter("run", run)
	mat.set_shader_parameter("struck", struck)
	mat.set_shader_parameter("lands", 1.0 if lands else 0.0)
	mat.set_shader_parameter("edge", edge(_t))
	mat.set_shader_parameter("k", tell_fraction())
	mat.set_shader_parameter("burn", burn())
	mat.set_shader_parameter("half_width", WIDTH * 0.5)
	mat.set_shader_parameter("reach", REACH)
	mat.set_shader_parameter("gold_waiting", TellMark.GOLD_WAITING)
	mat.set_shader_parameter("gold", TellMark.gold(tell_fraction()))
	mat.set_shader_parameter("gold_seam", TellMark.SEAM_GOLD)
	mat.set_shader_parameter("clock", floorf(_t * STEP_FPS) / STEP_FPS)


## One strip along the line, painted by the shader.
func _draw_strip(on: Node2D) -> void:
	if not _measured:
		return
	_tell_light(on)
	var side := direction.orthogonal() * PAINTED
	var from := -direction * PAINTED
	var to := direction * (run + PAINTED)
	on.draw_colored_polygon(PackedVector2Array([from + side, to + side, to - side, from - side]), Color.WHITE)


func _draw() -> void:
	_draw_mark(tell_fraction() if _t < tell else burn())
