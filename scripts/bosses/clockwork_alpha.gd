class_name ClockworkAlpha
extends Enemy
## The Clockwork Alpha (design bible 7 and 8): the first of Thane Vorrund's brass
## hounds, as big as a pony, wound by the king's own hand with a key the size of
## a shield. The mini-boss of Vorrhallow, in its den under the Thane's Kennels
## (legend: room header `boss: clockwork_alpha`).
##
## It trots after the player and picks one of two attacks:
## - Pounce (near): it crouches and its key spins up, eyes blazing (tell), then
##   leaps in a long low arc to land on you and bite. Parry the bite and it is
##   thrown on its back, belly gears bare.
## - Charge (far): it plants its feet and its key screams (tell), then it runs
##   the length of the den. If it meets a wall its spring jams: it stands
##   stunned, gears spilling, until it shakes itself free.
## Below half health (phase 2) its tells are shorter (never under
## Enemy.MIN_TELEGRAPH) and it can howl (tell): its key winds two brass pups
## out of the kennel grates, never more than two at once.
## Its plating turns half of every blow except while it is on its back, jammed,
## or stopped: it is clockwork, so the Stillstone stops it dead where it stands,
## and a stopped Alpha takes every blow in full.
## It is drawn from its sheet (tools/art/alpha_clips.py), with the king's key turned in the socket on
## its back: slowly as it stands, fast in its tells, not at all once it is jammed or run down.

signal defeated

const DISPLAY_NAME := "The Clockwork Alpha"
const EPITHET := "First Hound of Thane Vorrund"
const MAX_HP := 260
const PHASES := [0.5]
const TROT := 70.0
const TROT_TIME := 0.8
## It pounces when you are nearer than this (px, centre to centre); farther, it charges.
const POUNCE_RANGE := 150.0
const POUNCE_TELL := 0.6
const CHARGE_TELL := 0.7
const HOWL_TELL := 0.8
## Phase 2 tells are this fraction as long.
const FAST := 0.75
## Its leap: the most it covers across, and the rise (px/s). Long and low: a full jump over it clears it
## (pass 819). It aims to land on you.
const POUNCE := Vector2(400, -200)
const BITE_DAMAGE := 18
const CHARGE_SPEED := 300.0
const CHARGE_SPEED_P2 := 340.0
const CHARGE_DAMAGE := 20
const CHARGE_MAX := 2.6
const SKID := 0.55
const RECOVER := 0.5
## A wall jams its spring this long; a parry throws it on its back this long.
const JAMMED := 1.6
const FLIPPED := 1.5
## The share of a blow its plating lets through, outside its openings.
const PLATING := 0.5
const MAX_PUPS := 2
const INTRO_TIME := 1.4
const DYING_TIME := 1.4

## Its sheet (design bible 8, pass 819). Each frame marks the socket on its back ("hand") and the way
## the key stands in it ("blade"); the key is an animation of its own, a half turn long.
const SHEET := "clockwork_alpha"
## Its box is what is seen of its body: on its feet, crouched, in a leap, at a run, and on its back.
## Its head, tail and key are outside it.
const STANDING := Vector2(64, 56)
const COILED := Vector2(72, 46)
const LEAPING := Vector2(72, 36)
const CHARGING := Vector2(76, 44)
const ON_BACK := Vector2(72, 40)
const CONTACT := 12
## From its middle to its nose, standing, coiled, dazed, at a run and in a leap, and to its tail: it stops
## there at a wall.
const NOSE := {"pounce_tell": 53.0, "skid": 60.0, "charge_tell": 55.0, "charge": 62.0, "jammed": 56.0, "pounce": 66.0}
const NOSE_STANDING := 48.0
const TAIL := 40.0
## How fast it backs off a wall it has turned to face (px/s).
const BACK_OFF := 200.0
## It trots up to here from you (px, centre to centre): nose to nose.
const STAND_OFF := 52.0
## Its jaws and foreclaws in a leap, as it faces right.
const JAWS := Rect2(20, -46, 44, 34)
## How far it goes in one turn of its trot and of its gallop (px): its paws hold the ground.
const STRIDE := 58.0
const GALLOP := 220.0
## The last of its reveal, in which it turns side on, and of its time on its back, in which it rolls up.
const TURN_TIME := 0.21
const ROLL_TIME := 0.31
## Turns of the key a second: standing, winding up, and at a run.
const KEY_IDLE := 0.4
const KEY_WOUND := 2.0
const KEY_RUN := 1.2
## From the key's foot to its own cell's ground line.
const KEY_FOOT := 25.5
## Where each tell gathers, from the middle of its feet in the sheet's pixels: its teeth, its brow, its throat.
const GLINTS := {"pounce_tell": Vector2(80, -78), "charge_tell": Vector2(80, -88), "howl_tell": Vector2(48, -160)}
## The cogs that jump out of its works: outline, brass, light, shadow; how far across (sheet pixels), and teeth.
const COG_COLORS := [Color("1a120c"), Color("c8913a"), Color("f0c870"), Color("7a5222")]
const COG_SIZE := 19
const COG_TEETH := 8
const COGS := 5
const COG_GRAVITY := 700.0

