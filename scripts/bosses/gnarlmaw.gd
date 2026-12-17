class_name Gnarlmaw
extends Node2D
## Gnarlmaw, the Root-Gnawer (design bible 8.1): a colossal bark-plated grub.
##
## The body is a chain of BossSegment hitboxes on a "rail", a straight line
## with a start point and a direction: the head sits `_head_s` pixels along it
## and segment i sits SPACING * i behind the head. Each attack picks a rail and
## moves the head along it, so the body follows the same path in and out of
## the walls. Segments inside a wall or the ceiling are switched off.
##
## Phase 1: bursts from a wall and lunges along the floor (climb the walls to
## dodge); every second lunge it comes back out of the wall it went into, bites
## into the far wall and is stuck, with its tail (the weak point) past the end of
## the ledges on the wall it came from: beside the hero who dodged the first.
## Phase 2 (below 60%): burrows into the ceiling, rains sap clumps that harden
## into platforms, dangles its tail, and plunges at the player.
## Phase 3 (below 30%): tears the floor away and lunges along the wall ledges,
## each lunge out of the wall the last one went into, so every second one leaves
## its tail on the hero's side of the pit.
##
## The fight opens with a reveal: the head bursts out of the far wall, roars
## under a name card, and withdraws. Stagger: STAGGER_POISE tail damage within
## one stuck or dangle window cracks his plates, keeps him pinned STAGGER_TIME
## longer, and lets every segment take full damage until it passes. His openings
## cost nothing to touch (`limp`): the sacs of a stuck tail, and all that hangs in a dangle.
##
## The arena is the Root Chamber's layout (levels/heartwood/root_chamber.room).

signal defeated
signal phase_changed(phase: int)

const DISPLAY_NAME := "Gnarlmaw"
const EPITHET := "the Root-Gnawer"
const MAX_HP := 600
## Health fractions where phases 2 and 3 begin (shown on the health bar).
const PHASES := [0.6, 0.3]
const SEGMENTS := 26
const SPACING := 22.0
const TAIL_SEGMENTS := 3
const HEAD_RADIUS := 22.0
const BODY_RADIUS := 17.0
const TAIL_RADIUS := 16.0
## Bark plates: hits on the head and body do a quarter of their damage.
const BODY_DAMAGE_MULT := 0.25
const CONTACT_DAMAGE := 20
const LUNGE_SPEED := 360.0
const WITHDRAW_SPEED := 300.0
const PLUNGE_SPEED := 560.0
const RISE_SPEED := 360.0
const DANGLE_SPEED := 480.0
## Wind-ups (all at least Enemy.MIN_TELEGRAPH).
const LUNGE_TELL := 0.9
const PLUNGE_TELL := 0.8
const DANGLE_TELL := 0.8
const STUCK_TIME := 2.6
## Where a biting lunge leaves the tail's tip: this far into the room from the wall he
## burst from. The ledges on that wall end 96 px in. Over the whole floor (phases 1 and
## 2) the sacs lie 72 px past that end, room for a hero who steps off the ledge to land
## beside them. Over the pit (phase 3) they lie as near the ledge's and the stub's end
## as leaves a body's width clear, since he can step no nearer: in reach of a blade.
const TAIL_REST_FLOOR := 184.0
const TAIL_REST := 136.0
## How far inside the wall the head waits before a lunge.
const LUNGE_START := 40.0
const STUCK_TIME_P3 := 3.2
const DANGLE_TIME := 4.0
const PLUNGE_HOLD := 0.6
## Half the width of the plunge's mark on the floor: the head's radius, and the widest
## a bowed ring swings behind it (BODY_RADIUS + BOW_BODY), so what is marked is what lands.
const PLUNGE_MARK_HALF := 24.0
const ROAR_TIME := 1.6
## The opening reveal: emerge, roar, withdraw (seconds), and how far the head comes out.
const INTRO_EMERGE := 0.5
const INTRO_HOLD := 1.3
const INTRO_WITHDRAW := 0.6
const INTRO_REACH := 96.0
const STAGGER_POISE := 48
const STAGGER_TIME := 2.0
const REST := 0.6
const RAIN_CLUMPS := 5
const RAIN_GAP := 0.45
const XP := 200
const GOLD := 120

## Arena interior in pixels; the walls and ceiling are outside it.
const ARENA := Rect2(16, 32, 608, 288)
const FLOOR_Y := 320.0
const FLOOR_LANE := 300.0
const LOW_LANE := 204.0
const HIGH_LANE := 124.0
const DANGLE_TIP := 160.0
## The hanging tail sways like a pendulum: this much of its depth under the ceiling to
## each side, so the lowest sacs swing DANGLE_SWAY * (DANGLE_TIP - ceiling) either way.
const DANGLE_SWAY := 0.12
## Floor columns (tiles) torn away in phase 3, and the floor rows removed.
const TEAR_COLUMNS := Vector2i(7, 32)
const TEAR_ROWS := Vector2i(20, 21)

