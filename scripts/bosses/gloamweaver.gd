class_name Gloamweaver
extends Enemy
## Gloamweaver, the Lantern Widow (design bible 8.3): a spider-wraith that
## carries the souls of the drowned as lanterns on her legs. In the Haar's fog
## she is all but invisible; she shows only where light reaches her, and her
## own lanterns are the light. Each lantern you break frees a soul that clings
## to her as pale fire, so she shows a little more.
##
## Phase 1 (floor): she stalks you in the dark and either sweeps her front legs
## (close) or rears and pounces at where you stand.
## Phase 2 (below 66%): she climbs to the vault and hangs there. She drops web
## lines: a thread flickers toward you (the tell), then a strand shoots along
## it; if it catches you it holds you and reels you in under her. A slash
## cuts the strand and she falls with it, limp, and lies open where she lands
## (pass 711); uncut, she rides it down onto you. The Elven Stride's dash
## breaks free once you have it (pass 236). Or she shivers and drops on you,
## and lies stunned where she lands, open to blows. Fallen, she does not hurt
## to touch until she is on her legs again (pass 711).
## Phase 3 (below 30%, or every lantern broken): she comes down for good, fully
## visible, fast and desperate: tells are a quarter shorter, never under
## Enemy.MIN_TELEGRAPH.
## In any phase, a hero who stands higher than her leap carries her (the high
## ledge, with the Featherstep Boots) sends her up her thread to the vault, and
## she hunts him from there with the web and the drop until he is down again
## (pass 729). What comes down from the vault - the drop and the ride - ends on
## the ground he is standing on, the plank under his feet or the chapel floor
## (pass 745), so the opening it leaves is within his reach. Where she will land
## is marked from the tell's first frame, as wide as what lands, on that ground
## and on any plank she falls through to reach it.
## Drawn from her Autosprite sheet at 2x (`gloamweaver`, design bible 13.2), parted by
## value in `tools/art/gloamweaver_polish.py` (12.220); the
## lanterns, souls and web stay code-drawn (`_px` and `_seg` take half-pixels).
## Without the sheet she falls back to a code-drawn body.

signal defeated

const DISPLAY_NAME := "Gloamweaver"
const SHEET := "gloamweaver"
const EPITHET := "The Lantern Widow"
const MAX_HP := 260
const PHASES := [0.66, 0.3]
const LANTERNS := 4
## Lantern spots on her legs, from her body's centre (world pixels, facing right,
## standing on the floor; mirrored on the ceiling). The third hangs from her front leg,
## clear of her face: at (15, -14) it covered her eyes (pass 798).
const LANTERN_SPOTS := [Vector2(-30, 2), Vector2(-15, -14), Vector2(5, -16), Vector2(30, 2)]
## Hanging, the third lets out its cord by this much, into the gap under her neck: level
## with her head, it was one more light beside her eyes (pass 799).
const HANG_CORD := 14.0
## Where a lantern goes when her pose leaves nothing at its spot to hang from (standing;
## pass 800): out on the raised legs in a sweep's tell, under her neck when she is low.
const POSE_SPOTS := {
	"sweep_tell": {3: Vector2(28, -24)},
	"sweep": {2: Vector2(-2, -3)},
	"pounce_tell": {2: Vector2(3, 3)},
}
## How fast a lantern swings over to where her pose holds it.
const SWING_SPEED := 600.0
const LANTERN_DAMAGE := 18
const FLINCH := 0.6
const STALK_SPEED := 62.0
const STALK_TIME := 0.9
## She keeps this far off him on the floor, and draws back to it at BACK_SPEED as she rears for
## a sweep: her head is 22 px before her middle, and nearer than this he stands over her face
## (pass 800). He is well inside the sweep still.
const STAND_OFF := 44.0
const BACK_SPEED := 90.0
const SWEEP_RANGE := 70.0
const SWEEP_TELL := 0.55
const SWEEP_TIME := 0.3
const SWEEP_DAMAGE := 20
const SWEEP_REACH := Vector2(62, 28)
const POUNCE_TELL := 0.65
const POUNCE_TIME := 0.6
const POUNCE_HEIGHT := 70.0
const RECOVER := 0.65
const CLIMB_TIME := 1.0
const HANG_SPEED := 70.0
const HANG_TIME := 1.1
const HANG_STRIKE_DX := 170.0
## She shivers for a drop only once she is this near over him, so what lands (LAND_HALF)
## lands on a hero who stands still (pass 729); the web is thrown from HANG_STRIKE_DX.
const DROP_OVER := 16.0
const WEB_TELL := 0.6
const WEB_SPEED := 420.0
const WEB_RANGE := 360.0
const REEL_TIME := 0.9
## The strand drags the hero along the floor to the spot under her: nine tenths
## of his run, so walking against it he all but stands still (pass 711).
const REEL_PULL := 150.0
## Nearer under her than this, the strand only holds.
const REEL_SLACK := 6.0
## Her body's touch, on her legs. Fallen (`limp`), it is 0.
const CONTACT := 18
const DROP_TELL := 0.6
const DROP_SPEED := 560.0
const DROPPED_TIME := 1.3
## Blows while she lies stunned after a drop.
const DROPPED_BONUS := 1.5
const FAST := 0.75
const INTRO_TIME := 1.4
const DYING_TIME := 1.4
const BODY_H := 18.0
## Standing higher over the floor than this, the hero is past her leap (70 px,
## which carries her to a side ledge 80 px up): she goes to the vault after him.
const PERCH := 100.0
## Half the width of what lands in a drop or a ride, and of its mark.
const LAND_HALF := 30.0
## A plank counts as the hero's ground while his feet are inside this of its top.
const STANDS_ON := 3.0
## The landing marks are drawn over the room's fog (z 4).
const MARK_LAYER := 5
const MIN_SEEN := 0.08
## How much each broken lantern adds to how much of her always shows.
const SEEN_PER_LANTERN := 0.16
## A light needs to clear only this much of the fog about her to show her solid: she is
## there or she is not, never a grey shape seen through (pass 798).
const SOLID_AT := 0.5
## The wind-ups that gather on a point of hers, and that point in the sheet's own pixels:
## the top of the raised legs for a sweep, over his head, where he can't stand in front of it
## (pass 800); their claws for a web; her eyes for what brings the whole of her down.
const GATHERS := {
	"sweep_tell": Vector2(121, 24),
	"web_tell": Vector2(187, 92),
	"pounce_tell": Vector2(141, 127),
	"drop_tell": Vector2(141, 127),
}

