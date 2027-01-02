class_name EvilHeart
extends Enemy
## The Everbloom, phase 3: The Core (design bible 8.9). Starved of its veins,
## the Everbloom's eye has torn itself loose and hangs in the dark of its last chamber,
## too high for any blade, and lashes out: beams, seeds of crystal
## and waves of spikes. The eye is its tell, as it was the core's (EvilCore, bible 12.302). But the Tree has reached it. On a rhythm the floor
## under it glows green and a root whips up, binds it and drags it down; while
## it is held only the Severance cuts it (every other blade, and magic,
## glances off). Each third of its life cut away frees a spring's stolen light
## (a HeartLight in the vault), which heals you and quickens the Tree's roots.
##
## Phases follow the lights freed: phase 2 adds the spike wave, phase 3
## shortens its tells (never under Enemy.MIN_TELEGRAPH) and makes it burst
## when the root lets go, the last half second flashing first, with the ground
## that burst blasts marked under the hero from that first frame. The Stillstone
## holds it, its roots and its beams, so time stopped while it is bound is time
## to cut.

signal defeated

const DISPLAY_NAME := "The Everbloom"
const EPITHET := "Heart of the Bloom"
const PHASES := [0.66, 0.33]
const MAX_HP := 300
const SIZE := Vector2(80, 56)
const INTRO_TIME := 1.6
const DYING_TIME := 2.5
## Seconds between its attacks, by phase.
const ATTACK_GAP := [2.0, 1.7, 1.4]
## Seconds between the Tree's roots, by phase (the first comes sooner).
const ROOT_EVERY := [7.0, 6.0, 5.0]
const FIRST_ROOT := 4.0
const HOLD := 2.4
const DRAG := 0.35
const RISE := 0.6
const TELL := 0.6
const TELL_P3 := 0.45
const SEED_SPREAD := 56.0
## The wave (pass 719): one spike under the heart, where the crystal gathers, and
## WAVE_SPIKES more to either side, WAVE_GAP apart. The gap is less than a spike and the
## hero together are wide, so no place within the wave's reach is stood in: it is jumped.
## Each is marked on the floor from the moment the crystal gathers.
const WAVE_SPIKES := 10
const WAVE_GAP := 24.0
const WAVE_STEP := 0.07
## Its burst when a root lets go of it in the last phase. The ground it blasts is marked
## from the tell's first frame (pass 737), as every guardian's blow has been marked since
## pass 726: the blast is a ball of BURST_RADIUS about the heart's middle, and the stretch
## of a surface a standing body is caught on is the ball's own half width at that body's
## nearest height, and half a body more, because the blast takes him by whatever part of him
## comes closest (`_burst`). BURST_MARK_DROP is how far under an airborne hero the ground
## is looked for.
const BURST_TELL := 0.5
const BURST_RADIUS := 56.0
const BURST_DAMAGE := 14
const BURST_MARK_DROP := 240.0
## How tall the glass at the mark's ends stands: low, and with none between them, so the
## shell's own edge says how far the blast reaches (pass 859).
const BURST_MARK_TALL := 8.0
## How long the burst is seen (CrystalBlast). The harm is its first frame's.
const BURST_FIRE := 0.3
## How big round it is as a root holds it: the burst's splinters come out of this (pass 864).
const BODY_ROUND := 33.0
## The ground splits from under it out to the mark's ends as the time runs out (pass 864): how deep
## the split wanders, and how long a step of it is.
const CRACK_DEEP := 6.0
const CRACK_STEP := 3.0
## How many places the floor heaves along the burst's mark, and how high the stones go (px).
const HEAVES := 5
const HEAVE_THROW := 12.0
## How much of the player's health a freed light gives back.
const LIGHT_HEAL := 0.25
const DRIFT := 40.0
## It hangs behind the hero, as Gloamweaver does (bible 12.294): the one place to cut it is
## against its body, where it hid him. Under 0, a blow does not raise it over him either.
const BODY_Z := -1
## The ground its burst blasts is marked over the floor's own tiles.
const MARK_LAYER := 1

const OUTLINE := Color("0c0812")

