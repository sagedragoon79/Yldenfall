extends TestSuite
## Thane Vorrund's Hall of Still Water on the new movement (pass 714, design bible 6.16 and
## 8.7). A scripted hero with what the critical path gives by the throne (the Glove, the Rune
## Dagger, the Delver's Pick, the Featherstep Boots, the Deluge, the Elven Stride, Emberfall,
## the Tempest Lance, Wisplight, the Seer's Lens and the Stillstone) plays, with the real
## controller in the real sealed arena, each thing the fight asks of him. The leap (a step
## away, then a jump over its wave), the cracked king's line of spikes (a jump as the axe
## comes down) and the reeling king's cuts held. Three things did not. The stair of held
## shards was four footholds and then 120 px of dais to his crown: lab A's jump floats, one
## turn of the glass carries four footholds and no more (pass 705), and the crown was a
## fifth. It is three shards now, and he stands at the dais's front, so his crown is the
## fourth. Thrown from the throne he slid 470 px down the hall at 260 px/s for as long as
## he lay open, and a hero who ran at 165 landed no cut: he lies where he lands now, at the
## dais's foot, and the opening is counted from there. And reeling or fallen, the one
## opening, he cost 16 to touch: he costs nothing.

const HP := 9999
const FLOOR_Y := 464.0
## How far over the crown he lets Jump go, and how near it he strikes (pass 833): from higher
## up the cut is spent before he is down to it. Any release from 24 to 64 px climbs free.
const OVER_CROWN := 44.0
const CROWN_CUT := 24.0
const KIT := ["glove", "rune_dagger", "delvers_pick", "boots", "torrent", "stride", "fire", "thunder", "wisplight", "seers_lens", "stillstone"]