const OUTLINE := Color("120f19")
const BODY := Color("39324a")
const BODY_LIGHT := Color("5d5472")
const BODY_DARK := Color("241f30")
const BONE := Color("ddd5c0")
const VEIL := Color("9a93b4")
const EYE := Color("f4e48c")
## The drowned burn cold. In the room's lamp yellow, hers read as four more of the room's
## lamps (pass 799); her eyes are the one warm thing on her.
const LAMP := Color("3fc4a4")
const LAMP_CORE := Color("d8fff0")
## Where she will land.
const MARK := Color("fff2b0")
const SOUL := Color("bfe8e0")
const IRON := Color("4a4356")
const IRON_LIT := Color("8d86a0")
## A lantern in half-pixels: # its line, b its iron, h the iron the light catches, and the
## soul in it, s the dim glass, f the flame, c its heart.
const CAGE: Array[String] = [
	"....###....",
	"....#h#....",
	"...##b##...",
	"..#hhbbb#..",
	".#hhbbbbb#.",
	"###########",
	".#hsssssb#.",
	".#hssfssb#.",
	".#hsfcfsb#.",
	".#hsfcfsb#.",
	".#hfcccfb#.",
	".#hfcccfb#.",
	".#hsfcfsb#.",
	".#hsssssb#.",
	"###########",
	".#hhbbbbb#.",
	"..###b###..",
	"....###....",
]
const WEB := Color("d8e2e6")

## The chapel's interior in pixels.
var arena := Rect2(16, 64, 608, 256)
var phase := 1
var lanterns: Array[BossLantern] = []
## Where each hangs now, as LANTERN_SPOTS has it.
var _spots: Array[Vector2] = []
## Hanging from the vault (phase 2) rather than standing on the floor.
var on_ceiling := false
var seen := 1.0
var web_target := Vector2.ZERO
var web_tip := Vector2.ZERO
var _from := Vector2.ZERO
var _to := Vector2.ZERO
## The y her body rests at when the drop or ride she is in comes down: `floor_y()`,
## or the top of the plank the hero stood on when it was told (pass 745).
var _land_y := 0.0
var _last := ""
var _next_hang := "web"
## Fallen from the vault and not yet on her legs: cut loose and falling, lying
## stunned, and gathering herself after. She does not hurt to touch (pass 711).
var limp := false
var _marks: Node2D
var _ledges: Array[Rect2] = []
var _ledges_read := false
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	max_hp = MAX_HP
	contact_damage = CONTACT
	gold_min = 70
	gold_max = 90
	xp = 160
	body_size = Vector2(40, 26)
	body_centered = true
	uses_gravity = false
	knockback = 0.0
	state = "dormant"
	_rng.seed = 1991


func _ready() -> void:
	super._ready()
	add_to_group("boss")
	collision_mask = 0
	# They fight at arm's length and her legs close over him: she stands behind him, and
	# what tells her blow is drawn over them both (pass 799).
	z_index = -1
	_raise_glint(MARK_LAYER)
	for i in LANTERNS:
		var l := BossLantern.new()
		_spots.append(LANTERN_SPOTS[i])
		l.boss = self
		l.index = i
		lanterns.append(l)
		get_parent().add_child.call_deferred(l)
	_place_lanterns()
	_marks = Node2D.new()
	_marks.z_as_relative = false
	_marks.z_index = MARK_LAYER
	_marks.draw.connect(_draw_marks)
	add_child(_marks)


