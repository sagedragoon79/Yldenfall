class_name Skyrend
extends Enemy
## Skyrend, the Storm Roc (design bible 8.6): a titanic thunderbird nesting
## on the highest spire, its wings made of rain clouds. Painted in parts (tools/art/skyrend_parts.py, bible 12.216).
##
## In the air it is mostly cloud: blows land at a third. Three dead conduits
## stand on the roost's islands; wake all three with Tempest Lance and the lightning
## grounds the bird. It crashes onto the cloud-stone floor and lies stunned,
## and every blow lands in full. Then it shakes the charge off, the conduits
## go dead, and it climbs back into the storm.
## - Feather volley: it hangs in the air and throws its wings wide (tell), then
##   flings a fan of five storm feathers. A parried feather flies back at it. A feather
##   dies on stone, so against a hero sheltering on the floor under an island it first
##   drops to the open mouth of that shelter and throws in along the floor (pass 748).
## - Dive bomb: it comes over you, rises, screaming, and fixes on you (tell), then
##   stoops through where you stood and climbs away. Can't be parried; step out
##   from under it or stride through it. It never stoops from further to one side
##   than DIVE_REACH, so the stoop is always steep (pass 713). It slants down to over
##   where he stood and drops straight onto it, landing on the ground he stood on, not
##   in it; where it will land is marked there from the tell's first frame, as wide as
##   the roc (pass 731). Nothing of the storm goes through the elves' cloud-stone: the
##   stoop ends on the first stone down its own column, so a hero who strides under an
##   island as it sets is come down on overhead, not through the roof. Planks are not
##   stone: a walkway does not stop a storm (pass 748).
## Circling, it flies clear over a hero standing on the middle island, and it costs
## nothing to touch as it climbs away from a dive or rises from the floor (pass 713).
## Phase 2 (below half): the storm breaks. Every few seconds a bolt marks the
## tallest point and strikes it: you, if you stand up on an island or a landing,
## or else one of the dead conduits, which wakes it. Stay low and let the storm
## help, or climb and risk it. But now a woken conduit drains after a few
## seconds unless all three wake together, and the volley throws seven.
## Phase 3 (below a quarter): the duel. Between dives and volleys it hovers
## over one of the open lanes between the islands and beats its wings (tell,
## dust stirring where the wind will rise), then holds there over a column of
## rising air (Updraft) while the storm waits. Ride the wind up past it and
## pogo its head: blows from above land in full while it holds the gale. It
## doesn't touch you while it beats. Grounding it with the conduits still works.

signal defeated

