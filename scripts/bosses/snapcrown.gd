class_name Snapcrown
extends Enemy
## Snapcrown, the Devouring Bloom (design bible 8.5): a carnivorous flower the
## size of a house, rooted in the middle of the crown-leaf, its head a
## turtle-shell bulb that snaps shut. Code-drawn at 2x.
##
## Its only hitbox is the head (a BossSegment). The shell turns most of a blow;
## after a bite the jaws hang open on the leaf (the weak point) and every blow
## lands in full. Hanging open, and until the head is drawn back up, it does not
## hurt to touch (pass 712): the way to the opening costs nothing.
## - Bite (close): the head rears back, jaws parting, and holds them wide for a
##   beat (tell); then it lunges down at where you stood as they stopped. Step
##   or stride out from under it. Parry it and the head lies open longer.
## - Vine whip (far): a vine coils at the root and a runner creeps out along the
##   leaf on your side to a bud just past where you stand, following you until
##   the last of the tell (pass 730); then the lash runs out along it from the
##   root, strikes only where it has come, and its tip cracks up out of the leaf
##   at the bud. Stride into it as it arrives (the dash's invulnerability), or be
##   out past the bud; a jump clears only the flat lash, short of the bud.
##   Where you stand on a ledge the runner climbs it (pass 747): along the leaf to
##   the ledge's near edge, up its face, and out along its top to a bud at the far
##   edge, so the vine answers a perch the jaws cannot rise to and the perch keeps
##   the leaf's own answers. The bite never leaves the leaf, so a hero standing
##   above it is whipped however near he is.
## - Seed spit (far): the bulb swells (tell) and spits three seeds in arcs.
## Phase 2 (below half): tells a fifth shorter (never under Enemy.MIN_TELEGRAPH),
## and every other bite tears a chunk out of the leaf where it lands, leaving a
## thorny gap to stride or bounce over.
## - Brood (from phase 2, far, with none of its brood left): the petals flare
##   wide (tell) and loose three Mothlings, as the original's Snapcrown did. It
##   broods again only once all three are struck down, and they die with it.
## Phase 3 (below a quarter): it tears its root out of the leaf (tell), and the
## crown-leaf, cut loose, falls through the sky (LeafFall: wind rushing up, and
## you weigh a little less). The Bloom scuttles after you on its roots, and its
## bites lunge: the whole plant hops in behind the jaws. Run under its head or
## stride through it to get past, and strike the jaws where they land.

signal defeated

const DISPLAY_NAME := "Snapcrown"
const EPITHET := "the Devouring Bloom"
const MAX_HP := 260
const PHASES := [0.5, 0.25]
## Phase 3: tearing the root out of the leaf (the tell before the chase).
const UPROOT_TIME := 1.2
## How fast it scuttles after you on its roots (px/s); a walk, slower than your run.
const CHASE_SPEED := 80.0
## It stops this close to you (px) and lets the bite do the rest.
const CHASE_NEAR := 40.0
## How far a phase-3 bite carries the whole plant (px).
const LUNGE := 80.0
## It keeps this far from the walls (px).
const WALL_MARGIN := 48.0
const INTRO_TIME := 1.4
const IDLE_TIME := 0.9
const BITE_RANGE := 110.0
const BITE_TELL := 0.55
const BITE_TIME := 0.18
## The jaws hold wide for this last part of the bite's tell (pass 712), and where you
## stand as they stop is where they fall: a step taken by then leaves them behind.
const BITE_LOCK := 0.1
const GAPE_TIME := 1.3
## A parried bite leaves the jaws open this much longer.
const GAPE_PARRIED := 0.9
const RETRACT_TIME := 0.4
const WHIP_TELL := 0.6
const WHIP_TIME := 0.35
## The shortest reach (px): the bud never sits nearer the root than this.
const WHIP_REACH := 170.0
## The lash runs out from the root to WHIP_REACH in this long (pass 712), and
## strikes only as far as it has come; it lies along the leaf for the rest of WHIP_TIME.
## A longer reach takes longer at the same speed (pass 730).
const WHIP_OUT := 0.175
const WHIP_SPEED := WHIP_REACH / WHIP_OUT
## The runner follows the hero through the tell (pass 730) and its bud sits this far
## past his far side, out to the wall; for this last part of the tell it holds still.
const WHIP_PAST := 16.0
const WHIP_LOCK := 0.15
## Where the lash's head reaches the bud its tip cracks up out of the leaf (pass 730),
## this wide (most of it on the root's side of the bud), this tall, for this long.
const CRACK_WIDTH := 32.0
const CRACK_HEIGHT := 80.0
const WHIP_CRACK := 0.15
## A ledge counts as the hero's ground while his feet are inside this of its top.
const STANDS_ON := 3.0
## The bud never sits nearer a ledge's near edge than this (px), so a climbed lash
## always has a run along the top to strike along.
const WHIP_TOP_MIN := 24.0
## What the head costs to touch while it sways or rears (not as it bites or hangs open).
const HEAD_TOUCH := 10
const SPIT_TELL := 0.5
const SPIT_FLIGHT := 0.8
const BROOD_TELL := 0.7
## Mothlings loosed at a time.
const BROOD := 3
## Moves between broods, once the last brood is gone.
const BROOD_EVERY := 3
const FAST := 0.8
const BITE_DAMAGE := 24
const WHIP_DAMAGE := 16
## The shell turns this much of a blow when the jaws are shut.
const SHELL := 0.3
const HEAD_RADIUS := 22.0
const HEAD_SCALE := 1.4
const DYING_TIME := 1.4
## Leaf columns a chomp may tear (the root and the walls are left whole).
const TEAR_MIN_FROM_ROOT := 2
const TEAR_MIN_FROM_WALL := 5
const TEAR_WIDTH := 4
const MAX_GAPS := 3

