class_name ThaneVorrund
extends Enemy
## Thane Vorrund, the Unweeping (design bible 8.7): the dwarf king who
## bargained with the Everbloom to save his people. Regal, tragic, half of him
## grown over with magenta crystal, a great-axe in his hands. The boss of
## Vorrhallow, in his flooded throne hall.
##
## Phase 1, the duel: he walks you down and swings heavy two-blow combos, a
## chop (the axe raised overhead, its edge glinting) then a low sweep. Both can
## be parried, and a parry leaves him reeling and open. Otherwise his crystal
## half turns half of every blow. Run from him and he leaps after you and
## brings the axe down, shaking shockwaves across the floor.
##
## Phase 2 (below half), the throne: he leaps up onto his dais, plants the axe
## at its front edge and wards himself in crystal, untouchable from the sides;
## crystal thorns line the dais. From the throne he calls crystal shards up out of the floor, nearest
## the dais first. Each glows before it bursts out and shoots up to the vault.
## Hold them in the air with the Stillstone and they are a stair up to his
## crown: strike down on it and he is thrown from the dais to lie at its foot,
## open and harmless to touch, then duels again until he climbs back. From the throne he also calls his household guard: a
## Shade Knight rises out of the flood at the far end of the hall (twice in a
## fight at most, and never while one stands). His guard will not serve the
## stillglass, and goes down with him.
##
## Phase 3 (below a fifth), the Everbloom takes him: his body cracks open, the
## crystal blazing through, and he comes down off the throne for good. Frantic
## now, he walks you down faster, his tells shorter (never under
## MIN_TELEGRAPH), and every combo ends with the axe driven into the floor and
## a line of crystal spikes bursting out toward you. Cracked, he no longer turns
## half a blow, and a parry still throws him reeling.

signal defeated

const DISPLAY_NAME := "Thane Vorrund"
const EPITHET := "the Unweeping"
const MAX_HP := 320
const PHASES := [0.5, 0.2]
const WALK_SPEED := 40.0
const COMBO_RANGE := 70.0
const LEAP_RANGE := 150.0
const CHOP_TELL := 0.6
const SWEEP_TELL := 0.4
const LEAP_TELL := 0.6
const SUMMON_TELL := 0.5
## Phase 2 duel tells are this fraction as long (never under MIN_TELEGRAPH).
const FAST := 0.8
## Phase 3 tells are this fraction as long, and he walks this much faster.
const FRANTIC := 0.65
const FRANTIC_WALK := 1.8
const BURST_TELL := 0.45
const SPIKES := 6
const SPIKE_GAP := 22.0
const SPIKE_STEP := 0.08
## The stillglass taking him: he roars and cracks, untouchable, this long.
const POSSESSED := 1.4
const STRIKE_TIME := 0.16
const CHOP_DAMAGE := 20
const SWEEP_DAMAGE := 16
const SLAM_DAMAGE := 22
const THORN_DAMAGE := 10
const RECOVER := 0.8
const LEAP_AIR := 0.7
const STAGGER := 1.2
## Thrown from the throne: down and open this long, counted from when he lands.
const FALLEN := 1.8
## The box he stands in, and the one he lies in once he is thrown down (pass 749):
## a king on his back is as long as he was tall and no taller than his chest, and
## every blow is tested against the box, so the opening is where the body is drawn.
const STANDING := Vector2(34, 62)
const LYING := Vector2(STANDING.y, STANDING.x)
## How he is thrown: off the dais's front, to land THROWN_REACH px or so before it
## and lie where he lands (pass 714; he slid 470 px down the hall before, at 260 px/s
## for as long as he was open, and a hero who ran at 165 never reached him).
const THROWN := Vector2(-175.0, -220.0)
## What his touch costs, when he is not open (pass 714: reeling or fallen, nothing).
const CONTACT := 16
## How long he duels in phase 2 before he climbs back to the throne.
const DUEL_TIME := 7.0
## Seconds between waves of shards while he holds the throne.
const WAVE_GAP := 3.2
## Three, since pass 714: one turn of the glass (2.5 s) carries four footholds on the
## new jump and no more (pass 705), and his crown is the fourth.
const SHARDS := 3
## Across between shards, and between their launches: a stair 48 across and
## 35 up while they rise together.
const SHARD_STEP := 48.0
const SHARD_STAGGER := 0.25
## Where he stands on the dais, in from its front edge: one step of the stair past
## the nearest shard (SHARD_STEP), so the crown is the stair's last step (pass 714).
const THRONE_STAND := 24.0
## His household guard (bible 8.7, pass 268): Shade Knights called from the
## throne, at most this many in a fight, one standing at a time, the next no
## sooner than this many waves of shards after the last falls.
const GUARDS := 2
const GUARD_EVERY := 2
## A guard rises at whichever end of the hall floor is farther from you, this
## far in from the west wall or out from the shards' reach.
const GUARD_INSET := 40.0
## How far the axe's slam reaches each way as he lands, and so how wide the mark of
## where he will land is drawn (pass 732).
const SLAM_REACH := 36.0
## He leaps rather than walks when the hero stands on other ground than his own, this
## far off it or more (pass 732): the dais's top is 96 px over the hall floor.
const OTHER_GROUND := 8.0
## The mark of a landing is drawn over the hall's water and dust, under the hero.
const MARK_LAYER := 5
## Himself coming down, in outline, where the leap will land (12.290, `tools/art/leap_ghost.py`): the king's row
## and the cracked king's, one column a step of the tell, and his middle and foot in a cell (its own px).
const LANDING: Texture2D = preload("res://assets/vfx/thane_landing.png")
const LANDING_STEPS := 8
const LANDING_AT := Vector2(100, 212)
## Drawn with the room's decor, behind the hero and the king.
const LANDING_Z := -1
## The way he will fly: dashes along it at the height of his chest, from clear of him to clear of his outline.
const PATH_CHEST := 34.0
const PATH_DASH := 7.0
const PATH_GAP := 6.0
const PATH_CLEAR := Vector2(44.0, 40.0)
const PATH_AHEAD := Color(TellMark.GOLD_WAITING, 0.85)
const PATH_FLOWN := TellMark.GOLD_HOT
const PATH_SEAM := Color(0.44, 0.26, 0.1, 0.7)
const ARMOR := 0.5
## How strongly the stopped flood lights his edge (StillFlood, 12.252).
const RIM := 0.8
## The light on the axe as he gathers to leap: its reach at the start and at the end (px).
const KINDLE := Vector2(16.0, 52.0)
const INTRO_TIME := 1.4
const DYING_TIME := 1.6
## His two sheets (design bible 8.7, 2026-12-21): the king, and the king the Everbloom has taken (phase 3).
const SHEET := "thane_vorrund"
const CRACKED_SHEET := "thane_vorrund_cracked"
## The last seconds of the intro, of the opening after a blow, and of his time on the
## stones, in which he turns side on, hauls the axe up, and gets to his feet.
const TURN_TIME := 0.18
const RISE_TIME := 0.32
const GETUP_TIME := 0.5
## Where the axe lies once he is thrown, from his middle: past his crown, on the open
## side, since his boots are all but against the dais.
const AXE_LIES := Vector2(-108, 0)
const CRYSTAL := Color("e05ad0")
const CRYSTAL_LIGHT := Color("ffb8f0")

