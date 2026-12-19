class_name EvilCore
extends Enemy
## The Everbloom, phase 2: The Veins (design bible 8.9). The avatar is broken
## and the Everbloom's core, a vast crystal eye-flower rooted in the vault at the
## top of the shaft, fights for itself. No blade reaches it: it feeds through
## veins of light grown up the shaft (LightVein), and you climb, cutting them
## one by one, while it fires beams down at you. Each beam's line flickers for
## its tell first. Cut every vein and its light gutters out.
##
## Below half its light (phase 2) its tells are shorter (never under
## Enemy.MIN_TELEGRAPH), it fires more often, and every other volley is a pair
## of beams that fan out to either side of you. The Stillstone holds the core
## and its beams.

signal defeated

const DISPLAY_NAME := "The Everbloom"
const EPITHET := "Core of the Stillglass"
const PHASES := [0.5]
## Health each vein carries (the bar empties as they are cut).
const VEIN_HP := 10
const BEAM_TELL := 0.6
const BEAM_TELL_P2 := 0.45
const VOLLEY_GAP := 2.2
const VOLLEY_GAP_P2 := 1.6
## How far apart the two beams of a fanned volley strike (radians).
const FAN := 0.18
const INTRO_TIME := 1.6
const DYING_TIME := 2.0
const SIZE := Vector2(96, 48)

## Pass 753 (bible 12.37, as the veins in pass 545): the core was smooth shapes -
## two `draw_circle`s and seven flat polygons, in eight colours of its own, where
## everything around it is painted in whole world pixels on master palette ramps.
## The pass 738 grade called it "a horned box with a straight-line beam". It is
## painted now: seven faceted petals of black stillglass splayed from the vault, a
## fleshy bulb veined and lit from the upper left, and a crystal lens set in it. The
## body is baked once (`build_image`); the pupil, the heartbeat and the light
## gathering for a beam are stepped at `STEP_FPS` like hand-drawn frames.
const OUTLINE := Color("120f19")  # night-0
## The petals, black stillglass (crystal-0 to crystal-3). It is black glass, so the
## light on it is a lit edge, not a lit face: the top of the ramp is the ridge alone.
const GLASS: Array[Color] = [Color("190d1c"), Color("421e48"), Color("712b78"), Color("a736aa")]
## The bulb of flesh it hangs in: a cool shadow under the Evercrown's wine
## (crystal-0, then ember-0 to ember-3). Dark, as the shaft is.
const FLESH_TONES: Array[Color] = [Color("190d1c"), Color("1f0a11"), Color("501623"), Color("861d25"), Color("c02a20")]
## The lens and the light in it (sky-1 to sky-7).
const LENS: Array[Color] = [Color("1e3148"), Color("2b5278"), Color("3677aa"), Color("51a5cd"), Color("84cbd6"), Color("b5e3e1"), Color("e2f3ef")]
## Every tone above, for the palette test.
const TONES := [OUTLINE, GLASS[0], GLASS[1], GLASS[2], GLASS[3], FLESH_TONES[0], FLESH_TONES[1], FLESH_TONES[2], FLESH_TONES[3], FLESH_TONES[4], LENS[0], LENS[1], LENS[2], LENS[3], LENS[4], LENS[5], LENS[6]]

## The baked body's rectangle, in world pixels from the origin.
const IMG := Rect2i(-58, -28, 117, 66)
## Where the eye sits, and how wide its lens is.
const EYE := Vector2i(0, 10)
const LENS_R := 11
## Where on a ball the key light strikes hard enough for the hottest tone.
const SPECULAR := 0.985
## The key light, from the upper left and a little in front, so a round body is lit
## as a ball and not as a fan of wedges.
const KEY := Vector3(-0.50, -0.67, 0.55)
## The living light's frames per second.
const STEP_FPS := 10.0

static var _tex: ImageTexture
static var _tex_white: ImageTexture
var _step := -1

## The shaft's interior in pixels.
var arena := Rect2(16, 64, 608, 960)
var phase := 1
var veins: Array[LightVein] = []
var _volley := 0.0
var _volleys := 0
var _look := Vector2.DOWN


func _init() -> void:
	max_hp = VEIN_HP
	contact_damage = 0
	gold_min = 150
	gold_max = 200
	xp = 500
	body_size = SIZE
	body_centered = true
	uses_gravity = false
	launchable = false
	knockback = 0.0
	state = "dormant"


func _ready() -> void:
	super._ready()
	add_to_group("boss")
	collision_mask = 0


