extends TestSuite
## Durgan's lift on the new movement (pass 710, design bible 6.16 and 8.2). A scripted hero
## with the Climbing Glove and the Delver's Pick (what the critical path gives by the lift)
## plays, with the real controller in the real sealed arena, each thing the fight asks of
## him: a ledge climbed off its wall, a charge jumped or stood over, the stomp walked out
## of, the dive's mark left, the hull bounced on, and the one opening: the drill buried in
## the wall it rammed. Two things did not hold. A wall jump throws him well clear whatever
## he holds, and the ledges were 80 px long: held toward the ledge he flew over it, every
## time. They are 160 px now. And the buried hull lies under the end of the ledge beside
## it, so a drop from there came down on it for 20: buried, it no longer hurts to touch.

const ARENA_ROOM := "tower/kettleforge_lift"
const FLOOR_Y := 320.0
const LEDGE_Y := 224.0
const WIDTH := 640.0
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
	p.abilities.glove = true
	p.abilities.boots = false
	p.abilities.stride = false
	p.abilities.delvers_pick = true
	p.teleport(cell_feet(10, 19))
	var f: Durgan = null
	for i in 60:
		await frames(1)
		f = runner.get_tree().get_first_node_in_group("boss") as Durgan
		if f != null:
			break
	await _until(func() -> bool: return f.state == "walk", 300)
	f.set_state("dormant")
	return [w, f]

func _still(p: Player) -> void:
	p.input.move_x = 0
	p.input.down = false
	p.input.up = false
	p.input.attack_pressed = false
	p.input.jump_pressed = false
	p.input.jump_held = false

func _clear(w: World) -> void:
	for c in w.room.get_children():
		if c is Rubble or c is Shockwave:
			c.queue_free()

func _place(w: World, f: Durgan, p: Player, fx: float, px: float, py: float, phase := 1) -> void:
	_clear(w)
	f.uses_gravity = true
	f.global_position = Vector2(fx, FLOOR_Y)
	f.velocity = Vector2.ZERO
	f.set_state("dormant")
	f.hp = Durgan.MAX_HP
	f.phase = phase
	f.rising = false
	p.teleport(Vector2(px, py))
	_still(p)
	await frames(20)
	p.hp = HP


## A jump at the wall on `side` from where he stands, a wall jump `wait` frames after the
## touch, the stick then held `hold` (-1 west, 0 let go, 1 east). Returns where he lands.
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


func _charge(f: Durgan, dir: int) -> void:
	f.facing = dir
	f.set_state("drill_tell")


## Closes on the buried machine, stops `stop` px from its middle and cuts until it stirs.
## Returns [cuts landed, health dealt].
func _punish(p: Player, f: Durgan, stop: float) -> Array:
	var hp0 := f.hp
	var last := f.hp
	var hits := 0
	var fr := 0
	while f.state == "stuck" and fr < 200:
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


## The ledges stand 96 px over the floor against a 68.6 px jump, so each is climbed off the
## wall beside it, and a wall jump throws him 100 to 180 px clear, by what he holds. The
## ledges were 80 px long, ending 112 px from their walls: held toward the ledge he flew
## over it, and with the stick let go he came down on its last pixels or past them.
func test_a_ledge_is_climbed_off_its_wall_whatever_he_holds() -> void:
	var s := await _boss_world()
	var w: World = s[0]
	var f: Durgan = s[1]
	var p := w.player
	for side: int in [-1, 1]:
		var name := "west" if side < 0 else "east"
		var made := 0
		var tried := 0
		var far := 0.0
		for start: Array in [[45.0, false, [4, 6, 10, 16]], [90.0, true, [0, 2, 6, 10]]]:
			for wait: int in start[2]:
				for hold: int in [-1, 0, 1]:
					var sx: float = start[0] if side < 0 else WIDTH - float(start[0])
					await _place(w, f, p, 320.0, sx, FLOOR_Y)
					if start[1]:
						p.input.move_x = side
						await _until(func() -> bool: return (p.global_position.x - (62.0 if side < 0 else WIDTH - 62.0)) * side > 0.0, 120)
					var at := await _climb(p, side, wait, hold)
					tried += 1
					if absf(at.y - LEDGE_Y) < 1.0:
						made += 1
						far = maxf(far, at.x if side < 0 else WIDTH - at.x)
		check(made == tried, "%s ledge: a jump at the wall and a wall jump lands on it, standing or running, kicked early or late, whatever he holds after (%d of %d)" % [name, made, tried])
		check(far > 128.0 and far < 208.0, "the farthest of them lands past where the ledge used to end and short of where it ends now (%.0f px from the wall's side of the room)" % far)
	# What stays out of reach: a jump straight up, and a kick in the jump's first frames.
	await _place(w, f, p, 320.0, 90.0, FLOOR_Y)
	p.input.jump_pressed = true
	p.input.jump_held = true
	await frames(1)
	p.input.jump_pressed = false
	await frames(8)
	await _until(func() -> bool: return p.is_on_floor(), 90)
	_still(p)
	check(absf(p.global_position.y - FLOOR_Y) < 1.0, "a jump straight up from beneath a ledge comes back to the floor")
	await _place(w, f, p, 320.0, 30.0, FLOOR_Y)
	var short := await _climb(p, -1, 0, 0)
	check(absf(short.y - FLOOR_Y) < 1.0, "a wall jump kicked in the jump's first frames falls short: the wall is climbed before it is left")