## The hall's interior in pixels (walls and ceiling outside it).
var arena := Rect2(16, 64, 928, 400)
## The throne dais, in pixels (its top edge is where he stands on it).
var dais := Rect2(736, 368, 192, 96)
var phase := 1
var _struck := false
## The state his present one followed: which blow he is recovering from.
var _after := ""
var _next := ""
var _wave := 0.0
var _duel := 0.0
## Seconds he has lain on the hall floor since he was thrown.
var _lain := 0.0
## Where the leap now in the air will land, and the ground it lands on (pass 732).
var _leap_end := Vector2.INF
var _leap_ground := 0.0
var _marks: Node2D
var _landing: Node2D
## The window he fights before, if his hall has one (12.252). It is hushed from when he gets up (12.297).
var _flood: StillFlood


## The Shade Knight of his guard now in the hall, if any, and how many he has called.
var guard: ShadeKnight
var guards_called := 0
var _since_guard := GUARD_EVERY

func _init() -> void:
	max_hp = MAX_HP
	contact_damage = CONTACT
	gold_min = 120
	gold_max = 160
	xp = 400
	body_size = STANDING
	knockback = 0.0
	launchable = false
	state = "dormant"


## Down off the dais he lies on his back; on his feet he stands. The box follows
## the pose, so a hero who swings where the king is drawn hits him (pass 749).
func set_state(s: String) -> void:
	var was := state
	super.set_state(s)
	if s != was:
		_after = was
	if _flood != null:
		_flood.fought = s != "dormant"
	if s == "fallen" and was != "fallen":
		set_body_size(LYING)
	elif was == "fallen" and s != "fallen":
		set_body_size(STANDING)


func _ready() -> void:
	super._ready()
	add_to_group("boss")
	# Read now, so the taking of him does not stop the fight to load a sheet.
	Sheet.get_sheet(CRACKED_SHEET)
	_stand_in_the_flood()
	_marks = Node2D.new()
	_marks.z_index = MARK_LAYER
	_marks.draw.connect(_draw_marks)
	add_child(_marks)
	_landing = Node2D.new()
	_landing.z_as_relative = false
	_landing.z_index = LANDING_Z
	_landing.draw.connect(_draw_landing)
	add_child(_landing)


