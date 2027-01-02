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


## Pass 857 (design bible 12.282): the burst is seen exactly as far and as long as it is.
func _blasts(n: Node) -> Array:
	return n.get_children().filter(func(c: Node) -> bool: return c is CrystalBlast and not c.is_queued_for_deletion())


func test_the_burst_is_seen_as_far_as_it_blasts_and_when() -> void:
	var s := await _world()
	var w: World = s[0]
	var h: EvilHeart = s[1]
	await _hold(w, h)
	h.phase = 1
	h.global_position.x = 480.0
	await _put(w, Vector2(620.0, 336))
	h._on_root_struck()
	h.state_time = EvilHeart.HOLD - EvilHeart.BURST_TELL
	await frames(2)
	check(_blasts(w.room).is_empty(), "before the last phase the root lets go with no burst, and none is painted")
	await _at_burst(w, h, 140.0)
	var bs := _blasts(w.room)
	if not check(bs.size() == 1, "the tell paints one ball (%d)" % bs.size()):
		return
	var b: CrystalBlast = bs[0]
	var mat := b.material as ShaderMaterial
	check(b.radius == EvilHeart.BURST_RADIUS and is_equal_approx(mat.get_shader_parameter("radius"), EvilHeart.BURST_RADIUS), "as wide as the blast")
	check(b.global_position.distance_to(h.global_position) < 1.0, "about the heart's middle")
	check_near(b.global_position.y + b.ground, h.floor_y(), 1.0, "and cut off by the floor")
	check(mat.get_shader_parameter("burn") < 0.0, "a tell is painted as a tell")
	# It goes off with the heart, not before it and not after.
	var apart := 0
	for f in 60:
		await frames(1)
		if not is_instance_valid(b):
			break
		if b.bursting() != (h.state != "bound"):
			apart += 1
	check(apart <= 1, "it bursts as the root lets go (%d frames apart)" % apart)
	await frames(30)
	check(_blasts(w.room).is_empty(), "and nothing of it is left hanging")
	h.phase = 1


## Passes 859 and 880 (design bible 12.284 and 12.305): all of the burst's reach shows through all of its tell, and
## neither the tell nor the burst is a closed ring, which reads as a shield on whoever stands in it.
## Headless games draw nothing, so the shader's own lines are read.
func test_the_bursts_reach_shows_from_the_first_frame_and_is_never_a_ring() -> void:
	var src := FileAccess.get_file_as_string("res://shaders/crystal_blast.gdshader").replace("\r\n", "\n")
	var tell := src.get_slice("if (burn < 0.0) {", 1).get_slice("\n\t\t} else {", 0)
	var fire := src.get_slice("if (burn < 0.0) {", 1).get_slice("\n\t\t} else {", 1)
	check(src.contains("\n\tif (r < radius && q.y < ground) {"), "nothing is painted past what it harms, nor under the ground")
	check(tell.contains("if (r > body) {\n\t\t\t\tlay(c, SEAM.rgb, SHADE);"), "all it will harm is darkened round what bursts, whatever the time")
	# Strokes: every file ends on the edge from the first frame, and there is air along it and between files.
	var file := src.get_slice("\nfloat stroke(", 1).get_slice("\n}", 0)
	check(file.contains("float way = (r - body) / (radius - body);") and file.contains("((held ? 1.0 : from + DRAWN) - from)"), "each file of strokes runs from the edge to what bursts")
	check(file.contains("float from = held ? HELD_FROM + shift : max(0.0, drawn);"), "and the one at the edge stands there from the first frame, whatever the time")
	var value := func(tone: String) -> float: return src.get_slice("const float %s = " % tone, 1).get_slice(";", 0).to_float()
	check(value.call("GAP") >= 0.1 and value.call("HELD_FROM") - value.call("GAP") - value.call("DRAWN") > 0.1, "with air between its two strokes, and a way for the inner one to go")
	var gap: float = TAU * EvilHeart.BURST_RADIUS / maxf(value.call("THORNS_LEAST"), floorf(EvilHeart.BURST_RADIUS * value.call("THORNS")))
	check(value.call("THICK") * 2.0 + 0.5 < gap * 0.25, "and three quarters of the edge open (%.1f of %.1f px)" % [value.call("THICK") * 2.0 + 0.5, gap])
	for part: String in [tell, fire]:
		check(not part.contains("if (edge <") and not part.contains("if (back <"), "no line is drawn round it")
	check(not tell.contains("radius - r"), "what is lit at its edge is the end of a stroke")
	check(fire.contains("float front = radius;") and fire.contains("best.x > 0.0 && r > hollow") and fire.contains("front - r < 7.0"), "and the burst's points stand at that same edge from the frame that harms")
	var filled := src.get_slice("const float FILLED = ", 1).get_slice(";", 0).to_float()
	check(filled > 0.5 and filled <= 0.85, "with its glass short of them (%.2f)" % filled)