## Starts the fight (called by the arena once the player is inside).
func begin() -> void:
	face_player()
	set_state("intro")
	for l in lanterns:
		l.set_active(true)
	Sfx.play("wail", 0.0, 2.0)
	Feel.add_trauma(0.25)
	GameState.banner.emit(DISPLAY_NAME, EPITHET)


func health_fraction() -> float:
	return clampf(float(hp) / max_hp, 0.0, 1.0)


func tell(base: float) -> float:
	return maxf(Enemy.MIN_TELEGRAPH, base * (FAST if phase == 3 else 1.0))


func floor_y() -> float:
	return arena.end.y - BODY_H


func ceiling_y() -> float:
	return arena.position.y + BODY_H


func broken() -> int:
	var n := 0
	for l in lanterns:
		if l.dead:
			n += 1
	return n


func _modify_damage(damage: int, _dir: Vector2) -> int:
	if state in ["dormant", "intro", "dying", "climb"]:
		return 0
	if state == "dropped":
		return roundi(damage * DROPPED_BONUS)
	return damage


func take_hit(damage: int, dir: Vector2) -> void:
	super.take_hit(damage, dir)
	_hitstun = 0.0
	_check_phase()


## A blow on one of her lanterns breaks it, frees the soul, and makes her flinch.
func hit_segment(seg: BossSegment, _damage: int, _dir: Vector2) -> void:
	var l := seg as BossLantern
	if l == null or l.dead or state in ["dormant", "intro", "dying"]:
		return
	l.shatter()
	Sfx.play("lantern_break", 0.05, 0.0)
	Sfx.play("wail", 0.1, -6.0)
	Feel.hitstop(0.06)
	var d := Dust.new()
	d.setup("heal")
	get_parent().add_child(d)
	d.global_position = l.global_position
	hp = maxi(1, hp - LANTERN_DAMAGE)
	_flash = 0.15
	if state in ["stalk", "hang", "recover"]:
		set_state("flinch")
	_check_phase()


func _check_phase() -> void:
	if dead:
		return
	var f := health_fraction()
	if phase < 3 and (f <= PHASES[1] or broken() == LANTERNS):
		phase = 3
		Sfx.play("wail", 0.0, 4.0)
		Feel.add_trauma(0.3)
		if on_ceiling and state not in ["drop", "dropped", "ride"]:
			_start_drop()
	elif phase == 1 and f <= PHASES[0]:
		phase = 2
		Sfx.play("wail", 0.0, 0.0)
		# Already in the vault after a hero on the high ledge, she stays; fallen, she
		# lies out her time and climbs after.
		if not on_ceiling and state not in ["pounce", "climb", "dropped"]:
			_start_climb()


func _on_blocked(_dir: Vector2) -> void:
	pass


## Its opening (Enemy.punishable): fallen from the vault, she lies on the floor.
func punishable() -> bool:
	return state == "dropped"


func stagger() -> void:
	pass


