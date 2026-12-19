class_name EvilAvatar
extends Enemy
## The Everbloom, phase 1: The Throne (design bible 8.9). The stillglass wears a
## body of armor grown from its own black crystal and comes down off its throne
## to duel you with a crystal greatsword. A standard boss, and the first of the
## Everbloom's three arenas.
##
## It stalks you and picks from four attacks:
## - Cleave (close): the greatsword goes up overhead (tell), then comes down
##   in a wide arc in front of it. Parryable; a parry staggers it, open. It is not
##   swung at a hero who has no floor behind him to step back onto: with his back to
##   stone the avatar heaves off to arm's length and the lunge is its blow there
##   (pass 752), since the step back has no room and in the second phase the swing
##   that comes back catches a jump as it lands.
## - Lunge (middle): it sinks into a crouch, blade back (tell), then drives
##   across the floor point first. Parryable. The drive is measured as it crouches, so
##   the point ends just past where the hero stood, and the ground it will cover is
##   marked from the tell's first frame (pass 735). It drives and recovers with its body
##   low and its point out, so a hero who jumps it and comes down on it is not charged.
## - Pull (any range): it plants the blade and raises a glowing palm (tell);
##   the Everbloom's wrong gravity drags you toward it for PULL_TIME, then bursts
##   out from it in a ring. Run or dash against the pull. Unparryable.
## - Rain (far, or whenever you stand over the blade's reach): it lifts the blade
##   to the vault (tell) and spikes of crystal erupt in a line from it to two
##   spikes past you, over whatever you stand on (the floor, a plank, the dais),
##   the whole line marked on the ground as it is cast (pass 717).
## Its crystal plate halves blows from the front; strike it from behind, from
## above, or while it reels from a parry. Below half health (phase 2) its tells
## are shorter (never under Enemy.MIN_TELEGRAPH), a cleave comes back for a
## second swing, and its pull is stronger.

signal defeated

const DISPLAY_NAME := "The Everbloom"
const EPITHET := "The Bud on the Throne"
const MAX_HP := 360
const PHASES := [0.5]
const WALK_SPEED := 50.0
const WALK_TIME := 0.8
const CLEAVE_RANGE := 72.0
const RAIN_RANGE := 170.0
const CLEAVE_TELL := 0.55
const LUNGE_TELL := 0.5
const PULL_TELL := 0.6
const RAIN_TELL := 0.6
## Phase 2 tells are this fraction as long.
const FAST := 0.75
const CLEAVE_DAMAGE := 20
const CLEAVE_SIZE := Vector2(76, 64)
const LUNGE_DAMAGE := 18
const LUNGE_SPEED := 260.0
## The longest the drive may last, whatever it measured.
const LUNGE_TIME := 0.6
const LUNGE_SIZE := Vector2(44, 20)
## How far ahead of its centre the point bites (the lunge rect's far edge).
const LUNGE_POINT := LUNGE_SIZE.x + 4.0
## Where the drive stops: this far short of where the hero stood, so the point stands
## LUNGE_POINT - LUNGE_END_GAP px past him (pass 735).
const LUNGE_END_GAP := 28.0
## The shortest and longest it will drive, whatever the gap.
const LUNGE_RUN_MIN := 60.0
const LUNGE_RUN_MAX := 150.0
## The near end of the drive's mark: the point bites from its own body's edge out.
const LUNGE_NEAR := 12.0
## A mark is drawn over the hall's floor, under the hero.
const MARK_LAYER := 5
const PULL_TIME := 1.2
const PULL_SPEED := 70.0
const PULL_SPEED_P2 := 95.0
const BURST_RADIUS := 52.0
const BURST_DAMAGE := 14
## The fewest spikes in a line. It runs on to SPIKES_PAST spikes past the hero (pass 717).
const SPIKES := 6
const SPIKES_PAST := 2
const SPIKES_MAX := 26
## Where the line starts, from its feet.
const SPIKE_START := 36.0
## A hero nearer than this (overhead, or right against it) has the line laid about him.
const SPIKE_NEAR := SPIKE_START + SPIKE_GAP
## How high a spike's ground may step up along the line (the dais is 48 px).
const SPIKE_CLIMB := 64.0
## A hero whose ground is this far above its own stands over the greatsword: the
## lunge passes under him and the cleave is swung at air (pass 717).
const BLADE_REACH_UP := 40.0
## The floor a hero needs behind him, away from the avatar, for the cleave's one answer -
## a step back out of the arc - to be played. Inside it he is `cornered` (pass 752).
const CORNER_ROOM := 48.0
## How near it stands to a cornered hero: past the greatsword's reach, where the blow it
## has is the lunge, which a jump answers in both phases.
const KEEP_OFF := CLEAVE_RANGE + 16.0
## How close it walks in otherwise.
const CLOSE_IN := 30.0
## What its touch costs, when it costs anything (harmless_to_touch).
const TOUCH := 16
const SPIKE_GAP := 26.0
const SPIKE_STEP := 0.09
const STRIKE_TIME := 0.18
const RECOVER := 0.7
const STAGGER := 1.2
const ARMOR := 0.5
const INTRO_TIME := 1.6
const DYING_TIME := 1.6
## The drawing is laid out small and drawn this much larger.
const SCALE := 1.3

