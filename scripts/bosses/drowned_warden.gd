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
## - Wave (out of the trident's reach, and every few attacks): it raises the
##   trident and the water churns (tell). The run is set at the tell's first frame
##   and lies on the water as one low run of its foam, going up onto every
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
## How long after the first wave the third phase's second one comes, from the far side of the pool. Its
## mark is up all that while (pass 861, design bible 12.286).
const SECOND_WAVE := 0.6
## The wave's mark (tools/art/wavegen.py): a strip along the ground, its surface MARK_FOOT world
## px down a row, and one up a step's face, each in MARK_GROWS steps of growth; how fast the foam
## streams (px/s), and its tint between the tell's pulses.
const MARK_ALONG: Texture2D = preload("res://assets/vfx/wave_mark.png")
const MARK_CLIMB: Texture2D = preload("res://assets/vfx/wave_mark_climb.png")
## The crest behind the mark (pass 860, design bible 12.285): the room the wave will fill, a row for each
## step its spray has risen by, its foot on the ground and its crest at TidalWave.HEIGHT. It is the tell's
## gold, so it is never taken for water, and its lips point the way the wave goes (pass 862, 12.287).
const VEIL: Texture2D = preload("res://assets/vfx/wave_veil.png")
const VEIL_COLUMN := 2.0
## How fast the veil's breakers run out from him: the wave's own speed.
const VEIL_FLOW := TidalWave.SPEED
## The layer it is drawn on: with the room's decor, behind the hero and the Warden.
const VEIL_Z := -1
## How bright the line is under the water, below which a dive is safe.
const DEEP_LINE := Color(1, 1, 1, 0.5)
## How much of the veil's top that line is cut from (world px).
const DEEP_CUT := 7.0
const MARK_GROWS := 8
const MARK_FOOT := 10.5
const MARK_FLOW := 90.0
## The run's first px, over which it comes up, and how far a climb laps over a step's edge.
const MARK_FADE := 14.0
const MARK_LAP := 2.0
const MARK_DIM := Color(0.78, 0.94, 0.96)
## The layer it is drawn on: over the water (TidalWave is 2) and over the islands, under the
## UI (pass 734).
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
## How far under the surface his legs are lost in the deep water (design bible 12.230): short
## of his feet while he wades, so no foot is seen standing on nothing or beside an island.
const LOST_BY := 22.0
## The water broken round him where he stands in it: how far to either side, and the layer it is
## drawn on, over the islands' faces and the pool's crest.
const LAP_HALF := 29.0
const LAP_LAYER := 2
## As he gathers a blow out of the water it heaves round him (design bible 12.266): the tells
## that draw on it, how long it takes to rise, and how much wider and higher it stands then.
const CHURNS: Array[String] = ["wave_tell", "slam_tell", "undertow_tell"]
const CHURN_TIME := 0.35
const CHURN_WIDE := 20.0
const CHURN_HIGH := 5.0
## The spring's light in the air round his trident's points (or his lamp) while a tell gathers.
## It hangs behind him, so his paint is never tinted. Its half size, its alpha, and what it
## falls to between the tell's pulses; then the glitter it lays on the water: rows, and how
## far either side of the light they reach.
const SHINE := 120.0
const SHINE_ALPHA := 0.6
const SHINE_LOW := 0.75
const GLITTER_ROWS := 7
const GLITTER_HALF := 34.0
const SPEEDS := [1.0, 0.88, 0.75]
## Where the thrust is measured from, his fist at shoulder height, before facing.
const HAND := Vector2(27.5, -77.5)

