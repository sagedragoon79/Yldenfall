extends TestSuite
## The Foreman's hall on the new movement (pass 709, design bible 6.16, 7 and 8). A scripted
## hero with the Climbing Glove and nothing else (what the critical path gives by the hall)
## plays, with the real controller in the real sealed arena, each thing the fight asks of
## him: a ledge in one jump, a charge jumped or stood over, the pound's wave hopped, a
## boulder walked out from under, and the one opening: the golem slumped against the wall it
## ran into. That opening lies in the 64 px between a ledge's end and the wall, so a hero
## who stepped off the ledge to cut it landed on it and lost 20, every time. Slumped, its
## rock no longer hurts to touch until it has risen.

const ARENA_ROOM := "tower/foreman_hall"
const FLOOR_Y := 320.0
const LEDGE_Y := 256.0
const HP := 9999


func _until(cond: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await frames(1)
	return cond.call()


## The real fight: the hero walks in, the door seals behind him (so a charge ends at a wall
## on both sides), the golem wakes. It is then parked until a test asks for an attack.
func _boss_world() -> Array:
	var w := make_world({}, ARENA_ROOM)
	await frames(3)
	var p := w.player
	p.max_hp = HP
	p.hp = HP
	p.abilities.glove = true
	p.abilities.boots = false
	p.abilities.stride = false
	p.abilities.delvers_pick = false
	p.teleport(cell_feet(10, 19))
	var f: Foreman = null
	for i in 60:
		await frames(1)
		f = runner.get_tree().get_first_node_in_group("boss") as Foreman
		if f != null:
			break
	await _until(func() -> bool: return f.state == "walk", 200)
	f.set_state("dormant")
	return [w, f]


func _still(p: Player) -> void:
	p.input.move_x = 0
	p.input.down = false
	p.input.up = false
	p.input.attack_pressed = false
	p.input.jump_pressed = false
	p.input.jump_held = false


func _clear_rocks(w: World) -> void:
	for c in w.room.get_children():
		if c is Rubble or c is Shockwave:
			c.queue_free()


## The golem parked at `fx` on the floor and the hero set at (`px`, `py`), both at rest.
func _place(w: World, f: Foreman, p: Player, fx: float, px: float, py: float, phase := 1) -> void:
	_clear_rocks(w)
	f.global_position = Vector2(fx, FLOOR_Y)
	f.velocity = Vector2.ZERO
	f.set_state("dormant")
	f.hp = Foreman.MAX_HP
	f.phase = phase
	p.teleport(Vector2(px, py))
	_still(p)
	await frames(20)
	p.hp = HP


func _charge(f: Foreman, dir: int) -> void:
	f.facing = dir
	f.set_state("charge_tell")


## Jumps with the button held and waits to land; returns where.
func _jump(p: Player) -> Vector2:
	p.input.jump_pressed = true
	p.input.jump_held = true
	for i in 90:
		await frames(1)
		p.input.jump_pressed = false
		if i > 4 and p.is_on_floor():
			break
	_still(p)
	return p.global_position


## Closes on the slumped golem, stops `stop` px from its middle and cuts until it stirs.
## Returns [cuts landed, health dealt, frames into the stun of the first cut].
func _punish(p: Player, f: Foreman, stop: float) -> Array:
	var hp0 := f.hp
	var last := f.hp
	var hits := 0
	var first := -1
	var fr := 0
	while f.state == "stunned" and fr < 200:
		var dx := f.global_position.x - p.global_position.x
		if absf(dx) > stop:
			p.input.move_x = int(signf(dx))
			p.input.attack_pressed = false
		else:
			p.input.move_x = int(signf(dx)) if p.facing != int(signf(dx)) else 0
			p.input.attack_pressed = fr % 2 == 0
		await frames(1)
		fr += 1
		if f.hp < last:
			hits += 1
			last = f.hp
			if first < 0:
				first = fr
	_still(p)
	return [hits, hp0 - f.hp, first]


## Each ledge stands 64 px over the floor against a 68.6 px jump: one jump from anywhere
## beneath it, or a running jump from either side. From beside it, a jump straight up misses.
func test_a_ledge_is_one_jump_from_the_floor() -> void:
	var s := await _boss_world()
	var w: World = s[0]
	var f: Foreman = s[1]
	var p := w.player
	for ledge: Array in [["west", 80.0], ["east", 480.0]]:
		var x0: float = ledge[1]
		var made := []
		for off: float in [4.0, 20.0, 40.0, 60.0, 76.0]:
			await _place(w, f, p, 320.0, x0 + off, FLOOR_Y)
			var at := await _jump(p)
			if absf(at.y - LEDGE_Y) < 1.0:
				made.append(int(off))
		check(made.size() == 5, "the %s ledge is one jump straight up from beneath it, end to end (%s)" % [ledge[0], made])
		var ran := []
		for start: Array in [[x0 - 40.0, 1, x0 - 15.0], [x0 + 130.0, -1, x0 + 100.0], [x0 + 150.0, -1, x0 + 110.0]]:
			var dir: int = start[1]
			var jump_at: float = start[2]
			await _place(w, f, p, 320.0, start[0], FLOOR_Y)
			p.input.move_x = dir
			await _until(func() -> bool: return (p.global_position.x - jump_at) * dir >= 0.0, 120)
			var at := await _jump(p)
			if absf(at.y - LEDGE_Y) < 1.0:
				ran.append(int(jump_at - x0))
		check(ran.size() == 3, "and a running jump from either side lands on it (%s)" % [ran])
		await _place(w, f, p, 320.0, x0 - 8.0, FLOOR_Y)
		var miss := await _jump(p)
		check(absf(miss.y - FLOOR_Y) < 1.0, "a jump straight up from beside it comes back to the floor")


## The charge (250 px/s, 300 below half) is jumped where he stands, with the press anywhere
## in a window of 80 px of closing gap, or stood over on a ledge: its rock passes 18 px under.
func test_a_charge_is_jumped_or_stood_over() -> void:
	var s := await _boss_world()
	var w: World = s[0]
	var f: Foreman = s[1]
	var p := w.player
	for phase: int in [1, 2]:
		var clear := []
		for gap: int in [70, 90, 110, 130, 150]:
			await _place(w, f, p, 520.0, 250.0, FLOOR_Y, phase)
			_charge(f, -1)
			var jumped := false
			for i in 300:
				if not jumped and f.state == "charge" and f.global_position.x - p.global_position.x <= float(gap):
					p.input.jump_pressed = true
					p.input.jump_held = true
					jumped = true
				await frames(1)
				p.input.jump_pressed = false
				if f.state == "stunned":
					break
			_still(p)
			if p.hp == HP:
				clear.append(gap)
		check(clear.size() == 5, "phase %d: a jump pressed with the charge 70 to 150 px off clears it (%s)" % [phase, clear])
		for px: float in [90.0, 150.0]:
			await _place(w, f, p, 520.0, px, LEDGE_Y, phase)
			_charge(f, -1)
			var crashed := await _until(func() -> bool: return f.state == "stunned", 300)
			check(crashed and p.hp == HP, "phase %d: on the ledge at x %d the charge passes under him" % [phase, px])
			check(f.global_position.x < 60.0, "and ends against the sealed door's wall (x %.0f)" % f.global_position.x)
		# Standing still on the floor, he is run down.
		await _place(w, f, p, 520.0, 250.0, FLOOR_Y, phase)
		_charge(f, -1)
		await _until(func() -> bool: return f.state == "stunned", 300)
		check(p.hp < HP, "phase %d: standing on the floor, he is run down" % phase)


## The opening by playing: he waits on a ledge, the golem crashes into the wall beside it,
## he drops through the ledge (Down + Jump) and cuts. Five cuts or more in the one stun,
## on both sides and in both phases, and the golem's touch costs nothing.
func test_the_slumped_golem_is_cut_from_the_ledge_beside_it() -> void:
	var s := await _boss_world()
	var w: World = s[0]
	var f: Foreman = s[1]
	var p := w.player
	for phase: int in [1, 2]:
		for side: int in [-1, 1]:
			for off: float in [120.0, 150.0]:
				var px := off if side < 0 else 640.0 - off
				await _place(w, f, p, 320.0, px, LEDGE_Y, phase)
				_charge(f, side)
				await _until(func() -> bool: return f.state == "stunned", 300)
				check(f.punishable() and f.hp == Foreman.MAX_HP, "he is open, slumped against the wall")
				p.input.down = true
				await frames(1)
				p.input.jump_pressed = true
				await frames(2)
				_still(p)
				var r := await _punish(p, f, 56.0)
				await frames(30)
				# The crash's rocks still fall (three, four below half; one over where he stood): at
				# most one finds him while he cuts, and the golem's own rock never does.
				check(int(r[0]) >= 5 and HP - p.hp <= Rubble.DAMAGE, "phase %d, %s ledge from x %d: dropped through and cut him %d times in the one stun (%d dealt, the first %d frames in), no more than a rock lost (%d)" % [phase, "west" if side < 0 else "east", px, r[0], r[1], r[2], HP - p.hp])
	# From the floor it is a matter of where he stood: the stun is 1.8 s and he runs 165 px/s.
	for start: Array in [[200.0, 4], [320.0, 2]]:
		await _place(w, f, p, 590.0, start[0], FLOOR_Y)
		_charge(f, -1)
		var jumped := false
		for i in 400:
			if not jumped and f.state == "charge" and f.global_position.x - p.global_position.x <= 80.0:
				p.input.jump_pressed = true
				p.input.jump_held = true
				jumped = true
			await frames(1)
			p.input.jump_pressed = false
			if f.state == "stunned":
				break
		_still(p)
		_clear_rocks(w)
		var r := await _punish(p, f, 56.0)
		check(int(r[0]) >= int(start[1]) and p.hp == HP, "from the floor at x %d he jumps the charge, runs to the wall and lands %d cuts (%d or more)" % [start[0], r[0], start[1]])


## The fix. The slumped golem lies in the 64 px between the ledge's end and the wall, so the
## nearest way down to it, a step off the ledge's end, lands on it. That cost 20 every time.
## Slumped, its rock does not hurt to touch; once it is back on its feet it does again.
func test_a_slumped_golem_does_not_hurt_to_touch() -> void:
	var s := await _boss_world()
	var w: World = s[0]
	var f: Foreman = s[1]
	var p := w.player
	check(f.contact_damage == Foreman.CONTACT, "on its feet its rock hurts to touch (%d)" % f.contact_damage)
	for side: int in [-1, 1]:
		var unhurt := 0
		var tried := 0
		var on_him := 0
		for off: float in [90.0, 120.0, 150.0]:
			for release: int in [0, 6, 99]:
				var px := off if side < 0 else 640.0 - off
				await _place(w, f, p, 320.0, px, LEDGE_Y)
				_charge(f, side)
				await _until(func() -> bool: return f.state == "stunned", 300)
				_clear_rocks(w)
				p.input.move_x = side
				var left := -1
				for i in 100:
					await frames(1)
					if left < 0 and not p.is_on_floor():
						left = i
					if left >= 0 and i - left >= release:
						p.input.move_x = 0
					if (left >= 0 and p.is_on_floor()) or f.state != "stunned":
						break
				_still(p)
				tried += 1
				if p.hp == HP and absf(p.global_position.y - FLOOR_Y) < 1.0:
					unhurt += 1
				if absf(p.global_position.x - f.global_position.x) < 24.0:
					on_him += 1
		check(unhurt == tried, "%s wall: a step off the ledge's end onto the slumped golem costs nothing (%d of %d)" % ["west" if side < 0 else "east", unhurt, tried])
		check(on_him >= 1, "and some of those steps came down on him (%d)" % on_him)
	# Beside him, the hero cuts him, in full; still there when he is up, he is hurt.
	await _place(w, f, p, 320.0, 150.0, LEDGE_Y)
	_charge(f, -1)
	await _until(func() -> bool: return f.state == "stunned", 300)
	_clear_rocks(w)
	p.input.move_x = -1
	await _until(func() -> bool: return p.global_position.y > LEDGE_Y + 8.0, 100)
	_still(p)
	await _until(func() -> bool: return p.is_on_floor(), 100)
	var full := roundi(p.slash_damage * p.melee_mult)
	var r := await _punish(p, f, 40.0)
	check(int(r[0]) >= 3 and int(r[1]) >= full * int(r[0]), "he cuts the golem he landed beside, each cut in full (%d cuts, %d dealt)" % [r[0], r[1]])
	check(p.hp == HP, "and the stun costs him nothing")
	_clear_rocks(w)
	p.teleport(Vector2(f.global_position.x + 4.0, FLOOR_Y))
	await _until(func() -> bool: return f.state == "recover", 200)
	await frames(10)
	_clear_rocks(w)
	check(f.contact_damage == 0 and p.hp == HP, "rising (0.7 s), it still does not hurt: that is the time to step back")
	await _until(func() -> bool: return f.state != "recover", 100)
	f.set_state("dormant")
	await frames(3)
	check(f.contact_damage == Foreman.CONTACT and p.hp < HP, "back on its feet with the hero still against it, its rock hurts again (lost %d)" % (HP - p.hp))
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	check(bible.contains("Slumped, it does not hurt to touch (pass 709)"), "bible 7 says so")


## The pound and the throw. The fists come down on 56 px of floor before him after 0.75 s
## (0.56 below half): a hero beside him walks out. The wave that rolls out is hopped. The
## boulder is aimed at where he stood when it left the hand: a walk takes him out from under.
func test_the_pound_is_walked_out_of_and_its_wave_hopped() -> void:
	var s := await _boss_world()
	var w: World = s[0]
	var f: Foreman = s[1]
	var p := w.player
	for phase: int in [1, 2]:
		# Beside him: walk away a fifth of a second into the tell.
		await _place(w, f, p, 320.0, 350.0, FLOOR_Y, phase)
		f.facing = 1
		f.set_state("pound_tell")
		await frames(12)
		p.input.move_x = 1
		await _until(func() -> bool: return f.state == "pound", 120)
		await frames(70)
		_still(p)
		check(p.hp == HP, "phase %d: beside him, a walk away 0.2 s into the tell is clear of the fists and outruns the wave" % phase)
		# Standing off: the wave comes to him, and a hop clears it.
		for hop: bool in [true, false]:
			await _place(w, f, p, 320.0, 440.0, FLOOR_Y, phase)
			f.facing = 1
			f.set_state("pound_tell")
			var hopped := false
			for i in 150:
				var near := 9999.0
				for c in w.room.get_children():
					if c is Shockwave and c.direction == 1 and not c.is_queued_for_deletion():
						near = minf(near, p.global_position.x - c.global_position.x)
					elif c is Rubble:
						c.queue_free()  # phase 2's rocks are not this test's
				if hop and not hopped and near <= 36.0:
					p.input.jump_pressed = true
					p.input.jump_held = true
					hopped = true
				await frames(1)
				p.input.jump_pressed = false
				if f.state == "walk":
					f.set_state("dormant")
			_still(p)
			if hop:
				check(hopped and p.hp == HP, "phase %d: 120 px off, a hop clears the wave" % phase)
			else:
				check(HP - p.hp == Shockwave.DAMAGE, "phase %d: 120 px off, standing still he is struck by it (%d)" % [phase, HP - p.hp])
		# The boulder.
		for how: Array in [[0, false], [1, true]]:
			await _place(w, f, p, 320.0, 430.0, FLOOR_Y, phase)
			f.facing = 1
			f.set_state("throw_tell")
			await _until(func() -> bool: return f.state == "throw", 120)
			p.input.move_x = how[0]
			await frames(70)
			_still(p)
			f.set_state("dormant")
			check((p.hp == HP) == how[1], "phase %d: the boulder %s (lost %d)" % [phase, "misses a hero who walks on" if how[1] else "lands on one who stands", HP - p.hp])