## It is the core torn loose (pass 877, bible 12.302): the core's own lids and ball (EvilCore), with the
## vessels torn off to points round them and the Tree's roots wound over. `tools/art/heart_eye.py` packs
## what is its own.
const BODY_ART: Texture2D = preload("res://assets/bosses/everbloom_heart/body.png")
const LIGHT_ART: Texture2D = preload("res://assets/bosses/everbloom_heart/light.png")
const GRIP_ART: Texture2D = preload("res://assets/bosses/everbloom_heart/grip.png")
const GROWN := 6
## Where the parts' top left corner lies from the origin: the painted pupil is then at `eye()`.
const AT := Vector2(-80, -48.5)
## A root holds it down with its claws in the floor and its lids clear of it: this much higher than it hangs.
const HELD_LIFT := 12.0
## It flinches this long when it is cut.
const FLINCH := 0.25
## The roots spring up over it in this long once it is down, and sink back in this long as it tears free.
const WIND := 0.15
const LET_GO := 0.12
## The floor's row in their picture, world px from its top: they stay on the floor whatever it does.
const GRIP_FLOOR := 88.5

## The chamber's interior in pixels; its floor is the bottom edge.
var arena := Rect2(16, 64, 928, 272)
var phase := 1
var lights: Array[HeartLight] = []
## How many times a root has bound it.
var binds := 0
var _attack := 0.0
var _root := 0.0
var _last := ""
var _float_y := 0.0
var _from_y := 0.0
var _burst_hit := false
## The stretch of the hero's own ground the burst blasts, measured on the tell's first frame
## and held there: it does not follow him (`burst_ground_mark`).
var burst_mark := Rect2()
var _burst_marked := false
var _look := Vector2.DOWN
var _root_node: TreeRoot
## The burst's light, from its tell's first frame (pass 857).
var _blast: CrystalBlast
var _marks: Node2D
## Its own clock: the Stillstone holds it.
var clock := 0.0
var _flinch := 0.0
## The crystal behind the lids, the light in the vessels, and the roots over all of it. The first two are
## light, and the roots are the Tree's: the room's light is cast on the flesh alone (FoeLight).
var _crystal: Node2D
var _shine: Node2D
var _grip: Node2D


func _init() -> void:
	max_hp = MAX_HP
	contact_damage = 0
	gold_min = 400
	gold_max = 500
	xp = 1000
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
	_marks = Node2D.new()
	_marks.z_as_relative = false
	_marks.z_index = MARK_LAYER
	_marks.draw.connect(_draw_burst_mark)
	add_child(_marks)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_crystal = Node2D.new()
	_crystal.show_behind_parent = true
	_crystal.draw.connect(_draw_crystal)
	add_child(_crystal)
	_shine = Node2D.new()
	_shine.draw.connect(_draw_shine)
	add_child(_shine)
	_grip = Node2D.new()
	_grip.draw.connect(_draw_grip)
	add_child(_grip)


## Puts `n` into the room on the Heart's own layer and under its body: what hangs behind it,
## comes out of it, or grips it from below.
func _add_under(n: Node2D) -> void:
	var room := get_parent()
	room.add_child(n)
	room.move_child(n, get_index())


## Starts the fight (called by the arena once the player is inside).
func begin() -> void:
	_float_y = global_position.y
	hp = max_hp
	for i in 3:
		var l := HeartLight.new()
		l.depth = arena.end.y - (arena.position.y + 20.0)
		l.which = i
		_add_under(l)
		l.global_position = Vector2(arena.position.x + arena.size.x * (0.2 + 0.3 * i), arena.position.y + 20.0)
		lights.append(l)
	set_state("intro")
	Sfx.play("roar", 0.0, -4.0)
	Feel.add_trauma(0.5)
	GameState.banner.emit(DISPLAY_NAME, EPITHET)


func health_fraction() -> float:
	return clampf(float(hp) / max_hp, 0.0, 1.0)


func floor_y() -> float:
	return arena.end.y


## Its opening (Enemy.punishable): bound by the root of the Tree.
func punishable() -> bool:
	return bound()


func bound() -> bool:
	return state == "bound"


func tell() -> float:
	return maxf(Enemy.MIN_TELEGRAPH, TELL_P3 if phase == 3 else TELL)


func lights_freed() -> int:
	return lights.filter(func(l: HeartLight) -> bool: return l.lit).size()