const AMBER := Color("f0c02e")
## Sprites from tools/art/castgen.py: head (mandible wheel), plate, tail.
const SHEET := "gnarlmaw"

## The body's shape (design bible 8.1, pass 551). One plate drawn 22 times at one
## size read as a row of identical balls, so the rings swell behind the neck and
## taper to the tail, every third one is a heavier ring, and each sits at its own
## small tilt. No ring is drawn smaller than its hitbox: the plate is PLATE_RADIUS
## at scale 1, so RING_MIN is the least scale that still covers BODY_RADIUS.
const PLATE_RADIUS := 19.0
const RING_NECK := 1.0
const RING_SWELL := 1.18
const RING_MIN := 0.9
const RING_HEAVY := 0.05
const RING_TILT := 0.14
## The plates sit back in the dark so the hero and the amber tail read against
## them: a ring is drawn at RING_SHADE_NEAR of its colour behind the head, down
## to RING_SHADE_FAR before the tail, and a lighter ring follows two darker ones.
## The head and the tail (the weak point) keep their full colour, and so does
## every plate while a stagger has them cracked.
const RING_SHADE_NEAR := 0.82
const RING_SHADE_FAR := 0.62
const RING_SHADE_STEP := 0.1
## Three looks of the plate (pass 562): the plain one, one with bark thorns raked back
## along its top, one with moss over its crest. S and M mark the body rings that wear the
## second and third; the thorns stand on the swell behind the neck, the moss gathers
## toward the tail, and no look runs three rings in a row.
const RING_LOOKS := ".S.SS.S.M.S.M..MS.M.MM"
const LOOK_ANIMS := {".": "plate", "S": "plate_spined", "M": "plate_mossy"}
## The three sacs of the tail are not one sac: the first is the fullest, and the last
## ends in a horn (its own sprite). None is drawn smaller than its hitbox.
const TAIL_SCALES := [1.14, 1.05, 1.0]
const TAIL_TIP_ANIM := "tail_tip"
## The body bows as it crawls: a wave runs down it, BOW_NECK px to each side of the rail
## at the head and at the tail (so the bite and the weak point stay where the rail puts
## them) and BOW_BODY px at the middle of the body. BOW_STUCK is the least any segment
## thrashes while he is bitten into a wall. The hitboxes ride the wave with the plates.
const BOW_NECK := 2.0
const BOW_BODY := 6.0
const BOW_STUCK := 4.0
## Radians of the wave per pixel of rail (one wave is about 12 rings long), and per second.
const BOW_WAVE := 0.024
const BOW_RATE := 5.0

var room: Room
var hp := MAX_HP
var phase := 1
var state := "idle"
var state_time := 0.0
var dead := false
var segments: Array[BossSegment] = []
## Seconds of stagger left (plates cracked, every segment takes full damage).
var stagger_left := 0.0

var _poise := 0

var _rail_from := Vector2.ZERO
var _rail_dir := Vector2.LEFT
var _head_s := 0.0
var _head_stop := 0.0
var _moves := 0
var _lane_index := 0
var _stuck_lunge := false
## The wall he last went into (-1 west, 1 east, 0 the ceiling or not yet known): a
## biting lunge comes back out of it.
var _lair := 0
## Rail distance at which a biting lunge's head meets the far wall (the crash), before
## it chews on in to `_head_stop`.
var _bite_s := 0.0
var _bitten := false
var _target_x := 0.0
var _rain_left := 0
var _rain_timer := 0.0
var _shatter_index := 0
var _shatter_timer := 0.0
var _hit_frame := -1
var _hit_dealt := 0
var _t := 0.0
var _fx: Node2D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	add_to_group("boss")
	z_index = -1
	_rng.seed = 1987
	for i in SEGMENTS:
		var s := BossSegment.new()
		s.boss = self
		s.index = i
		s.is_head = i == 0
		s.is_tail = i >= SEGMENTS - TAIL_SEGMENTS
		s.radius = HEAD_RADIUS if s.is_head else (TAIL_RADIUS if s.is_tail else BODY_RADIUS)
		s.contact_damage = CONTACT_DAMAGE
		add_child(s)
		segments.append(s)
	# Telegraphs draw above the tiles so wall and ceiling warnings show.
	_fx = Node2D.new()
	_fx.z_as_relative = false
	_fx.z_index = 3
	_fx.draw.connect(_draw_fx)
	add_child(_fx)
	_hide_body()


## Starts the fight (called by the arena once the player is inside).
func begin() -> void:
	# The reveal: out of the wall across from the player, along the floor.
	var from_right := _player_x() < ARENA.get_center().x
	var start_x := ARENA.end.x + 40.0 if from_right else ARENA.position.x - 40.0
	_set_rail(Vector2(start_x, FLOOR_LANE), Vector2.LEFT if from_right else Vector2.RIGHT, 0.0)
	Sfx.play("rumble", 0.0)
	Feel.add_trauma(0.4)
	GameState.banner.emit(DISPLAY_NAME, EPITHET)
	_set_state("intro")


