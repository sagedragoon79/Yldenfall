class_name BarkCaptain
extends Enemy
## The Bark Knight Captain (design bible 7 and 8): the first knight the World
## Tree grew, older than Sylvarre, still keeping the watch it was grown for.
## The mini-boss of the High Boughs, in the Thorn Yard east of Sylvarre (room
## header `boss: bark_captain`).
##
## He is a Bark Knight grown twice as tall, with the same guard:
## - Thrust (level with you and near): he braces, lance back and eyes lit
##   (tell), then drives a bough lance six tiles out, at the height of your head:
##   a crouch lets it pass over. Parryable. Then he roots,
##   the lance stiff as a branch: stand on it or pogo off it, and strike him,
##   since a rooted knight is open.
## - Vault (phase 2, when you keep your distance): he plants the lance and
##   crouches (tell), then pole-vaults high and comes down lance-first where you
##   stood. The lance sticks in the floor and he hangs there, open.
## He is drawn from his sheet (tools/art/bark_captain_clips.py), his lance turned at his
## fist, and where a plate is gone his pale heartwood shows (bark_captain_plates.py).
## His bark is five plates. While he wears it every blow only chips one plate
## off (a quarter of the damage); bare, or open, he takes it all. Each time he
## pulls free of a root one plate grows back. Below half his tells are shorter
## (never under Enemy.MIN_TELEGRAPH).

signal defeated

const DISPLAY_NAME := "The Bark Knight Captain"
const EPITHET := "First Knight of the Tree"
const MAX_HP := 240
const PHASES := [0.5]
const WALK_SPEED := 44.0
## He thrusts when you are this near in front (px) and about level.
const REACH := 120.0
const LEVEL_Y := 48.0
const THRUST_TELL := 0.65
const VAULT_TELL := 0.7
## Phase 2 tells are this fraction as long.
const FAST := 0.8
const THRUST := 0.18
const THRUST_DAMAGE := 18
## The lance, in his local space facing right: from the grip to the thorn.
const LANCE_FROM := 14.0
const LANCE_TO := 110.0
const LANCE_Y := -36.0
const LANCE_HALF := 7.0
const ROOTED := 1.3
const VAULT_UP := -430.0
## The most he covers across in a vault (px/s); he aims to land where you stand.
const VAULT_ACROSS := 360.0
const VAULT_DAMAGE := 20
## Stuck lance-first in the floor after a vault, open.
const PLANTED := 1.4
const RECOVER := 0.5
const BARK := 5
const GUARD := 0.25
const INTRO_TIME := 1.4
const DYING_TIME := 1.4
## Reeling from a parry.
const STAGGER := 1.4
const CONTACT := 12

## His sheet (design bible 8, pass 818). Each frame marks his fist ("hand") and the way the
## thorn points there ("blade"); the lance is a frame of its own, turned at that fist.
const SHEET := "bark_captain"
const PLATES_ART := preload("res://assets/bosses/bark_captain/plates.png")
const PLATES_AT := preload("res://assets/bosses/bark_captain/plates.json")
## His box is what is seen of him: on his feet, crouched to vault, in the thrust's lunge,
## and on one knee.
const STANDING := Vector2(30, 74)
const CROUCHED := Vector2(40, 52)
const LUNGING := Vector2(72, 50)
const KNEELING := Vector2(46, 46)
## How far he goes in one turn of his walk (px): his feet hold the ground.
const STRIDE := 60.0
## The last of his intro, in which he turns side on.
const TURN_TIME := 0.22
## The lance from the middle of his grip: to the thorn's point, and to its foot.
const THORN := 37.0
const FOOT := 53.5
## How far it has slid out through his grip as he braces: the thorn stands clear before him.
const BRACED_OUT := 14.0
## The part of the thrust in which the lance goes out.
const DRIVE_TIME := 0.07
## In a vault the lance turns over in his hand between these, thorn down.
const TURN_OVER := Vector2(0.14, 0.42)
## How deep the thorn stands in the floor after it, and how long he takes to swing it up again.
const SUNK := 6.0
const SWING_UP := 0.32
## How far in from the thorn's point a tell gathers, and how much of the lance it lights.
const GLINT_IN := 5.0
const HEAD := 26.0
const ROOT_TIME := 0.18
const ROOT := Color("5a3422")
const ROOT_LIGHT := Color("8a5a3a")
const ROOT_LINE := Color("1e120c")