## His sheet (design bible 8.10, pass 779; tools/art/warden_clips.py). In every clip that swings the
## trident his fist is empty, and the trident is a part of its own that turns there.
const SHEET := "drowned_warden"
## From the trident's butt to where his fist closes on it, and from there to its points.
const GRIP := 49.0
const TINES := 72.5
## How far the trident slides through his fist: back as it is drawn, out as it is driven.
const DRAWN_BACK := 22.0
const SLIDE := Vector2(-42.0, 42.0)
## How long the trident takes to come down onto his aim as it is drawn back.
const LEVEL_TIME := 0.2
## Aimed steeper than this he stabs up over his head, or down past his chest.
const STEEP := 0.6
## The last seconds of the intro in which he turns side on, and of the opening after a
## blow in which he stands up out of it.
const TURN_TIME := 0.22
const RISE_TIME := 0.24
## His chest lamp while it is open on the spring's light (the undertow).
const LAMP_AT := Vector2(26, -63)
## The lamp on the first frame of that tell, before he throws his chest out.
const LAMP_FIRST := Vector2(15.5, -54)
## Half the box his lamp fills on those frames.
const LAMP_HALF := Vector2(5, 7)
## How far down the middle tine the glint sits, so it is on the bronze and not off its end.
const GLINT_IN := 3.0

## The wind-ups that gather on a point of his: the trident's, and the lamp's.
const GATHERS := ["thrust_tell", "wave_tell", "slam_tell", "undertow_tell"]
## How strongly the spring's light lies on the trident's head as a blow gathers. Bronze
## still shows through it (it was 0.55 of near-white, and the bronze read as silver).
const TINE_LIGHT := 0.25

const OUTLINE := Color("0c1a22")
const LAMP := Color("8af0e8")
const LAMP_CORE := Color("f0fff8")

## The water's surface (y) and the run of it the Warden wades (x from, x to).
var surface_y := 320.0
var lane := Vector2(208, 752)
var phase := 1
var aim := Vector2.RIGHT
var _count := 0
var _struck := false
## The state his present one followed: which blow he is recovering from.
var _after := ""
var _geyser_x := 0.0
var _waves := 0
## The run the wave will take, set at the tell's first frame (pass 734): which way it
## goes, where its foot starts, and where it breaks. Empty until a wave is chosen.
var _wave_dir := 0.0
var _wave_from := 0.0
var _wave_to := 0.0
## The run in level stretches, (start, end, top) in the order the wave takes them: the mark is
## drawn from these and reads the room no more while the tell is up (pass 734).
var _wave_runs: Array[Vector3] = []
var _marks: Node2D = null
var _veil: Node2D = null
var _lap: Node2D = null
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
	# Read now, so waking him does not stop the fight to load a sheet.
	Sheet.get_sheet(SHEET)
	_marks = Node2D.new()
	_marks.z_index = MARK_LAYER
	_marks.draw.connect(_draw_marks)
	add_child(_marks)
	_veil = Node2D.new()
	_veil.z_as_relative = false
	_veil.z_index = VEIL_Z
	_veil.draw.connect(_draw_veil)
	add_child(_veil)
	_lap = Node2D.new()
	_lap.z_index = LAP_LAYER - z_index
	_lap.draw.connect(_draw_lap)
	add_child(_lap)
	pops_in_tones = false
	if _rest_material != null:
		# His own copy: it holds this pool's surface.
		_rest_material = _rest_material.duplicate() as ShaderMaterial
		material = _rest_material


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
	if new_state != state:
		_after = state
	super.set_state(new_state)
	contact_damage = 0 if harmless_to_touch() else TOUCH
	if new_state == "wave_tell":
		var dx := _player_dx()
		_measure_wave(signf(dx) if dx != 0.0 else float(facing), global_position.x)
	elif new_state == "wave" and phase == 3:
		_measure_second_wave()
	_redraw_marks()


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


## The run the wave will take while it is told: [from_x, dir, break_x]. Empty at any
## other time, and once the wave is raised the wave itself carries it.
func wave_run() -> Array:
	return [_wave_from, _wave_dir, _wave_to] if state == "wave_tell" or second_told() else []


## Whether the third phase's second wave is on its way and not yet raised.
func second_told() -> bool:
	return state == "wave" and phase == 3 and _waves == 1


## How much of the wave's warning has gone by, 0 to 1: its own tell, or the wait for the second wave.
func wave_told() -> float:
	return clampf(state_time / (SECOND_WAVE if second_told() else maxf(0.01, tell(WAVE_TELL))), 0.0, 1.0)


## Sets the second wave's run as the first is raised: from the side of the pool the hero is not on.
func _measure_second_wave() -> void:
	var p := player()
	var from := lane.y if p != null and p.global_position.x < (lane.x + lane.y) * 0.5 else lane.x
	_measure_wave(-1.0 if from == lane.y else 1.0, from)