## The charge (270 px/s) is jumped where he stands with the press anywhere in 65 px of
## closing gap, a quarter of a second, in both phases, or stood over on a ledge.
func test_the_charge_is_jumped_or_stood_over() -> void:
	var s := await _boss_world()
	var w: World = s[0]
	var f: Durgan = s[1]
	var p := w.player
	for phase: int in [1, 2]:
		var clear := []
		for gap: int in [100, 115, 130, 145, 165]:
			await _place(w, f, p, 520.0, 250.0, FLOOR_Y, phase)
			_charge(f, -1)
			var jumped := false
			for i in 400:
				if not jumped and f.state == "drill" and f.global_position.x - p.global_position.x <= float(gap):
					p.input.jump_pressed = true
					p.input.jump_held = true
					jumped = true
				await frames(1)
				p.input.jump_pressed = false
				if f.state == "stuck":
					break
			_still(p)
			if p.hp == HP:
				clear.append(gap)
		check(clear.size() == 5, "phase %d: a jump pressed with the drill 100 to 165 px off clears it (%s)" % [phase, clear])
		for px: float in [60.0, 190.0]:
			await _place(w, f, p, 520.0, px, LEDGE_Y, phase)
			_charge(f, -1)
			var rammed := await _until(func() -> bool: return f.state == "stuck", 400)
			check(rammed and p.hp == HP, "phase %d: on the ledge at x %d the charge passes under him" % [phase, px])
			check(f.global_position.x < 64.0, "and buries its drill in the sealed door's wall (x %.0f)" % f.global_position.x)
		await _place(w, f, p, 520.0, 250.0, FLOOR_Y, phase)
		_charge(f, -1)
		await _until(func() -> bool: return f.state == "stuck", 400)
		check(HP - p.hp == Durgan.DRILL_DAMAGE, "phase %d: standing on the floor, he is run through (%d)" % [phase, HP - p.hp])