func _think(delta: float) -> void:
	velocity = Vector2.ZERO
	if limp and not state in ["drop", "dropped", "climb", "recover"]:
		limp = false
	# Falling, she does not hurt to touch: what hits is the landing (pass 745).
	contact_damage = 0 if limp or state in ["drop", "ride"] else CONTACT
	match state:
		"dormant":
			pass
		"intro":
			if state_time >= INTRO_TIME:
				set_state("stalk")
		"stalk":
			face_player()
			var dx := _player_dx()
			if absf(dx) > STAND_OFF:
				velocity.x = signf(dx) * STALK_SPEED * (1.4 if phase == 3 else 1.0)
			if state_time >= STALK_TIME * (0.6 if phase == 3 else 1.0):
				_choose_floor(absf(dx))
		"sweep_tell":
			# She rears back off him, so her face and her legs are clear of him as they rise.
			var ahead := _player_dx() * facing
			if ahead >= 0.0 and ahead < STAND_OFF:
				velocity.x = -facing * minf(BACK_SPEED, (STAND_OFF - ahead) / delta)
			if state_time >= tell(SWEEP_TELL):
				set_state("sweep")
				Sfx.play("slash", 0.1, 0.0)
				hit_player_in_rect(sweep_rect(), SWEEP_DAMAGE)
		"sweep":
			if state_time >= SWEEP_TIME:
				set_state("recover")
		"pounce_tell":
			if state_time >= tell(POUNCE_TELL):
				_from = global_position
				var p := player()
				var tx := p.global_position.x if p != null else global_position.x
				_to = Vector2(clampf(tx, arena.position.x + 30.0, arena.end.x - 30.0), floor_y())
				set_state("pounce")
				Sfx.play("dash", 0.05, 0.0)
		"pounce":
			var k := clampf(state_time / POUNCE_TIME, 0.0, 1.0)
			global_position = _from.lerp(_to, k) + Vector2(0, -sin(k * PI) * POUNCE_HEIGHT)
			if k >= 1.0:
				set_state("recover")
				Sfx.play("land", 0.05, 2.0)
				Feel.add_trauma(0.25)
		"recover", "flinch":
			if state_time >= (FLINCH if state == "flinch" else RECOVER):
				if on_ceiling:
					set_state("hang")
				elif aloft() or on_plank():
					# Off a plank there is no floor to stalk from: she goes back up her thread.
					_start_climb()
				else:
					set_state("stalk")
		"climb":
			var k := clampf(state_time / CLIMB_TIME, 0.0, 1.0)
			global_position.y = lerpf(_from.y, ceiling_y(), k)
			if k >= 1.0:
				on_ceiling = true
				set_state("hang")
		"hang":
			face_player()
			var dx := _player_dx()
			if absf(dx) > 12.0:
				velocity.x = signf(dx) * HANG_SPEED
			# She creeps over the player before she strikes (or gives up waiting).
			var web_next := _next_hang == "web" and aloft()
			if state_time >= HANG_TIME and (absf(dx) < (HANG_STRIKE_DX if web_next else DROP_OVER) or state_time >= HANG_TIME * 3.0):
				# In the vault only after a hero who has since come down, she comes down too.
				if web_next:
					_next_hang = "drop"
					var p := player()
					web_target = p.global_position + Vector2(0, -16) if p != null else global_position + Vector2(0, 200)
					set_state("web_tell")
					Sfx.play("tell_charge", 0.08, -4.0)
				else:
					_next_hang = "web"
					set_state("drop_tell")
					Sfx.play("skitter", 0.1, 0.0)
		"web_tell":
			if state_time >= tell(WEB_TELL):
				web_tip = center()
				set_state("web")
				Sfx.play("web_shoot", 0.1, 0.0)
		"web":
			var to := web_target - center()
			web_tip = web_tip.move_toward(center() + to.normalized() * WEB_RANGE, WEB_SPEED * delta)
			var p := player()
			if p != null and not p.dead and p.body_rect().grow(4.0).has_point(web_tip):
				set_state("reel")
				Sfx.play("web_catch", 0.05, 0.0)
				Sfx.play("reel", 0.05, -2.0)
			elif web_tip.distance_to(center()) >= WEB_RANGE - 1.0 or not arena.grow(8.0).has_point(web_tip):
				set_state("hang")
		"reel":
			var p := player()
			if p == null or p.dead or p.is_dashing:
				set_state("hang")
			elif p.is_attacking:
				# A slash cuts the strand (the Stride lies a zone past her, pass 236),
				# and she falls with it, limp (pass 711).
				limp = true
				contact_damage = 0
				_start_drop()
				Sfx.play("web_catch", 0.05, 6.0)
			elif state_time >= REEL_TIME:
				# Uncut, she rides the strand down onto where it holds him.
				_from = global_position
				var rx := clampf(p.global_position.x, arena.position.x + 30.0, arena.end.x - 30.0)
				_land_y = landing_ground(rx) - BODY_H
				_to = Vector2(rx, _land_y)
				set_state("ride")
				Sfx.play("dash", 0.05, -2.0)
			else:
				web_tip = p.global_position + Vector2(0, -16)
				var dx := global_position.x - p.global_position.x
				if absf(dx) > REEL_SLACK:
					p.pull = Vector2(signf(dx) * REEL_PULL, 0.0)
		"ride":
			var k := clampf(state_time * DROP_SPEED / maxf(_from.distance_to(_to), 1.0), 0.0, 1.0)
			global_position = _from.lerp(_to, k)
			if k >= 1.0:
				on_ceiling = false
				set_state("recover")
				# She arrives on her legs: she hurts to touch again from this frame.
				contact_damage = CONTACT
				Sfx.play("heavy", 0.05, 2.0)
				Feel.add_trauma(0.45)
				hit_player_in_rect(Rect2(global_position - Vector2(30, 14), Vector2(60, BODY_H + 14)), SWEEP_DAMAGE, false)
		"drop_tell":
			if state_time >= tell(DROP_TELL):
				_start_drop()
		"drop":
			if _land_y <= arena.position.y:
				# Put into the fall without a tell: she still comes down on his ground.
				_land_y = landing_ground(global_position.x) - BODY_H
			velocity.y = DROP_SPEED
			if global_position.y >= _land_y:
				global_position.y = _land_y
				velocity = Vector2.ZERO
				on_ceiling = false
				set_state("dropped")
				Sfx.play("heavy", 0.05, 2.0)
				Feel.add_trauma(0.45)
				if not limp:
					hit_player_in_rect(Rect2(global_position - Vector2(30, 14), Vector2(60, BODY_H + 14)), SWEEP_DAMAGE, false)
				limp = true
				contact_damage = 0
		"dropped":
			if state_time >= DROPPED_TIME:
				if phase == 2 or perched() or on_plank():
					_start_climb()
				else:
					# She gathers her legs under her before she stalks again.
					set_state("recover")
		_:
			set_state("stalk")
	global_position.x = clampf(global_position.x + velocity.x * delta, arena.position.x + 24.0, arena.end.x - 24.0)
	velocity.x = 0.0