const OUTLINE := Color("0c0812")
## Its plate's planes are mid tones (style guide: luma 0.2 to 0.4), so the hall's light
## lifts them; painted near black, as it was until pass 756, it stood as a smudge.
const PLATE := Color("4a3c78")
const PLATE_LIGHT := Color("7a6cb0")
const PLATE_DARK := Color("281c44")
## The far leg, a step back in shade.
const PLATE_FAR := Color("34285a")
## The cold light of its own crystal down its leading edge.
const RIM := Color("9be8ee")
const CRYSTAL := Color("4ae0d8")
const CRYSTAL_DARK := Color("2aa0a4")
const CRYSTAL_LIGHT := Color("b8fff4")
const VEIN := Color("d03050")
const CAPE := Color("4a0e24")
const CAPE_DARK := Color("2a0614")
const BLADE := Color("1a1428")
const EYE := Color("e8fffc")

## The hall's interior in pixels (walls and ceiling outside it).
var arena := Rect2(16, 64, 928, 256)
var phase := 1
var _last := ""
var _since_pull := 0
var _second := false
var _struck := false
var _burst_t := -1.0
var _marks: Node2D
## The drive measured as it crouches: how far it carries, and from where.
var lunge_run := 0.0
var _lunge_x0 := 0.0
var _lunge_bar := Rect2()
## While it lies low behind its point: the drive and the recover that follows it.
var _low := 0.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	max_hp = MAX_HP
	contact_damage = TOUCH
	gold_min = 120
	gold_max = 160
	xp = 400
	body_size = Vector2(30, 66)
	knockback = 0.0
	launchable = false
	state = "dormant"
	_rng.seed = 1987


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
	Feel.add_trauma(0.4)
	GameState.banner.emit(DISPLAY_NAME, EPITHET)


func health_fraction() -> float:
	return clampf(float(hp) / max_hp, 0.0, 1.0)


func floor_y() -> float:
	return arena.end.y


func tell(base: float) -> float:
	return maxf(Enemy.MIN_TELEGRAPH, base * (FAST if phase == 2 else 1.0))


## Its opening (Enemy.punishable): reeling from a parry.
func punishable() -> bool:
	return open()


## Reeling from a parry, or spent after its burst (pass 314), so a hero with no
## shield (the Rune Dagger in hand, or a two-hander) has an opening too.
func open() -> bool:
	return state in ["staggered", "burst"]


## Reeling or spent it is the fight's opening, and a hero who runs right in to it
## and stays to the end of it is not charged for standing there (pass 717). It is free
## to touch through the drive and the recover after it too (pass 735): the fight's
## answer to the lunge is a jump, and at close range the jump comes down on it.
func harmless_to_touch() -> bool:
	return open() or _low > 0.0


func _physics_process(delta: float) -> void:
	if _low > 0.0:
		_low = maxf(0.0, _low - delta)
	contact_damage = 0 if harmless_to_touch() else TOUCH
	super._physics_process(delta)
	if _marks != null:
		_marks.queue_redraw()


func set_state(s: String) -> void:
	if s == "lunge_tell":
		# Measured as it crouches, so the mark is up from the tell's first frame.
		_measure_lunge()
	if s == "lunge":
		_lunge_x0 = global_position.x
		# Low behind its point for the whole drive and the recover that follows it.
		_low = lunge_run / LUNGE_SPEED + RECOVER + 0.1
	elif s != "recover":
		_low = 0.0
	super.set_state(s)
	# Set with the state, so the frame a parry opens it is free too.
	contact_damage = 0 if harmless_to_touch() else TOUCH


func _modify_damage(damage: int, dir: Vector2) -> int:
	if state in ["dormant", "intro", "dying"]:
		return 0
	# The plate covers its front; its back, its crown and a reeling guard are bare.
	if open() or dir.y > 0.0 or (dir.x != 0.0 and signf(dir.x) == float(facing)):
		return damage
	return maxi(1, roundi(damage * ARMOR))