func health_fraction() -> float:
	return clampf(float(hp) / MAX_HP, 0.0, 1.0)


func _set_state(s: String) -> void:
	state = s
	state_time = 0.0
	if s in ["stuck", "dangle"]:
		_poise = 0


func _player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


func _player_x() -> float:
	var p := _player()
	return p.global_position.x if p != null else ARENA.get_center().x


# --- Moving along the rail ---------------------------------------------------------

func _rail_point(s: float) -> Vector2:
	return _rail_from + _rail_dir * s


func _set_rail(from: Vector2, dir: Vector2, head_s: float) -> void:
	_rail_from = from
	_rail_dir = dir
	_head_s = head_s


func head_position() -> Vector2:
	return segments[0].position


func tail_position() -> Vector2:
	return segments[SEGMENTS - 1].position


func _place_segments() -> void:
	var perp := Vector2(-_rail_dir.y, _rail_dir.x)
	for s in segments:
		var along := _head_s - s.index * SPACING
		var wiggle := sin(along * BOW_WAVE - _t * BOW_RATE) * bow_reach(s.index, state == "stuck")
		var pos := _rail_point(along) + perp * wiggle
		if state in ["dangle", "dangle_down", "dangle_up"]:
			# The hanging tail sways like a pendulum from the ceiling.
			var depth := maxf(pos.y - ARENA.position.y, 0.0)
			pos.x += sin(_t * 2.2) * depth * DANGLE_SWAY
		s.position = pos
		if not dead:
			s.contact_damage = 0 if limp(s) else CONTACT_DAMAGE
		var inside := ARENA.grow(-s.radius * 0.4).has_point(pos)
		s.set_active(inside and not dead)
		s.visible = not s.dead
		s.flash = maxf(s.flash - get_physics_process_delta_time(), 0.0)


## Whether segment `s` costs nothing to touch (pass 726). His openings are the tail of a
## bite stuck in a wall and the length he hangs from the ceiling. The stuck tail's sacs
## are harmless from the moment he stops until he has pulled free; what hangs in a dangle
## is harmless from the drop to the pull-up. Lunging and plunging, every segment hurts.
func limp(s: BossSegment) -> bool:
	if state in ["dangle_down", "dangle", "dangle_up"]:
		return true
	return s.is_tail and state in ["stuck", "withdraw"]


## Where the plunge lands on the chamber's floor, marked through its tell: as wide as
## what strikes.
func plunge_mark() -> Rect2:
	return Rect2(_target_x - PLUNGE_MARK_HALF, FLOOR_Y - 3.0, PLUNGE_MARK_HALF * 2.0, 3.0)


## Every surface the plunge drives through, marked from the tell's first frame at the
## head's full width (pass 742): the ledge a hero stands on as well as the floor under
## it. The head falls the whole way from the ceiling to the floor, so it strikes a hero
## on either ledge at the same x, and until this pass the only thing that said where it
## was coming down lay 96 or 176 px below his feet, on ground he was not standing on.
## Top-down, the floor last.
func plunge_marks() -> Array[Rect2]:
	var marks: Array[Rect2] = []
	for y: float in _surfaces_under(_target_x):
		marks.append(Rect2(_target_x - PLUNGE_MARK_HALF, y - 3.0, PLUNGE_MARK_HALF * 2.0, 3.0))
	return marks


## The tops of the ground the column at `x` passes through, from the ceiling to the
## chamber's floor, which is always the last of them.
func _surfaces_under(x: float) -> PackedFloat32Array:
	var tops := PackedFloat32Array()
	if room != null:
		var y := ARENA.position.y + Room.TILE
		while y < FLOOR_Y:
			var at := Vector2(x, y + 4.0)
			if room.is_solid_at(at) or room.is_one_way_at(at):
				tops.append(y)
				# Past the thickness of what was found, so one ledge is marked once.
				while y < FLOOR_Y and (room.is_solid_at(Vector2(x, y + 4.0)) or room.is_one_way_at(Vector2(x, y + 4.0))):
					y += Room.TILE
			else:
				y += Room.TILE
	tops.append(FLOOR_Y)
	return tops


func _hide_body() -> void:
	_set_rail(Vector2(-400, -400), Vector2.LEFT, 0.0)
	_place_segments()


## True once every segment is back inside a wall or the ceiling.
## His opening (Enemy.punishable): the plates cracked by a stagger.
func punishable() -> bool:
	return stagger_left > 0.0


func _all_hidden() -> bool:
	for s in segments:
		if ARENA.grow(s.radius).has_point(s.position):
			return false
	return true