const DISPLAY_NAME := "Skyrend"
const EPITHET := "the Storm Roc"
const MAX_HP := 320
const INTRO_TIME := 1.6
const CIRCLE_TIME := 1.6
const VOLLEY_TELL := 0.6
const VOLLEY_FEATHERS := 5
const VOLLEY_FAN := 0.22
## How much of that fan it throws when it throws in under an island (pass 748).
const SHELTER_FAN := 0.3
const DIVE_TELL := 0.65
## The furthest to one side of you it stoops from. Past this it comes over first.
const DIVE_REACH := 140.0
## How fast it comes over (px/s), and the longest it takes about it.
const DIVE_SEEK := 340.0
const DIVE_SEEK_MAX := 2.4
## How fast it keeps over you through the tell: more than a run, less than a stride.
const DIVE_FOLLOW := 200.0
## How far over the arena's top the dive's tell may carry it.
const DIVE_RISE := 30.0
const DIVE_TIME := 0.5
const CLIMB_TIME := 0.9
const FALL_TIME := 0.5
const GROUND_TIME := 4.5
const RISE_TIME := 0.9
const DYING_TIME := 1.6
## Health fraction where the storm breaks.
const PHASE_2 := 0.5
const VOLLEY_FEATHERS_2 := 7
## Health fraction where the duel begins.
const PHASE_3 := 0.25
## The phase marks on the health bar (GameHud).
const PHASES := [PHASE_2, PHASE_3]
const GALE_TELL := 0.8
const GALE_TIME := 3.5
## How high over the arena's top it hovers to hold the gale.
const GALE_HOVER := 120.0
## How far above its body's top the updraft reaches.
const GALE_HEADROOM := 24.0
## Seconds between storm bolts in phase 2 (the first comes sooner).
const STORM_EVERY := 3.2
## In phase 2 a woken conduit goes dead again after this long, unless all three are awake.
const DRAIN_TIME := 6.0
## Standing this far above the floor makes you the tallest point.
const ELEVATED := 3.0 * 16.0
const DIVE_DAMAGE := 22
const TOUCH_DAMAGE := 14
## Its circling path: the middle of its figure of eight below the arena's top, how far it
## bobs either side of that, and how far it swoops down once it is out past the middle
## island (between SKY_HIGH and SKY_LOW of the eight's half width). High over the middle
## island, its body passes clear of a hero standing anywhere on it (SKY_CLEAR px over his
## head or more); low over the lanes, a dagger thrown up from the floor still reaches it.
const SKY_DROP := 6.0
const SKY_BOB := 14.0
const SKY_SAG := 60.0
const SKY_HIGH := 0.36
const SKY_LOW := 0.46
const SKY_CLEAR := 8.0
## Share of a blow that gets through its cloud while it flies.
const CLOUD := 0.3
## How high over the ground it lands on the stoop turns straight down (pass 731): over a
## standing hero's head (54 px), so the slant above never reaches one who stepped aside.
const DIVE_KNEE := 64.0
## The stoop's mark is drawn over the room's fog (z 4), as Gloamweaver's landing is.
const MARK_LAYER := 5
## The wind it drives ahead of the stoop, and the claws scored where it lands (pass 853, bible
## 12.278). The claws go CLAW_DEEP into stone and CLAW_SHALLOW into planks, and cool for
## SCAR_TIME once it has landed.
const WIND_SHADER := preload("res://shaders/stoop_wind.gdshader")
const CLAW_DEEP := 13.0
const CLAW_SHALLOW := 4.0
const SCAR_TIME := 0.45
const WIND_FPS := 20.0
## The least share of the way down the wind takes to come over the mark.
const WIND_SLANT := 0.6
## Its talons from its middle, facing east (world px): as it aims, and as it stoops.
const CLAWS := {"dive_tell": Vector2(20, 31), "dive": Vector2(-4, 37)}
## The painted parts: the body in each pose, and each wing through its beat. Two art pixels to
## a world pixel. The wings are far larger than its body box: the cloud doesn't take blows.
const ART := 0.5
const BODY := preload("res://assets/bosses/skyrend/body.png")
const WINGS := preload("res://assets/bosses/skyrend/wings.png")
const BODY_CELL := Vector2(288, 256)
const BODY_AT := Vector2(146, 126)
const WING_CELL := Vector2(368, 392)
const WING_AT := Vector2(212, 212)
## The wings' cells: a beat from high to low, then flung wide, swept back, fallen, and poised to
## stoop (two, trembling). The far wing's follow the near one's.
const BEATS := 9
const WING_WIDE := 9
const WING_SWEPT := 10
const WING_FALLEN := 11
const WING_POISED := 12
const WING_POSES := 14
## Pose -> its first cell of the body, how many it has, and where the near and the far wing
## join it (art pixels from its middle).
const POSES := {
	"fly": [0, 4, Vector2(-4, -12), Vector2(22, -18)],
	"cry": [4, 2, Vector2(-2, -14), Vector2(26, -20)],
	"dive": [6, 2, Vector2(8, -8), Vector2(26, 2)],
	"down": [8, 2, Vector2(-2, 12), Vector2(22, 8)],
	"aim": [10, 2, Vector2(0, -12), Vector2(24, -12)],
}
const BOLT := Color("f8f0b0")
const ARC := Color("b8a8ff")
## The feathers its mark is made of: its own violet quills, paler than the storm.
const PLUME := Color("d8c8f0")

## The arena's interior in pixels.
var arena := Rect2(16, 64, 928, 256)
var phase := 1
var _last := ""
## The last of the volley and the dive (the gale comes between them in phase 3).
var _last_move := ""
var _gale: Updraft
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _hit_done := false
## Set while it throws from the mouth of a shelter: the next fan goes in flat.
var _flat := false
## Tile column -> the top of the first cloud-stone down it (stone_above).
var _stone := {}
var _clock := 0.0
var _rng := RandomNumberGenerator.new()
var _storm := 0.0
## Conduit instance id -> seconds it has been awake (phase 2 drain).
var _charged := {}
## The ground the stoop ends on, set as it starts (pass 731).
var _ground := 0.0
var _marks: Node2D
## The way it will come down, dark and edged in the tell's gold, behind the hero (pass 879, bible 12.304).
var _lane: Node2D
var _wind: Node2D
## Where its claws last came down, cooling (stoop_mark's strip), and how long ago.
var _scar := Rect2()
var _scar_age := SCAR_TIME


func _init() -> void:
	max_hp = MAX_HP
	contact_damage = 0
	gold_min = 150
	gold_max = 200
	xp = 260
	body_size = Vector2(64, 52)
	body_centered = true
	uses_gravity = false
	knockback = 0.0
	state = "dormant"
	_rng.seed = 1987
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	super._ready()
	add_to_group("boss")
	# It flies through the islands; nothing stops a storm.
	collision_mask = 0
	launchable = false
	_marks = Node2D.new()
	_marks.z_index = MARK_LAYER
	# It lies on the ground, so it is laid out in the world and never moves with the roc.
	_marks.top_level = true
	_marks.draw.connect(_draw_marks)
	add_child(_marks)
	var mat := ShaderMaterial.new()
	mat.shader = WIND_SHADER
	_wind = Node2D.new()
	_wind.name = "Wind"
	_wind.material = mat
	_wind.show_behind_parent = true
	_wind.draw.connect(_draw_wind)
	_marks.add_child(_wind)
	_lane = Node2D.new()
	_lane.name = "Lane"
	_lane.material = mat.duplicate()
	(_lane.material as ShaderMaterial).set_shader_parameter("lane_only", 1.0)
	_lane.z_as_relative = false
	_lane.z_index = TellMark.BEHIND
	_lane.draw.connect(_draw_lane)
	_marks.add_child(_lane)