func take_hit(damage: int, dir: Vector2) -> void:
	super.take_hit(damage, dir)
	# A boss shrugs off hitstun: blows never interrupt its attacks.
	_hitstun = 0.0
	if not dead and phase == 1 and health_fraction() <= PHASES[0]:
		phase = 2
		Sfx.play("roar", 0.0, -2.0)
		Feel.add_trauma(0.4)


func _on_blocked(_dir: Vector2) -> void:
	pass


## A parried swing leaves it reeling, open to every blow.
func stagger() -> void:
	if dead or state in ["dormant", "intro", "dying"]:
		return
	set_state("staggered")
	_flash = 0.1
	velocity.x = -facing * 60.0


func _think(delta: float) -> void:
	velocity.x = 0.0
	match state:
		"dormant":
			pass
		"intro":
			if state_time >= INTRO_TIME:
				set_state("walk")
		"walk":
			face_player()
			var dx := _player_dx()
			# It does not stand over a hero with his back to stone: the blade's answer is
			# a step back, so it heaves off to arm's length instead (pass 752).
			var keep := KEEP_OFF if cornered() else CLOSE_IN
			if absf(dx) > keep:
				velocity.x = signf(dx) * WALK_SPEED
			elif absf(dx) < keep - 8.0:
				velocity.x = -signf(dx) * WALK_SPEED
			if state_time >= WALK_TIME:
				_choose(absf(dx))
		"cleave_tell":
			if state_time >= tell(CLEAVE_TELL):
				set_state("cleave")
				_struck = false
				Sfx.play("heavy", 0.05, 0.0)
		"cleave":
			if not _struck:
				_struck = true
				hit_player_in_rect(cleave_rect(), CLEAVE_DAMAGE)
				Feel.add_trauma(0.3)
				_dust(Vector2(facing * 34.0, 0), "debris")
			if state_time >= STRIKE_TIME:
				if phase == 2 and not _second and not cornered():
					# In the second phase the blade comes back for another swing - unless he
					# now stands with his back to stone, where the first was his last (pass 752).
					_second = true
					face_player()
					set_state("cleave_tell")
					Sfx.play("tell_blade", 0.05, -2.0)
				else:
					_second = false
					set_state("recover")
		"lunge_tell":
			if state_time >= tell(LUNGE_TELL):
				set_state("lunge")
				_struck = false
				Sfx.play("dash", 0.05, 0.0)
		"lunge":
			velocity.x = facing * LUNGE_SPEED
			if not _struck and hit_player_in_rect(lunge_rect(), LUNGE_DAMAGE) != "":
				_struck = true
			if int(state_time * 14.0) % 2 == 0:
				_dust(Vector2(-facing * 10.0, 0), "run")
			var carried := absf(global_position.x - _lunge_x0)
			if carried >= lunge_run or state_time >= LUNGE_TIME or (is_on_wall() and state_time > 0.05):
				set_state("recover")
		"pull_tell":
			if state_time >= tell(PULL_TELL):
				set_state("pull")
				Sfx.play("swell", 0.0, 0.0)
		"pull":
			var p := player()
			if p != null and not p.dead:
				var dx := global_position.x - p.global_position.x
				if absf(dx) > 20.0:
					p.pull = Vector2(signf(dx) * (PULL_SPEED_P2 if phase == 2 else PULL_SPEED), 0)
			if state_time >= PULL_TIME:
				_burst()
		"rain_tell":
			if state_time >= tell(RAIN_TELL):
				_rain()
		"recover", "rain":
			if state_time >= RECOVER:
				set_state("walk")
		"burst":
			if state_time >= RECOVER:
				set_state("walk")
		"staggered":
			if state_time >= STAGGER:
				set_state("walk")
		_:
			set_state("walk")
	if _burst_t >= 0.0:
		_burst_t += delta
		if _burst_t > 0.3:
			_burst_t = -1.0


func _choose(dist: float) -> void:
	var pick := "lunge"
	if dist <= CLEAVE_RANGE:
		pick = "cleave"
	elif dist >= RAIN_RANGE:
		pick = "rain"
	# A hero on a plank or the dais stands over the blade: it does not swing at air.
	var over := over_the_blade()
	if over:
		pick = "rain"
	# Nor does it swing it at a hero who cannot step back out of the arc (pass 752): at that
	# range its blow is the lunge, which a jump answers, and the ground says where it stops.
	elif pick == "cleave" and cornered():
		pick = "lunge"
	if _since_pull >= 3 or (pick == _last and pick != "cleave" and not over):
		pick = "pull"
	_last = pick
	_since_pull = 0 if pick == "pull" else _since_pull + 1
	face_player()
	set_state(pick + "_tell")
	# Heard as it starts (bible 13.3): the blade drawn back, or the spell gathering.
	Sfx.play("tell_blade" if pick in ["cleave", "lunge"] else "tell_charge", 0.05, -2.0)