# --- The fight -------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	_t += delta
	state_time += delta
	stagger_left = maxf(stagger_left - delta, 0.0)
	match state:
		"intro":
			var hold_end := INTRO_EMERGE + INTRO_HOLD
			if state_time < INTRO_EMERGE:
				_head_s = INTRO_REACH * ease(state_time / INTRO_EMERGE, 0.4)
				if int(state_time * 10.0) != int((state_time - delta) * 10.0):
					_wall_debris(head_position())
			elif state_time < hold_end:
				if state_time - delta < INTRO_EMERGE:
					Sfx.play("roar", 0.0)
					Feel.add_trauma(0.6)
					Feel.rumble(0.6, 0.8, 1.0)
				_head_s = INTRO_REACH + sin(state_time * 30.0) * 2.0
			else:
				_head_s = INTRO_REACH * (1.0 - clampf((state_time - hold_end) / INTRO_WITHDRAW, 0.0, 1.0))
			if state_time >= hold_end + INTRO_WITHDRAW:
				_lair = -int(signf(_rail_dir.x))
				_hide_body()
				_next_move()
		"rest":
			if state_time >= (REST * 0.6 if phase == 3 else REST):
				_next_move()
		"lunge_tell":
			_head_s = lerpf(0.0, 26.0, minf(state_time / LUNGE_TELL, 1.0))
			if int(state_time * 8.0) != int((state_time - delta) * 8.0):
				_wall_debris(_rail_point(_head_s + 24.0))
				Feel.add_trauma(0.08)
			if state_time >= LUNGE_TELL:
				Sfx.play("roar", 0.1, -4.0)
				Feel.add_trauma(0.35)
				_set_state("lunge")
		"lunge":
			_head_s += LUNGE_SPEED * delta
			if _stuck_lunge and not _bitten and _head_s >= _bite_s:
				# The head meets the wall: the crash, and it chews on in.
				_bitten = true
				Feel.add_trauma(0.55)
				Feel.rumble(0.8, 0.5, 0.25)
				Sfx.play("crumble", 0.05)
				_wall_debris(head_position())
			if _stuck_lunge and _head_s >= _head_stop:
				_head_s = _head_stop
				_set_state("stuck")
			elif state_time > 0.5 and _all_hidden():
				_lair = int(signf(_rail_dir.x))
				_set_state("rest")
		"stuck":
			if int(state_time * 4.0) != int((state_time - delta) * 4.0):
				_wall_debris(head_position())
			if state_time >= (STUCK_TIME_P3 if phase == 3 else STUCK_TIME):
				Sfx.play("roar", 0.1, -6.0)
				_set_state("withdraw")
		"withdraw":
			_head_s += WITHDRAW_SPEED * delta
			if _all_hidden():
				_lair = int(signf(_rail_dir.x))
				_set_state("rest")
		"roar":
			Feel.add_trauma(delta * 0.8)
			if int(state_time * 6.0) != int((state_time - delta) * 6.0):
				_ceiling_dust(_rng.randf_range(ARENA.position.x, ARENA.end.x))
			if state_time >= ROAR_TIME:
				if phase == 3:
					_tear_floor()
				_next_move()
		"rain":
			_rain_timer -= delta
			if _rain_left > 0 and _rain_timer <= 0.0:
				_drop_clump()
			if _rain_left == 0 and state_time > RAIN_CLUMPS * RAIN_GAP + 1.4:
				_set_state("rest")
		"dangle_tell":
			if int(state_time * 10.0) != int((state_time - delta) * 10.0):
				_ceiling_dust(_target_x)
			if state_time >= DANGLE_TELL:
				Sfx.play("rumble", 0.1)
				_set_state("dangle_down")
				Sfx.play("whoosh", 0.1, -4.0)
		"dangle_down":
			_head_s = maxf(_head_s - DANGLE_SPEED * delta, _head_stop)
			if _head_s <= _head_stop:
				_set_state("dangle")
		"dangle":
			if state_time >= DANGLE_TIME:
				_set_state("dangle_up")
		"dangle_up":
			_head_s += DANGLE_SPEED * 0.8 * delta
			if _all_hidden():
				_set_state("rest")
		"plunge_tell":
			if int(state_time * 10.0) != int((state_time - delta) * 10.0):
				_ceiling_dust(_target_x)
			if state_time >= PLUNGE_TELL:
				Sfx.play("roar", 0.1, -6.0)
				_set_state("plunge")
		"plunge":
			_head_s = minf(_head_s + PLUNGE_SPEED * delta, _head_stop)
			if _head_s >= _head_stop:
				Feel.add_trauma(0.6)
				Feel.rumble(0.9, 0.6, 0.2)
				Sfx.play("crumble", 0.05)
				var d := Dust.new()
				d.setup("debris")
				get_parent().add_child(d)
				d.position = Vector2(_target_x, FLOOR_Y)
				_set_state("plunge_hold")
		"plunge_hold":
			if state_time >= PLUNGE_HOLD:
				_set_state("plunge_up")
		"plunge_up":
			_head_s -= RISE_SPEED * delta
			if _all_hidden():
				_set_state("rest")
		"dying":
			_shatter_timer -= delta
			if _shatter_timer <= 0.0 and _shatter_index < SEGMENTS:
				_shatter(segments[SEGMENTS - 1 - _shatter_index])
				_shatter_index += 1
				_shatter_timer = 0.07
			if _shatter_index >= SEGMENTS and state_time > 0.4:
				_finish()
	if state != "dead":
		_place_segments()
	queue_redraw()
	_fx.queue_redraw()


