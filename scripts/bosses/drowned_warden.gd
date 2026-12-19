class_name DrownedWarden
extends Enemy
## The Drowned Warden (design bible 8.10): the guardian the first dwarves built
## to keep the source of every spring, a colossus of pale limestone and green
## bronze standing waist-deep in the Wellspring, a trident in its fist and the
## spring's light for eyes. The hardest fight in the game, and the only one in
## water: it wades the pool between the islands and you fight it from the
## islands, the planks and the water itself.
##
## Its attacks, each with a tell of at least Enemy.MIN_TELEGRAPH:
## - Thrust (near): it draws the trident back, aimed at you, the tines
##   glowing (tell). For the tell's last AIM_SET the aim is set and a line of
##   the spring's light runs out along it as far as the trident will reach;
##   then it drives it out along that line. The drive is across the water, not
##   down into it: it stops where the tines go THRUST_DEPTH under the surface
##   (pass 751), so a hero under the water is under the blow. Parry it and it
##   reels, open to every blow; without a shield, back out of its reach, jump
##   the line, or - from the water - dive under it.
## - Wave (out of the trident's reach, and every few attacks): it raises both
##   arms and the water churns (tell). The run is set at the tell's first frame
##   and lies on the water as a line of the spring's light, rising onto every
##   step, island and ledge it will climb and ending in a post at the wall it
##   breaks on; then the wave runs that line. Jump it from stone, or dive under
##   it from the water. In the third phase a second wave follows from the far
##   side. It does not raise one at a hero standing over what it can climb (the
##   plank), the way it does not stab at one out of the trident's reach.
## - Geyser (phase 2+): it sinks out of sight and stalks you under the water,
##   a trail of bubbles the only sign. The water boils under you (tell), then
##   it bursts up through the spot in a column of water, and hangs there,
##   streaming, open to every blow.
## - Undertow (phase 3): its chest opens on the spring's light (tell) and the
##   current drags you toward it; then it raises the trident (tell) and slams
##   down around itself. The slam can be parried.
## Its stone turns half of every blow from the front; from above, from behind,
## reeling or hanging after a geyser, it takes them all, and costs nothing to
## touch. At two-thirds and
## one-third of its life it roars and the next phase begins.

signal defeated

const DISPLAY_NAME := "The Drowned Warden"
const EPITHET := "Keeper of the Source"
const MAX_HP := 680
const PHASES := [0.66, 0.33]
const WADE_SPEED := 46.0
const WADE_TIME := [1.1, 0.9, 0.7]
const THRUST_RANGE := 190.0
const THRUST_TELL := 0.6
## How long before the thrust the aim sets and its line shows, in every phase (pass 716;
## it was the tell's last three tenths, 0.14 s in the third phase, with nothing to mark it).
const AIM_SET := 0.25
const THRUST_TIME := 0.22
const THRUST_REACH := 150.0
## How far under the surface the tines reach: a hand's breadth, the same depth a body
## has to be under to be beneath a wave (TidalWave.DEPTH). The drive stops there, so the
## dive that answers the wave answers the thrust too (pass 751); it was aimed at the body's
## centre and followed a diving hero down, up to 92 px under, and at the pool's two ends,
## where the lane stops against the wall, the line stood near vertical and no dive left it.
const THRUST_DEPTH := TidalWave.DEPTH
const THRUST_DAMAGE := 18
const WAVE_TELL := 0.7
## How far along the run the mark is sampled (one tile, Room.TILE: the grid the wave
## climbs by), and the layer it is drawn on: over the water (TidalWave is 2) and over the
## islands, under the UI (pass 734).
const WAVE_MARK_STEP := 16.0
const MARK_LAYER := 5
const DIVE_TIME := 0.5
const STALK_SPEED := 220.0
const STALK_TIME := 1.1
const GEYSER_TELL := 0.6
const GEYSER_TIME := 0.3
const GEYSER_WIDTH := 44.0
const GEYSER_DAMAGE := 20
const EXPOSED := 1.3
## How far under the surface its feet hang while it is exposed (pass 716). The spout had
## left them 10 px over it, and a swimmer's cut passed 2 px under them: the opening
## could be cut from an island and not from the water it rose out of.
const HANG_DEPTH := 6.0
const UNDERTOW_TELL := 0.6
const UNDERTOW_TIME := 1.4
const UNDERTOW_PULL := 85.0
const SLAM_TELL := 0.45
const SLAM_DAMAGE := 22
## From 70 px over the surface to 60 under it: a 54 px hero dragged off a ledge sinks
## that far before he floats up, and the slam still reaches him (2026-11-28; it was 30).
const SLAM_SIZE := Vector2(120, 130)
const RECOVER := 0.7
const STAGGER := 1.4
const ROAR := 1.0
const ARMOR := 0.5
## What its touch costs, when it costs anything (harmless_to_touch).
const TOUCH := 14
const INTRO_TIME := 1.8
const DYING_TIME := 2.0
## How far its feet stand below the surface while it wades, and while it lurks.
const WADE_DEPTH := 26.0
const LURK_DEPTH := 120.0
const SPEEDS := [1.0, 0.88, 0.75]
## The drawing is laid out at this fraction of its size.
const SCALE := 1.25