## Starts the fight (called by the arena once the player is inside).
func begin() -> void:
	global_position = Vector2(arena.get_center().x, arena.position.y - 60.0)
	set_state("intro")
	Sfx.play("roar", 0.1, 0.0)
	Feel.add_trauma(0.4)
	GameState.banner.emit(DISPLAY_NAME, EPITHET)


func health_fraction() -> float:
	return clampf(float(hp) / max_hp, 0.0, 1.0)


func tell(base: float) -> float:
	return maxf(Enemy.MIN_TELEGRAPH, base)


## Its opening (Enemy.punishable): struck down by its own lightning, it lies stunned.
func punishable() -> bool:
	return grounded()


func grounded() -> bool:
	return state == "grounded"


## Hovering over its updraft in phase 3: blows from above land in full.
func holding_gale() -> bool:
	return state == "gale"


## Where it hovers for the gale: over the open lane between the islands nearest x.
func gale_point(x: float) -> Vector2:
	var left := arena.position.x + arena.size.x / 3.0
	var right := arena.position.x + arena.size.x * 2.0 / 3.0
	var lane := left if absf(x - left) <= absf(x - right) else right
	return Vector2(lane, arena.position.y + GALE_HOVER)


func set_state(s: String) -> void:
	if not s.begins_with("gale") and is_instance_valid(_gale):
		_gale.queue_free()
		_gale = null
	super.set_state(s)


func airborne() -> bool:
	return not state in ["dormant", "fall", "grounded", "dying", "dead"]


## Where it likes to fly: a slow figure-eight across the sky over the islands.
func sky_point() -> Vector2:
	var c := Vector2(arena.get_center().x, arena.position.y + SKY_DROP)
	var out := sin(_clock * 0.7)
	return c + Vector2(out * arena.size.x * 0.36, sin(_clock * 1.4) * SKY_BOB + smoothstep(SKY_HIGH, SKY_LOW, absf(out)) * SKY_SAG)


## Touching it costs nothing: on the floor, holding the gale, as it lifts away from a dive or
## from the floor, and as it drops to the mouth of a shelter to throw. Those leave from or
## arrive beside the hero: a dive strided through, a grounded bird cut until it rose, a roc
## coming down the lane with no blow in it yet (pass 748).
func harmless_to_touch() -> bool:
	return not airborne() or state.begins_with("gale") or state in ["climb", "rise", "volley_seek"]


## Where it stoops from: over the hero, or DIVE_REACH to the side of him it is on.
func dive_station(px: float) -> float:
	return clampf(global_position.x, px - DIVE_REACH, px + DIVE_REACH)


func floor_y() -> float:
	return arena.end.y


## The three conduits on the islands.
func conduits() -> Array:
	return get_tree().get_nodes_in_group("conductor")


func all_awake() -> bool:
	var cs := conduits()
	if cs.is_empty():
		return false
	for c in cs:
		if not (c as Conduit).powered:
			return false
	return true


func _modify_damage(damage: int, dir: Vector2) -> int:
	if grounded():
		return damage
	if holding_gale() and dir.y > 0.0:
		return damage
	return maxi(1, roundi(damage * CLOUD))


func take_hit(damage: int, dir: Vector2) -> void:
	if state in ["dormant", "intro", "dying", "dead"]:
		return
	super.take_hit(damage, dir)
	_hitstun = 0.0
	velocity = Vector2.ZERO
	_check_phase()


func _check_phase() -> void:
	if phase == 1 and not dead and hp <= roundi(max_hp * PHASE_2):
		phase = 2
		_storm = STORM_EVERY * 0.5
		Sfx.play("roar", 0.05, 1.0)
		Feel.add_trauma(0.5)
		GameState.flash.emit(0.4)
	if phase == 2 and not dead and hp <= roundi(max_hp * PHASE_3):
		phase = 3
		Sfx.play("roar", 0.05, 3.0)
		Sfx.play("hydra_roar", 0.05, 0.0)
		Feel.add_trauma(0.6)
		GameState.flash.emit(0.5)


func _on_blocked(_dir: Vector2) -> void:
	pass


## Nothing staggers a storm.
func stagger() -> void:
	pass