func _choose_floor(dist: float) -> void:
	if perched():
		# He stands over her leap: she goes up her thread after him (pass 729).
		_last = ""
		_next_hang = "web"
		_start_climb()
		return
	var pick := "sweep" if dist <= SWEEP_RANGE else "pounce"
	if pick == _last and pick == "sweep":
		pick = "pounce"
	_last = pick
	face_player()
	set_state(pick + "_tell")
	Sfx.play("wail", 0.1, -10.0)


func _start_climb() -> void:
	_from = global_position
	set_state("climb")
	Sfx.play("skitter", 0.1, -2.0)


## The reel's last stretch: the strand is taut, she shivers, and her shadow
## gathers where it holds the hero. The tell that she is coming down it.
func reel_taut() -> bool:
	return state == "reel" and state_time >= REEL_TIME - Enemy.MIN_TELEGRAPH


## The hero stands higher than her leap carries her: on his feet, more than PERCH
## over the chapel's floor (the high ledge; a side ledge is in her leap's reach).
func perched() -> bool:
	var p := player()
	return p != null and not p.dead and p.is_on_floor() and p.global_position.y < arena.end.y - PERCH


## She belongs in the vault: in phase 2, or in any phase while he stands past her leap.
func aloft() -> bool:
	return phase == 2 or perched()


## The planks in the chapel, each run as a strip one tile deep whose top is where a
## hero stands.
func ledges() -> Array[Rect2]:
	if _ledges_read:
		return _ledges
	var room := get_parent() as Room
	if room == null:
		return _ledges
	_ledges_read = true
	var t := float(Room.TILE)
	var y := arena.position.y
	while y < arena.end.y - 1.0:
		var from := -1.0
		var x := arena.position.x
		while x <= arena.end.x:
			var plank := x < arena.end.x and room.is_one_way_at(Vector2(x + t * 0.5, y + 1.0))
			if plank and from < 0.0:
				from = x
			elif not plank and from >= 0.0:
				_ledges.append(Rect2(from, y, x - from, t))
				from = -1.0
			x += t
		y += t
	return _ledges


## Where she comes down, while a drop or a ride is told: the x she lands at, or NAN.
func landing_x() -> float:
	if state == "drop_tell":
		return global_position.x
	if reel_taut():
		var p := player()
		if p != null:
			return clampf(p.global_position.x, arena.position.x + 30.0, arena.end.x - 30.0)
	return NAN


## The ground a drop or a ride landing at `x` comes to rest on: the top of the plank
## the hero is standing on, where that plank is under her and her landing is over it,
## and otherwise the chapel's floor (pass 745). She comes down onto what he stands on,
## so the opening she leaves is where he can reach it; a hero on the floor under a
## plank is still come down on through it.
func landing_ground(x: float) -> float:
	var p := player()
	if p == null or p.dead or not p.is_on_floor():
		return arena.end.y
	var feet := p.body_rect().end.y
	for l in ledges():
		if l.position.y <= global_position.y + 1.0 or l.position.y >= arena.end.y:
			continue
		if absf(feet - l.position.y) > STANDS_ON:
			continue
		if x > l.position.x and x < l.end.x:
			return l.position.y
	return arena.end.y


## The marks of a told drop or ride (pass 729), each a strip whose top is the ground it
## lies on: the ground she will land on, as wide as what lands (2 * LAND_HALF), and the
## same width on every plank she falls through to reach it, cut to the plank's run.
## From the tell's first frame. The first is the ground she lands on (pass 745).
func landing_marks() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var x := landing_x()
	if is_nan(x):
		return out
	var ground := landing_ground(x)
	out.append(Rect2(x - LAND_HALF, ground, LAND_HALF * 2.0, 4.0))
	for l in ledges():
		if l.position.y <= global_position.y or l.position.y >= ground:
			continue
		var x0 := maxf(x - LAND_HALF, l.position.x)
		var x1 := minf(x + LAND_HALF, l.end.x)
		# A ride slants from her to where it holds him: it crosses a ledge only under him.
		if x1 - x0 >= 4.0:
			out.append(Rect2(x0, l.position.y, x1 - x0, 4.0))
	return out


func _start_drop() -> void:
	_land_y = landing_ground(global_position.x) - BODY_H
	set_state("drop")
	Sfx.play("dash", 0.05, -2.0)


## She is lying on a plank rather than on the chapel's floor: there is nothing there to
## stalk from, so she goes back up her thread (pass 745).
func on_plank() -> bool:
	return global_position.y < floor_y() - 1.0


func sweep_rect() -> Rect2:
	var x0 := global_position.x + (4.0 if facing > 0 else -SWEEP_REACH.x - 4.0)
	return Rect2(x0, arena.end.y - SWEEP_REACH.y, SWEEP_REACH.x, SWEEP_REACH.y)


