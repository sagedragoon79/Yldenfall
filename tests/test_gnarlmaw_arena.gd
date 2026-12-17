extends TestSuite
## Gnarlmaw's arena on the new movement (pass 708, design bible 6.16 and 8.1). A scripted
## hero with the Climbing Glove and nothing else (what the critical path gives by the Root
## Chamber) plays, with the real controller in the real room, each thing the fight asks of
## a jump: the ledges climbed off their walls, a floor lunge dodged from anywhere, the
## dangling tail cut from the floor. And the thing it asked that no jump could do: reach
## the tail of a biting lunge, which lay across the room behind 550 px of body. The biting
## lunge now comes back out of the wall he went into, and its tail rests by the hero.
## Pass 726 (the second round) played phase 2: the plunge is marked at its width and left by
## a run, and his openings (the stuck tail, the dangle) cost nothing to touch.

const ARENA_ROOM := "heartwood/root_chamber"


func _until(cond: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await frames(1)
	return cond.call()


func _boss_world() -> Array:
	var w := make_world({}, ARENA_ROOM, cell_feet(4, 19))
	GameState.set_flag("boss:gnarlmaw")
	var boss := Gnarlmaw.new()
	boss.room = w.room
	w.room.add_child(boss)
	var p := w.player
	p.max_hp = 9999
	p.hp = 9999
	p.abilities.glove = true
	p.abilities.boots = false
	p.abilities.stride = false
	p.abilities.delvers_pick = false
	return [w, boss]


## Seals both doors as the arena does once the fight is on (BossArena._seal): the roots
## fill each doorway and the column inside it.
func _seal_doors(w: World) -> void:
	for n: int in w.room.doors:
		var d: Dictionary = w.room.doors[n]
		var r: Rect2 = d.rect
		var seal := ArenaSeal.new()
		seal.style = "roots"
		seal.size = Vector2(r.size.x + Room.TILE, r.size.y)
		seal.position = Vector2(r.position.x - (Room.TILE if d.edge == "right" else 0), r.position.y)
		w.room.add_child(seal)


func _still(p: Player) -> void:
	p.input.move_x = 0
	p.input.down = false
	p.input.up = false
	p.input.attack_pressed = false
	p.input.jump_pressed = false
	p.input.jump_held = false


## Climbs from where he stands to the ledge whose top is `top_y`, off the wall on `side`
## (-1 west, 1 east): a jump toward the wall, a wall jump `wait` frames after he touches it.
## Returns the frames it took, or -1.
func _climb(p: Player, side: int, top_y: float, wait: int) -> int:
	_still(p)
	p.input.move_x = side
	p.input.jump_pressed = true
	p.input.jump_held = true
	var touched := -1
	var kicked := false
	for f in 150:
		await frames(1)
		p.input.jump_pressed = false
		if not kicked and p.wall_dir == side and not p.is_on_floor():
			if touched < 0:
				touched = f
			if f - touched >= wait:
				p.input.jump_pressed = true
				kicked = true
				p.input.move_x = 0
		elif kicked and p.velocity.y > 0.0:
			p.input.move_x = 0
		if f > 4 and p.is_on_floor():
			_still(p)
			return f if absf(p.global_position.y - top_y) < 2.0 else -1
	_still(p)
	return -1


## Walks to the wall on `side` along the row he stands on, then climbs to `top_y`.
func _walk_and_climb(p: Player, side: int, top_y: float) -> int:
	_still(p)
	p.input.move_x = side
	var wall_x := 62.0 if side < 0 else 578.0
	await _until(func() -> bool: return (p.global_position.x - wall_x) * side > 0.0, 120)
	return await _climb(p, side, top_y, 2)


## Down + Jump through the ledge he stands on; true when he lands on a lower row.
func _drop(p: Player) -> bool:
	var from_y := p.global_position.y
	_still(p)
	p.input.down = true
	await frames(1)
	p.input.jump_pressed = true
	await frames(2)
	_still(p)
	return await _until(func() -> bool: return p.is_on_floor() and p.global_position.y > from_y + 40.0, 90)


## Faces `x` and swings until `until` is true or `n` frames pass; returns the health the boss lost.
func _swing(p: Player, boss: Gnarlmaw, x: float, n: int) -> int:
	var before := boss.hp
	_still(p)
	p.input.move_x = int(signf(x - p.global_position.x))
	await frames(2)
	_still(p)
	for f in n:
		if boss.state != "stuck" and boss.state != "dangle":
			break
		p.input.attack_pressed = f % 4 == 0
		await frames(1)
	_still(p)
	return before - boss.hp


func _row_y(row: int) -> float:
	return (row + 1) * float(Room.TILE)


## The ledges stand five and six rows apart (80 and 96 px) against a 68.6 px jump: each is a
## jump to the wall and a wall jump back over the ledge, early or late, and nothing else.
func test_the_ledges_are_climbed_off_their_walls() -> void:
	var s := _boss_world()
	var w: World = s[0]
	var p := w.player
	await frames(5)
	var slowest := 0
	for side: int in [-1, 1]:
		for leg: Array in [["the floor to the low ledge", 19, 13], ["the low ledge to the high ledge", 13, 8]]:
			var col := 3 if side < 0 else 36
			var made := []
			for wait: int in [0, 2, 4, 6, 8]:
				p.teleport(cell_feet(col, int(leg[1])))
				_still(p)
				await frames(20)
				var fr := await _climb(p, side, _row_y(int(leg[2])), wait)
				if fr > 0:
					made.append(wait)
					slowest = maxi(slowest, fr)
			check(made.size() == 5, "%s wall: %s is climbed with the wall jump pressed 0 to 8 frames after the touch (%s)" % ["west" if side < 0 else "east", leg[0], made])
	check(slowest <= 72, "the slowest of those climbs lands within 1.2 s (%d frames)" % slowest)
	# Without the Glove the low ledge is out of reach: the fight tests the wall jump (8.1).
	p.abilities.glove = false
	p.teleport(cell_feet(3, 19))
	_still(p)
	await frames(20)
	check(await _climb(p, -1, _row_y(13), 2) < 0, "without the Climbing Glove the low ledge is not reached")
	check(_row_y(19) - _row_y(13) > p.tuning.full_jump_height and _row_y(13) - _row_y(8) > p.tuning.full_jump_height, "both steps are taller than a jump")
	w.queue_free()
	await frames(2)


## A lunge that passes through bursts from the far wall: from anywhere on the floor there is
## time to run to the nearer wall and climb over it.
func test_a_floor_lunge_is_dodged_from_anywhere_on_the_floor() -> void:
	var s := _boss_world()
	var w: World = s[0]
	var boss: Gnarlmaw = s[1]
	var p := w.player
	await frames(5)
	for col: int in [3, 8, 12, 16, 19, 20, 23, 27, 31, 36]:
		var side := -1 if col < 20 else 1
		p.teleport(cell_feet(col, 19))
		_still(p)
		p.hp = p.max_hp
		await frames(20)
		boss._lair = 0
		boss._start_lunge(Gnarlmaw.FLOOR_LANE, false)
		check(signf(boss._rail_dir.x) == side, "from column %d he bursts from the far wall" % col)
		var fr := await _walk_and_climb(p, side, _row_y(13))
		await _until(func() -> bool: return boss.state == "rest", 600)
		check(fr > 0 and p.hp == p.max_hp, "from column %d the hero runs to the nearer wall and climbs over the lunge unhurt (lost %d)" % [col, p.max_hp - p.hp])
		boss.state_time = -5.0
	# Standing still on the floor, it lands.
	p.teleport(cell_feet(12, 19))
	_still(p)
	await frames(20)
	boss._lair = 0
	boss._start_lunge(Gnarlmaw.FLOOR_LANE, false)
	await _until(func() -> bool: return boss.state == "rest", 600)
	check(p.hp < p.max_hp, "a hero who stays on the floor is hit")
	w.queue_free()
	await frames(2)


## Phase 1 as it is played, on both sides of the room. The first lunge is dodged on the
## nearer ledge and passes into the wall beside it. The second, the bite, comes back out of
## that wall under the hero's feet, and its tail comes to rest past the end of his ledge: he
## steps off beside it and cuts it until it staggers. Until pass 708 the bite came from the
## far wall like the first, so the tail lay across the room with the whole body between.
func test_the_biting_lunge_comes_back_out_of_the_wall_he_went_into() -> void:
	for side: int in [-1, 1]:
		var s := _boss_world()
		var w: World = s[0]
		var boss: Gnarlmaw = s[1]
		var p := w.player
		var name := "west" if side < 0 else "east"
		var wall_x := Gnarlmaw.ARENA.position.x if side < 0 else Gnarlmaw.ARENA.end.x
		await frames(5)
		p.teleport(cell_feet(8 if side < 0 else 31, 19))
		await frames(10)
		boss._next_move()
		check(boss.state == "lunge_tell" and not boss._stuck_lunge and signf(boss._rail_dir.x) == side, "%s: the first lunge passes through, from the far wall" % name)
		var fr := await _walk_and_climb(p, side, _row_y(13))
		check(fr > 0, "%s: the hero climbs to the low ledge" % name)
		var second := await _until(func() -> bool: return boss.state == "lunge_tell" and boss._stuck_lunge, 900)
		check(second and signf(boss._rail_dir.x) == -side, "%s: the bite bursts from the wall he went into, beside the hero" % name)
		var stuck := await _until(func() -> bool: return boss.state == "stuck", 600)
		check(stuck and p.hp == p.max_hp, "%s: it passes under the ledge and the hero is unhurt (lost %d)" % [name, p.max_hp - p.hp])
		var tail := boss.tail_position()
		check_near(absf(tail.x - wall_x), Gnarlmaw.TAIL_REST_FLOOR, 4.0, "%s: the tail's tip rests TAIL_REST_FLOOR from the wall he came out of" % name)
		check(absf(boss.head_position().x - wall_x) > Gnarlmaw.ARENA.size.x, "%s: the head is in the far wall" % name)
		for i in range(Gnarlmaw.SEGMENTS - Gnarlmaw.TAIL_SEGMENTS, Gnarlmaw.SEGMENTS):
			check(boss.segments[i].active, "%s: sac %d is in the room" % [name, i])
		# He steps off the ledge's end and lands beside the tail, not on it.
		var hp_before := p.hp
		_still(p)
		p.input.move_x = -side
		await _until(func() -> bool: return not p.is_on_floor(), 60)
		_still(p)
		var down := await _until(func() -> bool: return p.is_on_floor() and p.global_position.y > 310.0, 90)
		check(down and p.hp == hp_before, "%s: stepping off the ledge's end lands on clear floor beside the tail (x %.0f, lost %d)" % [name, p.global_position.x, hp_before - p.hp])
		check(boss.state == "stuck" and boss.state_time < 1.2, "%s: with most of the %.1f s still to go (%.2f s in)" % [name, Gnarlmaw.STUCK_TIME, boss.state_time])
		var dealt := 0
		var staggered := false
		for n in 12:
			dealt += await _swing(p, boss, tail.x, 20)
			staggered = staggered or boss.stagger_left > 0.0
			if boss.state != "stuck":
				break
		check(dealt >= Gnarlmaw.STAGGER_POISE and staggered, "%s: his cuts land on the tail and stagger him in the one window (%d dealt)" % [name, dealt])
		check(p.hp == hp_before, "%s: and the hero is unhurt beside it (lost %d)" % [name, hp_before - p.hp])
		# The third is a passing lunge again, and it too comes the way he went.
		var third := await _until(func() -> bool: return boss.state == "lunge_tell", 900)
		check(third and not boss._stuck_lunge and signf(boss._rail_dir.x) == side, "%s: the third lunge passes through from the far wall, the one he left by" % name)
		w.queue_free()
		await frames(2)
	check(Gnarlmaw.TAIL_REST - Gnarlmaw.TAIL_RADIUS >= 6 * Room.TILE + Player.BODY_SIZE.x + 8.0, "over the pit the sacs lie clear of the ledges' end by more than the hero's width")
	check(Gnarlmaw.TAIL_REST_FLOOR - Gnarlmaw.TAIL_RADIUS >= 6 * Room.TILE + 4 * Room.TILE, "over the floor they leave four tiles to land on past the ledge's end")


## A bite out of the wall beside a hero who stands on the floor: the 0.9 s of cracks are
## time to climb it, pressed at once or a third of a second late.
func test_a_burst_from_the_wall_beside_him_leaves_time_to_climb() -> void:
	var s := _boss_world()
	var w: World = s[0]
	var boss: Gnarlmaw = s[1]
	var p := w.player
	await frames(5)
	for wait: int in [0, 10, 20]:
		for col: int in [2, 5]:
			p.teleport(cell_feet(col, 19))
			_still(p)
			p.hp = p.max_hp
			await frames(20)
			boss._lair = -1
			boss._start_lunge(Gnarlmaw.FLOOR_LANE, true)
			await frames(wait)
			var fr := await _climb(p, -1, _row_y(13), 0)
			await _until(func() -> bool: return boss.state == "stuck", 300)
			check(fr > 0 and p.hp == p.max_hp, "from column %d, starting %d frames into the tell, he is over it (lost %d)" % [col, wait, p.max_hp - p.hp])
			boss.state_time = 99.0
			await _until(func() -> bool: return boss.state == "rest", 900)
			boss.state_time = -5.0
	p.teleport(cell_feet(5, 19))
	_still(p)
	await frames(20)
	boss._lair = -1
	boss._start_lunge(Gnarlmaw.FLOOR_LANE, true)
	await _until(func() -> bool: return boss.state == "stuck", 300)
	check(p.hp < p.max_hp, "standing still beside the wall, he is hit")
	w.queue_free()
	await frames(2)


## Phase 3, played from the west ledges over the pit. Every lunge bites, so each comes out
## of the wall the last went into: the walls alternate, and every second lunge leaves its
## tail on the hero's side, past the end of the ledge or the stub on that lane. The hero
## reads the lane from the cracks, stands off it, then goes to the row beside the tail.
func test_phase_three_leaves_every_second_tail_on_the_heros_side() -> void:
	var s := _boss_world()
	var w: World = s[0]
	var boss: Gnarlmaw = s[1]
	var p := w.player
	await frames(5)
	p.teleport(cell_feet(5, 13))
	await frames(10)
	boss.hp = int(Gnarlmaw.MAX_HP * 0.29)
	boss._next_move()
	check(boss.state == "roar" and boss.phase == 3, "below 30% he roars into phase 3")
	var row := 13
	var dirs := []
	var near_lanes := {}
	for n in 6:
		var tell := await _until(func() -> bool: return boss.state == "lunge_tell", 900)
		if not check(tell and boss._stuck_lunge, "lunge %d bites" % (n + 1)):
			break
		var lane := boss._rail_from.y
		var near := boss._rail_dir.x > 0.0
		dirs.append(int(signf(boss._rail_dir.x)))
		var hp_before := p.hp
		# Off the lane: the low ledge is swept by the low lane, the stub by the floor lane.
		if lane == Gnarlmaw.LOW_LANE and row == 13:
			check(await _drop(p), "lunge %d: Down and Jump drops him from the low ledge to the stub" % (n + 1))
			row = 19
		elif lane == Gnarlmaw.HIGH_LANE and row == 8:
			check(await _drop(p), "lunge %d: Down and Jump drops him from the high ledge to the low" % (n + 1))
			row = 13
		elif lane == Gnarlmaw.FLOOR_LANE and row == 19:
			check(await _walk_and_climb(p, -1, _row_y(13)) > 0, "lunge %d: he climbs from the stub to the low ledge" % (n + 1))
			row = 13
		await _until(func() -> bool: return boss.state == "stuck", 600)
		check(p.hp == hp_before, "lunge %d (%s lane, from the %s wall): dodged (lost %d)" % [n + 1, lane, "near" if near else "far", hp_before - p.hp])
		if near:
			var tail := boss.tail_position()
			check_near(tail.x - Gnarlmaw.ARENA.position.x, Gnarlmaw.TAIL_REST, 4.0, "lunge %d: the tail rests past the ledges' end on his side" % (n + 1))
			# To the row beside the tail: the ledge on its lane, or the stub for the floor's.
			var rows := [8, 13, 19]
			var want: int = rows[[Gnarlmaw.HIGH_LANE, Gnarlmaw.LOW_LANE, Gnarlmaw.FLOOR_LANE].find(lane)]
			while row != want:
				var next: int = rows[rows.find(row) + (1 if want > row else -1)]
				if next > row:
					await _drop(p)
				else:
					await _walk_and_climb(p, -1, _row_y(next))
				row = next
			_still(p)
			p.input.move_x = 1
			await _until(func() -> bool: return p.global_position.x > 104.0, 60)
			_still(p)
			var dealt := await _swing(p, boss, tail.x, 70)
			near_lanes[lane] = dealt
			check(dealt >= 16, "lunge %d: from the %s his blade reaches the tail, twice or more (%d dealt)" % [n + 1, ["high ledge", "low ledge", "stub"][rows.find(row)], dealt])
			check(p.hp == hp_before, "lunge %d: and he is unhurt beside it (lost %d)" % [n + 1, hp_before - p.hp])
			boss.hp = int(Gnarlmaw.MAX_HP * 0.29)
			boss.stagger_left = 0.0
		await _until(func() -> bool: return boss.state != "stuck", 600)
	check(dirs == [-1, 1, -1, 1, -1, 1], "the walls alternate, the first from the far wall (%s)" % [dirs])
	check(near_lanes.size() == 3, "over six lunges each of the three lanes leaves a tail on his side (%s)" % [near_lanes.keys()])
	w.queue_free()
	await frames(2)


## The dangling tail hangs with its tip 160 px over the floor: a jump's upward cut reaches it
## from under it, and the hero comes down unhurt.
func test_the_dangling_tail_is_cut_from_the_floor() -> void:
	var s := _boss_world()
	var w: World = s[0]
	var boss: Gnarlmaw = s[1]
	var p := w.player
	p.teleport(cell_feet(20, 19))
	await frames(5)
	boss._start_dangle()
	await _until(func() -> bool: return boss.state == "dangle", 400)
	var landed := []
	for at: int in [8, 10, 12, 14, 16, 18]:
		p.teleport(Vector2(boss._target_x, 320.0))
		_still(p)
		await frames(10)
		boss.state_time = 0.0
		var b := boss.hp
		p.input.jump_pressed = true
		p.input.jump_held = true
		for f in 50:
			if f == at:
				p.input.attack_pressed = true
				p.input.up = true
			await frames(1)
			p.input.jump_pressed = false
			p.input.attack_pressed = false
		_still(p)
		if boss.hp < b:
			landed.append(at)
	check(landed.size() >= 3, "an upward cut pressed 8 to 18 frames into a jump reaches the tail over three presses or more (%s)" % [landed])
	check(p.hp == p.max_hp, "and the hero never touches it (lost %d)" % (p.max_hp - p.hp))
	w.queue_free()
	await frames(2)



## The plunge (phase 2), played with the doors sealed as the fight has them. Its mark on the
## floor is as wide as what lands, from the tell's first frame: a hero a pixel outside it is
## missed and one on its edge is struck. From the floor and the ledges a run away from the
## nearer wall leaves it, pressed at once or half a second late. Until pass 726 the mark grew
## to 32 px under a 44 px head.
func test_the_plunge_is_marked_at_its_width_and_left_by_a_run() -> void:
	var s := _boss_world()
	var w: World = s[0]
	var boss: Gnarlmaw = s[1]
	var p := w.player
	_seal_doors(w)
	await frames(5)
	var half := Gnarlmaw.PLUNGE_MARK_HALF
	check(half >= Gnarlmaw.HEAD_RADIUS and half >= Gnarlmaw.BODY_RADIUS + Gnarlmaw.BOW_BODY, "the mark's half width covers the head and the widest a bowed ring swings (%.0f)" % half)
	# The mark, read through the tell.
	p.teleport(cell_feet(20, 19))
	_still(p)
	await frames(20)
	boss._start_plunge()
	await frames(1)
	var first := boss.plunge_mark()
	check_near(first.get_center().x, p.global_position.x, 0.5, "the mark is centred where the hero stood")
	check_near(first.size.x, half * 2.0, 0.01, "it is at its full width on the tell's first frame")
	check_near(first.end.y, Gnarlmaw.FLOOR_Y, 0.01, "it lies on the floor")
	await _until(func() -> bool: return boss.state == "plunge_tell" and boss.state_time >= Gnarlmaw.PLUNGE_TELL - 0.05, 120)
	check(boss.plunge_mark() == first, "and it does not move or grow before he lands")
	await _until(func() -> bool: return boss.state == "rest", 600)
	boss.state_time = -50.0
	# What the mark says is what strikes.
	for side: int in [-1, 1]:
		for edge: Array in [[half + Player.BODY_SIZE.x * 0.5 + 1.0, false], [half, true]]:
			p.teleport(cell_feet(20, 19))
			_still(p)
			p.hp = p.max_hp
			await frames(20)
			boss._start_plunge()
			var x := boss._target_x + side * float(edge[0])
			p.teleport(Vector2(x, Gnarlmaw.FLOOR_Y))
			await _until(func() -> bool: return boss.state == "plunge_up", 400)
			var struck := p.hp < p.max_hp
			check(struck == bool(edge[1]), "a hero %.0f px %s of the mark's middle is %s (lost %d)" % [float(edge[0]), "west" if side < 0 else "east", "struck" if edge[1] else "missed", p.max_hp - p.hp])
			await _until(func() -> bool: return boss.state == "rest", 600)
			boss.state_time = -50.0
	# A run away from the nearer wall leaves it, from the floor and from the ledges.
	for spot: Array in [[2, 19], [4, 19], [8, 19], [14, 19], [20, 19], [30, 19], [37, 19], [2, 13], [6, 13], [3, 8], [6, 8], [35, 13], [36, 8]]:
		var clear := []
		for wait: int in [0, 15, 30]:
			p.teleport(cell_feet(int(spot[0]), int(spot[1])))
			_still(p)
			p.hp = p.max_hp
			await frames(20)
			boss._start_plunge()
			await frames(wait)
			p.input.move_x = 1 if p.global_position.x < Gnarlmaw.ARENA.get_center().x else -1
			await _until(func() -> bool: return boss.state == "plunge_up", 400)
			_still(p)
			if p.hp == p.max_hp:
				clear.append(wait)
			await _until(func() -> bool: return boss.state == "rest", 600)
			boss.state_time = -50.0
		check(clear.size() == 3, "from column %d, row %d a run into the room leaves the plunge, pressed 0, 15 or 30 frames into the tell (%s)" % [spot[0], spot[1], clear])
	p.teleport(cell_feet(14, 19))
	_still(p)
	p.hp = p.max_hp
	await frames(20)
	boss._start_plunge()
	await _until(func() -> bool: return boss.state == "plunge_up", 400)
	check(p.hp < p.max_hp, "a hero who stands on the mark is struck")
	w.queue_free()
	await frames(2)


## His openings cost nothing to touch (pass 726, the first round's rule from the Foreman
## on): the sacs of a tail stuck after a bite, until he has pulled free, and everything that
## hangs from the ceiling in a dangle, from the drop to the pull-up. Until then a hero who
## walked into the stuck tail lost a mask, and one who cut the hanging tail from the ledge
## beside it lost one too. The plates of a stuck body still hurt, and so does a lunge's tail.
func test_his_openings_cost_nothing_to_touch() -> void:
	var s := _boss_world()
	var w: World = s[0]
	var boss: Gnarlmaw = s[1]
	var p := w.player
	_seal_doors(w)
	await frames(5)
	var tip := boss.segments[Gnarlmaw.SEGMENTS - 1]
	# A passing lunge: its tail hurts like the rest of him.
	p.teleport(cell_feet(4, 13))
	_still(p)
	await frames(20)
	boss._lair = 0
	boss._start_lunge(Gnarlmaw.FLOOR_LANE, false)
	await _until(func() -> bool: return boss.state == "lunge" and tip.active, 600)
	check(tip.active and tip.contact_damage == Gnarlmaw.CONTACT_DAMAGE and not boss.limp(tip), "the tail of a lunge in flight hurts to touch")
	await _until(func() -> bool: return boss.state == "rest", 600)
	boss.state_time = -50.0
	# The bite, stuck: the hero walks into the sacs and stands in them.
	boss._lair = -1
	boss._start_lunge(Gnarlmaw.FLOOR_LANE, true)
	await _until(func() -> bool: return boss.state == "stuck", 600)
	p.hp = p.max_hp
	var tail := boss.tail_position()
	p.teleport(Vector2(tail.x - 60.0, Gnarlmaw.FLOOR_Y))
	await frames(5)
	p.input.move_x = 1
	await _until(func() -> bool: return p.global_position.x >= tail.x, 60)
	_still(p)
	await frames(20)
	check(absf(p.global_position.x - tail.x) < Gnarlmaw.TAIL_RADIUS and p.hp == p.max_hp, "walking into the stuck tail and standing in it costs nothing (lost %d)" % (p.max_hp - p.hp))
	boss.state_time = 0.0
	var dealt := await _swing(p, boss, tail.x + 20.0, 40)
	check(dealt >= 16 and p.hp == p.max_hp, "his cuts land from inside it, and he is unhurt (%d dealt)" % dealt)
	# He pulls free: the tail leaves the hero unhurt.
	boss.stagger_left = 0.0
	boss.state_time = 99.0
	await _until(func() -> bool: return boss.state == "withdraw", 30)
	check(boss.limp(tip), "the tail is still harmless as he pulls free")
	await _until(func() -> bool: return boss.state == "rest", 900)
	check(p.hp == p.max_hp, "and it is drawn out from around him at no cost (lost %d)" % (p.max_hp - p.hp))
	boss.state_time = -50.0
	# The plates of a stuck body still hurt.
	boss._lair = -1
	boss._start_lunge(Gnarlmaw.FLOOR_LANE, true)
	p.teleport(cell_feet(4, 13))
	await _until(func() -> bool: return boss.state == "stuck", 600)
	p.hp = p.max_hp
	p.teleport(Vector2(boss.segments[12].position.x, Gnarlmaw.FLOOR_Y))
	await frames(10)
	check(p.hp < p.max_hp, "a plate of the stuck body still hurts to touch")
	boss.state_time = 99.0
	await _until(func() -> bool: return boss.state == "rest", 900)
	boss.state_time = -50.0
	# The dangle, over a hero on each ledge: what hangs costs nothing, from drop to pull-up.
	for spot: Array in [[4, 13], [4, 8], [36, 8]]:
		p.teleport(cell_feet(int(spot[0]), int(spot[1])))
		_still(p)
		p.hp = p.max_hp
		await frames(20)
		boss._start_dangle()
		await _until(func() -> bool: return boss.state == "dangle", 400)
		await frames(60)
		check(p.hp == p.max_hp, "the tail dropped over a hero at column %d, row %d and hanging beside him costs nothing (lost %d)" % [spot[0], spot[1], p.max_hp - p.hp])
		if int(spot[1]) == 13:
			# He walks under it along the ledge, into the sacs, and cuts upward.
			p.input.move_x = int(signf(boss._target_x - p.global_position.x))
			await _until(func() -> bool: return absf(p.global_position.x - boss._target_x) < 3.0, 40)
			_still(p)
			check(p.hp == p.max_hp, "walking under it along the low ledge, into the sacs, costs nothing")
			boss.state_time = 0.0
			var before := boss.hp
			for f in 60:
				p.input.up = true
				p.input.attack_pressed = f % 4 == 0
				await frames(1)
			_still(p)
			check(before - boss.hp >= 16 and p.hp == p.max_hp, "from the low ledge under it his upward cuts land and he is unhurt (%d dealt)" % (before - boss.hp))
		boss.stagger_left = 0.0
		boss.state_time = 99.0
		await _until(func() -> bool: return boss.state == "rest", 900)
		check(p.hp == p.max_hp, "nor does it as it is pulled up past him")
		boss.state_time = -50.0
	w.queue_free()
	await frames(2)


## The plunge drives from the ceiling to the floor, so it strikes a hero on either ledge
## at the same x as one on the floor. Until pass 742 the only thing that said where it was
## coming down lay 96 or 176 px below his feet: the mark was painted on the chamber's floor
## alone, on ground he was not standing on, and on a ledge the answer the plunge is built on
## -- read the mark and leave it -- had nothing to read. It now marks every surface the
## column passes through, the ledge under his feet included, at the head's full width from
## the tell's first frame.
func test_the_plunge_is_marked_on_every_surface_it_drives_through() -> void:
	var s := _boss_world()
	var w: World = s[0]
	var boss: Gnarlmaw = s[1]
	var p := w.player
	_seal_doors(w)
	await frames(5)
	var half := Gnarlmaw.PLUNGE_MARK_HALF
	for spot: Array in [[4, 8, 3], [4, 13, 3], [35, 8, 3], [35, 13, 3], [20, 19, 1], [38, 8, 3]]:
		p.teleport(cell_feet(int(spot[0]), int(spot[1])))
		_still(p)
		p.hp = p.max_hp
		await frames(20)
		var feet := p.global_position.y
		boss._start_plunge()
		await frames(1)
		var marks := boss.plunge_marks()
		check(marks.size() == int(spot[2]), "column %d, row %d: %d surface(s) are marked (%d)" % [spot[0], spot[1], int(spot[2]), marks.size()])
		var under_feet := false
		for m: Rect2 in marks:
			check_near(m.size.x, half * 2.0, 0.01, "column %d, row %d: each mark is at the head's full width on the tell's first frame" % [spot[0], spot[1]])
			check_near(m.get_center().x, boss._target_x, 0.5, "column %d, row %d: and centred on the column" % [spot[0], spot[1]])
			under_feet = under_feet or absf(m.end.y - feet) < 0.01
		check(under_feet, "column %d, row %d: one of them lies on the surface under his feet (%.0f)" % [spot[0], spot[1], feet])
		check_near(marks[marks.size() - 1].end.y, Gnarlmaw.FLOOR_Y, 0.01, "column %d, row %d: and the last of them is the chamber's floor" % [spot[0], spot[1]])
		await _until(func() -> bool: return boss.state == "plunge_tell" and boss.state_time >= Gnarlmaw.PLUNGE_TELL - 0.05, 120)
		check(boss.plunge_marks() == marks, "column %d, row %d: none of them moves or grows before he lands" % [spot[0], spot[1]])
		await _until(func() -> bool: return boss.state == "plunge_up", 400)
		check(p.hp < p.max_hp, "column %d, row %d: a hero who stands on the marked ground is struck there" % [spot[0], spot[1]])
		await _until(func() -> bool: return boss.state == "rest", 600)
		boss.state_time = -50.0
	# And from every column of both ledges there is ground to leave it on.
	for row: int in [8, 13]:
		for col: int in [2, 3, 4, 5, 6, 33, 34, 35, 36, 37]:
			var ways := []
			for dir: int in [-1, 1]:
				p.teleport(cell_feet(col, row))
				_still(p)
				p.hp = p.max_hp
				await frames(20)
				boss._start_plunge()
				p.input.move_x = dir
				await _until(func() -> bool: return boss.state == "plunge_up", 400)
				_still(p)
				if p.hp == p.max_hp:
					ways.append(dir)
				await _until(func() -> bool: return boss.state == "rest", 600)
				boss.state_time = -50.0
			check(ways.size() > 0, "row %d, column %d: a run along the ledge leaves the plunge (%s)" % [row, col, ways])
	w.queue_free()
	await frames(2)


## The sacs hang DANGLE_TIP above the chamber's floor, 16 px below the top of the high
## ledges: over one of them the opening the dangle exists for was buried in stone (pass
## 726's open note). The drop is now nudged toward the middle of the room until the column
## is clear, so the tail always hangs in open air, wherever the hero stands.
func test_the_dangling_tail_hangs_clear_of_the_ledges() -> void:
	var s := _boss_world()
	var w: World = s[0]
	var boss: Gnarlmaw = s[1]
	var p := w.player
	await frames(5)
	for spot: Array in [[2, 8], [4, 8], [6, 8], [2, 13], [4, 13], [20, 19], [33, 8], [35, 8], [37, 8], [37, 13], [2, 19], [37, 19]]:
		p.teleport(cell_feet(int(spot[0]), int(spot[1])))
		_still(p)
		await frames(10)
		boss._start_dangle()
		await _until(func() -> bool: return boss.state == "dangle", 400)
		var where := "with the hero at column %d, row %d" % [int(spot[0]), int(spot[1])]
		check(boss._target_x >= Gnarlmaw.ARENA.position.x + 70.0 and boss._target_x <= Gnarlmaw.ARENA.end.x - 70.0, "%s the tail drops inside the room (x %.0f)" % [where, boss._target_x])
		# Nothing stands in the column the tail swings through, out to the sacs' reach.
		var buried: Array[Vector2] = []
		for side: float in [-boss.dangle_reach(), 0.0, boss.dangle_reach()]:
			for row: int in range(2, 11):
				var at := Vector2(boss._target_x + side, float(row) * float(Room.TILE) + 4.0)
				if at.y > Gnarlmaw.DANGLE_TIP + Gnarlmaw.TAIL_RADIUS:
					break
				if boss.room.is_solid_at(at) or boss.room.is_one_way_at(at):
					buried.append(at)
		check(buried.is_empty(), "%s the sacs swing in open air (drop x %.0f, ground at %s)" % [where, boss._target_x, buried])
		# And the sacs themselves, through a whole swing of the pendulum.
		var caught: Array[Vector2] = []
		for f in 130:
			await frames(1)
			for i in range(Gnarlmaw.SEGMENTS - Gnarlmaw.TAIL_SEGMENTS, Gnarlmaw.SEGMENTS):
				var at := boss.segments[i].position
				if boss.room.is_solid_at(at) or boss.room.is_one_way_at(at):
					caught.append(at)
		check(caught.is_empty(), "%s no sac passes into the ledges as it sways (%s)" % [where, caught])
		boss.state_time = 99.0
		await _until(func() -> bool: return boss.state == "rest", 600)
		boss.state_time = -50.0
	w.queue_free()
	await frames(2)