const OUTLINE := Color("13200f")
const STEM := Color("4c8a34")
const STEM_LIGHT := Color("7cbf52")
const STEM_DARK := Color("2f5a22")
const SHELL_COL := Color("3e6b2c")
const SHELL_PLATE := Color("6e9a3e")
const SHELL_RIM := Color("c9b45a")
const PETAL := Color("d0508a")
const PETAL_LIGHT := Color("f08ab8")
const MAW := Color("6a1422")
const MAW_DEEP := Color("2a060c")
const TOOTH := Color("f4ecd0")

## The arena's interior in pixels (walls and ceiling outside it).
var arena := Rect2(16, 64, 928, 256)
var phase := 1
var head: BossSegment
var gaps: Array[Vector2i] = []
## How far the jaws are open, 0..1, for the drawing.
var open := 0.0

var _bites := 0
var _last := ""
var _hit_done := false
## The bite's aim is taken (the last BITE_LOCK of its tell).
var _aimed := false
var _gape_for := GAPE_TIME
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _whip_dir := 1
## How far the runner reaches (px), aimed through the tell (pass 730): the whole of
## its path, the climb included.
var _whip_len := WHIP_REACH
## The lash's path, aimed through the tell: its run along the leaf, the rise up a
## ledge's near face, and its run along that ledge's top (px). A lash that stays on
## the leaf has only the first (pass 747).
var _whip_flat := WHIP_REACH
var _whip_rise := 0.0
var _whip_top := 0.0
## The top of the ground the bud stands on: a ledge's top, or the leaf.
var _whip_y := 0.0
## The ledges of the crown-leaf, read once off the room.
var _ledges: Array[Rect2] = []
var _ledges_read := false
var _cracked := false
var _rng := RandomNumberGenerator.new()
var _root_from := 0.0
var _root_to := 0.0
## Phase 3: torn out of the leaf and chasing.
var uprooted := false
var leaf_fall: LeafFall
## The Mothlings it has loosed.
var brood: Array[Mothling] = []
## Moves since the last brood (the first far move of phase 2 broods at once).
var _since_brood := BROOD_EVERY


func _init() -> void:
	max_hp = MAX_HP
	contact_damage = 0
	gold_min = 120
	gold_max = 160
	xp = 220
	body_size = Vector2(20, 60)
	knockback = 0.0
	uses_gravity = false
	state = "dormant"
	_rng.seed = 1988


func _ready() -> void:
	super._ready()
	add_to_group("boss")
	# Only the head can be struck; the stem is scenery.
	collision_layer = 0
	collision_mask = 0
	remove_from_group("enemy")
	remove_from_group("pogo")
	head = BossSegment.new()
	head.boss = self
	head.is_head = true
	head.radius = HEAD_RADIUS
	add_child(head)
	head.global_position = rest_point()
	head.set_active(false)


## The leaf's surface under the root.
func floor_y() -> float:
	return global_position.y


## Where the head sways when it is not attacking.
func rest_point() -> Vector2:
	return global_position + Vector2(facing * 16.0, -96.0)


## Starts the fight (called by the arena once the player is inside).
func begin() -> void:
	face_player()
	set_state("intro")
	Sfx.play("roar", 0.1, 2.0)
	Feel.add_trauma(0.35)
	GameState.banner.emit(DISPLAY_NAME, EPITHET)


func health_fraction() -> float:
	return clampf(float(hp) / max_hp, 0.0, 1.0)


func tell(base: float) -> float:
	return maxf(Enemy.MIN_TELEGRAPH, base * (FAST if phase >= 2 else 1.0))


## Its opening (Enemy.punishable): after a bite the jaws hang open.
func punishable() -> bool:
	return gaping()


func gaping() -> bool:
	return state == "gape"


## The jaws hanging open on the leaf, and the head being drawn back up from it,
## do not hurt to touch (pass 712): the hero who runs in a step too far to the
## one opening pays nothing for it. Nor does the head as it falls: the bite is
## the blow, and a stride through it is not then charged for the shell behind
## the teeth. Swaying or rearing, the head costs HEAD_TOUCH.
func harmless_to_touch() -> bool:
	return state in ["bite", "gape", "retract"]


## A blow on the head: full while the jaws hang open, else the shell turns most of it.
func hit_segment(seg: BossSegment, damage: int, dir: Vector2) -> void:
	if seg != head or state in ["dormant", "intro", "dying", "dead"]:
		return
	head.flash = 0.12
	take_hit(damage if gaping() else maxi(1, roundi(damage * SHELL)), dir)


func take_hit(damage: int, dir: Vector2) -> void:
	super.take_hit(damage, dir)
	_hitstun = 0.0
	velocity = Vector2.ZERO
	if not dead and phase == 1 and health_fraction() <= PHASES[0]:
		phase = 2
		Sfx.play("roar", 0.0, 0.0)
		Feel.add_trauma(0.35)
	if not dead and phase == 2 and health_fraction() <= PHASES[1]:
		# It finishes what it's doing, then uproots (from idle).
		phase = 3


func _on_blocked(_dir: Vector2) -> void:
	pass


