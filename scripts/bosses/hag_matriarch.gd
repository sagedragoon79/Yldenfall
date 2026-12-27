class_name HagMatriarch
extends Enemy
## The Marsh Hag Matriarch (design bible 7 and 8): the oldest of the Haar's
## hags, mother of all of them, grown huge and bent in her mire east of Polesend.
## The mini-boss of the Haar (room header `boss: hag_matriarch`).
##
## She fights as her daughters do, from a distance and through the fog, with a
## great marsh-wisp in her staff to show where she is:
## - Hex (her staple): she raises the staff and marks the floor under you and to
##   either side with rings of bog light (three marks; five below half), the
##   telegraph. Then mud hands burst out of every mark (`MireGrasp`, 16,
##   unparryable): step between them. Strike her mid-hex and the whole spell
##   breaks: every mark fizzles and she gropes for her staff, open.
## - Sink: crowd her and she sinks into the bog (bubbles at her feet, the tell),
##   gone and untouchable, and rises again at the far side of the mire.
## - Call (below half, every third move): she calls a daughter, a Marsh Hag,
##   up out of the bog on the far side; never more than one at a time.
## Her reed shawl halves every blow except while she gropes for her staff or
## reels from a parry. Below half her tells are shorter (never under
## Enemy.MIN_TELEGRAPH).

signal defeated

const DISPLAY_NAME := "The Marsh Hag Matriarch"
const EPITHET := "Mother of the Mire"
const MAX_HP := 230
const PHASES := [0.5]
const WALK_SPEED := 26.0
## Crowd her nearer than this (px) for SHY_TIME and she sinks away.
const SHY := 80.0
const SHY_TIME := 0.5
const HEX_TELL := 0.8
const SINK_TELL := 0.5
const CALL_TELL := 0.7
## Phase 2 tells are this fraction as long.
const FAST := 0.8
## Marks in a hex, and the gap between them (px).
const MARKS := 3
const MARKS_PHASE2 := 5
const MARK_GAP := 40.0
## Groping for her staff after a broken hex: her opening.
const FUMBLE := 1.4
## Reeling from a parry.
const STAGGER := 1.2
const SUNK := 0.6
const RISE := 0.4
const CAST := 0.35
const GUARD := 0.5
const INTRO_TIME := 1.4
const DYING_TIME := 1.4

## Her sheet (design bible 8, pass 817; tools/art/hag_clips.py). Each frame marks the wisp in her
## staff's crook ("hand"), and the game lights it there.
const SHEET := "hag_matriarch"
## Her box, standing, and on her knees as she gropes for the staff.
const STANDING := Vector2(38, 70)
const KNEELING := Vector2(50, 46)
## How little of her box is left as the bog closes over her.
const SUNK_BOX := 0.2
## How far she goes in one turn of her walk (px): her feet hold the ground.
const STRIDE := 30.0
## The last of her intro, in which she turns side on, and of her fumble, in which she gets up.
const TURN_TIME := 0.22
const STAND_TIME := 0.3
const GLOW_STEPS := 7
const MUD := Color("1b2417")
const MUD_LIP := Color("55663a")
const WISP := Color("b4dc46")
const WISP_LIGHT := Color("eeffa8")

## The mire's interior in pixels (walls and ceiling outside it).
var arena := Rect2(16, 64, 608, 208)
var phase := 1
var light_radius := 72.0
var _marks: Array[MireGrasp] = []
var _daughter: MarshHag
var _moves := 0
var _crowded := 0.0
## How far through her walk she is, in turns of it: backward as she backs away.
var _stride := 0.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	max_hp = MAX_HP
	contact_damage = 10
	gold_min = 60
	gold_max = 80
	xp = 120
	body_size = STANDING
	knockback = 0.0
	launchable = false
	state = "dormant"
	_rng.seed = 1989


func _ready() -> void:
	super._ready()
	add_to_group("boss")
	add_to_group("light")
	# Read now, so waking her does not stop the fight to load a sheet.
	Sheet.get_sheet(SHEET)


## Starts the fight (called by the arena once the player is inside).
func begin() -> void:
	face_player()
	set_state("intro")
	Sfx.play("matriarch_cackle", 0.0, 3.0)
	Feel.add_trauma(0.25)
	GameState.banner.emit(DISPLAY_NAME, EPITHET)