const OUTLINE := Color("0c1a22")
## Pale limestone, side on (pass 757): the plane that faces us, the light on its top and
## its leading edge, the shade down its back, and the far arm and far horn deeper still.
const STONE := Color("8f9088")
const STONE_LIGHT := Color("c9c8b8")
const STONE_DARK := Color("5c625f")
const STONE_FAR := Color("434a4a")
## The spring's light down its leading edge: paler than its lamp, so the lamp stays its accent.
const RIM := Color("d4fff6")
const BRONZE := Color("3e8a6e")
const BRONZE_LIGHT := Color("6ac0a0")
const BRONZE_DARK := Color("1e4a3a")
const LAMP := Color("8af0e8")
const LAMP_CORE := Color("f0fff8")
const WEED := Color("3a6a3a")
const WEED_DARK := Color("1f3d2a")

## The water's surface (y) and the run of it the Warden wades (x from, x to).
var surface_y := 320.0
var lane := Vector2(208, 752)
var phase := 1
var aim := Vector2.RIGHT
var _count := 0
var _struck := false
var _geyser_x := 0.0
var _waves := 0
## The run the wave will take, set at the tell's first frame (pass 734): which way it
## goes, where its foot starts, and where it breaks. Empty until a wave is chosen.
var _wave_dir := 0.0
var _wave_from := 0.0
var _wave_to := 0.0
## The run's foot, sampled once a tile when it is set: the mark is drawn from these and
## reads the room no more while the tell is up (pass 734).
var _wave_pts := PackedVector2Array()
var _marks: Node2D = null
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	max_hp = MAX_HP
	contact_damage = TOUCH
	gold_min = 200
	gold_max = 260
	xp = 600
	body_size = Vector2(52, 104)
	knockback = 0.0
	launchable = false
	uses_gravity = false
	state = "dormant"
	_rng.seed = 2611


func _ready() -> void:
	super._ready()
	add_to_group("boss")
	# It wades straight through the islands; they hide its lower half.
	collision_mask = 0
	z_index = -1
	_marks = Node2D.new()
	_marks.z_index = MARK_LAYER
	_marks.draw.connect(_draw_marks)
	add_child(_marks)


## Starts the fight: it rises out of the deep water.
func begin() -> void:
	global_position.y = surface_y + LURK_DEPTH
	face_player()
	set_state("intro")
	Sfx.play("flood", 0.0, -2.0)
	Feel.add_trauma(0.4)
	GameState.banner.emit(DISPLAY_NAME, EPITHET)


func health_fraction() -> float:
	return clampf(float(hp) / max_hp, 0.0, 1.0)


func tell(base: float) -> float:
	return maxf(Enemy.MIN_TELEGRAPH, base * SPEEDS[phase - 1])


## Its opening (Enemy.punishable): staggered, or exposed after a slam.
func punishable() -> bool:
	return open()


func open() -> bool:
	return state in ["staggered", "exposed"]


## Reeling from a parry or hanging on the geyser's last push, it is the fight's opening,
## and a hero who stays in it to the end is not charged for standing there (pass 716).
func harmless_to_touch() -> bool:
	return open()


## Set with the state, not a frame after it, so the frame a parry opens it is free too.
## The wave's run is set here too, so it is measured on the tell's first frame however the
## tell was begun (pass 734).
func set_state(new_state: String) -> void:
	super.set_state(new_state)
	contact_damage = 0 if harmless_to_touch() else TOUCH
	if new_state == "wave_tell":
		_measure_wave()


## The thrust's aim has set: the trident no longer follows you, and its line shows.
func aim_set() -> bool:
	return state == "thrust_tell" and state_time >= tell(THRUST_TELL) - AIM_SET


## How far along `aim` the drive runs: the trident's reach, cut short where the tines
## would go more than THRUST_DEPTH under the surface. Aimed up or level it is the full
## reach; aimed down into the water it ends at the water.
func thrust_reach() -> float:
	if aim.y <= 0.0:
		return THRUST_REACH
	var floor_y := surface_y + THRUST_DEPTH
	return clampf((floor_y - hand().y) / aim.y, 0.0, THRUST_REACH)


## Where the thrust will run, from its fist to the end of its reach (room pixels).
func thrust_line() -> Array:
	return [hand(), hand() + aim * thrust_reach()]


## Whether the trident can reach the hero from where it stands.
func in_thrust_reach() -> bool:
	var p := player()
	if p == null:
		return false
	return hand().distance_to(p.body_rect().get_center()) <= THRUST_REACH


func submerged() -> bool:
	return state in ["dive", "stalk", "geyser_tell"]