func _think(delta: float) -> void:
	_clock += delta
	contact_damage = 0 if harmless_to_touch() else TOUCH_DAMAGE
	if phase >= 2:
		_drain(delta)
		# It draws the storm into its wings while it holds the gale.
		if airborne() and state != "intro" and not state.begins_with("gale"):
			_storm -= delta
			if _storm <= 0.0:
				_storm = STORM_EVERY
				_call_storm()
	match state:
		"dormant":
			velocity = Vector2.ZERO
		"intro":
			var k := clampf(state_time / INTRO_TIME, 0.0, 1.0)
			velocity = (sky_point() - global_position) * 3.0 * k
			if state_time >= INTRO_TIME:
				set_state("circle")
		"circle":
			face_player()
			velocity = ((sky_point() - global_position) * 2.5).limit_length(220.0)
			if _check_grounding():
				return
			if state_time >= CIRCLE_TIME:
				_choose()
		"volley_seek":
			# He is under stone: it comes over the open mouth of his shelter and drops down
			# it, never across the stone, and throws in along the floor.
			face_player()
			var over := absf(_to.x - global_position.x) > 8.0
			velocity = Vector2(clampf((_to.x - global_position.x) * 8.0, -DIVE_SEEK, DIVE_SEEK),
				(sky_point().y - global_position.y) * 2.5 if over else (_to.y - global_position.y) * 6.0)
			velocity = velocity.limit_length(DIVE_SEEK)
			if _check_grounding():
				return
			if (not over and absf(_to.y - global_position.y) < 8.0) or state_time >= DIVE_SEEK_MAX:
				global_position = _to
				velocity = Vector2.ZERO
				_flat = true
				set_state("volley_tell")
				Sfx.play("screech", 0.05, 2.0)
		"volley_tell":
			velocity = Vector2.ZERO
			face_player()
			if _check_grounding():
				return
			if state_time >= tell(VOLLEY_TELL):
				_volley()
				set_state("circle")
		"dive_seek":
			# Too far to one side for a steep stoop: it comes over him first.
			face_player()
			var sp := player()
			var gap := (dive_station(sp.global_position.x) - global_position.x) if sp != null else 0.0
			velocity = Vector2(clampf(gap * 8.0, -DIVE_SEEK, DIVE_SEEK), (sky_point().y - global_position.y) * 2.5)
			if _check_grounding():
				return
			if absf(gap) < 4.0 or state_time >= DIVE_SEEK_MAX:
				_begin_dive_tell()
		"dive_tell":
			face_player()
			# It keeps over him as he runs, but a stride leaves it behind.
			var tp := player()
			var drift := (dive_station(tp.global_position.x) - global_position.x) if tp != null else 0.0
			var lift := -40.0 if global_position.y > arena.position.y - DIVE_RISE else 0.0
			velocity = Vector2(clampf(drift * 8.0, -DIVE_FOLLOW, DIVE_FOLLOW), lift)
			if _check_grounding():
				return
			if state_time >= tell(DIVE_TELL):
				_from = global_position
				var target := stoop_target()
				_ground = stoop_ground(target)
				_to = stoop_end(target)
				_hit_done = false
				set_state("dive")
				Sfx.play("hydra_roar", 0.05, -2.0)
		"gale_tell":
			face_player()
			velocity = ((_to - global_position) * 6.0).limit_length(320.0)
			if _check_grounding():
				return
			if state_time >= tell(GALE_TELL):
				global_position = _to
				velocity = Vector2.ZERO
				_gale.active = true
				set_state("gale")
				Sfx.play("hydra_roar", 0.05, -4.0)
				Feel.add_trauma(0.25)
		"gale":
			face_player()
			velocity = Vector2.ZERO
			if _check_grounding():
				return
			if state_time >= GALE_TIME:
				_from = global_position
				set_state("climb")
		"dive":
			var k := clampf(state_time / DIVE_TIME, 0.0, 1.0)
			velocity = Vector2.ZERO
			global_position = along_stoop(k * k)
			if not _hit_done:
				_hit_done = hit_player_in_rect(body_rect(), DIVE_DAMAGE, false) != ""
			if state_time >= DIVE_TIME:
				Feel.add_trauma(0.3)
				_land_stoop()
				_from = global_position
				set_state("climb")
		"climb":
			var k := clampf(state_time / CLIMB_TIME, 0.0, 1.0)
			velocity = Vector2.ZERO
			global_position = _from.lerp(sky_point(), k * (2.0 - k))
			if state_time >= CLIMB_TIME:
				set_state("circle")
		"fall":
			# Struck down: it tumbles out of the sky onto the floor.
			var k := clampf(state_time / FALL_TIME, 0.0, 1.0)
			velocity = Vector2.ZERO
			global_position = _from.lerp(Vector2(_from.x, floor_y() - body_size.y * 0.5), k * k)
			if state_time >= FALL_TIME:
				Feel.add_trauma(0.6)
				Sfx.play("break", 0.0, 2.0)
				var d := Dust.new()
				d.setup("land")
				get_parent().add_child(d)
				d.global_position = Vector2(global_position.x, floor_y())
				set_state("grounded")
		"grounded":
			velocity = Vector2.ZERO
			if state_time >= GROUND_TIME:
				for c in conduits():
					(c as Conduit).reset()
				_charged.clear()
				_from = global_position
				set_state("rise")
				Sfx.play("hydra_roar", 0.05, 0.0)
		"rise":
			var k := clampf(state_time / RISE_TIME, 0.0, 1.0)
			velocity = Vector2.ZERO
			global_position = _from.lerp(sky_point(), k * k)
			if state_time >= RISE_TIME:
				set_state("circle")
		_:
			set_state("circle")