func health_fraction() -> float:
	return clampf(float(hp) / max_hp, 0.0, 1.0)


func tell(base: float) -> float:
	return maxf(Enemy.MIN_TELEGRAPH, base * (FAST if phase == 2 else 1.0))


func is_hexing() -> bool:
	return state == "hex_tell"


func is_sunk() -> bool:
	return state == "sunk"


## The marks of the hex now being cast.
func marks() -> Array[MireGrasp]:
	return _marks.filter(func(m: MireGrasp) -> bool: return is_instance_valid(m))


## Her daughter, while one walks.
func daughter() -> MarshHag:
	return _daughter if _daughter != null and is_instance_valid(_daughter) and not _daughter.dead else null


## Her opening (Enemy.punishable): groping for her staff, or reeling from a parry.
func punishable() -> bool:
	return is_staggered() or state == "fumble"


func stagger() -> void:
	if state in ["dormant", "intro", "dying", "sunk"]:
		return
	_fizzle()
	super.stagger()
	_stagger = STAGGER
	velocity = Vector2.ZERO
	Sfx.play("hag_fumble", 0.1, -4.0)


func _modify_damage(damage: int, _dir: Vector2) -> int:
	if state in ["dormant", "intro", "dying", "sunk"]:
		return 0
	# A thrown dagger stings her but takes a blow to break the spell (pass 188).
	if is_hexing() and not thrown:
		_break_hex()
		return damage
	if punishable():
		return damage
	return ceili(damage * GUARD)


func take_hit(damage: int, dir: Vector2) -> void:
	super.take_hit(damage, dir)
	# A boss shrugs off hitstun: blows never interrupt its attacks.
	_hitstun = 0.0
	if not dead and phase == 1 and health_fraction() <= PHASES[0]:
		phase = 2
		Sfx.play("matriarch_cackle", 0.0, 5.0)
		Feel.add_trauma(0.3)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not dead:
		_stride += velocity.x * facing * delta / STRIDE
		_fit_box()
	_clamp_to_arena()


## Her box is what is seen of her: low while she gropes, and going down with her into the bog.
func _fit_box() -> void:
	var size := KNEELING if state == "fumble" and not is_staggered() else STANDING
	size.y *= lerpf(1.0, SUNK_BOX, under())
	if size != body_size:
		set_body_size(size)


## How much of her the bog has, 0 to 1.
func under() -> float:
	match state:
		"sink_tell":
			return clampf(state_time / tell(SINK_TELL), 0.0, 1.0)
		"sunk":
			return 1.0
		"rise":
			return 1.0 - clampf(state_time / RISE, 0.0, 1.0)
	return 0.0


func _think(delta: float) -> void:
	if is_staggered():
		velocity.x = 0.0
		return
	var dx := _player_dx()
	match state:
		"dormant":
			velocity.x = 0.0
		"intro":
			velocity.x = 0.0
			if state_time >= INTRO_TIME:
				set_state("walk")
		"walk":
			face_player()
			# She keeps her distance, drifting off to arm's length and a bit.
			var want := 0.0
			if absf(dx) < SHY * 1.6:
				want = -facing * WALK_SPEED
			elif absf(dx) > SHY * 3.0:
				want = facing * WALK_SPEED
			velocity.x = want
			_crowded = _crowded + delta if absf(dx) < SHY else 0.0
			if _crowded >= SHY_TIME:
				_crowded = 0.0
				set_state("sink_tell")
				Sfx.play("bog_sink", 0.05, 0.0)
			elif state_time >= 0.9 and is_on_floor():
				_choose()
		"hex_tell":
			velocity.x = 0.0
			if state_time >= tell(HEX_TELL):
				for m in marks():
					m.erupt()
				_marks.clear()
				set_state("cast")
				Sfx.play("mire_grasp", 0.06, 2.0)
		"cast":
			velocity.x = 0.0
			if state_time >= CAST:
				set_state("walk")
		"fumble":
			velocity.x = 0.0
			if state_time >= FUMBLE:
				set_state("walk")
		"sink_tell":
			velocity.x = 0.0
			if state_time >= tell(SINK_TELL):
				_sink()
		"sunk":
			velocity.x = 0.0
			if state_time >= SUNK:
				_rise()
		"rise":
			velocity.x = 0.0
			if state_time >= RISE:
				set_state("walk")
		"call_tell":
			velocity.x = 0.0
			if state_time >= tell(CALL_TELL):
				_call_daughter()
				set_state("cast")
				Sfx.play("bog_rise", 0.06, 0.0)
		_:
			set_state("walk")