## The top of whatever stands in the water at `x`: the surface, a step, an island or a
## ledge, read the way the wave reads it (TidalWave._ground, solid stone only, so the
## plank is not climbed). INF where the climb is more than the wave can make.
func wave_top(x: float) -> float:
	var room := get_parent() as Room
	if room == null:
		return surface_y
	var y := surface_y
	while room.is_solid_at(Vector2(x, y - 1.0)):
		y -= float(Room.TILE)
		if y < surface_y - TidalWave.CLIMB_MAX:
			return INF
	return y


## Whether a wave would reach the hero: his feet must come down into the crest it would
## make in his own column, which is the water it can climb to there. On the plank, 64 px
## over a surface the wave cannot climb at all, they do not (pass 734).
func wave_reaches() -> bool:
	var p := player()
	if p == null:
		return false
	var feet := p.body_rect()
	var top := wave_top(feet.get_center().x)
	if top == INF:
		return false
	return feet.end.y >= top - TidalWave.HEIGHT


## The run the wave will take while the tell is up: [from_x, dir, break_x]. Empty at any
## other time, and once the wave is raised the wave itself carries it.
func wave_run() -> Array:
	return [] if state != "wave_tell" else [_wave_from, _wave_dir, _wave_to]


## Sets that run, at the tell's first frame: the way the hero lies, from its own feet out
## to the stone the wave breaks on, so the line is drawn before the water moves.
func _measure_wave() -> void:
	var dx := _player_dx()
	_wave_dir = signf(dx) if dx != 0.0 else float(facing)
	_wave_from = global_position.x + _wave_dir * 30.0
	var x := _wave_from
	# It runs to the stone it cannot climb, or to the room's own wall (the entry ledge
	# climbs all the way to the west doorway, which the wave washes out through).
	var room := get_parent() as Room
	var wide: float = float(room.size_tiles.x) * float(Room.TILE) if room != null else lane.y + 200.0
	var edge: float = wide - float(Room.TILE) if _wave_dir > 0.0 else float(Room.TILE)
	_wave_pts = PackedVector2Array()
	var foot := wave_top(x)
	if foot != INF:
		_wave_pts.append(Vector2(x, foot))
	while (x - edge) * _wave_dir < 0.0:
		var next := x + _wave_dir * WAVE_MARK_STEP
		var top := wave_top(next)
		if top == INF:
			break
		x = next
		_wave_pts.append(Vector2(x, top))
	_wave_to = clampf(x, float(Room.TILE), wide - float(Room.TILE))


func _modify_damage(damage: int, dir: Vector2) -> int:
	if state in ["dormant", "intro", "roar", "dying"] or submerged():
		return 0
	if open() or dir.y > 0.0 or (dir.x != 0.0 and signf(dir.x) == float(facing)):
		return damage
	return maxi(1, roundi(damage * ARMOR))


func take_hit(damage: int, dir: Vector2) -> void:
	super.take_hit(damage, dir)
	_hitstun = 0.0
	velocity = Vector2.ZERO
	if dead:
		return
	if phase < 3 and health_fraction() <= PHASES[phase - 1]:
		phase += 1
		set_state("roar")
		Sfx.play("roar", 0.0, -2.0)
		Feel.add_trauma(0.5)


func _on_blocked(_dir: Vector2) -> void:
	pass


## A parried thrust or slam leaves it reeling.
func stagger() -> void:
	if dead or state in ["dormant", "intro", "roar", "dying"] or submerged():
		return
	set_state("staggered")
	_flash = 0.1