## He fights before the stopped flood (12.252): its light lies on the edge of him that is
## toward the window, and along his crown and shoulders. His material is his own, so nothing
## else of the zone takes it.
func _stand_in_the_flood() -> void:
	for c in get_parent().get_children():
		if c is StillFlood:
			_flood = c
			if _rest_material == null:
				return
			_rest_material = _rest_material.duplicate()
			_rest_material.set_shader_parameter("rim", Color(StillFlood.GLOW.lightened(0.25), RIM))
			_rest_material.set_shader_parameter("rim_from", (c as StillFlood).global_position.x)
			material = _rest_material
			return


## Starts the fight (called by the arena once the player is inside).
func begin() -> void:
	face_player()
	set_state("intro")
	Sfx.play("roar", 0.0, -4.0)
	Feel.add_trauma(0.3)
	GameState.banner.emit(DISPLAY_NAME, EPITHET)


func health_fraction() -> float:
	return clampf(float(hp) / max_hp, 0.0, 1.0)


## Where he stands on the dais to ward himself: at its front, over the hall.
func seat() -> Vector2:
	return Vector2(dais.position.x + THRONE_STAND, dais.position.y)


func floor_y() -> float:
	return arena.end.y


func tell(base: float) -> float:
	var k := 1.0
	match phase:
		2:
			k = FAST
		3:
			k = FRANTIC
	return maxf(Enemy.MIN_TELEGRAPH, base * k)


## Cracked open by the Everbloom: phase 3.
func cracked() -> bool:
	return phase == 3


## Warded on his throne: only a blow to the crown gets through.
func warded() -> bool:
	return state in ["ward", "summon_tell"]


## Open to every blow: reeling from a parry, or thrown from the throne.
## Its opening (Enemy.punishable): reeling from a parry, or fallen.
func punishable() -> bool:
	return open()


func open() -> bool:
	return is_staggered() or state == "fallen"


## Reeling from a parry or thrown from the throne, he is the fight's opening, and a
## hero who stays in it to the end is not charged for standing there (pass 714).
func harmless_to_touch() -> bool:
	return open()


func _physics_process(delta: float) -> void:
	contact_damage = 0 if harmless_to_touch() else CONTACT
	super._physics_process(delta)
	if _marks != null:
		_marks.queue_redraw()
		_landing.queue_redraw()


func _modify_damage(damage: int, dir: Vector2) -> int:
	if state in ["dormant", "intro", "dying", "to_throne", "possessed"]:
		return 0
	if warded():
		if dir.y > 0.0:
			_thrown.call_deferred()
			return damage
		return 0
	if open() or cracked():
		return damage
	return maxi(1, roundi(damage * ARMOR))


func take_hit(damage: int, dir: Vector2) -> void:
	super.take_hit(damage, dir)
	# A boss shrugs off hitstun: blows never interrupt his attacks.
	_hitstun = 0.0
	if not dead and phase == 1 and health_fraction() <= PHASES[0]:
		phase = 2
		Sfx.play("roar", 0.0, -2.0)
		Feel.add_trauma(0.4)
		if not open():
			_to_throne()
	elif not dead and phase == 2 and health_fraction() <= PHASES[1]:
		_possess()


## A parried chop or sweep leaves him reeling, shield-arm wide.
func stagger() -> void:
	if dead or state in ["ward", "summon_tell", "to_throne", "fallen", "dormant", "intro", "possessed"]:
		return
	super.stagger()
	_stagger = STAGGER


