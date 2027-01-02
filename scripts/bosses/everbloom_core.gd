class_name EvilCore
extends Enemy
## The Everbloom, phase 2: The Veins (design bible 8.9). The avatar is broken
## and the Everbloom's core, a vast lidded eye of crystal and petals rooted in the vault at the
## top of the shaft, fights for itself. No blade reaches it: it feeds through
## veins of light grown up the shaft (LightVein), and you climb, cutting them
## one by one, while it fires beams down at you. Its lids narrow on each beam's
## line for its tell first, and fly wide as it burns. Cut every vein and its light gutters out.
##
## Below half its light (phase 2) its tells are shorter (never under
## Enemy.MIN_TELEGRAPH), it fires more often, and every other volley is a pair
## of beams that fan out to either side of you. The Stillstone holds the core
## and its beams.

signal defeated

const DISPLAY_NAME := "The Everbloom"
const EPITHET := "Core of the Stillglass"
const PHASES := [0.5]
## Health each vein carries (the bar empties as they are cut).
const VEIN_HP := 10
const BEAM_TELL := 0.6
const BEAM_TELL_P2 := 0.45
const VOLLEY_GAP := 2.2
const VOLLEY_GAP_P2 := 1.6
## How far apart the two beams of a fanned volley strike (radians).
const FAN := 0.18
const INTRO_TIME := 1.6
const DYING_TIME := 2.0
const SIZE := Vector2(96, 48)

## The lens and the light in it (sky-1 to sky-7). Its beam burns in these (12.277).
const LENS: Array[Color] = [Color("1e3148"), Color("2b5278"), Color("3677aa"), Color("51a5cd"), Color("84cbd6"), Color("b5e3e1"), Color("e2f3ef")]

## The core is an eye (Sean's pick, pass 876, bible 12.301), painted in parts that lie in register:
## the crystal ball, the lids over it, and the frill, claws and vessels round them, with the vessels'
## light apart. `tools/art/core_eye.py` packs them.
const BODY_ART: Texture2D = preload("res://assets/bosses/everbloom_core/body.png")
const LIGHT_ART: Texture2D = preload("res://assets/bosses/everbloom_core/light.png")
const LIDS_ART: Texture2D = preload("res://assets/bosses/everbloom_core/lids.png")
const BALL_ART: Texture2D = preload("res://assets/bosses/everbloom_core/ball.png")
## Canvas pixels to a world pixel, and the parts' cells in canvas pixels.
const DENSITY := 2.0
const CELL := Vector2i(320, 240)
const BALL := 136
## Where the parts' top left corner lies from the origin: the painted pupil is then at `eye()`.
const AT := Vector2(-80, -47)
## The painted pupil, from the parts' corner.
const PUPIL_AT := Vector2(80, 57)
## The lids' pictures, and the ball's.
enum Lid { SHUT, HALF, OPEN, WIDE, SLACK }
enum Ball { REST, THREAD, FULL, DEAD, BRINK }
const FRILL_FRAMES := 8
const RINGS := 4
## How far the ball turns to look at you (world px). Flung wide it has less lid to hide its edge.
const TURN := Vector2(6, 4)
const TURN_WIDE := Vector2(2, 1.5)
## It hangs behind the stalk's two limbs (BloomStalk, -2), which its vessels grow into.
const BODY_Z := -3
## Its parts are stepped like hand-drawn frames: so many a second, and the frill slower.
const STEP_FPS := 10.0
const FRILL_EVERY := 2
## A blink every so many steps, and how the lids go through it.
const BLINK_EVERY := 47
const BLINK: Array[Lid] = [Lid.HALF, Lid.SHUT, Lid.HALF]
## It flinches this long when a vein is cut.
const FLINCH := 0.4
## The vessels' light at rest with every vein whole, with none, and as a ring of it burns.
const LIGHT_FED := 0.75
const LIGHT_STARVED := 0.25
const LIGHT_FULL := 1.0
## A beat of light runs in along the vessels every so many steps.
const BEAT_EVERY := 14

## Its own clock: the Stillstone holds it.
var clock := 0.0
var _flinch := 0.0
## The crystal behind the lids and the light in the vessels. They are light, so the room's is not
## cast on them as it is on the flesh (FoeLight), and the eye is the color of its beam.
var _crystal: Node2D
var _shine: Node2D

## The shaft's interior in pixels.
var arena := Rect2(16, 64, 608, 960)
var phase := 1
var veins: Array[LightVein] = []
var _volley := 0.0
var _volleys := 0
var _look := Vector2.DOWN


func _init() -> void:
	max_hp = VEIN_HP
	contact_damage = 0
	gold_min = 150
	gold_max = 200
	xp = 500
	body_size = SIZE
	body_centered = true
	uses_gravity = false
	launchable = false
	knockback = 0.0
	state = "dormant"