## The yard's interior in pixels (walls and ceiling outside it).
var arena := Rect2(16, 64, 608, 256)
var phase := 1
var bark := BARK
var _thrust_hit := false
var _vault_hit := false
var _vaults := 0
## How far through his walk he is, in turns of it.
var _stride := 0.0
## What he is getting up from: "rooted" or "planted".
var _after := ""
var _bough: StaticBody2D
var _bough_shape: CollisionShape2D
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	max_hp = MAX_HP
	contact_damage = CONTACT
	gold_min = 60
	gold_max = 80
	xp = 120
	body_size = STANDING
	knockback = 0.0
	launchable = false
	state = "dormant"
	_rng.seed = 1987


func _ready() -> void:
	super._ready()
	add_to_group("boss")
	_bough = StaticBody2D.new()
	_bough.collision_layer = Player.LAYER_WORLD
	_bough.collision_mask = 0
	_bough.add_to_group("pogo")
	_bough_shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(LANCE_TO - LANCE_FROM - 12.0, 4.0)
	_bough_shape.shape = r
	_bough_shape.one_way_collision = true
	_bough_shape.disabled = true
	_bough.add_child(_bough_shape)
	add_child(_bough)
	add_collision_exception_with(_bough)
	# Read now, so waking him does not stop the fight to load a sheet.
	Sheet.get_sheet(SHEET)


## Starts the fight (called by the arena once the player is inside).
func begin() -> void:
	face_player()
	set_state("intro")
	Sfx.play("bark_creak", 0.0, 4.0)
	Feel.add_trauma(0.3)
	GameState.banner.emit(DISPLAY_NAME, EPITHET)


func health_fraction() -> float:
	return clampf(float(hp) / max_hp, 0.0, 1.0)


func tell(base: float) -> float:
	return maxf(Enemy.MIN_TELEGRAPH, base * (FAST if phase == 2 else 1.0))


## The rooted lance is a bough you can stand on.
func bough_solid() -> bool:
	return _bough_shape != null and not _bough_shape.disabled


func _set_bough(on: bool) -> void:
	if on:
		_bough.position = Vector2(facing * (LANCE_FROM + LANCE_TO + 12.0) * 0.5, LANCE_Y)
	_bough_shape.set_deferred("disabled", not on)


## His opening (Enemy.punishable): rooted after a thrust, planted after a vault,
## or reeling from a parry.
func punishable() -> bool:
	return is_staggered() or state in ["rooted", "planted"]


func stagger() -> void:
	if state in ["dormant", "intro", "dying"]:
		return
	_set_bough(false)
	super.stagger()
	_stagger = STAGGER
	velocity = Vector2.ZERO
	Sfx.play("guard", 0.1, -2.0)


func _modify_damage(damage: int, _dir: Vector2) -> int:
	if state in ["dormant", "intro", "dying"]:
		return 0
	if punishable() or bark <= 0:
		return damage
	# A thrown dagger's point sticks in the bark and splits nothing (pass 188).
	if thrown:
		return ceili(damage * GUARD)
	bark -= 1
	_dust(Vector2(0, -30), "debris")
	Sfx.play("bark_chip", 0.1, -2.0 if bark > 0 else 2.0)
	return ceili(damage * GUARD)


## Emberfall burns his whole bark coat off at once (pass 177), as it does his
## knights'; a plate still regrows each time he pulls free.
func burn_bark() -> void:
	if bark <= 0 or dead or state in ["dormant", "intro", "dying"]:
		return
	bark = 0
	_dust(Vector2(0, -30), "embers")
	Sfx.play("bark_chip", 0.1, 4.0)


func take_hit(damage: int, dir: Vector2) -> void:
	super.take_hit(damage, dir)
	# A boss shrugs off hitstun: blows never interrupt its attacks.
	_hitstun = 0.0
	if not dead and phase == 1 and health_fraction() <= PHASES[0]:
		phase = 2
		Sfx.play("bark_creak", 0.0, 6.0)
		Feel.add_trauma(0.3)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not dead:
		_stride += velocity.x * facing * delta / STRIDE
		_fit_box()
	_clamp_to_arena()