func _next_move() -> void:
	var due := 1
	for i in PHASES.size():
		if health_fraction() <= PHASES[i]:
			due = i + 2
	if due > phase:
		phase = due
		_moves = 0
		phase_changed.emit(phase)
		Sfx.play("roar", 0.0, 2.0)
		Feel.rumble(0.7, 0.9, 1.2)
		_set_state("roar")
		return
	_moves += 1
	match phase:
		1:
			_start_lunge(FLOOR_LANE, _moves % 2 == 0)
		2:
			match _moves % 4:
				1:
					_start_rain()
				2:
					_start_dangle()
				_:
					_start_plunge()
		_:
			var lanes := [LOW_LANE, HIGH_LANE, FLOOR_LANE]
			_start_lunge(lanes[_lane_index % lanes.size()], true)
			_lane_index += 1


## Lunges along `lane`. A lunge that passes through bursts from the wall on the far side
## from the player. A biting lunge comes back out of the wall he last went into (in phase
## 1 the wall beside the ledge the first lunge was dodged on), so its tail comes to rest
## by the hero; out of the ceiling, with no such wall, it too takes the far one.
func _start_lunge(lane: float, stuck: bool) -> void:
	var from_right := _player_x() < ARENA.get_center().x
	if stuck and _lair != 0:
		from_right = _lair > 0
	var start_x := ARENA.end.x + LUNGE_START if from_right else ARENA.position.x - LUNGE_START
	_set_rail(Vector2(start_x, lane), Vector2.LEFT if from_right else Vector2.RIGHT, 0.0)
	# A biting lunge meets the far wall and chews on in until the tail's tip rests
	# TAIL_REST (over the pit) or TAIL_REST_FLOOR from the wall he came out of.
	var far_x := ARENA.position.x - 8.0 if from_right else ARENA.end.x + 8.0
	_bite_s = absf(far_x - start_x)
	_bitten = false
	_head_stop = LUNGE_START + tail_rest() + (SEGMENTS - 1) * SPACING
	_stuck_lunge = stuck
	_set_state("lunge_tell")
	# The wall cracks where it will burst out.
	Sfx.play("crumble", 0.1, -8.0)


## How far from the wall he burst from a biting lunge's tail comes to rest.
func tail_rest() -> float:
	return TAIL_REST if phase >= 3 else TAIL_REST_FLOOR


func _start_rain() -> void:
	_lair = 0
	_rain_left = RAIN_CLUMPS
	_rain_timer = 0.3
	Sfx.play("rumble", 0.05)
	Feel.add_trauma(0.3)
	_set_state("rain")


func _drop_clump() -> void:
	_rain_left -= 1
	_rain_timer = RAIN_GAP
	# One clump falls where the player stands; the rest spread across the room.
	var x := _player_x() if _rain_left == RAIN_CLUMPS - 2 else _rng.randf_range(ARENA.position.x + 30.0, ARENA.end.x - 30.0)
	var clump := SapClump.new()
	clump.room = room
	clump.floor_y = FLOOR_Y
	clump.position = Vector2(clampf(x, ARENA.position.x + 24.0, ARENA.end.x - 24.0), ARENA.position.y + 2.0)
	get_parent().add_child(clump)


## Where the tail may hang: over the player, but never inside the ledges (pass 742,
## closing pass 726's open note). The sacs hang DANGLE_TIP above the chamber's floor,
## which is 16 px below the top of the high ledges, so over one of them the opening the
## dangle exists for was buried in stone. The x is nudged toward the middle of the room
## in whole tiles until nothing stands in the column the tail hangs down, out to the
## width of the sacs.
func _dangle_x(want: float) -> float:
	var lo := ARENA.position.x + 70.0
	var hi := ARENA.end.x - 70.0
	var x := clampf(want, lo, hi)
	var mid := ARENA.get_center().x
	var step := Room.TILE if x < mid else -Room.TILE
	while not _dangle_clear(x) and absf(x - mid) > Room.TILE:
		x = clampf(x + step, lo, hi)
	return x


## How far to each side of the drop the hanging sacs reach: their drawn width, and the
## whole of the pendulum's swing at the tip.
func dangle_reach() -> float:
	return TAIL_RADIUS * float(TAIL_SCALES[0]) + (DANGLE_TIP - ARENA.position.y) * DANGLE_SWAY