## Sets a run at its warning's first frame: toward `dir`, from the water raised at `from_x` out
## to the stone the wave breaks on, so the line is drawn before the water moves.
func _measure_wave(dir: float, from_x: float) -> void:
	_wave_dir = dir
	_wave_from = from_x + _wave_dir * 30.0
	var x := _wave_from
	# It runs to the stone it cannot climb, or to the room's own wall (the entry ledge
	# climbs all the way to the west doorway, which the wave washes out through).
	var room := get_parent() as Room
	var wide: float = float(room.size_tiles.x) * float(Room.TILE) if room != null else lane.y + 200.0
	var edge: float = wide - float(Room.TILE) if _wave_dir > 0.0 else float(Room.TILE)
	_wave_runs = []
	var foot := wave_top(x + _wave_dir)
	# A tile column at a time, from one column's edge to the next, so a stretch ends on the
	# very face of the step it meets and the last one on the wall.
	while foot != INF and (x - edge) * _wave_dir < 0.0:
		var next := (floorf(x / Room.TILE) + 1.0) * Room.TILE if _wave_dir > 0.0 else (ceilf(x / Room.TILE) - 1.0) * Room.TILE
		if not _wave_runs.is_empty() and _wave_runs[-1].z == foot:
			_wave_runs[-1].y = next
		else:
			_wave_runs.append(Vector3(x, next, foot))
		x = next
		foot = wave_top(x + _wave_dir)
	_wave_to = x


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
			_redraw_marks()
			if state_time >= tell(WAVE_TELL):
				# The run was set as the arms went up, and the water follows the line.
				_raise_wave(_wave_dir, global_position.x)
				_waves = 1
				set_state("wave")
		"wave":
			# In the third phase a second wave comes from the far side of the pool.
			if second_told():
				_redraw_marks()
				if state_time >= SECOND_WAVE:
					# It comes the way its mark has shown since the first was raised.
					_raise_wave(_wave_dir, _wave_from - _wave_dir * 30.0)
					_waves = 2
			if state_time >= RECOVER + (SECOND_WAVE if phase == 3 else 0.0):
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
	return global_position + Vector2(facing * HAND.x, HAND.y)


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
	if state_time >= DYING_TIME:
		state = "dead"
		defeated.emit()
		super.die()


# --- Drawing ------------------------------------------------------------------
# From his sheet: the origin is at his feet (under the water), x mirrored by facing.
# The water is drawn over his lower half by the room.

## What he is drawn from this frame: [animation, seconds into it].
func pose() -> Array:
	var t := state_time
	match state:
		"dormant":
			return ["front", 0.0]
		"intro":
			# He rises facing us, lifting his head, then turns side on, as everything that moves is.
			if t < INTRO_TIME - TURN_TIME:
				return ["front", t]
			return ["turn", t - (INTRO_TIME - TURN_TIME)]
		"thrust":
			return _stab(t)
		"dive":
			# His knees give and he goes under.
			return ["death", 0.2 + minf(t, 0.35)]
		"geyser":
			return ["slam_tell", 0.1 + t]
		"recover":
			if _after == "slam":
				if t < RECOVER - RISE_TIME:
					return ["slam", 1.0]
				return ["death", 0.59 - minf(t - (RECOVER - RISE_TIME), 0.38)]
			return _stab(THRUST_TIME + t) if t < RECOVER - RISE_TIME * 0.5 else ["wade", 0.0]
		"dying", "dead":
			return ["death", t]
	return [state if Sheet.has_anim(SHEET, state) else "wade", t]


## The drive's pose: a lunge with the arm full out, or, aimed steep, up over his head or
## down past his chest.
func _stab(t: float) -> Array:
	if aim.y < -STEEP:
		return ["slam_tell", 0.1 + t]
	if aim.y > STEEP:
		return ["thrust_tell", 1.0]
	return ["thrust", t]