## The drive, measured as it crouches (pass 735): it carries the point LUNGE_POINT -
## LUNGE_END_GAP px past where the hero stands, within LUNGE_RUN_MIN and LUNGE_RUN_MAX,
## and stops at the hall's wall. It is not followed after that: a hero who leaves is
## driven at where he stood, as Thane Vorrund's leap and the Likeness's heavy are.
func _measure_lunge() -> void:
	var dir := float(facing)
	var want := LUNGE_RUN_MAX
	var p := player()
	if p != null and not p.dead:
		want = absf(p.global_position.x - global_position.x) - LUNGE_END_GAP
	lunge_run = clampf(want, LUNGE_RUN_MIN, LUNGE_RUN_MAX)
	# It stops at the wall rather than driving into it.
	var wall := arena.end.x - 10.0 if dir > 0 else arena.position.x + 10.0
	lunge_run = clampf(absf(wall - global_position.x), 0.0, lunge_run)
	var g := ground_under(global_position.x, global_position.y)
	var reach := lunge_run + LUNGE_POINT
	var x0 := global_position.x + (LUNGE_NEAR if dir > 0 else -reach)
	_lunge_bar = Rect2(x0, g, reach - LUNGE_NEAR, 4.0)


## The ground the drive will cover, from the tell's first frame and through the drive
## itself. Empty at any other time.
func lunge_mark() -> Rect2:
	return _lunge_bar if state in ["lunge_tell", "lunge"] else Rect2()


## That mark: a bar of its own crystal light on a dark bed, a post standing where the
## point stops, and while it crouches a line of beads running from the drawn-back blade
## out to that post, so the floor says how far the drive carries before it comes.
func _draw_marks() -> void:
	var m := lunge_mark()
	if m.size.x <= 0.0:
		return
	var cv := _marks
	var k := clampf(state_time / tell(LUNGE_TELL), 0.0, 1.0) if state == "lunge_tell" else 1.0
	var c := Color(CRYSTAL_LIGHT if state == "lunge" or telegraph_pulse() else CRYSTAL, 0.7 + 0.3 * k)
	var o := m.position - global_position
	cv.draw_rect(Rect2(o.x - 1.0, o.y - 4.0, m.size.x + 2.0, 4.0), Color(0, 0, 0, 0.5 + 0.3 * k))
	cv.draw_rect(Rect2(o.x, o.y - 3.0, m.size.x, 3.0), c)
	var post := o.x + m.size.x - 2.0 if facing > 0 else o.x
	cv.draw_rect(Rect2(post - 1.0, o.y - 9.0, 4.0, 9.0), Color(0, 0, 0, 0.5 + 0.3 * k))
	cv.draw_rect(Rect2(post, o.y - 8.0, 2.0, 8.0), Color(c, 1.0))
	if state != "lunge_tell":
		return
	var top := Vector2(-facing * 10.0, -body_size.y * 0.55)
	var bottom := Vector2(post + 1.0, o.y - 10.0)
	var n := maxi(1, int(top.distance_to(bottom) / 12.0))
	var run := fposmod(state_time * 5.0, 1.0)
	for i in n:
		var at := top.lerp(bottom, (i + run) / n).round()
		cv.draw_rect(Rect2(at.x - 2.0, at.y - 2.0, 5.0, 5.0), Color(0, 0, 0, 0.45 + 0.25 * k))
		cv.draw_rect(Rect2(at.x - 1.0, at.y - 1.0, 3.0, 3.0), Color(c, 0.85))


func cleave_rect() -> Rect2:
	var x0 := global_position.x + (facing * 2.0 if facing > 0 else -CLEAVE_SIZE.x - 2.0)
	return Rect2(x0, global_position.y - CLEAVE_SIZE.y, CLEAVE_SIZE.x, CLEAVE_SIZE.y)


func lunge_rect() -> Rect2:
	var x0 := global_position.x + (facing * 4.0 if facing > 0 else -LUNGE_SIZE.x - 4.0)
	return Rect2(x0, global_position.y - 44.0, LUNGE_SIZE.x, LUNGE_SIZE.y)


func _burst() -> void:
	set_state("burst")
	_burst_t = 0.0
	Sfx.play("break", 0.0, 2.0)
	Feel.add_trauma(0.4)
	var p := player()
	if p != null and not p.dead:
		var r := p.body_rect()
		var c := center()
		var nearest := Vector2(clampf(c.x, r.position.x, r.end.x), clampf(c.y, r.position.y, r.end.y))
		if nearest.distance_to(c) <= BURST_RADIUS:
			p.receive_attack(BURST_DAMAGE, self, false)