## His box is what is seen of him. Stretched out low behind his lance, or open, he does not
## hurt to touch: the lance is the blow.
func _fit_box() -> void:
	var size := STANDING
	var low := false
	if not is_staggered():
		match state:
			"thrust_tell", "thrust", "rooted":
				size = LUNGING
				low = true
			"vault_tell":
				size = CROUCHED
			"planted":
				size = KNEELING
				low = true
	contact_damage = 0 if low or is_staggered() else CONTACT
	if size != body_size:
		set_body_size(size)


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
			velocity.x = facing * WALK_SPEED if absf(dx) > 24.0 else 0.0
			if state_time >= 0.6 and is_on_floor():
				_choose(dx)
		"thrust_tell":
			velocity.x = 0.0
			if state_time >= tell(THRUST_TELL):
				_thrust_hit = false
				set_state("thrust")
				Sfx.play("lance_thrust", 0.05, 2.0)
		"thrust":
			velocity.x = 0.0
			if not _thrust_hit and hit_player_in_rect(lance_rect(), THRUST_DAMAGE, true) != "":
				_thrust_hit = true
			if state == "thrust" and state_time >= THRUST:
				_set_bough(true)
				set_state("rooted")
				Sfx.play("root_grip", 0.08, 0.0)
				_dust(Vector2.ZERO, "land")
		"rooted":
			velocity.x = 0.0
			if state_time >= ROOTED:
				_pull_free()
		"vault_tell":
			velocity.x = 0.0
			if state_time >= tell(VAULT_TELL):
				_vault()
		"vault":
			if not _vault_hit and velocity.y > 0.0 and hit_player_in_rect(plunge_rect(), VAULT_DAMAGE, false) != "":
				_vault_hit = true
			if state_time > 0.15 and is_on_floor():
				velocity.x = 0.0
				set_state("planted")
				Sfx.play("lance_plant", 0.05, 2.0)
				Feel.add_trauma(0.4)
				_dust(Vector2.ZERO, "land")
		"planted":
			velocity.x = 0.0
			if state_time >= PLANTED:
				_pull_free()
		"recover":
			velocity.x = 0.0
			if state_time >= RECOVER:
				set_state("walk")
		_:
			set_state("walk")


func _choose(dx: float) -> void:
	face_player()
	var p := player()
	# Level with where the lance goes out, whatever his box is.
	var level := player_offset().x != INF and absf(p.global_position.y - global_position.y + 6.0) < LEVEL_Y
	if level and absf(dx) < REACH:
		set_state("thrust_tell")
		Sfx.play("bark_creak", 0.06, 0.0)
	elif phase == 2 and (absf(dx) > REACH * 1.5 or not level) and _rng.randf() < 0.6:
		set_state("vault_tell")
		Sfx.play("bough_vault", 0.05, 0.0)


## Pulls the lance free and draws one plate of bark back up through the roots.
func _pull_free() -> void:
	_set_bough(false)
	if bark < BARK:
		bark += 1
	_after = state
	set_state("recover")
	Sfx.play("bark_creak", 0.1, -4.0)


func _vault() -> void:
	_vault_hit = false
	_vaults += 1
	var air := 2.0 * -VAULT_UP / GRAVITY
	velocity = Vector2(clampf(_player_dx() / air, -VAULT_ACROSS, VAULT_ACROSS), VAULT_UP)
	set_state("vault")
	Sfx.play("dash", 0.05, 0.0)


## Where the lance reaches, at full thrust.
func lance_rect() -> Rect2:
	var x0 := facing * LANCE_FROM
	var x1 := facing * LANCE_TO
	return Rect2(global_position + Vector2(minf(x0, x1), LANCE_Y - LANCE_HALF),
		Vector2(LANCE_TO - LANCE_FROM, LANCE_HALF * 2.0))


## Under him as he comes down: the lance's point and his weight.
func plunge_rect() -> Rect2:
	return Rect2(global_position + Vector2(-22.0, -20.0), Vector2(44.0, 26.0))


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
	_set_bough(false)
	set_state("dying")
	dead = true
	collision_layer = 0
	velocity = Vector2.ZERO
	Feel.boss_kill(1.0)
	Feel.add_trauma(0.7)
	Sfx.play("break", 0.0, 4.0)


func _process(delta: float) -> void:
	if state != "dying":
		return
	state_time += delta
	if int(state_time * 10.0) % 3 == 0:
		_dust(Vector2(_rng.randf_range(-16, 16), _rng.randf_range(-50, -4)), "debris")
	break_up(DYING_TIME - state_time)
	if state_time >= DYING_TIME:
		state = "dead"
		defeated.emit()
		super.die()