## Where the trident is this frame, for him facing right: [fist, the way the tines point,
## how far it has slid out through his grip]. Empty when the frame has it drawn in his hand.
func trident() -> Array:
	var p := pose()
	var info := Sheet.info(SHEET, p[0], Sheet.frame_at(SHEET, p[0], maxf(0.0, p[1])))
	if not info.has("hand"):
		return []
	var fist := Vector2(info.hand[0], info.hand[1])
	var dir := Vector2.RIGHT.rotated(deg_to_rad(float(info.blade)))
	var slide := float(info.get("slide", 0.0))
	if state == "geyser":
		return [fist, Vector2.UP, slide]
	var driven := state == "thrust" or (state == "recover" and _after == "thrust")
	if state != "thrust_tell" and not driven:
		return [fist, dir, slide]
	# Along his aim: from the fist he is drawn with to where the drive ends.
	var to: Vector2 = thrust_line()[1] - global_position
	to.x *= facing
	to -= fist
	if state == "thrust_tell":
		var k := clampf(state_time / LEVEL_TIME, 0.0, 1.0)
		return [fist, Vector2.UP.rotated(Vector2.UP.angle_to(to) * k), -DRAWN_BACK * k]
	var out := clampf(to.length() - TINES, SLIDE.x, SLIDE.y)
	if state == "thrust":
		out = lerpf(-DRAWN_BACK, out, minf(1.0, state_time / (THRUST_TIME * 0.5)))
	return [fist, to.normalized(), out]


## The trident's points, relative to his feet and as he faces.
func tines() -> Vector2:
	var tri := trident()
	if tri.is_empty():
		return Vector2.ZERO
	var at: Vector2 = tri[0] + (tri[1] as Vector2) * (TINES + float(tri[2]))
	return Vector2(at.x * facing, at.y)


## His tell gathers on the trident's points, or on his chest lamp as it opens, and his body
## keeps its verdigris and bronze (design bible 12.219): until pass 797 all of him wore the
## gold rim and the tint, which washed him to mint and the trident to silver.
func glints_in(_sheet: String, _anim: String) -> bool:
	return state in GATHERS


func glint_point(sheet: String, _anim: String, frame: int) -> Vector2:
	var at := LAMP_AT if frame > 0 else LAMP_FIRST
	if state != "undertow_tell":
		var tri := trident()
		at = (tri[0] as Vector2) + (tri[1] as Vector2) * (TINES + float(tri[2]) - GLINT_IN)
	var s := Sheet.get_sheet(sheet)
	return (s.origin as Vector2) + at * float(s.density)


## He stands his ground: the thrust is measured from the fist he is drawn with.
func rears() -> bool:
	return false


## Whether his lower half is lost in the deep water now. Stalking under it he is only a shape
## and bubbles, which are his sign and are drawn whole.
func wades() -> bool:
	return not submerged() or state == "dive"


## How much of him is seen `under` px below the surface, as foe_light.gdshader has it.
static func seen_under(under: float) -> float:
	var k := clampf(1.0 - maxf(floorf(under / 2.0) * 2.0, 0.0) / LOST_BY, 0.0, 1.0)
	return k * k


## How far the water has risen round him, 0 to 1 (CHURNS).
func churn() -> float:
	return clampf(state_time / CHURN_TIME, 0.0, 1.0) if state in CHURNS else 0.0


## How bright the spring's light stands round what his tell gathers on, 0 to 1.
func shine() -> float:
	if not glints_in(SHEET, state):
		return 0.0
	return clampf(state_time / CHURN_TIME, 0.0, 1.0) * (1.0 if telegraph_pulse() else SHINE_LOW)


## Where that light stands, relative to his feet and as he faces.
func shine_at() -> Vector2:
	if state == "undertow_tell":
		return Vector2(LAMP_AT.x * facing, LAMP_AT.y)
	return tines()


## The light's glitter on the water under it: broken dashes, narrower as they go down.
func _draw_glitter(room: Room, top: float, t: float) -> void:
	var lit := shine()
	if lit <= 0.0:
		return
	var at := shine_at().x
	for row in GLITTER_ROWS:
		var off := float(row) / GLITTER_ROWS
		var half := GLITTER_HALF * (1.0 - 0.6 * off)
		for i in 3:
			var x := snappedf(at + half * sin(row * 2.4 + i * 2.1 + t * 2.0), 2.0)
			var wide := 4.0 + 2.0 * ((row + i) % 4)
			if room.is_solid_at(Vector2(global_position.x + x, surface_y + 4.0)) or room.is_solid_at(Vector2(global_position.x + x + wide, surface_y + 4.0)):
				continue
			_lap.draw_rect(Rect2(x, top + 4.0 + row * 4.0, wide, 1.0), Color(LAMP_CORE, 0.6 * lit * (1.0 - off)))