## The fix. The buried hull lies under the wall end of the ledge beside it, so the nearest
## way down to it, a drop through the ledge, came down on it and cost 20, seven tries of
## seven. Buried, and until it walks again, the hull does not hurt to touch.
func test_the_buried_drill_does_not_hurt_to_touch() -> void:
	var s := await _boss_world()
	var w: World = s[0]
	var f: Durgan = s[1]
	var p := w.player
	check(f.contact_damage == Durgan.CONTACT and Durgan.CONTACT == 20, "on its feet the hull hurts to touch (%d)" % f.contact_damage)
	for side: int in [-1, 1]:
		var name := "west" if side < 0 else "east"
		var unhurt := 0
		var on_it := 0
		var cuts := 0
		var tried := 0
		for off: float in [50.0, 62.0, 74.0, 86.0]:
			var px := off if side < 0 else WIDTH - off
			await _place(w, f, p, 320.0, px, LEDGE_Y)
			_charge(f, side)
			await _until(func() -> bool: return f.state == "stuck", 400)
			check(f.punishable() and f.contact_damage == 0, "buried in the %s wall it is open and costs nothing to touch" % name)
			p.input.down = true
			await frames(1)
			p.input.jump_pressed = true
			await frames(2)
			_still(p)
			await _until(func() -> bool: return p.is_on_floor(), 90)
			tried += 1
			if absf(p.global_position.x - f.global_position.x) < 32.0:
				on_it += 1
			var r := await _punish(p, f, 40.0)
			cuts += int(r[0])
			if p.hp == HP and absf(p.global_position.y - FLOOR_Y) < 1.0:
				unhurt += 1
		check(unhurt == tried and on_it == tried, "%s: a drop through the ledge onto the buried hull costs nothing (%d of %d, %d onto it)" % [name, unhurt, tried, on_it])
		check(cuts >= 3 * tried, "and he cuts it from where he lands, three times or more a drop (%d in %d)" % [cuts, tried])
	# Pulling free it is still harmless: the time to step back. Walking again, it hurts.
	await _place(w, f, p, 320.0, 62.0, LEDGE_Y)
	_charge(f, -1)
	await _until(func() -> bool: return f.state == "stuck", 400)
	p.input.down = true
	await frames(1)
	p.input.jump_pressed = true
	await frames(2)
	_still(p)
	await _until(func() -> bool: return f.state == "recover", 200)
	await frames(roundi(Durgan.RECOVER * 60.0) - 4)
	check(f.state == "recover" and p.hp == HP, "pulling free, it still costs nothing to stand in")
	await _until(func() -> bool: return f.state == "walk", 30)
	f.state_time = -99.0  # held on its feet, attacking nothing
	await _until(func() -> bool: return p.hp < HP, 60)
	check(f.contact_damage == Durgan.CONTACT and HP - p.hp == Durgan.CONTACT, "on its feet again, the hull he stands in costs %d (%d)" % [Durgan.CONTACT, HP - p.hp])
	# A drill that runs out in the open (no wall) was never buried: its recovery still hurts.
	await _place(w, f, p, 320.0, 500.0, LEDGE_Y)
	f.facing = -1
	f.set_state("recover")
	await frames(3)
	check(f.contact_damage == Durgan.CONTACT, "a recovery that follows no burial hurts to touch as ever")


## From the floor it is a matter of where he stood: the drill is stuck 1.5 s and he runs
## 165 px/s. The fight's lesson, bait it with a wall at your back, stays.
func test_the_buried_drill_is_cut_from_the_floor() -> void:
	var s := await _boss_world()
	var w: World = s[0]
	var f: Durgan = s[1]
	var p := w.player
	for start: Array in [[120.0, 5], [200.0, 3]]:
		await _place(w, f, p, 590.0, start[0], FLOOR_Y)
		_charge(f, -1)
		var jumped := false
		for i in 400:
			if not jumped and f.state == "drill" and f.global_position.x - p.global_position.x <= 120.0:
				p.input.jump_pressed = true
				p.input.jump_held = true
				jumped = true
			await frames(1)
			p.input.jump_pressed = false
			if f.state == "stuck":
				break
		_still(p)
		var full := roundi(p.slash_damage * p.melee_mult)
		var r := await _punish(p, f, 50.0)
		check(int(r[0]) >= int(start[1]) and p.hp == HP, "from the floor at x %d he jumps the charge, runs to the wall and lands %d cuts (%d or more)" % [start[0], r[0], start[1]])
		check(int(r[1]) >= full * int(r[0]), "each in full, where a side blow on the walking hull lets a quarter through (%d dealt)" % r[1])


