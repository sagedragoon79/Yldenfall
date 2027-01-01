class_name CrystalDwarf
extends Enemy
## A dwarf of Vorrhallow fused with the Everbloom (design bible 7, Vorrhallow). Magenta
## crystal has grown out of his back like a shell and swallowed his right arm.
## He trudges toward you, and with you ahead of him he raises the crystal fist
## (it brightens: the telegraph) and drives it into the floor. A chain of crystal
## spikes erupts along the floor toward you, one after another: jump them. His
## fist stays rooted for a moment after, and that is the time to hit him. His
## crystal back turns any blow from behind; only a pogo from above gets past it.

const WALK_SPEED := 22.0
const SIGHT := Vector2(150, 48)
const REACH := 120.0
const WINDUP := 0.6
const ROOTED := 0.9
const RECOVER := 0.35
const COOLDOWN := 0.8
const TURN_DELAY := 0.6
const SPIKES := 6
const SPIKE_GAP := 20.0
const SPIKE_STEP := 0.09
const FIST_DAMAGE := 16
## The sheet's animation for each state (docs/art/enemy-style-guide.md 4).
const ANIMS := {"idle": "idle", "walk": "walk", "windup": "windup", "rooted": "rooted", "recover": "recover"}
## The raised crystal fist in the windup (world px from his feet, facing right), where it blazes.
const FIST_AT := Vector2(6, -30)
const CRYSTAL_LIGHT := Color("f0a0f0")
## The lane his spikes will rise along, lit through the windup (bible 12.144 and 12.291): a gold crack
## runs along the floor from his fist over `LANE_RUN` of the windup, and every spike stands over it in
## outline, as tall as it will come, from the first frame. Gold, since the hall grows pink crystal.
const LANE_RUN := 0.4
## The lane draws on its own layer over the tide (`Tide`, z 1), so it reads under water,
## and under the struck foe (`Enemy.STRUCK_Z`, 3).
const LANE_Z := 2
## The crystal on his back (world px from his feet, facing right): where his glow sits
## (`FoeGlow`, bible 12.52), and its half extents.
const CRYSTAL_AT := Vector2(-3, -20)
const GLOW_REACH := Vector2(30, 28)

## In the Evercrown his crystal's own magenta is the hall's, so it left him violet on violet
## (bible 12.237): there his glow is a cold pale light, and corruption lifts
## and cools his steel, where it darkens every other foe. His keyline is near black and stays so.
const COLD_LIGHT := Color("a4e4f4")
const COLD_CAST := Color(1.25, 1.42, 1.42)

var _struck := false
var _behind_time := 0.0
var _cool := 0.0
var _died_at := -1.0
## The light his crystal throws on the dark behind him.
var glow: FoeGlow
## The layer the lit lane is drawn on (LANE_Z).
var lane_fx: Node2D


## Draws the dwarf's lit lane on its own layer.
class LaneFx extends Node2D:
	var dwarf: CrystalDwarf

	func _draw() -> void:
		dwarf.draw_lane(self)


func _init() -> void:
	max_hp = 48
	gold_min = 9
	gold_max = 15
	poison_drops = true
	xp = 24
	contact_damage = 14
	body_size = Vector2(20, 28)
	knockback = 30.0
	corrupt_cast = COLD_CAST


func _ready() -> void:
	super._ready()
	glow = FoeGlow.new()
	glow.color = COLD_LIGHT if FoeLight.zone_of(self) == "evercrown" else CRYSTAL_LIGHT
	glow.reach = GLOW_REACH
	glow.at = CRYSTAL_AT
	add_child(glow)
	lane_fx = LaneFx.new()
	lane_fx.dwarf = self
	lane_fx.z_as_relative = false
	lane_fx.z_index = LANE_Z
	add_child(lane_fx)