## A parried bite: the jaws hang open a while longer.
func stagger() -> void:
	if state == "bite":
		_gape_for = GAPE_TIME + GAPE_PARRIED
		head.flash = 0.12
		Feel.add_trauma(0.2)


func _think(delta: float) -> void:
	velocity = Vector2.ZERO
	head.flash -= delta
	_act(delta)
	# After the state has moved on, so the jaws are harmless from the frame they land.
	if head.active:
		head.contact_damage = 0 if harmless_to_touch() else HEAD_TOUCH


func _act(delta: float) -> void:
	match state:
		"dormant":
			head.global_position = rest_point() + Vector2(0, 60)
		"intro":
			# The bloom rises out of the leaf.
			var k := clampf(state_time / INTRO_TIME, 0.0, 1.0)
			head.global_position = rest_point() + Vector2(0, 60.0 * (1.0 - k))
			open = 0.3 * k
			if state_time >= INTRO_TIME:
				head.set_active(true)
				head.contact_damage = HEAD_TOUCH
				set_state("idle")
		"idle":
			face_player()
			open = move_toward(open, 0.1, delta * 3.0)
			var t := game_time
			head.global_position = rest_point() + Vector2(sin(t * 1.3) * 6.0, sin(t * 2.1) * 4.0)
			if phase == 3 and not uprooted:
				_from = head.global_position
				set_state("uproot")
				Sfx.play("roar", 0.0, 1.0)
				Sfx.play("break", 0.05, -2.0)
				return
			if uprooted:
				_chase(delta)
			if state_time >= IDLE_TIME * (FAST if phase >= 2 else 1.0):
				_choose()
		"uproot":
			# It rears and wrenches its root out of the leaf.
			var k := clampf(state_time / UPROOT_TIME, 0.0, 1.0)
			open = 0.6 + sin(state_time * 30.0) * 0.2
			head.global_position = _from.lerp(rest_point() + Vector2(0, -20), k) + Vector2(sin(state_time * 50.0) * 3.0 * (1.0 - k), 0)
			Feel.add_trauma(delta * 0.6)
			if state_time >= UPROOT_TIME:
				_uproot()
				set_state("idle")
		"bite_tell":
			# It rears, jaws parting, then holds them wide and still: the aim is taken.
			var aim := tell(BITE_TELL) - BITE_LOCK
			var k := clampf(state_time / aim, 0.0, 1.0)
			open = k
			head.global_position = _from.lerp(rest_point() + Vector2(-facing * 18.0, -16.0), k)
			if state_time >= aim:
				if not _aimed:
					_aimed = true
					_to = _bite_target()
				head.global_position += Vector2(sin(state_time * 90.0) * 1.5, 0)
			if state_time >= tell(BITE_TELL):
				_aimed = false
				_from = rest_point() + Vector2(-facing * 18.0, -16.0)
				_root_from = global_position.x
				_root_to = _root_from
				if uprooted:
					# The whole plant hops in behind its jaws.
					var dir := signf(_to.x - _root_from)
					_root_to = _arena_x(_root_from + dir * minf(LUNGE, maxf(0.0, absf(_to.x - _root_from) - CHASE_NEAR)))
				_hit_done = false
				_gape_for = GAPE_TIME
				set_state("bite")
				Sfx.play("hydra_bite", 0.08, 2.0)
		"bite":
			var k := clampf(state_time / BITE_TIME, 0.0, 1.0)
			global_position.x = lerpf(_root_from, _root_to, k)
			head.global_position = _from.lerp(_to, k * k)
			if not _hit_done:
				var res := hit_player_in_rect(bite_rect(), BITE_DAMAGE)
				_hit_done = res != ""
			if state_time >= BITE_TIME:
				open = 1.0
				Feel.add_trauma(0.3)
				if _chomps():
					_tear_leaf(_to.x)
				set_state("gape")
		"gape":
			open = 1.0
			if state_time >= _gape_for:
				_from = head.global_position
				set_state("retract")
		"retract":
			var k := clampf(state_time / RETRACT_TIME, 0.0, 1.0)
			open = 1.0 - k * 0.9
			head.global_position = _from.lerp(rest_point(), k)
			if state_time >= RETRACT_TIME:
				set_state("idle")
		"whip_tell":
			if state_time < tell(WHIP_TELL) - WHIP_LOCK:
				_aim_whip()
			if state_time >= tell(WHIP_TELL):
				_hit_done = false
				_cracked = false
				set_state("whip")
				Sfx.play("reel", 0.1, 0.0)
		"whip":
			if not _hit_done:
				for r in whip_rects():
					if hit_player_in_rect(r, WHIP_DAMAGE, false) != "":
						_hit_done = true
						break
			if cracking():
				if not _cracked:
					_cracked = true
					Feel.add_trauma(0.15)
					Sfx.play("reel", 0.1, 2.0)
				if not _hit_done:
					_hit_done = hit_player_in_rect(crack_rect(), WHIP_DAMAGE, false) != ""
			if state_time >= whip_out() + WHIP_TIME - WHIP_OUT:
				set_state("idle")
		"spit_tell":
			open = clampf(state_time / tell(SPIT_TELL), 0.0, 1.0) * 0.5
			if state_time >= tell(SPIT_TELL):
				_spit()
				set_state("idle")
		"brood_tell":
			open = clampf(state_time / tell(BROOD_TELL), 0.0, 1.0) * 0.4
			head.global_position = rest_point() + Vector2(sin(state_time * 40.0) * 2.0, -6.0 * clampf(state_time / tell(BROOD_TELL), 0.0, 1.0))
			if state_time >= tell(BROOD_TELL):
				_loose_brood()
				set_state("idle")
		_:
			set_state("idle")