## The stomp is walked out of, and the hull is bounced on: the fight's test (8.2).
func test_the_stomp_is_walked_out_of_and_the_hull_bounced_on() -> void:
	var s := await _boss_world()
	var w: World = s[0]
	var f: Durgan = s[1]
	var p := w.player
	for phase: int in [1, 2]:
		await _place(w, f, p, 320.0, 280.0, FLOOR_Y, phase)
		f.facing = -1
		f.set_state("slam_tell")
		await frames(12)
		p.input.move_x = -1
		await _until(func() -> bool: return f.state == "recover" or f.state == "walk", 200)
		_still(p)
		check(p.hp == HP, "phase %d: beside the rearing hull, he walks away 0.2 s into the tell, clear of the slam and ahead of its wave" % phase)
		await _place(w, f, p, 320.0, 280.0, FLOOR_Y, phase)
		f.facing = -1
		f.set_state("slam_tell")
		await _until(func() -> bool: return f.state == "slam", 200)
		await frames(1)
		check(HP - p.hp == Durgan.SLAM_DAMAGE, "phase %d: standing under it, he is slammed (%d)" % [phase, HP - p.hp])
	for from: float in [80.0, 100.0]:
		await _place(w, f, p, 320.0, 320.0 - from, FLOOR_Y)
		f.state = "walk"
		f.state_time = -99.0  # walking, and choosing no attack
		p.input.move_x = 1
		p.input.jump_pressed = true
		p.input.jump_held = true
		var hits := 0
		var last := f.hp
		for i in 240:
			await frames(1)
			p.input.jump_pressed = false
			var over := absf(p.global_position.x - f.global_position.x) < 20.0
			p.input.move_x = 0 if over else int(signf(f.global_position.x - p.global_position.x))
			p.input.down = not p.is_on_floor()
			p.input.attack_pressed = (not p.is_on_floor()) and p.velocity.y > 0.0 and i % 2 == 0
			if f.hp < last:
				hits += 1
				last = f.hp
			if hits >= 4 or (p.is_on_floor() and i > 20):
				break
		_still(p)
		check(hits >= 4 and p.hp == HP, "a jump from %d px off comes down blade first on the stacks and bounces: four strikes without touching the floor or the hull (%d, lost %d)" % [from, hits, HP - p.hp])
		check(Durgan.MAX_HP - f.hp >= 4 * 8, "each lands whole where a side blow lets a quarter through (%d dealt)" % (Durgan.MAX_HP - f.hp))
		f.set_state("dormant")


## The dive: he leaves the mark, and the buried machine is struck from above.
func test_the_dive_is_stepped_out_of_and_struck() -> void:
	var s := await _boss_world()
	var w: World = s[0]
	var f: Durgan = s[1]
	var p := w.player
	for react: int in [0, 10, 20]:
		await _place(w, f, p, 200.0, 360.0, FLOOR_Y, 2)
		f.facing = -1
		f.set_state("climb")
		await _until(func() -> bool: return f.state == "dive_tell", 600)
		var mark := f.dive_target.x
		await frames(react)
		p.input.move_x = 1
		await _until(func() -> bool: return absf(p.global_position.x - mark) > 70.0 or f.state == "stuck", 300)
		p.input.move_x = 0
		await _until(func() -> bool: return f.state == "stuck", 300)
		check(p.hp == HP and absf(f.global_position.x - mark) < 4.0, "reacting %d frames into the mark, he is out from under the dive (lost %d)" % [react, HP - p.hp])
		check(f.contact_damage == 0, "buried in the floor it costs nothing to touch")
		var last := f.hp
		p.input.jump_pressed = true
		p.input.jump_held = true
		var fr := 0
		while f.state == "stuck" and fr < 200:
			var dx := f.global_position.x - p.global_position.x
			p.input.move_x = int(signf(dx)) if absf(dx) > 8.0 else 0
			await frames(1)
			p.input.jump_pressed = false
			p.input.down = not p.is_on_floor()
			p.input.attack_pressed = (not p.is_on_floor()) and p.velocity.y > 0.0 and absf(dx) < 30.0 and fr % 2 == 0
			fr += 1
		_still(p)
		check(f.hp < last and p.hp == HP, "he jumps its shockwave onto it and strikes down before it pulls free (%d dealt, lost %d)" % [last - f.hp, HP - p.hp])
	# A mark under a ledge, or past one from the wall it climbed: it dives through the planks.
	for mark_x: float in [100.0, 190.0, 300.0]:
		await _place(w, f, p, 60.0, mark_x, FLOOR_Y, 2)
		f.facing = -1
		f.set_state("climb")
		await _until(func() -> bool: return f.state == "dive_tell", 600)
		check_near(f.dive_target.x, mark_x, 1.0, "the mark is where he stands (x %d)" % mark_x)
		p.input.move_x = 1
		await _until(func() -> bool: return f.state == "stuck", 300)
		_still(p)
		check(absf(f.global_position.x - mark_x) < 4.0 and absf(f.global_position.y - FLOOR_Y) < 1.0, "from the west wall, a mark at x %d is reached on the floor, through the ledge (%.0f, %.0f)" % [mark_x, f.global_position.x, f.global_position.y])
		await _until(func() -> bool: return f.state == "walk", 200)
		check(f.is_on_floor() and f.collision_mask == Player.LAYER_WORLD, "and it walks on the floor again")
	# On a ledge the dive goes to the floor beneath him.
	await _place(w, f, p, 400.0, 110.0, LEDGE_Y, 2)
	f.facing = 1
	f.set_state("climb")
	await _until(func() -> bool: return f.state == "stuck", 900)
	check(p.hp == HP and absf(f.global_position.x - 110.0) < 4.0, "on a ledge, the dive lands on the floor under him and misses (lost %d)" % (HP - p.hp))