func _choose() -> void:
	face_player()
	_moves += 1
	if phase == 2 and _moves % 3 == 0 and daughter() == null:
		set_state("call_tell")
		Sfx.play("matriarch_cackle", 0.06, 0.0)
	elif not _begin_hex():
		set_state("walk")


## Marks the floor under you and to either side and raises the staff. False when
## there is no floor under you to mark.
func _begin_hex() -> bool:
	var p := player()
	var room := get_parent() as Room
	if p == null or room == null:
		return false
	var count := MARKS if phase == 1 else MARKS_PHASE2
	var made := 0
	for i in count:
		var off := (i - (count - 1) * 0.5) * MARK_GAP
		var x := clampf(p.global_position.x + off, arena.position.x + 8.0, arena.end.x - 8.0)
		var foot := MireGrasp.floor_below(room, Vector2(x, p.global_position.y))
		if foot == Vector2.INF:
			continue
		var m := MireGrasp.new()
		m.hag = self
		room.add_child(m)
		m.global_position = foot
		_marks.append(m)
		made += 1
	if made == 0:
		return false
	set_state("hex_tell")
	Sfx.play("hag_hex", 0.04, 3.0)
	return true


## Struck mid-hex: every mark fizzles and she gropes for her staff.
func _break_hex() -> void:
	_fizzle()
	set_state("fumble")
	Sfx.play("hag_fumble", 0.06, -3.0)
	_dust(Vector2(facing * 14.0, -6.0), "splash")


func _fizzle() -> void:
	for m in marks():
		m.fizzle()
	_marks.clear()


func _sink() -> void:
	set_state("sunk")
	collision_layer = 0
	visible = false
	_dust(Vector2.ZERO, "splash")


## Rises at the far end of the mire from you.
func _rise() -> void:
	var p := player()
	var mid := arena.get_center().x
	var px := p.global_position.x if p != null else mid
	global_position.x = arena.position.x + 48.0 if px > mid else arena.end.x - 48.0
	collision_layer = Player.LAYER_ENEMY
	visible = true
	face_player()
	set_state("rise")
	Sfx.play("bog_rise", 0.05, 0.0)
	_dust(Vector2.ZERO, "splash")


## A daughter climbs out of the bog at the far side, facing you.
func _call_daughter() -> void:
	var room := get_parent() as Room
	if room == null:
		return
	var p := player()
	var mid := arena.get_center().x
	var px := p.global_position.x if p != null else mid
	var h := MarshHag.new()
	h.position = Vector2(arena.position.x + 40.0 if px > mid else arena.end.x - 40.0, arena.end.y)
	h.respawn_time = 0.0
	room.add_child(h)
	_daughter = h
	_dust(h.position - global_position, "splash")


func _clamp_to_arena() -> void:
	var half := body_size.x * 0.5
	global_position.x = clampf(global_position.x, arena.position.x + half, arena.end.x - half)


func _player_dx() -> float:
	var p := player()
	return p.global_position.x - global_position.x if p != null else 0.0


func _dust(offset: Vector2, kind: String) -> void:
	var d := Dust.new()
	d.setup(kind)
	get_parent().add_child(d)
	d.global_position = global_position + offset


func die() -> void:
	if state == "dying":
		return
	_fizzle()
	if daughter() != null:
		_daughter.perish()
	visible = true
	set_state("dying")
	dead = true
	collision_layer = 0
	velocity = Vector2.ZERO
	Feel.boss_kill(1.0)
	Feel.add_trauma(0.6)
	Sfx.play("bog_sink", 0.0, 4.0)


func _process(delta: float) -> void:
	light_radius = 0.0 if not visible else (110.0 if state in ["hex_tell", "call_tell"] else 72.0)
	if state != "dying":
		return
	state_time += delta
	if int(state_time * 10.0) % 3 == 0:
		_dust(Vector2(_rng.randf_range(-14, 14), _rng.randf_range(-40, -4)), "splash")
	if state_time >= DYING_TIME:
		state = "dead"
		defeated.emit()
		super.die()


