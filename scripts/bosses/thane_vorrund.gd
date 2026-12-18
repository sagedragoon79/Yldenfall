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
## The lying figure, in pixels: half its length east, so the body he is drawn as
## sits over the box he is struck in, and his back down on the stones.
const LIE_ALONG := 45.0
const LIE_BACK := 22.0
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
const ARMOR := 0.5
const INTRO_TIME := 1.4
const DYING_TIME := 1.6
## The drawing is laid out in half-pixels at this scale.
const SCALE := 2.5

const OUTLINE := Color("120c16")
const ROBE := Color("2e4f5a")
const ROBE_LIGHT := Color("4f7f88")
const ROBE_DARK := Color("1c3038")
const MANTLE := Color("6a2a3a")
const SKIN := Color("b88a6a")
const BEARD := Color("b8b8c0")
const BEARD_DARK := Color("7a7a88")
const GOLD := Color("e0b050")
const GOLD_DARK := Color("8a6a2a")
const CRYSTAL := Color("e05ad0")
const CRYSTAL_LIGHT := Color("ffb8f0")
const CRYSTAL_DARK := Color("7a2a78")
const STEEL := Color("a8b4bc")
const STEEL_LIGHT := Color("e8f0f4")
const HAFT := Color("5a3a22")
const EYE := Color("ffe0f8")

## The hall's interior in pixels (walls and ceiling outside it).
var arena := Rect2(16, 64, 928, 256)
## The throne dais, in pixels (its top edge is where he stands on it).
var dais := Rect2(736, 224, 192, 96)
var phase := 1
var _struck := false
var _next := ""
var _wave := 0.0
var _duel := 0.0
## Seconds he has lain on the hall floor since he was thrown.
var _lain := 0.0
## Where the leap now in the air will land, and the ground it lands on (pass 732).
var _leap_end := Vector2.INF
var _leap_ground := 0.0
var _marks: Node2D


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
	if s == "fallen" and was != "fallen":
		set_body_size(LYING)
	elif was == "fallen" and s != "fallen":
		set_body_size(STANDING)


func _ready() -> void:
	super._ready()
	add_to_group("boss")
	_marks = Node2D.new()
	_marks.z_index = MARK_LAYER
	_marks.draw.connect(_draw_marks)
	add_child(_marks)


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


## The ground the burst will take, drawn from the first frame of its tell: a bar of
## crystal light the length of the line, a post at each end, and the beads of each
## spike to come along it, so the one blow of his that is not answered at arm's
## length says how far it reaches before it is thrown (pass 749).
func _draw_burst_mark() -> void:
	var m := burst_line()
	if m.size.x <= 0.0:
		return
	var cv := _marks
	var k := clampf(state_time / tell(BURST_TELL), 0.0, 1.0)
	var c := Color(CRYSTAL_LIGHT if telegraph_pulse() else CRYSTAL, 0.7 + 0.3 * k)
	var o := m.position - global_position
	cv.draw_rect(Rect2(o.x - 1.0, o.y - 4.0, m.size.x + 2.0, 4.0), Color(0, 0, 0, 0.5 + 0.3 * k))
	cv.draw_rect(Rect2(o.x, o.y - 3.0, m.size.x, 3.0), c)
	for ex: float in [o.x, o.x + m.size.x - 2.0]:
		cv.draw_rect(Rect2(ex - 1.0, o.y - 9.0, 4.0, 9.0), Color(0, 0, 0, 0.5 + 0.3 * k))
		cv.draw_rect(Rect2(ex, o.y - 8.0, 2.0, 8.0), Color(c, 1.0))
	for at: Vector2 in burst_spots():
		var bx := at.x - global_position.x
		cv.draw_rect(Rect2(bx - 2.0, o.y - 7.0, 4.0, 4.0), Color(0, 0, 0, 0.5))
		cv.draw_rect(Rect2(bx - 1.0, o.y - 6.0, 2.0, 2.0), Color(c, 1.0))


