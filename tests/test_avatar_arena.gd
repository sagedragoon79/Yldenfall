extends TestSuite
## The Everbloom's avatar in its throne hall on the new movement (pass 717, design bible
## 6.16 and 8.9). A scripted hero with the practice kit for its door (the Glove, the Rune
## Dagger, the Delver's Pick, the Featherstep Boots, the Deluge, the Elven Stride,
## Emberfall, the Tempest Lance, Wisplight, the Seer's Lens, the Stillstone and the
## Severance) plays, with the real controller in the real sealed hall, each thing the fight
## asks of him. The cleave (a step back), the lunge (a jump back, or a run from 120 px) and
## the pull (a run or a dash against it) held. Three things did not, all older than the new
## jump. A hero on either hanging plank, or at the back of the throne's dais, who only
## walked against the pull was out of reach of everything it has, for as long as he liked,
## with a dagger and two spells to throw down: it cleaved the air under him. Its rain
## stopped 166 px out and was cast at a hero 170 px or more away, so it reached nobody who
## stood still. And reeling or spent, the one opening, it cost a touch.

const HP := 9999
const FLOOR_Y := 320.0
const KIT := ["glove", "rune_dagger", "delvers_pick", "boots", "torrent", "stride", "fire", "thunder", "wisplight", "seers_lens", "stillstone", "severance"]