## What he is drawn from this frame: [animation, seconds into it].
func pose() -> Array:
	var t := state_time
	if is_staggered() and state != "dying":
		return ["stagger", maxf(0.0, STAGGER - _stagger)]
	match state:
		"dormant":
			return ["front", 0.0]
		"intro":
			# He lifts his head, facing us, then turns side on, as everything that moves is.
			if t < INTRO_TIME - TURN_TIME:
				return ["front", t]
			return ["turn", t - (INTRO_TIME - TURN_TIME)]
		"thrust_tell", "thrust", "rooted", "vault_tell", "vault", "planted":
			return [state, t]
		"recover":
			# He gets up by the poses he went down by.
			if _after == "rooted" and t < RECOVER * 0.5:
				return ["thrust_tell", 0.0]
			if _after == "planted" and t < SWING_UP:
				return ["planted", 0.0] if t < SWING_UP * 0.4 else ["vault_tell", 0.0]
			return ["idle", t]
		"dying", "dead":
			return ["death", t]
	if absf(velocity.x) > 1.0:
		return ["walk", fposmod(_stride, 1.0) * Sheet.length(SHEET, "walk")]
	return ["idle", t]


## Where the lance is this frame, for him facing right: [fist, the way the thorn points, how
## far it has slid out through his grip]. Empty when the frame has it drawn in his hand.
func lance() -> Array:
	var p := pose()
	var info := Sheet.info(SHEET, p[0], Sheet.frame_at(SHEET, p[0], p[1]))
	if not info.has("hand"):
		return []
	var fist := Vector2(info.hand[0], info.hand[1])
	var way := deg_to_rad(float(info.blade))
	var out := 0.0
	var sunk := 0.0
	if not is_staggered():
		match state:
			"thrust_tell":
				out = BRACED_OUT * clampf(state_time / 0.12, 0.0, 1.0)
			"thrust", "rooted":
				# The drawn thorn reaches just as far as the blow, at its height.
				fist.y = LANCE_Y
				out = LANCE_TO - THORN - fist.x
				if state == "thrust":
					out = lerpf(out - 34.0, out, clampf(state_time / DRIVE_TIME, 0.0, 1.0))
			"vault":
				way = lerpf(-PI * 0.5, PI * 0.5, smoothstep(TURN_OVER.x, TURN_OVER.y, state_time))
			"planted":
				sunk = SUNK
			"recover":
				if _after == "planted" and state_time < SWING_UP:
					way = lerpf(way if p[0] == "planted" else PI * 0.5, -PI * 0.5, smoothstep(0.0, SWING_UP, state_time))
	var dir := Vector2.from_angle(way)
	if dir.y > 0.5:
		# Thorn down, it hangs to the line of his feet, which is where he comes down.
		out = lerpf(out, sunk - fist.y - THORN, (dir.y - 0.5) * 2.0)
	elif dir.y < -0.1:
		# Thorn up, its foot never goes through the floor.
		out = maxf(out, FOOT + fist.y / -dir.y)
	return [fist, dir, out]


## The thorn's point, relative to his feet and as he faces, or INF when the lance is in the drawing.
func thorn() -> Vector2:
	var l := lance()
	if l.is_empty():
		return Vector2.INF
	var at: Vector2 = l[0] + (l[1] as Vector2) * (THORN + float(l[2]))
	return Vector2(at.x * facing, at.y)


## His tells gather on the thorn.
func glints_in(_sheet: String, _anim: String) -> bool:
	return state in ["thrust_tell", "vault_tell"] and not is_staggered()


func glint_point(sheet: String, _anim: String, _frame: int) -> Vector2:
	var l := lance()
	var at: Vector2 = l[0] + (l[1] as Vector2) * (THORN + float(l[2]) - GLINT_IN)
	var s := Sheet.get_sheet(sheet)
	return (s.origin as Vector2) + at * float(s.density)


## The tell's light runs along the lance, from his fist to the thorn, never across his chest.
func sheen_path(sheet: String, anim: String, f: int) -> PackedVector2Array:
	var s := Sheet.get_sheet(sheet)
	return PackedVector2Array([(s.origin as Vector2) + (lance()[0] as Vector2) * float(s.density), glint_point(sheet, anim, f)])