## Phase 3: the Bloom tears free and the leaf begins to fall.
func _uproot() -> void:
	uprooted = true
	Feel.add_trauma(0.6)
	GameState.flash.emit(0.3)
	if leaf_fall == null and get_parent() != null:
		leaf_fall = LeafFall.new()
		leaf_fall.area = arena
		get_parent().add_child(leaf_fall)


## Scuttles toward the player along the leaf, stopping short of them.
func _chase(delta: float) -> void:
	var p := player()
	if p == null:
		return
	var dx := p.global_position.x - global_position.x
	if absf(dx) > CHASE_NEAR:
		global_position.x = _arena_x(global_position.x + signf(dx) * CHASE_SPEED * delta)


func _arena_x(x: float) -> float:
	return clampf(x, arena.position.x + WALL_MARGIN, arena.end.x - WALL_MARGIN)


func _choose() -> void:
	var p := player()
	if p == null:
		return
	var dx := p.global_position.x - global_position.x
	_from = head.global_position
	_whip_dir = int(signf(dx)) if dx != 0.0 else facing
	var pick := "bite" if absf(dx) <= BITE_RANGE else ("spit" if _last == "whip" else "whip")
	if pick == "bite" and _last == "bite" and absf(dx) > 48.0:
		# Don't bite twice running unless the player is right at the root.
		pick = "whip"
	if pick == "bite" and hero_above_leaf():
		# The jaws fall on the leaf and nowhere else, so what stands over it is the
		# vine's however near it is (pass 747).
		pick = "whip"
	_since_brood += 1
	if pick != "bite" and phase >= 2 and brood_alive() == 0 and _since_brood >= BROOD_EVERY:
		pick = "brood"
		_since_brood = 0
		Sfx.play("bloom_brood", 0.05, 0.0)
	_last = pick
	face_player()
	if pick == "whip":
		_aim_whip()
	set_state(pick + "_tell")
	# Heard as it starts (bible 13.3); the brood has its own rustle, above.
	if pick != "brood":
		Sfx.play({"bite": "tell_heavy", "whip": "tell_blade"}.get(pick, "tell_charge"), 0.05, -2.0)
	if pick == "bite":
		_bites += 1


## Phase 2: every other bite tears the leaf.
func _chomps() -> bool:
	return phase >= 2 and _bites % 2 == 0 and gaps.size() < MAX_GAPS


func _bite_target() -> Vector2:
	var p := player()
	var x := p.global_position.x if p != null else global_position.x + facing * 60.0
	x = clampf(x, global_position.x - BITE_RANGE, global_position.x + BITE_RANGE)
	return Vector2(x, floor_y() - 22.0)


func bite_rect() -> Rect2:
	return Rect2(head.global_position - Vector2(28, 24), Vector2(56, 44))


## The lash's run along the leaf on the player's side of the root, as far as it has
## come. Where it climbs a ledge this is only the first of its three runs (pass 747).
func whip_rect() -> Rect2:
	var run := maxf(0.0, minf(whip_reach(), _whip_flat))
	var x0 := global_position.x + (12.0 if _whip_dir > 0 else -12.0 - run)
	return Rect2(x0, floor_y() - 14.0, run, 14.0)


## The lash's rise up the near face of the ledge it climbs (pass 747): empty while the
## lash lies flat on the leaf, or has not run that far yet.
func whip_riser_rect() -> Rect2:
	if _whip_rise <= 0.0:
		return Rect2()
	var up := clampf(whip_reach() - _whip_flat, 0.0, _whip_rise)
	if up <= 0.0:
		return Rect2()
	return Rect2(whip_climb_x() - 7.0, floor_y() - up, 14.0, up)


## The lash's run along the top of the ledge it has climbed, out to the bud (pass 747).
func whip_top_rect() -> Rect2:
	if _whip_rise <= 0.0 or _whip_top <= 0.0:
		return Rect2()
	var run := clampf(whip_reach() - _whip_flat - _whip_rise, 0.0, _whip_top)
	if run <= 0.0:
		return Rect2()
	var x := whip_climb_x()
	return Rect2(x if _whip_dir > 0 else x - run, _whip_y - 14.0, run, 14.0)


## Every part of the lash that is out, in the order it runs out.
func whip_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for r: Rect2 in [whip_rect(), whip_riser_rect(), whip_top_rect()]:
		if r.size.x > 0.0 and r.size.y > 0.0:
			out.append(r)
	return out


## Where the lash leaves the leaf and climbs: the near edge of the ledge the hero
## stands on. Only meaningful while the lash climbs one.
func whip_climb_x() -> float:
	return global_position.x + _whip_dir * (12.0 + _whip_flat)


## The lash climbs to the hero's ledge this whip (pass 747).
func whip_climbs() -> bool:
	return _whip_rise > 0.0


## How far the lash has run out (px), at WHIP_SPEED out to the bud, and the whole
## of the runner's reach while it only marks where the lash will go.
func whip_reach() -> float:
	return minf(_whip_len, WHIP_SPEED * state_time) if state == "whip" else _whip_len


## How long the lash takes to reach the bud.
func whip_out() -> float:
	return _whip_len / WHIP_SPEED