## The mark of the slam to come: a bar of crystal light on the ground with a post at
## each end, and two lines of beads down from the axe to the posts while he gathers,
## so the mark says what comes down on it (Gloamweaver's landing, pass 729).
func _draw_marks() -> void:
	if state == "burst_tell":
		_draw_burst_mark()
		return
	var m := leap_mark()
	if m.size.x <= 0.0:
		return
	var cv := _marks
	var k := clampf(state_time / tell(LEAP_TELL), 0.0, 1.0) if state == "leap_tell" else 1.0
	var hot := CRYSTAL_LIGHT if state == "leap" or telegraph_pulse() else CRYSTAL
	var c := Color(hot, 0.7 + 0.3 * k)
	var o := m.position - global_position
	cv.draw_rect(Rect2(o.x - 1.0, o.y - 4.0, m.size.x + 2.0, 4.0), Color(0, 0, 0, 0.5 + 0.3 * k))
	cv.draw_rect(Rect2(o.x, o.y - 3.0, m.size.x, 3.0), c)
	for ex: float in [o.x, o.x + m.size.x - 2.0]:
		cv.draw_rect(Rect2(ex - 1.0, o.y - 9.0, 4.0, 9.0), Color(0, 0, 0, 0.5 + 0.3 * k))
		cv.draw_rect(Rect2(ex, o.y - 8.0, 2.0, 8.0), Color(c, 1.0))
	if state != "leap_tell":
		return
	for side: float in [-1.0, 1.0]:
		var top := Vector2(side * body_size.x * 0.5, -body_size.y)
		var bottom := Vector2(o.x + m.size.x * 0.5 + side * (m.size.x * 0.5 - 1.0), o.y - 10.0)
		var n := maxi(1, int(top.distance_to(bottom) / 10.0))
		var run := fposmod(state_time * 5.0, 1.0)
		for i in n:
			# Each bead on a dark bed, so the hall's water and dust don't swallow it.
			var at := top.lerp(bottom, (i + run) / n).round()
			cv.draw_rect(Rect2(at.x - 2.0, at.y - 2.0, 5.0, 5.0), Color(0, 0, 0, 0.45 + 0.25 * k))
			cv.draw_rect(Rect2(at.x - 1.0, at.y - 1.0, 3.0, 3.0), Color(c, 0.85))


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