func _ready() -> void:
	super._ready()
	add_to_group("boss")
	collision_mask = 0
	z_index = BODY_Z
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_crystal = Node2D.new()
	_crystal.show_behind_parent = true
	_crystal.draw.connect(_draw_crystal)
	add_child(_crystal)
	_shine = Node2D.new()
	_shine.draw.connect(_draw_shine)
	add_child(_shine)


## Starts the fight (called by the arena once the player is inside).
func begin() -> void:
	veins.clear()
	for v in get_parent().get_children():
		if v is LightVein and not v.is_cut:
			veins.append(v)
			v.cut.connect(_on_vein_cut)
	max_hp = maxi(1, veins.size()) * VEIN_HP
	hp = max_hp
	set_state("intro")
	Sfx.play("roar", 0.0, -6.0)
	Feel.add_trauma(0.4)
	GameState.banner.emit(DISPLAY_NAME, EPITHET)


func health_fraction() -> float:
	return clampf(float(hp) / max_hp, 0.0, 1.0)


func veins_left() -> int:
	return veins.filter(func(v: LightVein) -> bool: return is_instance_valid(v) and not v.is_cut).size()


func tell() -> float:
	return maxf(Enemy.MIN_TELEGRAPH, BEAM_TELL_P2 if phase == 2 else BEAM_TELL)


## No blade reaches the core itself.
func _modify_damage(_damage: int, _dir: Vector2) -> int:
	return 0


func _on_blocked(_dir: Vector2) -> void:
	var d := Dust.new()
	d.setup("guard")
	get_parent().add_child(d)
	d.global_position = global_position + Vector2(0, SIZE.y * 0.5)
	Sfx.play("guard")
	turn_blade()


func stagger() -> void:
	pass


func launch() -> bool:
	return false


func _on_vein_cut() -> void:
	if dead or state == "dying":
		return
	hp = veins_left() * VEIN_HP
	_flash = 0.15
	_flinch = FLINCH
	Sfx.play("roar", 0.1, -8.0)
	Feel.add_trauma(0.3)
	if phase == 1 and health_fraction() <= PHASES[0]:
		phase = 2
	if hp <= 0:
		die()


func _physics_process(delta: float) -> void:
	if TimeStop.active():
		queue_redraw()
		return
	clock += delta
	_flinch = maxf(0.0, _flinch - delta)
	super._physics_process(delta)


func _think(delta: float) -> void:
	velocity = Vector2.ZERO
	var p := player()
	if p != null:
		_look = _look.lerp((p.body_rect().get_center() - global_position).normalized(), minf(1.0, delta * 4.0))
	match state:
		"dormant":
			pass
		"intro":
			if state_time >= INTRO_TIME:
				set_state("watch")
				_volley = VOLLEY_GAP * 0.5
		"watch":
			_volley -= delta
			if _volley <= 0.0:
				_fire()
				_volley = VOLLEY_GAP_P2 if phase == 2 else VOLLEY_GAP


## A volley: one beam at you, or in the second phase every other volley, two
## fanned to either side of you (stand still between them).
func _fire() -> void:
	var p := player()
	if p == null or p.dead:
		return
	_volleys += 1
	var at := (p.body_rect().get_center() - eye()).normalized()
	var dirs: Array[Vector2] = [at]
	if phase == 2 and _volleys % 2 == 0:
		dirs = [at.rotated(-FAN), at.rotated(FAN)]
	for d in dirs:
		var b := CoreBeam.new()
		b.direction = d
		b.tell = tell()
		get_parent().add_child(b)
		b.global_position = eye()
	Sfx.play("zap", 0.1, -4.0)


## Where the beams come from: the eye at the heart of the flower.
func eye() -> Vector2:
	return global_position + Vector2(0, SIZE.y * 0.2)


func die() -> void:
	if state == "dying":
		return
	set_state("dying")
	dead = true
	collision_layer = 0
	for b in get_parent().get_children():
		if b is CoreBeam:
			b.queue_free()
	Feel.boss_kill(1.2)
	Feel.add_trauma(0.9)
	Sfx.play("roar", 0.0, 3.0)


func _process(delta: float) -> void:
	if state != "dying":
		return
	state_time += delta
	clock += delta
	queue_redraw()
	if int(state_time * 10.0) % 3 == 0:
		var d := Dust.new()
		d.setup("debris")
		get_parent().add_child(d)
		d.global_position = global_position + Vector2(randf_range(-40, 40), randf_range(-16, 20))
	if state_time >= DYING_TIME:
		state = "dead"
		defeated.emit()
		# It is not destroyed, only starved: phase 3 waits for it at the heart.
		dead = true
		visible = false
		queue_free()