## Only the Severance's edge, and only while a root holds it down.
func _modify_damage(damage: int, _dir: Vector2) -> int:
	# Only the Severance in hand: a thrown dagger glances off (pass 188).
	if not bound() or thrown:
		return 0
	var p := player()
	if p == null or not p.is_attacking:
		return 0
	if String(GameState.data.equipment.get("blade", "")) != "severance":
		return 0
	return damage


func _on_blocked(dir: Vector2) -> void:
	var d := Dust.new()
	d.setup("guard")
	get_parent().add_child(d)
	d.global_position = global_position - Vector2(dir.x * 20.0, 0)
	Sfx.play("guard")
	turn_blade()


func stagger() -> void:
	pass


func launch() -> bool:
	return false


func take_hit(damage: int, dir: Vector2) -> void:
	if dead or state == "dying":
		return
	var was := hp
	super.take_hit(damage, dir)
	if dead:
		return
	if hp < was:
		_flinch = FLINCH
	while phase <= PHASES.size() and health_fraction() <= PHASES[phase - 1]:
		_free_light(phase - 1)
		phase += 1


## A third of it is gone: a spring's stolen light goes home.
func _free_light(i: int) -> void:
	if i < lights.size():
		lights[i].light()
	var p := player()
	if p != null and not p.dead:
		p.hp = mini(p.max_hp, p.hp + roundi(p.max_hp * LIGHT_HEAL))
		p.health_changed.emit(p.hp, p.max_hp)
	Sfx.play("heal")
	Sfx.play("roar", 0.1, -6.0)
	Feel.add_trauma(0.4)


func _physics_process(delta: float) -> void:
	if TimeStop.active():
		queue_redraw()
		return
	clock += delta
	_flinch = maxf(0.0, _flinch - delta)
	super._physics_process(delta)
	var winding := winding_up()
	for l in lights:
		l.hush = winding


## True while any blow of its is on the way: the freed lights stand back from it.
func winding_up() -> bool:
	if state == "gather" or bursting():
		return true
	for n in get_parent().get_children():
		if n is CoreBeam or n is MeteorSeed or n is CrystalSpike or n is CrystalBlast:
			return true
	return false


func _think(delta: float) -> void:
	velocity = Vector2.ZERO
	var p := player()
	if p != null:
		_look = _look.lerp((p.body_rect().get_center() - eye()).normalized(), minf(1.0, delta * 4.0))
	match state:
		"dormant":
			pass
		"intro":
			if state_time >= INTRO_TIME:
				set_state("float")
				_attack = ATTACK_GAP[0]
				_root = FIRST_ROOT
		"float":
			_drift(delta)
			_root -= delta
			_attack -= delta
			if _root <= 0.0:
				_call_root()
			elif _attack <= 0.0:
				_choose()
		"gather":
			# Crystal gathers under it before a wave of spikes.
			if state_time >= tell():
				_wave()
				set_state("float")
		"snared":
			# The floor under it glows; it strains against what is coming.
			global_position.x += sin(state_time * 60.0) * 0.6
		"bound":
			var k := minf(1.0, state_time / DRAG)
			global_position.y = lerpf(_from_y, floor_y() - SIZE.y * 0.5, k * k)
			# Marked where it is held, so the mark is read off where the blast will come
			# from: the drag is long over by the tell's first frame.
			if bursting() and not _burst_marked:
				_burst_marked = true
				burst_mark = burst_ground_mark()
				_blast = CrystalBlast.make(BURST_RADIUS, HOLD - state_time, BURST_FIRE, floor_y() - global_position.y, BODY_ROUND)
				_add_under(_blast)
				_blast.global_position = global_position
			if state_time >= HOLD:
				if phase == 3:
					_burst()
				_from_y = global_position.y
				set_state("rise")
		"rise":
			var k := minf(1.0, state_time / RISE)
			global_position.y = lerpf(_from_y, _float_y, 1.0 - (1.0 - k) * (1.0 - k))
			if state_time >= RISE:
				set_state("float")
				_attack = ATTACK_GAP[phase - 1] * 0.5
				_root = ROOT_EVERY[phase - 1]


func _drift(delta: float) -> void:
	var p := player()
	var to := global_position.x
	if p != null:
		to = clampf(p.global_position.x, arena.position.x + SIZE.x, arena.end.x - SIZE.x)
	global_position.x = move_toward(global_position.x, to, DRIFT * delta)
	global_position.y = _float_y + sin(state_time * 1.3) * 6.0