## Starts the fight (called by the arena once the player is inside).
func begin() -> void:
	veins.clear()
	for v in get_parent().get_children():
		if v is LightVein and not v.is_cut:
			veins.append(v)
			v.cut.connect(_on_vein_cut)
	max_hp = maxi(1, veins.size()) * VEIN_HP
	hp = max_hp
	set_state("intro")
	Sfx.play("roar", 0.0, -6.0)
	Feel.add_trauma(0.4)
	GameState.banner.emit(DISPLAY_NAME, EPITHET)


func health_fraction() -> float:
	return clampf(float(hp) / max_hp, 0.0, 1.0)


func veins_left() -> int:
	return veins.filter(func(v: LightVein) -> bool: return is_instance_valid(v) and not v.is_cut).size()


func tell() -> float:
	return maxf(Enemy.MIN_TELEGRAPH, BEAM_TELL_P2 if phase == 2 else BEAM_TELL)


## No blade reaches the core itself.
func _modify_damage(_damage: int, _dir: Vector2) -> int:
	return 0


func _on_blocked(_dir: Vector2) -> void:
	var d := Dust.new()
	d.setup("guard")
	get_parent().add_child(d)
	d.global_position = global_position + Vector2(0, SIZE.y * 0.5)
	Sfx.play("guard")
	turn_blade()


func stagger() -> void:
	pass


func launch() -> bool:
	return false


func _on_vein_cut() -> void:
	if dead or state == "dying":
		return
	hp = veins_left() * VEIN_HP
	_flash = 0.15
	Sfx.play("roar", 0.1, -8.0)
	Feel.add_trauma(0.3)
	if phase == 1 and health_fraction() <= PHASES[0]:
		phase = 2
	if hp <= 0:
		die()


func _physics_process(delta: float) -> void:
	if TimeStop.active():
		queue_redraw()
		return
	super._physics_process(delta)


func _think(delta: float) -> void:
	velocity = Vector2.ZERO
	var p := player()
	if p != null:
		_look = _look.lerp((p.body_rect().get_center() - global_position).normalized(), minf(1.0, delta * 4.0))
	match state:
		"dormant":
			pass
		"intro":
			if state_time >= INTRO_TIME:
				set_state("watch")
				_volley = VOLLEY_GAP * 0.5
		"watch":
			_volley -= delta
			if _volley <= 0.0:
				_fire()
				_volley = VOLLEY_GAP_P2 if phase == 2 else VOLLEY_GAP


## A volley: one beam at you, or in the second phase every other volley, two
## fanned to either side of you (stand still between them).
func _fire() -> void:
	var p := player()
	if p == null or p.dead:
		return
	_volleys += 1
	var at := (p.body_rect().get_center() - eye()).normalized()
	var dirs: Array[Vector2] = [at]
	if phase == 2 and _volleys % 2 == 0:
		dirs = [at.rotated(-FAN), at.rotated(FAN)]
	for d in dirs:
		var b := CoreBeam.new()
		b.direction = d
		b.tell = tell()
		get_parent().add_child(b)
		b.global_position = eye()
	Sfx.play("zap", 0.1, -4.0)


## Where the beams come from: the eye at the heart of the flower.
func eye() -> Vector2:
	return global_position + Vector2(0, SIZE.y * 0.2)


func die() -> void:
	if state == "dying":
		return
	set_state("dying")
	dead = true
	collision_layer = 0
	for b in get_parent().get_children():
		if b is CoreBeam:
			b.queue_free()
	Feel.boss_kill(1.2)
	Feel.add_trauma(0.9)
	Sfx.play("roar", 0.0, 3.0)


func _process(delta: float) -> void:
	if state != "dying":
		return
	state_time += delta
	queue_redraw()
	if int(state_time * 10.0) % 3 == 0:
		var d := Dust.new()
		d.setup("debris")
		get_parent().add_child(d)
		d.global_position = global_position + Vector2(randf_range(-40, 40), randf_range(-16, 20))
	if state_time >= DYING_TIME:
		state = "dead"
		defeated.emit()
		# It is not destroyed, only starved: phase 3 waits for it at the heart.
		dead = true
		visible = false
		queue_free()


## The seven petals, splayed from the vault: [outline polygon, base, tip].
static func petals() -> Array:
	var out := []
	for i in 7:
		var a := PI * (0.1 + 0.8 * i / 6.0)
		var dir := Vector2(cos(a), sin(a) * 0.6)
		var base := dir * 20.0
		# The ones that hang straight down are a little shorter, so the crown splays
		# wide from the vault instead of trailing a spike under the eye.
		var tip := dir * (54.0 + (6.0 if i % 2 else 0.0)) * (1.0 - 0.12 * sin(a))
		var side := dir.orthogonal() * 8.0
		out.append([PackedVector2Array([base + side, tip, base - side]), base, tip])
	return out