func _think(delta: float) -> void:
	velocity = Vector2.ZERO
	var wade_y := surface_y + WADE_DEPTH
	match state:
		"dormant":
			pass
		"intro":
			global_position.y = lerpf(surface_y + LURK_DEPTH, wade_y, minf(1.0, state_time / INTRO_TIME))
			if state_time >= INTRO_TIME:
				Sfx.play("roar", 0.0, -4.0)
				set_state("wade")
		"wade":
			global_position.y = move_toward(global_position.y, wade_y, 120.0 * delta)
			face_player()
			var dx := _player_dx()
			if absf(dx) > 40.0:
				velocity.x = signf(dx) * WADE_SPEED
			_keep_in_lane()
			if state_time >= WADE_TIME[phase - 1]:
				_choose(absf(dx))
		"thrust_tell":
			# It tracks you, then the aim sets for the tell's last AIM_SET.
			if not aim_set():
				face_player()
				aim = _aim_at_player()
			if state_time >= tell(THRUST_TELL):
				_struck = false
				set_state("thrust")
				Sfx.play("dash", 0.05, 0.0)
		"thrust":
			if not _struck and _thrust_hits():
				_struck = true
			if state_time >= THRUST_TIME:
				set_state("recover")
		"wave_tell":
			_marks.queue_redraw()
			if state_time >= tell(WAVE_TELL):
				# The run was set as the arms went up, and the water follows the line.
				_raise_wave(_wave_dir, global_position.x)
				_waves = 1
				set_state("wave")
				_marks.queue_redraw()
		"wave":
			# In the third phase a second wave comes from the far side of the pool.
			if phase == 3 and _waves == 1 and state_time >= 0.6:
				var p := player()
				var from := lane.y if p != null and p.global_position.x < (lane.x + lane.y) * 0.5 else lane.x
				_raise_wave(-1.0 if from == lane.y else 1.0, from)
				_waves = 2
			if state_time >= RECOVER + (0.6 if phase == 3 else 0.0):
				set_state("wade")
		"dive":
			global_position.y = lerpf(wade_y, surface_y + LURK_DEPTH, minf(1.0, state_time / DIVE_TIME))
			if state_time >= DIVE_TIME:
				collision_layer = 0
				set_state("stalk")
		"stalk":
			var dx := _player_dx()
			if absf(dx) > 6.0:
				velocity.x = signf(dx) * minf(STALK_SPEED, absf(dx) / delta)
			_keep_in_lane()
			if absf(dx) <= 6.0 or state_time >= STALK_TIME:
				_geyser_x = clampf(global_position.x, lane.x, lane.y)
				global_position.x = _geyser_x
				set_state("geyser_tell")
				Sfx.play("swell", 0.0, -2.0)
		"geyser_tell":
			if state_time >= tell(GEYSER_TELL):
				collision_layer = Player.LAYER_ENEMY
				_struck = false
				set_state("geyser")
				Sfx.play("flood", 0.0, 0.0)
				Feel.add_trauma(0.4)
		"geyser":
			global_position.y = lerpf(surface_y + LURK_DEPTH, surface_y + HANG_DEPTH, minf(1.0, state_time / GEYSER_TIME))
			if not _struck and hit_player_in_rect(geyser_rect(), GEYSER_DAMAGE, false) != "":
				_struck = true
			if state_time >= GEYSER_TIME:
				set_state("exposed")
		"exposed":
			# Streaming water, held up on the spout's last push: open.
			if state_time >= EXPOSED:
				set_state("wade")
		"undertow_tell":
			if state_time >= tell(UNDERTOW_TELL):
				set_state("undertow")
				Sfx.play("swell", 0.0, 0.0)
		"undertow":
			var p := player()
			if p != null and not p.dead:
				var dx := global_position.x - p.global_position.x
				if absf(dx) > 24.0:
					p.pull = Vector2(signf(dx) * UNDERTOW_PULL, 0)
			if state_time >= UNDERTOW_TIME:
				face_player()
				set_state("slam_tell")
				Sfx.play("tell_heavy", 0.05, -2.0)
		"slam_tell":
			if state_time >= tell(SLAM_TELL):
				_struck = false
				set_state("slam")
				Sfx.play("heavy", 0.0, 2.0)
				Feel.add_trauma(0.45)
		"slam":
			if not _struck:
				_struck = true
				hit_player_in_rect(slam_rect(), SLAM_DAMAGE)
			if state_time >= 0.2:
				set_state("recover")
		"recover":
			if state_time >= RECOVER:
				set_state("wade")
		"staggered":
			global_position.y = move_toward(global_position.y, wade_y + 10.0, 60.0 * delta)
			if state_time >= STAGGER:
				set_state("wade")
		"roar":
			global_position.y = move_toward(global_position.y, wade_y, 120.0 * delta)
			collision_layer = Player.LAYER_ENEMY
			if state_time >= ROAR:
				set_state("wade")
		_:
			set_state("wade")


func _choose(dist: float) -> void:
	_count += 1
	face_player()
	# It does not stab at a hero the trident cannot reach (the back of a ledge): the
	# wave goes where he stands.
	var pick := "thrust" if dist <= THRUST_RANGE and in_thrust_reach() else "wave"
	if _count % 3 == 0:
		pick = "wave"
		if phase >= 2:
			pick = "dive"
	if phase == 3 and _count % 4 == 0:
		pick = "undertow"
	# Nor does it raise a wave at a hero standing over water the wave cannot climb (the
	# plank, pass 734): it stabs at him instead, or goes under for the geyser, which
	# bursts up through the spot he stands over.
	if pick == "wave" and not wave_reaches():
		pick = "thrust" if in_thrust_reach() else ("dive" if phase >= 2 else "thrust")
	face_player()
	if pick == "dive":
		set_state("dive")
		Sfx.play("dive", 0.0, 0.0)
	else:
		set_state(pick + "_tell")
		# Heard as it starts (bible 13.3): the wave swells, the trident is drawn
		# back, the undertow gathers.
		if pick == "wave":
			Sfx.play("swell", 0.05, -4.0)
		else:
			Sfx.play("tell_blade" if pick == "thrust" else "tell_charge", 0.05, -2.0)


func _keep_in_lane() -> void:
	if global_position.x <= lane.x and velocity.x < 0.0 or global_position.x >= lane.y and velocity.x > 0.0:
		velocity.x = 0.0
	global_position.x = clampf(global_position.x, lane.x, lane.y)