## The frames of its gallop on which paws come down, and how far in front of its middle (px): the
## hind pair, then the fore pair, twice in a cycle.
const FOOTFALLS := {2: 0.0, 4: 40.0, 8: -14.0, 10: 24.0}
## Where its hind paws leave the floor in a leap, and its fore paws meet it again.
const HIND := -30.0
const FORE := 34.0
## It ploughs dust up this often as it skids, while it is faster than this (px/s).
const PLOUGH_EVERY := 0.06
const PLOUGH_SPEED := 90.0
## A ghost of it is left this often in a leap and at a run (s).
const GHOST_EVERY := 0.05

## The den's interior in pixels (walls and ceiling outside it).
var arena := Rect2(16, 64, 608, 256)
var phase := 1
var pups: Array[ClockworkHound] = []
var _bitten := false
var _rammed := false
var _howls := 0
## The key's place, in turns.
var _key := 0.0
## How far through its trot or its gallop it is, in turns of it.
var _stride := 0.0
var _ghost_in := 0.0
var _plough_in := 0.0
## The frame of its gallop last seen.
var _paw := -1
var _rng := RandomNumberGenerator.new()
static var _cogs: Array[ImageTexture] = []


func _init() -> void:
	max_hp = MAX_HP
	contact_damage = CONTACT
	gold_min = 70
	gold_max = 90
	xp = 140
	body_size = STANDING
	knockback = 0.0
	launchable = false
	state = "dormant"
	_rng.seed = 1987


func _ready() -> void:
	super._ready()
	add_to_group("boss")
	# Read now, so neither its waking nor the first hound it calls stops the fight to load a sheet.
	Sheet.get_sheet(SHEET)
	if Sheet.exists("clockwork_hound"):
		Sheet.get_sheet("clockwork_hound")


## Starts the fight (called by the arena once the player is inside).
func begin() -> void:
	face_player()
	set_state("intro")
	Sfx.play("key_wind", 0.0, 2.0)
	Feel.add_trauma(0.3)
	GameState.banner.emit(DISPLAY_NAME, EPITHET)


func health_fraction() -> float:
	return clampf(float(hp) / max_hp, 0.0, 1.0)


func tell(base: float) -> float:
	return maxf(Enemy.MIN_TELEGRAPH, base * (FAST if phase == 2 else 1.0))


## On its back after a parry, belly gears bare.
func flipped() -> bool:
	return is_staggered()


func jammed() -> bool:
	return state == "jammed"


## Held by the Stillstone: clockwork stops dead.
func stopped() -> bool:
	return TimeStop.active() and not dead and state != "dormant"


## Its opening (Enemy.punishable): on its back, jammed against a wall, or stopped.
func punishable() -> bool:
	return flipped() or jammed() or stopped()