static func _inside(poly: PackedVector2Array, q: Vector2) -> bool:
	var inside := false
	var n := poly.size()
	for i in n:
		var a := poly[i]
		var b := poly[(i + 1) % n]
		if (a.y > q.y) != (b.y > q.y) and q.x < a.x + (q.y - a.y) / (b.y - a.y) * (b.x - a.x):
			inside = not inside
	return inside


## The stillglass tone of a cell of a petal: a lit face, a front face and a shaded
## face along its ridge, each a step lighter out toward the tip.
static func petal_tone(petal: Array, q: Vector2) -> int:
	var base: Vector2 = petal[1]
	var tip: Vector2 = petal[2]
	var axis := (tip - base).normalized()
	var side := axis.x * (q.y - base.y) - axis.y * (q.x - base.x)
	var along := clampf((q - base).dot(axis) / maxf(1.0, (tip - base).length()), 0.0, 1.0)
	# Which face: the one the key light falls on is lit, the other shaded.
	var lit := axis.orthogonal().dot(Vector2(KEY.x, KEY.y)) > 0.0
	# Black glass: the body of the petal stays deep, and only the ridge and the lit
	# edge catch the key light, a step brighter out toward the tip.
	var tone := 0
	if absf(side) < 1.5 or ((side > 0.0) == lit and absf(side) > 4.0):
		tone = 1
	if along > 0.55 and tone > 0:
		tone += 1
	if along > 0.85 and absf(side) < 2.5:
		tone += 1
	return clampi(tone, 0, 3)


## The bulb of flesh, lit from the upper left: its radius, and a cell's tone.
static func bulb_tone(q: Vector2) -> int:
	var lum := _ball(q, 22.0)
	# Steeply weighted, so most of the bulb stays in the dark wine of the shaft and
	# only the shoulder the key light falls on lifts out of it.
	# Four even bands of wine over the ball, and the hottest tone kept for the few
	# pixels of specular on its shoulder: the shaft is dark and the core is in it.
	var tone := clampi(int(floorf(pow(lum, 1.9) * 4.0)), 0, 3)
	if lum > SPECULAR:
		tone = 4
	# The veins across it run a step darker.
	if absf(sin(q.x * 0.22 + q.y * 0.1)) > 0.93 and q.length() < 19.0:
		tone -= 1
	return clampi(tone, 0, 4)


## The lens of the eye, a crystal sphere lit from the upper left.
static func lens_tone(q: Vector2) -> int:
	# The lens keeps to the lower five of its ramp; the top two are the glint, baked
	# on by hand, so the eye does not read as a ball of white.
	return clampi(int(floorf(pow(_ball(q, float(LENS_R)), 1.9) * 5.0)), 0, 4)


## How much of the key light falls on a cell of a ball of radius `r`: the surface
## normal taken in three dimensions, so the light reads as a ball and not as a fan
## of flat wedges out of the centre.
static func _ball(q: Vector2, r: float) -> float:
	var d := minf(q.length() / r, 1.0)
	var n := Vector3(q.x / r, q.y / r, sqrt(maxf(0.0, 1.0 - d * d)))
	return clampf(n.dot(KEY.normalized()) * 0.5 + 0.5, 0.0, 1.0)


## The whole body baked into an image: petals, bulb, lens and the outline round
## them all. The pupil and the living light are drawn over it.
static func build_image() -> Image:
	var img := Image.create_empty(IMG.size.x, IMG.size.y, false, Image.FORMAT_RGBA8)
	var put := func(c: Vector2i, col: Color) -> void:
		var d := c - IMG.position
		if d.x >= 0 and d.y >= 0 and d.x < IMG.size.x and d.y < IMG.size.y:
			img.set_pixelv(d, col)
	for petal: Array in petals():
		var poly: PackedVector2Array = petal[0]
		# Each petal is scanned inside its own bounds, not the whole rectangle: the
		# bake runs while the shaft loads, and seven full sweeps of it cost tens of
		# milliseconds against the room budget (pass 746).
		var box := Rect2(poly[0], Vector2.ZERO)
		for v: Vector2 in poly:
			box = box.expand(v)
		for y in range(floori(box.position.y), ceili(box.end.y) + 1):
			for x in range(floori(box.position.x), ceili(box.end.x) + 1):
				var q := Vector2(x + 0.5, y + 0.5)
				if _inside(poly, q):
					put.call(Vector2i(x, y), GLASS[petal_tone(petal, q)])
	for y in range(-23, 24):
		for x in range(-23, 24):
			var q := Vector2(x + 0.5, y + 0.5)
			if q.length() <= 22.0:
				put.call(Vector2i(x, y), FLESH_TONES[bulb_tone(q)])
	for y in range(-LENS_R - 1, LENS_R + 2):
		for x in range(-LENS_R - 1, LENS_R + 2):
			var q := Vector2(x + 0.5, y + 0.5)
			if q.length() <= float(LENS_R):
				put.call(EYE + Vector2i(x, y), LENS[lens_tone(q)])
	# The lens is set into the flesh: a socket rings it.
	for y in range(-LENS_R - 2, LENS_R + 3):
		for x in range(-LENS_R - 2, LENS_R + 3):
			var q := Vector2(x + 0.5, y + 0.5)
			if q.length() > float(LENS_R) and q.length() <= LENS_R + 1.6:
				put.call(EYE + Vector2i(x, y), OUTLINE)
	# A glint on the lit shoulder of the bulb and of the lens.
	for c: Vector2i in [Vector2i(-13, -14), Vector2i(-11, -16)]:
		put.call(c, FLESH_TONES[4])
	for c: Vector2i in [Vector2i(-6, -6), Vector2i(-5, -7)]:
		put.call(EYE + c, LENS[6])
	# Close every shape in the outline.
	var filled := {}
	for y in IMG.size.y:
		for x in IMG.size.x:
			if img.get_pixel(x, y).a > 0.0:
				filled[Vector2i(x, y)] = true
	for c: Vector2i in filled:
		for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var e := c + d
			if not filled.has(e) and e.x >= 0 and e.y >= 0 and e.x < IMG.size.x and e.y < IMG.size.y:
				img.set_pixelv(e, OUTLINE)
	return img