func _think(delta: float) -> void:
	if state not in ["leap", "to_throne", "fallen", "possessed"]:
		velocity.x = 0.0
	if phase == 2 and state not in ["to_throne", "ward", "summon_tell"]:
		_duel += delta
	match state:
		"dormant":
			pass
		"intro":
			if state_time >= INTRO_TIME:
				set_state("walk")
		"idle", "walk":
			if state == "idle":
				set_state("walk")
			if phase == 2 and _duel >= DUEL_TIME:
				_to_throne()
				return
			face_player()
			var dx := _player_dx()
			# On other ground than his own (the dais's top) the axe cannot reach him,
			# however near he stands: the leap answers that at any range (pass 732).
			var other := player_ground_off() > OTHER_GROUND
			if absf(dx) <= COMBO_RANGE and not other:
				_open("chop_tell", "chop")
			elif (other or absf(dx) >= LEAP_RANGE) and state_time > 0.6:
				set_state("leap_tell")
				Sfx.play("swell", 0.1, -4.0)
			else:
				velocity.x = signf(dx) * WALK_SPEED * (FRANTIC_WALK if cracked() else 1.0)
		"chop_tell", "sweep_tell":
			var base := CHOP_TELL if state == "chop_tell" else SWEEP_TELL
			if state_time >= tell(base):
				_struck = false
				set_state(_next)
				Sfx.play("slash", 0.05, 2.0)
		"chop", "sweep":
			if not _struck:
				var res := hit_player_in_rect(axe_rect(), CHOP_DAMAGE if state == "chop" else SWEEP_DAMAGE)
				_struck = res != ""
			if state == "chop" and state_time >= STRIKE_TIME:
				Feel.add_trauma(0.2)
				_open("sweep_tell", "sweep")
			elif state == "sweep" and state_time >= STRIKE_TIME:
				if cracked():
					_open("burst_tell", "burst")
				else:
					set_state("recover")
		"burst_tell":
			if state_time >= tell(BURST_TELL):
				_burst()
				set_state("recover")
		"possessed":
			if collision_mask == 0 and state_time >= LEAP_AIR:
				# Down off the throne, onto the hall floor.
				global_position = Vector2(dais.position.x - 40.0, floor_y())
				velocity = Vector2.ZERO
				collision_mask = Player.LAYER_WORLD
			if state_time >= POSSESSED and collision_mask != 0:
				set_state("walk")
		"leap_tell":
			face_player()
			if state_time >= tell(LEAP_TELL):
				_leap_end = leap_end()
				# He sails over the dais's face, as he does to the throne, and comes
				# down on the ground he is aimed at.
				collision_mask = 0
				_leap_to(_leap_end)
				set_state("leap")
		"leap":
			if state_time >= LEAP_AIR:
				global_position = _leap_end
				velocity = Vector2.ZERO
				collision_mask = Player.LAYER_WORLD
				_slam()
		"recover":
			if state_time >= RECOVER:
				set_state("walk")
		"to_throne":
			# He sails over the dais's face and comes down on top of it.
			if state_time >= LEAP_AIR:
				global_position = seat()
				velocity = Vector2.ZERO
				collision_mask = Player.LAYER_WORLD
				_wave = WAVE_GAP - 0.8
				set_state("ward")
				Sfx.play("break", 0.0, -2.0)
		"ward":
			face_player()
			_thorns()
			_wave += delta
			if _wave >= WAVE_GAP:
				_wave = 0.0
				set_state("summon_tell")
				Sfx.play("swell", 0.1, -2.0)
		"summon_tell":
			_thorns()
			if state_time >= SUMMON_TELL:
				_summon()
				set_state("ward")
		"fallen":
			# He lies where he lands, and the opening is counted from there.
			if is_on_floor() and global_position.y > dais.position.y + 8.0:
				velocity.x = 0.0
				_lain += delta
			if _lain >= FALLEN:
				_duel = 0.0
				set_state("walk")
		_:
			set_state("walk")


func _open(tell_state: String, next: String) -> void:
	velocity.x = 0.0
	face_player()
	_next = next
	set_state(tell_state)
	# Heard as it starts (bible 13.3): the axe raised for the chop, drawn back for
	# the sweep, the cracked crown gathering its burst.
	Sfx.play({"chop_tell": "tell_heavy", "sweep_tell": "tell_blade"}.get(tell_state, "tell_charge"), 0.05, -2.0)


## Where the axe bites: the chop high and long, the sweep low and wide.
func axe_rect() -> Rect2:
	var x := global_position.x
	if state == "sweep":
		return Rect2(x if facing > 0 else x - 64.0, global_position.y - 22.0, 64.0, 22.0)
	return Rect2(x if facing > 0 else x - 54.0, global_position.y - 58.0, 54.0, 58.0)


## The thorns along the dais top while he wards: no standing beside him.
func thorn_rect() -> Rect2:
	return Rect2(dais.position.x, dais.position.y - 10.0, dais.size.x, 10.0)


func _thorns() -> void:
	hit_player_in_rect(thorn_rect(), THORN_DAMAGE, false)


## A ballistic leap that lands at `to` after LEAP_AIR seconds.
func _leap_to(to: Vector2) -> void:
	var t := LEAP_AIR
	var d := to - global_position
	velocity = Vector2(d.x / t, (d.y - 0.5 * GRAVITY * t * t) / t)
	Sfx.play("dash", 0.05, -2.0)