func stagger() -> void:
	if state in ["dormant", "intro", "dying"]:
		return
	super.stagger()
	_stagger = FLIPPED
	set_state("skid")
	velocity = Vector2(-facing * 80.0, -160.0)
	Sfx.play("guard", 0.1, -2.0)


func _modify_damage(damage: int, _dir: Vector2) -> int:
	if state in ["dormant", "intro", "dying"]:
		return 0
	if punishable():
		return damage
	return maxi(1, roundi(damage * PLATING))


func take_hit(damage: int, dir: Vector2) -> void:
	super.take_hit(damage, dir)
	# A boss shrugs off hitstun: blows never interrupt its attacks.
	_hitstun = 0.0
	if not dead and phase == 1 and health_fraction() <= PHASES[0]:
		phase = 2
		Sfx.play("key_wind", 0.0, 4.0)
		Feel.add_trauma(0.3)


func _physics_process(delta: float) -> void:
	# Clockwork: stopped time stops it dead, in the air or not.
	if stopped():
		_flash -= delta
		queue_redraw()
		return
	super._physics_process(delta)
	if not dead:
		_stride += velocity.x * facing * delta / (GALLOP if state == "charge" else STRIDE)
		_fit_box()
		_leave_trail(delta)
	_keep_off_walls(delta)


## Its box is what is seen of its body, and an open hound does not hurt to touch.
func _fit_box() -> void:
	var size := STANDING
	if flipped():
		size = ON_BACK
	else:
		match state:
			"pounce_tell", "charge_tell", "skid", "jammed":
				size = COILED
			"pounce":
				size = LEAPING
			"charge":
				size = CHARGING
	contact_damage = 0 if punishable() else CONTACT
	if size != body_size:
		set_body_size(size)


func _think(delta: float) -> void:
	pups = pups.filter(func(h: ClockworkHound) -> bool: return is_instance_valid(h) and not h.dead)
	_key += delta * key_speed()
	if flipped():
		velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
		return
	match state:
		"dormant":
			velocity.x = 0.0
		"intro":
			velocity.x = 0.0
			if state_time >= INTRO_TIME:
				set_state("trot")
		"trot":
			face_player()
			var dx := _player_dx()
			velocity.x = signf(dx) * TROT if absf(dx) > STAND_OFF else 0.0
			if state_time >= TROT_TIME and is_on_floor():
				_choose(absf(dx))
		"pounce_tell":
			velocity.x = 0.0
			if state_time >= tell(POUNCE_TELL):
				_pounce()
		"pounce":
			if not _bitten and hit_player_in_rect(bite_rect(), BITE_DAMAGE) != "":
				_bitten = true
			if state == "pounce" and state_time > 0.1 and is_on_floor():
				_land()
		"skid":
			velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
			if state_time >= SKID:
				set_state("trot")
		"charge_tell":
			velocity.x = 0.0
			if state_time >= tell(CHARGE_TELL):
				_rammed = false
				set_state("charge")
				Sfx.play("dash", 0.05, 2.0)
		"charge":
			velocity.x = facing * (CHARGE_SPEED_P2 if phase == 2 else CHARGE_SPEED)
			if not _rammed and hit_player_in_rect(body_rect().grow(2.0), CHARGE_DAMAGE, false) != "":
				_rammed = true
			if state_time > 0.1 and wall_ahead():
				_jam()
			elif state_time >= CHARGE_MAX:
				set_state("recover")
		"jammed":
			velocity.x = 0.0
			if state_time >= JAMMED:
				set_state("recover")
		"howl_tell":
			velocity.x = 0.0
			if state_time >= tell(HOWL_TELL):
				_howl()
		"howl", "recover":
			velocity.x = 0.0
			if state_time >= RECOVER:
				set_state("trot")
		_:
			set_state("trot")