## The runner's aim (pass 730): on the hero's side of the root, its bud WHIP_PAST beyond
## his far side, never nearer than WHIP_REACH and never past the wall.
## Where he stands on a ledge over the leaf the runner climbs it (pass 747): out along
## the leaf to the ledge's near edge, up its face, and along its top to a bud at the
## ledge's far edge: the vine runs the whole plank, so the perch keeps the answers the
## leaf has, a jump over the flat lash short of the bud or a stride into its head.
## The jaws never leave the leaf, so without this a hero on a perch is reached by
## nothing the fight is built on.
func _aim_whip() -> void:
	var p := player()
	if p == null:
		return
	var dx := p.global_position.x - global_position.x
	if absf(dx) > 2.0:
		_whip_dir = int(signf(dx))
	_whip_y = floor_y()
	_whip_rise = 0.0
	_whip_top = 0.0
	var want := absf(dx) + Player.BODY_SIZE.x * 0.5 + WHIP_PAST - 12.0
	var ledge := hero_ledge()
	var near := (ledge.position.x if _whip_dir > 0 else ledge.end.x) if ledge != Rect2() else 0.0
	if ledge != Rect2() and (near - global_position.x) * _whip_dir >= 12.0 + WHIP_TOP_MIN:
		var far := ledge.end.x if _whip_dir > 0 else ledge.position.x
		_whip_y = ledge.position.y
		_whip_flat = absf(near - global_position.x) - 12.0
		_whip_rise = floor_y() - _whip_y
		# It runs the whole plank, out to its far edge, so the perch keeps the answers the
		# leaf has: a jump over the flat lash short of the bud, or a stride into its head.
		# A bud held just past him would stand on a perch too short for either.
		_whip_top = maxf(WHIP_TOP_MIN, absf(far - near))
	else:
		var wall := (arena.end.x - global_position.x) if _whip_dir > 0 else (global_position.x - arena.position.x)
		_whip_flat = clampf(want, WHIP_REACH, maxf(WHIP_REACH, wall - 12.0 - 4.0))
	_whip_len = _whip_flat + _whip_rise + _whip_top


## The ledge the hero stands on, over the leaf and inside the arena; an empty rect
## when he stands on the leaf itself, is in the air, or there is no player.
func hero_ledge() -> Rect2:
	var p := player()
	if p == null or p.dead or not p.is_on_floor():
		return Rect2()
	var feet := p.body_rect().end.y
	for l in ledges():
		if absf(feet - l.position.y) > STANDS_ON:
			continue
		if p.global_position.x > l.position.x and p.global_position.x < l.end.x:
			return l
	return Rect2()


## The hero stands on a ledge over the leaf, where the jaws cannot rise to him.
func hero_above_leaf() -> bool:
	return hero_ledge() != Rect2()


## The ledges of the crown-leaf, each run of planks as a strip one tile deep whose
## top is where a hero stands, read once off the room.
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


## The bud's x, where the lash's tip cracks.
func whip_bud_x() -> float:
	if whip_climbs():
		return whip_climb_x() + _whip_dir * _whip_top
	return global_position.x + _whip_dir * (12.0 + _whip_flat)


## The ground the bud stands on: the top of the ledge the lash climbs, or the leaf.
func whip_bud_y() -> float:
	return _whip_y


## The lash's tip rearing up at the bud, once its head has come that far.
func cracking() -> bool:
	return state == "whip" and state_time >= whip_out() and state_time < whip_out() + WHIP_CRACK


## The crack's reach: CRACK_WIDTH across the bud (three quarters of it rootward) and
## CRACK_HEIGHT up from the ground the bud stands on (a climbed ledge's top, or the
## leaf), so a hero jumping at the bud is struck.
func crack_rect() -> Rect2:
	var x := whip_bud_x()
	var w0 := x - CRACK_WIDTH * 0.75 if _whip_dir > 0 else x - CRACK_WIDTH * 0.25
	return Rect2(w0, whip_bud_y() - CRACK_HEIGHT, CRACK_WIDTH, CRACK_HEIGHT)


## Tears a chunk out of the leaf where the jaws came down (bible 8.5 phase 2),
## if it is far enough from the root and the walls and not already torn.
func _tear_leaf(x: float) -> void:
	var room := get_parent() as Room
	if room == null:
		return
	var col := int(x / Room.TILE)
	var root_col := int(global_position.x / Room.TILE)
	var c0 := col - TEAR_WIDTH / 2
	var c1 := c0 + TEAR_WIDTH - 1
	var wall_l := int(arena.position.x / Room.TILE) + TEAR_MIN_FROM_WALL
	var wall_r := int(arena.end.x / Room.TILE) - 1 - TEAR_MIN_FROM_WALL
	if c0 < wall_l or c1 > wall_r:
		return
	if c1 >= root_col - TEAR_MIN_FROM_ROOT and c0 <= root_col + TEAR_MIN_FROM_ROOT:
		return
	for g in gaps:
		if c0 <= g.y + 1 and c1 >= g.x - 1:
			return
	var row := int(floor_y() / Room.TILE)
	room.tear_floor(c0, c1, row, row + 1)
	gaps.append(Vector2i(c0, c1))
	Sfx.play("break", 0.0, 2.0)
	Feel.add_trauma(0.5)
	var d := Dust.new()
	d.setup("debris")
	room.add_child(d)
	d.global_position = Vector2((c0 + c1 + 1) * 0.5 * Room.TILE, floor_y())