## True when nothing hangs in the way of the tail at `x`: no ground from the ceiling down
## to the lowest sac, out to either side as far as the sacs swing.
func _dangle_clear(x: float) -> bool:
	if room == null:
		return true
	var reach := dangle_reach()
	for side: float in [-reach, 0.0, reach]:
		for y: float in _surfaces_under(x + side):
			if y < DANGLE_TIP + TAIL_RADIUS:
				return false
	return true


## The tail drops out of the ceiling above the player and hangs there.
func _start_dangle() -> void:
	_lair = 0
	_target_x = _dangle_x(_player_x())
	# The rail runs up from the tail's lowest point; the head is far up in the ceiling.
	var tail_len := (SEGMENTS - 1) * SPACING
	_head_stop = tail_len
	var hidden := tail_len + (DANGLE_TIP - ARENA.position.y) + TAIL_RADIUS * 2.0
	_set_rail(Vector2(_target_x, DANGLE_TIP), Vector2.UP, hidden)
	_set_state("dangle_tell")
	Sfx.play("tell_heavy", 0.1, -4.0)


func _start_plunge() -> void:
	_lair = 0
	_target_x = clampf(_player_x(), ARENA.position.x + 30.0, ARENA.end.x - 30.0)
	var top := ARENA.position.y - HEAD_RADIUS * 1.5
	_set_rail(Vector2(_target_x, top), Vector2.DOWN, 0.0)
	_head_stop = FLOOR_Y - HEAD_RADIUS - top
	_set_state("plunge_tell")
	Sfx.play("tell_heavy", 0.05, 0.0)


func _tear_floor() -> void:
	if room != null:
		room.tear_floor(TEAR_COLUMNS.x, TEAR_COLUMNS.y, TEAR_ROWS.x, TEAR_ROWS.y)
	Sfx.play("crumble", 0.0, 4.0)
	Feel.add_trauma(0.9)
	Feel.rumble(1.0, 1.0, 0.6)
	for x in range(TEAR_COLUMNS.x, TEAR_COLUMNS.y + 1, 3):
		var d := Dust.new()
		d.setup("debris")
		get_parent().add_child(d)
		d.position = Vector2(x * Room.TILE + 8, FLOOR_Y)
	# Falling into the pit returns the player to the nearer side of the floor.
	var p := _player()
	if p != null:
		var left := Vector2((TEAR_COLUMNS.x - 3) * Room.TILE, FLOOR_Y)
		var right := Vector2((TEAR_COLUMNS.y + 4) * Room.TILE, FLOOR_Y)
		p.safe_position = left if p.global_position.x < ARENA.get_center().x else right


# --- Taking damage -----------------------------------------------------------------

## Called by a segment the player hit. The tail takes full damage, the plated
## head and body a quarter. One swing that touches several segments counts once,
## at the best rate among them.
func hit_segment(seg: BossSegment, damage: int, _dir: Vector2) -> void:
	if dead or state == "intro":
		return
	var mult := 1.0 if seg.is_tail or stagger_left > 0.0 else BODY_DAMAGE_MULT
	var dealt := maxi(1, roundi(damage * mult))
	var frame := Engine.get_physics_frames()
	if frame == _hit_frame:
		if dealt <= _hit_dealt:
			return
		hp -= dealt - _hit_dealt
	else:
		hp -= dealt
	_hit_frame = frame
	_hit_dealt = dealt
	seg.flash = 0.08
	var d := Dust.new()
	d.setup("hit" if seg.is_tail else "guard")
	get_parent().add_child(d)
	d.global_position = seg.global_position
	if not seg.is_tail:
		Sfx.play("guard", 0.1, -6.0)
	if hp <= 0:
		hp = 0
		_die()
		return
	if seg.is_tail and stagger_left <= 0.0 and state in ["stuck", "dangle"]:
		_poise += dealt
		if _poise >= STAGGER_POISE:
			_stagger()


## Enough tail damage in one window: the plates crack and he stays pinned longer.
func _stagger() -> void:
	stagger_left = STAGGER_TIME
	_poise = 0
	state_time -= STAGGER_TIME
	Feel.hitstop(0.08)
	Feel.add_trauma(0.5)
	Feel.rumble(0.8, 0.7, 0.3)
	Sfx.play("roar", 0.0, -8.0)
	Sfx.play("crumble", 0.05)
	for s in segments:
		if s.active and not s.is_tail and s.index % 4 == 0:
			var d := Dust.new()
			d.setup("bark")
			get_parent().add_child(d)
			d.global_position = s.global_position


func _die() -> void:
	dead = true
	for s in segments:
		s.set_active(false)
		s.contact_damage = 0
	Feel.boss_kill(1.4)
	Feel.add_trauma(1.0)
	Feel.rumble(1.0, 1.0, 0.8)
	Sfx.play("roar", 0.0, 4.0)
	_shatter_index = 0
	_shatter_timer = 0.25
	_set_state("dying")