func _rain() -> void:
	face_player()
	set_state("rain")
	Sfx.play("crackle", 0.05, 0.0)
	var spots := rain_spots()
	for i in spots.size():
		var s := CrystalSpike.new()
		s.delay = i * SPIKE_STEP
		s.marked = true
		get_parent().add_child(s)
		s.global_position = spots[i]


## True while the hero's ground is over the greatsword's reach (a plank, the dais).
func over_the_blade() -> bool:
	var p := player()
	if p == null or p.dead:
		return false
	return ground_under(p.global_position.x, p.global_position.y) < global_position.y - BLADE_REACH_UP


## The open floor behind the hero - away from the avatar, at the height of his own body -
## before stone or the sealed hall's edge: the room the cleave's answer has (pass 752).
## Measured no further than CORNER_ROOM, which is all the answer needs. The hall's west
## end is a sealed doorway rather than stone, so the arena's own edge counts as the wall
## it is while the fight lasts.
func room_behind() -> float:
	var p := player()
	if p == null or p.dead:
		return CORNER_ROOM
	var away := signf(p.global_position.x - global_position.x)
	if away == 0.0:
		away = -float(facing)
	var r := p.body_rect()
	var edge := r.end.x if away > 0.0 else r.position.x
	var seal := (arena.end.x - edge) if away > 0.0 else (edge - arena.position.x)
	var d := 0.0
	var room := get_parent() as Room
	while d < CORNER_ROOM:
		if d >= seal:
			return d
		if room != null and room.is_solid_at(Vector2(edge + away * (d + 2.0), p.global_position.y - 8.0)):
			return d
		d += 4.0
	return CORNER_ROOM


## True while the hero has his back to stone, with no room for the step back the cleave
## asks of him. The avatar does not swing the blade at him there.
func cornered() -> bool:
	return room_behind() < CORNER_ROOM


## The top of the first ground at or under `from_y` at `x`: a plank, the dais or the floor.
func ground_under(x: float, from_y: float) -> float:
	var room := get_parent() as Room
	if room == null:
		return floor_y()
	var y := (floorf((from_y - 2.0) / Room.TILE) + 1.0) * Room.TILE
	while y < floor_y():
		var at := Vector2(x, y + 4.0)
		if room.is_solid_at(at) or room.is_one_way_at(at):
			return y
		y += Room.TILE
	return floor_y()


## Where the rain's spikes rise, in the order they rise (pass 717): from SPIKE_START
## out to SPIKES_PAST spikes past the hero along the floor and up onto the dais, and
## about the hero from the first ground at or under his feet (the plank he stands
## on), ending at a wall. A hero
## overhead or right against it has the line laid about him.
func rain_spots() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var p := player()
	var dir := float(facing)
	var level := floor_y()
	var dist := RAIN_RANGE
	var x0 := global_position.x + dir * SPIKE_START
	var n := SPIKES
	if p != null and not p.dead:
		level = p.global_position.y
		dist = absf(p.global_position.x - global_position.x)
		if dist < SPIKE_NEAR:
			x0 = p.global_position.x - dir * SPIKE_GAP * 2.0
			n = 5
		else:
			n = clampi(ceili((dist - SPIKE_START) / SPIKE_GAP) + 1 + SPIKES_PAST, SPIKES, SPIKES_MAX)
	var room := get_parent() as Room
	for i in n:
		var x := x0 + dir * i * SPIKE_GAP
		if x < arena.position.x + 8.0 or x > arena.end.x - 8.0:
			if out.is_empty():
				continue
			break
		# About the hero the spikes rise from what he stands on; elsewhere, from the floor.
		var near := p != null and absf(x - p.global_position.x) <= SPIKE_GAP * 2.5
		var y := ground_under(x, level if near else floor_y())
		var walled := false
		while room != null and room.is_solid_at(Vector2(x, y - 6.0)):
			y -= Room.TILE
			if y < level - SPIKE_CLIMB:
				walled = true
				break
		if walled:
			break
		out.append(Vector2(x, y))
	return out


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
	set_state("dying")
	dead = true
	collision_layer = 0
	velocity = Vector2.ZERO
	Feel.boss_kill(1.2)
	Feel.add_trauma(0.9)
	Sfx.play("roar", 0.0, 4.0)


func _process(delta: float) -> void:
	if state != "dying":
		return
	state_time += delta
	if int(state_time * 10.0) % 3 == 0:
		_dust(Vector2(_rng.randf_range(-14, 14), _rng.randf_range(-50, -6)), "debris")
	queue_redraw()
	if state_time >= DYING_TIME:
		state = "dead"
		defeated.emit()
		super.die()