func _choose(dist: float) -> void:
	face_player()
	if phase == 2 and pups.size() < MAX_PUPS and _howls < 3 and _rng.randf() < 0.4:
		set_state("howl_tell")
		Sfx.play("key_wind", 0.1, 0.0)
	elif dist < POUNCE_RANGE:
		set_state("pounce_tell")
		Sfx.play("key_wind", 0.1, -2.0)
	else:
		set_state("charge_tell")
		Sfx.play("tell_charge", 0.05, 0.0)


func _pounce() -> void:
	_bitten = false
	var air := 2.0 * -POUNCE.y / GRAVITY
	var dx := _player_dx()
	var across := clampf((absf(dx) - JAWS.position.x) / air, 70.0, POUNCE.x)
	velocity = Vector2(facing * across, POUNCE.y)
	set_state("pounce")
	Sfx.play("slash", 0.15, -2.0)
	_dust(Vector2(facing * HIND, 0.0), "gallop")


## Down again, all its brass at once.
func _land() -> void:
	set_state("skid")
	Sfx.play("sentinel_slam", 0.1, -8.0)
	Feel.add_trauma(0.25)
	_dust(Vector2(facing * FORE, 0.0), "slam")


## Its paws beat dust out of the floor as it runs, and it leaves its own shape behind it, at a run
## and in a leap.
func _leave_trail(delta: float) -> void:
	_plough_in -= delta
	if state == "skid" and not flipped() and absf(velocity.x) > PLOUGH_SPEED and _plough_in <= 0.0:
		_plough_in = PLOUGH_EVERY
		_dust(Vector2(facing * FORE, 0.0), "gallop")
	if state not in ["charge", "pounce"] or flipped():
		_ghost_in = 0.0
		_paw = -1
		return
	var now := pose()
	var f := Sheet.frame_at(SHEET, now[0], now[1])
	if state == "charge" and f != _paw:
		_paw = f
		if FOOTFALLS.has(f) and is_on_floor():
			_dust(Vector2(facing * float(FOOTFALLS[f]), 0.0), "gallop")
	_ghost_in -= delta
	if _ghost_in > 0.0:
		return
	_ghost_in = GHOST_EVERY
	var body := Transform2D(Vector2(facing, 0.0), Vector2.DOWN, Vector2.ZERO)
	var parts: Array = [[body, SHEET, now[0], f]]
	var at := socket()
	if not at.is_empty():
		parts.push_front([body * _key_place(at), SHEET, "key", key_frame()])
	var ghost := FoeGhost.new()
	ghost.setup(self, parts)
	get_parent().add_child(ghost)
	ghost.global_position = global_position


func _jam() -> void:
	set_state("jammed")
	Sfx.play("spring_jam", 0.0, 2.0)
	Feel.hitstop(0.06)
	Feel.add_trauma(0.5)
	_dust(Vector2(facing * 22.0, -18.0), "debris")


## Winds a brass pup out of the grate at each end of the den, up to MAX_PUPS.
func _howl() -> void:
	set_state("howl")
	_howls += 1
	Sfx.play("roar", 0.1, -6.0)
	var room := get_parent() as Room
	for side in [-1, 1]:
		if pups.size() >= MAX_PUPS:
			break
		var h := ClockworkHound.new()
		h.position = Vector2(arena.position.x + 40.0 if side < 0 else arena.end.x - 40.0, arena.end.y)
		h.home = h.position
		room.add_child(h)
		pups.append(h)
		_dust(h.position - global_position + Vector2(0, -8), "debris")


## Where its jaws close and its foreclaws come down.
func bite_rect() -> Rect2:
	var x := JAWS.position.x if facing > 0 else -JAWS.end.x
	return Rect2(global_position + Vector2(x, JAWS.position.y), JAWS.size)


func body_rect() -> Rect2:
	return Rect2(global_position - Vector2(body_size.x * 0.5, body_size.y), body_size)


## How far its nose is out in front of its middle.
func nose() -> float:
	return NOSE_STANDING if flipped() else float(NOSE.get(state, NOSE_STANDING))


## True when its nose is at the wall it faces.
func wall_ahead() -> bool:
	var at := global_position.x + facing * nose()
	return at >= arena.end.x - 1.0 if facing > 0 else at <= arena.position.x + 1.0