## The Tree answers: a root breaks the floor under the core.
func _call_root() -> void:
	set_state("snared")
	_root_node = TreeRoot.new()
	_root_node.target = self
	_root_node.hold = HOLD + DRAG
	_add_under(_root_node)
	_root_node.global_position = Vector2(global_position.x, floor_y())
	_root_node.struck.connect(_on_root_struck)
	Sfx.play("rumble", 0.1, -4.0)


func _on_root_struck() -> void:
	if dead or state == "dying":
		return
	binds += 1
	_from_y = global_position.y
	_burst_hit = false
	_burst_marked = false
	burst_mark = Rect2()
	set_state("bound")
	Sfx.play("roar", 0.15, -2.0)


func _choose() -> void:
	var options := ["beam", "seeds"]
	if phase >= 2:
		options.append("wave")
	options.erase(_last)
	var pick: String = options[randi() % options.size()]
	_last = pick
	_attack = ATTACK_GAP[phase - 1]
	match pick:
		"beam":
			_beam()
		"seeds":
			_seeds()
		"wave":
			gather()


## A beam at you (its line flickers for the tell first).
func _beam() -> void:
	var p := player()
	if p == null or p.dead:
		return
	var b := CoreBeam.new()
	b.direction = (p.body_rect().get_center() - eye()).normalized()
	b.tell = tell()
	get_parent().add_child(b)
	b.global_position = eye()
	Sfx.play("zap", 0.1, -4.0)


## Three seeds of crystal around you: each swells before it bursts, and a blow cracks it.
func _seeds() -> void:
	var p := player()
	if p == null or p.dead:
		return
	var c := p.body_rect().get_center()
	for dx in [-SEED_SPREAD, 0.0, SEED_SPREAD]:
		var s := MeteorSeed.new()
		get_parent().add_child(s)
		s.global_position = Vector2(clampf(c.x + dx, arena.position.x + 8.0, arena.end.x - 8.0), c.y - 6.0)


## Where the wave's spikes stand, as [x, steps out from the heart]: one under it, then
## WAVE_SPIKES to either side as far as the chamber's walls allow.
func wave_cells() -> Array:
	var out := [[global_position.x, 0]]
	for side in [-1.0, 1.0]:
		for i in range(1, WAVE_SPIKES + 1):
			var x: float = global_position.x + side * i * WAVE_GAP
			if x < arena.position.x + 8.0 or x > arena.end.x - 8.0:
				break
			out.append([x, i])
	return out


## Crystal gathers under it, and the wave it will loose is laid along the floor.
func gather() -> void:
	set_state("gather")
	_mark_wave()
	Sfx.play("crackle", 0.05, -2.0)


## The wave is laid as the crystal gathers: every spike of it is marked on the floor for
## the whole tell, then they erupt from under the heart outward, both ways.
func _mark_wave() -> void:
	for c: Array in wave_cells():
		var s := CrystalSpike.new()
		s.marked = true
		s.delay = tell() + int(c[1]) * WAVE_STEP
		get_parent().add_child(s)
		s.global_position = Vector2(c[0], floor_y())


## The spikes laid at the gather begin to erupt.
func _wave() -> void:
	Sfx.play("crackle", 0.05, 0.0)
	Feel.add_trauma(0.2)


func bursting() -> bool:
	return state == "bound" and phase == 3 and state_time >= HOLD - BURST_TELL


## The top of the first ground at or under `from_y` at `x`: a ledge, or the chamber's floor.
func ground_under(x: float, from_y: float) -> float:
	var room := get_parent() as Room
	if room == null:
		return floor_y()
	var y := (floorf((from_y - 2.0) / Room.TILE) + 1.0) * Room.TILE
	while y < floor_y():
		var at := Vector2(x, y + 4.0)
		if room.is_solid_at(at) or room.is_one_way_at(at):
			return y
		y += Room.TILE
	return floor_y()