func _player_dx() -> float:
	var p := player()
	return p.global_position.x - global_position.x if p != null else 0.0


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_place_lanterns(delta)
	if _marks != null:
		_marks.queue_redraw()


## Hangs each lantern at its spot, or where her pose holds it: at once, or swinging over to
## it through `delta` seconds.
func _place_lanterns(delta := INF) -> void:
	var t := game_time
	var held: Dictionary = {} if on_ceiling else POSE_SPOTS.get(sheet_anim(), {})
	# The sweep lands in a frame, and what hangs on her legs with it.
	var swing := INF if state == "sweep" else SWING_SPEED * delta
	for i in lanterns.size():
		_spots[i] = _spots[i].move_toward(held.get(i, LANTERN_SPOTS[i]), swing)
		var spot := _spots[i]
		var o := Vector2(spot.x * facing, spot.y * (-1.0 if on_ceiling else 1.0))
		o += Vector2(sin(t * 2.0 + i) * 1.5, 6.0 * (-1.0 if on_ceiling else 1.0))
		if on_ceiling and i == 2:
			o.y += HANG_CORD
		lanterns[i].global_position = global_position + o


func _process(delta: float) -> void:
	if state == "dying":
		state_time += delta
		if state_time >= DYING_TIME:
			state = "dead"
			for l in lanterns:
				if is_instance_valid(l):
					l.queue_free()
			defeated.emit()
			super.die()
		queue_redraw()
	var fog := Fog.current(get_tree())
	var clear := fog.clear_at(center()) if fog != null else 1.0
	var floor_seen := minf(1.0, MIN_SEEN + SEEN_PER_LANTERN * broken())
	seen = maxf(floor_seen, lerpf(MIN_SEEN, 1.0, minf(1.0, clear / SOLID_AT)))
	if phase == 3 or state in ["dormant", "intro", "dying"] or state.ends_with("_tell"):
		seen = 1.0


func die() -> void:
	if state == "dying":
		return
	set_state("dying")
	dead = true
	collision_layer = 0
	for l in lanterns:
		l.set_active(false)
	Feel.boss_kill(1.0)
	Feel.add_trauma(0.7)
	Sfx.play("wail", 0.0, 4.0)


# --- Drawing ---------------------------------------------------------------------

func _draw() -> void:
	var t := Time.get_ticks_msec() * 0.001
	var a := seen
	var flip := -1.0 if on_ceiling else 1.0
	var white := flashing() or (state.ends_with("_tell") and telegraph_pulse())
	if state == "dying":
		a = 1.0 - clampf(state_time / DYING_TIME, 0.0, 1.0) * 0.8
		white = int(state_time * 12.0) % 2 == 0
	_draw_halos(t)
	var jitter := Vector2(randf_range(-1, 1), 0).round() if state in ["drop_tell", "dying"] or reel_taut() else Vector2.ZERO
	draw_set_transform(jitter, 0.0, Vector2(facing, flip))
	if Sheet.exists(SHEET):
		# The thread she climbs. Falling, she has let it go (it ran on through the floor,
		# pass 711); hanging, she is at the vault, and it was drawn mirrored, 200 px
		# down from her through the ledge and the floor (pass 729).
		if state == "climb":
			_seg(Vector2(0, -BODY_H * 2), Vector2(0, -BODY_H * 2 - 400), WEB, a * 0.5, 1.0)
		# The sheet's origin is at her feet, BODY_H below her middle (above it, hanging).
		var feet := jitter + Vector2(0, BODY_H * flip)
		var anim := sheet_anim()
		if a >= 1.0:
			draw_sheet(SHEET, anim, state_time, white, feet)
		else:
			# Half lost in the murk, or fading as she dies.
			draw_set_transform_matrix(_sheet_transform(feet))
			var f := Sheet.frame_at(SHEET, anim, state_time)
			Sheet.draw(self, SHEET, anim, f, Color(1, 1, 1, a))
			if white:
				Sheet.draw(self, SHEET, anim, f, Color(1, 1, 1, 0.6 * maxf(a, 0.5)), true)
		draw_set_transform(jitter, 0.0, Vector2(facing, flip))
		_draw_souls(Vector2(-20, -10), t, a)
		draw_set_transform(Vector2.ZERO)
		_draw_lanterns(t)
		_draw_web()
		return
	var rear := state == "pounce_tell" or state == "sweep_tell"
	var walk := t * (9.0 if absf(_player_dx()) > 20.0 and state in ["stalk", "hang"] else 2.0)
	# Web lines while she hangs: up to the vault.
	if state == "climb":
		_seg(Vector2(0, -BODY_H * 2), Vector2(0, -BODY_H * 2 - 400), WEB, a * 0.5, 1.0)
	# Eight legs, four a side: a knee high above the body, the foot on the ground.
	for side in [-1, 1]:
		for k in 4:
			var reach := 14.0 + k * 9.0
			var swing := sin(walk + k * 1.6 + (0.0 if side > 0 else PI)) * 3.0
			var root := Vector2(side * (4.0 + k * 3.0), -2.0)
			var knee := Vector2(side * (reach * 0.7), -BODY_H - 4.0 - k * 2.0 + swing * 0.5)
			var foot := Vector2(side * (reach + swing), BODY_H)
			if rear and side == 1 and k < 2:
				# The front legs raised: the tell.
				knee = Vector2(reach * 0.6, -BODY_H - 14.0)
				foot = Vector2(reach + 10.0, -BODY_H - 4.0 + k * 6.0)
			if state == "sweep" and side == 1 and k < 2:
				foot = Vector2(reach + 22.0, BODY_H - 2.0)
			_line(root, knee, OUTLINE, a, 3.0)
			_line(knee, foot, OUTLINE, a, 2.5)
			_line(root, knee, BODY_LIGHT if k % 2 else BODY, a, 1.5)
			_line(knee, foot, BONE.darkened(0.35), a, 1.0)
			_line(knee + Vector2(0, -1), knee + Vector2(0, 1), BONE, a, 1.5)
	# The abdomen: a great shrouded sac behind her, ringed with bone.
	var ab := Vector2(-12, -6)
	draw_circle(ab, 13.0, Color(OUTLINE, a))
	draw_circle(ab, 12.0, Color(BODY, a))
	draw_circle(ab + Vector2(-2, -3), 8.0, Color(BODY_LIGHT, a))
	for r in [9.0, 5.0]:
		draw_arc(ab, r, PI * 1.1, PI * 1.9, 10, Color(BONE, a * 0.8), 1.0)
	_draw_souls(ab, t, a)
	# The head: a veiled widow's face, bone-pale, lantern eyes.
	var hd := Vector2(8, -6)
	draw_circle(hd, 9.0, Color(OUTLINE, a))
	draw_circle(hd, 8.0, Color(BODY_DARK, a))
	_px(10, -26, 14, 12, BONE, a)
	_px(12, -24, 10, 3, BONE.lightened(0.2), a)
	_px(10, -27, 18, 3, Color(VEIL, 0.8), a)
	_px(4, -30, 20, 4, Color(VEIL, 0.7), a)
	var eye := Color(1, 1, 0.85) if rear or state in ["web_tell", "drop_tell"] else EYE
	var eye_a := maxf(a, 0.6)
	_px(13, -22, 3, 2, eye, eye_a)
	_px(19, -22, 3, 2, eye, eye_a)
	_px(16, -17, 3, 1, OUTLINE, a)
	wash(white)
	draw_set_transform(Vector2.ZERO)
	_draw_lanterns(t)
	_draw_web()