## Passes 864 and 883 (design bible 12.289 and 12.308): the time left is how far the light has to go along the strokes.
func test_the_bursts_light_is_drawn_in_and_arrives_as_it_goes_off() -> void:
	var src := FileAccess.get_file_as_string("res://shaders/crystal_blast.gdshader").replace("\r\n", "\n")
	var tell := src.get_slice("if (burn < 0.0) {", 1).get_slice("\n\t\t} else {", 0)
	check(tell.contains("float front = mix(radius, body, k);"), "it starts at the edge and is at the body as the burst goes off")
	check(tell.contains("if (thick > 0.0 && off < thick) {\n\t\t\t\t\tc = vec4(r > front ? hot : WAITING, 1.0);"), "along the strokes")
	var last := src.get_slice("const float LAST = ", 1).get_slice(";", 0).to_float()
	check(last >= 0.7 and last <= 0.9 and tell.contains("k >= LAST ? GOLD_HOT : GOLD"), "and the last of the tell goes hot, once")
	var s := await _world()
	var w: World = s[0]
	var h: EvilHeart = s[1]
	await _at_burst(w, h, 140.0)
	var b: CrystalBlast = _blasts(w.room)[0]
	var mat := b.material as ShaderMaterial
	check(is_equal_approx(mat.get_shader_parameter("body"), EvilHeart.BODY_ROUND), "the heart's end at its bulb")
	check(EvilHeart.BODY_ROUND >= 26.0 and EvilHeart.BODY_ROUND <= EvilHeart.BURST_RADIUS * 0.6, "outside what hides them, with room to run")
	h.phase = 1


func test_the_ground_splits_out_to_the_marks_ends_as_the_burst_comes() -> void:
	# On the floor under it, and on a ledge off to one side.
	for span: Vector2 in [Vector2(-60.0, 120.0), Vector2(20.0, 47.0)]:
		var was := -1.0
		for k: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
			var cells := EvilHeart.crack_cells(span.x, 24.0, span.y, k)
			var left := INF
			var right := -INF
			for c: Array in cells:
				var r: Rect2 = c[0]
				left = minf(left, r.position.x)
				right = maxf(right, r.end.x)
				if r.position.y < 24.0 - TellStuff.ART or r.end.y > 24.0 + 12.0:
					check(false, "the split is in the ground at k %.2f: %s" % [k, r])
			var wide := maxf(0.0, right - left)
			check(wide > was, "it runs farther by k %.2f (%.1f px)" % [k, wide])
			was = wide
			if k == 0.0:
				check(cells.is_empty(), "the ground is whole as the tell begins")
			else:
				check(left >= span.x - TellStuff.ART and right <= span.x + span.y + TellStuff.ART, "never past the mark")
			if k == 1.0:
				check(absf(left - span.x) <= 1.0 and absf(right - span.x - span.y) <= 1.0, "at both its ends as the burst comes")
	var src := FileAccess.get_file_as_string("res://scripts/bosses/everbloom_heart.gd")
	check(src.contains("\n\tTellMark.paint(_marks, crack_cells(o.x, o.y, burst_mark.size.x, k))"), "and it is drawn along the burst's own mark")