## The water breaks round him: short runs of foam along the surface either side of his legs,
## and rings going out from them. Only on open water, never across an island's top.
func _draw_lap() -> void:
	var room := get_parent() as Room
	# Drawn alone, out of any room, he stands in no water.
	if room == null or state in ["dormant", "geyser", "exposed"] or not wades() or global_position.y - surface_y > LURK_DEPTH * 0.5:
		return
	var t := state_time if state == "dying" else Time.get_ticks_msec() * 0.001
	var top := surface_y - global_position.y
	var risen := churn()
	var half := LAP_HALF + snappedf(CHURN_WIDE * risen, 2.0)
	_draw_glitter(room, top, t)
	var x := -half
	while x < half:
		var at := global_position.x + x
		var off := absf(x) / half
		if not room.is_solid_at(Vector2(at, surface_y + 4.0)):
			var lift := roundf(1.5 * sin(x * 0.35 + t * 3.0) + (1.5 + CHURN_HIGH * risen * (0.7 + 0.3 * sin(x * 0.6 - t * 9.0))) * (1.0 - off))
			if lift > 2.0:
				# The heaped water's own body, down to the pool.
				_lap.draw_rect(Rect2(x, top + 1.0 - lift, 2.0, lift), Color(LAMP, 0.3))
			if sin(x * 0.9 - t * 2.2) > off * 1.4 - 0.9:
				_lap.draw_rect(Rect2(x, top - 1.0 - lift, 2.0, 2.0), Color(LAMP_CORE, 0.85 - 0.45 * off))
			_lap.draw_rect(Rect2(x, top + 1.0 - lift, 2.0, 2.0), Color(LAMP, 0.4 * (1.0 - off)))
		x += 2.0
	for i in 2:
		var k := fposmod(t * 0.45 + i * 0.5, 1.0)
		var reach := roundf(LAP_HALF * (0.8 + 0.7 * k))
		for side: float in [-1.0, 1.0]:
			var from := side * reach - 4.0
			if not (room.is_solid_at(Vector2(global_position.x + from, surface_y + 4.0))
					or room.is_solid_at(Vector2(global_position.x + from + 8.0, surface_y + 4.0))):
				_lap.draw_rect(Rect2(from, top + 2.0 + 3.0 * k, 8.0, 1.0), Color(LAMP, 0.55 * (1.0 - k)))


func _draw() -> void:
	var t := Time.get_ticks_msec() * 0.001
	_lap.queue_redraw()
	if _rest_material != null:
		_rest_material.set_shader_parameter("deep_water", Vector2(surface_y, LOST_BY if wades() else 0.0))
	# Going under he is seen to sink, and is lost in the deep water over the last of it.
	self_modulate.a = clampf((DIVE_TIME - state_time) / (DIVE_TIME * 0.4), 0.0, 1.0) if state == "dive" else 1.0
	if submerged() and state != "dive":
		_draw_lurking(t)
		return
	var white := flashing() or (state.ends_with("_tell") and telegraph_pulse())
	var lit := shine()
	if lit > 0.0:
		draw_texture_rect(GreatBud.air(), Rect2(shine_at() - Vector2.ONE * SHINE, Vector2.ONE * SHINE * 2.0), false, Color(LAMP, SHINE_ALPHA * lit))
	var tri := trident()
	if not tri.is_empty():
		_draw_trident(tri, white)
	var now := pose()
	if state in ["undertow_tell", "undertow"]:
		# Its chest open on the spring's light, which gathers in steps and holds. It stands
		# behind him, so the lamp he is painted with is what shines.
		var k := minf(1.0, state_time / 0.4) if state == "undertow_tell" else 0.7 + 0.3 * absf(sin(state_time * 10.0))
		var lamp := LAMP_FIRST if state == "undertow_tell" and Sheet.frame_at(SHEET, now[0], now[1]) == 0 else LAMP_AT
		for ring: float in [26.0, 18.0, 11.0]:
			draw_circle(Vector2(lamp.x * facing, lamp.y), roundf(ring * k), Color(LAMP, 0.26))
	draw_sheet(SHEET, now[0], maxf(0.0, now[1]), white)
	if state == "undertow_tell":
		_draw_lamp()
	if aim_set():
		_draw_aim()
	if state in ["exposed", "geyser"]:
		# Water streaming off it from the geyser.
		for i in 6:
			var x := -28.0 + i * 11.0
			var k := fmod(t * 2.0 + i * 0.3, 1.0)
			draw_rect(Rect2(x, roundf(-112.0 + k * 100.0), 2, 7), Color(LAMP_CORE, 0.6 * (1.0 - k)))