## The stretch of ground a standing body is blasted on, measured once on the burst tell's
## first frame: the surface the hero stands on (or the first ground under him if he is in
## the air), out to either side as far as a body standing there is still caught, clipped to
## the ground that is actually there. An empty rect means there is nothing to mark: no hero,
## or a surface the ball of the blast never reaches.
func burst_ground_mark() -> Rect2:
	var p := player()
	if p == null or p.dead:
		return Rect2()
	var r := p.body_rect()
	var feet := p.global_position.y
	if not p.is_on_floor():
		if feet > floor_y() + BURST_MARK_DROP:
			return Rect2()
		feet = ground_under(r.get_center().x, feet)
	# The nearest height of a body standing on that surface to the heart's middle: zero while
	# the heart hangs within the body's own span.
	var dy := maxf(0.0, maxf(feet - r.size.y - global_position.y, global_position.y - feet))
	if dy >= BURST_RADIUS:
		return Rect2()
	var half := sqrt(BURST_RADIUS * BURST_RADIUS - dy * dy) + r.size.x * 0.5
	# Out to whole pixels, so the bar is drawn on the grid and never narrower than the blast.
	var x0 := floorf(global_position.x - half)
	var x1 := ceilf(global_position.x + half)
	var room := get_parent() as Room
	if room == null:
		return Rect2(x0, feet - 3.0, x1 - x0, 3.0)
	var start := clampf(r.get_center().x, x0, x1)
	if not _on_ground(room, start, feet):
		return Rect2()
	var west := _along_surface(room, start, x0, feet)
	var east := _along_surface(room, start, x1, feet)
	return Rect2(west, feet - 3.0, maxf(2.0, east - west), 3.0)


func _on_ground(room: Room, x: float, feet: float) -> bool:
	var at := Vector2(x, feet + 2.0)
	return room.is_solid_at(at) or room.is_one_way_at(at)


## How far along the surface at `feet` the ground holds, walking from `from` toward `to`:
## `to` itself if it does all the way, otherwise the last point before it gives out.
func _along_surface(room: Room, from: float, to: float, feet: float) -> float:
	var step := signf(to - from) * 4.0
	var at := from
	while not is_equal_approx(at, to):
		var next := to if absf(to - at) <= 4.0 else at + step
		if not _on_ground(room, next, feet):
			return at
		at = next
	return to


func _burst() -> void:
	Sfx.play("break")
	Feel.add_trauma(0.4)
	var p := player()
	if p != null and not p.dead:
		var r := p.body_rect()
		var nearest := Vector2(clampf(global_position.x, r.position.x, r.end.x), clampf(global_position.y, r.position.y, r.end.y))
		if nearest.distance_to(global_position) <= BURST_RADIUS:
			_burst_hit = p.receive_attack(BURST_DAMAGE, self, false) != ""


## Where its beams come from.
func eye() -> Vector2:
	return global_position + Vector2(0, SIZE.y * 0.15)


func die() -> void:
	if state == "dying":
		return
	set_state("dying")
	dead = true
	collision_layer = 0
	for l in lights:
		l.light()
	for n in get_parent().get_children():
		if n is CoreBeam or n is MeteorSeed or n is CrystalSpike or n is CrystalBlast:
			n.queue_free()
	Feel.boss_kill(1.5)
	Feel.add_trauma(1.0)
	Sfx.play("roar", 0.0, 4.0)


func _process(delta: float) -> void:
	if state != "dying":
		return
	state_time += delta
	clock += delta
	queue_redraw()
	if int(state_time * 10.0) % 2 == 0:
		var d := Dust.new()
		d.setup("debris")
		get_parent().add_child(d)
		d.global_position = global_position + Vector2(randf_range(-44, 44), randf_range(-24, 24))
	if state_time >= DYING_TIME:
		state = "dead"
		defeated.emit()
		visible = false
		queue_free()


## How far whatever it is about to do is through its tell (0 to 1), 2 while its beam burns, or -1 at rest.
func aim() -> float:
	if bursting():
		return clampf((state_time - (HOLD - BURST_TELL)) / BURST_TELL, 0.0, 1.0)
	if state == "gather":
		return clampf(state_time / tell(), 0.0, 1.0)
	var k := -1.0
	for b in get_parent().get_children():
		if b is CoreBeam and not b.is_queued_for_deletion():
			k = maxf(k, 2.0 if b.firing() else b.tell_fraction())
	return k