# --- Drawing ------------------------------------------------------------------
# Code-drawn at 2x: the origin is at its feet, x mirrored by facing. It stands side on
# (style guide, Facing): a far leg, shoulder and horn in shade behind the near ones, the
# planes in a mid tone the hall's light can lift, and a cold rim down its leading edge.

func _draw() -> void:
	var white := flashing() or (state.ends_with("_tell") and telegraph_pulse())
	var f := float(facing)
	var jitter := 0.0
	if state == "dying":
		jitter = roundf(randf_range(-2.0, 2.0))
		white = int(state_time * 12.0) % 2 == 0
	draw_set_transform(Vector2(jitter, 0), 0.0, Vector2(f * SCALE, SCALE))
	var crouch := 6.0 if state in ["lunge_tell", "lunge"] else 0.0
	var reel := -4.0 if state == "staggered" else 0.0
	var plate := Color.WHITE if white else PLATE
	var light := Color.WHITE if white else PLATE_LIGHT
	var dark := Color("d8d0e8") if white else PLATE_DARK
	var far := Color("d8d0e8") if white else PLATE_FAR
	var rim := Color.WHITE if white else RIM
	var glass := Color.WHITE if white else CRYSTAL
	var glass_light := Color.WHITE if white else CRYSTAL_LIGHT
	var glass_dark := Color("d8d0e8") if white else CRYSTAL_DARK
	var ty := -46.0 + crouch + reel * 0.25
	var hy := ty - 14.0
	# The cape behind, torn into points and stirring, a lit fold down it.
	var stir := sin(state_time * 4.0) * 2.0
	var cape := PackedVector2Array([Vector2(-6, -46 + crouch), Vector2(-17 + stir, -5), Vector2(-13, 0), Vector2(-9 + stir, -7), Vector2(-5, 0), Vector2(1, -40 + crouch)])
	draw_colored_polygon(cape, CAPE_DARK if not white else Color.WHITE)
	if not white:
		draw_colored_polygon(PackedVector2Array([Vector2(-5, -43 + crouch), Vector2(-12 + stir * 0.5, -13), Vector2(-9 + stir * 0.5, -11), Vector2(-2, -40 + crouch)]), CAPE)
	# The far horn, in shade.
	draw_colored_polygon(PackedVector2Array([Vector2(-4.0, hy + 1.0), Vector2(-9.0, hy - 11.0), Vector2(-1.0, hy + 2.0)]), glass)
	# Legs: the far one behind and darker, the near one leading; they stride as it walks.
	var stride := stride()
	var spread := 2.0 if crouch > 0.0 else 0.0
	var top := -22.0 + crouch * 0.5
	_draw_leg(-5.0 - spread - stride, top, far, plate if not white else Color.WHITE, dark, Color.TRANSPARENT)
	_draw_leg(5.0 + spread + stride, top, plate, light, dark, rim)
	# Torso: a breastplate tapering to the waist, its back in shade, a vein of red across it.
	draw_colored_polygon(PackedVector2Array([Vector2(-11, ty - 1.0), Vector2(11, ty - 1.0), Vector2(9, ty + 25.0), Vector2(-9, ty + 25.0)]), OUTLINE)
	draw_colored_polygon(PackedVector2Array([Vector2(-10, ty), Vector2(10, ty), Vector2(8, ty + 24.0), Vector2(-8, ty + 24.0)]), plate)
	draw_colored_polygon(PackedVector2Array([Vector2(-10, ty), Vector2(-4, ty), Vector2(-3, ty + 24.0), Vector2(-8, ty + 24.0)]), dark)
	draw_rect(Rect2(-4.0, ty, 13.0, 3.0), light)
	draw_rect(Rect2(-3.0, ty + 8.0, 11.0, 1.0), dark)
	draw_rect(Rect2(-3.0, ty + 15.0, 10.0, 1.0), dark)
	draw_colored_polygon(PackedVector2Array([Vector2(9, ty), Vector2(10, ty), Vector2(8, ty + 24.0), Vector2(7, ty + 24.0)]), rim)
	if not white:
		draw_line(Vector2(-8, ty + 6), Vector2(0, ty + 12), Color(VEIN, 0.9), 1.0)
		draw_line(Vector2(0, ty + 12), Vector2(7, ty + 7), Color(VEIN, 0.9), 1.0)
		# The stillglass's light at its heart, and its glow on the plate around it.
		var k := 0.6 + 0.4 * sin(state_time * 6.0)
		draw_rect(Rect2(0.0, ty + 9.0, 6.0, 6.0), Color(CRYSTAL, 0.3 * k))
		draw_rect(Rect2(1.0, ty + 10.0, 4.0, 4.0), Color(CRYSTAL, k))
		draw_rect(Rect2(2.0, ty + 11.0, 2.0, 2.0), Color(CRYSTAL_LIGHT, k))
	# A belt and its buckle, and a tasset over the near hip.
	draw_rect(Rect2(-8.0, ty + 20.0, 16.0, 3.0), dark)
	draw_rect(Rect2(3.0, ty + 20.0, 3.0, 3.0), glass)
	draw_colored_polygon(PackedVector2Array([Vector2(-1, ty + 23.0), Vector2(9, ty + 23.0), Vector2(10, ty + 32.0), Vector2(0, ty + 32.0)]), OUTLINE)
	draw_colored_polygon(PackedVector2Array([Vector2(0, ty + 24.0), Vector2(8, ty + 24.0), Vector2(9, ty + 31.0), Vector2(1, ty + 31.0)]), plate)
	draw_rect(Rect2(1.0, ty + 30.0, 8.0, 1.0), dark)
	draw_colored_polygon(PackedVector2Array([Vector2(7, ty + 24.0), Vector2(8, ty + 24.0), Vector2(9, ty + 31.0), Vector2(8, ty + 31.0)]), rim)
	# Helm: a gorget, a visor that juts toward its foe, a slit of light for eyes.
	draw_rect(Rect2(-5.0, ty - 2.0, 10.0, 3.0), dark)
	draw_colored_polygon(PackedVector2Array([Vector2(-7, hy - 1.0), Vector2(6, hy - 1.0), Vector2(9.5, hy + 6.0), Vector2(7, hy + 14.0), Vector2(-7, hy + 14.0)]), OUTLINE)
	draw_colored_polygon(PackedVector2Array([Vector2(-6, hy), Vector2(5.5, hy), Vector2(8.5, hy + 6.0), Vector2(6, hy + 13.0), Vector2(-6, hy + 13.0)]), plate)
	draw_rect(Rect2(-6.0, hy, 3.0, 13.0), dark)
	draw_rect(Rect2(-3.0, hy, 8.0, 2.0), light)
	draw_rect(Rect2(-3.0, hy + 9.0, 9.0, 1.0), dark)
	draw_line(Vector2(5.5, hy + 0.5), Vector2(8.0, hy + 6.0), rim, 1.0)
	draw_line(Vector2(8.0, hy + 6.0), Vector2(6.0, hy + 12.5), rim, 1.0)
	var glow := EYE if state.ends_with("_tell") or state == "pull" else CRYSTAL
	draw_rect(Rect2(1.0, hy + 5.0, 7.0, 2.0), glow)
	# The near horn, swept back, over the helm.
	draw_colored_polygon(PackedVector2Array([Vector2(0.0, hy + 1.0), Vector2(-4.0, hy - 13.0), Vector2(5.0, hy + 2.0)]), glass_light)
	draw_colored_polygon(PackedVector2Array([Vector2(0.0, hy + 1.0), Vector2(-4.0, hy - 13.0), Vector2(2.0, hy + 1.4)]), glass)
	# The near pauldron: a crystal spike swept back over the shoulder, lit on its leading facet.
	draw_colored_polygon(PackedVector2Array([Vector2(-13.5, ty + 6.0), Vector2(-11.0, ty - 14.5), Vector2(3.5, ty + 6.0)]), OUTLINE)
	draw_colored_polygon(PackedVector2Array([Vector2(-12.0, ty + 5.0), Vector2(-10.5, ty - 12.0), Vector2(2.0, ty + 5.0)]), glass)
	draw_colored_polygon(PackedVector2Array([Vector2(-12.0, ty + 5.0), Vector2(-10.5, ty - 12.0), Vector2(-8.0, ty + 5.0)]), glass_dark)
	draw_colored_polygon(PackedVector2Array([Vector2(-4.0, ty + 5.0), Vector2(-10.5, ty - 12.0), Vector2(2.0, ty + 5.0)]), glass_light)
	draw_rect(Rect2(-13.0, ty + 2.0, 17.0, 6.0), OUTLINE)
	draw_rect(Rect2(-12.0, ty + 3.0, 15.0, 4.0), dark)
	draw_rect(Rect2(-11.0, ty + 3.0, 14.0, 1.0), light)
	# Arms and the greatsword, posed by what it is doing.
	_draw_blade(ty, white)
	draw_set_transform(Vector2.ZERO)
	# The pull's ring and the burst it ends in (not mirrored).
	if state == "pull":
		var k := state_time / PULL_TIME
		draw_arc(center() - global_position, BURST_RADIUS * (1.2 - 0.2 * k), 0.0, TAU, 32, Color(CRYSTAL, 0.25 + 0.5 * k), 2.0)
	if _burst_t >= 0.0:
		var k := _burst_t / 0.3
		draw_arc(center() - global_position, BURST_RADIUS * (0.6 + 0.4 * k), 0.0, TAU, 32, Color(CRYSTAL_LIGHT, 1.0 - k), 5.0)


