extends TestSuite
## The Haar Wyrm's arena on the new movement (pass 707, design bible 6.16 and 8.4). Lab A
## became the game's movement in PR 795: a 68.6 px jump that rises in 0.21 s, where the
## fight was built on a 72 px jump that took 0.36 s. Here a scripted hero plays, with the
## real controller in the real arena, each thing the fight asks of a jump: the plume
## cleared, a sagging head struck, the three steps of platforms climbed on both walls, and
## each intake filled from where the bible says it is filled.

const SPRING_ROOM := "haar/spring_of_haar"
## Leads, 10 px apart, over which one running jump must clear the plume: 50 px of closing
## at 270 px/s is 0.19 s, eleven frames to press Jump in.
const WINDOW := 5


func _until(cond: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await frames(1)
	return cond.call()


func _world() -> Array:
	var w := make_world({}, SPRING_ROOM)
	w.player.max_hp = 9999
	w.player.hp = 9999
	await frames(3)
	var arena: BossArena = null
	for c in w.room.get_children():
		if c is BossArena:
			arena = c
	w.player.teleport(cell_feet(7, 19))
	await _until(func() -> bool: return arena.fighting, 30)
	var z: HaarWyrm = null
	for e in get_tree_nodes("enemy"):
		if e is HaarWyrm:
			z = e
	await frames(2)
	z.skip_intro()
	await _until(func() -> bool: return z.state == "fight", 240)
	return [w, arena, z]


func get_tree_nodes(g: String) -> Array:
	return runner.get_tree().get_nodes_in_group(g)


func _still(p: Player) -> void:
	p.input.move_x = 0
	p.input.down = false
	p.input.attack_pressed = false
	p.input.jump_pressed = false
	p.input.jump_held = false
	p.input.up = false
	p.input.spell_pressed = false


func _quiet(z: HaarWyrm) -> void:
	z.attacker = null
	z.order.clear()
	z._to("gap")
	z.step_time = -999.0


## Jumps the plume as it rolls at him, `lead` px before its edge reaches his body, moving
## `move` (1 into it, 0 standing). Returns true when it passes and he is unhurt.
func _jump_plume(w: World, z: HaarWyrm, lead: float, move: int, boots: bool) -> bool:
	var p := w.player
	var floor_y := z.arena.end.y
	_quiet(z)
	for c in w.room.get_children():
		if c is SteamBreath:
			c.queue_free()
	await frames(2)
	p.abilities.boots = boots
	p.teleport(Vector2(700.0, floor_y))
	p.hp = p.max_hp
	_still(p)
	await frames(20)
	var b := SteamBreath.new()
	b.dir = 1.0
	b.ground_y = floor_y
	b.left = z.arena.position.x
	b.right = z.arena.end.x
	w.room.add_child(b)
	b.global_position = Vector2(300.0, floor_y)
	var jumped := false
	var second := false
	for f in 300:
		if not is_instance_valid(b):
			break
		var r := b.rect()
		var gap := (p.global_position.x - Player.BODY_SIZE.x * 0.5) - r.end.x
		_still(p)
		p.input.move_x = -move if jumped or gap < lead + 40.0 else 0
		p.input.jump_held = jumped
		if not jumped and gap <= lead:
			p.input.jump_pressed = true
			p.input.jump_held = true
			jumped = true
		elif jumped and boots and not second and p.velocity.y >= -20.0 and not p.is_on_floor():
			p.input.jump_pressed = true
			second = true
		await frames(1)
		if p.global_position.x + Player.BODY_SIZE.x * 0.5 < r.position.x - 4.0 and p.is_on_floor():
			break
	_still(p)
	return p.hp == p.max_hp


## The plume is jumped by running into it: one jump carries the hero over the whole cloud,
## early or late. A jump on the spot never clears it (the cloud is 90 px wide and takes a
## second to pass; a jump is over its top for 0.4 s), which is why its tell has to say how
## big it is and which way it goes (`test_the_plumes_tell_is_the_cloud_being_born`).
func test_the_plume_is_jumped_by_running_into_it() -> void:
	var s := await _world()
	var w: World = s[0]
	var z: HaarWyrm = s[2]
	var cleared := []
	for i in 14:
		var lead := 10.0 * i
		if await _jump_plume(w, z, lead, 1, false):
			cleared.append(lead)
	# The window: the longest run of leads that clear, 10 px apart. He closes on the
	# cloud at 270 px/s (his run and its roll), so 10 px is a little over two frames.
	var run := 0
	var best := 0
	for i in 14:
		run = run + 1 if cleared.has(10.0 * i) else 0
		best = maxi(best, run)
	check(best >= WINDOW, "one jump into the plume clears it over a window of %d leads or more, 10 px apart (%d: %s)" % [WINDOW, best, cleared])
	var on_the_spot := await _jump_plume(w, z, 40.0, 0, false)
	check(not on_the_spot, "a jump on the spot does not: the cloud is still under him when he comes down")
	var spot := []
	for lead: float in [20.0, 30.0, 40.0, 50.0, 60.0]:
		if await _jump_plume(w, z, lead, 0, true):
			spot.append(lead)
	check(spot.size() >= 3, "the Featherstep Boots' second jump rides it out on the spot (%s)" % [spot])
	# The cloud's numbers this is played against, and the jump's.
	check(SteamBreath.HEIGHT < w.player.tuning.full_jump_height - 8.0, "the plume's top is well under a jump's (%.0f under %.1f)" % [SteamBreath.HEIGHT, w.player.tuning.full_jump_height])
	w.queue_free()
	await frames(2)


## A sagging head hangs 110 px over the floor: a jumping blade reaches all three, cut
## upward from under it at any point of the jump, or sideways near the jump's top.
func test_a_jumping_blade_reaches_every_sagging_head() -> void:
	var s := await _world()
	var w: World = s[0]
	var z: HaarWyrm = s[2]
	var p := w.player
	var floor_y := z.arena.end.y
	for h in z.heads:
		_quiet(z)
		h.set_mode("sag")
		await frames(50)
		check_near(floor_y - h.global_position.y, 110.0, 6.0, "head %d sags to 110 px over the floor" % h.index)
		# [the cut, where he stands from the head, frames into the jump the blade is pressed]
		for cut: Array in [["up", 0.0, 0], ["up", -24.0, 8], ["up", 24.0, 20], ["side", -24.0, 14], ["side", 40.0, 20]]:
			h.hp = HaarWyrm.HEAD_HP
			h.mode_time = 0.0
			p.teleport(Vector2(h.global_position.x + float(cut[1]), floor_y))
			_still(p)
			await frames(24)
			h.mode_time = 0.0
			p.facing = -1 if float(cut[1]) > 0.0 else 1
			p.input.jump_pressed = true
			p.input.jump_held = true
			for f in 50:
				if f == int(cut[2]):
					p.input.attack_pressed = true
					p.input.up = cut[0] == "up"
				await frames(1)
				p.input.jump_pressed = false
				p.input.attack_pressed = false
			_still(p)
			check(h.hp < HaarWyrm.HEAD_HP, "head %d: a jumping %s cut from %d px aside, %d frames into the jump, lands" % [h.index, cut[0], int(cut[1]), int(cut[2])])
	w.queue_free()
	await frames(2)


## The platforms climb both walls in three steps of four rows (64 px under a 68.6 px
## jump): each step is one jump, with no wall to kick off.
func test_the_arenas_platforms_are_climbed_a_jump_at_a_time() -> void:
	var s := await _world()
	var w: World = s[0]
	var z: HaarWyrm = s[2]
	var p := w.player
	_quiet(z)
	p.abilities.boots = false
	p.abilities.glove = false
	# [the step, the cell he starts in, the column he jumps for, the row he lands on]
	var legs := [
		["west floor to low", Vector2i(9, 19), 6, 16], ["west low to middle", Vector2i(6, 15), 9, 12], ["west middle to high", Vector2i(9, 11), 6, 8],
		["east floor to low", Vector2i(50, 19), 54, 16], ["east low to middle", Vector2i(53, 15), 49, 12], ["east middle to high", Vector2i(49, 11), 54, 8],
	]
	for leg: Array in legs:
		var from: Vector2i = leg[1]
		p.teleport(cell_feet(from.x, from.y))
		_still(p)
		await frames(20)
		var tx: float = int(leg[2]) * Room.TILE + 8.0
		var ty: float = int(leg[3]) * float(Room.TILE)
		var out := -1
		var jumps := 0
		for f in 120:
			_still(p)
			var pos := p.global_position
			if p.is_on_floor() and absf(pos.y - ty) < 1.0:
				out = f
				break
			p.input.move_x = int(signf(tx - pos.x)) if absf(tx - pos.x) > 3.0 else 0
			p.input.jump_held = true
			if p.is_on_floor() and f == 5:
				p.input.jump_pressed = true
				jumps += 1
			await frames(1)
		check(out >= 0 and jumps == 1, "%s: one jump, no boots and no glove (%d frames)" % [leg[0], out])
	_still(p)
	w.queue_free()
	await frames(2)


## Each intake is filled from where the bible says: the side heads' with a cast dropping
## off the middle platform on its side, the middle head's with a jumping cast from the high
## west ledge. A Deluge bolt leaves 24 px over the feet and the mouth is 16 px tall, so the
## cast has a window: it must stay open long enough to press in (6 frames, a tenth of a second).
func test_each_intake_is_filled_from_where_the_bible_says() -> void:
	var s := await _world()
	var w: World = s[0]
	var z: HaarWyrm = s[2]
	var p := w.player
	_quiet(z)
	p.abilities.torrent = true
	GameState.data.abilities.torrent = true
	p.equipped_spell = "torrent"
	var intakes := w.room.get_children().filter(func(c: Node) -> bool: return c is HydraIntake)
	check(intakes.size() == 3, "three intakes")
	# [what it is, the intake's head, the cell he starts in, the way he walks, whether he jumps]
	var casts := [
		["the west pipe, dropping off the middle west platform", 0, Vector2i(10, 11), 1, false],
		["the middle pipe, jumping from the high west ledge", 1, Vector2i(6, 7), 1, true],
		["the east pipe, dropping off the middle east platform", 2, Vector2i(48, 11), -1, false],
	]
	for t: Array in casts:
		var intake: HydraIntake = null
		for i: HydraIntake in intakes:
			if i.head == int(t[1]):
				intake = i
		z.cistern.boil()
		await _until(func() -> bool: return z.cistern.accepts(), 400)
		for i: HydraIntake in intakes:
			i.reset()
		p.mp = p.max_mp
		var c: Vector2i = t[2]
		p.teleport(cell_feet(c.x, c.y))
		p.facing = -intake.facing
		_still(p)
		await frames(45)
		var window := 0
		var cast := false
		var filled := false
		for f in 120:
			_still(p)
			p.input.move_x = t[3]
			p.input.jump_held = true
			if t[4] and f == 3:
				p.input.jump_pressed = true
			var open := absf(p.global_position.y - Player.CAST_HEIGHT - intake.global_position.y) < 11.0
			if open:
				window += 1
			# He is not perfect: he presses two frames after the window opens.
			if open and window == 3 and not cast:
				p.input.spell_pressed = true
				cast = true
			await frames(1)
			filled = filled or intake.flowing
		check(filled, "%s: the cast fills it" % t[0])
		check(window >= 6, "%s: the cast's window is open %d frames" % [t[0], window])
	_still(p)
	w.queue_free()
	await frames(2)


## Pass 707: the plume's tell was a 5 px strip under the head. Now the cloud is born on
## the floor through the wind-up: a bank of steam where the plume will start, on the side
## it will roll to, that swells to the fresh cloud's own size.
func test_the_plumes_tell_is_the_cloud_being_born() -> void:
	var s := await _world()
	var w: World = s[0]
	var z: HaarWyrm = s[2]
	var p := w.player
	var floor_y := z.arena.end.y
	var h := z.head_for(HydraHead.PLUME)
	for side: int in [-1, 1]:
		_quiet(z)
		for c in w.room.get_children():
			if c is SteamBreath:
				c.queue_free()
		await _until(func() -> bool: return h.mode == "idle", 400)
		p.teleport(Vector2(h.global_position.x + side * 150.0, floor_y))
		await frames(30)
		z.order = [h.index]
		z.step_time = 99.0
		await _until(func() -> bool: return h.mode == "tell", 30)
		var grew := true
		var last := 0.0
		var half := Rect2()
		var bank := Rect2()
		var plume: SteamBreath = null
		for f in 120:
			if h.mode != "tell":
				break
			var k := clampf(h.mode_time / z.tell(HaarWyrm.PLUME_TELL), 0.0, 1.0)
			bank = z.plume_bank(h, k)
			grew = grew and bank.size.y >= last - 0.01 and is_equal_approx(bank.end.y, floor_y)
			last = bank.size.y
			if k <= 0.5:
				half = bank
			await frames(1)
		for c in w.room.get_children():
			if c is SteamBreath:
				plume = c
		var name := "east" if side == 1 else "west"
		check(plume != null and plume.dir == float(side), "hero to the %s: the plume rolls %s" % [name, name])
		check(grew, "the bank lies on the floor and only grows through the wind-up")
		check((bank.get_center().x - h.global_position.x) * side > 0.0, "it stands on the side the plume will roll to (%.0f from the head)" % (bank.get_center().x - h.global_position.x))
		check(half.size.y >= 12.0 and half.size.x >= 14.0, "half way through it is already a bank, not a strip (%s)" % half.size)
		if plume != null:
			var r := plume.rect()
			check(absf(bank.size.x - r.size.x) < 3.0 and absf(bank.size.y - r.size.y) < 3.0 and absf(bank.get_center().x - r.get_center().x) < 6.0, "at its end it is the fresh cloud's own size and place (%s, the cloud %s)" % [bank, r])
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	check(bible.contains("test_the_plumes_tell_is_the_cloud_being_born") and bible.contains("test_the_plume_is_jumped_by_running_into_it"), "the bible names these tests")
	w.queue_free()
	await frames(2)


## Answers the geyser's locked line from where he stands: `react` frames after it locks he
## does `act` and keeps at it until the jet is spent. Returns true when he is unhurt.
func _dodge_geyser(w: World, z: HaarWyrm, at: Vector2, act: String, react: int) -> bool:
	var p := w.player
	var h := z.head_for(HydraHead.GEYSER)
	_quiet(z)
	await _until(func() -> bool: return h.mode == "idle", 400)
	p.teleport(at)
	p.hp = p.max_hp
	_still(p)
	await frames(20)
	z.order = [h.index]
	z.step_time = 99.0
	await _until(func() -> bool: return h.mode == "tell" and h.mode_time >= z.tell(HaarWyrm.GEYSER_TELL) - HaarWyrm.GEYSER_LOCK, 200)
	await frames(react)
	var jumped := false
	for f in 240:
		if h.mode not in ["tell", "breathe"]:
			break
		_still(p)
		if act.ends_with("left"):
			p.input.move_x = -1
		elif act.ends_with("right"):
			p.input.move_x = 1
		if act.begins_with("jump"):
			p.input.jump_held = true
			if not jumped:
				p.input.jump_pressed = true
				jumped = true
		if act == "drop" and not jumped:
			# Down + Jump, through the planks he stands on.
			p.input.down = true
			p.input.jump_pressed = true
			jumped = true
		await frames(1)
	_still(p)
	return p.hp == p.max_hp


## Pass 725: the geyser was aimed at the hero's middle. From across the arena the line
## came in shallow, ran on a body's length behind him and passed over his head far in
## front, and the jet holds 1.4 s, longer than a jump: on the west floor nothing he did in
## the lock's 0.45 s left the line. It is aimed at the ground at his feet now and ends
## where it strikes, so a step back from the head answers it at every distance, pressed
## as it locks or a quarter of a second late. Pass 741: at every distance on the open
## floor - within a stride and a half of either wall there is no ground to step onto, and
## the answer there is a jump (`test_the_geyser_is_answered_in_both_corners_by_a_jump`).
func test_a_step_back_from_the_head_leaves_the_geysers_line() -> void:
	var s := await _world()
	var w: World = s[0]
	var z: HaarWyrm = s[2]
	var floor_y := z.arena.end.y
	var h := z.head_for(HydraHead.GEYSER)
	var head_x := z.home_of(h).x
	var failed := []
	for x: float in [120.0, 160.0, 200.0, 240.0, 260.0, 320.0, 520.0, 600.0, 700.0, 760.0, 820.0, 840.0]:
		var away := "left" if x < head_x else "right"
		for react: int in [0, 15]:
			if not await _dodge_geyser(w, z, Vector2(x, floor_y), away, react):
				failed.append("%d px, %d frames late" % [int(x), react])
	check(failed.is_empty(), "a step back from the head leaves the line at twelve places across the open floor, pressed as it locks or 15 frames late (hit at: %s)" % [failed])
	# On the planks the head is level with him or under him, and the line runs on past his
	# feet: from the middle and high ones Down + Jump drops him out from under it, and
	# from the low ones a step does. Each pressed 9 frames late.
	for c: Vector2i in [Vector2i(8, 11), Vector2i(6, 7), Vector2i(48, 11), Vector2i(50, 11), Vector2i(54, 7)]:
		check(await _dodge_geyser(w, z, cell_feet(c.x, c.y), "drop", 9), "from the planks at %s, dropping through them leaves the line" % c)
	for c: Vector2i in [Vector2i(6, 15), Vector2i(53, 15)]:
		check(await _dodge_geyser(w, z, cell_feet(c.x, c.y), "right", 9), "from the low planks at %s, a step leaves the line" % c)
	# It is still a blow: standing in it is struck, and so is running in under the head
	# from far off, where the line lies low over the floor for a long way.
	check(not await _dodge_geyser(w, z, Vector2(160.0, floor_y), "stay", 0), "a hero who stands is struck")
	check(not await _dodge_geyser(w, z, Vector2(160.0, floor_y), "right", 0), "and so is one who runs in along the line from far off")
	w.queue_free()
	await frames(2)


## The geyser's tell (pass 725) was a 2 px dotted line for an 18 px jet. While it follows
## him it is still a thin spray, down to a mark at his feet; once it locks, two edges
## close on the jet's own width as it fires, and the jet goes where they closed.
func test_the_geysers_tell_closes_on_the_jets_width() -> void:
	var s := await _world()
	var w: World = s[0]
	var z: HaarWyrm = s[2]
	var p := w.player
	var floor_y := z.arena.end.y
	var h := z.head_for(HydraHead.GEYSER)
	_quiet(z)
	await _until(func() -> bool: return h.mode == "idle", 400)
	p.teleport(Vector2(300.0, floor_y))
	_still(p)
	await frames(20)
	z.order = [h.index]
	z.step_time = 99.0
	await _until(func() -> bool: return h.mode == "tell", 30)
	var lock_at := z.tell(HaarWyrm.GEYSER_TELL) - HaarWyrm.GEYSER_LOCK
	var open_before := false
	var followed := true
	var first := 0.0
	var last := 999.0
	var closed := true
	var strike := Vector2.ZERO
	var jet: HydraGeyser = null
	for f in 120:
		if h.mode != "tell":
			break
		var e := z.geyser_edge(h)
		if h.mode_time < lock_at - 0.02:
			open_before = open_before or e > 0.0
			if h.mode_time > 0.1:
				followed = followed and z.geyser_strike(h).distance_to(p.global_position) < 4.0
		elif e > 0.0:
			if first == 0.0:
				first = e
			closed = closed and e <= last + 0.01
			last = e
			strike = z.geyser_strike(h)
		await frames(1)
	for c in w.room.get_children():
		if c is HydraGeyser:
			jet = c
	check(not open_before, "while the line follows him it has no edges")
	check(followed, "and its mark lies on the ground at his feet")
	check(first > HydraGeyser.WIDTH * 1.2 and first <= HaarWyrm.GEYSER_EDGE_OPEN, "as it locks the edges stand wide of the line (%.1f px to either side)" % first)
	check(closed and absf(last - HydraGeyser.WIDTH * 0.5) < 2.5, "and only close, to the jet's half width as it fires (%.1f to %.1f)" % [last, HydraGeyser.WIDTH * 0.5])
	check(jet != null, "the jet fires")
	if jet != null:
		check(jet.dir.is_equal_approx(h.aim) and (jet.mouth + jet.dir * jet._max).distance_to(strike) < 6.0, "along the line the edges closed on, to the mark on the ground")
		check(absf(strike.y - floor_y) < 1.0, "it ends where it strikes the floor")
	check(z._tells.z_index > 4, "the tells are drawn over the room's fog and the breaths")
	w.queue_free()
	await frames(2)


## Pass 741, measured on the new movement: the line is answered only by stepping away from
## the head, and with his back to a wall there is no ground to step onto. In the arena's
## east corner nothing at all answered it - no step, no jump, no drop - and against the
## west wall only a wall climb did. Two things changed. The line is never aimed into the
## last `GEYSER_WALL_CLEAR` of floor at either wall, and where it strikes the ground a
## front of boiling water sheets along it downstream (`HydraGeyser.wash_rect`), 14 px tall
## and gone in 0.12 s: low enough to jump and over before he lands. So a cornered hero is
## answered by a jump timed to the jet landing, and standing still is still struck.
func test_the_geyser_is_answered_in_both_corners_by_a_jump() -> void:
	var s := await _world()
	var w: World = s[0]
	var z: HaarWyrm = s[2]
	var floor_y := z.arena.end.y
	var west := Vector2(z.arena.position.x + 8.0, floor_y)
	var east := Vector2(z.arena.end.x - 24.0, floor_y)
	for at: Vector2 in [west, east]:
		var clear := []
		for react: int in [18, 27, 36]:
			if await _dodge_geyser(w, z, at, "jump", react):
				clear.append(react)
		check(clear.size() == 3, "cornered at %.0f a jump leaves it, pressed 18, 27 or 36 frames after the lock (clear at %s)" % [at.x, clear])
		check(not await _dodge_geyser(w, z, at, "stay", 18), "and standing in the corner is struck at %.0f" % at.x)
		check(not await _dodge_geyser(w, z, at, "left", 18), "as is walking into the line at %.0f" % at.x)
	w.queue_free()
	await frames(2)


## And the tell says so before the jet is in the air: from the first frame the line locks,
## the ground the wash will run over is marked, as long and as tall as the sheet.
func test_the_geysers_tell_marks_the_wash_it_will_leave() -> void:
	var s := await _world()
	var w: World = s[0]
	var z: HaarWyrm = s[2]
	var p := w.player
	var floor_y := z.arena.end.y
	var h := z.head_for(HydraHead.GEYSER)
	_quiet(z)
	await _until(func() -> bool: return h.mode == "idle", 400)
	p.teleport(Vector2(z.arena.end.x - 24.0, floor_y))
	_still(p)
	await frames(20)
	z.order = [h.index]
	z.step_time = 99.0
	var lock_at := z.tell(HaarWyrm.GEYSER_TELL) - HaarWyrm.GEYSER_LOCK
	await _until(func() -> bool: return h.mode == "tell" and h.mode_time >= lock_at, 200)
	var marked := z.geyser_wash(h)
	var strike := z.geyser_strike(h)
	check(marked.size.x > 0.0, "the wash is marked from the first frame the line locks")
	check(absf(marked.size.y - HydraGeyser.WASH_HEIGHT) < 0.01, "as tall as the sheet (%.0f px)" % marked.size.y)
	check(absf(marked.position.y + marked.size.y - floor_y) < 1.0, "lying on the ground it will run over")
	check(marked.position.x <= strike.x + 1.0 and marked.end.x > strike.x + 24.0, "running downstream of the strike (%.0f from %.0f)" % [marked.end.x, strike.x])
	check(marked.has_point(p.global_position - Vector2(0, 4)), "and over the hero it will reach")
	check(strike.x <= z.arena.end.x - HaarWyrm.GEYSER_WALL_CLEAR + 1.0, "the line itself stops a stride in from the wall (%.0f)" % strike.x)
	await _until(func() -> bool: return h.mode == "breathe", 120)
	var jet: HydraGeyser = null
	for c in w.room.get_children():
		if c is HydraGeyser:
			jet = c
	check(jet != null, "the jet fires")
	if jet != null:
		var laid := HydraGeyser.wash_of(jet.mouth, jet.dir, jet.bounds, jet.pit)
		check(absf(laid.position.x - marked.position.x) < 8.0 and absf(laid.end.x - marked.end.x) < 8.0, "and washes where the mark said (%s against %s)" % [laid, marked])
	w.queue_free()
	await frames(2)


## Pass 741: the east door stands four tiles over the arena's floor, and the one tile of
## floor inside it was an open alcove under the step up to it. The step is a one-way
## platform, so out of the fight he jumped through it; sealed, the arena's roots fill that
## tile from the doorway down to 64 px over the floor, and a hero in the alcove - 10 px of
## headroom - could not jump at all, against anything the fight does. The geyser filled
## that pocket. The stone under the sealed door is solid from the floor to the step now,
## so there is nowhere on the arena's floor his jump is taken from him.
func test_no_standing_place_on_the_arena_floor_robs_him_of_his_jump() -> void:
	var s := await _world()
	var w: World = s[0]
	var z: HaarWyrm = s[2]
	var p := w.player
	var floor_y := z.arena.end.y
	_quiet(z)
	await frames(10)
	var robbed := []
	var x := z.arena.position.x + 8.0
	while x < z.arena.end.x:
		p.teleport(Vector2(x, floor_y))
		_still(p)
		await frames(14)
		if absf(p.global_position.y - floor_y) > 2.0:
			x += 8.0
			continue  # not a standing place on the floor (the cistern)
		var top := p.global_position.y
		var jumped := false
		for f in 26:
			_still(p)
			p.input.jump_held = true
			if not jumped:
				p.input.jump_pressed = true
				jumped = true
			top = minf(top, p.global_position.y)
			await frames(1)
		if floor_y - top < 40.0:
			robbed.append("%.0f (%.0f px)" % [p.global_position.x, floor_y - top])
		_still(p)
		await frames(20)
		x += 8.0
	check(robbed.is_empty(), "every place he can stand on the arena floor gives him his jump (robbed at: %s)" % [robbed])
	w.queue_free()
	await frames(2)