## Where the trident's tines start: its fist at shoulder height.
func hand() -> Vector2:
	return global_position + Vector2(facing * 22.0, -62.0) * SCALE


func _aim_at_player() -> Vector2:
	var p := player()
	if p == null:
		return Vector2(facing, 0)
	var to := p.body_rect().get_center() - hand()
	# It can't stab back over its own shoulder.
	if signf(to.x) != float(facing):
		to.x = facing * absf(to.y) * 0.2 + facing
	return to.normalized()


## Checks the thrust along the trident's line, out to where the drive stops.
func _thrust_hits() -> bool:
	var reach := thrust_reach() * minf(1.0, state_time / (THRUST_TIME * 0.5))
	var n := int(reach / 12.0)
	for i in n + 1:
		var at := hand() + aim * minf(i * 12.0, reach)
		if hit_player_in_rect(Rect2(at - Vector2(7, 7), Vector2(14, 14)), THRUST_DAMAGE) != "":
			return true
	return false


func geyser_rect() -> Rect2:
	return Rect2(_geyser_x - GEYSER_WIDTH * 0.5, surface_y - 96.0, GEYSER_WIDTH, LURK_DEPTH + 120.0)


func slam_rect() -> Rect2:
	return Rect2(global_position.x - SLAM_SIZE.x * 0.5, surface_y - 70.0, SLAM_SIZE.x, SLAM_SIZE.y)


func _raise_wave(dir: float, from_x: float) -> void:
	var w := TidalWave.new()
	w.dir = dir
	# It runs until it breaks on a wall (TidalWave._ground).
	w.lane = lane + Vector2(-400.0, 400.0)
	get_parent().add_child(w)
	w.global_position = Vector2(from_x + dir * 30.0, surface_y)
	Sfx.play("flood", 0.1, -6.0)
	Feel.add_trauma(0.2)


func _player_dx() -> float:
	var p := player()
	return p.global_position.x - global_position.x if p != null else 0.0


func die() -> void:
	if state == "dying":
		return
	set_state("dying")
	dead = true
	collision_layer = 0
	velocity = Vector2.ZERO
	Feel.boss_kill(1.2)
	Feel.add_trauma(0.9)
	Sfx.play("roar", 0.0, 2.0)


func _process(delta: float) -> void:
	if state != "dying":
		return
	state_time += delta
	# It crumbles and sinks back into the spring it kept.
	global_position.y += 30.0 * delta
	if int(state_time * 10.0) % 3 == 0:
		var d := Dust.new()
		d.setup("debris")
		get_parent().add_child(d)
		d.global_position = global_position + Vector2(_rng.randf_range(-20, 20), _rng.randf_range(-80, -10))
	queue_redraw()
	if state_time >= DYING_TIME:
		state = "dead"
		defeated.emit()
		super.die()


# --- Drawing ------------------------------------------------------------------
# Code-drawn at 2x density: the origin is at its feet (under the water), x
# mirrored by facing. The water is drawn over its lower half by the room.