## Pass 869 (design bible 12.294): the one place to cut the Heart is against its body, and it was drawn over
## the hero there. It, its root, its buds and its burst's shell stand behind him, a blow does not raise it,
## and its body is over all three.
func test_the_heart_never_hides_the_hero() -> void:
	var s := await _world()
	var w: World = s[0]
	var h: EvilHeart = s[1]
	var p := w.player
	check(h.z_index < p.z_index, "it hangs behind him (z %d, his %d)" % [h.z_index, p.z_index])
	await _hold(w, h)
	h._call_root()
	await _until(func() -> bool: return h.bound(), 120)
	check(h._root_node.z_index == h.z_index and h._root_node.get_index() < h.get_index(), "the root that grips it is under it, and behind him")
	h._struck_for = Enemy.STRUCK_TIME
	await frames(1)
	check(h.drawn_struck() and h.z_index < p.z_index, "cut, it stays there (z %d)" % h.z_index)
	await _at_burst(w, h, 20.0)
	check(h._blast.z_index == h.z_index and h._blast.get_index() > h.get_index(), "its warning lies over its torn flesh, and behind him (pass 882)")
	for l in h.lights:
		check(l.z_index == h.z_index and l.get_index() < h.get_index(), "a bud hangs behind it")
	check(not h._marks.z_as_relative and h._marks.z_index > w.room.tiles.z_index, "and the split in the ground is over the floor's tiles (z %d)" % h._marks.z_index)


func test_the_ground_mark_leaves_the_eye_to_the_shell() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/bosses/everbloom_heart.gd").replace("\r\n", "\n")
	var drawn := src.get_slice("\nfunc _draw_burst_mark() -> void:", 1).get_slice("\n\n\n", 0)
	check(drawn.contains("TellMark.split_parts("), "the ground it blasts is still marked")
	check(not drawn.contains("TellStuff.dress(") and not drawn.contains("TellStuff.strew("), "with no glass standing along it")
	check(not drawn.contains("TellStuff.end("), "nor at its ends (pass 882)")
	check(not drawn.contains(", CRYSTAL"), "all of it in the tell's gold")


## Pass 882 (design bible 12.307): thorns of earth with gold points "look already harmful". The warning is thin
## strokes over dark air, with no body to take for the blow, and the burst keeps its glass points.
func test_the_bursts_warning_has_no_body() -> void:
	var src := FileAccess.get_file_as_string("res://shaders/crystal_blast.gdshader").replace("\r\n", "\n")
	var tell := src.get_slice("if (burn < 0.0) {", 1).get_slice("} else {\n\t\t\tvec2 best", 0)
	check(tell.contains("stroke(at_file + near"), "it is told in strokes")
	for solid: String in ["thorn(", "EARTH", "best"]:
		check(not tell.contains(solid), "no %s in it" % solid)
	check(src.contains("return (i + 0.55 * chance(mod(i, n) + 9.0)) / n * TAU;"), "at no even spacing")
	check(src.count("point(i") >= 2 and src.get_slice("\nvec2 thorn(", 1).contains("angle - point(i, n)"), "and the glass flies between them")
	# They keep clear of the eye, which is the body's own tell.
	check(EvilHeart.BODY_ROUND >= 31.0, "and they end outside the crystal")