## All three conduits awake: the lightning grounds it.
func _check_grounding() -> bool:
	if not all_awake():
		return false
	_from = global_position
	set_state("fall")
	Sfx.play("zap", 0.0, 4.0)
	Feel.add_trauma(0.5)
	GameState.flash.emit(0.5)
	for c in conduits():
		LightningArc.spawn(get_parent(), (c as Conduit).spark_point(), center())
	return true


## Where the next bolt falls: the tallest point. That's you when you stand up
## on the islands; otherwise a dead conduit. INF when there is nothing to strike.
func strike_target() -> Vector2:
	var p := player()
	if p != null and not p.dead and p.global_position.y < floor_y() - ELEVATED:
		return p.global_position
	var dead_ones := conduits().filter(func(c: Conduit) -> bool: return not c.powered)
	if dead_ones.is_empty():
		return Vector2.INF
	return (dead_ones[_rng.randi_range(0, dead_ones.size() - 1)] as Conduit).global_position


func _call_storm() -> void:
	var at := strike_target()
	if at.x == INF:
		return
	var s := StormStrike.new()
	s.boss = self
	s.top = arena.position.y
	get_parent().add_child(s)
	s.global_position = at


## Phase 2: a lone woken conduit loses its charge unless all three wake together.
func _drain(delta: float) -> void:
	if all_awake():
		return
	for c in conduits():
		var cd := c as Conduit
		var id := cd.get_instance_id()
		if not cd.powered:
			_charged.erase(id)
			continue
		_charged[id] = float(_charged.get(id, 0.0)) + delta
		if _charged[id] >= DRAIN_TIME:
			cd.reset()
			_charged.erase(id)


func _choose() -> void:
	var p := player()
	if p == null:
		return
	# Alternate, wherever he stands: on an island the stoop ends on its top (pass 731).
	var pick := "dive" if _last_move == "volley" else "volley"
	# In the duel every other move is the gale.
	if phase >= 3 and _last != "gale":
		pick = "gale"
	# Under an island's cloud-stone neither the stoop nor the gale can be played at him, and
	# nothing there answers a hero who simply stands (pass 748). It throws instead, and
	# throws from the mouth of his shelter.
	var roost := throw_point(stoop_target())
	if roost.x != INF:
		pick = "volley"
	_last = pick
	if pick != "gale":
		_last_move = pick
	if pick == "gale":
		_begin_gale(p.global_position.x)
		return
	if pick == "volley":
		_flat = false
		if roost.x != INF:
			# A lower cry as it comes down the lane; the wings-wide screech is at the mouth.
			_to = roost
			set_state("volley_seek")
			Sfx.play("screech", 0.05, 0.0)
		else:
			set_state("volley_tell")
			Sfx.play("screech", 0.05, 2.0)
	elif absf(dive_station(p.global_position.x) - global_position.x) >= 4.0:
		set_state("dive_seek")
	else:
		_begin_dive_tell()


func _begin_dive_tell() -> void:
	set_state("dive_tell")
	Sfx.play("screech", 0.05, 4.0)


## It flies to the lane nearest x and beats its wings: dust stirs where the wind will rise.
func _begin_gale(x: float) -> void:
	_to = gale_point(x)
	set_state("gale_tell")
	Sfx.play("screech", 0.05, 0.0)
	_gale = Updraft.new()
	_gale.height = floor_y() - (_to.y - body_size.y * 0.5 - GALE_HEADROOM)
	get_parent().add_child(_gale)
	_gale.global_position = Vector2(_to.x, floor_y())


func _volley() -> void:
	var off := player_offset()
	var aim := off.normalized() if off.x != INF else Vector2(facing, 1).normalized()
	var fan := VOLLEY_FAN
	if _flat:
		# Thrown in under an island: a flat, tight fan that runs the pocket instead of
		# spending four feathers of five on the stone above and the floor below.
		aim = Vector2(signf(off.x) if off.x != INF and off.x != 0.0 else facing, 0.0)
		fan = VOLLEY_FAN * SHELTER_FAN
		_flat = false
	var half := (VOLLEY_FEATHERS if phase == 1 else VOLLEY_FEATHERS_2) / 2
	for k in range(-half, half + 1):
		var f := HarpyFeather.new()
		f.thrower = self
		f.velocity = aim.rotated(k * fan) * 220.0
		get_parent().add_child(f)
		f.global_position = center() + aim * 20.0
	Sfx.play("feather", 0.05, 2.0)


## What the stoop sets on: his middle, where he stands as the tell ends.
func stoop_target() -> Vector2:
	var p := player()
	return p.global_position + Vector2(0, -16) if p != null else Vector2(global_position.x, floor_y())