## Neither its nose nor its tail goes into a wall. It runs up to one and stops; turned round beside one,
## it backs off.
func _keep_off_walls(delta: float) -> void:
	var left := nose() if facing < 0 else TAIL
	var right := nose() if facing > 0 else TAIL
	var x := clampf(global_position.x, arena.position.x + left, arena.end.x - right)
	global_position.x = move_toward(global_position.x, x, (BACK_OFF + absf(velocity.x)) * delta)


func _player_dx() -> float:
	var p := player()
	return p.global_position.x - global_position.x if p != null else 0.0


func _dust(offset: Vector2, kind: String) -> void:
	var d := Dust.new()
	d.setup(kind, facing)
	get_parent().add_child(d)
	d.global_position = global_position + offset


func die() -> void:
	if state == "dying":
		return
	set_state("dying")
	dead = true
	collision_layer = 0
	velocity = Vector2.ZERO
	for h in pups:
		if is_instance_valid(h) and not h.dead:
			h.perish()
	Feel.boss_kill(1.0)
	Feel.add_trauma(0.7)
	Sfx.play("break", 0.0, 4.0)


func _process(delta: float) -> void:
	if state != "dying":
		return
	state_time += delta
	_key += delta * key_speed()
	if int(state_time * 10.0) % 3 == 0:
		_dust(Vector2(_rng.randf_range(-20, 20), _rng.randf_range(-30, -4)), "debris")
	break_up(DYING_TIME - state_time)
	if state_time >= DYING_TIME:
		state = "dead"
		defeated.emit()
		super.die()


## Turns of the key a second.
func key_speed() -> float:
	if state in ["dying", "dead"]:
		# It runs down with him.
		return KEY_RUN * maxf(0.0, 1.0 - state_time / (DYING_TIME * 0.6))
	if state == "jammed" or flipped():
		return 0.0
	if state.ends_with("_tell"):
		return KEY_WOUND
	return KEY_RUN if state in ["charge", "pounce", "howl"] else KEY_IDLE


## What it is drawn from this frame: [animation, seconds into it].
func pose() -> Array:
	var t := state_time
	if flipped() and state not in ["dying", "dead"]:
		var down := maxf(0.0, FLIPPED - _stagger)
		if _stagger < ROLL_TIME:
			return ["roll_up", ROLL_TIME - _stagger]
		var thrown := Sheet.length(SHEET, "flip")
		return ["flip", down] if down < thrown else ["on_back", down - thrown]
	match state:
		"dormant":
			return ["front", 0.0]
		"intro":
			# It wakes with a snarl, facing us, then turns side on, as everything that moves is.
			if t < INTRO_TIME - TURN_TIME:
				return ["front", t]
			return ["turn", t - (INTRO_TIME - TURN_TIME)]
		"pounce_tell", "pounce", "skid", "charge_tell", "jammed", "howl_tell", "howl":
			return [state, t]
		"charge":
			return ["charge", fposmod(_stride, 1.0) * Sheet.length(SHEET, "charge")]
		"dying", "dead":
			return ["death", t]
	if absf(velocity.x) > 1.0:
		return ["walk", fposmod(_stride, 1.0) * Sheet.length(SHEET, "walk")]
	return ["idle", t]


## Where the key stands this frame, for it facing right: [socket, the way it stands]. Empty when it lies on it.
func socket() -> Array:
	var p := pose()
	var info := Sheet.info(SHEET, p[0], Sheet.frame_at(SHEET, p[0], p[1]))
	if not info.has("hand"):
		return []
	return [Vector2(info.hand[0], info.hand[1]), deg_to_rad(float(info.blade))]


## Which step of its half turn the key is drawn at.
func key_frame() -> int:
	var steps: int = Sheet.get_sheet(SHEET).animations["key"].frames.size()
	return int(fposmod(_key * 2.0, 1.0) * steps) % steps