## The sheet animation for her state. The stills cover her key poses; the rest
## borrow the nearest one (rearing for the web, the leap for the drop).
func sheet_anim() -> String:
	match state:
		"stalk", "hang":
			return "walk" if absf(velocity.x) > 1.0 else "idle"
		"climb":
			return "walk"
		"intro", "web_tell", "reel":
			return "sweep_tell"
		"web":
			return "sweep"
		"drop", "ride":
			return "pounce"
		"flinch", "drop_tell":
			# Drawn in against the vault, she gathers for the drop as she does for a pounce.
			return "pounce_tell"
		"dying":
			return "dropped"
		"sweep_tell", "sweep", "pounce_tell", "pounce", "dropped":
			return state
	return "idle"


## Her tells gather on a point (design bible 12.220). Until pass 798 all of her was washed
## white, and the pale wash is what made her a see-through grey shape.
func glints_in(_sheet: String, _anim: String) -> bool:
	return GATHERS.has(state)


func glint_point(_sheet: String, _anim: String, _frame: int) -> Vector2:
	return GATHERS[state]


## She does not lean: hanging, a lean would swing her feet off the vault.
func rears() -> bool:
	return false


## On the vault she is drawn upside down.
func _sheet_transform(offset: Vector2) -> Transform2D:
	var t := super._sheet_transform(offset)
	return Transform2D(t.x, -t.y, offset) if on_ceiling else t


## Freed souls cling to her abdomen as pale fire, one for each lantern broken.
func _draw_souls(ab: Vector2, t: float, a: float) -> void:
	for i in broken():
		var sp := ab + Vector2(-6 + i * 5, -12 + sin(t * 5.0 + i) * 1.5)
		draw_circle(sp, 2.5, Color(SOUL, a * 0.8))
		draw_circle(sp + Vector2(0, -2), 1.2, Color(1, 1, 1, a))


## The lanterns' halos, hung behind her: over her they lay on her dark body as flat discs.
## One soft falloff each, as every other lamp's (12.211), and no ring (pass 800).
func _draw_halos(t: float) -> void:
	for l in lanterns:
		if is_instance_valid(l) and not l.dead:
			SoftGlow.draw(self, l.global_position - global_position, 20.0, LAMP, 0.5 * _flicker(l, t))