func _spit() -> void:
	var p := player()
	var from := head.global_position + Vector2(facing * 10.0, 0)
	var target := p.global_position + Vector2(0, -10) if p != null else from + Vector2(facing * 120.0, 60)
	for k in [-28.0, 0.0, 28.0]:
		var s := SeedShot.new()
		s.velocity = Rubble.launch(from, target + Vector2(k, 0), SPIT_FLIGHT)
		get_parent().add_child(s)
		s.global_position = from
	Sfx.play("web_shoot", 0.1, -2.0)


## The Mothlings of its brood still flying.
func brood_alive() -> int:
	var n := 0
	for l in brood:
		if is_instance_valid(l) and not l.dead:
			n += 1
	return n


## Looses three Mothlings out of the petals, fanning up and out.
func _loose_brood() -> void:
	var room := get_parent()
	if room == null:
		return
	brood.clear()
	var p := player()
	var px := p.global_position.x if p != null else global_position.x
	for i in BROOD:
		var l := Mothling.new()
		l.slot = i
		l.side = 1 if (i % 2 == 0) == (px < global_position.x) else -1
		l.velocity = Vector2((i - 1) * 90.0, -140.0)
		room.add_child(l)
		l.global_position = head.global_position + Vector2((i - 1) * 10.0, -8.0)
		l.home = l.global_position
		brood.append(l)
	Sfx.play("brood_loose", 0.1, 0.0)
	Feel.add_trauma(0.2)


func die() -> void:
	if state == "dying":
		return
	set_state("dying")
	dead = true
	head.set_active(false)
	for l in brood:
		if is_instance_valid(l) and not l.dead:
			l.perish()
	if is_instance_valid(leaf_fall):
		leaf_fall.settle()
	Feel.boss_kill(1.0)
	Feel.add_trauma(0.8)
	Sfx.play("roar", 0.0, 3.0)


func _process(delta: float) -> void:
	queue_redraw()
	if state != "dying":
		return
	state_time += delta
	open = 1.0
	head.global_position += Vector2(0, 30.0 * delta)
	if int(state_time * 10.0) % 3 == 0:
		var d := Dust.new()
		d.setup("debris")
		get_parent().add_child(d)
		d.global_position = head.global_position + Vector2(_rng.randf_range(-14, 14), _rng.randf_range(-14, 14))
	if state_time >= DYING_TIME:
		state = "dead"
		defeated.emit()
		super.die()


func _draw() -> void:
	var t := Time.get_ticks_msec() * 0.001
	var white := flashing() or head.flash > 0.0 or (state.ends_with("_tell") and telegraph_pulse())
	if state == "dying":
		white = int(state_time * 12.0) % 2 == 0
	if state == "dormant":
		_draw_leaves(t)
		return
	_draw_whip(t)
	_draw_stem(t)
	if uprooted:
		_draw_roots(t)
	else:
		_draw_leaves(t)
	_draw_head(t, white)


## Two great leaves at the root, over the stem's base.
func _draw_leaves(t: float) -> void:
	for s in [-1, 1]:
		var sway := sin(t * 1.2 + s) * 1.5
		var pts := PackedVector2Array()
		for i in 9:
			var k := i / 8.0
			pts.append(Vector2(s * (4 + k * 34.0), -k * 10.0 - sin(k * PI) * 8.0 + sway * k))
		for i in range(8, -1, -1):
			var k := i / 8.0
			pts.append(Vector2(s * (4 + k * 34.0), -k * 10.0 + sin(k * PI) * 3.0 + sway * k))
		draw_colored_polygon(_grow(pts, 1.0), OUTLINE)
		draw_colored_polygon(pts, STEM if s < 0 else STEM_DARK)
		draw_line(Vector2(s * 4, 0), Vector2(s * 38, -10 + sway), STEM_LIGHT, 1.0)


## Uprooted: a tangle of roots it scuttles on, torn leaf still clinging.
func _draw_roots(t: float) -> void:
	var walking := state == "idle" or state == "bite"
	for i in 6:
		var s := -1.0 if i % 2 == 0 else 1.0
		var row := i >> 1
		var reach := 10.0 + row * 9.0
		var step := sin(t * 14.0 + i * 1.7) * (4.0 if walking else 1.0)
		var knee := Vector2(s * reach * 0.6, -10.0 - row * 2.0)
		var foot := Vector2(s * reach + step, -absf(step) * 0.5)
		draw_line(Vector2(0, -6), knee, OUTLINE, 5.0)
		draw_line(knee, foot, OUTLINE, 4.0)
		draw_line(Vector2(0, -6), knee, STEM_DARK, 3.0)
		draw_line(knee, foot, Color("8a6a3a"), 2.0)
	draw_circle(Vector2(0, -6), 7.0, OUTLINE)
	draw_circle(Vector2(0, -6), 6.0, STEM_DARK)


## A thick stem curving from the root up to the head.
func _draw_stem(_t: float) -> void:
	var tip := to_local(head.global_position)
	var ctrl := Vector2(-facing * 20.0, -50.0)
	var pts: Array[Vector2] = []
	for i in 13:
		var k := i / 12.0
		pts.append(Vector2.ZERO.lerp(ctrl, k).lerp(ctrl.lerp(tip, k), k))
	for p in pts:
		draw_circle(p, 6.0, OUTLINE)
	for p in pts:
		draw_circle(p, 5.0, STEM)
	for p in pts:
		draw_circle(p + Vector2(-1.5, 0), 1.5, STEM_LIGHT)