func _until(cond: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await frames(1)
	return cond.call()

func _world() -> Array:
	TimeStop.reset()
	var w := make_world({}, "evercrown/throne")
	await frames(3)
	var p := w.player
	p.max_hp = HP
	p.hp = HP
	for k: String in p.abilities:
		p.abilities[k] = k in KIT
	p.teleport(cell_feet(10, 19))
	var b: EvilAvatar = null
	for i in 60:
		await frames(1)
		for c in w.room.get_children():
			if c is EvilAvatar:
				b = c
		if b != null:
			break
	await _until(func() -> bool: return b.state == "walk", 300)
	return [w, b]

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

func _jump(p: Player) -> void:
	p.input.jump_pressed = true
	p.input.jump_held = true
	await frames(1)
	p.input.jump_pressed = false


## Sets the avatar at `bx` on the hall's floor and the hero `gap` px west of it.
func _face_off(p: Player, b: EvilAvatar, bx: float, gap: float) -> void:
	# It holds still while he settles, then stands where it was put.
	b.set_state("dormant")
	b.global_position = Vector2(bx, FLOOR_Y)
	b.velocity = Vector2.ZERO
	# He lands first, so no jump's drift carries on from where he is put.
	_still(p)
	await _until(func() -> bool: return p.is_on_floor(), 180)
	await frames(2)
	p.teleport(Vector2(bx - gap, FLOOR_Y))
	# Two frames for its touch to leave where it stood, so nothing stale lands on him.
	await frames(2)
	await _settle(p)
	b.global_position = Vector2(bx, FLOOR_Y)
	b.set_state("walk")
	b.face_player()

func _spikes(w: World) -> Array:
	return w.room.get_children().filter(func(c: Node) -> bool: return c is CrystalSpike)

## Casts the rain at the hero where he stands and plays it out. With `lead` >= 0 he jumps
## that many frames before the spike nearest him stabs; with `run` he runs west once it is
## cast. Returns [what it cost him, spikes cast, how far past him the line ran].
func _rained_on(w: World, b: EvilAvatar, lead: int, run: bool) -> Array:
	var p := w.player
	b.face_player()
	b.set_state("rain_tell")
	await _until(func() -> bool: return b.state == "rain", 100)
	await frames(1)
	var cast := _spikes(w)
	var mine: CrystalSpike = null
	var past := 0.0
	for c: CrystalSpike in cast:
		if mine == null or absf(c.global_position.x - p.global_position.x) < absf(mine.global_position.x - p.global_position.x):
			mine = c
		past = maxf(past, (c.global_position.x - p.global_position.x) * signf(p.global_position.x - b.global_position.x))
	var at: int = -1 if lead < 0 or mine == null else int(round((mine.delay + CrystalSpike.WARN) * 60.0)) - lead
	for i in 400:
		_still(p)
		if run:
			p.input.move_x = -1
		# He holds the jump, as a player does.
		p.input.jump_held = at >= 0 and i > at
		if i == at:
			await _jump(p)
		else:
			await frames(1)
		if b.state == "walk":
			b.set_state("recover")
		if _spikes(w).is_empty():
			break
	_still(p)
	return [HP - p.hp, cast.size(), past]


## He stands at `cell` and only walks against the pull. Until the first thing that costs
## him, the avatar never swings the blade at the air under him; and something costs him.
func _camped(cell: Vector2i, phase2: bool, where: String) -> void:
	var s := await _world()
	var w: World = s[0]
	var b: EvilAvatar = s[1]
	var p := w.player
	if phase2:
		b.hp = roundi(b.max_hp * 0.5) + 2
		b.take_hit(10, Vector2.RIGHT * b.facing)
		check(b.phase == 2, "its second phase")
	p.teleport(cell_feet(cell.x, cell.y))
	await _settle(p)
	var x0 := p.global_position.x
	var y0 := p.global_position.y
	check(y0 < FLOOR_Y - EvilAvatar.BLADE_REACH_UP, "%s is over the blade's reach (%.0f px up)" % [where, FLOOR_Y - y0])
	var swung := 0
	var rains := 0
	var first := -1
	var last := ""
	for i in 12 * 60:
		_still(p)
		if absf(p.global_position.x - x0) > 3.0:
			p.input.move_x = int(signf(x0 - p.global_position.x))
		await frames(1)
		if b.state != last:
			last = b.state
			if last in ["cleave_tell", "lunge_tell"]:
				swung += 1
			if last == "rain":
				rains += 1
		if p.hp < HP:
			first = i
			break
	check(first >= 0, "a hero who only holds %s is struck (%.1f s; he lost %d)" % [where, first / 60.0, HP - p.hp])
	check(swung == 0, "it never swings the blade at the air under him (%d)" % swung)
	check(rains >= 1, "it rains on him there (%d)" % rains)


func test_no_plank_is_out_of_its_reach() -> void:
	await _camped(Vector2i(16, 14), false, "the west plank")


func test_no_plank_is_out_of_its_reach_in_its_second_phase() -> void:
	await _camped(Vector2i(40, 14), true, "the east plank")


func test_the_dais_is_not_out_of_its_reach() -> void:
	await _camped(Vector2i(57, 16), false, "the back of the dais")


func test_the_rain_runs_to_two_spikes_past_him_and_is_jumped_or_run_from() -> void:
	var s := await _world()
	var w: World = s[0]
	var b: EvilAvatar = s[1]
	var p := w.player
	for gap: float in [120.0, 200.0, 400.0]:
		await _face_off(p, b, 760.0, gap)
		var r := await _rained_on(w, b, -1, false)
		check(r[0] > 0, "at %.0f px the rain finds a hero who stands (%d)" % [gap, r[0]])
		check(r[2] >= EvilAvatar.SPIKE_GAP * (EvilAvatar.SPIKES_PAST - 1), "its line runs on past him (%.0f px, %d spikes)" % [r[2], r[1]])
		check(r[1] >= EvilAvatar.SPIKES, "never fewer than %d spikes (%d)" % [EvilAvatar.SPIKES, r[1]])
		for lead in [3, 9, 15]:
			await _face_off(p, b, 760.0, gap)
			r = await _rained_on(w, b, lead, false)
			check(r[0] == 0, "at %.0f px a jump %d frames before the stab clears it (%d)" % [gap, lead, r[0]])
		await _face_off(p, b, 760.0, gap)
		r = await _rained_on(w, b, -1, true)
		check(r[0] == 0, "at %.0f px a run from the cast gets out of its end (%d)" % [gap, r[0]])
	# The whole line is marked on the ground as it is cast, each spike before its own warning.
	await _face_off(p, b, 760.0, 300.0)
	b.set_state("rain_tell")
	await _until(func() -> bool: return b.state == "rain", 100)
	await frames(1)
	var cast := _spikes(w)
	check(cast.size() >= 10 and cast.all(func(c: CrystalSpike) -> bool: return c.marked), "every spike of the line is marked from the cast (%d)" % cast.size())
	check(cast.any(func(c: CrystalSpike) -> bool: return c.delay > 0.5), "though the far ones are more than half a second off")
	check(cast.all(func(c: CrystalSpike) -> bool: return not c.cells().is_empty()), "and every one of them is drawn")


func test_the_rain_rises_from_the_plank_he_stands_on_and_climbs_the_dais() -> void:
	var s := await _world()
	var w: World = s[0]
	var b: EvilAvatar = s[1]
	var p := w.player
	# On the west plank, the avatar well to the east: the spikes about him rise from the
	# plank, the rest from the floor, and none from the other plank.
	b.global_position = Vector2(560, FLOOR_Y)
	b.set_state("walk")
	p.teleport(cell_feet(16, 14))
	await _settle(p)
	var plank_y := p.global_position.y
	b.face_player()
	check(b.over_the_blade(), "on the plank he is over the blade")
	var spots := b.rain_spots()
	var on_plank := spots.filter(func(v: Vector2) -> bool: return absf(v.y - plank_y) < 1.0)
	var on_floor := spots.filter(func(v: Vector2) -> bool: return absf(v.y - FLOOR_Y) < 1.0)
	check(on_plank.size() >= 2 and on_plank.all(func(v: Vector2) -> bool: return absf(v.x - p.global_position.x) <= 80.0), "spikes rise from the plank under him (%d)" % on_plank.size())
	check(on_plank.any(func(v: Vector2) -> bool: return absf(v.x - p.global_position.x) <= 14.0), "one of them where he stands")
	check(on_plank.size() + on_floor.size() == spots.size() and on_floor.size() >= 4, "and the rest from the floor (%d of %d)" % [on_floor.size(), spots.size()])
	# From past the east plank the line runs under that plank, on the floor.
	b.global_position = Vector2(720, FLOOR_Y)
	b.face_player()
	var far := b.rain_spots()
	check(far.any(func(v: Vector2) -> bool: return v.x > 608.0 and v.x < 688.0), "from the east the line passes the east plank")
	check(far.all(func(v: Vector2) -> bool: return v.x < 600.0 or absf(v.y - FLOOR_Y) < 1.0), "and rises from the floor under it, not from the plank he is not on")
	check(far.any(func(v: Vector2) -> bool: return absf(v.y - plank_y) < 1.0 and absf(v.x - p.global_position.x) <= 14.0), "and from his own plank where he stands")
	b.global_position = Vector2(560, FLOOR_Y)
	b.face_player()
	var r := await _rained_on(w, b, -1, false)
	check(r[0] > 0, "standing there costs him (%d)" % r[0])
	p.teleport(cell_feet(16, 14))
	await _settle(p)
	b.set_state("walk")
	r = await _rained_on(w, b, 9, false)
	check(r[0] == 0, "a jump on the plank clears it (%d)" % r[0])
	# Right under him: the line is laid about him.
	b.global_position = Vector2(p.global_position.x + 10.0, FLOOR_Y)
	p.teleport(cell_feet(16, 14))
	await _settle(p)
	b.face_player()
	spots = b.rain_spots()
	check(spots.any(func(v: Vector2) -> bool: return absf(v.y - plank_y) < 1.0 and absf(v.x - p.global_position.x) <= 14.0), "with the avatar right under him a spike still comes where he stands")
	# On the floor, his own ground is the floor even under the other plank.
	p.teleport(Vector2(400, FLOOR_Y))
	await _settle(p)
	b.global_position = Vector2(760, FLOOR_Y)
	b.face_player()
	check(not b.over_the_blade(), "on the floor he is in the blade's reach")
	spots = b.rain_spots()
	check(spots.all(func(v: Vector2) -> bool: return absf(v.y - FLOOR_Y) < 1.0), "from the floor every spike rises from the floor, under the east plank too")
	# East of it, the line climbs the dais and ends on the wall.
	b.global_position = Vector2(700, FLOOR_Y)
	p.teleport(cell_feet(57, 16))
	await _settle(p)
	var dais_y := p.global_position.y
	b.face_player()
	spots = b.rain_spots()
	var up := spots.filter(func(v: Vector2) -> bool: return v.x > 832.0)
	check(up.size() >= 3 and up.all(func(v: Vector2) -> bool: return absf(v.y - dais_y) < 1.0), "the line climbs onto the dais (%d spikes on it)" % up.size())
	check(spots.all(func(v: Vector2) -> bool: return v.x <= b.arena.end.x - 8.0), "and ends at the wall")
	var room := w.room
	check(spots.all(func(v: Vector2) -> bool: return not room.is_solid_at(v + Vector2(0, -6))), "no spike is cast inside stone")


## Reeling or spent it is the opening, and a hero who runs right in to it and cuts until
## it moves again loses nothing. Walking or recovering, its touch costs.
func test_reeling_or_spent_it_costs_nothing_to_touch() -> void:
	var s := await _world()
	var w: World = s[0]
	var b: EvilAvatar = s[1]
	var p := w.player
	for st: String in ["staggered", "burst", "recover", "walk"]:
		await _face_off(p, b, 480.0, 60.0)
		if st == "staggered":
			b.set_state("cleave")
			b.stagger()
			check(b.contact_damage == 0, "the frame a parry opens it, it is free to touch")
		else:
			b.set_state(st)
		var bh := b.hp
		var fr := 0
		while b.state == st and fr < 120:
			_still(p)
			var dx := b.global_position.x - p.global_position.x
			if absf(dx) > 2.0:
				p.input.move_x = int(signf(dx))
			p.input.attack_pressed = fr % 2 == 0
			await frames(1)
			fr += 1
		_still(p)
		var cost := HP - p.hp
		if st in ["staggered", "burst"]:
			check(b.open() or fr > 0, "%s is its opening" % st)
			check(cost == 0, "right against it while %s costs nothing (%d)" % [st, cost])
			check(bh - b.hp >= 2 * 10, "and his cuts land (%d off it)" % (bh - b.hp))
		else:
			check(cost > 0, "right against it while it is in %s costs a touch (%d)" % [st, cost])
		await frames(40)
	check(b.contact_damage == EvilAvatar.TOUCH, "its touch costs again once it moves (%d)" % b.contact_damage)


func test_the_lunge_is_jumped_back_from_and_the_pull_is_run_from() -> void:
	var s := await _world()
	var w: World = s[0]
	var b: EvilAvatar = s[1]
	var p := w.player
	for ph in [1, 2]:
		b.phase = ph
		for gap: float in [80.0, 110.0, 140.0]:
			for back in [false, true]:
				await _face_off(p, b, 520.0, gap)
				b.set_state("lunge_tell")
				var tl := int(round(b.tell(EvilAvatar.LUNGE_TELL) * 60.0))
				for i in 200:
					_still(p)
					if back:
						p.input.move_x = -1
						p.input.jump_held = true
						p.input.jump_pressed = i == tl - 6
					await frames(1)
					if b.state == "walk":
						break
				_still(p)
				if back:
					check(p.hp == HP, "phase %d, %.0f px: a jump back as it drives clears the lunge (%d)" % [ph, gap, HP - p.hp])
				else:
					check(p.hp < HP, "phase %d, %.0f px: the lunge finds a hero who stands (%d)" % [ph, gap, HP - p.hp])
		for gap: float in [60.0, 140.0]:
			for run in [false, true]:
				await _face_off(p, b, 520.0, gap)
				b.set_state("pull_tell")
				for i in 300:
					_still(p)
					if run:
						p.input.move_x = -1
					await frames(1)
					if b.state == "burst":
						await frames(3)
						break
				_still(p)
				if run:
					check(p.hp == HP, "phase %d, %.0f px: a run against the pull clears the burst (%d)" % [ph, gap, HP - p.hp])
				else:
					check(p.hp < HP, "phase %d, %.0f px: the pull and its burst find a hero who stands (%d)" % [ph, gap, HP - p.hp])
				b.set_state("walk")


## The drive is measured as it crouches: it reaches a hero who stands anywhere the lunge
## is chosen from, the ground it will cover is marked from the tell's first frame, and
## leaving mid-tell does not drag the mark or the drive after him (pass 735).
func test_the_lunge_is_aimed_at_him_and_marked_from_its_tell() -> void:
	var s := await _world()
	var w: World = s[0]
	var b: EvilAvatar = s[1]
	var p := w.player
	await _face_off(p, b, 520.0, 140.0)
	check(b.lunge_mark().size.x <= 0.0, "nothing is marked while it walks")
	for ph in [1, 2]:
		b.phase = ph
		for gap: float in [80.0, 110.0, 140.0, 160.0, 168.0]:
			await _face_off(p, b, 520.0, gap)
			var hx := p.global_position.x
			b.set_state("lunge_tell")
			var m := b.lunge_mark()
			check(m.size.x > 0.0, "phase %d, %.0f px: the drive is marked on the tell's first frame" % [ph, gap])
			check_near(m.position.y, FLOOR_Y, 1.0, "phase %d, %.0f px: the mark lies on the floor" % [ph, gap])
			check_near(m.end.x, b.global_position.x - EvilAvatar.LUNGE_NEAR, 1.0, "phase %d, %.0f px: it starts at its own body's edge" % [ph, gap])
			check(m.position.x < hx - 4.0, "phase %d, %.0f px: and runs on past where he stands (%.0f px past)" % [ph, gap, hx - m.position.x])
			var hp0 := p.hp
			for i in 240:
				_still(p)
				await frames(1)
				if b.state in ["recover", "walk"]:
					break
			_still(p)
			check(p.hp < hp0, "phase %d, %.0f px: the drive finds a hero who stands (%d)" % [ph, gap, hp0 - p.hp])
			check(b.lunge_mark().size.x <= 0.0, "phase %d, %.0f px: and the mark is gone once it recovers" % [ph, gap])
			b.set_state("walk")
	# It is driven at where he stood: crossing behind it mid-tell does not turn it.
	b.phase = 1
	await _face_off(p, b, 520.0, 140.0)
	b.set_state("lunge_tell")
	var mark := b.lunge_mark()
	var run := b.lunge_run
	p.teleport(Vector2(620, FLOOR_Y))
	await frames(2)
	check(b.lunge_mark() == mark and is_equal_approx(b.lunge_run, run), "the mark and the drive are held from the tell, not followed after him")
	var x0 := b.global_position.x
	await _until(func() -> bool: return b.state in ["recover", "walk"], 240)
	check_near(x0 - b.global_position.x, run, 6.0, "and the drive ends where it was marked")
	b.set_state("walk")


## The fight's answer to the lunge is a jump, and at close range the jump comes down on
## it: through the drive and the recover after it, its touch costs nothing (pass 735).
func test_a_jump_over_the_lunge_is_not_charged_for_the_landing() -> void:
	var s := await _world()
	var w: World = s[0]
	var b: EvilAvatar = s[1]
	var p := w.player
	for ph in [1, 2]:
		b.phase = ph
		for gap: float in [60.0, 80.0, 100.0]:
			for lead in [6, 10, 14]:
				await _face_off(p, b, 520.0, gap)
				b.set_state("lunge_tell")
				var tl := int(round(b.tell(EvilAvatar.LUNGE_TELL) * 60.0))
				# What it costs him from the frame the drive is spent: the landing alone,
				# whether or not the drive itself caught him on the way up.
				var hp0 := p.hp
				var over := false
				var air := false
				for i in 300:
					_still(p)
					p.input.jump_held = true
					p.input.jump_pressed = i == tl - lead
					await frames(1)
					if not over and b.state == "recover":
						over = true
						hp0 = p.hp
						air = not p.is_on_floor()
					if over and p.is_on_floor() and b.state == "walk":
						break
				_still(p)
				check(air, "phase %d, %.0f px, begun %d frames before the drive: he is still in the air as it is spent" % [ph, gap, lead])
				check(p.hp == hp0, "phase %d, %.0f px, begun %d frames before the drive: coming down on it costs nothing (%d)" % [ph, gap, lead, hp0 - p.hp])
		b.set_state("walk")
	# It is free from the drive's first frame to the end of the recover after it, and no longer.
	b.phase = 1
	await _face_off(p, b, 520.0, 60.0)
	b.set_state("lunge_tell")
	await _until(func() -> bool: return b.state == "lunge", 100)
	check(b.harmless_to_touch(), "it is free to touch the frame the drive begins")
	await _until(func() -> bool: return b.state == "recover", 100)
	check(b.harmless_to_touch(), "and through the recover after it")
	check(not b.open(), "though it is not its opening: the plate still halves a blow to its front")
	await _until(func() -> bool: return b.state == "walk", 180)
	check(not b.harmless_to_touch(), "once it stalks again its touch costs")
	# Walking into it at any other time still costs a touch.
	b.phase = 1
	await _face_off(p, b, 520.0, 40.0)
	b.set_state("walk")
	var hp1 := p.hp
	for i in 60:
		_still(p)
		p.input.move_x = 1
		await frames(1)
	_still(p)
	check(p.hp < hp1, "walking into it while it stalks still costs a touch (%d)" % (hp1 - p.hp))


## The blade is not swung where there is no room to step back out of its arc (pass 752).
## Cornered - his back against the hall's west wall, or against the west face of the throne's
## dais - the cleave could not be answered at all: a step back and a dash have no floor, and
## in the second phase the swing that comes back catches a jump as it lands, so of 34 jump
## timings across the tell not one cleared it. The avatar now heaves off to arm's length
## and the blow it has there is the lunge, which a jump answers in both phases.
func test_the_blade_is_not_swung_where_there_is_no_room_to_step_back() -> void:
	var s := await _world()
	var w: World = s[0]
	var b: EvilAvatar = s[1]
	var p := w.player
	# What "cornered" measures: the open floor behind him, away from the avatar.
	await _face_off(p, b, 520.0, 170.0)
	check(b.room_behind() >= EvilAvatar.CORNER_ROOM and not b.cornered(), "out in the hall he has room behind him (%.0f px)" % b.room_behind())
	p.teleport(Vector2(30.0, FLOOR_Y))
	await _settle(p)
	b.face_player()
	check(b.room_behind() < 16.0 and b.cornered(), "against the west wall he has none (%.0f px)" % b.room_behind())
	p.teleport(Vector2(820.0, FLOOR_Y))
	await _settle(p)
	b.global_position = Vector2(700.0, FLOOR_Y)
	b.face_player()
	check(b.cornered(), "and none against the dais's west face (%.0f px)" % b.room_behind())
	# In both phases, at both corners: it never swings, it keeps off, and what it does
	# instead still costs a hero who stands there.
	for ph in [1, 2]:
		for corner: Array in [["the west wall", 30.0, 110.0], ["the dais's west face", 820.0, 740.0]]:
			b.set_state("dormant")
			b.global_position = Vector2(corner[2], FLOOR_Y)
			b.phase = ph
			b.hp = b.max_hp if ph == 1 else roundi(b.max_hp * 0.4)
			p.teleport(Vector2(corner[1], FLOOR_Y))
			await _settle(p)
			b.set_state("walk")
			b.face_player()
			var swung := 0
			var others := 0
			var farthest := 0.0
			var hurt := false
			var last := ""
			for i in 10 * 60:
				_still(p)
				# He holds his corner: a cornered hero is what this asks about.
				if absf(p.global_position.x - corner[1]) > 3.0:
					p.input.move_x = int(signf(corner[1] - p.global_position.x))
				await frames(1)
				if b.state != last:
					last = b.state
					if last == "cleave_tell":
						swung += 1
					elif last in ["lunge_tell", "rain_tell", "pull_tell"]:
						others += 1
				if b.state == "walk":
					farthest = maxf(farthest, absf(b.global_position.x - p.global_position.x))
				if p.hp < HP:
					hurt = true
					p.hp = HP
			_still(p)
			check(swung == 0, "phase %d, at %s: it never swings the blade at him (%d)" % [ph, corner[0], swung])
			check(others >= 2, "phase %d, at %s: it answers him with what he can answer (%d attacks)" % [ph, corner[0], others])
			check(farthest >= EvilAvatar.KEEP_OFF - 8.0, "phase %d, at %s: it heaves off past the blade's reach (%.0f px)" % [ph, corner[0], farthest])
			check(hurt, "phase %d, at %s: and holding the corner still costs him" % [ph, corner[0]])
	# Out in the hall, where the step back has floor, the blade comes out as it always did.
	for ph in [1, 2]:
		b.phase = ph
		b.hp = b.max_hp if ph == 1 else roundi(b.max_hp * 0.4)
		await _face_off(p, b, 520.0, 40.0)
		var seen := 0
		var last2 := ""
		for i in 8 * 60:
			_still(p)
			if absf(p.global_position.x - 480.0) > 3.0:
				p.input.move_x = int(signf(480.0 - p.global_position.x))
			await frames(1)
			if b.state != last2:
				last2 = b.state
				if last2 == "cleave_tell":
					seen += 1
			p.hp = HP
		_still(p)
		check(seen >= 1, "phase %d: on open floor it cleaves as before (%d)" % [ph, seen])
	# And the step back it asks for answers it there, in both phases.
	for ph in [1, 2]:
		for answer in [false, true]:
			b.phase = ph
			b.hp = b.max_hp if ph == 1 else roundi(b.max_hp * 0.4)
			await _face_off(p, b, 520.0, 40.0)
			b.set_state("cleave_tell")
			for i in 200:
				_still(p)
				if answer:
					p.input.move_x = -1
				await frames(1)
				if b.state in ["walk", "recover"] and i > 4:
					break
			_still(p)
			if answer:
				check(p.hp == HP, "phase %d: a step back off open floor clears the cleave (%d)" % [ph, HP - p.hp])
			else:
				check(p.hp < HP, "phase %d: standing in the arc costs him (%d)" % [ph, HP - p.hp])
			p.hp = HP
		b.set_state("walk")
	# The second swing does not come back at a hero who is cornered by the time of the first.
	b.phase = 2
	b.hp = roundi(b.max_hp * 0.4)
	b.set_state("dormant")
	b.global_position = Vector2(110.0, FLOOR_Y)
	p.teleport(Vector2(30.0, FLOOR_Y))
	await _settle(p)
	b.face_player()
	b.set_state("cleave_tell")
	var twice := false
	for i in 200:
		_still(p)
		await frames(1)
		if b.state == "cleave" and b._second:
			twice = true
		if b.state in ["walk", "recover"] and i > 4:
			break
	_still(p)
	check(not twice, "cornered, the first swing is its last")