func _slam() -> void:
	set_state("recover")
	var at := global_position
	hit_player_in_rect(Rect2(at.x - 36.0, at.y - 30.0, 72.0, 30.0), SLAM_DAMAGE, false)
	Sfx.play("break", 0.05, 1.0)
	Feel.add_trauma(0.45)
	Feel.rumble(0.7, 0.7, 0.25)
	for dir in [-1, 1]:
		var w := Shockwave.new()
		w.room = get_parent() as Room
		w.direction = dir
		get_parent().add_child(w)
		w.global_position = at + Vector2(dir * 18.0, 0)


func _to_throne() -> void:
	set_state("to_throne")
	_stagger = 0.0
	collision_mask = 0
	_leap_to(seat())


## The stillglass takes him: wherever he is, he roars, cracks open and comes down
## to the hall floor, never to go back to the throne.
func _possess() -> void:
	phase = 3
	_dismiss_guard()
	_stagger = 0.0
	set_state("possessed")
	Sfx.play("roar", 0.0, 2.0)
	Feel.add_trauma(0.7)
	Feel.rumble(1.0, 1.0, 0.4)
	if global_position.y < floor_y() - 2.0:
		# Off the throne: a leap down in front of the dais.
		collision_mask = 0
		_leap_to(Vector2(dais.position.x - 40.0, floor_y()))
	else:
		velocity = Vector2.ZERO


## Where the spikes of a burst would come up, from where he stands and the way he
## faces: along the ground he stands on, so the line runs over the dais's top as it
## does over the hall floor, and stops where that ground does (pass 732). Asked
## both by the burst and by the mark it is told with, so the two cannot disagree.
func burst_spots() -> PackedVector2Array:
	var room := get_parent() as Room
	var spots := PackedVector2Array()
	for i in SPIKES:
		var at := Vector2(global_position.x + facing * (body_size.x * 0.5 + 12.0 + i * SPIKE_GAP), global_position.y)
		if not arena.has_point(at - Vector2(0, 4)):
			break
		if room != null and not (room.is_solid_at(at + Vector2(0, 4)) or room.is_one_way_at(at + Vector2(0, 4))):
			break
		spots.append(at)
	return spots


## The ground a burst takes, as wide as what comes up out of it: from the near edge
## of the first spike to the far edge of the last. Empty when nothing would come up.
func burst_line() -> Rect2:
	var spots := burst_spots()
	if spots.is_empty():
		return Rect2()
	var half := CrystalSpike.WIDTH * 0.5
	var lo := minf(spots[0].x, spots[spots.size() - 1].x) - half
	var hi := maxf(spots[0].x, spots[spots.size() - 1].x) + half
	return Rect2(lo, spots[0].y, hi - lo, 4.0)


## The axe driven into the floor: crystal spikes burst out in a line toward you.
## He is not turned here: the line is aimed as the axe goes up (pass 749), so
## crossing behind him during the tell takes the hero off it.
func _burst() -> void:
	Sfx.play("break", 0.05, 3.0)
	Feel.add_trauma(0.35)
	var room := get_parent() as Room
	var spots := burst_spots()
	for i in spots.size():
		var sp := CrystalSpike.new()
		sp.delay = i * SPIKE_STEP
		sp.marked = true
		sp.told = tell(BURST_TELL)
		room.add_child(sp)
		sp.global_position = spots[i]


## A blow to his crown throws him down off the dais, open to every blow.
func _thrown() -> void:
	if dead or not warded():
		return
	set_state("fallen")
	_lain = 0.0
	velocity = THROWN
	Sfx.play("break", 0.0, 2.0)
	Feel.hitstop(0.08)
	Feel.add_trauma(0.5)


## Calls a wave of shards up out of the floor, nearest the dais first.
func _summon() -> void:
	var room := get_parent()
	for k in SHARDS:
		var s := CrystalShard.new()
		s.delay = SHARD_STAGGER * k
		s.ceiling_y = arena.position.y
		room.add_child(s)
		s.global_position = Vector2(dais.position.x - 24.0 - SHARD_STEP * k, floor_y() - CrystalShard.SIZE.y * 0.5)
	if guard_stands():
		return
	_since_guard += 1
	if guards_called < GUARDS and _since_guard >= GUARD_EVERY:
		_call_guard()


## True while a knight of his guard is in the hall.
func guard_stands() -> bool:
	return guard != null and is_instance_valid(guard) and not guard.dead


## A Shade Knight of his household rises out of the flood at the end of the
## hall floor farther from you: the west wall, or past the shards' reach.
func _call_guard() -> void:
	var west := arena.position.x + GUARD_INSET
	var east := dais.position.x - 24.0 - SHARD_STEP * SHARDS - GUARD_INSET
	var x := west if absf(_player_x() - west) >= absf(_player_x() - east) else east
	guard = ShadeKnight.new()
	get_parent().add_child(guard)
	guard.global_position = Vector2(x, floor_y())
	guard.home = guard.global_position
	guards_called += 1
	_since_guard = 0
	var d := Dust.new()
	d.setup("splash")
	get_parent().add_child(d)
	d.global_position = Vector2(x, floor_y() - 8.0)
	Sfx.play("splash", 0.05, -2.0)