## Pass 710 left open that a hero on a ledge is out of reach of everything but the falling
## rocks, so phase 1 never asked him down: the charge passes under him, the stomp and its
## wave are on the floor. The stomp shakes both hanging ledges now (pass 728). They are
## marked along their whole length from the tell's first frame; a hero standing on one as
## it lands is jolted for 14; a jump timed to the stomp or a drop through the planks
## answers it; and with him on a ledge the hull stomps wherever it stands, then charges.
func test_the_stomp_shakes_a_hero_off_the_ledges() -> void:
	var s := await _boss_world()
	var w: World = s[0]
	var f: Durgan = s[1]
	var p := w.player
	var ls := f.ledges()
	check(ls.size() == 2, "the lift has two hanging ledges (%d)" % ls.size())
	if ls.size() != 2:
		return
	check(ls[0] == Rect2(48, LEDGE_Y, 160, 16) and ls[1] == Rect2(432, LEDGE_Y, 160, 16), "each is read from the room at its whole length, ten tiles (%s, %s)" % [ls[0], ls[1]])
	check(Durgan.LEDGE_SHAKE > Shockwave.DAMAGE and Durgan.LEDGE_SHAKE < Durgan.SLAM_DAMAGE, "the jolt costs more than the wave and less than the slam (%d)" % Durgan.LEDGE_SHAKE)
	for phase: int in [1, 2]:
		var tell_frames := roundi(f.tell(Durgan.SLAM_TELL) * 60.0) if phase == 1 else roundi(maxf(Enemy.MIN_TELEGRAPH, Durgan.SLAM_TELL * Durgan.FAST) * 60.0)
		for px: float in [56.0, 128.0, 200.0, 440.0, 584.0]:
			# Standing still on the ledge, the hull across the lift: jolted, and by nothing else.
			await _place(w, f, p, 320.0, px, LEDGE_Y, phase)
			f.facing = -1
			f.set_state("slam_tell")
			await frames(2)
			var l := f.ledge_under(p)
			check(l.size.x == 160.0 and l.position.x <= p.global_position.x and l.end.x >= p.global_position.x and absf(l.position.y - p.global_position.y) < 1.0, "phase %d: from the tell's first frames the mark runs under his feet at x %d" % [phase, px])
			await _until(func() -> bool: return f.state == "slam", 200)
			await frames(2)
			check(HP - p.hp == Durgan.LEDGE_SHAKE, "phase %d: standing on the ledge at x %d as the stomp lands, he is jolted (%d)" % [phase, px, HP - p.hp])
		# A jump timed to the stomp: pressed `at` frames into the tell.
		var clear := []
		for at: int in range(0, tell_frames, 3):
			await _place(w, f, p, 320.0, 128.0, LEDGE_Y, phase)
			f.facing = -1
			f.set_state("slam_tell")
			await frames(at)
			p.input.jump_pressed = true
			p.input.jump_held = true
			await frames(1)
			p.input.jump_pressed = false
			await _until(func() -> bool: return f.state == "recover" or f.state == "walk", 200)
			_still(p)
			if p.hp == HP:
				clear.append(at)
		var late := clear.filter(func(a: int) -> bool: return a >= tell_frames - 18)
		check(late.size() >= 6, "phase %d: a jump pressed anywhere in the tell's last 0.3 s is in the air until the planks are still (%s of a %d frame tell)" % [phase, clear, tell_frames])
		check(not clear.has(0), "phase %d: a jump at the tell's first frame comes down on planks that still ring" % phase)
		# A drop through the planks, 0.2 s into the tell: clear of the jolt, and on the floor
		# beyond the wave's reach.
		await _place(w, f, p, 320.0, 80.0, LEDGE_Y, phase)
		f.facing = -1
		f.set_state("slam_tell")
		await frames(12)
		p.input.down = true
		await frames(1)
		p.input.jump_pressed = true
		await frames(2)
		_still(p)
		await _until(func() -> bool: return f.state == "walk", 200)
		f.set_state("dormant")
		await frames(40)
		check(p.hp == HP and absf(p.global_position.y - FLOOR_Y) < 1.0, "phase %d: a drop through the ledge 0.2 s into the tell answers it (lost %d)" % [phase, HP - p.hp])
		# On the floor under a ledge, away from the hull, the shake is nothing to him.
		await _place(w, f, p, 500.0, 60.0, FLOOR_Y, phase)
		f.facing = -1
		f.set_state("slam_tell")
		await _until(func() -> bool: return f.state == "recover" or f.state == "walk", 200)
		check(p.hp == HP and not f.on_ledge(p), "phase %d: on the floor under a ledge he is not shaken" % phase)
	# What it chooses. With him on a ledge the hull stomps wherever it stands, then charges
	# (never two stomps running); with him on the floor far off it charges, as before.
	for px: float in [128.0, 512.0]:
		await _place(w, f, p, 320.0, px, LEDGE_Y)
		f._last = ""
		f._choose(absf(px - 320.0))
		check(f.state == "slam_tell", "with him on the ledge at x %d, %d px off, it rears to stomp (%s)" % [px, absf(px - 320.0), f.state])
		f._choose(absf(px - 320.0))
		check(f.state == "drill_tell", "and next it charges under him, into the wall (%s)" % f.state)
		await _until(func() -> bool: return f.state == "stuck", 400)
		check(p.hp == HP and f.punishable(), "the charge passes under him and buries the drill: the opening he climbed for")
	# On the floor in the open, past the stomp's reach, it charges, as before. (Under a ledge
	# it stomps instead, whatever the distance: pass 744, the hull will not walk to him there.)
	await _place(w, f, p, 420.0, 228.0, FLOOR_Y)
	f._last = ""
	f._choose(192.0)
	check(f.state == "drill_tell", "with him on open floor 192 px off it charges, as before (%s)" % f.state)
	f.set_state("dormant")
	# In the air over a ledge he is not on it.
	await _place(w, f, p, 320.0, 128.0, LEDGE_Y)
	p.input.jump_pressed = true
	p.input.jump_held = true
	await frames(6)
	check(not f.on_ledge(p), "in the air over a ledge he is not on it")
	_still(p)