## How the lids stand. They narrow for the whole of a beam's or a wave's tell. A root squeezes them half
## shut too, so its burst is told the other way: from the tell's first frame the eye is forced open, and the
## crystal goes dark (`ball`). Open and not wide: flung fully round it was a blue ball, and no eye (pass 878, 12.303).
func lids(aimed: float) -> EvilCore.Lid:
	match state:
		"dormant":
			return EvilCore.Lid.SHUT
		"intro":
			var k := state_time / INTRO_TIME
			if k < 0.3:
				return EvilCore.Lid.SHUT if k < 0.15 else EvilCore.Lid.HALF
			return EvilCore.Lid.WIDE if k > 0.4 and k < 0.9 else EvilCore.Lid.OPEN
		"dying", "dead":
			var k := state_time / DYING_TIME
			if k < 0.2:
				return EvilCore.Lid.WIDE
			return EvilCore.Lid.HALF if k < 0.3 else EvilCore.Lid.SLACK
	if bursting():
		return EvilCore.Lid.OPEN
	if aimed > 1.0:
		return EvilCore.Lid.WIDE
	if aimed >= 0.0:
		return EvilCore.Lid.HALF
	if _flinch > 0.0:
		return EvilCore.Lid.SHUT
	if state == "snared":
		return EvilCore.Lid.WIDE
	if bound():
		return EvilCore.Lid.HALF
	var at := posmod(_step(), EvilCore.BLINK_EVERY) - (EvilCore.BLINK_EVERY - EvilCore.BLINK.size())
	return EvilCore.BLINK[at] if at >= 0 else EvilCore.Lid.OPEN


## Which ball shows between the lids. Before the burst its light has gone out to the shell, and only the cracks
## are lit: the hero who is cutting it stands out against the dark.
func ball(lid: EvilCore.Lid, aimed: float) -> EvilCore.Ball:
	return EvilCore.Ball.BRINK if bursting() else EvilCore.ball_for(lid, aimed)


## How far the roots have wound over it, 0 to 1.
func gripped() -> float:
	if bound():
		return clampf((state_time - DRAG) / WIND, 0.0, 1.0)
	return maxf(0.0, 1.0 - state_time / LET_GO) if state == "rise" else 0.0


## Where its parts' corner lies now.
func art_at() -> Vector2:
	var k := 0.0
	if bound():
		k = minf(1.0, state_time / DRAG)
	elif state == "rise":
		k = 1.0 - minf(1.0, state_time / RISE)
	return (AT - Vector2(0, HELD_LIFT * k)).snapped(Vector2.ONE / EvilCore.DENSITY)


func _step() -> int:
	return int(clock * EvilCore.STEP_FPS)


func _drawn_in() -> bool:
	return bound() or gripped() > 0.0


func _draw() -> void:
	_marks.queue_redraw()
	wash(flashing() or (state == "dying" and int(state_time * 12.0) % 2 == 0 and state_time < 0.8))
	if state == "dying":
		modulate.a = clampf((1.0 - state_time / DYING_TIME) * 2.0, 0.0, 1.0)
	for part: Node2D in [_crystal, _shine, _grip]:
		part.material = material if washed() and part != _grip else null
		part.queue_redraw()
	var all := Rect2(art_at(), Vector2(EvilCore.CELL) / EvilCore.DENSITY)
	var breath := posmod(_step() / EvilCore.FRILL_EVERY, EvilCore.FRILL_FRAMES)
	draw_texture_rect_region(EvilCore.LIDS_ART, all, EvilCore.cell(lids(aim()), 5))
	draw_texture_rect_region(BODY_ART, all, EvilCore.cell(breath + (EvilCore.FRILL_FRAMES if _drawn_in() else 0), 4))
	if state == "gather":
		var k := aim()
		# Splinters stream from its eye to the floor under it, where the first spike stands.
		TellStuff.flight(self, TellStuff.CRYSTAL, eye() - global_position, Vector2(0, floor_y() - global_position.y), fmod(state_time * 3.0, 1.0), TellMark.gold(k), k)


func _draw_crystal() -> void:
	var aimed := aim()
	var lid := lids(aimed)
	if lid == EvilCore.Lid.SHUT:
		return
	var side := Vector2.ONE * EvilCore.BALL / EvilCore.DENSITY
	var on := art_at() + EvilCore.PUPIL_AT - side * 0.5 + EvilCore.turned(_look, lid)
	_crystal.draw_texture_rect_region(EvilCore.BALL_ART, Rect2(on, side), EvilCore.cell(ball(lid, aimed), 4, Vector2i(EvilCore.BALL, EvilCore.BALL)))