func _draw() -> void:
	var t := Time.get_ticks_msec() * 0.001
	if submerged():
		wash(false)
		_draw_lurking(t)
		return
	var white := flashing() or (state.ends_with("_tell") and telegraph_pulse())
	var f := float(facing)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(f, 1) * SCALE)
	var bob := sin(t * 1.6) * 1.5
	var raise := 0.0
	if state in ["wave_tell", "slam_tell"]:
		raise = minf(1.0, state_time / 0.3)
	var hx := lean()
	var sx := hx * 0.5
	# The robe of weed and chain trailing back in the water below the waist: the far strands in shade.
	for i in 4:
		var x := -13.0 + i * 9.0
		draw_line(Vector2(x, -30 + bob), Vector2(x - 3.0 + sin(t * 2.0 + i + 1.5) * 4.0, 4), WEED_DARK, 3.0)
	for i in 5:
		var x := -17.0 + i * 8.0
		draw_line(Vector2(x, -30 + bob), Vector2(x - 3.0 + sin(t * 2.0 + i) * 4.0, 6), WEED, 3.0)
	# The far side, in shade: the far horn, the far pauldron, and the far arm, which
	# rises with the near one for a wave or a slam.
	_horn(Vector2(-11 + hx, -105 + bob), BRONZE_DARK, BRONZE_DARK)
	draw_circle(Vector2(8 + sx, -72 + bob), 9.5, OUTLINE)
	draw_circle(Vector2(8 + sx, -72 + bob), 8.0, BRONZE_DARK)
	var far_y := -70.0 + bob - raise * 22.0
	_rect(11 + sx, far_y - 1.0, 10, 20, OUTLINE)
	_rect(12 + sx, far_y, 8, 18, STONE_FAR)
	if raise > 0.0:
		draw_circle(Vector2(16 + sx, far_y - 2.0), 6.0, OUTLINE)
		draw_circle(Vector2(16 + sx, far_y - 2.0), 5.0, STONE_FAR)
	# The torso: a great block of carved stone banded in bronze, its back in shade,
	# its top and its leading edge in the light.
	_rect(-21, -78 + bob, 40, 50, OUTLINE)
	_rect(-19, -76 + bob, 36, 46, STONE)
	_rect(-19, -76 + bob, 10, 46, STONE_DARK)
	_rect(-19, -76 + bob, 36, 3, STONE_LIGHT)
	_rect(12, -73 + bob, 5, 37, STONE_LIGHT)
	_rect(16, -76 + bob, 1, 40, RIM)
	# Carved seams, and weed grown into its shaded flank.
	_rect(-3, -52 + bob, 1, 15, STONE_DARK)
	_rect(-3, -45 + bob, 7, 1, STONE_DARK)
	_rect(2, -70 + bob, 1, 10, STONE_DARK)
	_rect(-18, -44 + bob, 4, 6, WEED)
	_rect(-15, -40 + bob, 3, 3, WEED_DARK)
	_rect(-19, -36 + bob, 36, 6, STONE_DARK)
	_rect(-19, -36 + bob, 10, 6, STONE_FAR)
	_rect(-20, -58 + bob, 38, 5, BRONZE_DARK)
	_rect(-9, -58 + bob, 27, 4, BRONZE)
	_rect(-9, -58 + bob, 27, 1, BRONZE_LIGHT)
	for i in 3:
		_rect(-15 + i * 12, -56 + bob, 2, 2, BRONZE_LIGHT if i > 0 else BRONZE)
	# The chest lamp, on the plane it faces its foe with: shuttered, or open on the spring's light.
	var chest := 0.25 + 0.1 * sin(t * 2.0)
	if state in ["undertow_tell", "undertow"]:
		chest = 0.6 + 0.4 * absf(sin(state_time * 10.0))
	elif open():
		chest = 0.9
	var lamp_at := Vector2(7, -45 + bob)
	draw_circle(lamp_at, 7.0, OUTLINE)
	draw_circle(lamp_at, 6.0, BRONZE_DARK)
	draw_circle(lamp_at, 4.5, Color(LAMP, chest))
	draw_circle(lamp_at, 2.0, Color(LAMP_CORE, chest))
	if chest > 0.5:
		draw_circle(lamp_at, 14.0, Color(LAMP, 0.15 * chest))
	# The head, in profile: a dwarf-king's horned helm, a nose and a brow of stone, one lamp eye.
	var hy := -100.0 + bob
	_rect(-11 + hx, hy, 23, 22, OUTLINE)
	_rect(-9 + hx, hy + 2, 19, 19, STONE)
	_rect(-9 + hx, hy + 2, 6, 19, STONE_DARK)
	_rect(8 + hx, hy + 2, 2, 19, STONE_LIGHT)
	_rect(10 + hx, hy + 9, 5, 7, OUTLINE)
	_rect(10 + hx, hy + 10, 4, 5, STONE_LIGHT)
	_rect(10 + hx, hy + 14, 4, 1, STONE_DARK)
	_rect(-1 + hx, hy + 5, 11, 2, STONE_DARK)
	var eyes := 0.8 + 0.15 * sin(t * 3.0)
	if white or state.ends_with("_tell"):
		eyes = 1.0
	_rect(1 + hx, hy + 7, 8, 5, OUTLINE)
	_rect(2 + hx, hy + 8, 6, 3, Color(LAMP, eyes))
	_rect(5 + hx, hy + 9, 3, 1, Color(LAMP_CORE, eyes))
	_horn(Vector2(-1 + hx, -105 + bob), BRONZE, BRONZE_LIGHT)
	_rect(-14 + hx, -107 + bob, 32, 11, OUTLINE)
	_rect(-13 + hx, -103 + bob, 30, 6, BRONZE_DARK)
	_rect(-11 + hx, -106 + bob, 26, 4, BRONZE)
	_rect(-4 + hx, -106 + bob, 19, 1, BRONZE_LIGHT)
	_rect(16 + hx, -103 + bob, 1, 6, RIM)
	# A beard of green-stained stone, hanging forward off the chin.
	_rect(1 + hx, -83 + bob, 14, 12, OUTLINE)
	_rect(2 + hx, -82 + bob, 12, 10, STONE_DARK)
	_rect(12 + hx, -82 + bob, 2, 9, STONE)
	for i in 3:
		_rect(3 + hx + i * 4, -74 + bob, 3, 7, BRONZE_DARK)
	# The trident arm, and the trident along the aim (or held upright).
	var dir := Vector2(0, -1)
	var shaft := 96.0
	match state:
		"thrust_tell":
			dir = Vector2(aim.x * f, aim.y)
			shaft = 70.0
		"thrust":
			dir = Vector2(aim.x * f, aim.y)
			shaft = 70.0 + thrust_reach() * minf(1.0, state_time / (THRUST_TIME * 0.5)) * 0.6
		"slam_tell":
			dir = Vector2(0.2, -1).normalized()
		"slam", "recover":
			dir = Vector2(1, 0.6).normalized() if state == "slam" or state_time < 0.2 else Vector2(0, -1)
	var fist := Vector2(22, -62 + bob - raise * 18.0)
	if state == "thrust_tell":
		fist -= dir * 14.0
	# The near arm, shoulder to fist, lit along its top.
	var shoulder := Vector2(-8 + sx, -70 + bob)
	draw_line(shoulder, fist, OUTLINE, 11.0)
	draw_line(shoulder, fist, STONE, 8.0)
	draw_line(shoulder + Vector2(0, 3), fist + Vector2(0, 3), STONE_DARK, 2.0)
	draw_line(shoulder + Vector2(0, -3), fist + Vector2(0, -3), STONE_LIGHT, 1.0)
	var butt := fist - dir * 26.0
	var tip := fist + dir * shaft
	draw_line(butt, tip, OUTLINE, 5.0)
	draw_line(butt, tip, BRONZE, 3.0)
	var side_v := Vector2(-dir.y, dir.x)
	var glow := white or state in ["thrust_tell", "slam_tell"]
	for k in [-1.0, 0.0, 1.0]:
		var base: Vector2 = tip + side_v * k * 7.0
		draw_line(tip - dir * 4.0 + side_v * k * 7.0, base + dir * 12.0, OUTLINE, 4.0)
		draw_line(tip - dir * 4.0 + side_v * k * 7.0, base + dir * 12.0, LAMP if glow else BRONZE_LIGHT, 2.0)
	draw_line(tip - dir * 4.0 + side_v * -7.0, tip - dir * 4.0 + side_v * 7.0, BRONZE, 3.0)
	if aim_set():
		# The aim is set: a line of the spring's light as far as the thrust will reach,
		# brightening to the blow, with a mark at its end.
		var k := clampf((state_time - (tell(THRUST_TELL) - AIM_SET)) / AIM_SET, 0.0, 1.0)
		var from := Vector2(22, -62)
		var to := from + dir * thrust_reach() / SCALE
		draw_line(tip + dir * 12.0, to, Color(LAMP, 0.5 + 0.4 * k), 2.0)
		draw_line(tip + dir * 12.0, to, Color(LAMP_CORE, 0.4 + 0.5 * k), 1.0)
		draw_line(to - side_v * 6.0, to + side_v * 6.0, Color(LAMP_CORE, 0.6 + 0.4 * k), 2.0)
		draw_circle(to, 2.5, Color(LAMP_CORE, 0.6 + 0.4 * k))
	draw_circle(fist, 7.0, OUTLINE)
	draw_circle(fist, 6.0, STONE)
	draw_circle(fist + Vector2(-1, -2), 2.5, STONE_LIGHT)
	# The near pauldron over the shoulder: bronze, its lower back in shade, the rim on its leading edge.
	var pad := shoulder + Vector2(0, -2)
	draw_circle(pad, 11.0, OUTLINE)
	draw_circle(pad, 9.5, BRONZE_DARK)
	draw_circle(pad + Vector2(1, -1), 8.0, BRONZE)
	draw_circle(pad + Vector2(3, -4), 3.5, BRONZE_LIGHT)
	draw_arc(pad, 9.5, -PI * 0.45, PI * 0.1, 8, RIM, 1.0)
	if state in ["exposed", "geyser"]:
		# Water streaming off it from the geyser.
		for i in 6:
			var x := -22.0 + i * 9.0
			var k := fmod(t * 2.0 + i * 0.3, 1.0)
			draw_rect(Rect2(x, -100 + k * 90.0, 2, 6), Color(LAMP_CORE, 0.6 * (1.0 - k)))
	wash(white)
	draw_set_transform(Vector2.ZERO)