## The top of the ground under `at`: the first stone or planks at or below it, else the floor.
func ground_under(at: Vector2) -> float:
	var room := get_parent() as Room
	if room != null:
		var y := at.y
		while y < floor_y():
			var probe := Vector2(at.x, y)
			if room.is_solid_at(probe) or room.is_one_way_at(probe):
				return floorf(y / Room.TILE) * Room.TILE
			y += 4.0
	return floor_y()


## The top of the first cloud-stone down the column at `x`, or INF where that column is open
## sky all the way to the floor. Planks are not stone: a walkway does not stop a storm.
func stone_above(x: float) -> float:
	var room := get_parent() as Room
	if room == null:
		return INF
	# The room never moves, so each column is read once and kept (it is asked for every
	# frame the stoop's mark is drawn).
	var col := int(floorf(x / Room.TILE))
	if _stone.has(col):
		return _stone[col]
	var found := INF
	var y := arena.position.y
	while y < floor_y():
		if room.is_solid_at(Vector2(x, y)):
			found = floorf(y / Room.TILE) * Room.TILE
			break
		y += 4.0
	_stone[col] = found
	return found


## The ground a stoop at `target` ends on: the ground under him, unless cloud-stone stands
## between, and then the stone. Until pass 748 it asked only for the ground under him, so a
## hero sheltering on the floor under an island was stooped at straight through the island.
## Nothing of the storm goes through the elves' stone now: it comes down on the roof.
func stoop_ground(target: Vector2) -> float:
	var under := ground_under(target)
	var stone := stone_above(target.x)
	return stone if stone < under else under


## True where `at` stands under cloud-stone: a stoop at it could only come through the stone,
## and the volley's ordinary line is into the stone too, since a feather dies on it. The
## fight has to come at what stands there another way (pass 748).
func sheltered(at: Vector2) -> bool:
	return stone_above(at.x) < ground_under(at) - 1.0


## Where it throws from at a hero under a roof: the open ground a tile past the nearer edge
## of his shelter, down at the height of the ground he stands on, so the fan runs in under
## the stone instead of into it. Vector2.INF where he stands under open sky and it throws
## from wherever it circles.
func throw_point(at: Vector2) -> Vector2:
	if not sheltered(at):
		return Vector2.INF
	var ground := ground_under(at)
	var best := INF
	for dir: float in [-1.0, 1.0]:
		var x := at.x
		var found := false
		while x > arena.position.x and x < arena.end.x:
			x += dir * 8.0
			if stone_above(x) >= ground:
				found = true
				break
		if not found:
			continue
		# A tile out past the lip, so the throw and the drop both clear the stone.
		var mouth := x + dir * Room.TILE
		if best == INF or absf(mouth - global_position.x) < absf(best - global_position.x):
			best = mouth
	if best == INF:
		return Vector2.INF
	best = clampf(best, arena.position.x + body_size.x * 0.5, arena.end.x - body_size.x * 0.5)
	return Vector2(best, ground - body_size.y * 0.5 - 2.0)


## Where a stoop at `target` ends: on the ground under it. Until pass 731 it ran on 60 px
## past him along its slant, onto the floor or 50 px into an island's stone, so it landed
## up to 50 px beyond him and a step away on an island's top stepped into it.
func stoop_end(target: Vector2) -> Vector2:
	return Vector2(target.x, stoop_ground(target) - body_size.y * 0.5)


## The point `f` (0 to 1) of the way along the stoop by distance: a slant from where it set
## to DIVE_KNEE over where it lands, then straight down.
func along_stoop(f: float) -> Vector2:
	var knee := _to - Vector2(0.0, DIVE_KNEE)
	if _from.y >= knee.y:
		return _from.lerp(_to, f)
	var slant := _from.distance_to(knee)
	var d := f * (slant + DIVE_KNEE)
	return _from.lerp(knee, d / slant) if d < slant else knee.lerp(_to, (d - slant) / DIVE_KNEE)


## Where the stoop will land (pass 731), a strip whose top is the ground under him, as wide
## as the roc and centred under his feet. From the tell's first frame: it moves with him
## while the roc keeps over him, and holds still once the stoop has set, until it lands.
## Empty at any other time.
func stoop_mark() -> Rect2:
	var end := Vector2.INF
	var ground := 0.0
	if state == "dive_tell" and player() != null:
		var target := stoop_target()
		end = stoop_end(target)
		ground = stoop_ground(target)
	elif state == "dive":
		end = _to
		ground = _ground
	if end.x == INF:
		return Rect2()
	return Rect2(end.x - body_size.x * 0.5, ground, body_size.x, 4.0)


## Its claws strike the ground they were marked on: the wind bursts out along it, feathers fly,
## and the claws' scars are left to cool.
func _land_stoop() -> void:
	_scar = stoop_mark()
	_scar_age = 0.0
	for kind: String in ["slam", "feathers"]:
		var d := Dust.new()
		d.setup(kind)
		get_parent().add_child(d)
		d.global_position = Vector2(_to.x, _ground)