func _flicker(l: BossLantern, t: float) -> float:
	return 0.85 + 0.15 * sin(t * 13.0 + l.index * 2.0)


## A soul in a cage, on the half-pixel grid (pass 800): a hook, a peaked cap, bars over a
## flame that is palest at its heart, and a foot. They were flat rectangles.
func _draw_lanterns(t: float) -> void:
	for l in lanterns:
		if not is_instance_valid(l):
			continue
		var at := l.global_position - global_position
		var x := roundi(at.x * 2.0) - 5
		var y := roundi(at.y * 2.0) - 11
		# They hang straight down from her, whichever way up she is.
		var cord := at - Vector2(0, 9.0 + (HANG_CORD if on_ceiling and l.index == 2 else 0.0))
		_seg(cord * 2.0, Vector2(at.x * 2.0, y + 1), BONE.darkened(0.4 if l.dead else 0.3), 1.0, 1.0)
		var flick := _flicker(l, t)
		for row in CAGE.size():
			for col in CAGE[row].length():
				var c: Color
				var a := 1.0
				match CAGE[row][col]:
					"#":
						c = OUTLINE
					"b":
						c = IRON
					"h":
						c = IRON_LIT
					"s", "f", "c":
						# Broken, the cage is dark and there is nothing in it.
						if l.dead:
							continue
						c = {"s": LAMP.darkened(0.35), "f": LAMP, "c": LAMP_CORE}[CAGE[row][col]]
						a = flick
						if l.flash > 0.0:
							c = Color.WHITE
					_:
						continue
				_px(x + col, y + row, 1, 1, c, a)
		if not l.dead:
			# What the soul lights: its own glass and bars, over the cage.
			SoftGlow.draw(self, at + Vector2(0, 0.5), 6.0, LAMP_CORE, 0.3 * flick)


func _draw_web() -> void:
	if state == "web_tell":
		# A faint thread flickers toward where she'll shoot.
		if int(state_time * 14.0) % 2 == 0:
			var to := (web_target - center()).normalized() * WEB_RANGE
			_seg(Vector2.ZERO, to * 2.0, WEB, 0.35, 1.0)
	elif state == "ride":
		# The strand she comes down, to where it held him.
		_seg(Vector2.ZERO, (_to + Vector2(0, BODY_H - 16.0) - global_position) * 2.0, WEB, 0.95, 2.0)
	elif state == "web" or state == "reel":
		_seg(Vector2.ZERO, (web_tip - global_position) * 2.0, WEB, 0.95, 2.0)
		draw_circle(web_tip - global_position, 2.0, Color(WEB, 0.9))


## Where she will land, drawn over the fog (pass 729). Until then it was her shadow, a
## dark bar on a dark floor that pulsed between 36 and 68 px under a 60 px landing. Each
## mark is a dark bed under a bar of lantern light, as wide as what lands from the first
## frame, with silk tied at each end; dew runs down a thread at each edge from her
## to the floor, and stop on a ledge she falls through.
func _draw_marks() -> void:
	var marks := landing_marks()
	if marks.is_empty():
		return
	var cv := _marks
	var total := tell(DROP_TELL) if state == "drop_tell" else Enemy.MIN_TELEGRAPH
	var since := state_time if state == "drop_tell" else state_time - (REEL_TIME - Enemy.MIN_TELEGRAPH)
	var k := clampf(since / total, 0.0, 1.0)
	var hot := MARK.lerp(Color.WHITE, 0.6) if telegraph_pulse() else MARK
	var c := hot
	for m in marks:
		var o := m.position - global_position
		TellMark.ground(cv, o.x, o.y, m.size.x, c, k)
		TellStuff.dress(cv, TellStuff.SILK, o.x, o.y, m.size.x, WEB, k, state_time)
	# The silk: down each edge of a drop; down the strand's line for a ride. They run
	# from her to the ground she stops on, which is the first mark's (pass 745).
	var land := Vector2(marks[0].position.x + LAND_HALF, marks[0].position.y) - global_position
	for side: float in [-1.0, 1.0]:
		var top := Vector2(side * LAND_HALF, BODY_H) if state == "drop_tell" else Vector2(side * 6.0, BODY_H)
		var bottom := land + Vector2(side * LAND_HALF, -10.0)
		TellStuff.flight(cv, TellStuff.SILK, top, bottom, fposmod(state_time * 4.0, 1.0), WEB, k)


## A line between two points in world pixels.
func _line(a: Vector2, b: Vector2, color: Color, alpha: float, width: float) -> void:
	draw_line(a, b, Color(color, color.a * alpha), width)


## A line between two points in half-pixels.
func _seg(a: Vector2, b: Vector2, color: Color, alpha: float, width: float) -> void:
	draw_line(a * 0.5, b * 0.5, Color(color, color.a * alpha), width)


func _px(x: int, y: int, w: int, h: int, color: Color, alpha: float) -> void:
	draw_rect(Rect2(x * 0.5, y * 0.5, w * 0.5, h * 0.5), Color(color, color.a * alpha))