## His guard will not serve the Everbloom, nor outlive him: it goes down with
## him, paying nothing (pass 266).
func _dismiss_guard() -> void:
	if guard_stands():
		guard.perish()


## The ground under `at`: the top of the first solid or one-way tile at or below it,
## or the hall floor if there is none.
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


## How far the ground the hero stands on is from the ground under the king's own feet.
func player_ground_off() -> float:
	var p := player()
	if p == null:
		return 0.0
	return absf(ground_under(p.global_position) - ground_under(global_position))


## Where a leap would land: on the ground under the hero, under his feet, inside the
## hall. Until pass 732 it was the hall floor always, clamped short of the dais, so a
## hero on the dais's top was never landed beside.
func leap_end() -> Vector2:
	var p := player()
	var at := p.global_position if p != null else global_position
	var x := clampf(at.x, arena.position.x + 24.0, arena.end.x - 24.0)
	var ground := ground_under(Vector2(x, at.y))
	if ground > dais.position.y + 1.0:
		# Landing on the hall floor, he stands clear of the dais's face: the mark never
		# promises ground his shoulders cannot take.
		x = minf(x, dais.position.x - body_size.x * 0.5)
	return Vector2(x, ground)


## Where the leap will land (pass 732), a strip on that ground as wide as the slam and
## centred on it. From the tell's first frame: it moves with the hero while the king
## gathers, and holds still once he is in the air. Empty at any other time.
func leap_mark() -> Rect2:
	var end := Vector2.INF
	if state == "leap_tell":
		end = leap_end()
	elif state == "leap":
		end = _leap_end
	if end.x == INF:
		return Rect2()
	return Rect2(end.x - SLAM_REACH, end.y, SLAM_REACH * 2.0, 4.0)


## The ground the burst will take, drawn from the first frame of its tell: a line of
## crystal light, shards breaking the floor at each end, and one where each spike will
## stand, so the one blow of his that is not answered at arm's
## length says how far it reaches before it is thrown (pass 749).
func _draw_burst_mark() -> void:
	var m := burst_line()
	if m.size.x <= 0.0:
		return
	var cv := _marks
	var k := clampf(state_time / tell(BURST_TELL), 0.0, 1.0)
	var o := m.position - global_position
	TellMark.paint(cv, TellMark.split_parts(o.x, o.y, m.size.x, k))


## Every spike stands in outline where it will come, behind the hero, and the nearest lights first (12.291, 12.292).
func _draw_burst_spikes() -> void:
	if burst_line().size.x <= 0.0:
		return
	var cv := _landing
	var floor_at := burst_line().position.y - global_position.y
	var spots := burst_spots()
	var light: Array = []
	var lines: Array = []
	for i in spots.size():
		var k := CrystalSpike.burnt(state_time, 0.0, tell(BURST_TELL) + i * SPIKE_STEP)
		var x := roundf(spots[i].x - global_position.x)
		light.append_array(CrystalSpike.halo(spots[i].x, x, k))
		lines.append_array(CrystalSpike.outline(spots[i].x, x, k))
		lines.append_array(CrystalSpike.heave(spots[i].x, x, k, CrystalSpike.zone_of(self)))
	for part: Array in light + lines:
		cv.draw_rect(Rect2((part[0] as Rect2).position + Vector2(0.0, floor_at), (part[0] as Rect2).size), part[1])


## The mark of the slam to come: a gold line on the ground with shards at each end (`TellStuff`), exactly as wide as the slam. His outline over it says what comes down (`_draw_landing`).
func _draw_marks() -> void:
	if state == "burst_tell":
		_draw_burst_mark()
		return
	var m := leap_mark()
	if m.size.x <= 0.0:
		return
	var cv := _marks
	var k := clampf(state_time / tell(LEAP_TELL), 0.0, 1.0) if state == "leap_tell" else 1.0
	var c := TellMark.gold(k)
	var o := m.position - global_position
	TellMark.ground(cv, o.x, o.y, m.size.x, c, k)
	TellStuff.dress(cv, TellStuff.CRYSTAL, o.x, o.y, m.size.x, c, k, state_time)

## The way he will fly, as his feet go: the leap's own curve (`_leap_to`), sampled from `from` to `to`.
func leap_path(from: Vector2, to: Vector2, steps := 48) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in steps + 1:
		out.append(TellMark.along(from, to, float(i) / steps, GRAVITY * LEAP_AIR * LEAP_AIR / 8.0))
	return out


