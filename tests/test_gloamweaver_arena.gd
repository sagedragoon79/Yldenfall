extends TestSuite
## Gloamweaver's chapel on the new movement (pass 711, design bible 6.16 and 8.3). A scripted
## hero with what the critical path gives by her chapel (the Climbing Glove, the Rune Dagger
## and the Delver's Pick) plays, with the real controller in the real sealed arena, each
## thing the fight asks of him: a side ledge climbed off its wall, the sweep walked out of or
## jumped, the pounce left behind, the web's thread stepped out of, and the one opening: the
## widow fallen from the vault. The arena held. Two things in the fight did not. Her web
## caught him and did nothing: its pull was a tug he walked out of, and it let go on its own.
## Now it holds him, a slash cuts it and she falls with it and lies open, and uncut she rides
## it down onto him. And fallen she still hurt to touch, so running in to the opening cost a
## hit: fallen, and until she is on her legs again, she does not.

const ARENA_ROOM := "haar/sunken_chapel"
const FLOOR_Y := 320.0
const SIDE_Y := 240.0
const MID_Y := 176.0
const WIDTH := 960.0
const HP := 9999


func _until(cond: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await frames(1)
	return cond.call()

func _boss_world() -> Array:
	var w := make_world({}, ARENA_ROOM)
	await frames(3)
	var p := w.player
	p.max_hp = HP
	p.hp = HP
	for k: String in p.abilities:
		p.abilities[k] = k in ["glove", "delvers_pick", "rune_dagger"]
	p.teleport(cell_feet(10, 19))
	var f: Gloamweaver = null
	for i in 60:
		await frames(1)
		f = runner.get_tree().get_first_node_in_group("boss") as Gloamweaver
		if f != null:
			break
	await _until(func() -> bool: return f.state == "stalk", 300)
	f.set_state("dormant")
	return [w, f]

func _still(p: Player) -> void:
	p.input.move_x = 0
	p.input.down = false
	p.input.up = false
	p.input.attack_pressed = false
	p.input.jump_pressed = false
	p.input.jump_held = false

func _place(f: Gloamweaver, p: Player, fx: float, px: float, py: float, phase := 1, ceil := false) -> void:
	f.on_ceiling = ceil
	f.global_position = Vector2(fx, f.ceiling_y() if ceil else f.floor_y())
	f.set_state("dormant")
	f.hp = Gloamweaver.MAX_HP
	f.phase = phase
	p.teleport(Vector2(px, py))
	_still(p)
	await frames(20)
	p.hp = HP

func _climb(p: Player, side: int, wait: int, hold: int) -> Vector2:
	p.input.move_x = side
	p.input.jump_pressed = true
	p.input.jump_held = true
	var kicked := false
	var touched := -1
	for i in 150:
		await frames(1)
		p.input.jump_pressed = false
		if not kicked and p.wall_dir == side and not p.is_on_floor():
			if touched < 0:
				touched = i
			if i - touched >= wait:
				p.input.jump_pressed = true
				p.input.move_x = hold
				kicked = true
		if i > 6 and p.is_on_floor():
			break
	_still(p)
	return p.global_position


## Closes on the fallen widow, stops `stop` px from her middle and cuts until she stirs.
## Returns [cuts landed, health dealt].
func _punish(p: Player, f: Gloamweaver, stop: float) -> Array:
	var hp0 := f.hp
	var last := f.hp
	var hits := 0
	var fr := 0
	while f.state == "dropped" and fr < 200:
		var dx := f.global_position.x - p.global_position.x
		var toward := int(signf(dx)) if absf(dx) > 1.0 else p.facing
		if absf(dx) > stop:
			p.input.move_x = toward
			p.input.attack_pressed = false
		else:
			p.input.move_x = toward if p.facing != toward else 0
			p.input.attack_pressed = fr % 2 == 0
		await frames(1)
		fr += 1
		if f.hp < last:
			hits += 1
			last = f.hp
	_still(p)
	return [hits, hp0 - f.hp]


## Hangs her from the vault at `fx` and throws a web at the hero where he stands.
func _web(f: Gloamweaver, p: Player, fx: float, px: float) -> void:
	await _place(f, p, fx, px, FLOOR_Y, 2, true)
	f.web_target = p.global_position + Vector2(0, -16)
	f.set_state("web_tell")


## The side ledges stand 80 px over the floor against a 68.6 px jump, so each is climbed off
## the wall beside it. A wall jump throws him 110 to 200 px clear, and the ledges run from 80
## to 208 px off their walls: let go or held toward the ledge, he lands on it.
func test_a_side_ledge_is_climbed_off_its_wall() -> void:
	var s := await _boss_world()
	var w: World = s[0]
	var f: Gloamweaver = s[1]
	var p := w.player
	for side: int in [-1, 1]:
		var name := "west" if side < 0 else "east"
		var made := 0
		var tried := 0
		var back := 0
		for start: Array in [[45.0, false, [4, 6, 10, 16]], [90.0, true, [0, 2, 6, 10]]]:
			for wait: int in start[2]:
				for hold: int in [-1, 0, 1]:
					var sx: float = start[0] if side < 0 else WIDTH - float(start[0])
					await _place(f, p, 480.0, sx, FLOOR_Y)
					if start[1]:
						p.input.move_x = side
						await _until(func() -> bool: return (p.global_position.x - (62.0 if side < 0 else WIDTH - 62.0)) * side > 0.0, 120)
					var at := await _climb(p, side, wait, hold)
					var on := absf(at.y - SIDE_Y) < 1.0
					if hold == side:
						back += 1 if on else 0
					else:
						tried += 1
						made += 1 if on else 0
		check(made == tried and tried == 16, "%s ledge: a jump at the wall and a wall jump lands on it, standing or running, kicked early or late, let go or held toward it (%d of %d)" % [name, made, tried])
		check(back == 0, "steering back at the wall he comes down beside it, short of the ledge (%d landed)" % back)
	await _place(f, p, 480.0, 150.0, FLOOR_Y)
	p.input.jump_pressed = true
	p.input.jump_held = true
	await frames(1)
	p.input.jump_pressed = false
	await frames(8)
	await _until(func() -> bool: return p.is_on_floor(), 90)
	_still(p)
	check(absf(p.global_position.y - FLOOR_Y) < 1.0, "a jump straight up from beneath a side ledge comes back to the floor")
	# The high ledge in the middle is 160 px off and 64 px up: out of reach at her chapel.
	for from: float in [200.0, 215.0, 222.0]:
		await _place(f, p, 480.0, 110.0, SIDE_Y)
		p.input.move_x = 1
		await _until(func() -> bool: return p.global_position.x >= from, 120)
		p.input.jump_pressed = true
		p.input.jump_held = true
		for i in 120:
			await frames(1)
			p.input.jump_pressed = false
			if i > 6 and p.is_on_floor():
				break
		_still(p)
		check(absf(p.global_position.y - FLOOR_Y) < 1.0, "a running jump off the side ledge's end at x %d does not make the high ledge: it is the Featherstep Boots' (lands at %.0f, %.0f)" % [from, p.global_position.x, p.global_position.y])


## The sweep reaches 62 px along the floor and 28 px up it: walked out of from its far half,
## or jumped from anywhere in it. In phase 3 its tell is 0.41 s and the jump must come early.
func test_the_sweep_is_walked_out_of_or_jumped() -> void:
	var s := await _boss_world()
	var w: World = s[0]
	var f: Gloamweaver = s[1]
	var p := w.player
	for phase: int in [1, 3]:
		var walked := 0
		var jumped := 0
		for d: float in [50.0, 66.0]:
			for react: int in ([0, 10, 20] if phase == 1 else [0, 10]):
				await _place(f, p, 480.0, 480.0 - d, FLOOR_Y, phase)
				f.facing = -1
				f.set_state("sweep_tell")
				await frames(react)
				p.input.move_x = -1
				await _until(func() -> bool: return f.state == "recover", 200)
				_still(p)
				walked += 1 if p.hp == HP else 0
		for d: float in [30.0, 50.0, 66.0]:
			for react: int in ([10, 16, 22, 28] if phase == 1 else [10, 16]):
				await _place(f, p, 480.0, 480.0 - d, FLOOR_Y, phase)
				f.facing = -1
				f.set_state("sweep_tell")
				await frames(react)
				p.input.jump_pressed = true
				p.input.jump_held = true
				await frames(1)
				p.input.jump_pressed = false
				await _until(func() -> bool: return f.state == "recover", 200)
				_still(p)
				jumped += 1 if p.hp == HP else 0
		check(walked == (6 if phase == 1 else 4), "phase %d: from 50 px or more he walks out of the sweep (%d)" % [phase, walked])
		check(jumped == (12 if phase == 1 else 6), "phase %d: a jump clears it from 30 to 66 px off (%d)" % [phase, jumped])
		await _place(f, p, 480.0, 440.0, FLOOR_Y, phase)
		f.facing = -1
		f.set_state("sweep_tell")
		await _until(func() -> bool: return f.state == "recover", 200)
		check(p.hp < HP, "phase %d: standing in it, he is swept (lost %d)" % [phase, HP - p.hp])


## The pounce lands where he stood as its tell ended: he walks on, away from her.
func test_the_pounce_is_walked_away_from_and_a_ledge_is_no_perch() -> void:
	var s := await _boss_world()
	var w: World = s[0]
	var f: Gloamweaver = s[1]
	var p := w.player
	for phase: int in [1, 3]:
		var clear := 0
		for d: float in [100.0, 200.0, 300.0]:
			for react: int in [0, 15, 30]:
				await _place(f, p, 600.0, 600.0 - d, FLOOR_Y, phase)
				f.facing = -1
				f.set_state("pounce_tell")
				await frames(react)
				p.input.move_x = -1
				await _until(func() -> bool: return f.state == "recover", 200)
				_still(p)
				clear += 1 if p.hp == HP else 0
		check(clear == 9, "phase %d: walking away from her, 0 to 0.5 s into the tell, the pounce lands behind him (%d of 9)" % [phase, clear])
		await _place(f, p, 600.0, 400.0, FLOOR_Y, phase)
		f.facing = -1
		f.set_state("pounce_tell")
		await _until(func() -> bool: return f.state == "recover", 200)
		check(p.hp < HP, "phase %d: standing still, she lands on him (lost %d)" % [phase, HP - p.hp])
	# A side ledge is no rest: she pounces from under it and her leap carries her up to him.
	await _place(f, p, 700.0, 150.0, SIDE_Y, 1)
	f.set_state("stalk")
	await _until(func() -> bool: return p.hp < HP, 900)
	check(p.hp < HP, "a hero who stands on a side ledge in phase 1 is reached within 15 s (lost %d)" % (HP - p.hp))


## The web. Its thread marks where he stands for 0.6 s; he steps out of it. Caught, the
## strand holds him: he cannot walk out of it. A slash cuts it and she falls with it, limp,
## and lies open where she lands; uncut, she rides it down onto him.
func test_the_web_is_stepped_out_of_or_cut() -> void:
	var s := await _boss_world()
	var w: World = s[0]
	var f: Gloamweaver = s[1]
	var p := w.player
	var free := 0
	for dx: float in [0.0, 80.0, 160.0]:
		for react: int in [0, 15, 30]:
			await _web(f, p, 480.0, 480.0 - dx)
			await frames(react)
			p.input.move_x = -1
			var caught := false
			for i in 200:
				await frames(1)
				if f.state == "reel":
					caught = true
				if f.state == "hang" or caught:
					break
			_still(p)
			free += 0 if caught else 1
			f.set_state("dormant")
	check(free == 9, "a hero who walks on, 0 to 0.5 s into the thread, is not caught (%d of 9)" % free)
	# Caught, he is held: walking against the strand he is still drawn in.
	await _web(f, p, 480.0, 360.0)
	var held := await _until(func() -> bool: return f.state == "reel", 200)
	check(held, "standing in the thread, he is caught")
	var x0 := p.global_position.x
	p.input.move_x = -1
	await frames(30)
	check(f.state == "reel" and p.global_position.x > x0 - 20.0, "walking against the strand for half a second he gets nowhere (%.0f px)" % (x0 - p.global_position.x))
	check(not f.reel_taut(), "the strand is not yet taut")
	_still(p)
	await _until(func() -> bool: return f.reel_taut(), 60)
	check(f.reel_taut() and Gloamweaver.REEL_TIME - f.state_time >= Enemy.MIN_TELEGRAPH - 0.02, "taut, it shivers for the last %.2f s: the tell that she is coming down it" % (Gloamweaver.REEL_TIME - f.state_time))
	# Uncut, she rides it down onto him, and lands on her legs: no opening.
	var rode := await _until(func() -> bool: return f.state == "ride", 60)
	var to := p.global_position.x
	await _until(func() -> bool: return f.state != "ride", 120)
	check(rode and f.state == "recover" and absf(f.global_position.x - to) < 4.0 and absf(f.global_position.y - f.floor_y()) < 1.0, "uncut, she rides the strand down onto where it held him (%s at %.0f, him at %.0f)" % [f.state, f.global_position.x, to])
	check(p.hp < HP and not f.punishable() and not f.limp and f.contact_damage == Gloamweaver.CONTACT, "and he is struck by a widow on her legs, with no opening (lost %d)" % (HP - p.hp))
	await _until(func() -> bool: return f.state == "climb", 120)
	check(f.state == "climb", "then she climbs back to the vault")
	# A run from the moment she lets go is out from under her.
	await _web(f, p, 480.0, 360.0)
	await _until(func() -> bool: return f.state == "ride", 300)
	p.input.move_x = -1
	await _until(func() -> bool: return f.state != "ride", 120)
	_still(p)
	check(p.hp == HP, "a hero who runs the frame she lets go is out from under her (lost %d)" % (HP - p.hp))
	f.set_state("dormant")
	# Cut, she falls with it, wherever he stands, and it costs him nothing.
	for dx: float in [0.0, 60.0, 120.0, 165.0]:
		for late: int in [0, 20, 45]:
			await _web(f, p, 480.0, 480.0 - dx)
			await _until(func() -> bool: return f.state == "reel", 200)
			await frames(late)
			p.input.attack_pressed = true
			var fell := await _until(func() -> bool: return f.state == "drop", 8)
			_still(p)
			check(fell and f.limp and f.contact_damage == 0, "%d px off, a slash %d frames into the reel cuts the strand and she falls, limp" % [dx, late])
			var x := p.global_position.x
			await frames(3)
			check(absf(p.global_position.x - x) < 2.0, "and the pull stops")
			await _until(func() -> bool: return f.state == "dropped", 120)
			check(f.punishable() and p.hp == HP, "she lies open where she hung, and the fall costs him nothing (lost %d)" % (HP - p.hp))
			var r := await _punish(p, f, 44.0)
			check(int(r[0]) >= 3 and p.hp == HP, "he runs to her and cuts her %d times before she stirs, three or more (lost %d)" % [r[0], HP - p.hp])
			f.set_state("dormant")
	# The Stride's dash still breaks free, and fells nothing.
	await _web(f, p, 480.0, 360.0)
	await _until(func() -> bool: return f.state == "reel", 200)
	p.abilities.stride = true
	p.input.dash_pressed = true
	await frames(2)
	p.input.dash_pressed = false
	check(f.state == "hang" and not f.limp, "with the Stride, a dash breaks the strand and she stays in the vault (%s)" % f.state)
	p.abilities.stride = false


## The opening. She shivers 0.6 s over him and drops; he steps out and cuts her where she
## lies. Fallen, she does not hurt to touch, until she is on her legs again.
func test_the_fallen_widow_does_not_hurt_to_touch() -> void:
	var s := await _boss_world()
	var w: World = s[0]
	var f: Gloamweaver = s[1]
	var p := w.player
	check(f.contact_damage == Gloamweaver.CONTACT and Gloamweaver.CONTACT == 18, "on her legs she hurts to touch (%d)" % f.contact_damage)
	for phase: int in [2, 3]:
		for react: int in [0, 10, 20, 30]:
			await _place(f, p, 480.0, 480.0, FLOOR_Y, 2, true)
			f.set_state("drop_tell")
			f.phase = phase
			await frames(react)
			p.input.move_x = -1
			await _until(func() -> bool: return absf(p.global_position.x - 480.0) > 70.0 or f.state == "dropped", 200)
			p.input.move_x = 0
			await _until(func() -> bool: return f.state == "dropped", 200)
			check(p.hp == HP and f.limp and f.contact_damage == 0, "phase %d: stepping out %d frames into her shiver, the drop misses, and she lies limp" % [phase, react])
			# He runs right into her and cuts from inside her legs.
			var r := await _punish(p, f, 10.0)
			check(int(r[0]) >= 4 and p.hp == HP, "he runs in until he stands in her and cuts %d times, unhurt (lost %d)" % [r[0], HP - p.hp])
			var full := roundi(p.slash_damage * p.melee_mult * Gloamweaver.DROPPED_BONUS)
			check(int(r[1]) >= (full - 1) * int(r[0]), "each cut lands at one and a half (%d dealt)" % r[1])
			f.set_state("dormant")
	# Standing under the drop still costs him, and so does the falling body.
	await _place(f, p, 480.0, 480.0, FLOOR_Y, 2, true)
	f.set_state("drop_tell")
	await _until(func() -> bool: return f.state == "dropped", 200)
	check(p.hp < HP, "standing under her shiver, she lands on him (lost %d)" % (HP - p.hp))
	# Phase 2: he stands in her as she gathers herself and climbs; she hurts again in the vault.
	await _place(f, p, 480.0, 560.0, FLOOR_Y, 2, true)
	f.set_state("drop_tell")
	await _until(func() -> bool: return f.state == "dropped", 200)
	p.teleport(Vector2(480.0, FLOOR_Y))
	await _until(func() -> bool: return f.state == "climb", 200)
	await frames(20)
	check(p.hp == HP and f.limp, "standing in her as she lies and as she starts up her thread costs nothing (lost %d)" % (HP - p.hp))
	await _until(func() -> bool: return f.state == "hang", 200)
	await frames(2)
	check(not f.limp and f.contact_damage == Gloamweaver.CONTACT, "hanging in the vault again, she hurts to touch")
	f.set_state("dormant")
	# Phase 3: she gathers her legs for 0.65 s, still harmless, then stalks and hurts.
	await _place(f, p, 480.0, 560.0, FLOOR_Y, 2, true)
	f.set_state("drop_tell")
	f.phase = 3
	await _until(func() -> bool: return f.state == "dropped", 200)
	p.teleport(Vector2(480.0, FLOOR_Y))
	await _until(func() -> bool: return f.state == "recover", 200)
	await frames(roundi(Gloamweaver.RECOVER * 60.0) - 4)
	check(f.state == "recover" and p.hp == HP, "phase 3: gathering her legs under her, she still costs nothing to stand in")
	await _until(func() -> bool: return f.state == "stalk", 30)
	await _until(func() -> bool: return p.hp < HP, 90)
	check(f.contact_damage == Gloamweaver.CONTACT and p.hp < HP, "stalking again, the widow he stands in hurts (lost %d)" % (HP - p.hp))
	# A recovery that follows no fall (after a sweep) hurts to touch as ever.
	await _place(f, p, 480.0, 700.0, FLOOR_Y, 1)
	f.set_state("recover")
	await frames(3)
	check(f.contact_damage == Gloamweaver.CONTACT and not f.limp, "a recovery that follows no fall hurts to touch as ever")


## Stands the hero on the high ledge (the Featherstep Boots' on a return or in the rush) with
## her stalking the floor, and plays `secs`. Returns [health lost, states she passed through].
func _perch(f: Gloamweaver, p: Player, phase: int, px: float, py: float, secs: float) -> Array:
	await _place(f, p, 700.0, px, py, phase)
	f._next_hang = "web"
	f._last = ""
	f.set_state("stalk")
	var seen := {}
	for i in int(secs * 60.0):
		await frames(1)
		seen[f.state] = true
	return [HP - p.hp, seen]


## Pass 729. The high ledge stands 144 px over the floor and her leap carries her 70: with the
## Boots a hero stood on it out of reach of everything she does on the floor, in phases 1 and
## 3. Now she goes up her thread after him and hunts him from the vault, and comes down when
## he does. Where she will land is marked from the tell's first frame, as wide as what lands,
## on the floor and on the ledge she falls through.
func test_the_high_ledge_is_no_perch() -> void:
	var s := await _boss_world()
	var w: World = s[0]
	var f: Gloamweaver = s[1]
	var p := w.player
	p.abilities.boots = true
	for phase: int in [1, 3]:
		var r := await _perch(f, p, phase, 480.0, MID_Y, 20.0)
		check(absf(p.global_position.y - MID_Y) < 1.0 or r[0] > 0, "phase %d: the hero stands on the high ledge" % phase)
		check(r[1].has("climb") and r[1].has("hang"), "phase %d: she goes up her thread after a hero on the high ledge" % phase)
		check(r[1].has("web") and r[1].has("drop"), "phase %d: from the vault she throws her web at him and drops on him" % phase)
		check(not r[1].has("pounce") and not r[1].has("sweep"), "phase %d: she does not leap or sweep at a hero she cannot reach" % phase)
		check(r[0] >= 2 * 18, "phase %d: standing there for 20 s costs him (lost %d)" % [phase, r[0]])
		check(f.phase == phase, "phase %d: she is in the phase she was in" % phase)
	# A side ledge and the floor are in her leap's reach: she stays down.
	for at: Array in [[110.0, SIDE_Y, "a side ledge"], [300.0, FLOOR_Y, "the floor"]]:
		var r := await _perch(f, p, 1, at[0], at[1], 12.0)
		check(not r[1].has("climb") and not r[1].has("hang"), "with him on %s she stays on the floor" % at[2])
	# Up after him, she comes down when he does: a drop, and she stalks again.
	for phase: int in [1, 3]:
		await _place(f, p, 700.0, 480.0, MID_Y, phase)
		f._next_hang = "web"
		f.set_state("stalk")
		await _until(func() -> bool: return f.state == "hang", 400)
		check(f.on_ceiling, "phase %d: she hangs in the vault" % phase)
		p.teleport(Vector2(200.0, FLOOR_Y))
		p.hp = HP
		var webbed := false
		for i in 900:
			await frames(1)
			webbed = webbed or f.state == "web_tell"
			# He walks out from under her as she shivers.
			p.input.move_x = -1 if f.state in ["drop_tell", "drop"] and p.global_position.x > 60.0 else 0
			if f.state == "stalk":
				break
		_still(p)
		check(f.state == "stalk" and not f.on_ceiling and absf(f.global_position.y - f.floor_y()) < 1.0, "phase %d: with him on the floor again she drops and stalks the floor (%s)" % [phase, f.state])
		check(not webbed, "phase %d: she throws no web on her way down" % phase)
	# The drop is marked on the ground he stands on, from the first frame (pass 745).
	await _place(f, p, 480.0, 470.0, MID_Y, 1, true)
	f.set_state("drop_tell")
	await frames(1)
	var marks := f.landing_marks()
	check(marks.size() == 1, "a drop onto the high ledge is marked once, on the plank it lands on (%d)" % marks.size())
	if marks.size() == 1:
		check(is_equal_approx(marks[0].size.x, 60.0) and is_equal_approx(marks[0].position.y, MID_Y) and is_equal_approx(marks[0].get_center().x, 480.0), "the mark is 60 px, as wide as what lands, on the plank under her, from the first frame (%s)" % marks[0])
		var b := p.body_rect()
		check(marks[0].position.x <= b.position.x and marks[0].end.x >= b.end.x, "the mark is under his feet")
	await _until(func() -> bool: return f.state == "dropped", 200)
	check(p.hp < HP, "standing under the drop on the ledge costs him (lost %d)" % (HP - p.hp))
	check(f.landing_marks().is_empty(), "fallen, nothing is marked")
	# Off the ledge's mark as she shivers, the drop misses.
	for react: int in [0, 10, 20]:
		await _place(f, p, 480.0, 470.0, MID_Y, 1, true)
		f.set_state("drop_tell")
		await frames(react)
		p.input.move_x = -1
		await _until(func() -> bool: return f.state == "dropped", 200)
		_still(p)
		check(p.hp == HP, "walking off the mark %d frames into her shiver, the drop misses (lost %d)" % [react, HP - p.hp])
	# Over the ledge's end the mark is cut to its planks; clear of every ledge only the floor.
	await _place(f, p, 384.0, 200.0, FLOOR_Y, 2, true)
	f.set_state("drop_tell")
	await frames(1)
	marks = f.landing_marks()
	check(marks.size() == 2 and is_equal_approx(marks[1].position.x, 384.0) and is_equal_approx(marks[1].size.x, 30.0), "over the ledge's end the mark is cut to its planks (%s)" % [marks])
	await _place(f, p, 300.0, 200.0, FLOOR_Y, 2, true)
	f.set_state("drop_tell")
	await frames(1)
	check(f.landing_marks().size() == 1, "clear of every ledge only the floor is marked")
	# The ride is marked where it holds him, for the taut 0.35 s.
	await _web(f, p, 480.0, 400.0)
	await _until(func() -> bool: return f.state == "reel", 200)
	check(f.landing_marks().is_empty(), "held, before the strand is taut, nothing is marked")
	await _until(func() -> bool: return f.reel_taut(), 200)
	marks = f.landing_marks()
	check(marks.size() >= 1 and is_equal_approx(marks[0].size.x, 60.0) and absf(marks[0].get_center().x - p.global_position.x) < 1.0, "taut, the floor is marked 60 px wide where it holds him (%s)" % [marks])
	await _until(func() -> bool: return f.state == "recover", 200)
	check(p.hp < HP, "and she rides it down onto him")
	# She shivers for a drop only once she is over him: a hero who stands still is under it.
	for off: float in [-150.0, 100.0]:
		await _place(f, p, 480.0, 480.0 + off, FLOOR_Y, 2, true)
		f._next_hang = "drop"
		f.set_state("hang")
		await _until(func() -> bool: return f.state == "drop_tell", 400)
		check(f.state == "drop_tell" and absf(f.global_position.x - p.global_position.x) <= Gloamweaver.DROP_OVER, "hung %d px off, she creeps over him before she shivers (%.0f px off)" % [absf(off), absf(f.global_position.x - p.global_position.x)])
		var m := f.landing_marks()
		var hb := p.body_rect()
		check(m.size() >= 1 and m[0].position.x <= hb.position.x and m[0].end.x >= hb.end.x, "and the floor's mark is under his feet")
		await _until(func() -> bool: return f.state == "dropped", 200)
		check(p.hp < HP, "standing still he is under the drop (lost %d)" % (HP - p.hp))
	# A hero who keeps running is never under her: she gives up and drops where she hangs.
	await _place(f, p, 480.0, 120.0, FLOOR_Y, 2, true)
	f._next_hang = "drop"
	f.set_state("hang")
	var dir := 1
	for i in 400:
		if p.global_position.x > 860.0:
			dir = -1
		elif p.global_position.x < 100.0:
			dir = 1
		p.input.move_x = dir
		await frames(1)
		if f.state == "dropped":
			break
	_still(p)
	check(f.state == "dropped" and p.hp == HP, "a hero who keeps running is not caught, and she drops all the same (%s, lost %d)" % [f.state, HP - p.hp])
	# Her second phase finds her already in the vault: she stays, and can be struck.
	await _place(f, p, 700.0, 480.0, MID_Y, 1)
	f.set_state("stalk")
	await _until(func() -> bool: return f.state == "hang", 400)
	f.hp = int(Gloamweaver.MAX_HP * 0.66) + 1
	f.take_hit(5, Vector2.RIGHT)
	check(f.phase == 2 and f.state != "climb", "her second phase finds her in the vault already: she does not climb again (%s)" % f.state)
	# Fallen in phase 1 when it comes, she lies out her time before she climbs.
	await _place(f, p, 480.0, 300.0, FLOOR_Y, 1)
	f.limp = true
	f.set_state("dropped")
	f.hp = int(Gloamweaver.MAX_HP * 0.66) + 1
	await frames(2)
	f.take_hit(5, Vector2.RIGHT)
	await frames(2)
	check(f.phase == 2 and f.state == "dropped", "her second phase does not cut the opening short (%s)" % f.state)
	await _until(func() -> bool: return f.state == "climb", 200)
	check(f.state == "climb", "she climbs once she has lain her time")
	p.abilities.boots = false


## Pass 745. The high ledge is no perch (pass 729) because she comes up after him; but what
## she brought up there went past him. The drop and the ride fell through the plank he stood
## on to the chapel floor 130 px below: he paid her touch on the way past instead of the
## landing's blow, and the opening she left - the one thing the fight is won with - lay where
## he could not reach it (0 cuts from the ledge, measured). Now what comes down from the vault
## ends on the ground he is standing on: it lands on his plank, the landing is the blow, she
## lies open under his blade, and from a plank she goes back up her thread rather than
## stalking the air. A hero on the floor under a plank is still come down on through it.
func test_what_comes_down_ends_on_the_ground_he_stands_on() -> void:
	var s := await _boss_world()
	var w: World = s[0]
	var f: Gloamweaver = s[1]
	var p := w.player
	p.abilities.boots = true
	# The high ledge, 144 px over the floor.
	await _place(f, p, 480.0, 480.0, MID_Y, 1, true)
	f.set_state("drop_tell")
	var touched := 0
	var state_at_hit := ""
	var hp0 := p.hp
	for i in 300:
		await frames(1)
		if p.hp < hp0:
			if state_at_hit == "":
				state_at_hit = f.state
			touched += 1
			hp0 = p.hp
		if f.state == "dropped":
			break
	check(f.state == "dropped" and is_equal_approx(f.global_position.y, MID_Y - Gloamweaver.BODY_H), "the drop ends on the plank he stands on, not the floor below it (y %.0f, plank %.0f)" % [f.global_position.y, MID_Y])
	check(state_at_hit == "dropped" and touched == 1, "what hits him is the landing, once, and not her touch on the way past (%d hits, first in '%s')" % [touched, state_at_hit])
	check(f.punishable() and f.limp and f.contact_damage == 0, "she lies open where she lands, and does not hurt to touch")
	# The opening is within reach of the ledge he is standing on.
	var r := await _punish(p, f, 44.0)
	check(int(r[0]) >= 3, "he cuts her %d times before she stirs, three or more, without leaving the plank" % r[0])
	check(int(r[1]) >= 40, "and it is worth the standing: %d health of 260" % r[1])
	await _until(func() -> bool: return f.state != "dropped", 200)
	check(f.state == "climb", "then she goes back up her thread off the plank, rather than stalking the air (%s)" % f.state)
	check(await _until(func() -> bool: return f.on_ceiling, 200), "and hangs in the vault again")
	# Stepping off the mark still answers it, and leaves the same opening.
	for react: int in [0, 10, 20]:
		await _place(f, p, 480.0, 480.0, MID_Y, 1, true)
		f.set_state("drop_tell")
		await frames(react)
		p.input.move_x = -1
		await _until(func() -> bool: return f.state == "dropped", 200)
		_still(p)
		check(p.hp == HP, "stepping off the mark %d frames into her shiver, the drop misses (lost %d)" % [react, HP - p.hp])
		check(is_equal_approx(f.global_position.y, MID_Y - Gloamweaver.BODY_H) and f.punishable(), "and she lies open on the plank all the same (y %.0f)" % f.global_position.y)
		f.set_state("dormant")
	# A side ledge, 80 px over the floor, is her ground too.
	await _place(f, p, 160.0, 160.0, SIDE_Y, 1, true)
	f.set_state("drop_tell")
	await _until(func() -> bool: return f.state == "dropped", 300)
	check(is_equal_approx(f.global_position.y, SIDE_Y - Gloamweaver.BODY_H), "a drop onto a side ledge ends on it (y %.0f, ledge %.0f)" % [f.global_position.y, SIDE_Y])
	await _until(func() -> bool: return f.state != "dropped", 300)
	check(f.state == "climb", "and off a side ledge she goes back up too (%s)" % f.state)
	# The floor under a plank is still come down on through it, and marked twice.
	await _place(f, p, 480.0, 480.0, FLOOR_Y, 2, true)
	f.set_state("drop_tell")
	await frames(1)
	var marks := f.landing_marks()
	check(marks.size() == 2 and is_equal_approx(marks[0].position.y, FLOOR_Y) and is_equal_approx(marks[1].position.y, MID_Y), "a hero on the floor under the plank is marked on both: the floor she lands on and the plank she comes through (%s)" % [marks])
	await _until(func() -> bool: return f.state == "dropped", 300)
	check(is_equal_approx(f.global_position.y, f.floor_y()), "and she comes through the plank onto the floor (y %.0f)" % f.global_position.y)
	# The ride comes down the same way.
	await _place(f, p, 480.0, 440.0, MID_Y, 2, true)
	f.web_target = p.global_position + Vector2(0, -16)
	f.set_state("web_tell")
	var caught := await _until(func() -> bool: return f.state == "reel", 300)
	check(caught, "the web catches a hero on the plank")
	await _until(func() -> bool: return f.state == "ride", 200)
	await _until(func() -> bool: return f.state != "ride", 200)
	check(is_equal_approx(f.global_position.y, MID_Y - Gloamweaver.BODY_H) and p.hp < HP, "and uncut she rides it down onto him on his plank (y %.0f, lost %d)" % [f.global_position.y, HP - p.hp])
	check(f.contact_damage == Gloamweaver.CONTACT and not f.punishable(), "landing a ride she is on her legs, with no opening")
	p.abilities.boots = false


## Pass 798 (bible 12.220). A tell washed all of her white at 60%, which made her a pale shape
## seen through in pale fog. It gathers on her raised claws now, or on her eyes, and she is solid.
func test_her_tells_gather_on_her_claws_or_her_eyes() -> void:
	var s := await _boss_world()
	var p: Player = s[0].player
	var f: Gloamweaver = s[1]
	for tell: String in Gloamweaver.GATHERS:
		_still(p)
		var up := tell in ["web_tell", "drop_tell"]
		_place(f, p, 420.0, 200.0, FLOOR_Y, 2 if up else 1, up)
		f.set_state(tell)
		var lit := 0
		for i in 20:
			await frames(1)
			if f.state != tell:
				break
			check(f.seen == 1.0, "%s: she is solid" % tell)
			check(f.white_strength() == 0.0 and not f.hit_rim_drawn(), "%s: no wash on her body" % tell)
			check(f.glint_drawn() >= Enemy.GLINT_MIN and f.rear_drawn() == 0.0, "%s: the glint is there, and she does not lean" % tell)
			lit += 1 if f.tell_drawn() else 0
		check(lit >= 5, "%s: and it pulses (%d lit frames)" % [tell, lit])
		# What it sits on is painted: her claw, or her eye, not the air beside it.
		var at: Vector2 = Gloamweaver.GATHERS[tell]
		var sheet := Sheet.get_sheet(Gloamweaver.SHEET)
		var img := (sheet.tex as Texture2D).get_image()
		var cell := Sheet.region(Gloamweaver.SHEET, f.sheet_anim() if f.state == tell else ("sweep_tell" if tell in ["sweep_tell", "web_tell"] else "pounce_tell"), 0)
		var near := 0
		for y in range(-3, 4):
			for x in range(-3, 4):
				near += 1 if img.get_pixelv(Vector2i(cell.position + at) + Vector2i(x, y)).a > 0.5 else 0
		check(near >= 6, "%s: the glint is on her (%d px)" % [tell, near])
	f.set_state("dormant")


## Hanging, she is the same drawing upside down; and no lantern hangs over her face.
func test_she_hangs_upside_down_and_her_face_is_clear() -> void:
	var s := await _boss_world()
	var f: Gloamweaver = s[1]
	f.facing = 1
	f.on_ceiling = false
	var stood := f._sheet_transform(Vector2.ZERO) * Vector2(20, -30)
	f.on_ceiling = true
	var hung := f._sheet_transform(Vector2.ZERO) * Vector2(20, -30)
	check(stood.is_equal_approx(Vector2(20, -30)) and hung.is_equal_approx(Vector2(20, 30)), "mirrored about the vault (%s, %s)" % [stood, hung])
	f.on_ceiling = false
	# Her front eye on the first idle frame, from her middle (the sheet's origin is her feet).
	var sheet := Sheet.get_sheet(Gloamweaver.SHEET)
	var eye := (Vector2(130, 100) - (sheet.origin as Vector2)) / float(sheet.density) + Vector2(0, Gloamweaver.BODY_H)
	for up: bool in [false, true]:
		f.on_ceiling = up
		f._place_lanterns()
		var at := Vector2(eye.x, -eye.y) if up else eye
		for l in f.lanterns:
			var gap := (l.global_position - f.global_position - at).abs()
			# Hanging, clear of her whole head: beside it, one more light hid which was her eye.
			check(gap.x > 4.0 or gap.y > 9.0, "lantern %d is clear of her eyes (%s)" % [l.index, gap])
			check(not up or gap.length() > 16.0, "hanging, lantern %d is well clear of her head (%s)" % [l.index, gap])
	f.on_ceiling = false


## She fights at arm's length and her legs close over the hero, so she stands behind him, at
## rest and struck, and the glint that tells her blow is drawn over them both and the fog
## (pass 799, 12.221).
func test_the_hero_is_never_lost_among_her_legs() -> void:
	var s := await _boss_world()
	var w: World = s[0]
	var p: Player = w.player
	var f: Gloamweaver = s[1]
	await _place(f, p, 420.0, 380.0, FLOOR_Y)
	check(f.z_index < p.z_index, "she stands behind him (z %d, his %d)" % [f.z_index, p.z_index])
	f.set_state("recover")
	f.take_hit(1, Vector2(1, 0))
	await frames(2)
	check(f.drawn_struck() and f.z_index < p.z_index, "and stays there when he strikes her (z %d)" % f.z_index)
	await frames(int(ceil(Enemy.STRUCK_TIME * 60.0)) + 2)
	check(not f.drawn_struck() and f.z_index < p.z_index, "and after (z %d)" % f.z_index)
	f.set_state("sweep_tell")
	await frames(4)
	check(f.state == "sweep_tell" and f.glint_drawn() > 0.0, "her claws glint")
	check(not f.glint_layer.z_as_relative and f.glint_layer.z_index > maxi(p.z_index, w.fog.z_index), "over him and over the fog (z %d)" % f.glint_layer.z_index)
	# Out in the murk she is drawn another way: the glint must not stay behind on its layer.
	for l in f.lanterns:
		l.shatter()
	p.teleport(Vector2(40.0, FLOOR_Y))
	await frames(2)
	var dark := 300.0
	for x in range(180, 600, 10):
		if w.fog.clear_at(Vector2(x, f.floor_y())) < w.fog.clear_at(Vector2(dark, f.floor_y())):
			dark = x
	f.global_position.x = dark
	f.set_state("sweep_tell")
	await frames(4)
	check(f.glint_drawn() > 0.0, "in the dark at %d they glint too" % dark)
	f.set_state("sweep")
	await frames(3)
	check(f.seen < 1.0, "she sinks back into the murk (%.2f)" % f.seen)
	check(f.glint_drawn() == 0.0, "and is gone with the tell")
	f.set_state("dormant")


## Her lanterns are souls: they burn cold in the fog, and the room's lamps burn warm (12.221).
func test_her_souls_burn_cold_beside_the_rooms_lamps() -> void:
	var s := await _boss_world()
	var w: World = s[0]
	var f: Gloamweaver = s[1]
	await frames(2)
	check(w.fog.warm_from == w.fog.glow_from + Gloamweaver.LANTERNS, "each of hers is a cold light (%d to %d)" % [w.fog.glow_from, w.fog.warm_from])
	check(w.fog.lights.size() > w.fog.warm_from, "and the chapel's lamps are not")
	for i in range(w.fog.glow_from, w.fog.warm_from):
		var at := Vector2(w.fog.lights[i].x, w.fog.lights[i].y)
		var near := INF
		for l in f.lanterns:
			near = minf(near, l.global_position.distance_to(at))
		check(near < 8.0, "cold light %d is on her (%.1f px)" % [i, near])
	f.lanterns[0].shatter()
	await frames(2)
	check(w.fog.warm_from == w.fog.glow_from + Gloamweaver.LANTERNS - 1, "a broken one goes out")
	var gap := absf(fposmod(Gloamweaver.LAMP.h - (Decor.GLOW_COLORS["haar"] as Color).h + 0.5, 1.0) - 0.5) * 360.0
	check(gap > 60.0, "her lanterns are a color of their own (%.0f degrees from the room's)" % gap)


## Up close her face is not behind him (pass 800, 12.222): she stalks no nearer than STAND_OFF
## and rears back to it for a sweep, which still reaches him; and what tells the sweep is over
## his head.
func test_she_rears_back_off_him_and_her_face_is_clear() -> void:
	var s := await _boss_world()
	var p: Player = s[0].player
	var f: Gloamweaver = s[1]
	var sheet := Sheet.get_sheet(Gloamweaver.SHEET)
	# Her front eye as she rears, from her middle.
	var eye := (Vector2(134, 74) - (sheet.origin as Vector2)) / float(sheet.density) + Vector2(0, Gloamweaver.BODY_H)
	for phase: int in [1, 3]:
		for side: int in [-1, 1]:
			await _place(f, p, 420.0, 420.0 + 30.0 * side, FLOOR_Y, phase)
			f.facing = side
			f.set_state("sweep_tell")
			await _until(func() -> bool: return f.state_time >= f.tell(Gloamweaver.SWEEP_TELL) - 0.05, 60)
			var off := (p.global_position.x - f.global_position.x) * side
			check(f.state == "sweep_tell" and absf(off - Gloamweaver.STAND_OFF) < 1.5, "phase %d, side %d: she has reared back off him (%.1f px)" % [phase, side, off])
			var at := f.global_position + Vector2(eye.x * side, eye.y)
			check(not p.body_rect().grow(4.0).has_point(at), "and her eyes are clear of him")
			var glint: float = f.global_position.y + Gloamweaver.BODY_H + f.glint_at().y
			check(glint < p.body_rect().position.y - 4.0, "the glint is over his head (%.0f, %.0f)" % [glint, p.body_rect().position.y])
			await _until(func() -> bool: return f.state == "recover", 60)
			check(p.hp < HP, "and the sweep still catches him")
	# A hero out at the sweep's end is not followed, or fled from.
	await _place(f, p, 420.0, 360.0, FLOOR_Y)
	f.facing = -1
	f.set_state("sweep_tell")
	await frames(20)
	check(absf(f.global_position.x - 420.0) < 0.5, "from 60 px off she holds her ground")
	# Stalking, she stops short of him too.
	await _place(f, p, 420.0, 340.0, FLOOR_Y)
	f.set_state("stalk")
	await _until(func() -> bool: return f.state != "stalk", 120)
	check(f.global_position.x - p.global_position.x >= Gloamweaver.STAND_OFF - 2.0, "she stalks no nearer (%.1f px)" % (f.global_position.x - p.global_position.x))
	f.set_state("dormant")


## Where a pose moves a lantern, there is something of her at the top of its cord (12.222), and
## a flat fill is not what it is.
func test_her_lanterns_hang_from_her() -> void:
	var s := await _boss_world()
	var f: Gloamweaver = s[1]
	var sheet := Sheet.get_sheet(Gloamweaver.SHEET)
	var img := (sheet.tex as Texture2D).get_image()
	f.on_ceiling = false
	f.facing = 1
	for pose: String in Gloamweaver.POSE_SPOTS:
		f.set_state(pose)
		f._place_lanterns()
		var cell := Sheet.region(Gloamweaver.SHEET, pose, 0)
		for i: int in Gloamweaver.POSE_SPOTS[pose]:
			var top := f.lanterns[i].global_position - f.global_position - Vector2(0, 9.0 + Gloamweaver.BODY_H)
			var px := Vector2i(cell.position + top * float(sheet.density) + (sheet.origin as Vector2))
			var on := 0
			for y in range(-5, 6):
				for x in range(-3, 4):
					on += 1 if img.get_pixelv(px + Vector2i(x, y)).a > 0.5 else 0
			check(on >= 12, "%s: lantern %d hangs from her (%d px)" % [pose, i, on])
	f.set_state("dormant")
	f._place_lanterns()
	check(is_equal_approx(f._spots[3].x, Gloamweaver.LANTERN_SPOTS[3].x), "and swings home after")
	var kinds := {}
	for row in Gloamweaver.CAGE:
		check(row.length() == Gloamweaver.CAGE[0].length(), "the cage's rows are one width")
		for ch in row:
			kinds[ch] = true
	for ch: String in ["#", "b", "h", "s", "f", "c"]:
		check(kinds.has(ch), "the cage has its '%s'" % ch)