## Pass 883 (design bible 12.308): strokes that pointed out "look like an explosion". The warning draws
## breath: its strokes bend and narrow toward the eye, and the inner ones are drawn to it as the tell runs.
func test_the_bursts_warning_draws_in_and_only_the_burst_flies_out() -> void:
	var src := FileAccess.get_file_as_string("res://shaders/crystal_blast.gdshader").replace("\r\n", "\n")
	var file := src.get_slice("\nfloat stroke(", 1).get_slice("\n}", 0)
	check(file.contains("pow(t, 0.7) * smoothstep(0.0, 0.12, 1.0 - t)"), "each stroke is widest at its outer end and comes to a point inward")
	check(file.contains("float drawn = (HELD_FROM - GAP - DRAWN) * (1.0 - k)"), "the inner ones reach what bursts as the tell ends")
	var tell := src.get_slice("if (burn < 0.0) {", 1).get_slice("} else {\n\t\t\tvec2 best", 0)
	check(tell.contains("float bent = angle - SWIRL * (1.0 - (r - body) / (radius - body));"), "every one bends the one way on its way in")
	var swirl := src.get_slice("const float SWIRL = ", 1).get_slice(";", 0).to_float()
	check(swirl >= 0.35 and swirl <= 0.9, "enough to see, and not enough to close into a ring (%.2f)" % swirl)
	var thorn := src.get_slice("\nvec2 thorn(", 1).get_slice("\n}", 0)
	check(thorn.contains("pow(1.0 - t, 1.15)"), "the burst's glass comes to its points outward")


## Pass 867 (design bible 12.292): the grade could not tell the burst's warning from the burst, both pale
## glass. The warning is gold and empty, and only the burst is glass and light.
func test_the_bursts_warning_shares_no_color_with_the_burst() -> void:
	var src := FileAccess.get_file_as_string("res://shaders/crystal_blast.gdshader").replace("\r\n", "\n")
	var tell := src.get_slice("if (burn < 0.0) {", 1).get_slice("\n\t\t} else {", 0)
	var fire := src.get_slice("if (burn < 0.0) {", 1).get_slice("\n\t\t} else {", 1)
	var golds := {"WAITING": TellMark.GOLD_WAITING, "GOLD": TellMark.GOLD, "GOLD_HOT": TellMark.GOLD_HOT}
	for tone: String in golds:
		var at := src.get_slice("const vec3 %s = vec3(" % tone, 1).get_slice(")", 0).split_floats(", ")
		var gold: Color = golds[tone]
		check(at.size() == 3 and Color(at[0], at[1], at[2]).is_equal_approx(gold), "%s is the tell's own (%s)" % [tone, at])
	for tone: String in ["NIGHT", "MID", "PALE", "BRIGHT", " HOT"]:
		check(not tell.contains(tone), "no%s glass in the warning" % tone)
	for tone: String in ["GOLD", "WAITING", "SEAM"]:
		check(not fire.contains(tone), "no %s in the burst" % tone)
	# Empty: a low dark, and no light in it but the strokes.
	var shade := src.get_slice("const float SHADE = ", 1).get_slice(";", 0).to_float()
	check(shade > 0.2 and shade <= 0.6 and tell.contains("lay(c, SEAM.rgb, SHADE);"), "the room is seen through it, darker (%.2f)" % shade)


func test_a_seed_wears_the_same_shell_and_takes_it_along() -> void:
	var s := await _world()
	var w: World = s[0]
	var h: EvilHeart = s[1]
	await _hold(w, h)
	await _put(w, Vector2(200.0, 336))
	var seed := MeteorSeed.new()
	w.room.add_child(seed)
	seed.global_position = Vector2(600.0, 300.0)
	await frames(2)
	var bs := _blasts(seed)
	if not check(bs.size() == 1, "a seed has its shell from the first"):
		return
	var b: CrystalBlast = bs[0]
	check(b.radius == MeteorSeed.RADIUS and b.tell == MeteorSeed.TELL, "as wide as its burst, and as long in coming")
	TimeStop.start()
	var t := b.tell_fraction()
	await frames(10)
	check(b.tell_fraction() == t, "the Stillstone holds it")
	TimeStop.reset()
	seed.take_hit(5, Vector2(1, 0))
	await frames(2)
	check(not is_instance_valid(b), "a cracked seed's shell goes with it")