## The ground that is really there under the mark `m`, west to east: an island's edge can end
## inside it, and nothing is scored in the air.
func scored_ground(m: Rect2) -> Vector2:
	var room := get_parent() as Room
	if room == null:
		return Vector2(m.position.x, m.end.x)
	var mid := m.get_center().x
	var out := Vector2(mid, mid)
	var y := m.position.y + 2.0
	for side: float in [-1.0, 1.0]:
		var x := mid
		while absf(x - mid) < m.size.x * 0.5 and (room.is_solid_at(Vector2(x + side, y)) or room.is_one_way_at(Vector2(x + side, y))):
			x += side
		if side < 0.0:
			out.x = x
		else:
			out.y = x
	return out


func body_rect() -> Rect2:
	return Rect2(global_position - body_size * 0.5, body_size)


func die() -> void:
	if state == "dying":
		return
	set_state("dying")
	dead = true
	collision_layer = 0
	contact_damage = 0
	Feel.boss_kill(1.0)
	Feel.add_trauma(0.8)
	Sfx.play("roar", 0.0, 2.0)


func _process(delta: float) -> void:
	queue_redraw()
	if _marks != null:
		_marks.queue_redraw()
		_wind.queue_redraw()
		_lane.queue_redraw()
	if state == "dive_tell":
		# The storm draws breath: the rain thins while it aims.
		get_tree().call_group(SheetRain.GROUP, "hush")
	if _scar_age < SCAR_TIME and not TimeStop.active():
		_scar_age += delta
	if state != "dying":
		return
	state_time += delta
	if int(state_time * 10.0) % 3 == 0:
		var d := Dust.new()
		d.setup("feathers")
		get_parent().add_child(d)
		d.global_position = global_position + Vector2(_rng.randf_range(-30, 30), _rng.randf_range(-16, 16))
	if state_time >= DYING_TIME:
		state = "dead"
		defeated.emit()
		super.die()


func _draw() -> void:
	if state == "dormant":
		wash(false)
		return
	var t := Time.get_ticks_msec() * 0.001
	var white := flashing() or (state.ends_with("_tell") and telegraph_pulse())
	if state == "dying":
		white = int(state_time * 12.0) % 2 == 0
	var look := pose()
	var p: Array = POSES[look]
	var sway := int(t * (2.0 if look == "down" else 7.0)) % int(p[1])
	if airborne():
		_draw_rain(t)
	_part(WINGS, WING_CELL, WING_POSES + wing_cell(t, true), p[3], WING_AT)
	_part(BODY, BODY_CELL, int(p[0]) + sway, Vector2.ZERO, BODY_AT)
	_part(WINGS, WING_CELL, wing_cell(t, false), p[2], WING_AT)
	wash(white)
	if state == "grounded" or state.ends_with("_tell"):
		_draw_sparks(t)


## How it holds its body: crying through a tell, bent to its mark before the stoop, head down
## in it, slumped once struck.
func pose() -> String:
	match state:
		"volley_tell", "gale_tell":
			return "cry"
		"dive_tell":
			return "aim"
		"dive":
			return "dive"
		"fall", "grounded", "dying", "dead":
			return "down"
	return "fly"


## Which of its cells a wing is in. The volley's tell flings both wide; the dive's folds
## them over its back, trembling (pass 844: held high, it was only another beat); the gale's beats them hard; the far wing runs a little ahead of the near.
func wing_cell(t: float, far: bool) -> int:
	var lead := 0.5 if far else 0.0
	match state:
		"volley_tell":
			return WING_WIDE
		"dive_tell":
			return WING_POISED + (int(t * 15.0) + int(far)) % 2
		"dive":
			return WING_SWEPT
		"fall", "grounded", "dying", "dead":
			return WING_FALLEN
		"gale_tell":
			return _beat(t * 18.0 + lead)
		"gale":
			return _beat(t * 14.0 + lead)
		"climb", "rise":
			return _beat(t * 11.0 + lead)
	return _beat(t * 5.0 + lead)


func _beat(phase_at: float) -> int:
	return roundi((0.5 - 0.5 * cos(phase_at)) * (BEATS - 1))


## Cell `i` of a painted part, its `origin` (art pixels) laid at `at` (art pixels from the
## roc's middle) on the art's own half-pixel grid, facing its way.
func _part(tex: Texture2D, cell: Vector2, i: int, at: Vector2, origin: Vector2) -> void:
	var columns := int(tex.get_width() / cell.x)
	var world := ((global_position + Vector2(at.x * facing, at.y) * ART) / ART).round() * ART - global_position
	draw_set_transform(world, 0.0, Vector2(ART * facing, ART))
	draw_texture_rect_region(tex, Rect2(-origin, cell), Rect2(Vector2(i % columns, i / columns) * cell, cell))
	draw_set_transform(Vector2.ZERO)


## Rain falls out of the cloud on its wings as it flies.
func _draw_rain(t: float) -> void:
	for i in 7:
		var drop := fmod(t * 1.6 + i * 0.37, 1.0)
		var at := (Vector2((-8.0 - i * 9.0) * facing, 4.0 + i * 5 % 11 + drop * 46.0) / ART).round() * ART
		draw_rect(Rect2(at, Vector2(ART, 4.0)), ARC * Color(1, 1, 1, 1.0 - drop))