## His lamp again, over the gold that gathers on it: it stays the spring's own cyan, with
## the glint's arms standing out round it.
func _draw_lamp() -> void:
	var now := pose()
	var f := Sheet.frame_at(SHEET, now[0], now[1])
	var half := LAMP_HALF * float(Sheet.get_sheet(SHEET).density)
	draw_set_transform_matrix(_sheet_transform(Vector2.ZERO))
	Sheet.draw_part(self, SHEET, now[0], f, Rect2(glint_point(SHEET, now[0], f) - half, half * 2.0))
	draw_set_transform(Vector2.ZERO)


## The trident, turned at his fist and drawn before him: he holds it in his far hand.
func _draw_trident(tri: Array, white: bool) -> void:
	var fist: Vector2 = tri[0]
	var turned := Transform2D((tri[1] as Vector2).angle() + PI * 0.5, fist) * Transform2D(0.0, Vector2(0.0, GRIP - float(tri[2])))
	if white:
		var rim := HIT_RIM_COLOR if flashing() else TELL_TINT
		for step: Vector2 in RIM_STEPS:
			draw_set_transform_matrix(_sheet_transform(step) * turned)
			if flashing():
				Sheet.draw(self, SHEET, "trident", 0, rim, true)
			elif state != "undertow_tell":
				Sheet.draw_part(self, SHEET, "trident", 0, _trident_head(), rim, true)
	draw_set_transform_matrix(_sheet_transform(Vector2.ZERO) * turned)
	Sheet.draw(self, SHEET, "trident", 0)
	if flashing():
		Sheet.draw(self, SHEET, "trident", 0, Color(SOFT_TINT, 0.6), true)
	elif state in ["thrust_tell", "thrust", "slam_tell", "wave_tell"]:
		# The spring's light running up into the tines as the blow gathers.
		var k := 1.0 if state == "thrust" else clampf(state_time / 0.35, 0.0, 1.0)
		var lit := _trident_head()
		lit.size.y *= k
		Sheet.draw_part(self, SHEET, "trident", 0, lit, Color(LAMP, TINE_LIGHT * k * (1.0 if telegraph_pulse() else 0.6)), true)
	draw_set_transform(Vector2.ZERO)


## The trident's head on its frame, points to collar, in the cell's own pixels: what a tell lights.
func _trident_head() -> Rect2:
	var s := Sheet.get_sheet(SHEET)
	var top := (s.origin as Vector2).y - (GRIP + TINES) * float(s.density)
	return Rect2(0.0, top - 4.0, (s.cell as Vector2).x, 92.0)


## The aim is set: a line of the spring's light from the tines as far as the thrust will
## reach, brightening to the blow, with a mark at its end.
func _draw_aim() -> void:
	var k := clampf((state_time - (tell(THRUST_TELL) - AIM_SET)) / AIM_SET, 0.0, 1.0)
	var to: Vector2 = thrust_line()[1] - global_position
	var from := tines()
	var side := (to - from).normalized().orthogonal()
	draw_line(from, to, Color(LAMP, 0.5 + 0.4 * k), 3.0)
	draw_line(from, to, Color(LAMP_CORE, 0.4 + 0.5 * k), 1.0)
	draw_line(to - side * 8.0, to + side * 8.0, Color(LAMP_CORE, 0.6 + 0.4 * k), 2.0)
	draw_circle(to, 3.0, Color(LAMP_CORE, 0.6 + 0.4 * k))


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