func _until(cond: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await frames(1)
	return cond.call()

func _world() -> Array:
	TimeStop.reset()
	var w := make_world({}, "vorrhallow/throne_hall")
	await frames(3)
	var p := w.player
	p.max_hp = HP
	p.hp = HP
	for k: String in p.abilities:
		p.abilities[k] = k in KIT
	p.teleport(cell_feet(10, 28))
	var b: ThaneVorrund = null
	for i in 60:
		await frames(1)
		b = runner.get_tree().get_first_node_in_group("boss") as ThaneVorrund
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
	p.input.stillstone_pressed = false

func _shards(w: World) -> Array:
	var out := []
	for c in w.room.get_children():
		if c is CrystalShard and not c.is_queued_for_deletion():
			out.append(c)
	out.sort_custom(func(a: CrystalShard, c: CrystalShard) -> bool: return a.global_position.x > c.global_position.x)
	return out

## Puts him on the throne, warded, with no guard to come, and the hero at `x` on the floor.
func _throne(w: World, b: ThaneVorrund, x: float) -> void:
	TimeStop.reset()
	var p := w.player
	for c in w.room.get_children():
		if c is CrystalShard or c is ShadeKnight:
			c.queue_free()
	b.phase = 2
	b.hp = 150
	b.guards_called = ThaneVorrund.GUARDS
	b._stagger = 0.0
	b.collision_mask = Player.LAYER_WORLD
	b.global_position = b.seat()
	b.velocity = Vector2.ZERO
	b.set_state("ward")
	b._wave = 0.0
	p.teleport(Vector2(x, FLOOR_Y))
	p.velocity = Vector2.ZERO
	_still(p)
	await frames(10)
	await _until(func() -> bool: return not p.invulnerable, 120)
	p.hp = HP

## One climb: he waits by the stair's foot, turns the glass `turn` frames after the crown
## blazes out (the summon), and climbs: each foothold in turn, then up and over onto the
## crown. He is not perfect: he gives away `start_lag` frames after the turn and `lag` on
## every landing. Returns [thrown, frames from the turn, hp lost at the blow, hp lost by
## the time the king is up again, a note, the footholds' tops].
func _climb(w: World, b: ThaneVorrund, turn: int, boots := true, trace := false, start_lag := 12, lag := 6) -> Array:
	var foot := b.dais.position.x - 24.0 - ThaneVorrund.SHARD_STEP * (ThaneVorrund.SHARDS - 1) - 44.0
	await _throne(w, b, foot)
	var p := w.player
	p.abilities["boots"] = boots
	b._wave = ThaneVorrund.WAVE_GAP
	await _until(func() -> bool: return b.state == "summon_tell", 30)
	await _until(func() -> bool: return b.state == "ward", 60)
	await frames(turn)
	p.input.stillstone_pressed = true
	await frames(1)
	p.input.stillstone_pressed = false
	var sh := _shards(w)
	var tops: Array[float] = []
	var xs: Array[float] = []
	for s: CrystalShard in sh:
		tops.append(s.global_position.y - CrystalShard.SIZE.y * 0.5 if s.state == "rise" else 9999.0)
		xs.append(s.global_position.x)
	var crown_y := b.global_position.y - b.body_size.y
	var f := 0
	var landed := start_lag - lag
	var was_floor := true
	var dj := false
	var need_dj := false
	var note := ""
	var hp_at_blow := -1
	var goal := -1  # the foothold he has jumped for (-1 none, -2 the crown)
	while f < 200:
		var pos := p.global_position
		var on := p.is_on_floor()
		if on and not was_floor:
			landed = f
			dj = false
			goal = -1
		was_floor = on
		if b.state == "fallen":
			hp_at_blow = HP - p.hp
			break
		# Time running again breaks the stair, not a leap already made: he is done when he
		# is back on the ground with no stair.
		if not TimeStop.active() and f > 5 and (on or goal != -2):
			note = "time ran on at (%.0f, %.0f)" % [pos.x, pos.y]
			break
		_still(p)
		if on:
			var cur := sh.size()
			for i in sh.size():
				if absf(pos.x - xs[i]) < 16.0 and absf(pos.y - tops[i]) < 3.0:
					cur = i
			if cur == 0:
				if f >= landed + lag:
					goal = -2
					need_dj = pos.y - crown_y > 54.0
					p.input.jump_pressed = true
					p.input.jump_held = true
			else:
				# The next foothold up, in order; one that has not broken out of the floor is passed by.
				var next := cur - 1
				while next > 0 and pos.y - tops[next] < 4.0:
					next -= 1
				if pos.x < xs[next] - 46.0:
					p.input.move_x = 1
				elif f >= landed + lag:
					goal = next
					need_dj = pos.y - tops[next] > 56.0
					p.input.move_x = 1
					p.input.jump_pressed = true
					p.input.jump_held = true
		elif goal >= 0:
			var ahead := pos.x + p.velocity.x * 0.12
			p.input.move_x = 0 if absf(xs[goal] - ahead) < 3.0 else int(signf(xs[goal] - ahead))
			# He lets Jump go once his feet are over the foothold: a held jump floats.
			p.input.jump_held = pos.y > tops[goal] - 8.0
			if need_dj and not dj and p.velocity.y >= -10.0:
				p.input.jump_pressed = true
				dj = true
		elif goal == -2:
			# Straight up beside his ward, then over onto the crown.
			var dx := b.global_position.x - pos.x
			var over := pos.y < crown_y - 4.0
			if over:
				p.input.move_x = 1 if dx > 4.0 else (-1 if dx < -4.0 else 0)
			else:
				p.input.move_x = 0 if absf(xs[0] - pos.x) < 3.0 else int(signf(xs[0] - pos.x))
			# He lets Jump go once he is well over the crown, as on every foothold. (Until pass
			# 833 the vault stood 98 px over it and stopped a held jump for him.)
			p.input.jump_held = pos.y > crown_y - OVER_CROWN
			if need_dj and not dj and p.velocity.y >= -10.0:
				p.input.jump_pressed = true
				dj = true
			if over and absf(dx) < 26.0 and pos.y > crown_y - CROWN_CUT and p.velocity.y > -20.0:
				p.input.down = true
				p.input.attack_pressed = f % 2 == 0
		if trace and f % 3 == 0 and f > 60:
			print("  f=%d pos=(%.0f,%.0f) on=%s goal=%d mx=%d jp=%s vy=%.0f dn=%s lost=%d" % [f, pos.x, pos.y, on, goal, p.input.move_x, p.input.jump_pressed, p.velocity.y, p.input.down, HP - p.hp])
		await frames(1)
		f += 1
	_still(p)
	var thrown := b.state == "fallen"
	p.abilities["boots"] = true
	return [thrown, f, hp_at_blow, HP - p.hp, note, tops]


## Runs him in to `stop` px of the king and cuts while `cond` holds. Returns [cuts, damage].
func _cut_while(p: Player, b: ThaneVorrund, stop: float, cond: Callable) -> Array:
	var hits := 0
	var hp0 := b.hp
	var last := b.hp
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
	return [hits, hp0 - b.hp]


## The climb, as a player makes it. He waits by the stair's foot and turns the glass
## anywhere from 0.67 to 1.77 s after the crown blazes: with the Boots every one of those
## turns ends with a blow down on the crown.
func test_one_turn_of_the_glass_carries_him_up_the_shards_and_onto_the_crown() -> void:
	var s := await _world()
	var w: World = s[0]
	var b: ThaneVorrund = s[1]
	check(ThaneVorrund.SHARDS + 1 <= 4, "the stair and the crown are four footholds, what one turn of the glass carries (%d shards)" % ThaneVorrund.SHARDS)
	check_near(b.seat().x - (b.dais.position.x - 24.0), ThaneVorrund.SHARD_STEP, 0.5, "he stands one step of the stair past its top shard")
	var turns := [40, 48, 56, 64, 70, 76, 82, 90, 98, 106]
	var thrown := 0
	var free := 0
	var slowest := 0
	for turn: int in turns:
		var r: Array = await _climb(w, b, turn)
		thrown += 1 if r[0] else 0
		free += 1 if r[0] and r[2] == 0 else 0
		slowest = maxi(slowest, r[1])
	check(thrown == turns.size(), "with the Boots, the glass turned %.2f to %.2f s after his crown blazes ends with a blow on it (%d of %d)" % [turns[0] / 60.0, turns[-1] / 60.0, thrown, turns.size()])
	check(free >= turns.size() - 1, "and all but one of those climbs cost nothing (%d of %d)" % [free, turns.size()])
	check(slowest <= 200, "the slowest takes %.2f s from the turn: a leap made before time runs again still lands" % (slowest / 60.0))
	# With no second jump the stair is climbed when the glass is turned as the last shard
	# clears the floor.
	var bare := 0
	for turn: int in [64, 70, 76]:
		var r: Array = await _climb(w, b, turn, false)
		bare += 1 if r[0] and r[2] == 0 else 0
	check(bare == 3, "on single jumps alone, a turn 1.07 to 1.27 s after the blaze is climbed free (%d of 3)" % bare)
	TimeStop.reset()


## Thrown from the throne he lands before the dais and lies there, open, for FALLEN
## seconds from when he lands. A hero who comes down off the crown and cuts him until he
## rises is charged nothing, from any distance up to a blade's length.
func test_thrown_he_lies_at_the_foot_of_the_dais_and_costs_nothing_to_touch() -> void:
	var s := await _world()
	var w: World = s[0]
	var b: ThaneVorrund = s[1]
	var p := w.player
	for stop: float in [50.0, 30.0, 6.0]:
		var r: Array = await _climb(w, b, 70)
		check(r[0], "he is thrown from the throne")
		b.hp = 150
		var c: Array = await _cut_while(p, b, stop, func() -> bool: return b.state == "fallen")
		var off := b.dais.position.x - b.global_position.x
		check(off >= 40.0 and off <= 140.0 and absf(b.global_position.y - b.floor_y()) < 2.0, "he lies on the hall floor before the dais (%.0f px from its face)" % off)
		check(c[0] >= 4, "running in to %d px and cutting until he rises lands four cuts or more (%d cuts, %d)" % [stop, c[0], c[1]])
		check(p.hp == HP, "and costs nothing (lost %d)" % (HP - p.hp))
		check(b.state == "walk", "then he duels again (%s)" % b.state)
		await frames(2)
		check(b.contact_damage == ThaneVorrund.CONTACT, "and costs %d to touch (%d)" % [ThaneVorrund.CONTACT, b.contact_damage])
	TimeStop.reset()


## Reeling from a parry, the duel's opening, he costs nothing to touch either.
func test_the_reeling_king_costs_nothing_to_touch() -> void:
	var s := await _world()
	var w: World = s[0]
	var b: ThaneVorrund = s[1]
	var p := w.player
	for stop: float in [50.0, 30.0, 6.0]:
		await _duel(b, p, 1, Vector2(400, FLOOR_Y), Vector2(300, FLOOR_Y))
		b.set_state("walk")
		b.stagger()
		var c: Array = await _cut_while(p, b, stop, func() -> bool: return b.is_staggered())
		check(c[0] >= 3, "running in to %d px of the reeling king lands three cuts or more (%d)" % [stop, c[0]])
		check(p.hp == HP, "and costs nothing (lost %d)" % (HP - p.hp))
	await frames(3)
	check(b.contact_damage == ThaneVorrund.CONTACT, "on his feet he costs %d to touch (%d)" % [ThaneVorrund.CONTACT, b.contact_damage])


## Places the two on the hall floor for a duel, the king idle and the hero whole.
func _duel(b: ThaneVorrund, p: Player, phase: int, king: Vector2, hero: Vector2) -> void:
	TimeStop.reset()
	b.phase = phase
	b.hp = 300 if phase == 1 else 60
	b._stagger = 0.0
	b.global_position = king
	b.velocity = Vector2.ZERO
	b.collision_mask = Player.LAYER_WORLD
	p.teleport(hero)
	_still(p)
	b.set_state("recover")
	await frames(5)
	await _until(func() -> bool: return not p.invulnerable, 120)
	p.hp = HP


## The leap comes down where he stood as its tell ended, with a wave rolling each way. A
## step away and a jump over the wave answers it whenever the step begins; standing still
## is struck.
func test_the_leap_is_stepped_out_from_under_and_its_wave_jumped() -> void:
	var s := await _world()
	var w: World = s[0]
	var b: ThaneVorrund = s[1]
	var p := w.player
	var clear := 0
	var reacts := [20, 36, 50, 60]
	for react: int in reacts:
		await _duel(b, p, 1, Vector2(550, FLOOR_Y), Vector2(300, FLOOR_Y))
		b.set_state("leap_tell")
		await frames(react)
		var jumped := false
		for i in 200:
			_still(p)
			var wave: Shockwave = null
			for c in w.room.get_children():
				if c is Shockwave and signf(p.global_position.x - c.global_position.x) == float(c.direction):
					wave = c
			if b.state in ["leap_tell", "leap"]:
				p.input.move_x = -1
			if wave != null and not jumped and absf(wave.global_position.x - p.global_position.x) < 45.0:
				jumped = true
				p.input.jump_pressed = true
			p.input.jump_held = jumped
			await frames(1)
			if b.state == "walk":
				break
		clear += 1 if p.hp == HP else 0
		_still(p)
	check(clear == reacts.size(), "a step away begun %.2f to %.2f s into the leap, then a jump over the wave, costs nothing (%d of %d)" % [reacts[0] / 60.0, reacts[-1] / 60.0, clear, reacts.size()])
	await _duel(b, p, 1, Vector2(550, FLOOR_Y), Vector2(300, FLOOR_Y))
	b.set_state("leap_tell")
	await _until(func() -> bool: return b.state == "recover", 200)
	check(p.hp < HP, "standing still, he is struck (lost %d)" % (HP - p.hp))


## Cracked, he drives the axe into the floor and six spikes burst out in a line. A jump
## begun as the axe comes down clears them, close in or at the line's end.
func test_the_cracked_kings_spikes_are_jumped() -> void:
	var s := await _world()
	var b: ThaneVorrund = s[1]
	var p: Player = s[0].player
	var clear := 0
	var tries := 0
	for off: float in [30.0, 60.0, 110.0]:
		# The line runs out from him 0.08 s a spike, so its far end is jumped a little later.
		for react: int in ([24, 28, 32] if off > 100.0 else [18, 24, 28]):
			await _duel(b, p, 3, Vector2(500, FLOOR_Y), Vector2(500 - off, FLOOR_Y))
			b.face_player()
			b.set_state("burst_tell")
			await frames(react)
			p.input.jump_pressed = true
			p.input.jump_held = true
			await frames(1)
			p.input.jump_pressed = false
			# Until the last spike has sunk, and before his next chop.
			await frames(84 - react)
			tries += 1
			clear += 1 if p.hp == HP else 0
			_still(p)
	check(clear == tries, "a jump begun 0.30 to 0.47 s after the axe rises 30 or 60 px from him, or 0.40 to 0.53 s at 110 px, clears the line (%d of %d)" % [clear, tries])
	await _duel(b, p, 3, Vector2(500, FLOOR_Y), Vector2(440, FLOOR_Y))
	b.face_player()
	b.set_state("burst_tell")
	await frames(84)
	check(p.hp < HP, "standing in the line, he is struck (lost %d)" % (HP - p.hp))
## Stands the hero still at `at`, with the last blow's knockback out of him and the
## last slam's waves and spikes swept from the hall.
func _settle(p: Player, at: Vector2) -> void:
	_still(p)
	for c in p.get_parent().get_children():
		if c is Shockwave or c is CrystalSpike:
			c.queue_free()
	p.teleport(at)
	p.velocity = Vector2.ZERO
	await frames(1)
	p.hp = HP


## Pass 732: the leap is aimed at the ground the hero stands on, not at the hall floor,
## and where it lands is marked on that ground from the tell's first frame. Before, a
## hero on the dais's top was out of reach of everything the king does in phases 1 and 3:
## the axe cannot reach 96 px up, and the leap was clamped short of the dais and landed
## on the floor. Standing still on the dais cost nothing for 20 s in both phases.
func test_the_leap_is_aimed_at_his_ground_and_marked_where_it_lands() -> void:
	var s := await _world()
	var w: World = s[0]
	var b: ThaneVorrund = s[1]
	var p := w.player
	const DAIS_Y := 368.0
	# [the hero, the king, which way a step away goes, what to call it]
	var places := [
		[Vector2(300, FLOOR_Y), Vector2(550, FLOOR_Y), -1, "the open floor"],
		[Vector2(700, FLOOR_Y), Vector2(480, FLOOR_Y), -1, "the floor at the dais's foot"],
		[Vector2(790, DAIS_Y), Vector2(400, FLOOR_Y), 1, "the dais's top, at its front"],
		[Vector2(890, DAIS_Y), Vector2(600, FLOOR_Y), -1, "the dais's top, at its back"],
		[Vector2(400, FLOOR_Y), Vector2(800, DAIS_Y), -1, "the floor, the king on the dais"],
	]
	var stepped := 0
	for place: Array in places:
		var hero: Vector2 = place[0]
		var name: String = place[3]
		for phase: int in [1, 3]:
			await _duel(b, p, phase, place[1], hero)
			await _settle(p, hero)
			b.set_state("leap_tell")
			await frames(1)
			var m := b.leap_mark()
			check_near(m.size.x, ThaneVorrund.SLAM_REACH * 2.0, 0.5, "phase %d, %s: the mark is as wide as the slam (%.0f px)" % [phase, name, m.size.x])
			check_near(m.get_center().x, hero.x, 1.0, "phase %d, %s: it is under his feet (%.0f, he stands at %.0f)" % [phase, name, m.get_center().x, hero.x])
			check_near(m.position.y, hero.y, 0.5, "phase %d, %s: on the ground he stands on (%.0f, his feet at %.0f)" % [phase, name, m.position.y, hero.y])
			await _until(func() -> bool: return b.state == "leap", 60)
			await frames(6)
			var held := b.leap_mark()
			check_near(held.get_center().x, m.get_center().x, 0.5, "phase %d, %s: it holds still once he is in the air" % [phase, name])
			await _until(func() -> bool: return b.state != "leap", 90)
			check_near(b.global_position.x, m.get_center().x, 1.0, "phase %d, %s: he lands on the mark (%.0f, marked %.0f)" % [phase, name, b.global_position.x, m.get_center().x])
			check_near(b.global_position.y, hero.y, 1.0, "phase %d, %s: on that ground, not the floor below it (%.0f)" % [phase, name, b.global_position.y])
			check(p.hp < HP, "phase %d, %s: standing on the mark, he is struck (lost %d)" % [phase, name, HP - p.hp])
			_still(p)
			# A step off the mark, begun as he leaves the ground, is clear of the slam.
			await _duel(b, p, phase, place[1], hero)
			await _settle(p, hero)
			b.set_state("leap_tell")
			await _until(func() -> bool: return b.state == "leap", 90)
			# What the slam itself costs, counted from the last frame of the flight: a hero
			# who walks through the king's arc on the dais is charged for the touch, which
			# is the duel's own rule, not the landing's.
			var hp0 := p.hp
			while b.state == "leap":
				hp0 = p.hp
				_still(p)
				p.input.move_x = place[2]
				await frames(1)
			for i in 4:
				_still(p)
				p.input.move_x = place[2]
				await frames(1)
			stepped += 1 if p.hp == hp0 else 0
			check(p.hp == hp0, "phase %d, %s: a step off the mark, begun as he leaves the ground, is clear of the slam (lost %d)" % [phase, name, hp0 - p.hp])
			_still(p)
	check(stepped == places.size() * 2, "a step off the mark, begun as he leaves the ground, is clear of the slam everywhere (%d of %d)" % [stepped, places.size() * 2])
	TimeStop.reset()


## Pass 833 (design bible 12.252): the hall fills the view, round the window the flood was
## stopped in, and there is a throne on the dais he wards himself on.
func test_the_hall_of_still_water_stands_round_its_window() -> void:
	var s := await _world()
	var w: World = s[0]
	var b: ThaneVorrund = s[1]
	var room := w.room
	var here: Dictionary = w.catalog["vorrhallow/throne_hall"]
	check(here.size == Vector2i(60, 34) and here.screens == Vector2i(2, 1) and here.map == Vector2i(58, -7),
		"as large as the view, in the map cells it had (%s, %s at %s)" % [here.size, here.screens, here.map])
	check(is_equal_approx(b.floor_y(), FLOOR_Y) and room.is_solid_at(Vector2(400, b.floor_y() + 4)) and not room.is_solid_at(Vector2(400, b.floor_y() - 4)),
		"he knows where the floor is (%.0f)" % b.floor_y())
	var front := b.dais.position
	check(room.is_solid_at(front + Vector2(4, 4)) and not room.is_solid_at(front + Vector2(-4, 4)) and not room.is_solid_at(front + Vector2(4, -4)),
		"and where his dais begins (%s)" % front)
	check(b.dais.size.y == 96.0, "as high over the floor as it was")
	var flood: StillFlood = null
	var seat: KingsThrone = null
	for c in room.get_children():
		if c is StillFlood:
			flood = c
		elif c is KingsThrone:
			seat = c
	check(flood != null and seat != null, "the window and the throne stand in it")
	if flood == null or seat == null:
		return
	check_near(flood.global_position.y, b.floor_y(), 0.5, "the window's sill is on the floor")
	check_near(seat.global_position.y, b.dais.position.y, 0.5, "the throne's step is on the dais")
	var window := StillFlood.place()
	var throne := KingsThrone.place()
	check(window.size.y >= 270.0 and window.size.y > throne.size.y, "the window is the great thing of the hall (%.0f px tall, the throne %.0f)" % [window.size.y, throne.size.y])
	check(throne.position.x + seat.global_position.x >= b.dais.position.x and throne.end.x + seat.global_position.x <= b.dais.end.x, "the throne stands whole on the dais")
	for prop: Node2D in [flood, seat]:
		check(prop.z_index < 0, "%s is behind the fight" % prop.name)
		check(prop.get_children().any(func(n: Node) -> bool: return n.is_in_group(RoomLight.GROUP)), "and lights the hall")
	var rim: Variant = b._rest_material.get_shader_parameter("rim")
	check(rim is Color and (rim as Color).a >= 0.5, "the window's light lies on his edge (%s)" % rim)
	check_near(float(b._rest_material.get_shader_parameter("rim_from")), flood.global_position.x, 0.5, "from the window's side")
	check(FoeLight.material_for("vorrhallow", "thane_vorrund").get_shader_parameter("rim") == null, "and on no one else's")


## The flood hangs where his wish stopped it, and comes down once he has wept.
func test_the_stopped_flood_falls_when_he_is_at_rest() -> void:
	TimeStop.reset()
	var flood := StillFlood.new()
	arena.add_child(flood)
	await frames(2)
	check(flood.fallen == 0.0, "while he lives it hangs")
	var low := 9.0
	var high := 0.0
	for i in 40:
		flood._process(StillFlood.SWELL / 40.0)
		low = minf(low, flood.swell())
		high = maxf(high, flood.swell())
	check(low < 0.85 and high > 0.98 and flood.fallen == 0.0, "only its light moves (%.2f to %.2f)" % [low, high])
	TimeStop.start()
	var held := flood.swell()
	flood._process(1.0)
	check(is_equal_approx(flood.swell(), held), "and the Stillstone holds even that")
	TimeStop.reset()
	GameState.set_flag("boss:thane_vorrund")
	flood._process(StillFlood.FALL * 0.5)
	check(flood.fallen > 0.3 and flood.fallen < 0.7, "once he is beaten it comes down (%.2f)" % flood.fallen)
	flood._process(StillFlood.FALL)
	await frames(2)
	check(flood.fallen == 1.0 and flood.get_child_count() == 0, "and is gone, with its light")
	flood.queue_free()
	var after := StillFlood.new()
	var seat := KingsThrone.new()
	arena.add_child(after)
	arena.add_child(seat)
	await frames(2)
	check(after.fallen == 1.0 and after.get_child_count() == 0, "from then on the window is dry")
	check(seat.breath() == 0.0 and seat.get_child_count() == 0, "and the throne's glass is dark")
	after.queue_free()
	seat.queue_free()


## Past his getting up the window is hushed, so he and his marks are the lighter things (12.297); at rest it is whole.
func test_the_window_is_hushed_while_he_fights() -> void:
	TimeStop.reset()
	var alone := StillFlood.new()
	arena.add_child(alone)
	await frames(2)
	alone._process(StillFlood.HUSH * 2.0)
	check(alone.hush == 0.0 and alone.shade() == Color.WHITE, "with no one to fight its light is whole")
	alone.queue_free()
	check(StillFlood.HUSH <= ThaneVorrund.INTRO_TIME, "it has sunk by his first step")
	var s := await _world()
	var w: World = s[0]
	var b: ThaneVorrund = s[1]
	var flood: StillFlood = null
	for c in b.get_parent().get_children():
		if c is StillFlood:
			flood = c
	check(flood != null and flood.fought and flood.hush == 1.0, "as he walks it is hushed")
	if flood == null:
		return
	check(flood.shade().get_luminance() <= 0.72, "by more than a quarter (%.2f)" % flood.shade().get_luminance())
	check(flood._light.glow_share < StillFlood.LIGHT * 0.75, "and so is the light it throws (%.2f)" % flood._light.glow_share)
	for name: String in ["leap_tell", "recover", "fallen"]:
		b.set_state(name)
		check(flood.fought, "it stays hushed through %s" % name)
	w.player.hp = HP
	b.set_state("dormant")
	GameState.set_flag(StillFlood.FLAG)
	flood._process(StillFlood.HUSH * 2.0)
	check(flood.hush == 0.0, "and once he is at rest the dry window has its own light")
	TimeStop.reset()


## How tall `frame` of an animation is drawn (world px up from his feet).
func _tall(sheet: String, anim: String, frame: int) -> float:
	var s := Sheet.get_sheet(sheet)
	var cell := (s.mask as Texture2D).get_image().get_region(Rect2i(Sheet.region(sheet, anim, frame)))
	return ((s.origin as Vector2).y - cell.get_used_rect().position.y) / float(s.density)


## The one wind-up that can't be parried is the one that burns: a deep crouch, the axe hauled
## back behind him, clear of his back and never over his head as a chop's is (12.290), and a light
## on its blade that grows until he goes.
func test_the_leaps_axe_stands_clear_of_him_and_kindles() -> void:
	for sheet: String in [ThaneVorrund.SHEET, ThaneVorrund.CRACKED_SHEET]:
		var s := Sheet.get_sheet(sheet)
		var last: int = (s.animations.leap_tell.frames as Array).size() - 1
		var at := (Enemy.tell_point(sheet, "leap_tell", last) - (s.origin as Vector2)) / float(s.density)
		check(at.x < -ThaneVorrund.STANDING.x and at.y > -ThaneVorrund.STANDING.y, "%s: the blade hangs behind him, under his crown's height (%s)" % [sheet, at])
		var crouched := _tall(sheet, "leap_tell", last)
		var stood := _tall(sheet, "walk", 0)
		check(crouched <= stood * 0.92, "%s: he is coiled low, and nothing of him or the axe stands over it (%.0f px, %.0f walking)" % [sheet, crouched, stood])
		var chop: int = (s.animations.chop_tell.frames as Array).size() - 1
		check(crouched < _tall(sheet, "chop_tell", chop) * 0.85, "%s: and it is not the chop's raised axe" % sheet)
	var b := ThaneVorrund.new()
	arena.add_child(b)
	await frames(1)
	b.set_physics_process(false)
	var seen: Array[float] = []
	for k: float in [0.1, 0.5, 0.95]:
		b.set_state("leap_tell")
		b.state_time = b.tell(ThaneVorrund.LEAP_TELL) * k
		seen.append(b.kindled())
	check(seen[0] < 0.2 and seen[0] < seen[1] and seen[1] < seen[2] and seen[2] > 0.9, "the light grows through the tell (%s)" % [seen])
	b.set_state("chop_tell")
	check(b.kindled() == 0.0, "and no other wind-up has it")
	check(b.rears(), "another wind-up rears him")
	b.set_state("leap_tell")
	check(not b.rears(), "he sinks to leap, so the rear does not stretch him up again")
	b.queue_free()


## Pass 865: the leap shows him coming down, still, where he will land, and the curve that takes him there.
## Both stand from the tell's first frame, and the light runs along them as the time goes.
func test_the_leap_shows_him_where_he_lands_and_the_way_he_flies() -> void:
	var s := await _world()
	var w: World = s[0]
	var b: ThaneVorrund = s[1]
	var p := w.player
	for place: Array in [[Vector2(300, FLOOR_Y), Vector2(550, FLOOR_Y), 1], [Vector2(790, 368), Vector2(400, FLOOR_Y), 3]]:
		await _duel(b, p, place[2], place[1], place[0])
		await _settle(p, place[0])
		check(b.landing_at().x == INF, "nothing stands there before the tell")
		b.set_state("leap_tell")
		await frames(1)
		check(b.landing_step() == 0, "the light starts at his foot")
		var steps: Array[int] = []
		while b.state == "leap_tell":
			check(b.landing_at().is_equal_approx(b.leap_end()), "he stands in outline where he will land")
			steps.append(b.landing_step())
			await frames(1)
		var climbs := true
		for i in range(1, steps.size()):
			climbs = climbs and steps[i] >= steps[i - 1]
		check(climbs and steps[-1] == ThaneVorrund.LANDING_STEPS - 1, "and the light is all the way up him as he goes (%s)" % [steps])
		# In the air the outline holds still, and he flies the curve that was drawn.
		var at := b.landing_at()
		var path := b.leap_path(place[1], at)
		check(path[0].is_equal_approx(place[1]) and path[-1].is_equal_approx(at), "the curve runs from his feet to the outline's")
		var off := 0.0
		while b.state == "leap":
			check(b.landing_at() == at, "it holds still while he flies")
			var near_it := INF
			for q in path:
				near_it = minf(near_it, q.distance_to(b.global_position))
			off = maxf(off, near_it)
			await frames(1)
		check(off <= 9.0, "he flies the curve that was drawn (%.1f px off it at most)" % off)
		check(b.global_position.distance_to(at) <= 1.0, "and comes down where he stood in outline")
		check(b.landing_at().x == INF, "which is gone as he lands")
	TimeStop.reset()