## The light left in it: it gutters as it is cut, and all that is left runs in to the eye before a blow.
func _draw_shine() -> void:
	var aimed := aim()
	if lids(aimed) == EvilCore.Lid.SLACK:
		return
	var from := EvilCore.RINGS if _drawn_in() else 0
	for i in EvilCore.RINGS:
		_shine.draw_texture_rect_region(LIGHT_ART, Rect2(art_at(), Vector2(EvilCore.CELL) / EvilCore.DENSITY), EvilCore.cell(from + i, 4), Color(1, 1, 1, EvilCore.ring_light(i, health_fraction(), aimed, _step())))


## The Tree's roots, wound over it from the floor. They leave the crystal clear.
func _draw_grip() -> void:
	var shown := ceili(gripped() * GROWN)
	if shown > 0:
		_grip.draw_texture_rect_region(GRIP_ART, Rect2(Vector2(AT.x, floor_y() - global_position.y - GRIP_FLOOR), Vector2(EvilCore.CELL) / EvilCore.DENSITY), EvilCore.cell(shown - 1, 3))


## The split in the ground at `k` of the tell, in whole art pixels: from the point of the mark
## (`w` wide from `x`, on the surface at `y`) nearest the heart's middle, out to both ends. It is
## at the ends as the burst comes, and never past them.
static func crack_cells(x: float, y: float, w: float, k: float) -> Array:
	var out: Array = []
	var art := TellStuff.ART
	var from := snappedf(clampf(0.0, x, x + w), art)
	for side: float in [-1.0, 1.0]:
		var whole := (from - x) if side < 0.0 else (x + w - from)
		var gone := whole * clampf(k, 0.0, 1.0)
		var at := 0.0
		while at < gone:
			# Down and up by turns, never the same depth twice running.
			var i := int(at / CRACK_STEP)
			var a := _crack_deep(i, side)
			var b := _crack_deep(i + 1, side)
			var deep := snappedf(lerpf(a, b, fmod(at, CRACK_STEP) / CRACK_STEP), art)
			# It narrows to nothing at its point.
			var open := clampf((gone - at) / 12.0, 0.0, 1.0)
			var px := from + (at if side > 0.0 else -at - art)
			out.append([Rect2(px, y + deep - art, art, art * 2.0 + snappedf(2.0 * open, art)), OUTLINE])
			out.append([Rect2(px, y + deep, art, art + snappedf(open, art)), TellMark.gold(k)])
			at += art
	return out


static func _crack_deep(i: int, side: float) -> float:
	var n := absf(sin(float(i) * 12.9898 + side * 4.1)) * 0.6
	return CRACK_DEEP * (n + (0.4 if i % 2 == 0 else 0.1))


## The ground the burst blasts: a line in the tell's gold with a low shard at each end, from the
## tell's first frame, brightening as the root lets go (pass 867, bible 12.292; glass before).
func _draw_burst_mark() -> void:
	if not bursting() or burst_mark.size.x <= 0.0:
		return
	var k := clampf((state_time - (HOLD - BURST_TELL)) / BURST_TELL, 0.0, 1.0)
	var o := Vector2(burst_mark.position.x, burst_mark.end.y) - global_position
	TellMark.paint(_marks, crack_cells(o.x, o.y, burst_mark.size.x, k))
	# The floor heaves along it, and splits from end to end (pass 874, bible 12.299).
	for i in HEAVES:
		var x := roundf(o.x + burst_mark.size.x * (i + 0.5) / HEAVES)
		TellMark.paint(_marks, TellStuff.heave_parts(x, o.y, k, CrystalSpike.zone_of(self), int(x + global_position.x), HEAVE_THROW))
	TellMark.paint(_marks, TellMark.split_parts(o.x, o.y, burst_mark.size.x, k))
	for side: float in [1.0, -1.0]:
		TellStuff.end(_marks, TellStuff.CRYSTAL, o.x + (0.0 if side > 0.0 else burst_mark.size.x), o.y, BURST_MARK_TALL, side, TellMark.gold(k), k)