func _redraw_marks() -> void:
	if _marks == null:
		return
	_marks.queue_redraw()
	_veil.queue_redraw()


## The run the wave will take, drawn from the tell's first frame (pass 734): one low run of
## the wave's own foam (tools/art/wavegen.py, design bible 12.231), streaming along the water
## from his feet to the stone the wave breaks on. It lies on the top of every step it will
## climb and goes up the face between, unbroken, and swells as the wave gathers. The node is
## not mirrored by facing, so this draws in room pixels.
func _draw_marks() -> void:
	if wave_run().is_empty() or _wave_runs.is_empty():
		return
	var k := wave_told()
	var row := mini(int(k * MARK_GROWS), MARK_GROWS - 1)
	var lit := Color.WHITE if telegraph_pulse() else MARK_DIM
	var flow := snappedf(state_time * MARK_FLOW, TellStuff.ART)
	var at := TellStuff.on_grid(_marks, -global_position)
	for i in _wave_runs.size():
		var r := _wave_runs[i]
		_mark_along(at, r, row, flow, lit)
		if i > 0:
			_mark_climb(at, r.x, _wave_runs[i - 1].z, r.z, row, flow, lit)
	_draw_deep_line(at, row)
	if second_told():
		# Nobody stands where the second one rises, so the water heaves up there.
		TellStuff.end(_marks, TellStuff.WATER, at.x + _wave_from, at.y + _wave_runs[0].z, TidalWave.HEIGHT, _wave_dir, LAMP_CORE if telegraph_pulse() else LAMP, k)
	# The water thrown up on the stone it breaks on.
	var last := _wave_runs[-1]
	TellStuff.end(_marks, TellStuff.WATER, at.x + last.y, at.y + last.z, TidalWave.HEIGHT, -_wave_dir, LAMP_CORE if telegraph_pulse() else LAMP, k)


## How high the ground under the wave's foot stands `s` px along its run: the wave takes a step at
## TidalWave.CLIMB_SPEED while it runs on, so its crest slants up over the edge and does not jump.
func veil_foot(s: float) -> float:
	var x := _wave_from + _wave_dir * s
	var foot := _wave_runs[0].z
	for i in range(1, _wave_runs.size()):
		var gone := (x - _wave_runs[i].x) * _wave_dir
		if gone < 0.0:
			break
		foot = move_toward(_wave_runs[i - 1].z, _wave_runs[i].z, gone * TidalWave.CLIMB_SPEED / TidalWave.SPEED)
	return foot


## The room the wave will take (pass 860, design bible 12.285): a torn crest along the whole run,
## exactly as high as the wave from the tell's first frame, with open air under it so it is never
## taken for the wave (pass 861, 12.286), in the gold his trident wears (pass 862, 12.287). Flecks of spray rise to it as the time goes, its breakers
## run the way the wave will, and under open water a line lies at the depth a dive must pass. It
## stands behind the hero.
func _draw_veil() -> void:
	if wave_run().is_empty() or _wave_runs.is_empty():
		return
	var k := wave_told()
	var row := mini(int(k * MARK_GROWS), MARK_GROWS - 1)
	var size := Vector2(VEIL.get_width(), VEIL.get_height() / float(MARK_GROWS)) * TellStuff.ART
	var flow := snappedf(state_time * VEIL_FLOW, TellStuff.ART)
	var at := TellStuff.on_grid(_veil, -global_position)
	var run := absf(_wave_to - _wave_from)
	var s := 0.0
	while s < run:
		# Where it slants over a step it is laid an art pixel at a time, so its crest never breaks.
		var level := is_equal_approx(veil_foot(s), veil_foot(s + VEIL_COLUMN))
		var n := minf(VEIL_COLUMN if level else TellStuff.ART, run - s)
		var x := _wave_from + _wave_dir * s
		var left := at.x + minf(x, x + _wave_dir * n)
		var foot := snappedf(veil_foot(s + n * 0.5), TellStuff.ART)
		var ink := Color(1, 1, 1, minf(1.0, (s + 1.0) / MARK_FADE))
		var from := Vector2(fposmod(s - flow, size.x), row * size.y) / TellStuff.ART
		_veil.draw_texture_rect_region(VEIL, Rect2(left, at.y + foot - size.y, n * _wave_dir, size.y), Rect2(from, Vector2(n, size.y) / TellStuff.ART), ink)
		s += n