func _draw() -> void:
	var t := Time.get_ticks_msec() * 0.001
	var telling := state.ends_with("_tell")
	var white := flashing() or (state == "dying" and int(state_time * 12.0) % 2 == 0)
	if state == "fallen":
		# Thrown off his own dais, the king lies on his back on the flooded stones:
		# the whole figure turned a quarter turn, crown toward the hall, boots toward
		# the throne he was knocked from, his front to the vault (pass 749). A quarter
		# turn keeps every rect square to the pixel grid.
		draw_set_transform(Vector2(LIE_ALONG, -LIE_BACK), -PI * 0.5, Vector2.ONE)
	else:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1))
	var crouch := 0
	var lean := 0
	match state:
		"leap_tell":
			crouch = 4
		"chop":
			lean = 3
		"sweep":
			crouch = 3
			lean = 4
		"stagger":
			lean = -4
			crouch = 2
		"dying":
			crouch = mini(int(state_time * 8.0), 10)
		"possessed":
			crouch = 2 + (int(state_time * 20.0) % 2)
	var bob := roundi(sin(t * 2.0)) if state in ["walk", "ward", "idle"] else 0
	# The ward: a shell of crystal light around him on the throne.
	if warded():
		var k := 0.5 + 0.5 * sin(t * 4.0)
		_px(-20, -60, 40, 60, Color(CRYSTAL, 0.12 + 0.08 * k), 1.0)
		_px(-20, -60, 40, 2, Color(CRYSTAL_LIGHT, 0.4 + 0.3 * k), 1.0)
		_px(-20, -60, 2, 60, Color(CRYSTAL_LIGHT, 0.3 + 0.3 * k), 1.0)
		_px(18, -60, 2, 60, Color(CRYSTAL_LIGHT, 0.3 + 0.3 * k), 1.0)
	# Boots and a robe to the ankles, its hem rotted by the flood.
	_px(-10, -6, 8, 6, OUTLINE, 1.0)
	_px(2, -6, 8, 6, OUTLINE, 1.0)
	var by := -44 + crouch + bob
	var bx := -13 + lean
	_px(bx - 1, by - 1, 28, 40 - crouch - bob + 1, OUTLINE, 1.0)
	_px(bx, by, 26, 38 - crouch - bob, ROBE, 1.0)
	_px(bx, by, 26, 3, ROBE_LIGHT, 1.0)
	for i in 5:
		_px(bx + 2 + i * 5, by + 34 - crouch - bob, 3, 2, ROBE_DARK, 1.0)
	# The royal mantle across his shoulders, gold-edged.
	_px(bx - 2, by - 2, 30, 7, OUTLINE, 1.0)
	_px(bx - 1, by - 1, 28, 5, MANTLE, 1.0)
	_px(bx - 1, by + 3, 28, 1, GOLD, 1.0)
	# His crystal half: the back of him grown over with stillglass.
	for c: Array in [[-14, -6, 6, 12], [-16, 2, 5, 10], [-12, 10, 5, 8], [-17, -12, 4, 7]]:
		_px(bx + 13 + c[0] - 1, by + 8 + c[1] - 1, c[2] + 2, c[3] + 2, OUTLINE, 1.0)
		_px(bx + 13 + c[0], by + 8 + c[1], c[2], c[3], CRYSTAL, 1.0)
		_px(bx + 13 + c[0], by + 8 + c[1], 1, c[3], CRYSTAL_LIGHT, 1.0)
	# Head: a broad face, a beard to his belt, the crown with crystal grown up it.
	var hx := -7 + lean
	var hy := by - 13
	_px(hx - 1, hy - 1, 16, 15, OUTLINE, 1.0)
	_px(hx, hy, 14, 13, SKIN, 1.0)
	_px(hx + 8, hy + 4, 2, 2, EYE, 1.0)
	_px(hx + 3, hy + 4, 2, 2, CRYSTAL_LIGHT, 1.0)
	_px(hx - 1, hy + 7, 16, 20, OUTLINE, 1.0)
	_px(hx, hy + 7, 14, 19, BEARD, 1.0)
	for i in 3:
		_px(hx + 2 + i * 4, hy + 10, 1, 15, BEARD_DARK, 1.0)
	var glow := state == "summon_tell" or (warded() and telegraph_pulse())
	_px(hx - 2, hy - 6, 18, 7, OUTLINE, 1.0)
	_px(hx - 1, hy - 5, 16, 5, GOLD, 1.0)
	_px(hx - 1, hy - 1, 16, 1, GOLD_DARK, 1.0)
	for sx in [0, 5, 10]:
		_px(hx + sx - 1, hy - 10, 4, 5, OUTLINE, 1.0)
		_px(hx + sx, hy - 9, 2, 4, CRYSTAL_LIGHT if glow else CRYSTAL, 1.0)
	if state == "summon_tell":
		var k := 0.5 + 0.5 * absf(sin(state_time * 18.0))
		_px(hx - 6, hy - 16, 26, 12, Color(CRYSTAL, 0.3 * k), 1.0)
	if cracked():
		# The stillglass through him: cracks of crystal light across robe and face.
		var k := 0.6 + 0.4 * absf(sin(t * (14.0 if state == "possessed" else 6.0)))
		for c: Array in [[2, 6, 1, 6], [3, 11, 4, 1], [6, 12, 1, 7], [-4, 16, 6, 1], [-4, 17, 1, 9], [10, 20, 1, 6], [8, 25, 4, 1]]:
			_px(bx + 8 + c[0], by + c[1], c[2], c[3], Color(CRYSTAL_LIGHT, k), 1.0)
		_px(hx + 2, hy + 2, 1, 4, Color(CRYSTAL_LIGHT, k), 1.0)
		_px(hx + 2, hy + 6, 4, 1, Color(CRYSTAL_LIGHT, k), 1.0)
		_px(hx + 8, hy + 4, 2, 2, CRYSTAL_LIGHT, 1.0)
		if state == "possessed":
			_px(-22, -70, 44, 70, Color(CRYSTAL, 0.18 * k), 1.0)
	# The great-axe, by state.
	var tip := Vector2i.ZERO
	match state:
		"chop_tell":
			tip = _axe(4 + lean, by + 10, -6, -34, telling)
		"burst_tell":
			# Not the chop's raised edge: the axe reversed, head down at his feet,
			# so the blow that runs along the floor is not told as the one that
			# comes down at arm's length (pass 749).
			tip = _axe(2 + lean, by + 12, 10, 28, telling)
		"possessed":
			tip = _axe(10, by + 30, 22, 8, false)
		"chop":
			tip = _axe(8 + lean, by + 6, 30, 30, false)
		"sweep_tell":
			tip = _axe(-6 + lean, by + 24, -24, 6, telling)
		"sweep":
			tip = _axe(10 + lean, by + 30, 34, 0, false)
		"leap_tell", "leap":
			tip = _axe(6, by + 8, 4, -30, telling)
		"ward", "summon_tell":
			tip = _axe(12, by + 4, 2, 40 - crouch, false)
		"fallen":
			# Knocked out of his hands: it lies on the stones past his boots.
			tip = _axe(-15, by + 46, 0, 26, false)
		"stagger", "dying":
			tip = _axe(10, by + 30, 22, 8, false)
		_:
			tip = _axe(12, by + 12, 6, 30, false)
	if telling and state != "summon_tell":
		# The axe's edge catches the light: the tell.
		var k := 0.5 + 0.5 * absf(sin(state_time * 14.0))
		_px(tip.x - 1, tip.y - 6, 3, 13, Color(STEEL_LIGHT, 0.9 * k), 1.0)
		_px(tip.x - 6, tip.y - 1, 13, 3, Color(STEEL_LIGHT, 0.9 * k), 1.0)
	wash(white)
	draw_set_transform(Vector2.ZERO)