## How strongly his crystal glows now: out when he is dead, swelling through the windup.
func glow_strength() -> float:
	if dead:
		return 0.0
	if state == "windup":
		return 1.0 + clampf(state_time / WINDUP, 0.0, 1.0)
	return 1.0


## True while his fist is rooted in the floor.
func rooted() -> bool:
	return state == "rooted"


func _modify_damage(damage: int, dir: Vector2) -> int:
	# The crystal on his back turns a blow from behind, unless it comes down from
	# above or his fist is stuck in the floor.
	if dir.y > 0.0 or rooted() or is_staggered():
		return damage
	if dir.x != 0.0 and signf(dir.x) == facing:
		return 0
	return damage


func _think(delta: float) -> void:
	_cool -= delta
	var off := player_offset()
	var seen := off.x != INF and absf(off.x) < SIGHT.x and absf(off.y) < SIGHT.y
	var in_front := seen and signf(off.x) == facing
	match state:
		"idle", "walk":
			if state == "idle":
				set_state("walk")
			if in_front and absf(off.x) < REACH and is_on_floor() and _cool <= 0.0:
				velocity.x = 0.0
				set_state("windup")
				Sfx.play("swell", 0.1, -4.0)
				return
			_behind_time = _behind_time + delta if seen and not in_front else 0.0
			if _behind_time > TURN_DELAY:
				facing = -facing
				_behind_time = 0.0
			if is_on_floor() and (_wall_ahead() or not _floor_ahead()):
				facing = -facing
			velocity.x = facing * WALK_SPEED
		"windup":
			velocity.x = 0.0
			if state_time >= WINDUP:
				_struck = false
				set_state("rooted")
		"rooted":
			velocity.x = 0.0
			if not _struck:
				_struck = true
				hit_player_in_rect(fist_rect(), FIST_DAMAGE, false)
				_erupt()
			if state_time >= ROOTED:
				set_state("recover")
		"recover":
			velocity.x = 0.0
			if state_time >= RECOVER:
				_cool = COOLDOWN
				set_state("walk")
		_:
			set_state("walk")


## Where the fist comes down, just in front of him.
func fist_rect() -> Rect2:
	var x := global_position.x + facing * (body_size.x * 0.5 + 6.0)
	return Rect2(Vector2(x - 8.0, global_position.y - 16.0), Vector2(16, 16))


## The spikes burst along the floor away from him, stopping at a wall or a ledge.
func _erupt() -> void:
	Feel.add_trauma(0.25)
	Sfx.play("break", 0.05, 3.0)
	var spots := spike_spots()
	for i in spots.size():
		var s := CrystalSpike.new()
		s.delay = i * SPIKE_STEP
		s.marked = true
		s.told = WINDUP
		get_parent().add_child(s)
		s.global_position = spots[i]


## Where the spikes will rise (world positions on the floor), stopping at a wall or a
## ledge: the eruption and the lane lit through the windup both read it.
func spike_spots() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var room := get_parent() as Room
	for i in SPIKES:
		var at := Vector2(global_position.x + facing * (body_size.x * 0.5 + 14.0 + i * SPIKE_GAP), global_position.y)
		if room != null and (room.is_solid_at(at + Vector2(0, -6)) or not (room.is_solid_at(at + Vector2(0, 4)) or room.is_one_way_at(at + Vector2(0, 4)))):
			break
		out.append(at)
	return out


## How far along the lane the crack has run (0 to 1) at this point in the windup.
func lane_lit() -> float:
	if state != "windup" or dead:
		return 0.0
	return clampf(maxf(state_time, 1.0 / 60.0) / (WINDUP * LANE_RUN), 0.0, 1.0)