## The line under open water that a dive must pass (TidalWave.DEPTH): the veil's own crest hung
## upside down, paler, over the water and never across the stone of an island or a ledge.
func _draw_deep_line(at: Vector2, row: int) -> void:
	var tall := VEIL.get_height() / float(MARK_GROWS) * TellStuff.ART
	var flow := snappedf(state_time * VEIL_FLOW, TellStuff.ART)
	var run := absf(_wave_to - _wave_from)
	var s := 0.0
	while s < run:
		var n := minf(VEIL_COLUMN, run - s)
		var x := _wave_from + _wave_dir * s
		if dives_at(x + _wave_dir * n * 0.5):
			var ink := DEEP_LINE
			ink.a *= minf(1.0, (s + 1.0) / MARK_FADE)
			var from := Vector2(fposmod(s - flow, VEIL.get_width() * TellStuff.ART), row * tall + tall - TidalWave.HEIGHT) / TellStuff.ART
			_marks.draw_texture_rect_region(VEIL, Rect2(at.x + minf(x, x + _wave_dir * n), at.y + surface_y + TidalWave.DEPTH - DEEP_CUT, n * _wave_dir, -DEEP_CUT),
				Rect2(from, Vector2(n, DEEP_CUT) / TellStuff.ART), ink)
		s += n


## Whether the water at `x` is open down past the wave's reach.
func dives_at(x: float) -> bool:
	var room := get_parent() as Room
	return room != null and not room.is_solid_at(Vector2(x, surface_y + 2.0)) and not room.is_solid_at(Vector2(x, surface_y + TidalWave.DEPTH))


## One stretch of the foam, `r` its (start, end, top), cut from a strip that repeats every
## 128 px of the run and is counted from where the wave is raised, so stretches join.
func _mark_along(at: Vector2, r: Vector3, row: int, flow: float, lit: Color) -> void:
	var size := Vector2(MARK_ALONG.get_width(), MARK_ALONG.get_height() / float(MARK_GROWS)) * TellStuff.ART
	var s := absf(r.x - _wave_from)
	var to := absf(r.y - _wave_from)
	while s < to:
		var u := fposmod(s - flow, size.x)
		var n := minf(to - s, size.x - u)
		var ink := lit
		if s < MARK_FADE:
			# It comes up out of the water he stands in.
			n = minf(n, 1.0)
			ink.a *= (s + 1.0) / MARK_FADE
		var x := _wave_from + _wave_dir * s
		var dest := Rect2(at.x + minf(x, x + _wave_dir * n), at.y + r.z - MARK_FOOT, n * _wave_dir, size.y)
		_marks.draw_texture_rect_region(MARK_ALONG, dest, Rect2(Vector2(u, row * size.y) / TellStuff.ART, Vector2(n, size.y) / TellStuff.ART), ink)
		s += n


## The foam on a step's face at `x`, from the top it leaves to the one it comes to: on the
## face's open side, streaming the way the water goes.
func _mark_climb(at: Vector2, x: float, from: float, to: float, row: int, flow: float, lit: Color) -> void:
	var size := Vector2(MARK_CLIMB.get_width() / float(MARK_GROWS), MARK_CLIMB.get_height()) * TellStuff.ART
	var up := to < from
	# The stone is ahead of a climb and behind a fall; the cell has it at its right.
	var stone := _wave_dir if up else -_wave_dir
	# It laps over the edge, into the run along the top.
	var y := minf(from, to) - MARK_LAP
	var foot := maxf(from, to)
	while y < foot:
		var v := fposmod(y + (flow if up else -flow), size.y)
		var n := minf(foot - y, size.y - v)
		var dest := Rect2(at.x + (x - size.x if stone > 0.0 else x), at.y + y, size.x * stone, n)
		_marks.draw_texture_rect_region(MARK_CLIMB, dest, Rect2(Vector2(row * size.x, v) / TellStuff.ART, Vector2(size.x, n) / TellStuff.ART), lit)
		y += n