## How far its aimed beam is through its tell (0 to 1), 2 while one burns, or -1 with none.
func aim() -> float:
	var k := -1.0
	for b in get_parent().get_children():
		if b is CoreBeam and not b.is_queued_for_deletion():
			k = maxf(k, 2.0 if b.firing() else b.tell_fraction())
	return k


## How the lids stand. A beam's tell is never hidden by a blink or a flinch: they narrow on the
## line for the whole of it and are flung wide as it burns.
func lids(aimed: float) -> Lid:
	match state:
		"dormant":
			return Lid.SHUT
		"intro":
			var k := state_time / INTRO_TIME
			if k < 0.15:
				return Lid.SHUT
			if k < 0.3:
				return Lid.HALF
			return Lid.WIDE if k > 0.4 and k < 0.9 else Lid.OPEN
		"dying", "dead":
			var k := state_time / DYING_TIME
			if k < 0.2:
				return Lid.WIDE
			return Lid.HALF if k < 0.3 else Lid.SLACK
	if aimed > 1.0:
		return Lid.WIDE
	if aimed >= 0.0:
		return Lid.HALF
	if _flinch > 0.0:
		return Lid.SHUT if _flinch > FLINCH * 0.4 else Lid.HALF
	var at := posmod(int(clock * STEP_FPS), BLINK_EVERY) - (BLINK_EVERY - BLINK.size())
	return BLINK[at] if at >= 0 else Lid.OPEN


## The ball behind the lids: its pupil draws to a thread as it aims, and swells as it strikes.
static func ball_for(lid: Lid, aimed: float) -> Ball:
	if lid == Lid.SLACK:
		return Ball.DEAD
	if lid == Lid.WIDE:
		return Ball.FULL
	return Ball.THREAD if aimed >= 0.0 else Ball.REST


## How far the ball is turned toward `look`, in whole canvas pixels.
static func turned(look: Vector2, lid: Lid) -> Vector2:
	if lid == Lid.SLACK:
		return Vector2.ZERO
	return (look * (TURN_WIDE if lid == Lid.WIDE else TURN)).snapped(Vector2.ONE / DENSITY)


## How bright ring `i` of the vessels' light burns (0 is the farthest from the eye), with `fed` of
## its veins whole. As it aims the light is drawn in, ring by ring, and all of it burns by the last
## quarter of the tell. Otherwise a beat runs in along them.
static func ring_light(i: int, fed: float, aimed: float, step: int) -> float:
	var rest := lerpf(LIGHT_STARVED, LIGHT_FED, fed)
	if aimed >= 0.0:
		return LIGHT_FULL if aimed >= float(i) / RINGS else rest * 0.6
	return minf(LIGHT_FULL, rest + 0.25) if posmod(step, BEAT_EVERY) / 2 == i else rest


static func cell(i: int, columns: int, of := CELL) -> Rect2:
	return Rect2(Vector2(i % columns, i / columns) * Vector2(of), of)


func _draw() -> void:
	wash(flashing() or (state == "dying" and int(state_time * 12.0) % 2 == 0 and state_time < 0.6))
	if state == "dying":
		modulate.a = clampf((1.0 - state_time / DYING_TIME) * 2.0, 0.0, 1.0)
	for part: Node2D in [_crystal, _shine]:
		part.material = material if washed() else null
		part.queue_redraw()
	var all := Rect2(AT, Vector2(CELL) / DENSITY)
	draw_texture_rect_region(LIDS_ART, all, cell(lids(aim()), 5))
	draw_texture_rect_region(BODY_ART, all, cell(posmod(_step() / FRILL_EVERY, FRILL_FRAMES), 4))


func _step() -> int:
	return int(clock * STEP_FPS)


func _draw_crystal() -> void:
	var aimed := aim()
	var lid := lids(aimed)
	if lid == Lid.SHUT:
		return
	var side := Vector2.ONE * BALL / DENSITY
	var on := AT + PUPIL_AT - side * 0.5 + turned(_look, lid)
	_crystal.draw_texture_rect_region(BALL_ART, Rect2(on, side), cell(ball_for(lid, aimed), 4, Vector2i(BALL, BALL)))


func _draw_shine() -> void:
	var aimed := aim()
	if lids(aimed) == Lid.SLACK:
		return
	var fed := health_fraction() if state != "dormant" else 1.0
	for i in RINGS:
		_shine.draw_texture_rect_region(LIGHT_ART, Rect2(AT, Vector2(CELL) / DENSITY), cell(i, 4), Color(1, 1, 1, ring_light(i, fed, aimed, _step())))