## The lit lane in his own space: the crack's start and end x on the floor line, every
## spike spot (each seam's x) and those the crack has reached. Empty while nothing is lit.
func lane_now() -> Dictionary:
	var lit := lane_lit()
	if lit <= 0.0:
		return {}
	var spots := spike_spots()
	if spots.is_empty():
		return {}
	var x0 := facing * (body_size.x * 0.5 - 4.0)
	var x1 := spots[spots.size() - 1].x - global_position.x + facing * 6.0
	var tip := lerpf(x0, x1, lit)
	var seams: Array[float] = []
	var reached: Array[float] = []
	for s in spots:
		var sx := s.x - global_position.x
		seams.append(sx)
		if (sx - x0) * facing <= (tip - x0) * facing:
			reached.append(sx)
	return {"from": x0, "to": tip, "seams": seams, "reached": reached}


func _wall_ahead() -> bool:
	return test_move(global_transform, Vector2(facing * 4, 0))


func _floor_ahead() -> bool:
	var t := global_transform.translated(Vector2(facing * (body_size.x * 0.5 + 2), 0))
	return test_move(t, Vector2(0, 6))


func die() -> void:
	_died_at = Time.get_ticks_msec() * 0.001
	super.die()


func _process(_delta: float) -> void:
	if glow != null:
		glow.strength = glow_strength()
	if lane_fx != null:
		lane_fx.queue_redraw()
	# The dissolve runs after death, when the body no longer redraws itself: keep
	# the collapse playing under it.
	if dead and dissolving():
		queue_redraw()


## The animation and its time for what he is doing now.
func anim_now() -> Array:
	if dead:
		return ["death", Time.get_ticks_msec() * 0.001 - _died_at]
	if is_staggered():
		return ["stagger", state_time]
	if _hitstun > 0.0:
		return ["hurt", HITSTUN - _hitstun]
	var a: String = ANIMS.get(state, "idle")
	if a == "walk" and absf(velocity.x) < 1.0:
		a = "idle"
	return [a, state_time if a != "idle" and a != "walk" else Time.get_ticks_msec() * 0.001]


func _draw() -> void:
	var glow := state == "windup" and telegraph_pulse()
	var now := anim_now()
	draw_sheet("crystal_dwarf", now[0], now[1], flashing() or glow)
	if state == "windup" and not dead:
		# The raised fist brightens: the tell.
		draw_circle(FIST_AT * Vector2(facing, 1), 8.0 + 3.0 * sin(state_time * 30.0), Color(CRYSTAL_LIGHT, 0.25))


## The crack along the floor to where the spikes will rise, a jagged gold line on the floor's top with a
## hot running tip, and the spikes' own outlines over it. The nearest comes first, so its light climbs first.
func draw_lane(on: CanvasItem) -> void:
	TellMark.paint(on, lane_cells())


## What is drawn of the lane now, as (rect, colour).
func lane_cells() -> Array:
	var out: Array = []
	var lane := lane_now()
	if lane.is_empty():
		return out
	var x0: float = lane["from"]
	var x1: float = lane["to"]
	var hot := TellMark.gold(state_time / WINDUP)
	var b := ceilf(maxf(x0, x1))
	var x := floorf(minf(x0, x1))
	while x < b:
		# A step of three pixels, rising a pixel on every other step: a crack, not a rule.
		var up := 1.0 if int(absf(x) / 3.0) % 2 == 0 else 0.0
		var w := minf(3.0, b - x)
		out.append([Rect2(x, -2.5 - up, w, 2.5 + up), TellMark.SEAM_GOLD])
		out.append([Rect2(x, -2.0 - up, w, 1.0), hot])
		x += 3.0
	# The running tip burns hot.
	out.append([Rect2(x1 - 2.5, -4.0, 5.0, 4.0), TellMark.SEAM_GOLD])
	out.append([Rect2(x1 - 1.5, -3.0, 3.0, 2.0), TellMark.GOLD_HOT])
	var seams: Array = lane["seams"]
	for i in seams.size():
		out.append_array(CrystalSpike.outline(global_position.x + float(seams[i]), seams[i], CrystalSpike.burnt(state_time, 0.0, WINDUP + i * SPIKE_STEP)))
	return out