## The axe from his hands at (x, y) along (dx, dy); returns the head's position.
func _axe(x: int, y: int, dx: int, dy: int, bright: bool) -> Vector2i:
	var steps := maxi(absi(dx), absi(dy))
	for i in steps + 1:
		_px(x + roundi(dx * float(i) / steps) - 1, y + roundi(dy * float(i) / steps) - 1, 4, 4, OUTLINE, 1.0)
	for i in steps + 1:
		_px(x + roundi(dx * float(i) / steps), y + roundi(dy * float(i) / steps), 2, 2, HAFT, 1.0)
	var hx := x + dx
	var hy := y + dy
	# A broad bearded blade, half of it crystal like its master.
	_px(hx - 7, hy - 7, 14, 14, OUTLINE, 1.0)
	_px(hx - 6, hy - 6, 12, 12, STEEL_LIGHT if bright else STEEL, 1.0)
	_px(hx - 6, hy - 6, 5, 12, CRYSTAL, 1.0)
	_px(hx - 1, hy - 6, 2, 12, OUTLINE, 1.0)
	return Vector2i(hx, hy)


## Draws a rect of the design (laid out in units of 1/SCALE half-pixels),
## snapped to the half-pixel grid so neighbouring rects still tile.
func _px(x: int, y: int, w: int, h: int, color: Color, alpha: float) -> void:
	var x0 := floorf(x * SCALE)
	var y0 := floorf(y * SCALE)
	var x1 := maxf(floorf((x + w) * SCALE), x0 + 1.0)
	var y1 := maxf(floorf((y + h) * SCALE), y0 + 1.0)
	draw_rect(Rect2(x0 * 0.5, y0 * 0.5, (x1 - x0) * 0.5, (y1 - y0) * 0.5), Color(color, color.a * alpha))
