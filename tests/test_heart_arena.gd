extends TestSuite
## The Heart of the Everbloom in its chamber on the new movement (pass 719, design bible
## 6.16 and 8.9), the last of the thirteen guardians. A scripted hero with the practice
## kit for this door plays, with the real controller in the real sealed chamber, each
## thing the fight asks of him. The jump to the ledges, the walk in to the bound heart,
## the seeds, the beam and the burst all held. The wave did not: its tell gathered under
## the heart, the one place the wave never struck, and its spikes stood far enough apart
## to stand between. It is laid on the floor from the gather now, one spike under the
## heart and the rest close enough that it is jumped (`EvilHeart.wave_cells`).
##
## Pass 737: the burst that ends a root's hold in the last phase said nothing of the ground
## it blasts, and that ground is where the hero has just stood to cut it. It is marked from
## the tell's first frame now, on the surface he stands on, as wide as what the blast takes
## a standing body on (`EvilHeart.burst_ground_mark`).

const HP := 9999
const KIT := ["glove", "rune_dagger", "delvers_pick", "boots", "torrent", "stride", "fire", "thunder", "wisplight", "seers_lens", "stillstone", "severance"]

func _until(cond: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await frames(1)
	return cond.call()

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

func _world() -> Array:
	TimeStop.reset()
	var w := make_world({}, "evercrown/heart")
	await frames(3)
	var p := w.player
	p.max_hp = HP
	p.hp = HP
	for k: String in p.abilities:
		p.abilities[k] = k in KIT
	GameState.data.equipment["blade"] = "severance"
	p.teleport(cell_feet(14, 20))
	var h: EvilHeart = null
	for i in 60:
		await frames(1)
		h = runner.get_tree().get_first_node_in_group("boss") as EvilHeart
		if h != null:
			break
	await _until(func() -> bool: return h.state == "float", 300)
	return [w, h]

func _clear(w: World) -> void:
	for n in w.room.get_children():
		if n is CoreBeam or n is MeteorSeed or n is CrystalSpike or n is TreeRoot:
			n.queue_free()

func _hold(w: World, h: EvilHeart) -> void:
	h._root = 9999.0
	h._attack = 9999.0
	if h.state != "float":
		h.global_position.y = h._float_y
		h.set_state("float")
	_clear(w)
	await frames(2)

func _put(w: World, at: Vector2) -> void:
	var p := w.player
	_still(p)
	p.teleport(at)
	await _until(func() -> bool: return p.is_on_floor(), 60)
	await _until(func() -> bool: return not p.invulnerable, 180)
	p.hp = HP

func _act(p: Player, how: String, f: int, late: int) -> void:
	_still(p)
	if how == "" or f < late:
		return
	match how:
		"jump":
			p.input.jump_pressed = f == late
			p.input.jump_held = true
		"dash":
			p.input.dash_pressed = f == late
			p.input.move_x = 1
		"west":
			p.input.move_x = -1
		"east":
			p.input.move_x = 1
		"slash":
			p.input.attack_pressed = f == late


## Plays `n` frames with the hero doing `how` from frame `late`, and returns what it cost.
func _play(w: World, h: EvilHeart, how: String, late: int, n: int) -> int:
	var p := w.player
	var hp := p.hp
	for f in n:
		_act(p, how, f, late)
		await frames(1)
		if h.state == "float":
			h._attack = 9999.0
			h._root = 9999.0
	_still(p)
	return hp - p.hp


## A wave loosed with the heart over x 480 and the hero `dx` to its east, on the floor
## or on `at_y`.
func _waved(w: World, h: EvilHeart, dx: float, how: String, late: int, at_y := 336.0) -> int:
	await _hold(w, h)
	h.global_position.x = 480.0
	h.phase = 2
	await _put(w, Vector2(480.0 + dx, at_y))
	h.gather()
	return await _play(w, h, how, late, 130)


func test_each_ledge_is_one_jump_from_the_floor() -> void:
	var s := await _world()
	var w: World = s[0]
	var h: EvilHeart = s[1]
	var p := w.player
	await _hold(w, h)
	for sx: float in [100.0, 160.0, 216.0, 744.0, 800.0, 856.0]:
		await _put(w, Vector2(sx, 336))
		p.input.jump_pressed = true
		p.input.jump_held = true
		var made := false
		for f in 150:
			await frames(1)
			p.input.jump_pressed = false
			if f > 3 and p.is_on_floor():
				made = absf(p.global_position.y - 272.0) < 1.0
				break
		_still(p)
		check(made, "a jump from the floor at x %d lands on the ledge over it (y %.1f)" % [sx, p.global_position.y])


## The opening is reached by playing: the root is called with the hero some way off, he
## walks in, cuts while it is held and walks out of the burst. It costs him nothing.
func test_the_bound_heart_is_walked_to_and_cut() -> void:
	var s := await _world()
	var w: World = s[0]
	var h: EvilHeart = s[1]
	var p := w.player
	for ph: int in [1, 3]:
		for dx: float in [-60.0, 60.0, 150.0, 300.0]:
			await _hold(w, h)
			h.phase = ph
			h.global_position.x = 400.0
			await _put(w, Vector2(400.0 + dx, 336))
			var hp := p.hp
			var hhp := h.hp
			h._root = 0.0
			var bound_frames := 0
			for f in 400:
				_still(p)
				var gap: float = h.global_position.x - p.global_position.x
				if h.bursting():
					p.input.move_x = -int(signf(gap))
				elif absf(gap) > 48.0:
					p.input.move_x = int(signf(gap))
				elif h.bound():
					p.input.attack_pressed = f % 2 == 0
				if h.bound():
					bound_frames += 1
				await frames(1)
				if h.state == "float" and bound_frames > 0:
					break
			h._root = 9999.0
			_still(p)
			check(hhp - h.hp >= 48, "phase %d, from %d px: he walks in and cuts it while the root holds (%d)" % [ph, dx, hhp - h.hp])
			check(p.hp == hp, "phase %d, from %d px: and it costs him nothing (%d)" % [ph, dx, hp - p.hp])
			h.hp = h.max_hp
	h.phase = 1


func test_the_wave_leaves_no_place_to_stand_and_is_jumped() -> void:
	var s := await _world()
	var w: World = s[0]
	var h: EvilHeart = s[1]
	check(EvilHeart.WAVE_GAP < CrystalSpike.WIDTH + w.player.body_rect().size.x, "the spikes stand closer than a spike and the hero are wide (%.0f px)" % EvilHeart.WAVE_GAP)
	var reach := EvilHeart.WAVE_SPIKES * EvilHeart.WAVE_GAP
	for dx: float in [0.0, 12.0, 24.0, 36.0, 120.0, 200.0, reach]:
		check(await _waved(w, h, dx, "", 0) > 0, "stood %d px from under the heart, the wave costs him" % dx)
	check(await _waved(w, h, reach + 22.0, "", 0) == 0, "stood past the last spike, it does not reach him")
	check(await _waved(w, h, 160.0 - 480.0, "", 0, 272.0) == 0, "on a ledge he is over it: the wave is the floor's")
	# A jump as the wave is loosed clears it under the heart; farther out it is jumped as it comes.
	var tell := int(h.tell() * 60.0)
	for late: int in [tell - 12, tell, tell + 6]:
		check(await _waved(w, h, 0.0, "jump", late) == 0, "under the heart, a jump %d frames into the gather clears it" % late)
	for late: int in [tell - 6, tell, tell + 6]:
		check(await _waved(w, h, 36.0, "jump", late) == 0, "36 px out, a jump %d frames into the gather clears it" % late)
	for late: int in [tell + 6, tell + 12, tell + 18]:
		check(await _waved(w, h, 120.0, "jump", late) == 0, "120 px out, a jump %d frames into the gather clears it" % late)
	h.phase = 1


func test_the_wave_is_laid_on_the_floor_from_the_gather() -> void:
	var s := await _world()
	var w: World = s[0]
	var h: EvilHeart = s[1]
	var p := w.player
	await _hold(w, h)
	h.global_position.x = 480.0
	h.phase = 2
	await _put(w, Vector2(480.0 + 60.0, 336))
	h.gather()
	await frames(1)
	var spikes := w.room.get_children().filter(func(n: Node) -> bool: return n is CrystalSpike and not n.is_queued_for_deletion())
	check(spikes.size() == 2 * EvilHeart.WAVE_SPIKES + 1, "every spike of the wave is laid as the crystal gathers (%d)" % spikes.size())
	check(spikes.all(func(c: CrystalSpike) -> bool: return c.marked), "each is marked on the floor")
	check(spikes.any(func(c: CrystalSpike) -> bool: return absf(c.global_position.x - h.global_position.x) < 1.0), "one stands under the heart, where the crystal gathers")
	var xs := spikes.map(func(c: CrystalSpike) -> float: return c.global_position.x)
	xs.sort()
	var widest := 0.0
	for i in range(1, xs.size()):
		widest = maxf(widest, xs[i] - xs[i - 1])
	check_near(widest, EvilHeart.WAVE_GAP, 0.01, "no two neighbours stand farther apart than the gap")
	var risen_early := false
	var first_x := INF
	var hp := p.hp
	for f in int(h.tell() * 60.0) - 1:
		await frames(1)
		for c: Variant in spikes:
			if is_instance_valid(c) and c.rise() > 0.0:
				risen_early = true
	check(not risen_early and p.hp == hp, "none rises through the tell, and the marks cost nothing to stand on")
	for f in 40:
		await frames(1)
		for c: Variant in spikes:
			if first_x == INF and is_instance_valid(c) and c.rise() > 0.0:
				first_x = c.global_position.x
		h._attack = 9999.0
		h._root = 9999.0
	check_near(first_x, 480.0, 1.0, "the first to rise is the one under the heart")
	# By a wall the wave stops at the wall.
	await _hold(w, h)
	h.global_position.x = h.arena.position.x + EvilHeart.SIZE.x
	var cells := h.wave_cells()
	check(cells.all(func(c: Array) -> bool: return c[0] >= h.arena.position.x + 8.0), "by the west wall no spike is laid in the wall (%d laid)" % cells.size())
	check(cells.size() < 2 * EvilHeart.WAVE_SPIKES + 1, "so the wave is shorter on that side")
	h.phase = 1


func test_the_seeds_the_beam_and_the_burst_are_answered_on_the_new_movement() -> void:
	var s := await _world()
	var w: World = s[0]
	var h: EvilHeart = s[1]
	var p := w.player
	# Seeds: a slash cracks the one sown on him; the ledge is no refuge.
	for where: Vector2 in [Vector2(480, 336), Vector2(160, 272)]:
		for late: int in [-1, 0, 12, 24, 36]:
			await _hold(w, h)
			h.global_position.x = where.x
			await _put(w, where)
			h._seeds()
			var cost := await _play(w, h, "" if late < 0 else "slash", late, 80)
			if late < 0:
				check(cost > 0, "at %s the seeds cost a hero who stands" % where)
			else:
				check(cost == 0, "at %s a slash %d frames in cracks the seed on him and spares him (%d)" % [where, late, cost])
	# The beam: a step leaves the line, from the floor and from a ledge, in the first and last phase.
	for ph: int in [1, 3]:
		var last := 24 if ph == 1 else 18
		for where: Vector2 in [Vector2(160, 336), Vector2(460, 336), Vector2(120, 272)]:
			for how: String in ["", "east", "west", "dash"]:
				for late: int in ([0] if how == "" else [0, last]):
					await _hold(w, h)
					h.phase = ph
					h.global_position.x = 160.0
					await _put(w, where)
					h._beam()
					var cost := await _play(w, h, how, late, 80)
					if how == "":
						check(cost > 0, "phase %d at %s: the beam burns a hero who stands" % [ph, where])
					else:
						check(cost == 0, "phase %d at %s: %s begun %d frames in leaves the line (%d)" % [ph, where, how, late, cost])
	# The burst: he walks out of it.
	for how: String in ["", "east", "dash"]:
		for late: int in ([0] if how == "" else [0, 12, 24]):
			await _hold(w, h)
			h.phase = 3
			h.global_position.x = 480.0
			await _put(w, Vector2(480.0 + 52.0, 336))
			h._on_root_struck()
			h.state_time = EvilHeart.HOLD - EvilHeart.BURST_TELL
			var cost := await _play(w, h, how, late, 60)
			if how == "":
				check(cost > 0, "the burst costs a hero who stays beside it")
			else:
				check(cost == 0, "%s begun %d frames into the burst's tell leaves it (%d)" % [how, late, cost])
	h.phase = 1


## Puts the hero `dx` from the bound heart on the surface at `at_y` and brings it to the
## first frame of the burst's tell, in its last phase.
func _at_burst(w: World, h: EvilHeart, dx: float, at_y := 336.0, at_x := 480.0) -> void:
	await _hold(w, h)
	h.phase = 3
	h.global_position.x = at_x
	await _put(w, Vector2(at_x + dx, at_y))
	h._on_root_struck()
	h.state_time = EvilHeart.HOLD - EvilHeart.BURST_TELL
	await frames(1)


func test_the_bursts_ground_is_marked_from_its_tells_first_frame() -> void:
	var s := await _world()
	var w: World = s[0]
	var h: EvilHeart = s[1]
	# Nothing is marked while the root only holds it: the mark is the burst's own.
	await _hold(w, h)
	h.phase = 3
	h.global_position.x = 480.0
	await _put(w, Vector2(520.0, 336))
	h._on_root_struck()
	await frames(2)
	check(not h.bursting() and h.burst_mark.size.x == 0.0, "the hold itself marks nothing")
	# The first frame of the tell lays it on the floor the hero stands on.
	await _at_burst(w, h, 40.0)
	check(h.bursting(), "the tell is under way")
	var mark := h.burst_mark
	check(mark.size.x > 0.0, "the burst marks the ground from the tell's first frame (%.0f px)" % mark.size.x)
	check_near(mark.end.y, 336.0, 3.5, "on the floor he stands on (%.1f)" % mark.end.y)
	check(mark.position.x < h.global_position.x and mark.end.x > h.global_position.x, "reaching both ways from under the heart")
	# It does not follow him: he walks clear and the mark stays where it was aimed.
	var walked := await _play(w, h, "east", 0, 18)
	check(h.burst_mark == mark, "and it is held there while he walks off it")
	# On a ledge it lies on the ledge, and shorter, the blast reaching it from below.
	# (It drifts to the hero in play, so it is held under his ledge, not under the floor.)
	await _at_burst(w, h, 0.0, 272.0, 160.0)
	var ledge := h.burst_mark
	check(ledge.size.x > 0.0, "a hero on a ledge has his own ledge marked (%.0f px)" % ledge.size.x)
	check_near(ledge.end.y, 272.0, 3.5, "at the ledge's own height (%.1f)" % ledge.end.y)
	check(ledge.size.x < mark.size.x, "and shorter than on the floor (%.0f px)" % ledge.size.x)
	check(ledge.position.x >= 95.0 and ledge.end.x <= 225.0, "clipped to the ledge that is there (%.0f to %.0f)" % [ledge.position.x, ledge.end.x])
	h.phase = 1


func test_the_bursts_mark_is_as_wide_as_what_it_blasts() -> void:
	var s := await _world()
	var w: World = s[0]
	var h: EvilHeart = s[1]
	var p := w.player
	# Wherever he stands, the mark tells the truth: inside it the burst takes him, outside it
	# he is spared, with no place in between.
	for dx: float in [0.0, 30.0, 52.0, 64.0, 72.0, 80.0, -64.0, -80.0, -120.0]:
		await _at_burst(w, h, dx)
		var at := p.body_rect().get_center().x
		var inside: bool = h.burst_mark.size.x > 0.0 and at >= h.burst_mark.position.x and at <= h.burst_mark.end.x
		var cost := await _play(w, h, "", 0, 60)
		check((cost > 0) == inside, "stood %d px off, the mark says it %s him and the burst %s (%d)" % [dx, "blasts" if inside else "misses", "took him" if cost > 0 else "missed", cost])
	h.phase = 1