## Its tells gather on its teeth, its brow and its throat.
func glints_in(_sheet: String, _anim: String) -> bool:
	return GLINTS.has(state) and not flipped()


func glint_point(sheet: String, _anim: String, _frame: int) -> Vector2:
	return (Sheet.get_sheet(sheet).origin as Vector2) + (GLINTS[state] as Vector2)


## Four paws on the ground don't lean back.
func rears() -> bool:
	return false


func _draw() -> void:
	var now := pose()
	var white := flashing() or (state.ends_with("_tell") and not flipped() and telegraph_pulse())
	var at := socket()
	if not at.is_empty():
		_draw_key(at)
	draw_sheet(SHEET, now[0], now[1], white)
	if jammed():
		_draw_cogs()


func _key_place(at: Array) -> Transform2D:
	return Transform2D(float(at[1]) + PI * 0.5, at[0]) * Transform2D(0.0, Vector2(0.0, KEY_FOOT))


## The king's winding key, behind its back's own line, so its shaft goes down into the socket.
func _draw_key(at: Array) -> void:
	var turned := _key_place(at)
	var f := key_frame()
	if not dead:
		# Keyed off its ground as its body is (Enemy.draw_sheet).
		for k in range(key_steps(), 0, -1):
			for step: Vector2 in RIM_STEPS:
				draw_set_transform_matrix(_sheet_transform(step * float(k)) * turned)
				Sheet.draw(self, SHEET, "key", f, Color(TELL_KEY, LIGHT_KEY_RIM), true)
	if flashing():
		for step: Vector2 in RIM_STEPS:
			draw_set_transform_matrix(_sheet_transform(step) * turned)
			Sheet.draw(self, SHEET, "key", f, HIT_RIM_COLOR, true)
	draw_set_transform_matrix(_sheet_transform(Vector2.ZERO) * turned)
	Sheet.draw(self, SHEET, "key", f)
	if flashing():
		Sheet.draw(self, SHEET, "key", f, Color(SOFT_TINT, 0.6), true)
	draw_set_transform(Vector2.ZERO)


## Jammed: cogs jump out of its works and lie where they fall.
func _draw_cogs() -> void:
	for i in COGS:
		var up := 150.0 + 37.0 * float((i * 3) % COGS)
		var from := Vector2(facing * (6.0 - 7.0 * i), -40.0)
		var lands := (up + sqrt(up * up + 2.0 * COG_GRAVITY * (-from.y - 4.0))) / COG_GRAVITY
		var t := minf(state_time, lands)
		var p := from + Vector2((float(i) - 2.0) * 34.0 * t, -up * t + 0.5 * COG_GRAVITY * t * t)
		p = (p * 2.0).round() * 0.5
		var step := int(state_time * 24.0 + i) % 2 if state_time < lands else i % 2
		var size := Vector2(COG_SIZE, COG_SIZE) * 0.5
		draw_texture_rect(cog(step), Rect2(p - (size * 0.5).floor(), size), false)


## A cog at one of the two steps of its turning, drawn once.
static func cog(step: int) -> ImageTexture:
	if _cogs.is_empty():
		for k in 2:
			var img := Image.create(COG_SIZE, COG_SIZE, false, Image.FORMAT_RGBA8)
			for y in COG_SIZE:
				for x in COG_SIZE:
					var at := Vector2(x, y) - Vector2(COG_SIZE - 1, COG_SIZE - 1) * 0.5
					var r := at.length()
					var tooth := fposmod(at.angle() / TAU * COG_TEETH + 0.5 * k, 1.0) < 0.5
					var rim := 8.0 if tooth else 6.0
					if r > rim + 1.0 or r < 1.6:
						continue
					var shade := 0
					if r <= rim and r >= 2.8:
						var lit := (at.x + at.y) / maxf(r, 1.0)
						shade = 2 if lit < -0.8 else (3 if lit > 0.8 else 1)
					img.set_pixel(x, y, COG_COLORS[shade])
			_cogs.append(ImageTexture.create_from_image(img))
	return _cogs[step]