func test_a_freed_light_opens_its_bud_and_stands_back_from_a_blow() -> void:
	var s := await _world()
	var w: World = s[0]
	var h: EvilHeart = s[1]
	await _hold(w, h)
	await _put(w, Vector2(100.0, 336))
	check(h.lights.size() == 3 and h.lights[0].which != h.lights[1].which and h.lights[1].which != h.lights[2].which, "three buds, no two alike")
	var l: HeartLight = h.lights[1]
	var mat := l._light.material as ShaderMaterial
	check(not l._light.visible, "a shut bud gives no light")
	l.light()
	await frames(50)
	check(l._light.visible and is_equal_approx(mat.get_shader_parameter("open"), 1.0), "a freed one has poured down")
	check_near(l.global_position.y + HeartLight.MOUTH.y + float(mat.get_shader_parameter("drop")), h.floor_y(), 0.5, "to the floor")
	check(is_zero_approx(mat.get_shader_parameter("hush")), "at its full light while nothing is coming")
	h.phase = 2
	h.gather()
	await frames(15)
	check(is_equal_approx(mat.get_shader_parameter("hush"), 1.0), "it stands back while a blow is on its way")
	await _hold(w, h)
	await frames(15)
	check(is_zero_approx(mat.get_shader_parameter("hush")), "and comes up again after")
	h.phase = 1


func test_the_hearts_light_is_painted_on_the_sprites_grain() -> void:
	var rx := RegEx.create_from_string("const vec3 \\w+ = vec3\\(([\\d.]+), ([\\d.]+), ([\\d.]+)\\)")
	var brightest := {}
	for path: String in ["res://shaders/crystal_blast.gdshader", "res://shaders/spring_fall.gdshader"]:
		var src := FileAccess.get_file_as_string(path)
		check(src.contains("const float ART = %.1f;" % TellStuff.ART), "%s is on the sprites' grain" % path)
		var top := 0.0
		for m in rx.search_all(src):
			var tone := Color(m.get_string(1).to_float(), m.get_string(2).to_float(), m.get_string(3).to_float())
			if [TellMark.GOLD_WAITING, TellMark.GOLD, TellMark.GOLD_HOT].any(func(g: Color) -> bool: return g.is_equal_approx(tone)):
				continue  # the warning's (passes 867 and 874)
			check(EvilCore.LENS.any(func(l: Color) -> bool: return l.to_html(false) == tone.to_html(false)), "#%s is a tone of the lens" % tone.to_html(false))
			top = maxf(top, tone.get_luminance())
		brightest[path] = top
	check(brightest["res://shaders/spring_fall.gdshader"] < brightest["res://shaders/crystal_blast.gdshader"], "a light that harms nobody is never as bright as a blow")
	for path: String in ["res://scripts/bosses/heart_light.gd", "res://scripts/enemies/meteor_seed.gd", "res://scripts/enemies/crystal_spike.gd", "res://scripts/fx/crystal_blast.gd"]:
		var code := FileAccess.get_file_as_string(path)
		check(not code.contains("draw_circle(") and not code.contains("draw_arc(") and not code.contains("draw_line("), "%s draws no disc, ring or line" % path)
	check(not FileAccess.get_file_as_string("res://scripts/bosses/everbloom_heart.gd").contains("draw_arc("), "nor does the heart draw a ring")


func test_a_spike_is_drawn_no_bigger_than_it_stabs() -> void:
	var room := await _world()
	var w: World = room[0]
	for x: float in [100.0, 217.0, 480.0, 733.0]:
		var sp := CrystalSpike.new()
		w.room.add_child(sp)
		sp.global_position = Vector2(x, 336.0)
		sp._t = CrystalSpike.WARN + CrystalSpike.UP * 0.5
		var box := Rect2()
		for c: Array in sp.cells():
			box = c[0] if box.size == Vector2.ZERO else box.merge(c[0])
		check(box.position.x >= -CrystalSpike.WIDTH * 0.5 - 1.0 and box.end.x <= CrystalSpike.WIDTH * 0.5 + 1.0, "at x %d it is as wide as it stabs (%s)" % [x, box])
		check_near(-box.position.y, CrystalSpike.HEIGHT, 1.0, "and as tall")
		sp.free()