## What she is drawn from this frame: [animation, seconds into it].
func pose() -> Array:
	var t := state_time
	if is_staggered() and state != "dying":
		return ["stagger", maxf(0.0, STAGGER - _stagger)]
	match state:
		"dormant":
			return ["turn", 0.0]
		"intro":
			# She cackles facing us, then turns side on, as everything that moves is.
			if t < INTRO_TIME - TURN_TIME:
				return ["front", t]
			return ["turn", t - (INTRO_TIME - TURN_TIME)]
		"hex_tell", "call_tell", "cast":
			return [state, t]
		"fumble":
			var down := Sheet.length(SHEET, "fumble")
			if t < down:
				return ["fumble", t]
			if t < FUMBLE - STAND_TIME:
				return ["grope", t - down]
			return ["fumble", maxf(0.0, (FUMBLE - t) / STAND_TIME) * (down - 0.01)]
		"sink_tell", "sunk", "rise":
			return ["sink", under() * (Sheet.length(SHEET, "sink") - 0.01)]
		"dying", "dead":
			return ["death", t]
	if absf(velocity.x) > 1.0:
		return ["walk", fposmod(_stride, 1.0) * Sheet.length(SHEET, "walk")]
	return ["idle", t]


## Where the wisp hangs in what is drawn now (world px from her feet), or INF when it is hidden.
func wisp() -> Vector2:
	var p := pose()
	var info := Sheet.info(SHEET, p[0], Sheet.frame_at(SHEET, p[0], p[1]))
	if not visible or not info.has("hand"):
		return Vector2.INF
	return Vector2(float(info.hand[0]) * facing, float(info.hand[1]))


## Her spells gather on the wisp. As she sinks nothing does: the bubbles are the sign (bible 8).
func glints_in(_sheet: String, anim: String) -> bool:
	return state in ["hex_tell", "call_tell"] and wisp() != Vector2.INF and anim in ["hex_tell", "call_tell"]


func glint_point(sheet: String, anim: String, frame: int) -> Vector2:
	var s := Sheet.get_sheet(sheet)
	var at: Array = Sheet.info(sheet, anim, frame).hand
	return Vector2(at[0], at[1]) * float(s.density) + (s.origin as Vector2)


## She draws herself up in the art; leaned and stretched as well she would leave her own box.
func rears() -> bool:
	return false


func _draw() -> void:
	if not visible:
		return
	var now := pose()
	var hot := state in ["hex_tell", "call_tell"]
	var at := wisp()
	if at != Vector2.INF:
		# Its glow in the fog, falling off in steps, wider as it flares.
		var r := 11.0 + sin(state_time * 6.0)
		if hot:
			r += 9.0 * clampf(state_time / 0.3, 0.0, 1.0) + (2.0 if telegraph_pulse() else 0.0)
		draw_set_transform(Vector2.ZERO)
		for i in GLOW_STEPS:
			draw_circle(at, r * (1.0 - float(i) / GLOW_STEPS), Color(WISP, 0.035 if not hot else 0.06))
	draw_sheet(SHEET, now[0], now[1], flashing() or (hot and telegraph_pulse()))
	if at != Vector2.INF and hot:
		# The wisp itself flares, the glint's arms standing out of it.
		draw_set_transform(Vector2.ZERO)
		var core := 4.0 + (1.0 if telegraph_pulse() else 0.0)
		draw_circle(at, core + 1.0, WISP)
		draw_circle(at, core, WISP_LIGHT)
	if under() > 0.0 or (state == "dying" and state_time > DYING_TIME * 0.6):
		_draw_bog()


## The mud that closes over her: a dark lip on the ground, and bubbles coming up through it.
func _draw_bog() -> void:
	draw_set_transform(Vector2.ZERO)
	for i in 9:
		var x := -36.0 + i * 8.0
		var up := 1.0 + absf(sin(state_time * 7.0 + i * 1.7)) * 1.5
		draw_rect(Rect2(x, -roundf(up * 2.0) * 0.5, 8.0, 2.5), MUD)
		draw_rect(Rect2(x + 1.0, -roundf(up * 2.0) * 0.5, 5.0, 0.5), MUD_LIP)
	for i in 6:
		var k := fposmod(state_time * 1.8 + i * 0.37, 1.0)
		var size := 1.0 + float(i % 3)
		draw_rect(Rect2(-30.0 + i * 12.0, -2.0 - roundf(k * 7.0), size, size), Color(MUD_LIP.lerp(WISP, 0.35), 1.0 - k))