## Lightning crawling over it: the tell's charge, or the bolt that grounded it.
func _draw_sparks(t: float) -> void:
	for k in 3:
		var a := Vector2(_rng.randf_range(-60, 60), _rng.randf_range(-36, 15))
		var b := a + Vector2(_rng.randf_range(-14, 14), _rng.randf_range(-14, 14))
		var mid := (a + b) * 0.5 + Vector2(_rng.randf_range(-4, 4), _rng.randf_range(-4, 4))
		var col := BOLT if int(t * 20.0 + k) % 2 == 0 else ARC
		draw_polyline(PackedVector2Array([a, mid, b]), col, 1.0)


## Where its talons are (world px).
func claws() -> Vector2:
	var at: Vector2 = CLAWS.get(state, CLAWS["dive"])
	return global_position + Vector2(at.x * facing, at.y)


## The wind it drives down on the mark, from its talons along the way it will come, and the
## claws scored in the ground there (pass 853). Both are told to the shader in world px. Once
## it has landed only the scars are left, cooling. Returns the box to paint, empty for none.
func _tell_wind() -> Rect2:
	var m := stoop_mark()
	var left := clampf(1.0 - _scar_age / SCAR_TIME, 0.0, 1.0)
	var cooling := m.size.x <= 0.0
	if cooling:
		if left <= 0.0:
			return Rect2()
		m = _scar
	var from := claws()
	var knee := Vector2(m.get_center().x, m.position.y - DIVE_KNEE - body_size.y * 0.5)
	# Hanging low, it still slants over: the wind always leaves the talons.
	knee.y = maxf(knee.y, lerpf(from.y, m.position.y, WIND_SLANT))
	var room := get_parent() as Room
	var stone := room == null or room.is_solid_at(Vector2(m.get_center().x, m.position.y + 2.0))
	var there := scored_ground(m)
	for on: Node2D in [_wind, _lane]:
		_tell_wind_to(on.material as ShaderMaterial, from, knee, m, there, stone, left if cooling else -1.0)
	var box := m.grow_individual(0.0, 2.0, 0.0, CLAW_DEEP)
	if not cooling:
		box = box.merge(Rect2(from, Vector2.ZERO).grow(24.0))
	return box


## Tells one of the two strips where the roc will come down and how far on it is.
func _tell_wind_to(mat: ShaderMaterial, from: Vector2, knee: Vector2, m: Rect2, there: Vector2, stone: bool, cooling: float) -> void:
	var k := clampf(state_time / tell(DIVE_TELL), 0.0, 1.0) if state == "dive_tell" else 1.0
	mat.set_shader_parameter("claw", from)
	mat.set_shader_parameter("knee", knee)
	mat.set_shader_parameter("ground", m.position.y)
	mat.set_shader_parameter("half_width", m.size.x * 0.5)
	mat.set_shader_parameter("west", there.x)
	mat.set_shader_parameter("east", there.y)
	mat.set_shader_parameter("deep", CLAW_DEEP if stone else CLAW_SHALLOW)
	mat.set_shader_parameter("rake", float(facing))
	mat.set_shader_parameter("k", k)
	mat.set_shader_parameter("falling", 1.0 if state == "dive" else 0.0)
	mat.set_shader_parameter("cooling", cooling)
	mat.set_shader_parameter("clock", floorf(state_time * WIND_FPS) / WIND_FPS)
	mat.set_shader_parameter("gold_waiting", TellMark.GOLD_WAITING)
	mat.set_shader_parameter("gold", TellMark.gold(k))
	mat.set_shader_parameter("gold_seam", TellMark.SEAM_GOLD)


func _draw_lane() -> void:
	if state == "dive_tell":
		_lane.draw_rect(_tell_wind(), Color.WHITE)


func _draw_wind() -> void:
	var box := _tell_wind()
	if box.has_area():
		_wind.draw_rect(box, Color.WHITE)


## The stoop's mark (pass 731), over the fog: the ground split in the tell's gold as wide as the
## roc, where the stoop ends, with the dust it beats up at each end (pass 879, bible 12.304). It is
## storm light only once the roc stoops, and stays lit until it lands.
func _draw_marks() -> void:
	var m := stoop_mark()
	if m.size.x <= 0.0:
		return
	var cv := _marks
	var k := clampf(state_time / tell(DIVE_TELL), 0.0, 1.0) if state == "dive_tell" else 1.0
	var o := m.position
	if state == "dive_tell":
		TellMark.paint(cv, TellMark.split_parts(o.x, o.y, m.size.x, k))
	else:
		TellMark.ground(cv, o.x, o.y, m.size.x, BOLT.lerp(Color.WHITE, 0.6), k)
	TellStuff.dress(cv, TellStuff.FEATHER, o.x, o.y, m.size.x, TellMark.gold(k) if state == "dive_tell" else PLUME, k, state_time)