## How far each foot is from its standing place, in the drawing's own pixels: the legs
## scissor as it walks and stand still in every other state.
func stride() -> float:
	return sin(state_time * 9.0) * 3.0 if state == "walk" else 0.0


## One leg from the hip (`top`) to the floor: a greave in `fill` with its back in `shade`,
## a knee cop in `trim`, a sabaton pointing the way it faces, and a `rim` down its shin.
func _draw_leg(lx: float, top: float, fill: Color, trim: Color, shade: Color, rim: Color) -> void:
	draw_rect(Rect2(lx - 4.0, top - 1.0, 8.0, 1.0 - top), OUTLINE)
	draw_rect(Rect2(lx - 3.0, top, 6.0, -top), fill)
	draw_rect(Rect2(lx - 3.0, top, 2.0, -top), shade)
	draw_rect(Rect2(lx - 3.0, -8.0, 6.0, 1.0), shade)
	draw_rect(Rect2(lx - 4.0, -16.0, 9.0, 5.0), OUTLINE)
	draw_rect(Rect2(lx - 3.0, -15.0, 7.0, 3.0), trim)
	draw_rect(Rect2(lx - 4.0, -4.0, 11.0, 4.0), OUTLINE)
	draw_rect(Rect2(lx - 3.0, -3.0, 9.0, 2.0), fill)
	draw_rect(Rect2(lx - 3.0, -1.0, 9.0, 1.0), shade)
	if rim.a > 0.0:
		draw_rect(Rect2(lx + 2.0, top, 1.0, -top - 16.0), rim)
		draw_rect(Rect2(lx + 2.0, -11.0, 1.0, 7.0), rim)