## The bulb: petals behind, a domed turtle shell, the jaws and the maw.
func _draw_head(t: float, white: bool) -> void:
	# Drawn small and scaled up: the bulb is as wide as a cart.
	draw_set_transform(to_local(head.global_position), 0.0, Vector2.ONE * HEAD_SCALE)
	var c := Vector2.ZERO
	var f := float(facing)
	var gap := open * 12.0
	# Petals, fanning out behind the head and pulsing slowly.
	var flare := clampf(state_time / tell(BROOD_TELL), 0.0, 1.0) if state == "brood_tell" else 0.0
	for i in 6:
		var a := TAU * i / 6.0 + t * (0.3 + flare * 3.0)
		var r := 22.0 + sin(t * 2.0 + i) * 1.5 + flare * 8.0
		var tip := c + Vector2(cos(a), sin(a)) * r
		var side := Vector2(-sin(a), cos(a)) * 6.0
		var petal := PackedVector2Array([c + side, tip, c - side])
		draw_colored_polygon(_grow(petal, 1.0), OUTLINE)
		draw_colored_polygon(petal, PETAL if i % 2 else PETAL_LIGHT)
	# The maw, showing between the jaws.
	if gap > 1.0:
		var maw := PackedVector2Array([c + Vector2(-14 * f, -gap * 0.5), c + Vector2(16 * f, -gap * 0.6), c + Vector2(16 * f, gap * 0.6), c + Vector2(-14 * f, gap * 0.5)])
		draw_colored_polygon(_grow(maw, 1.0), OUTLINE)
		draw_colored_polygon(maw, MAW)
		draw_circle(c + Vector2(-2 * f, 0), gap * 0.35, MAW_DEEP)
	# Upper jaw: the shell dome with plates and a gold rim.
	var up := c + Vector2(0, -gap * 0.5)
	var dome := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12.0
		dome.append(up + Vector2(cos(a) * 18.0, sin(a) * 14.0))
	draw_colored_polygon(_grow(dome, 1.0), OUTLINE)
	draw_colored_polygon(dome, SHELL_COL)
	for i in 3:
		var pc := up + Vector2((-9 + i * 9) * f, -6 - (3 if i == 1 else 0))
		draw_colored_polygon(_hex(pc, 4.0), SHELL_PLATE)
	draw_rect(Rect2(up + Vector2(-18, -1.5), Vector2(36, 2)), SHELL_RIM)
	# Lower jaw.
	var lo := c + Vector2(0, gap * 0.5)
	var jaw := PackedVector2Array()
	for i in 13:
		var a := PI * i / 12.0
		jaw.append(lo + Vector2(cos(a) * 17.0, sin(a) * 9.0))
	draw_colored_polygon(_grow(jaw, 1.0), OUTLINE)
	draw_colored_polygon(jaw, STEM_DARK)
	draw_rect(Rect2(lo + Vector2(-17, -0.5), Vector2(34, 2)), SHELL_RIM)
	# Teeth along both rims.
	for i in 6:
		var x := -14.0 + i * 5.5
		draw_colored_polygon(PackedVector2Array([up + Vector2(x, 0.5), up + Vector2(x + 2.5, 0.5), up + Vector2(x + 1.25, 4.0)]), TOOTH)
		draw_colored_polygon(PackedVector2Array([lo + Vector2(x + 2, -0.5), lo + Vector2(x + 4.5, -0.5), lo + Vector2(x + 3.25, -4.0)]), TOOTH)
	# An eye-spot on the shell, toward the front.
	draw_circle(up + Vector2(10 * f, -5), 2.0, OUTLINE)
	draw_circle(up + Vector2(10 * f, -5), 1.2, Color("f0d040"))
	wash(white)
	draw_set_transform(Vector2.ZERO)


## The vine: coiled at the root during its tell, a lash along the leaf after.
func _draw_whip(t: float) -> void:
	var s := float(_whip_dir)
	if state == "whip_tell":
		var k := clampf(state_time / tell(WHIP_TELL), 0.0, 1.0)
		var held := state_time >= tell(WHIP_TELL) - WHIP_LOCK
		_draw_runner(s, _whip_len * clampf(k * 1.6, 0.0, 1.0), held or int(state_time * 16.0) % 2 == 0, k)
		for i in 10:
			var a := i * 0.7 + k * 3.0
			var p := Vector2(s * (14 + cos(a) * 8.0 * (1.0 - i / 12.0)), -10 + sin(a) * 8.0 - i)
			draw_circle(p, 3.0, OUTLINE)
			draw_circle(p, 2.0, STEM_LIGHT if int(state_time * 16.0) % 2 == 0 else STEM)
	elif state == "whip":
		var out := whip_reach()
		if out < _whip_len:
			_draw_runner(s, _whip_len, false, 1.0)
		var n := 24
		var pts: Array[Vector2] = []
		for i in n:
			var u := i / float(n - 1)
			var q := _whip_point(u * out, 6.0)
			# The lash's own whipping, across the run it is on.
			var sway := sin(u * 12.0 + t * 30.0) * 3.0 * u
			pts.append(q + (Vector2(sway, 0.0) if _whip_on_rise(u * out) else Vector2(0.0, sway)))
		for q in pts:
			draw_circle(q, 3.0, OUTLINE)
		for i in pts.size():
			draw_circle(pts[i], 2.0, STEM)
			if i % 4 == 2:
				draw_circle(pts[i] + Vector2(0, -3), 1.2, PETAL)
		# The lash's head, where it strikes next: a knot the size of a fist.
		var tip := _whip_point(out, 6.0)
		if cracking():
			_draw_crack(s, tip, clampf((state_time - whip_out()) / WHIP_CRACK, 0.0, 1.0))
		draw_circle(tip, 5.0, OUTLINE)
		draw_circle(tip, 4.0, PETAL_LIGHT)