## Where his outline stands: on the mark, for as long as the mark is there (12.288).
func landing_at() -> Vector2:
	if state == "leap_tell":
		return leap_end()
	return _leap_end if state == "leap" else Vector2.INF


## Which step of the tell his outline is drawn at: all of it is there from the first, and the light climbs it.
func landing_step() -> int:
	return mini(int(kindled() * LANDING_STEPS), LANDING_STEPS - 1) if state == "leap_tell" else LANDING_STEPS - 1


## The king in outline where he will come down, and the curve that takes him there, which lights from him
## to it as the time runs out (12.290).
func _draw_landing() -> void:
	if state == "burst_tell":
		_draw_burst_spikes()
		return
	var at := landing_at()
	if at.x == INF:
		return
	if state == "leap_tell":
		_draw_path(at)
	var cell := Vector2(LANDING.get_width() / float(LANDING_STEPS), LANDING.get_height() * 0.5)
	var size := cell * TellStuff.ART
	var foot := TellStuff.on_grid(_landing, at - global_position)
	var middle := LANDING_AT.x * TellStuff.ART
	# Mirrored by its width, as he is.
	_landing.draw_texture_rect_region(LANDING, Rect2(foot.x - (middle if facing > 0 else size.x - middle), foot.y - LANDING_AT.y * TellStuff.ART, size.x * facing, size.y),
		Rect2(Vector2(landing_step() * cell.x, cell.y if cracked() else 0.0), cell))


func _draw_path(to: Vector2) -> void:
	var chest := Vector2(0.0, -PATH_CHEST)
	var path := leap_path(chest, to - global_position + chest)
	var whole := 0.0
	for i in path.size() - 1:
		whole += path[i].distance_to(path[i + 1])
	var until := whole - PATH_CLEAR.y
	var flown := lerpf(PATH_CLEAR.x, until, kindled())
	# A dot each pixel of the way, in the art's own grid, so the curve is drawn as he is.
	var from := _landing.get_global_transform().origin
	var grid := Vector2(TellStuff.ART, TellStuff.ART)
	var gone := 0.0
	var dots: Array = []
	for i in path.size() - 1:
		var long := path[i].distance_to(path[i + 1])
		var s := 0.0
		while s < long:
			var d := gone + s
			if d > PATH_CLEAR.x and d < until and fposmod(d - PATH_CLEAR.x, PATH_DASH + PATH_GAP) < PATH_DASH:
				dots.append([(path[i].lerp(path[i + 1], s / long) + from).snapped(grid) - from, d <= flown])
			s += 1.0
		gone += long
	for dot: Array in dots:
		_landing.draw_rect(Rect2((dot[0] as Vector2) - Vector2(1.0, 1.0), Vector2(2.5, 2.5)), PATH_SEAM)
	for dot: Array in dots:
		_landing.draw_rect(Rect2((dot[0] as Vector2) - Vector2(0.5, 0.5), Vector2(1.5, 1.5)), PATH_FLOWN if dot[1] else PATH_AHEAD)


func _player_x() -> float:
	var p := player()
	return p.global_position.x if p != null else global_position.x


func _player_dx() -> float:
	return _player_x() - global_position.x


func _on_blocked(_dir: Vector2) -> void:
	var d := Dust.new()
	d.setup("guard")
	get_parent().add_child(d)
	d.global_position = center()
	Sfx.play("guard")
	turn_blade()


func die() -> void:
	if state == "dying":
		return
	set_state("dying")
	dead = true
	collision_layer = 0
	velocity = Vector2.ZERO
	_dismiss_guard()
	Feel.boss_kill(1.0)
	Feel.add_trauma(0.8)
	Sfx.play("roar", 0.0, 0.0)


func _process(delta: float) -> void:
	if state != "dying":
		return
	state_time += delta
	if int(state_time * 10.0) % 3 == 0:
		var d := Dust.new()
		d.setup("debris")
		get_parent().add_child(d)
		d.global_position = global_position + Vector2(randf_range(-14, 14), randf_range(-48, -6))
	if state_time >= DYING_TIME:
		state = "dead"
		defeated.emit()
		super.die()