func _shatter(s: BossSegment) -> void:
	s.dead = true
	s.visible = false
	if ARENA.grow(s.radius).has_point(s.position):
		var d := Dust.new()
		d.setup("bark")
		get_parent().add_child(d)
		d.global_position = s.global_position
		Sfx.play("crumble", 0.15, -6.0)


func _finish() -> void:
	_set_state("dead")
	var at := head_position().clamp(ARENA.position + Vector2(40, 40), ARENA.end - Vector2(40, 20))
	if not BossRush.active():
		# A boss rush wins nothing again (Enemy.die).
		Coin.spray(get_parent(), at, GOLD)
		GameState.add_xp(XP)
	defeated.emit()


# --- Effects -----------------------------------------------------------------------

func _wall_debris(at: Vector2) -> void:
	var d := Dust.new()
	d.setup("debris")
	get_parent().add_child(d)
	d.position = at.clamp(ARENA.position, ARENA.end)


func _ceiling_dust(x: float) -> void:
	var d := Dust.new()
	d.setup("debris")
	get_parent().add_child(d)
	d.position = Vector2(x + _rng.randf_range(-8, 8), ARENA.position.y + 2)


# --- Drawing -----------------------------------------------------------------------

## How far down the body ring `i` sits: 0 behind the head, 1 before the tail.
static func ring_along(i: int) -> float:
	return clampf(float(i - 1) / float(SEGMENTS - TAIL_SEGMENTS - 2), 0.0, 1.0)


## How far segment `i` swings to each side of the rail, in pixels.
static func bow_reach(i: int, stuck: bool) -> float:
	var reach := BOW_NECK
	if i > 0 and i < SEGMENTS - TAIL_SEGMENTS:
		reach = lerpf(BOW_NECK, BOW_BODY, sin(PI * ring_along(i)))
	return maxf(reach, BOW_STUCK) if stuck else reach


## The sprite segment `i` is drawn from: one of the plate's three looks, the tail's sac, or its horned tip.
static func ring_look(i: int) -> String:
	if i <= 0:
		return "head"
	if i == SEGMENTS - 1:
		return TAIL_TIP_ANIM
	if i >= SEGMENTS - TAIL_SEGMENTS:
		return "tail"
	return LOOK_ANIMS[RING_LOOKS[i - 1]]


## The scale ring `i` is drawn at (the head is always 1; the tail's sacs have their own).
static func ring_scale(i: int) -> float:
	if i <= 0:
		return 1.0
	if i >= SEGMENTS - TAIL_SEGMENTS:
		return TAIL_SCALES[i - (SEGMENTS - TAIL_SEGMENTS)]
	var t := ring_along(i)
	var shape := lerpf(RING_NECK, RING_SWELL, smoothstep(0.0, 0.3, t)) if t < 0.3 			else lerpf(RING_SWELL, RING_MIN, smoothstep(0.3, 1.0, t))
	if i % 3 == 0:
		shape += RING_HEAVY
	return maxf(shape, RING_MIN)


## The tilt of ring `i`'s plate, in radians: the same every frame, different from its neighbours'.
static func ring_tilt(i: int) -> float:
	if i <= 0 or i >= SEGMENTS - TAIL_SEGMENTS:
		return 0.0
	return sin(float(i) * 2.399) * RING_TILT


## The colour ring `i` is drawn in (white = the sheet's own colour).
static func ring_tint(i: int, cracked: bool) -> Color:
	if cracked or i <= 0 or i >= SEGMENTS - TAIL_SEGMENTS:
		return Color.WHITE
	var v := lerpf(RING_SHADE_NEAR, RING_SHADE_FAR, ring_along(i))
	if i % 3 == 0:
		v += RING_SHADE_STEP
	# A touch cool, toward the Heartwood's own shadow.
	return Color(v * 0.94, v * 0.97, v, 1.0)


func _draw() -> void:
	var stuck_glow := state == "stuck" or state == "dangle"
	var hot := sin(_t * (10.0 if stuck_glow else 4.0)) > (0.0 if stuck_glow else 0.6)
	# Plates face along the rail: mirrored when it runs left, turned when it runs up or down.
	var rot := 0.0
	var flip := 1.0
	if absf(_rail_dir.x) > 0.5:
		flip = signf(_rail_dir.x)
	else:
		rot = PI * 0.5 * signf(_rail_dir.y)
	var shudder := Vector2(randf_range(-1.5, 1.5), 0).round() if stagger_left > 0.0 else Vector2.ZERO
	for i in range(SEGMENTS - 1, -1, -1):
		var s := segments[i]
		if s.dead:
			continue
		var anim := ring_look(i)
		var frame := 1 if stagger_left > 0.0 else 0
		if s.is_head:
			var spin := _t * (14.0 if state in ["stuck", "lunge", "plunge", "intro"] else 3.0)
			# The head frames cover one turn of the mandible wheel: 60 degrees for the
			# code-drawn wheel (six-fold), a full turn for the Autosprite one.
			var turn := deg_to_rad(float(Sheet.flag(SHEET, "head_turn", 60.0)))
			var n: int = Sheet.get_sheet(SHEET).animations.head.frames.size()
			frame = int(fposmod(spin, turn) / turn * n) % n
		elif s.is_tail:
			frame = 1 if hot else 0
		var k := ring_scale(i)
		draw_set_transform(s.position + shudder, rot + ring_tilt(i) * flip, Vector2(flip, 1) * k)
		Sheet.draw(self, SHEET, anim, frame, ring_tint(i, stagger_left > 0.0))
		if s.flash > 0.0:
			Sheet.draw(self, SHEET, anim, frame, Color(1, 1, 1, 0.9), true)
	draw_set_transform(Vector2.ZERO)


