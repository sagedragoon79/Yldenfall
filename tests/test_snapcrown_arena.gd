extends TestSuite
## Snapcrown's Crown-Leaf on the new movement (pass 712, design bible 6.16 and 8.5). A scripted
## hero with what the critical path gives by the Crown-Leaf (the Climbing Glove, the Rune
## Dagger, the Delver's Pick, the Featherstep Boots, the Deluge and the Elven Stride) plays,
## with the real controller in the real sealed arena, each thing the fight asks of him: the
## bite left behind or strided away from, the vine jumped or strided into, the seeds walked
## out from under, the perches and pods reached, a torn gap crossed, and in phase 3 the lunge
## strided through with a wall at his back. The arena held. Three things in the fight did
## not, all older than the new jump. The jaws hanging open on the leaf, the one opening,
## hurt to touch: a hero who ran in a step too far paid 10 for it, twice. They do not now,
## until the head is back up. The bite took its aim on the frame it fell, faster than a run:
## a stride away half way through the tell was bitten where it ended. Now the jaws hold
## wide for 0.1 s and fall where he stood as they stopped. And the vine struck all 170 px
## of its reach on the frame it began, while it was drawn running out over the next sixth of
## a second: now a runner creeps out first and marks the reach, and the lash strikes only
## as far as it has come.

const HP := 9999
const FLOOR_Y := 320.0

