extends TestSuite
## The Likeness's Crown Gate on the new movement (pass 715, design bible 6.16 and 8.8). A
## scripted hero with what the critical path gives by the gate (the Glove, the Rune Dagger,
## the Delver's Pick, the Featherstep Boots, the Deluge, the Elven Stride, Emberfall, the
## Tempest Lance, Wisplight, the Seer's Lens, the Stillstone and the Severance) plays, with
## the real controller in the real sealed hall, each thing the fight asks of him. The trade
## at the mirror line (a cut, then a step out of its echo), the cut from behind (a jump, or
## a run), the blade's two cuts and heavy (a step back), the bolt (a duck or a jump) and
## the dash (a jump, or a run) held. Two things did not, both older than the new jump. Out
## of the glass the shadow could not leave the hall's low floor: a hero on either end's
## landing, two steps up, was out of reach of every blow of every branch for as long as he
## liked, with a dagger and two spells to throw down. It comes up the steps after him now,
## as he climbed them. And spent or reeling, the one opening, it cost a touch: it costs
## nothing.

const HP := 9999
const FLOOR_Y := 320.0
const LANDING_Y := 256.0
## The top of either end landing, where the hero stands when he is backed into a corner.
const LANDING_TOP := 256.0
const KIT := ["glove", "rune_dagger", "delvers_pick", "boots", "torrent", "stride", "fire", "thunder", "wisplight", "seers_lens", "stillstone", "severance"]
const BRANCHES := {"Blade": [], "Arcana": ["clear_mind", "siphon"], "Wanderer": ["deep_pockets", "gold_sense"]}