## His blow is measured from the fist he is drawn with: a lean would carry it off its line.
func rears() -> bool:
	return false


## The plates that are gone, in the order they go: shoulders, arms, shins, skirt, chest.
func _paint_over(sheet: String, anim: String, frame: int) -> void:
	var rows: Variant = (PLATES_AT.data as Dictionary).get(anim)
	if rows == null:
		return
	var s := Sheet.get_sheet(sheet)
	var k := 1.0 / float(s.density)
	var from := Sheet.dest_rect(sheet).position
	for i in BARK - bark:
		var at: Variant = (rows as Array)[frame][i]
		if at != null:
			var size := Vector2(at[2], at[3])
			draw_texture_rect_region(PLATES_ART, Rect2(from + Vector2(at[4], at[5]) * k, size * k), Rect2(Vector2(at[0], at[1]), size))


func _draw() -> void:
	var now := pose()
	var white := flashing() or (state.ends_with("_tell") and not is_staggered() and telegraph_pulse())
	if state in ["rooted", "planted"] and not is_staggered():
		_draw_roots()
	var l := lance()
	if not l.is_empty():
		_draw_lance(l, white)
	draw_sheet(SHEET, now[0], now[1], white)


## The lance, turned at his fist and drawn before him: he holds it in his far hand.
func _draw_lance(l: Array, white: bool) -> void:
	var turned := Transform2D((l[1] as Vector2).angle() + PI * 0.5, l[0]) * Transform2D(0.0, Vector2(0.0, FOOT - float(l[2])))
	var s := Sheet.get_sheet(SHEET)
	var density := float(s.density)
	# In the cell the thorn's point is this far down, and what stands in the floor isn't drawn.
	var top := (s.origin as Vector2).y - (THORN + FOOT) * density
	var whole := Rect2(Vector2.ZERO, s.cell)
	if state == "planted":
		whole = Rect2(0.0, top + SUNK * density, whole.size.x, whole.size.y)
	var lit := Rect2(0.0, top - 4.0, whole.size.x, HEAD * density)
	if not dead:
		# Keyed off its ground as his body is (Enemy.draw_sheet).
		for k in range(key_steps(), 0, -1):
			for step: Vector2 in RIM_STEPS:
				draw_set_transform_matrix(_sheet_transform(step * float(k)) * turned)
				Sheet.draw_part(self, SHEET, "lance", 0, whole, Color(TELL_KEY, LIGHT_KEY_RIM), true)
	if white:
		var rim := HIT_RIM_COLOR if flashing() else TELL_TINT
		for step: Vector2 in RIM_STEPS:
			draw_set_transform_matrix(_sheet_transform(step) * turned)
			Sheet.draw_part(self, SHEET, "lance", 0, whole if flashing() else lit, rim, true)
	draw_set_transform_matrix(_sheet_transform(Vector2.ZERO) * turned)
	Sheet.draw_part(self, SHEET, "lance", 0, whole)
	if flashing():
		Sheet.draw_part(self, SHEET, "lance", 0, whole, Color(SOFT_TINT, 0.6), true)
	draw_set_transform(Vector2.ZERO)


## Rooted: his boots run out along the floor in roots.
func _draw_roots() -> void:
	var k := clampf(state_time / ROOT_TIME, 0.0, 1.0)
	var feet: Array = [-22.0, 30.0] if state == "rooted" else [-12.0, 26.0]
	for foot: float in feet:
		for i in 4:
			var way := -1.0 if i % 2 == 0 else 1.0
			var long := (17.0 if i < 2 else 10.0) * k
			var x := 0.0
			while x < long:
				var thick := roundf(lerpf(3.0, 1.0, x / 17.0) * 2.0) * 0.5
				var y := -thick + (1.0 if i < 2 else -1.5) * sin(x * 0.45 + foot + i)
				y = minf(roundf(y * 2.0) * 0.5, -thick + 1.0)
				var at := (foot + way * (4.0 + x)) * facing
				draw_rect(Rect2(at - 0.5, y - 0.5, 1.5, thick + 1.0), ROOT_LINE)
				draw_rect(Rect2(at - 0.5, y, 1.0, thick), ROOT)
				draw_rect(Rect2(at - 0.5, y, 1.0, 0.5), ROOT_LIGHT)
				x += 1.0