func _until(cond: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await frames(1)
	return cond.call()

func _world() -> Array:
	var w := make_world({}, "boughs/crown_leaf")
	await frames(3)
	var p := w.player
	p.max_hp = HP
	p.hp = HP
	for k: String in p.abilities:
		p.abilities[k] = k in ["glove", "rune_dagger", "delvers_pick", "boots", "torrent", "stride"]
	p.teleport(cell_feet(8, 19))
	var f: Snapcrown = null
	for i in 60:
		await frames(1)
		f = runner.get_tree().get_first_node_in_group("boss") as Snapcrown
		if f != null:
			break
	await _until(func() -> bool: return f.state == "idle", 300)
	f.set_state("dormant")
	return [w, f]

func _still(p: Player) -> void:
	p.input.move_x = 0
	p.input.down = false
	p.input.up = false
	p.input.attack_pressed = false
	p.input.jump_pressed = false
	p.input.jump_held = false
	p.input.dash_pressed = false

func _place(f: Snapcrown, p: Player, px: float, py: float, phase := 1, root_x := 480.0, uprooted := false) -> void:
	# Dormant, the head lies low over the root: off, so it does not touch him as he is set down.
	f.head.set_active(false)
	f.set_state("dormant")
	f.hp = Snapcrown.MAX_HP
	f.phase = phase
	f.uprooted = uprooted or phase == 3
	f.global_position.x = root_x
	f._aimed = false
	p.teleport(Vector2(px, py))
	_still(p)
	await frames(20)
	await _until(func() -> bool: return not p.invulnerable, 120)
	# One frame at rest, so the head's hitbox is where it is drawn before it is on again.
	f.set_state("idle")
	await frames(1)
	f.global_position.x = root_x
	f.uprooted = uprooted
	f.head.global_position = f.rest_point()
	await frames(1)
	f.state_time = 0.0
	f.head.set_active(true)
	p.hp = HP
	f._from = f.head.global_position
	f.face_player()
	f._whip_dir = f.facing
	f._bites = 1
	f._last = ""

## Runs in on the open jaws, stops `stop` px from the head's middle and cuts until the head
## is back up. Returns [cuts landed, health dealt, health lost].
func _punish(p: Player, f: Snapcrown, stop: float) -> Array:
	var hp0 := f.hp
	var last := f.hp
	var hits := 0
	var fr := 0
	var php := p.hp
	while f.state in ["gape", "retract"] and fr < 300:
		var dx := f.head.global_position.x - p.global_position.x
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
	return [hits, hp0 - f.hp, php - p.hp]


func _act(p: Player, mode: String) -> void:
	match mode:
		"away": p.input.move_x = -1
		"toward": p.input.move_x = 1
		"jump":
			p.input.jump_pressed = true
			p.input.jump_held = true
		"dash_away":
			p.input.move_x = -1
			p.input.dash_pressed = true
		"dash_toward":
			p.input.move_x = 1
			p.input.dash_pressed = true
	await frames(1)
	p.input.jump_pressed = false
	p.input.dash_pressed = false


## The bite. The head rears with its jaws parting, then holds them wide for 0.1 s: where he
## stands as they stop is where they fall, 56 px wide, 0.18 s later. A step away begun by
## then, or a stride away, leaves them behind. Then the jaws hang open on the leaf, and
## running in on them costs nothing.
func test_the_bite_is_strided_away_from_and_the_open_jaws_do_not_hurt_to_touch() -> void:
	var s := await _world()
	var w: World = s[0]
	var f: Snapcrown = s[1]
	var p := w.player
	for phase: int in [1, 2]:
		var reacts: Array = [0, 10, 20, 30] if phase == 1 else [0, 8, 16, 22]
		var strided := 0
		var walked := 0
		for d: float in [30.0, 70.0, 105.0]:
			for react: int in reacts:
				await _place(f, p, 480.0 - d, FLOOR_Y, phase)
				f.set_state("bite_tell")
				await frames(react)
				await _act(p, "dash_away")
				await _until(func() -> bool: return f.state == "gape", 200)
				strided += 1 if p.hp == HP else 0
			for react: int in reacts:
				await _place(f, p, 480.0 - d, FLOOR_Y, phase)
				f.set_state("bite_tell")
				await frames(react)
				await _act(p, "away")
				await _until(func() -> bool: return f.state == "gape", 200)
				walked += 1 if p.hp == HP else 0
		check(strided == 12, "phase %d: a stride away, 0 to %.2f s into the tell, leaves the bite behind (%d of 12)" % [phase, reacts[3] / 60.0, strided])
		check(walked == 12, "phase %d: walking away from it, begun 0 to %.2f s into the tell, he is out from under the jaws (%d of 12)" % [phase, reacts[3] / 60.0, walked])
		# The aim is taken as the jaws stop, not as they fall.
		await _place(f, p, 480.0 - 70.0, FLOOR_Y, phase)
		f.set_state("bite_tell")
		var aim := f.tell(Snapcrown.BITE_TELL) - Snapcrown.BITE_LOCK
		await _until(func() -> bool: return f.state_time >= aim + 0.02, 200)
		var stood := p.global_position.x
		await _act(p, "dash_away")
		await _until(func() -> bool: return f.state == "gape", 200)
		check(p.hp == HP and absf(f.head.global_position.x - stood) < 2.0, "phase %d: the jaws fall where he stood as they stopped, %.2f s into the tell (%.0f against %.0f), and a stride after that is clear" % [phase, aim, f.head.global_position.x, stood])
		_still(p)
		await _place(f, p, 480.0 - 70.0, FLOOR_Y, phase)
		f.set_state("bite_tell")
		await _until(func() -> bool: return f.state_time >= f.tell(Snapcrown.BITE_TELL), 200)
		await _act(p, "away")
		await _until(func() -> bool: return f.state == "gape", 200)
		check(p.hp < HP, "phase %d: a step begun as they fall is too late (lost %d)" % [phase, HP - p.hp])
		await _place(f, p, 480.0 - 70.0, FLOOR_Y, phase)
		f.set_state("bite_tell")
		await _until(func() -> bool: return f.state == "gape", 200)
		check(p.hp < HP, "phase %d: standing still, he is bitten (lost %d)" % [phase, HP - p.hp])
	# The opening: the jaws on the leaf. Stopping short of them, on them, or in them.
	for stop: float in [40.0, 20.0, 6.0]:
		await _place(f, p, 480.0 - 60.0, FLOOR_Y, 1)
		f.set_state("bite_tell")
		await frames(20)
		await _act(p, "dash_away")
		await _until(func() -> bool: return f.state == "gape", 200)
		check(p.hp == HP and f.head.contact_damage == 0, "the bite strided away from, the jaws hang open and cost nothing to touch")
		var r := await _punish(p, f, stop)
		check(r[2] == 0, "running in to %d px from the open jaws and cutting until the head is back up costs nothing (lost %d)" % [stop, r[2]])
		check(r[0] >= 3 and r[1] >= 30, "and he lands three cuts or more in full (%d cuts, %d of %d)" % [r[0], r[1], Snapcrown.MAX_HP])
		check(f.state == "idle", "the head is back up (%s)" % f.state)
		await frames(2)
		check(f.head.contact_damage == Snapcrown.HEAD_TOUCH, "and costs %d to touch again (%d)" % [Snapcrown.HEAD_TOUCH, f.head.contact_damage])
	# Swaying over the root it still costs: a jump up into it.
	await _place(f, p, 400.0, FLOOR_Y, 1)
	f.set_state("idle")
	p.input.move_x = 1
	await _until(func() -> bool: return p.global_position.x >= 450.0, 60)
	await _act(p, "jump")
	await frames(30)
	_still(p)
	check(p.hp < HP, "a jump up into the swaying head costs (lost %d)" % (HP - p.hp))


## The vine. A runner creeps out along the leaf through the tell and marks the reach; then
## the lash runs out along it from the root in 0.175 s, and strikes only as far as it has
## come. He jumps it, or strides into it as it arrives.
func test_the_vine_strikes_only_as_far_as_it_has_come() -> void:
	var s := await _world()
	var w: World = s[0]
	var f: Snapcrown = s[1]
	var p := w.player
	# When it reaches a hero who only stands there, near the root and at the far end.
	var arrive := {}
	for d: float in [30.0, 100.0, 175.0]:
		await _place(f, p, 480.0 - d, FLOOR_Y, 1)
		f.set_state("whip_tell")
		var tell_hurt := false
		var early := false
		var at := -1
		for i in 200:
			await frames(1)
			if f.state == "whip_tell" and p.hp < HP:
				tell_hurt = true
			if f.state == "whip" and p.hp < HP and at < 0:
				at = roundi(f.state_time * 60.0)
				# The lash has come as far as his near side.
				early = f.whip_reach() + 12.0 < d - 8.0
			if f.state == "idle":
				break
		arrive[d] = at
		check(not tell_hurt, "the runner hurts nothing through the tell (%d px off)" % d)
		check(at >= 0 and not early, "standing %d px off, the lash strikes him once it has come that far (frame %d of the lash, reach %.0f)" % [d, at, f.whip_reach()])
	check(int(arrive[175.0]) - int(arrive[30.0]) >= 6, "it reaches the far end a tenth of a second or more after the near (frames %d and %d)" % [arrive[30.0], arrive[175.0]])
	for phase: int in [1, 2]:
		var tell_frames := roundi(f.tell(Snapcrown.WHIP_TELL) * 60.0) if phase == 1 else roundi(maxf(Enemy.MIN_TELEGRAPH, Snapcrown.WHIP_TELL * Snapcrown.FAST) * 60.0)
		var jumped := 0
		var tried := 0
		for d: float in [80.0, 110.0, 135.0]:
			for before: int in [26, 16, 8, 2]:
				if before > tell_frames:
					continue
				await _place(f, p, 480.0 - d, FLOOR_Y, phase)
				f.set_state("whip_tell")
				await frames(tell_frames - before)
				await _act(p, "jump")
				await _until(func() -> bool: return f.state == "idle", 200)
				_still(p)
				tried += 1
				jumped += 1 if p.hp == HP else 0
		check(jumped == tried and tried == 12, "phase %d: short of the bud, a jump pressed 0.43 to 0.03 s before the lash clears it, 80 to 135 px off (%d of %d)" % [phase, jumped, tried])
		# Striding into it: the dash's 0.1 s is on him as the lash's head arrives.
		var strided := 0
		for d: float in [120.0, 150.0, 175.0]:
			await _place(f, p, 480.0 - d, FLOOR_Y, phase)
			f.set_state("whip_tell")
			await _until(func() -> bool: return f.state == "whip" and f.whip_reach() + 12.0 >= d - 60.0, 200)
			await _act(p, "dash_toward")
			await _until(func() -> bool: return f.state == "idle", 200)
			_still(p)
			strided += 1 if p.hp == HP else 0
		check(strided == 3, "phase %d: a stride into the lash as its head comes within 50 px goes through it (%d of 3)" % [phase, strided])


## Phase 3: torn loose it walks him down, and its bites carry the whole plant. With a wall
## at his back the way out is through: a stride under the jaws as they fall.
func test_the_lunge_is_strided_through_with_a_wall_at_his_back() -> void:
	var s := await _world()
	var w: World = s[0]
	var f: Snapcrown = s[1]
	var p := w.player
	var through := 0
	var cuts := 0
	for react: int in [0, 12, 24, 30]:
		await _place(f, p, 24.0, FLOOR_Y, 3, 64.0, true)
		f.set_state("bite_tell")
		await frames(react)
		await _act(p, "dash_toward")
		await _until(func() -> bool: return f.state == "gape", 200)
		_still(p)
		through += 1 if p.hp == HP and p.global_position.x > f.global_position.x else 0
		var r := await _punish(p, f, 30.0)
		cuts += 1 if r[0] >= 3 and r[2] == 0 else 0
	check(through == 4, "cornered in phase 3, a stride toward it, 0 to 0.5 s after the tell begins, comes out past it unhurt (%d of 4)" % through)
	check(cuts == 4, "and he turns and lands three cuts or more on the jaws behind him, paying nothing (%d of 4)" % cuts)
	await _place(f, p, 24.0, FLOOR_Y, 3, 64.0, true)
	f.set_state("bite_tell")
	await _until(func() -> bool: return f.state == "gape", 200)
	check(p.hp < HP, "standing in the corner, he is bitten (lost %d)" % (HP - p.hp))
	# In the open it is outrun: 80 px/s against his run.
	await _place(f, p, 300.0, FLOOR_Y, 3, 480.0, true)
	f.set_state("idle")
	p.input.move_x = -1
	await frames(60)
	_still(p)
	check(absf(p.global_position.x - f.global_position.x) > 180.0 + 60.0, "in the open a second's run leaves it behind (%.0f px off)" % absf(p.global_position.x - f.global_position.x))


## The leaf's furniture on the new jump: the low perches are the Featherstep Boots' second
## jump, the high ones the bounce-pods', and neither is a rest: the seeds find him there.
## A torn gap is four tiles: jumped at a run, or strided.
func test_the_perches_the_pods_and_a_torn_gap() -> void:
	var s := await _world()
	var w: World = s[0]
	var f: Snapcrown = s[1]
	var p := w.player
	await _place(f, p, 248.0, FLOOR_Y, 1)
	await _act(p, "jump")
	await _until(func() -> bool: return p.velocity.y >= 0.0, 60)
	check(p.global_position.y > 224.0, "one jump from the leaf tops out under the low perch (feet at %.0f, perch at 224)" % p.global_position.y)
	p.input.jump_pressed = true
	await frames(1)
	p.input.jump_pressed = false
	await frames(8)
	await _until(func() -> bool: return p.is_on_floor(), 120)
	_still(p)
	check(absf(p.global_position.y - 224.0) < 1.0, "the Boots' second jump lands him on it (feet at %.0f)" % p.global_position.y)
	# A pod stands under each high perch.
	await _place(f, p, 130.0, FLOOR_Y, 1)
	p.input.move_x = -1
	await _act(p, "jump")
	for i in 120:
		var off := 72.0 - p.global_position.x
		p.input.move_x = int(signf(off)) if absf(off) > 3.0 else 0
		await frames(1)
		if p.global_position.y < 200.0 and p.velocity.y < 0.0:
			break
	p.input.move_x = 0
	_still(p)
	await frames(10)
	await _until(func() -> bool: return p.is_on_floor(), 240)
	check(absf(p.global_position.y - 176.0) < 1.0, "landing on the west pod throws him up onto the high perch (feet at %.0f, %.0f)" % [p.global_position.x, p.global_position.y])
	# Neither is a rest.
	for spot: Vector2 in [Vector2(250.0, 224.0), Vector2(60.0, 176.0)]:
		await _place(f, p, spot.x, spot.y, 1)
		f.set_state("idle")
		await _until(func() -> bool: return p.hp < HP, 1200)
		check(p.hp < HP, "a hero who stands on the perch at %d, %d is found by the seeds within 20 s (lost %d)" % [spot.x, spot.y, HP - p.hp])
		f.set_state("dormant")
		for seed in runner.get_tree().get_nodes_in_group("small_projectile"):
			seed.queue_free()
	# A gap torn where the jaws came down, well clear of the root.
	await _place(f, p, 250.0, FLOOR_Y, 2)
	f._tear_leaf(330.0)
	await frames(3)
	check(f.gaps.size() == 1, "the leaf tears (%s)" % [f.gaps])
	var g: Vector2i = f.gaps[0]
	var west := g.x * 16.0
	var east := (g.y + 1) * 16.0
	for how: String in ["jump", "stride"]:
		await _place(f, p, west - 70.0, FLOOR_Y, 2)
		p.input.move_x = 1
		await _until(func() -> bool: return p.global_position.x >= west - 10.0, 120)
		if how == "jump":
			p.input.jump_pressed = true
			p.input.jump_held = true
		else:
			p.input.dash_pressed = true
		await frames(1)
		p.input.jump_pressed = false
		p.input.dash_pressed = false
		await _until(func() -> bool: return p.global_position.x >= east + 8.0 and p.is_on_floor(), 120)
		_still(p)
		check(p.hp == HP and p.global_position.x >= east and absf(p.global_position.y - FLOOR_Y) < 1.0, "the %d px gap is crossed by a %s from its lip (at %.0f, %.0f, lost %d)" % [east - west, how, p.global_position.x, p.global_position.y, HP - p.hp])


## The vine is aimed (pass 730). Its runner followed no one: the bud sat 170 px off, so a hero
## who stood further off than that was never reached, and the vine was every other far move.
## Now the runner follows him through the tell to a bud just past his far side, out to the
## wall, and holds still for its last 0.15 s. Where the lash's head reaches the bud its tip
## cracks up out of the leaf, as tall as a jump, so a jump over the vine at the bud is struck.
## The answers are the ones the fight names: stride into the lash as it comes, or be out past
## the bud before it gets there. A jump still clears the flat lash nearer the root.
func test_the_vine_is_aimed_and_its_tip_cracks_at_the_bud() -> void:
	var s := await _world()
	var w: World = s[0]
	var f: Snapcrown = s[1]
	var p := w.player
	var half := Player.BODY_SIZE.x * 0.5
	for phase: int in [1, 2]:
		var tell_frames := roundi(f.tell(Snapcrown.WHIP_TELL) * 60.0) if phase == 1 else roundi(maxf(Enemy.MIN_TELEGRAPH, Snapcrown.WHIP_TELL * Snapcrown.FAST) * 60.0)
		var lock_frames := roundi(Snapcrown.WHIP_LOCK * 60.0)
		# Standing still anywhere on the leaf, on either side, he is struck.
		var struck := 0
		var placed := 0
		for x: float in [40.0, 120.0, 200.0, 280.0, 330.0, 640.0, 760.0, 810.0]:
			await _place(f, p, x, FLOOR_Y, phase)
			f._whip_dir = int(signf(x - 480.0))
			f.set_state("whip_tell")
			await frames(2)
			var bud := f.whip_bud_x()
			var past := (bud - (x + half)) if x > 480.0 else ((x - half) - bud)
			var at_wall := bud <= 40.0 or bud >= 920.0
			var shortest := f._whip_len == Snapcrown.WHIP_REACH and past >= Snapcrown.WHIP_PAST
			placed += 1 if absf(past - Snapcrown.WHIP_PAST) <= 1.0 or at_wall or shortest else 0
			await _until(func() -> bool: return f.state == "idle", 200)
			struck += 1 if p.hp < HP else 0
		check(struck == 8, "phase %d: standing still 150 to 440 px off on either side (clear of the pods), the vine reaches him (%d of 8)" % [phase, struck])
		check(placed == 8, "phase %d: the bud sits %d px past his far side, or at the wall, never nearer the root than %d px (%d of 8)" % [phase, Snapcrown.WHIP_PAST, Snapcrown.WHIP_REACH, placed])
		# The runner follows him until it holds, then stays where it was.
		await _place(f, p, 250.0, FLOOR_Y, phase)
		f.set_state("whip_tell")
		await frames(1)
		var bud0 := f.whip_bud_x()
		p.input.move_x = -1
		await frames(tell_frames - lock_frames - 4)
		var bud1 := f.whip_bud_x()
		await frames(6)
		var held := f.whip_bud_x()
		await frames(lock_frames - 4)
		var bud2 := f.whip_bud_x()
		await _until(func() -> bool: return f.state == "idle", 200)
		_still(p)
		check(bud1 < bud0 - 40.0, "phase %d: a hero who walks off through the tell is followed (bud %.0f, then %.0f)" % [phase, bud0, bud1])
		check(absf(bud2 - held) < 0.5, "phase %d: in its last %.2f s the bud holds still (%.0f, %.0f)" % [phase, Snapcrown.WHIP_LOCK, held, bud2])
		check(p.hp == HP, "phase %d: so walking on past it as it holds leaves the lash behind (lost %d)" % [phase, HP - p.hp])
		# At the bud a jump is struck by the crack, pressed at any point late in the tell.
		var jumped := 0
		var tried := 0
		for d: float in [175.0, 260.0, 340.0]:
			for before: int in [16, 8, 2]:
				await _place(f, p, 480.0 - d, FLOOR_Y, phase)
				f.set_state("whip_tell")
				await frames(tell_frames - before)
				await _act(p, "jump")
				await _until(func() -> bool: return f.state == "idle", 200)
				_still(p)
				await _until(func() -> bool: return p.is_on_floor(), 120)
				tried += 1
				jumped += 1 if p.hp == HP else 0
		check(tried == 9 and jumped == 0, "phase %d: at the bud, 175 to 340 px off (clear of the pods), a jump is struck by the tip's crack (%d of %d clear)" % [phase, jumped, tried])
		# A stride into the lash as its head comes within 50 px goes through it, wall at his back or not.
		var strided := 0
		for d: float in [175.0, 300.0, 440.0]:
			await _place(f, p, 480.0 - d, FLOOR_Y, phase)
			f.set_state("whip_tell")
			await _until(func() -> bool: return f.state == "whip" and f.whip_reach() + 12.0 >= d - 60.0, 200)
			await _act(p, "dash_toward")
			await _until(func() -> bool: return f.state == "idle", 200)
			_still(p)
			strided += 1 if p.hp == HP else 0
		check(strided == 3, "phase %d: a stride into the lash as its head comes within 50 px goes through it, 175 to 440 px off (%d of 3)" % [phase, strided])
		# Away from the root as the bud holds: out past it in time from 300 px.
		await _place(f, p, 480.0 - 300.0, FLOOR_Y, phase)
		f.set_state("whip_tell")
		await frames(tell_frames - lock_frames + 1)
		p.input.move_x = -1
		await _until(func() -> bool: return f.state == "idle", 200)
		_still(p)
		check(p.hp == HP, "phase %d: a step away begun as the bud holds is out past the crack (lost %d)" % [phase, HP - p.hp])
	# The crack stands as tall as a jump and no taller than a low perch's planks.
	check(Snapcrown.CRACK_HEIGHT > 68.6 and Snapcrown.CRACK_HEIGHT < 96.0, "the crack (%d px) is taller than a jump's 68.6 px and short of the low perches' 96" % Snapcrown.CRACK_HEIGHT)


## Pass 747. The jaws fall on the leaf and nowhere else, and the lash lay flat along it, so
## a hero who stood on one of the crown-leaf's perches was reached by nothing the fight is
## built on: only the seeds, and the brood from phase 2. The vine climbs now. Its runner
## creeps out along the leaf to the near edge of the perch he stands on, up its face and out
## along its top to a bud just past him, held inside the perch's own run; the lash follows
## that path and strikes only as far as it has come, and its tip cracks at the bud off the
## perch's top. And while he stands over the leaf the near move is the vine too, however
## close the plant comes, because the jaws cannot rise to him. The answers up there are the
## ones the fight names: stride into the lash as it arrives, or be off the perch before it
## comes.
func test_the_vine_climbs_to_the_perch_he_stands_on() -> void:
	var s := await _world()
	var w: World = s[0]
	var f: Snapcrown = s[1]
	var p := w.player
	# The east low perch (feet at 224, from x 224 to 304 on the root's west and 656 to 736
	# on its east) and the west high perch (feet at 176, x 16 to 128).
	for perch: Vector3 in [Vector3(700.0, 224.0, 1), Vector3(690.0, 224.0, 2), Vector3(72.0, 176.0, 1)]:
		await _place(f, p, perch.x, perch.y, int(perch.z))
		check(f.hero_above_leaf(), "at %d, %d he stands over the leaf, out of the jaws' reach" % [perch.x, perch.y])
		f._aim_whip()
		check(f.whip_climbs(), "the runner climbs to him (flat %.0f, rise %.0f, top %.0f)" % [f._whip_flat, f._whip_rise, f._whip_top])
		check(absf(f.whip_bud_y() - perch.y) < 0.5, "and its bud stands on the perch's own top (%.0f, perch %d)" % [f.whip_bud_y(), perch.y])
		var ledge := f.hero_ledge()
		var far := ledge.end.x if f._whip_dir > 0 else ledge.position.x
		check(absf(f.whip_bud_x() - far) < 1.0, "at the perch's far edge, the whole plank run (bud %.0f, edge %.0f)" % [f.whip_bud_x(), far])
		check(f.whip_bud_x() >= ledge.position.x - 1.0 and f.whip_bud_x() <= ledge.end.x + 1.0, "and inside the perch's run (bud %.0f, perch %.0f to %.0f)" % [f.whip_bud_x(), ledge.position.x, ledge.end.x])
		check(absf(f.crack_rect().end.y - perch.y) < 0.5, "the tip cracks off the perch, not the leaf (crack foot %.0f)" % f.crack_rect().end.y)
	# It reaches him there, standing still, and nothing of the tell does.
	for perch: Vector3 in [Vector3(700.0, 224.0, 1), Vector3(72.0, 176.0, 1)]:
		await _place(f, p, perch.x, perch.y, int(perch.z))
		f.set_state("whip_tell")
		var tell_hurt := false
		var hurt := false
		for i in 240:
			await frames(1)
			if p.hp < HP:
				if f.state == "whip_tell":
					tell_hurt = true
				hurt = true
			if f.state == "idle":
				break
		_still(p)
		check(not tell_hurt, "the runner climbing to %d, %d hurts nothing through the tell" % [perch.x, perch.y])
		check(hurt, "standing still on the perch at %d, %d, the climbed lash strikes him (lost %d)" % [perch.x, perch.y, HP - p.hp])
	# The near move is the vine too while he is up there: the jaws would fall on the leaf
	# below him. Phase 3, with the plant scuttled in under the perch.
	for phase: int in [1, 3]:
		var picks := {}
		for i in 6:
			await _place(f, p, 700.0, 224.0, phase, 660.0, phase == 3)
			f._last = ""
			f._bites = 1
			f._choose()
			picks[f._last] = int(picks.get(f._last, 0)) + 1
		check(int(picks.get("bite", 0)) == 0, "phase %d: within the bite's reach of a perched hero it never bites (%s)" % [phase, picks])
	# And the answers have room up there: a jump over the flat lash short of the bud, and
	# a stride into its head. Both are the leaf's own answers (pass 730).
	for how: String in ["jump", "stride"]:
		await _place(f, p, 690.0, 224.0, 1)
		f.set_state("whip_tell")
		if how == "jump":
			await frames(roundi(f.tell(Snapcrown.WHIP_TELL) * 60.0) - 6)
			await _act(p, "jump")
		else:
			# He stands a stride past the lip, so the stride goes in as the lash comes over
			# it; east of the root, the stride into its head runs west.
			await _until(func() -> bool: return f.state == "whip" and f.whip_reach() >= f._whip_flat + f._whip_rise - 30.0, 240)
			await _act(p, "dash_away")
		await _until(func() -> bool: return f.state == "idle", 240)
		_still(p)
		check(p.hp == HP, "a %s answers the climbed lash on the perch (lost %d)" % [how, HP - p.hp])
	# Standing at the bud, the perch's far end, the tip's crack strikes him as it does on
	# the leaf: the plank is never a rest.
	await _place(f, p, 730.0, 224.0, 1)
	f.set_state("whip_tell")
	await _until(func() -> bool: return f.state == "idle", 240)
	_still(p)
	check(p.hp < HP, "standing at the bud on the perch's far end, the crack strikes him (lost %d)" % (HP - p.hp))