## Telegraphs, drawn above the tiles: a glowing crack in the wall it will burst
## from, a dust column where it will plunge or dangle.
func _draw_fx() -> void:
	match state:
		"lunge_tell":
			var k := clampf(state_time / LUNGE_TELL, 0.0, 1.0)
			var wall_x := ARENA.position.x if _rail_dir.x > 0.0 else ARENA.end.x
			var y := _rail_from.y
			var c := Color(AMBER, 0.35 + 0.5 * k * (0.5 + 0.5 * sin(_t * 30.0)))
			var out := -_rail_dir.x
			for i in 5:
				var ang := (i - 2) * 0.5
				var len := (10.0 + 16.0 * k) * (1.0 - absf(i - 2) * 0.15)
				var end := Vector2(wall_x + out * 2.0, y) + Vector2(out * cos(ang), sin(ang)) * len
				_fx.draw_line(Vector2(wall_x + out * 2.0, y), end, c, 2.0)
			_fx.draw_circle(Vector2(wall_x + out * 4.0, y), 4.0 + 10.0 * k, Color(AMBER, 0.15 + 0.2 * k))
		"plunge_tell", "dangle_tell":
			var plunging := state == "plunge_tell"
			var tell := PLUNGE_TELL if plunging else DANGLE_TELL
			var k := clampf(state_time / tell, 0.0, 1.0)
			# The crack in the ceiling opens to the width of what comes through it: the
			# head and its rings for a plunge, the tail's sacs for a dangle.
			var half := lerpf(5.0, PLUNGE_MARK_HALF if plunging else TAIL_RADIUS, k)
			_fx.draw_rect(Rect2(roundf(_target_x - half), ARENA.position.y, roundf(half * 2.0), 6.0 + 10.0 * k), Color(AMBER, 0.25 + 0.4 * k))
			if plunging:
				# The plunge is marked on the floor at its full width from the first frame
				# (pass 726): a shadow, a post at each end, and dust falling down each edge.
				# Until then the mark grew to 32 px under a 44 px head.
				# One on every surface it drives through, so a hero on a ledge reads it
				# under his own feet (pass 742).
				for mark: Rect2 in plunge_marks():
					var top := mark.end.y
					_fx.draw_rect(mark, Color(0, 0, 0, 0.35 + 0.4 * k))
					_fx.draw_rect(Rect2(mark.position.x, top - 2.0, mark.size.x, 2.0), Color(AMBER, 0.3 + 0.45 * k))
					for side: float in [-1.0, 1.0]:
						_fx.draw_rect(Rect2(roundf(_target_x + side * PLUNGE_MARK_HALF) - 1.0, top - 8.0, 2.0, 8.0), Color(AMBER, 0.55 + 0.4 * k))
				for side: float in [-1.0, 1.0]:
					var x := roundf(_target_x + side * PLUNGE_MARK_HALF)
					var y := ARENA.position.y + 18.0 + fposmod(_t * 120.0, 12.0)
					while y < FLOOR_Y - 12.0:
						_fx.draw_rect(Rect2(x - 1.0, roundf(y), 2.0, 3.0), Color(AMBER, 0.15 + 0.35 * k))
						y += 12.0
		"roar":
			if phase == 3:
				# Cracks spreading across the floor that is about to fall away.
				var k := clampf(state_time / ROAR_TIME, 0.0, 1.0)
				var x0 := TEAR_COLUMNS.x * Room.TILE
				var x1 := (TEAR_COLUMNS.y + 1) * Room.TILE
				var n := int(k * 14.0)
				for i in n:
					var x := lerpf(x0, x1, (i + 0.5) / 14.0)
					_fx.draw_line(Vector2(x - 6, FLOOR_Y + 1), Vector2(x + 2, FLOOR_Y + 6), Color(AMBER, 0.8), 1.0)
					_fx.draw_line(Vector2(x + 2, FLOOR_Y + 6), Vector2(x - 1, FLOOR_Y + 12), Color(AMBER, 0.6), 1.0)