## A point `d` px out along the lash's path, in local space, lifted `lift` px off the
## surface it runs on: out along the leaf, up the near face of the ledge it climbs,
## then out along that ledge's top (pass 747).
func _whip_point(d: float, lift := 0.0) -> Vector2:
	var s := float(_whip_dir)
	d = clampf(d, 0.0, _whip_len)
	if not whip_climbs() or d <= _whip_flat:
		return Vector2(s * (12.0 + d), -lift)
	if d <= _whip_flat + _whip_rise:
		return Vector2(s * (12.0 + _whip_flat - lift), -(d - _whip_flat))
	return Vector2(s * (12.0 + _whip_flat + d - _whip_flat - _whip_rise), -_whip_rise - lift)


## `d` px out, the lash is climbing a ledge's face rather than running along a surface.
func _whip_on_rise(d: float) -> bool:
	return whip_climbs() and d > _whip_flat and d <= _whip_flat + _whip_rise


## The lash's tip cracking up out of the leaf at the bud: it rears into a hook as tall
## as CRACK_HEIGHT, curling back toward the root, then drops (u, 0..1 over WHIP_CRACK).
func _draw_crack(s: float, base: Vector2, u: float) -> void:
	var rise := sin(minf(u * 1.6, 1.0) * PI * 0.5) * (1.0 - maxf(0.0, u - 0.7) / 0.3 * 0.7)
	var h := CRACK_HEIGHT * rise
	if h < 4.0:
		return
	var pts: Array[Vector2] = []
	for i in 12:
		var v := i / 11.0
		# Up from the bud, leaning rootward, the last third curling over.
		var x := -s * (CRACK_WIDTH * 0.35 * v * v + (8.0 * sin((v - 0.66) * PI * 1.5) if v > 0.66 else 0.0))
		pts.append(base + Vector2(x, -h * v))
	for i in pts.size():
		draw_circle(pts[i], 6.0 - i * 0.25, OUTLINE)
	for i in pts.size():
		draw_circle(pts[i], 4.5 - i * 0.25, STEM if i < 8 else STEM_LIGHT)
		if i % 3 == 1:
			draw_circle(pts[i] + Vector2(s * 3.0, 0), 1.2, PETAL_LIGHT)
	# The crack's snap: a spray of thorn-chips off the hook's top.
	if u < 0.6:
		var top := pts[pts.size() - 1]
		for j in 5:
			var a := -PI * 0.5 + (j - 2) * 0.45
			var r := 6.0 + u * 14.0
			draw_rect(Rect2(top + Vector2(cos(a), sin(a)) * r - Vector2(1, 1), Vector2(2, 2)), PETAL_LIGHT)


## The runner that creeps out along the leaf before the lash: a low ridge with a
## thorn every few pixels and a curled bud at its tip, out to `reach` px. It marks
## where the lash will run and how far, and hurts nothing.
## The bud swells and stands up as the tell runs on (`grow`, 0..1): where the tip cracks.
func _draw_runner(s: float, reach: float, lit: bool, grow := 1.0) -> void:
	if reach < 4.0:
		return
	# The ridge, along the path: a corner where it climbs the ledge and another on top.
	var spine := PackedVector2Array()
	var d := 0.0
	while d < reach:
		spine.append(_whip_point(d, 2.0))
		d += 8.0
	var b := _whip_point(reach, 2.0)
	spine.append(b)
	draw_polyline(spine, OUTLINE, 4.0)
	draw_polyline(spine, STEM_LIGHT if lit else STEM, 2.0)
	var x := 10.0
	while x < reach - 4.0:
		var q := _whip_point(x, 4.0)
		draw_colored_polygon(PackedVector2Array([q + Vector2(-2, 0), q + Vector2(2, 0), q + Vector2(s * 1.0, -4.0)]), OUTLINE)
		draw_line(q, q + Vector2(s * 0.5, -2.5), PETAL_LIGHT if lit else PETAL, 1.0)
		x += 16.0
	# The bud stands up as a curled shoot, the height of a man's knee at the full tell.
	var stalk := 4.0 + grow * 14.0
	draw_line(b, b + Vector2(-s * 2.0, -stalk), OUTLINE, 4.0)
	draw_line(b, b + Vector2(-s * 2.0, -stalk), STEM_LIGHT if lit else STEM, 2.0)
	var bud := b + Vector2(-s * 3.0, -stalk - 2.0)
	draw_circle(bud, 4.0 + grow, OUTLINE)
	draw_circle(bud, 3.0 + grow, PETAL_LIGHT if lit else PETAL)


static func _hex(c: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 6:
		var a := TAU * i / 6.0
		out.append(c + Vector2(cos(a), sin(a)) * r)
	return out


static func _grow(pts: PackedVector2Array, by: float) -> PackedVector2Array:
	var center := Vector2.ZERO
	for p in pts:
		center += p
	center /= pts.size()
	var out := PackedVector2Array()
	for p in pts:
		out.append(p + (p - center).normalized() * by)
	return out