## How far its head leans, in its own pixels, toward its foe (pass 757): into the water it
## wades through, back as it draws the trident back, and out behind the drive.
func lean() -> float:
	match state:
		"wade":
			return 2.0
		"thrust_tell":
			return -3.0
		"thrust":
			return 4.0
	return 0.0


## One horn of the helm, curving up and toward its foe from `at`, its leading edge `lit`.
func _horn(at: Vector2, body: Color, lit: Color) -> void:
	var steps: Array[Rect2] = [Rect2(0, -8, 6, 9), Rect2(4, -14, 5, 7), Rect2(8, -18, 3, 5)]
	for r in steps:
		draw_rect(Rect2(at + r.position - Vector2.ONE, r.size + Vector2(2, 2)), OUTLINE)
	for r in steps:
		draw_rect(Rect2(at + r.position, r.size), body)
		draw_rect(Rect2(at + r.position + Vector2(r.size.x - 1.0, 0), Vector2(1, r.size.y)), lit)


## Under the water: a dark shape and a trail of bubbles; boiling at the spot it
## will burst up through.
func _draw_lurking(t: float) -> void:
	var top := surface_y - global_position.y
	if state == "geyser_tell":
		var k := state_time / maxf(0.01, tell(GEYSER_TELL))
		var on := int(state_time * (10.0 + 20.0 * k)) % 2 == 0
		for i in 9:
			var x := -GEYSER_WIDTH * 0.5 + i * GEYSER_WIDTH / 8.0
			var y := top - 2.0 - absf(sin(t * 18.0 + i)) * (3.0 + 8.0 * k)
			draw_rect(Rect2(x, y, 3, 3), Color(LAMP_CORE, 0.9 if on else 0.5))
		draw_rect(Rect2(-GEYSER_WIDTH * 0.5, top - 1.0, GEYSER_WIDTH, 3.0), Color(LAMP, 0.4 + 0.5 * k))
		for i in 6:
			var y := fmod(t * 90.0 + i * 20.0, -top + 10.0)
			draw_rect(Rect2(sin(t * 5.0 + i) * 10.0, -y, 3, 3), Color(LAMP_CORE, 0.7))
		return
	draw_circle(Vector2(0, -50), 30.0, Color(OUTLINE, 0.35))
	draw_circle(Vector2(0, -50), 4.0, Color(LAMP, 0.5))
	for i in 5:
		var y := fmod(t * 70.0 + i * 24.0, maxf(1.0, 60.0 - top))
		draw_rect(Rect2(sin(t * 4.0 + i) * 8.0 - 2.0, -60.0 - y, 2, 2), Color(LAMP_CORE, 0.6))