## What he is drawn from this frame: [sheet, animation, seconds into it].
func pose() -> Array:
	var sheet := CRACKED_SHEET if cracked() and state != "possessed" else SHEET
	var t := state_time
	match state:
		"dormant":
			return [SHEET, "front", t]
		"intro":
			# He roars toward us, then turns side on, as everything that moves is.
			if t < INTRO_TIME - TURN_TIME:
				return [SHEET, "intro", t]
			return [SHEET, "turn", t - (INTRO_TIME - TURN_TIME)]
		"walk", "idle":
			return [sheet, "walk", t]
		"ward":
			return [SHEET, "idle", t]
		"to_throne":
			return [sheet, "leap", t]
		"recover":
			return _recovering(sheet, t)
		"fallen":
			if _lain > FALLEN - GETUP_TIME:
				return [SHEET, "getup", _lain - (FALLEN - GETUP_TIME)]
			return [SHEET, "fall", t]
		"possessed":
			if collision_mask == 0:
				return [SHEET, "leap", t]
			# Come down off the throne he has less time for it: he starts at the roar.
			return [SHEET, "possess", t - (POSSESSED - Sheet.length(SHEET, "possess"))]
		"dying", "dead":
			return [CRACKED_SHEET, "death", t]
	return [sheet, state if Sheet.has_anim(sheet, state) else "walk", t]


## After a blow the axe stays where it struck, which is his opening; then he hauls
## it up again, in time to stand as he walks on.
func _recovering(sheet: String, t: float) -> Array:
	var held := "sweep"
	var up := "rise"
	if _after == "burst_tell":
		held = "burst"
		up = "wrench"
	elif _after == "leap":
		held = "slam"
	if t >= RECOVER - RISE_TIME:
		return [sheet, up, t - (RECOVER - RISE_TIME)]
	# The sweep's own frames have played: its last is held.
	return [sheet, held, t + (STRIKE_TIME if held == "sweep" else 0.0)]


## Side on, as everything that moves is (the enemy style guide), from the sheets made
## from the base Sean approved (`tools/art/thane_clips.py`): the king, and the king the
## stillglass has taken. Only his light is code: the ward about him on the throne, and
## the glass blazing as it takes him.
func _draw() -> void:
	var now := pose()
	var sheet: String = now[0]
	var anim: String = now[1]
	var t: float = maxf(0.0, now[2])
	var way := facing
	if state == "fallen":
		# Thrown off the dais's front he goes over backward, crown toward the hall and
		# boots toward the throne he was knocked from, whichever way he faced.
		facing = 1
	var f := Sheet.frame_at(sheet, anim, t)
	if warded():
		_aura(sheet, anim, f, 0.45 + 0.25 * sin(state_time * 4.0))
	elif state == "possessed" and collision_mask != 0:
		_aura(sheet, anim, f, 0.35 + 0.35 * absf(sin(state_time * 14.0)))
	if state == "fallen" and anim == "fall" and _lain > 0.0:
		# Knocked out of his hands: the axe lies on the stones past his crown.
		draw_set_transform(AXE_LIES)
		Sheet.draw(self, SHEET, "axe", 0)
		draw_set_transform(Vector2.ZERO)
	if state == "leap_tell":
		_kindle()
	var white := flashing()
	draw_sheet(sheet, anim, t, white or (state.ends_with("_tell") and telegraph_pulse()))
	facing = way


## He sinks to leap, and the rear of a wind-up (12.109) would draw him taller.
func rears() -> bool:
	return state != "leap_tell"


## How far the axe has kindled for the leap: 0 as he sinks, 1 as he goes.
func kindled() -> float:
	return clampf(state_time / tell(LEAP_TELL), 0.0, 1.0) if state == "leap_tell" else 0.0


## Crystal light gathers on the blade while he crouches (12.252), wider and brighter to the
## moment he goes: of all his wind-ups only the leap can't be parried, and only it burns.
func _kindle() -> void:
	if glint_drawn() <= 0.0:
		return
	var k := kindled()
	var at := _glint_at
	draw_set_transform_matrix(_sheet_transform(Vector2.ZERO))  # leaning as the blade does
	var reach := Vector2.ONE * lerpf(KINDLE.x, KINDLE.y, k)
	draw_texture_rect(GreatBud.air(), Rect2(at - reach, reach * 2.0), false, Color(CRYSTAL, 0.35 + 0.65 * k))
	reach *= 0.45
	draw_texture_rect(GreatBud.air(), Rect2(at - reach, reach * 2.0), false, Color(CRYSTAL_LIGHT, k))
	draw_set_transform(Vector2.ZERO)


## Crystal light standing round him: his own silhouette, stepped out and faint, behind him.
func _aura(sheet: String, anim: String, f: int, k: float) -> void:
	for reach: float in [6.0, 4.0, 2.0]:
		for step: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, -1), Vector2(0.7, -0.7), Vector2(-0.7, -0.7)]:
			draw_set_transform((step * reach).round(), 0.0, Vector2(facing, 1))
			Sheet.draw(self, sheet, anim, f, Color(CRYSTAL_LIGHT if reach == 2.0 else CRYSTAL, k * 0.35), true)
	draw_set_transform(Vector2.ZERO)