## Pass 744, the third round's ask: is there a place in the arena where the answer the fight
## is built on has no room to be played, and does anything there answer it instead. The lift's
## answer is the bounce on the stacks (8.2) - a side blow lets a quarter through, so the fight
## is won from above - and each hanging ledge hangs six tiles over the floor. The bounce throws
## the hero 68 px up off a hull 46 px tall, so with the hull under the planks the chain ended
## after one strike, through the planks, with him set down on the ledge six tiles up: four
## strikes in the open, one under a ledge, and the ledges cover 320 px of the 608 px floor.
## The hull makes its stand in the open now: a walk that starts under the planks carries it
## out, the nearer way, before it rears or spins up. Under a ledge the dive still answers him.
func test_the_hull_makes_its_stand_clear_of_the_planks() -> void:
	var s := await _boss_world()
	var w: World = s[0]
	var f: Durgan = s[1]
	var p := w.player
	var ls := f.ledges()
	check(ls.size() == 2, "the lift has two hanging ledges (%d)" % ls.size())
	if ls.size() != 2:
		return
	# Where it will stand, read off the room: clear of both ledges by the hero's own width.
	for x: float in [60.0, 128.0, 200.0, 216.0]:
		f.global_position = Vector2(x, FLOOR_Y)
		check(f.out_from_planks() > 0.0, "under the west ledge at x %d it must walk east: its wall side is no way out (%.0f)" % [x, f.out_from_planks()])
	for x: float in [424.0, 512.0, 584.0]:
		f.global_position = Vector2(x, FLOOR_Y)
		check(f.out_from_planks() < 0.0, "under the east ledge at x %d it must walk west (%.0f)" % [x, f.out_from_planks()])
	for x: float in [224.0, 320.0, 416.0]:
		f.global_position = Vector2(x, FLOOR_Y)
		check(f.out_from_planks() == 0.0, "the lift's middle at x %d is open floor (%.0f)" % [x, f.out_from_planks()])
	# A walk that starts under the planks clears them, and only then does it attack.
	for start: float in [60.0, 128.0, 200.0, 512.0, 584.0]:
		await _place(w, f, p, start, 320.0, FLOOR_Y)
		f.set_state("walk")
		var cleared := await _until(func() -> bool: return f.out_from_planks() == 0.0, roundi(Durgan.CLEAR_GIVE_UP * 60.0))
		check(cleared, "from x %d it walks out from under the planks inside the walk's give-up (at x %.0f)" % [start, f.global_position.x])
		check(f.state == "walk", "and it is still walking when it gets there, having reared or spun up at nothing under them (%s)" % f.state)
		await _until(func() -> bool: return f.state != "walk", 300)
		check(f.out_from_planks() == 0.0, "the attack it does choose is made from the open floor (x %.0f, %s)" % [f.global_position.x, f.state])
		f.set_state("dormant")
	# And there the bounce chains: four strikes without touching the floor or the hull,
	# where under a ledge it was one.
	for start: float in [128.0, 512.0]:
		await _place(w, f, p, start, 320.0, FLOOR_Y)
		f.set_state("walk")
		await _until(func() -> bool: return f.out_from_planks() == 0.0, roundi(Durgan.CLEAR_GIVE_UP * 60.0))
		f.state = "walk"
		f.state_time = -99.0  # walking, and choosing no attack
		p.teleport(Vector2(f.global_position.x - 90.0, FLOOR_Y))
		_still(p)
		await frames(10)
		p.hp = HP
		f.hp = Durgan.MAX_HP
		var hits := 0
		var last := f.hp
		p.input.move_x = 1
		p.input.jump_pressed = true
		p.input.jump_held = true
		for i in 240:
			await frames(1)
			p.input.jump_pressed = false
			var over := absf(p.global_position.x - f.global_position.x) < 20.0
			p.input.move_x = 0 if over else int(signf(f.global_position.x - p.global_position.x))
			p.input.down = not p.is_on_floor()
			p.input.attack_pressed = (not p.is_on_floor()) and p.velocity.y > 0.0 and i % 2 == 0
			if f.hp < last:
				hits += 1
				last = f.hp
			if hits >= 4 or (p.is_on_floor() and i > 20):
				break
		_still(p)
		check(hits >= 4 and p.hp == HP, "driven out from x %d, it is bounced on four times over (%d, lost %d)" % [start, hits, HP - p.hp])
		check(absf(p.global_position.y - LEDGE_Y) > 1.0, "and he is never set down on the planks (y %.0f)" % p.global_position.y)
		f.set_state("dormant")
	# And it is the stomp that answers a hero who keeps to the floor under a ledge: the hull
	# will not walk to him there, so its wave is what reaches him, and a charge follows it.
	for px: float in [60.0, 128.0, 200.0, 512.0, 584.0]:
		await _place(w, f, p, 320.0, px, FLOOR_Y)
		check(f.under_planks(px), "the floor at x %d is under the planks" % px)
		f._last = ""
		f._choose(absf(px - 320.0))
		check(f.state == "slam_tell", "with him on the floor under a ledge at x %d, %d px off, it rears to stomp (%s)" % [px, absf(px - 320.0), f.state])
		f._choose(absf(px - 320.0))
		check(f.state == "drill_tell", "and next it charges, never two stomps running (%s)" % f.state)
		f.set_state("dormant")
	for px: float in [240.0, 320.0, 400.0]:
		check(not f.under_planks(px), "the lift's open middle at x %d is not under the planks" % px)
	await _place(w, f, p, 320.0, 240.0, FLOOR_Y)
	f._last = ""
	f._choose(80.0)
	check(f.state == "slam_tell", "in the open within 90 px it rears to stomp, as before (%s)" % f.state)
	await _place(w, f, p, 320.0, 420.0, FLOOR_Y)
	f._last = ""
	f._choose(100.0)
	check(f.state == "drill_tell", "in the open past 90 px it charges, as before (%s)" % f.state)
	f.set_state("dormant")
	# What answers a hero who stays under a ledge: the dive comes to him through the planks
	# and buries itself there, and a buried hull takes a side blow in full.
	await _place(w, f, p, 320.0, 128.0, FLOOR_Y, 2)
	f.facing = -1
	f.set_state("climb")
	await _until(func() -> bool: return f.state == "stuck", 900)
	check(absf(f.global_position.x - 128.0) < 6.0, "under the west ledge the dive lands on him through the planks (x %.0f)" % f.global_position.x)
	var full := roundi(p.slash_damage * p.melee_mult)
	var r := await _punish(p, f, 40.0)
	check(int(r[0]) >= 3 and int(r[1]) >= full * int(r[0]), "and he cuts the buried hull in full where it lies, under the planks (%d cuts, %d dealt)" % [r[0], r[1]])
	f.set_state("dormant")