## The same body in one near-white tone, for the frame a cut vein flashes it.
static func build_white(from: Image = null) -> Image:
	var img := from.duplicate() as Image if from != null else build_image()
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.0:
				img.set_pixel(x, y, LENS[6])
	return img


## The pupil, in whole pixels, where it looks: a dark well with an ember iris.
static func pupil_cells(look: Vector2) -> Array:
	var out := []
	var at := Vector2i(roundi(look.x * 4.0), roundi(look.y * 4.0)) + EYE
	for y in range(-6, 7):
		for x in range(-6, 7):
			var d := Vector2(x, y).length()
			if d <= 6.0:
				out.append([at + Vector2i(x, y), LENS[0] if d > 3.0 else FLESH_TONES[4]])
	return out


## The heartbeat: a ring of light runs out over the bulb and dies at its rim, in
## the flesh's own tones, stepped like a hand-drawn frame.
static func beat_cells(step: int) -> Array:
	var out := []
	var r := 6.0 + posmod(step, 12) * 1.4
	if r > 21.0:
		return out
	for y in range(-23, 24):
		for x in range(-23, 24):
			var q := Vector2(x + 0.5, y + 0.5)
			var d := q.length()
			if d > 22.0 or absf(d - r) > 1.5:
				continue
			# It runs in the flesh, not across the lens set in it.
			if (q - Vector2(EYE)).length() <= LENS_R + 2.0:
				continue
			out.append([Vector2i(x, y), FLESH_TONES[clampi(bulb_tone(q) + 1, 0, 4)]])
	return out


## The light gathering in the lens while a beam is aimed, stepped: a bright core
## that swells and falls back.
static func gather_cells(step: int, look: Vector2) -> Array:
	var out := []
	var at := Vector2i(roundi(look.x * 4.0), roundi(look.y * 4.0)) + EYE
	var r := 4.0 + posmod(step, 3)
	for y in range(-7, 8):
		for x in range(-7, 8):
			var d := Vector2(x, y).length()
			if d <= r and d > r - 1.5:
				out.append([at + Vector2i(x, y), LENS[6] if posmod(step, 3) == 0 else LENS[5]])
	return out


func _px(c: Vector2i, col: Color) -> void:
	draw_rect(Rect2(c.x, c.y, 1, 1), col)


func _draw() -> void:
	if _tex == null:
		var img := build_image()
		_tex = ImageTexture.create_from_image(img)
		_tex_white = ImageTexture.create_from_image(build_white(img))
	var t := state_time
	var dim := 1.0
	var white := flashing()
	if state == "dying":
		dim = maxf(0.0, 1.0 - t / DYING_TIME)
		white = int(t * 12.0) % 2 == 0 and t < 0.6
	if white:
		draw_texture(_tex_white, Vector2(IMG.position))
		return
	var step := int(Time.get_ticks_msec() / 1000.0 * STEP_FPS)
	draw_texture(_tex, Vector2(IMG.position), Color(1, 1, 1, dim))
	for b: Array in beat_cells(step):
		_px(b[0], Color(b[1], dim))
	var aiming := false
	for b in get_parent().get_children():
		if b is CoreBeam and not b.firing():
			aiming = true
	if aiming and state != "dying":
		for c: Array in gather_cells(step, _look):
			_px(c[0], c[1])
	for c: Array in pupil_cells(_look):
		_px(c[0], Color(c[1] if state != "dying" else OUTLINE, dim))