func _until(cond: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await frames(1)
	return cond.call()

## The hall, sealed, with the shadow in its mirror.
func _world() -> Array:
	TimeStop.reset()
	var w := make_world({}, "vorrhallow/evercrown_gate")
	await frames(3)
	var p := w.player
	p.max_hp = HP
	p.hp = HP
	for k: String in p.abilities:
		p.abilities[k] = k in KIT
	p.teleport(cell_feet(14, 19))
	var b: Likeness = null
	for i in 60:
		await frames(1)
		for c in w.room.get_children():
			if c is Likeness and not (c as Likeness).decoy:
				b = c
		if b != null:
			break
	await _until(func() -> bool: return b.state == "mirror", 300)
	return [w, b]

## The same, with the mirror broken and the shadow out of it, fighting with `branch`.
func _free(branch: String) -> Array:
	var s := await _world()
	var b: Likeness = s[1]
	GameState.data.skills = BRANCHES[branch]
	b.hp = roundi(b.max_hp * 0.5) + 2
	b.take_hit(10, Vector2.RIGHT)
	await _until(func() -> bool: return b.state == "stalk", 200)
	return s

func _still(p: Player) -> void:
	p.input.move_x = 0
	p.input.down = false
	p.input.up = false
	p.input.attack_pressed = false
	p.input.jump_pressed = false
	p.input.jump_held = false
	p.input.dash_pressed = false
	p.input.spell_pressed = false
	p.input.block_pressed = false
	p.input.block_held = false

func _settle(p: Player) -> void:
	_still(p)
	await _until(func() -> bool: return not p.invulnerable and p.is_on_floor(), 180)
	p.hp = HP

## Sets the freed shadow and the hero `gap` px apart about the hall's middle, on its floor.
func _face_off(p: Player, b: Likeness, gap: float) -> void:
	await _until(func() -> bool: return b.state == "stalk", 200)
	b.global_position = Vector2(b.axis() + gap * 0.5, FLOOR_Y)
	b.velocity = Vector2.ZERO
	p.teleport(Vector2(b.axis() - gap * 0.5, FLOOR_Y))
	p.facing = 1
	b.hp = 150
	await _settle(p)

func _jump(p: Player) -> void:
	p.input.jump_pressed = true
	p.input.jump_held = true
	await frames(1)
	p.input.jump_pressed = false

## Runs him in to `stop` px of the shadow and cuts while `cond` holds. Returns [cuts, what
## it cost him].
func _cut_while(p: Player, b: Likeness, stop: float, cond: Callable) -> Array:
	var hits := 0
	var last := b.hp
	var hp0 := p.hp
	var fr := 0
	while cond.call() and fr < 400:
		var dx := b.global_position.x - p.global_position.x
		var toward := int(signf(dx)) if absf(dx) > 1.0 else p.facing
		_still(p)
		if absf(dx) > stop:
			p.input.move_x = toward
		else:
			p.input.move_x = toward if p.facing != toward else 0
			p.input.attack_pressed = fr % 2 == 0
		await frames(1)
		fr += 1
		if b.hp < last:
			hits += 1
			last = b.hp
	_still(p)
	return [hits, hp0 - p.hp]


## One branch: the hero stands on the west landing, two steps above the hall's floor, and
## does nothing. The shadow comes up the steps after him and strikes him there. Then he
## drops to the floor and it comes down after him.
func _followed_up_the_steps(branch: String) -> void:
	var s := await _free(branch)
	var w: World = s[0]
	var b: Likeness = s[1]
	var p := w.player
	check(b.branch == branch, "it fights with his %s" % branch.to_lower())
	p.teleport(cell_feet(4, 15))
	await _settle(p)
	check_near(p.global_position.y, LANDING_Y, 1.0, "he stands on the west landing, two steps up")
	var up := -1
	var top := -1
	var struck := -1
	for i in 900:
		await frames(1)
		if up < 0 and b.is_on_floor() and b.global_position.y < FLOOR_Y - Room.TILE:
			up = i
		if top < 0 and b.is_on_floor() and absf(b.global_position.y - LANDING_Y) < 1.0:
			top = i
		if struck < 0 and p.hp < HP:
			struck = i
		if struck >= 0 and top >= 0:
			break
	check(up >= 0 and up <= 420, "the shadow leaves the hall's floor after him (%.1f s)" % (up / 60.0))
	check(top >= 0, "and climbs both steps to the landing (%.1f s)" % (top / 60.0))
	check(struck >= 0, "a hero who only stands there is struck (%.1f s; he lost %d)" % [struck / 60.0, HP - p.hp])
	# Down again: he drops to the hall's floor, and it walks off the landing after him.
	await _until(func() -> bool: return b.state == "stalk", 200)
	b.global_position = cell_feet(4, 15)
	b.velocity = Vector2.ZERO
	p.teleport(Vector2(b.axis(), FLOOR_Y))
	await _settle(p)
	var down := await _until(func() -> bool: return b.is_on_floor() and absf(b.global_position.y - FLOOR_Y) < 1.0, 600)
	check(down, "it comes down off the landing after him (at y %.0f)" % b.global_position.y)


func test_the_blade_shadow_follows_him_up_the_steps() -> void:
	check(Likeness.JUMP * Likeness.JUMP / (2.0 * Enemy.GRAVITY) > 2.0 * Room.TILE + 8.0, "its jump clears a step of the hall (%.0f px against 32)" % (Likeness.JUMP * Likeness.JUMP / (2.0 * Enemy.GRAVITY)))
	await _followed_up_the_steps("Blade")


func test_the_arcana_shadow_follows_him_up_the_steps() -> void:
	await _followed_up_the_steps("Arcana")


func test_the_wanderer_shadow_follows_him_up_the_steps() -> void:
	await _followed_up_the_steps("Wanderer")


## Spent after a blow of its own it is the opening, and a hero who runs right in to it
## and cuts until it moves again is charged nothing. On its feet again it costs a touch.
func test_the_spent_shadow_costs_nothing_to_touch() -> void:
	var s := await _free("Blade")
	var w: World = s[0]
	var b: Likeness = s[1]
	var p := w.player
	for stop: float in [30.0, 4.0]:
		await _face_off(p, b, 80.0)
		await _until(func() -> bool: return b.state == "cut_tell", 200)
		p.input.move_x = -1
		await frames(22)
		_still(p)
		await _until(func() -> bool: return b.state == "f_recover", 200)
		check(p.hp == HP, "he steps back from the two cuts and the heavy untouched (lost %d)" % (HP - p.hp))
		await frames(1)
		check(b.harmless_to_touch() and b.contact_damage == 0, "spent, it costs nothing to touch")
		var r: Array = await _cut_while(p, b, stop, func() -> bool: return b.state == "f_recover")
		check(r[0] >= 1 and r[1] == 0, "run in to %.0f px, he cuts it %d times before it moves, for nothing (lost %d)" % [stop, r[0], r[1]])
	# On its feet again it is no opening.
	await _face_off(p, b, 200.0)
	await frames(2)
	check(not b.harmless_to_touch() and b.contact_damage == Likeness.TOUCH, "stalking, its touch costs %d" % Likeness.TOUCH)
	b.global_position = p.global_position
	var touched := await _until(func() -> bool: return p.hp < HP, 20)
	check(touched, "and a hero it walks into pays it")
	# The false one has no opening of its own.
	b.decoy = true
	b.set_state("f_recover")
	check(not b.harmless_to_touch(), "the false one, spent, still costs a touch")
	b.decoy = false


## Phase 1's cut from behind: the rise is answered with a jump or a run, and the shadow
## standing spent after it costs nothing to cut from where it stands.
func test_the_cut_from_behind_is_jumped_and_its_opening_is_free() -> void:
	var s := await _world()
	var w: World = s[0]
	var b: Likeness = s[1]
	var p := w.player
	var free := 0
	var cuts := 0
	var jumps := [0, 6, 12, 18]
	for mode: int in jumps + [-1, -2]:
		p.teleport(Vector2(b.axis() - 150.0, FLOOR_Y))
		p.facing = 1
		b.set_state("mirror")
		await _settle(p)
		b.hp = 320
		var rose := await _until(func() -> bool: return b.state == "rise", 400)
		if mode == -2:
			check(rose and absf(absf(b.global_position.x - p.global_position.x) - Likeness.BEHIND) < 1.0, "held still, it rises %.0f px behind him" % Likeness.BEHIND)
		if mode == -1:
			p.input.move_x = 1
			await frames(30)
			_still(p)
		elif mode >= 0:
			await frames(mode)
			await _jump(p)
			await frames(24)
			_still(p)
		await _until(func() -> bool: return b.state == "recover", 120)
		if mode == -2:
			check(p.hp < HP, "and a hero who goes on standing there is cut (lost %d)" % (HP - p.hp))
			p.hp = HP
			var r: Array = await _cut_while(p, b, 4.0, func() -> bool: return b.state == "recover")
			check(r[0] >= 1 and r[1] == 0, "spent after the cut, it is cut from right beside it for nothing (%d cuts, lost %d)" % [r[0], r[1]])
		else:
			var lost := HP - p.hp
			var r: Array = await _cut_while(p, b, 30.0, func() -> bool: return b.state == "recover")
			free += 1 if lost == 0 and r[1] == 0 else 0
			cuts += r[0]
		await _until(func() -> bool: return b.state == "mirror", 200)
	check(free == jumps.size() + 1, "a jump up to %.2f s into the rise, or a run, answers it (%d of %d)" % [jumps[-1] / 60.0, free, jumps.size() + 1])
	check(cuts >= jumps.size() + 1, "and each leaves time to cut it as it stands spent (%d cuts)" % cuts)


## Phase 1's cut from behind at the hall's edges (pass 750). The blow's premise is that it
## comes up out of the floor beside you, so the step or the jump off that floor answers it.
## Behind you at the hall's ends there is no floor to come up out of: in the west corner
## the clamp brought it up 12 px off, inside the seal and all but inside him; on a step it
## came up buried in the landing's stone two rows over its feet; and off a landing's or a
## step's end it came up in the air over the surface below. It takes the ground he stands
## on now, in front of him where behind him is wall, stone or air, and the jump still
## answers it there.
func test_the_cut_from_behind_comes_up_on_the_ground_he_stands_on() -> void:
	var s := await _world()
	var w: World = s[0]
	var b: Likeness = s[1]
	var p := w.player
	# The hall's edges: the west corner facing out of it, both ends of each step, a
	# landing's inner end, and the east end's mirror of the corner and the step.
	var spots := [[2, 15, 1], [9, 17, 1], [10, 17, -1], [8, 15, -1], [56, 15, 1], [50, 17, -1]]
	var good := 0
	for sp: Array in spots:
		p.teleport(cell_feet(sp[0], sp[1]))
		p.facing = sp[2]
		_still(p)
		await _until(func() -> bool: return p.is_on_floor(), 120)
		p.hp = HP
		b.set_state("mirror")
		var rose := await _until(func() -> bool: return b.state == "rise", 500)
		var feet := b.global_position
		var on_his_floor := absf(b.ground_under(feet) - p.global_position.y) < 1.0
		var in_the_clear := b._clear_at(feet)
		var gap := absf(feet.x - p.global_position.x)
		if rose and on_his_floor and in_the_clear and gap >= Likeness.RISE_GAP - 0.5:
			good += 1
		else:
			check(false, "at tile %d it rose on his floor=%s clear=%s %.0f px off" % [sp[0], on_his_floor, in_the_clear, gap])
		await _until(func() -> bool: return b.state == "mirror", 300)
	check(good == spots.size(), "at every edge of the hall it comes up on the floor he stands on, clear of the stone and at least %.0f px off (%d of %d)" % [Likeness.RISE_GAP, good, spots.size()])
	# And in the corner, where it used to come up inside him, the jump answers it.
	p.teleport(cell_feet(2, 15))
	p.facing = 1
	_still(p)
	await _until(func() -> bool: return p.is_on_floor(), 120)
	p.hp = HP
	b.set_state("mirror")
	await _until(func() -> bool: return b.state == "rise", 500)
	await _jump(p)
	await frames(24)
	_still(p)
	await _until(func() -> bool: return b.state == "recover", 120)
	check(p.hp == HP, "cornered, a jump over the cut costs him nothing (lost %d)" % (HP - p.hp))
	var r: Array = await _cut_while(p, b, 30.0, func() -> bool: return b.state == "recover")
	check(r[0] >= 1 and r[1] == 0, "and the shadow spent beside him is cut for nothing (%d cuts, lost %d)" % [r[0], r[1]])


## The glass breaking at the hall's ends (pass 750). While it is the mirror the shadow has
## no body and stands wherever your reflection falls, and with a hero pressed into one
## corner that is inside the far door's seal and inside the Crown Gate's own stone. The
## frame the mirror broke it was given a body, thrown out of the gate and wedged in the
## sealed doorway, where it never touched a floor: `shatter` waits on `is_on_floor()`, so
## the shadow stood there untouchable and still for as long as the hero cared to watch, and
## the fight could not be finished. It steps out onto room of its own now, and so do both
## halves when it splits there.
func _steps_out_of_the_glass(corner: float) -> void:
	var s := await _world()
	var w: World = s[0]
	var b: Likeness = s[1]
	var p := w.player
	p.teleport(Vector2(corner, LANDING_TOP))
	_still(p)
	await _until(func() -> bool: return is_instance_valid(b) and b.state == "mirror" and p.is_on_floor(), 300)
	# The mirror runs 0.6 s behind him: let it catch up with the corner he is in.
	await frames(90)
	if not is_instance_valid(b):
		check(false, "the shadow is still in the hall")
		return
	check(not b.body_fits(b.global_position), "with the hero at %.0f on the west landing the glass holds his shadow where no body fits (%.0f)" % [corner, b.global_position.x])
	b.hp = roundi(b.max_hp * 0.5) + 2
	b.take_hit(10, Vector2.RIGHT)
	var out := await _until(func() -> bool: return is_instance_valid(b) and b.state == "stalk", 240)
	check(out and is_instance_valid(b) and b.body_fits(b.global_position),
		"it steps out of the glass onto room of its own, lands and fights (%s at %.0f)" % [(b.state if is_instance_valid(b) else "gone"), (b.global_position.x if is_instance_valid(b) else -1.0)])
	if not out or not is_instance_valid(b):
		return
	# And again where it splits: both halves must land, not only the real one.
	b.hp = roundi(b.max_hp * 0.2) + 2
	b.take_hit(10, Vector2.RIGHT)
	var d: Likeness = b.double
	var both := await _until(func() -> bool: return is_instance_valid(b) and b.state == "stalk" and (not is_instance_valid(d) or d.state == "stalk"), 300)
	check(d != null and both, "and split there, both halves land and fight (%s, %s)" % [(b.state if is_instance_valid(b) else "gone"), (d.state if is_instance_valid(d) else "gone")])

func test_the_shadow_steps_out_of_the_glass_in_the_west_corner() -> void:
	await _steps_out_of_the_glass(40.0)

func test_the_shadow_steps_out_of_the_glass_against_the_crown_gate() -> void:
	await _steps_out_of_the_glass(56.0)


## The mirror line's trade: one cut where the two meet, then a step away, and the echo
## strikes air however late the step begins inside the echo's delay.
func test_a_cut_at_the_mirror_line_and_a_step_away_costs_nothing() -> void:
	var s := await _world()
	var w: World = s[0]
	var b: Likeness = s[1]
	var p := w.player
	var free := 0
	var waits := [4, 12, 20, 26]
	for wait: int in waits:
		p.teleport(Vector2(b.axis() - 10.0, FLOOR_Y))
		p.facing = 1
		await _settle(p)
		await frames(50)
		p.hp = HP
		b.hp = 320
		p.input.attack_pressed = true
		await frames(1)
		p.input.attack_pressed = false
		await frames(wait)
		p.input.move_x = -1
		await frames(50)
		_still(p)
		free += 1 if b.hp < 320 and p.hp == HP else 0
		await frames(60)
	check(free == waits.size(), "a cut, then a step away begun %.2f to %.2f s later, lands and is not answered (%d of %d)" % [waits[0] / 60.0, waits[-1] / 60.0, free, waits.size()])


## The Wanderer's dash: its tell draws it back in the dash's own pose with a streak laid
## as far as it will carry, a jump in the tell's middle clears it, and so does a run.
func test_the_dash_is_jumped_and_its_streak_ends_where_it_does() -> void:
	check(Likeness.DASH_TELL >= Enemy.MIN_TELEGRAPH, "the dash's tell is at least %.2f s" % Enemy.MIN_TELEGRAPH)
	var s := await _free("Wanderer")
	var w: World = s[0]
	var b: Likeness = s[1]
	var p := w.player
	var free := 0
	var jumps := [9, 15, 21]
	for mode: int in jumps + [-1, -2]:
		await _face_off(p, b, 110.0)
		await _until(func() -> bool: return b.state == "dash_tell", 200)
		var from := b.global_position.x
		if mode == -2:
			check(b._free_pose()[0] == "dash", "it draws back in the dash's own pose (%s)" % b._free_pose()[0])
		if mode == -1:
			p.input.move_x = -1
		elif mode >= 0:
			await frames(mode)
			await _jump(p)
		await _until(func() -> bool: return b.state == "f_recover", 120)
		_still(p)
		if mode == -2:
			check(p.hp < HP, "a hero who stands in its line is struck (lost %d)" % (HP - p.hp))
			check_near(absf(b.global_position.x - from), Likeness.DASH_REACH, 12.0, "and it stops where its streak ended")
		else:
			free += 1 if p.hp == HP else 0
	check(free == jumps.size() + 1, "a jump %.2f to %.2f s into the tell, or a run, clears it (%d of %d)" % [jumps[0] / 60.0, jumps[-1] / 60.0, free, jumps.size() + 1])


## The Arcana's bolt: ducked under or jumped, it costs nothing; stood in, it lands.
func test_the_bolt_is_ducked_or_jumped() -> void:
	var s := await _free("Arcana")
	var w: World = s[0]
	var b: Likeness = s[1]
	var p := w.player
	for mode: String in ["stand", "duck", "jump"]:
		await _face_off(p, b, 160.0)
		b._cast_wait = 0.0
		await _until(func() -> bool: return b.state == "cast_tell", 200)
		if mode == "duck":
			p.input.down = true
		await _until(func() -> bool: return b.state == "f_recover", 100)
		if mode == "jump":
			await frames(14)
			await _jump(p)
		await frames(70)
		_still(p)
		if mode == "stand":
			check(p.hp < HP, "a bolt stood in lands (lost %d)" % (HP - p.hp))
		else:
			check(p.hp == HP, "a %s lets it by (lost %d)" % [mode, HP - p.hp])


## Out of the glass the Arcana shadow keeps its distance, and until pass 733 it took that
## distance over the edge of the ground it stood on: a hero on the west landing was cast at
## once, then the shadow backed off into the air, fell the two steps to the hall floor and
## climbed them again, over and over, so the fight at the top of the steps was something it
## did to itself. It stops at the edge now and casts from where it stands. It still walks
## off a ledge the other way, toward him, which is how it follows him down.
func test_the_arcana_shadow_does_not_back_off_the_landing() -> void:
	var s := await _free("Arcana")
	var w: World = s[0]
	var b: Likeness = s[1]
	var p := w.player
	p.teleport(cell_feet(2, 15))
	p.facing = 1
	await _settle(p)
	b.global_position = cell_feet(6, 15)
	b.velocity = Vector2.ZERO
	b.set_state("stalk")
	await _until(func() -> bool: return b.is_on_floor(), 90)
	check_near(b.global_position.y, LANDING_Y, 1.0, "both stand on the west landing, two steps up")
	var casts := 0
	var fell := false
	var was := ""
	for i in 420:
		await frames(1)
		if b.state == "cast_tell" and was != "cast_tell":
			casts += 1
		was = b.state
		if b.global_position.y > LANDING_Y + 1.0:
			fell = true
	check(not fell, "it keeps to the landing instead of backing off its edge (y %.0f)" % b.global_position.y)
	check(casts >= 2, "and casts at him from where it stands (%d bolts in 7 s)" % casts)
	check(p.hp < HP, "so a hero who only stands up there is struck (lost %d)" % (HP - p.hp))


## The heavy's reach on the ground (pass 733). Its tell was a glint at the hand and
## nothing else: the lunge's 24 px and the blade's own rect were learnt by being hit by
## them. From the tell's first frame it now lays a bar on the ground it stands on, out to
## where the lunge and the blade together bite, so the step back out of it is read before
## it comes.
func test_the_heavy_is_marked_as_far_as_it_reaches() -> void:
	check(Likeness.HEAVY_TELL >= Enemy.MIN_TELEGRAPH, "the heavy's tell is at least %.2f s" % Enemy.MIN_TELEGRAPH)
	var s := await _free("Blade")
	var w: World = s[0]
	var b: Likeness = s[1]
	var p := w.player
	await _face_off(p, b, 80.0)
	check(b.heavy_mark().size.x <= 0.0, "nothing is marked while it stalks")
	await _until(func() -> bool: return b.state == "heavy_tell", 400)
	var m := b.heavy_mark()
	var from := b.global_position.x
	var face := b.facing
	check(m.size.x > 0.0, "the mark is drawn from the tell's first frame (%.2f s in)" % b.state_time)
	check_near(m.position.y, FLOOR_Y, 1.0, "on the ground it stands on")
	var ahead := (m.end.x - from) if face > 0 else (from - m.position.x)
	check_near(ahead, Likeness.HEAVY_REACH, 1.0, "out to the heavy's reach (%.0f px)" % ahead)
	await _until(func() -> bool: return b.state == "heavy", 120)
	var far := 0.0
	var held := true
	for i in 60:
		if b.state != "heavy":
			break
		var r := b.blade_rect()
		far = maxf(far, (r.end.x - from) if face > 0 else (from - r.position.x))
		var k := b.heavy_mark()
		held = held and k.size.x > 0.0 and absf(((k.end.x - from) if face > 0 else (from - k.position.x)) - ahead) < 1.0
		await frames(1)
	check(held, "it holds still where it was drawn while the lunge runs along it")
	check_near(far, Likeness.HEAVY_REACH, 3.0, "and the blade bites that far by the end of the lunge (%.0f px)" % far)
	check(b.heavy_mark().size.x <= 0.0, "the mark is gone once the blow is spent")