## The greatsword: a long black blade with a cyan edge, in both hands.
func _draw_blade(ty: float, white: bool) -> void:
	var hand := Vector2(10, ty + 14.0)
	var tip := Vector2(46, ty + 14.0)
	match state:
		"cleave_tell":
			hand = Vector2(2, ty - 8.0)
			tip = Vector2(-18, ty - 40.0)
		"cleave":
			hand = Vector2(16, ty + 16.0)
			tip = Vector2(52, ty + 44.0)
		"lunge_tell":
			hand = Vector2(-6, ty + 14.0)
			tip = Vector2(-42, ty + 10.0)
		"lunge":
			hand = Vector2(16, ty + 12.0)
			tip = Vector2(58, ty + 12.0)
		"pull_tell", "pull", "burst":
			hand = Vector2(12, ty + 8.0)
			tip = Vector2(14, 6.0)
		"rain_tell":
			hand = Vector2(4, ty - 10.0)
			tip = Vector2(8, ty - 50.0)
		"staggered":
			hand = Vector2(8, ty + 18.0)
			tip = Vector2(30, ty + 40.0)
		"intro", "dormant":
			hand = Vector2(8, ty + 10.0)
			tip = Vector2(10, 6.0)
	# Arm from the shoulder to the hand.
	draw_line(Vector2(4, ty + 4.0), hand, OUTLINE, 6.0)
	draw_line(Vector2(4, ty + 4.0), hand, PLATE_LIGHT if not white else Color.WHITE, 4.0)
	var dir := (tip - hand).normalized()
	var side := dir.orthogonal()
	var blade := PackedVector2Array([hand + side * 3.0, tip + side * 1.0, tip + dir * 6.0, tip - side * 1.0, hand - side * 3.0])
	draw_colored_polygon(PackedVector2Array([hand + side * 4.0, tip + side * 2.0, tip + dir * 8.0, tip - side * 2.0, hand - side * 4.0]), OUTLINE)
	draw_colored_polygon(blade, BLADE if not white else Color.WHITE)
	draw_line(hand + side * 2.0, tip + side * 0.5 + dir * 4.0, CRYSTAL if not white else Color.WHITE, 1.0)
	# The guard and pommel.
	draw_line(hand + side * 7.0, hand - side * 7.0, OUTLINE, 4.0)
	draw_line(hand + side * 6.0, hand - side * 6.0, CRYSTAL_LIGHT if not white else Color.WHITE, 2.0)
	draw_circle(hand - dir * 6.0, 2.5, VEIN if not white else Color.WHITE)
	# The raised palm that pulls, glowing.
	if state in ["pull_tell", "pull"] and not white:
		var k := 0.5 + 0.5 * sin(state_time * 20.0)
		draw_circle(Vector2(-12, ty + 2.0), 4.0 + k * 2.0, Color(CRYSTAL, 0.4 + 0.4 * k))