## The run the wave will take, drawn from the tell's first frame (pass 734, as the
## Likeness's heavy and Gloamweaver's landing are): a line of the spring's light lying on
## the water from its own feet to the stone it breaks on, stepping up onto every island,
## step and ledge it will climb, each stretch on a dark bed so the bright water does not
## swallow it, with a post where it breaks and beads running out along it from its raised
## arms. The node is not mirrored by facing, so this draws in room pixels.
func _draw_marks() -> void:
	if wave_run().is_empty() or _wave_pts.size() < 2:
		return
	var cv := _marks
	var k := clampf(state_time / maxf(0.01, tell(WAVE_TELL)), 0.0, 1.0)
	# The line keeps the spring's own cyan rather than going white, which read as the
	# limestone edging the ledges already wear; but it is laid on at full value and 3 px
	# deep in a black bed, because at half light over the lit pool it could not be seen
	# at 1x at all. The posts and the beads running along it carry the pulse.
	var c := Color(LAMP, 0.85 + 0.15 * k)
	var lit := Color(LAMP_CORE if telegraph_pulse() else LAMP, 0.9 + 0.1 * k)
	var bed := Color(0, 0, 0, 0.75 + 0.2 * k)
	# Each stretch is a tread at the height the wave runs at over it, and where that
	# height changes a thin riser joining the two: a block as wide as the stretch and as
	# tall as the climb read as a slab of cyan standing in the pool.
	for i in _wave_pts.size() - 1:
		var a: Vector2 = _wave_pts[i] - global_position
		var b: Vector2 = _wave_pts[i + 1] - global_position
		var x0 := minf(a.x, b.x)
		var w := absf(b.x - a.x) + 2.0
		cv.draw_rect(Rect2(x0 - 1.0, b.y - 6.0, w, 5.0), bed)
		cv.draw_rect(Rect2(x0, b.y - 5.0, w - 2.0, 3.0), c)
		if a.y != b.y:
			var y0 := minf(a.y, b.y)
			var rise := absf(b.y - a.y)
			cv.draw_rect(Rect2(b.x - 3.0, y0 - 6.0, 5.0, rise + 5.0), bed)
			cv.draw_rect(Rect2(b.x - 2.0, y0 - 5.0, 3.0, rise + 3.0), c)
	# The post on the stone it breaks on.
	var post: Vector2 = _wave_pts[_wave_pts.size() - 1] - global_position
	cv.draw_rect(Rect2(post.x - 2.0, post.y - 13.0, 5.0, 13.0), bed)
	cv.draw_rect(Rect2(post.x - 1.0, post.y - 12.0, 3.0, 12.0), lit)
	# Beads running out along the line from the arms it has raised, every other tile.
	var flow := fposmod(state_time * 2.0, 1.0)
	var i := 0
	while i < _wave_pts.size() - 1:
		var at: Vector2 = (_wave_pts[i].lerp(_wave_pts[i + 1], flow) - global_position).round()
		cv.draw_rect(Rect2(at.x - 2.0, at.y - 10.0, 5.0, 5.0), Color(0, 0, 0, 0.45 + 0.25 * k))
		cv.draw_rect(Rect2(at.x - 1.0, at.y - 9.0, 3.0, 3.0), lit)
		i += 2


func _rect(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(x, y, w, h), c)
