extends TestSuite
## Skyrend's Roost on the new movement (pass 713, design bible 6.16 and 8.6). A scripted hero
## with what the critical path gives by the Roost (the Climbing Glove, the Rune Dagger, the
## Delver's Pick, the Featherstep Boots, the Deluge, the Elven Stride, Emberfall and the
## Tempest Lance) plays, with the real controller in the real sealed arena, each thing the
## fight asks of him: the dive stepped out from under or strided through, the three conduits
## woken in one turn of the islands inside the storm's drain, the grounded bird cut until it
## rises, and in phase 3 the gale ridden to its head. The islands and the gale held. Three
## things did not. Circling, the roc's body swept through a hero standing by the middle
## conduit, the only place that conduit is woken from: its path was set over the old 40 px
## hero and the 54 px one stood up into it. It flies clear of him now. A grounded bird cut
## until it rose charged its touch on the frame it left the floor, and a bird strided through
## charged it again as it climbed away: neither costs anything now. And the dive stooped
## from wherever it happened to be circling: from far to one side its line lay so flat along
## the floor that a step either way was caught, and only a stride answered. Now it comes
## over him first, and stoops from no further than 140 px to one side.

const HP := 9999
const FLOOR_Y := 416.0

func _until(cond: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await frames(1)
	return cond.call()

func _world() -> Array:
	var w := make_world({}, "spires/roost")
	await frames(3)
	var p := w.player
	p.max_hp = HP
	p.hp = HP
	for k: String in p.abilities:
		p.abilities[k] = k in ["glove", "rune_dagger", "delvers_pick", "boots", "torrent", "stride", "fire", "thunder"]
	p.equipped_spell = "thunder"
	p.max_mp = 9999.0
	p.mp = 9999.0
	# Col 16: open floor, with no island over it (pass 748 - under one the roc throws).
	p.teleport(cell_feet(16, 25))
	var b: Skyrend = null
	for i in 60:
		await frames(1)
		b = runner.get_tree().get_first_node_in_group("boss") as Skyrend
		if b != null:
			break
	await _until(func() -> bool: return b.state == "circle", 300)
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

func _conduits(w: World) -> Array:
	var out := []
	for c in w.room.get_children():
		if c is Conduit:
			out.append(c)
	return out

func _place(b: Skyrend, p: Player, at: Vector2, bird: Vector2, phase := 1) -> void:
	b.set_state("dormant")
	b.contact_damage = 0
	b.phase = phase
	b.hp = Skyrend.MAX_HP
	b._storm = 999.0
	b.global_position = Vector2(480, 100)
	p.teleport(at)
	_still(p)
	await frames(12)
	await _until(func() -> bool: return not p.invulnerable, 120)
	p.hp = HP
	b.global_position = bird

func _act(p: Player, mode: String, dir: int) -> void:
	match mode:
		"away": p.input.move_x = -dir
		"toward": p.input.move_x = dir
		"jump":
			p.input.jump_pressed = true
			p.input.jump_held = true
		"dash_away":
			p.input.move_x = -dir
			p.input.dash_pressed = true
		"dash_toward":
			p.input.move_x = dir
			p.input.dash_pressed = true
	await frames(1)
	p.input.jump_pressed = false
	p.input.dash_pressed = false


## Makes it choose the dive now. Returns the frames it spent coming over before the tell.
func _dive(b: Skyrend) -> int:
	b.set_state("circle")
	b._last = "volley"
	b._last_move = "volley"
	b._choose()
	var seek := 0
	while b.state == "dive_seek" and seek < 300:
		await frames(1)
		seek += 1
	return seek


## The dive. From further than DIVE_REACH to one side it comes over him first, then rises,
## screaming, and keeps over him as he runs. Where he stands as the tell ends is where it
## stoops, half a second later: a step either way begun by then, or a stride, is out from
## under it, from wherever it began. And it costs nothing to touch as it climbs away.
func test_the_dive_comes_over_and_a_step_either_way_is_out_from_under_it() -> void:
	var s := await _world()
	var w: World = s[0]
	var b: Skyrend = s[1]
	var p := w.player
	var reacts := [0, 15, 30, 38]
	var starts := [0.0, 120.0, 300.0, -420.0]
	# Col 40: open floor. Under an island the roc throws instead of stooping (pass 748).
	var stand := 640.0
	var widest := 0.0
	for mode: String in ["away", "toward", "dash_away", "dash_toward"]:
		var clear := 0
		for dx: float in starts:
			for react: int in reacts:
				await _place(b, p, Vector2(stand, FLOOR_Y), Vector2(stand + dx, 166))
				await _dive(b)
				await frames(react)
				await _act(p, mode, 1 if dx >= 0.0 else -1)
				await _until(func() -> bool: return b.state == "dive", 200)
				widest = maxf(widest, absf(b.global_position.x - p.global_position.x))
				await _until(func() -> bool: return b.state == "circle", 200)
				clear += 1 if p.hp == HP else 0
				_still(p)
		var what: String = {"away": "a step away from it", "toward": "a step in under it", "dash_away": "a stride away", "dash_toward": "a stride in under it"}[mode]
		check(clear == 16, "%s, begun 0 to %.2f s into the tell with the roc 0 to 420 px off, leaves the dive and the climb behind (%d of 16)" % [what, reacts[3] / 60.0, clear])
	check(widest <= Skyrend.DIVE_REACH + 40.0, "it never stoops from further to one side than a stride can leave it (%.0f px; %.0f and a stride's lead)" % [widest, Skyrend.DIVE_REACH])
	# It comes over first, and the tell starts only when it is there.
	await _place(b, p, Vector2(stand, FLOOR_Y), Vector2(stand + 300.0, 166))
	var seek := await _dive(b)
	check(seek >= 20 and b.state == "dive_tell" and absf(b.global_position.x - stand) <= Skyrend.DIVE_REACH + 4.0,
		"from 300 px off it comes over him for %.2f s before it fixes on him (%s, %.0f px off)" % [seek / 60.0, b.state, absf(b.global_position.x - stand)])
	var tell_frames := 0
	while b.state == "dive_tell" and tell_frames < 200:
		await frames(1)
		tell_frames += 1
	check(tell_frames / 60.0 >= Enemy.MIN_TELEGRAPH and tell_frames <= 41, "then the tell is its own %.2f s, no longer for the journey (%d frames)" % [Skyrend.DIVE_TELL, tell_frames])
	await _until(func() -> bool: return b.state == "climb", 200)
	check(p.hp < HP, "standing still, he is struck (lost %d)" % (HP - p.hp))
	await frames(1)
	check(b.contact_damage == 0 and b.harmless_to_touch(), "climbing away it costs nothing to touch")
	await _until(func() -> bool: return b.state == "circle", 200)
	await frames(2)
	check(b.contact_damage == Skyrend.TOUCH_DAMAGE, "and circling again it costs %d (%d)" % [Skyrend.TOUCH_DAMAGE, b.contact_damage])
	# Too late: a step begun well into the stoop.
	await _place(b, p, Vector2(stand, FLOOR_Y), Vector2(stand + 120.0, 166))
	await _dive(b)
	await _until(func() -> bool: return b.state == "dive" and b.state_time >= 0.3, 200)
	await _act(p, "away", 1)
	await _until(func() -> bool: return b.state == "circle", 200)
	check(p.hp < HP, "a step begun 0.3 s into the stoop is too late (lost %d)" % (HP - p.hp))
	_still(p)


## Grounded, it is cut from any distance until it rises, and rising it costs nothing.
func test_the_grounded_roc_costs_nothing_to_touch_until_it_is_back_in_the_sky() -> void:
	var s := await _world()
	var w: World = s[0]
	var b: Skyrend = s[1]
	var p := w.player
	for stop: float in [50.0, 30.0, 6.0]:
		await _place(b, p, Vector2(300, FLOOR_Y), Vector2(480, 166))
		b.set_state("circle")
		b.state_time = 0.0
		for c: Conduit in _conduits(w):
			c.power()
		await _until(func() -> bool: return b.grounded(), 120)
		var hp0 := b.hp
		var hits := 0
		var last := b.hp
		var fr := 0
		while b.state in ["grounded", "rise"] and fr < 600:
			var dx := b.global_position.x - p.global_position.x
			var toward := int(signf(dx)) if absf(dx) > 1.0 else p.facing
			if absf(dx) > stop:
				p.input.move_x = toward
				p.input.attack_pressed = false
			else:
				p.input.move_x = toward if p.facing != toward else 0
				p.input.attack_pressed = fr % 2 == 0
			await frames(1)
			fr += 1
			if b.hp < last:
				hits += 1
				last = b.hp
		_still(p)
		check(p.hp == HP, "running in to %d px of the grounded roc and cutting until it is back in the sky costs nothing (lost %d)" % [stop, HP - p.hp])
		check(hits >= 10 and hp0 - b.hp >= 100, "and he lands ten cuts or more in full (%d cuts, %d of %d)" % [hits, hp0 - b.hp, Skyrend.MAX_HP])
		check(b.state == "circle", "it is circling again (%s)" % b.state)
		await frames(2)
		check(b.contact_damage == Skyrend.TOUCH_DAMAGE, "and costs %d to touch (%d)" % [Skyrend.TOUCH_DAMAGE, b.contact_damage])


## The middle conduit is woken only from the top of the middle island. A hero standing
## there is under the roc's figure of eight, and it passes clear over his head.
func test_it_circles_clear_over_a_hero_on_the_middle_island() -> void:
	var s := await _world()
	var w: World = s[0]
	var b: Skyrend = s[1]
	var p := w.player
	var mid: Conduit = null
	for c: Conduit in _conduits(w):
		if mid == null or c.global_position.y < mid.global_position.y:
			mid = c
	await _place(b, p, mid.global_position + Vector2(12, 0), Vector2(480, 166))
	await frames(5)
	check(p.is_on_floor() and absf(p.global_position.y - mid.global_position.y) < 2.0, "he stands by the middle conduit (%s)" % p.global_position)
	b.set_state("circle")
	var clear := 9999.0
	var over := 0
	for i in 600:
		b.state_time = 0.0
		await frames(1)
		if absf(b.global_position.x - p.global_position.x) < 48.0:
			over += 1
			clear = minf(clear, p.body_rect().position.y - b.body_rect().end.y)
	check(over >= 20, "one whole figure of eight carries the roc over him (%d frames within 48 px)" % over)
	check(p.hp == HP, "and it costs him nothing (lost %d)" % (HP - p.hp))
	check(clear >= Skyrend.SKY_CLEAR, "its body passes %.0f px over his head or more (%.0f)" % [Skyrend.SKY_CLEAR, clear])
	check(b.contact_damage == Skyrend.TOUCH_DAMAGE, "circling it still costs %d to jump up into (%d)" % [Skyrend.TOUCH_DAMAGE, b.contact_damage])
	# A cast from the island's top wakes it, standing right at the coil and facing either
	# way; from the floor under the island, nothing does.
	b.set_state("dormant")
	for from: Array in [[12.0, -1], [0.0, -1], [0.0, 1], [-6.0, 1], [-40.0, 1]]:
		mid.reset()
		p.teleport(mid.global_position + Vector2(from[0], 0))
		_still(p)
		await frames(3)
		p.input.move_x = from[1]
		await frames(1)
		p.input.move_x = 0
		p.teleport(mid.global_position + Vector2(from[0], 0))
		await frames(1)
		p._cast_cooldown = 0.0
		p.input.spell_pressed = true
		await frames(1)
		p.input.spell_pressed = false
		await frames(10)
		check(mid.powered, "a Tempest Lance cast %d px from the coil, facing %s, wakes it" % [from[0], "east" if from[1] > 0 else "west"])
	mid.reset()
	p.teleport(Vector2(mid.global_position.x - 40.0, FLOOR_Y))
	_still(p)
	await frames(3)
	p.input.move_x = 1
	await frames(1)
	p.input.move_x = 0
	p._cast_cooldown = 0.0
	p.input.spell_pressed = true
	await frames(1)
	p.input.spell_pressed = false
	await frames(45)
	check(not mid.powered, "a cast from the floor under the island passes too far below it")
	for c: Conduit in _conduits(w):
		c.reset()


## Phase 2: a woken conduit drains in DRAIN_TIME unless all three wake together. One turn
## of the islands on the new jump (the left island, a jump and the Boots' second jump to the
## middle, the same again to the right) wakes all three inside it.
func test_one_turn_of_the_islands_wakes_all_three_inside_the_drain() -> void:
	var s := await _world()
	var w: World = s[0]
	var b: Skyrend = s[1]
	var p := w.player
	var cs := _conduits(w)
	await _place(b, p, Vector2(200, 320), Vector2(480, 100), 2)
	check(p.is_on_floor(), "he stands on the left island")
	p.input.move_x = -1
	await frames(2)
	p.input.move_x = 0
	p._cast_cooldown = 0.0
	p.input.spell_pressed = true
	await frames(1)
	p.input.spell_pressed = false
	await _until(func() -> bool: return cs.any(func(c: Conduit) -> bool: return c.powered), 30)
	check(cs.filter(func(c: Conduit) -> bool: return c.powered).size() == 1, "the left conduit wakes, and the drain begins")
	var t := 0
	var jumps := [236.0, 556.0]
	# Past each conduit he turns back and casts at it.
	var casts := [500.0, 820.0]
	var second := false
	var turn := 0
	while t < 480 and not b.all_awake():
		p.input.move_x = 1
		p.input.jump_pressed = false
		p.input.spell_pressed = false
		if turn > 0:
			p.input.move_x = -1
			turn -= 1
			if turn == 0:
				p.input.spell_pressed = true
		elif not casts.is_empty() and p.global_position.x >= casts[0] and p.is_on_floor():
			casts.pop_front()
			p.input.move_x = -1
			turn = 2
		elif not jumps.is_empty() and p.global_position.x >= jumps[0] and p.is_on_floor():
			p.input.jump_pressed = true
			p.input.jump_held = true
			jumps.pop_front()
			second = true
		elif second and not p.is_on_floor() and p.velocity.y > 0.0:
			p.input.jump_pressed = true
			p.input.jump_held = true
			second = false
		await frames(1)
		t += 1
	_still(p)
	check(b.all_awake(), "all three are awake together (%s)" % [cs.map(func(c: Conduit) -> bool: return c.powered)])
	check(t / 60.0 <= Skyrend.DRAIN_TIME - 1.0, "%.1f s after the first, a second or more inside the %.0f s drain" % [t / 60.0, Skyrend.DRAIN_TIME])
	check(p.hp == HP, "and the turn costs him nothing with the roc away (lost %d)" % (HP - p.hp))
	for c: Conduit in cs:
		c.reset()


## Phase 3: the wind carries him over the roc, and he pogos its head for as long as it
## holds the gale.
func test_the_gale_is_ridden_to_its_head_in_either_lane() -> void:
	var s := await _world()
	var w: World = s[0]
	var b: Skyrend = s[1]
	var p := w.player
	for lane_x: float in [0.0, 900.0]:
		var lane := b.gale_point(lane_x)
		await _place(b, p, Vector2(lane.x, FLOOR_Y), Vector2(480, 166), 3)
		b.set_state("circle")
		b._last = "volley"
		b._last_move = "volley"
		b._choose()
		await _until(func() -> bool: return b.holding_gale(), 120)
		var hp0 := b.hp
		var last := b.hp
		var pogos := 0
		var fr := 0
		while b.state == "gale" and fr < 400:
			p.input.down = false
			p.input.attack_pressed = false
			if p.body_rect().end.y < b.body_rect().position.y + 4.0 and p.velocity.y > 0.0 and not p.is_attacking:
				p.input.down = true
				p.input.attack_pressed = true
			await frames(1)
			fr += 1
			if b.hp < last:
				pogos += 1
				last = b.hp
		_still(p)
		check(pogos >= 4, "the lane at %.0f: riding the wind he pogos its head four times or more in one gale (%d, %d dealt)" % [lane.x, pogos, hp0 - b.hp])
		check(p.hp == HP, "and holding the gale it does not touch him (lost %d)" % (HP - p.hp))
		await _until(func() -> bool: return b.state == "circle", 200)




## The stoop's mark (pass 731). Until then nothing on the ground said where the roc would come
## down, and a stoop at a hero on an island went on 50 px into the island's stone. Now, from
## the tell's first frame, a bar as wide as the roc lies on the ground he stands on, under his
## feet, wherever that is: the floor, a landing's planks or an island's top. It holds still
## once the stoop sets, and the roc lands on it exactly and no lower. Standing on it he is
## struck; a step off it as the stoop sets is clear, on an island's top as on the floor. The
## floor under an island is not in this list any more: since pass 748 the storm does not come
## down through the cloud-stone, and a hero standing there is thrown at instead.
func test_the_stoop_is_marked_where_it_lands_and_ends_on_his_ground() -> void:
	var s := await _world()
	var w: World = s[0]
	var b: Skyrend = s[1]
	var p := w.player
	# Where he stands, the ground under him, and the roc's side.
	var spots := [
		[cell_feet(20, 25), FLOOR_Y, "the open floor"],
		[cell_feet(36, 25), FLOOR_Y, "the open floor"],
		[cell_feet(4, 25), FLOOR_Y, "the open floor by the west wall"],
		[cell_feet(40, 25), FLOOR_Y, "the open floor east of the middle"],
		[cell_feet(19, 22), 368.0, "a landing's planks"],
		[cell_feet(10, 19), 320.0, "the west island's top"],
		[cell_feet(29, 16), 272.0, "the middle island's top"],
		[cell_feet(49, 19), 320.0, "the east island's top"],
	]
	for spot: Array in spots:
		for side: float in [-1.0, 1.0]:
			var at: Vector2 = spot[0]
			var ground: float = spot[1]
			var what: String = spot[2]
			await _place(b, p, at, Vector2(at.x + side * 260.0, 120))
			await _dive(b)
			await frames(1)
			var m := b.stoop_mark()
			check(b.state == "dive_tell" and is_equal_approx(m.size.x, b.body_size.x) and is_equal_approx(m.position.y, ground) and m.position.x <= p.global_position.x and m.end.x >= p.global_position.x,
				"on %s (roc to the %s), from the tell's first frame a mark as wide as the roc lies on his ground under his feet (%s, %s)" % [what, "east" if side > 0.0 else "west", m, p.global_position])
			await _until(func() -> bool: return b.state == "dive", 200)
			var set := b.stoop_mark()
			var held := true
			var lowest := -INF
			while b.state == "dive":
				held = held and b.stoop_mark().is_equal_approx(set)
				lowest = maxf(lowest, b.body_rect().end.y)
				await frames(1)
			check(held and absf(lowest - ground) <= 0.5 and absf(b.body_rect().position.x - set.position.x) <= 0.5,
				"on %s it holds through the stoop and the roc lands on it exactly, no lower (lowest %.1f, ground %.0f; lands at %.1f, marked %.1f)" % [what, lowest, ground, b.body_rect().position.x, set.position.x])
			check(p.hp < HP, "on %s, standing on the mark he is struck (lost %d)" % [what, HP - p.hp])
			check(b.stoop_mark().size.x == 0.0, "climbing away, nothing is marked")
			await _until(func() -> bool: return b.state == "circle", 200)
	# A step off the mark either way as the stoop sets, on an island's top and on the floor; a
	# jump under it is struck.
	for spot: Array in [[cell_feet(10, 19), "the west island's top"], [cell_feet(49, 19), "the east island's top"], [cell_feet(29, 16), "the middle island's top"], [cell_feet(20, 25), "the open floor"]]:
		var clear := {"away": 0, "toward": 0, "jump": 0}
		for mode: String in clear:
			for side: float in [-1.0, 1.0]:
				var at: Vector2 = spot[0]
				await _place(b, p, at, Vector2(at.x + side * 260.0, 120))
				await _dive(b)
				await _until(func() -> bool: return b.state == "dive_tell" and b.state_time >= b.tell(Skyrend.DIVE_TELL) - 0.1, 200)
				await _act(p, mode, 1 if b.global_position.x > p.global_position.x else -1)
				await _until(func() -> bool: return b.state == "climb", 200)
				_still(p)
				clear[mode] += 1 if p.hp == HP else 0
				await _until(func() -> bool: return b.state == "circle", 200)
		check(clear["away"] == 2 and clear["toward"] == 2, "on %s, a step off the mark either way begun 0.1 s before the stoop sets is clear (away %d of 2, toward %d of 2)" % [spot[1], clear["away"], clear["toward"]])
		check(clear["jump"] == 0, "on %s, a jump under it is struck (%d of 2 clear)" % [spot[1], clear["jump"]])



## Pass 853 (design bible 12.278). The stoop's wind starts at the talons and falls on the mark,
## exactly as wide as the roc; its claws are scored only in ground that is there; the mark lies
## in the world and does not move with the falling roc; and once it lands the scars cool away.
func test_the_stoops_wind_falls_on_its_mark_and_its_claws_score_the_ground() -> void:
	var s := await _world()
	var w: World = s[0]
	var b: Skyrend = s[1]
	var p := w.player
	var mat := b._wind.material as ShaderMaterial
	# Where he stands, how far east the ground runs inside the mark, and how deep it is scored.
	var spots := [
		[cell_feet(20, 25), INF, Skyrend.CLAW_DEEP, "the open floor"],
		[cell_feet(14, 19), 240.0, Skyrend.CLAW_DEEP, "the west island's east edge"],
		[cell_feet(19, 22), INF, Skyrend.CLAW_SHALLOW, "a landing's planks"],
	]
	for spot: Array in spots:
		var what: String = spot[3]
		await _place(b, p, spot[0], Vector2((spot[0] as Vector2).x + 260.0, 120))
		check(not b._tell_wind().has_area(), "on %s, nothing is painted before the tell" % what)
		await _dive(b)
		await frames(1)
		var first := -1.0
		var on_it := true
		var fits := true
		var falling := false
		var lane_told := true
		while b.state in ["dive_tell", "dive"]:
			var m := b.stoop_mark()
			var box := b._tell_wind()
			if first < 0.0:
				first = mat.get_shader_parameter("k")
			falling = falling or mat.get_shader_parameter("falling") == 1.0
			var knee: Vector2 = mat.get_shader_parameter("knee")
			on_it = on_it and is_equal_approx(knee.x, m.get_center().x) and is_equal_approx(mat.get_shader_parameter("ground"), m.position.y) and is_equal_approx(mat.get_shader_parameter("half_width"), b.body_size.x * 0.5) and (mat.get_shader_parameter("claw") as Vector2).is_equal_approx(b.claws()) and mat.get_shader_parameter("cooling") < 0.0
			var lane := b._lane.material as ShaderMaterial
			for part: String in ["claw", "knee", "ground", "half_width", "k"]:
				lane_told = lane_told and lane.get_shader_parameter(part) == mat.get_shader_parameter(part)
			lane_told = lane_told and lane.get_shader_parameter("gold") == TellMark.gold(mat.get_shader_parameter("k"))
			var west: float = mat.get_shader_parameter("west")
			var east: float = mat.get_shader_parameter("east")
			fits = fits and west >= m.position.x - 1.0 and east <= minf(m.end.x + 1.0, spot[1]) and east > west and box.encloses(Rect2(m.position, Vector2(m.size.x, spot[2])))
			await frames(1)
		check(on_it, "on %s the wind runs from the talons to the mark, as wide as the roc" % what)
		check(fits, "on %s the claws are scored inside the mark and only where there is ground" % what)
		check(is_equal_approx(mat.get_shader_parameter("deep"), spot[2]), "on %s they go %.0f px deep" % [what, spot[2]])
		check(first < 0.2 and falling and mat.get_shader_parameter("k") == 1.0, "on %s it comes up through the tell and is told when the roc stoops (%.2f)" % [what, first])
		check(b._marks.global_position == Vector2.ZERO, "the mark lies in the world, not on the roc")
		check(lane_told, "on %s the lane behind him is told the same way and the tells' gold (12.304)" % what)
		check(b.state == "climb" and b._tell_wind().has_area() and mat.get_shader_parameter("cooling") > 0.5, "on %s, landed, it leaves its scars" % what)
		await frames(int(Skyrend.SCAR_TIME * 60.0) + 4)
		check(not b._tell_wind().has_area(), "on %s they cool away" % what)
		await _until(func() -> bool: return b.state == "circle", 200)


## Pass 748. The three islands roof three pockets of floor, and a hero standing in one was
## reached by nothing the fight is built on except a stoop that came down through the stone:
## its body spent three frames inside the island and took 35 off him through the roof. The
## volley could not reach him at all, since a feather dies on stone, and the storm's bolt
## takes a conduit while he stands low. Now nothing of the storm goes through the elves'
## cloud-stone: the stoop ends on the first stone down its own column, on the roof over him.
## And because the stoop can no longer be played at him there, it throws instead: it comes
## over the open mouth of his shelter, drops down it to the floor, and throws a flat, tight
## fan in along the pocket. Standing still through the whole of that is struck; walking out
## while it drops is clear; facing it with the shield is clear. Planks are not stone - a
## walkway does not stop a storm - so a hero on a landing is stooped at as pass 731 set it.
func test_the_storm_never_comes_down_through_the_cloud_stone() -> void:
	var out := await _world()
	var w: World = out[0]
	var b: Skyrend = out[1]
	var p: Player = w.player
	var room: Room = w.room
	# The pockets are the three islands' own columns and nothing else. Cols 6-14 and 45-53
	# are the side islands, 24-33 the middle one; the planks roof nothing.
	var roofed := ""
	for c in range(1, 59):
		roofed += ("#" if b.sheltered(Vector2(float(c) * 16.0 + 8.0, FLOOR_Y - 16.0)) else ".")
	check(roofed == ".....#########..........##########..........#########.....",
		"the floor is roofed under the three islands and nowhere else: %s" % roofed)
	check(not b.sheltered(Vector2(152, 320.0 - 16.0)),
		"a hero on the west island's own top is not under stone")
	check(not b.sheltered(Vector2(480, 272.0 - 16.0)),
		"a hero on the middle island's own top is not under stone")
	check(b.stone_above(152.0) == 320.0, "the stone over the west pocket is its island's top")
	check(b.stone_above(24.0) == INF, "the lane by the west wall is open sky")

	# 1. The stoop ends on the roof, never through it.
	var spot := Vector2(152, FLOOR_Y)
	await _place(b, p, spot, Vector2(152, 200))
	check(b.stoop_ground(Vector2(152, FLOOR_Y - 16.0)) == 320.0,
		"a stoop down the west pocket's column ends on the island, not the floor under it")
	b.set_state("dive_tell")
	await _until(func() -> bool: return b.state == "dive", 200)
	var in_stone := 0
	var lowest := 0.0
	var before := p.hp
	while b.state == "dive":
		if room.is_solid_at(b.global_position):
			in_stone += 1
		lowest = maxf(lowest, b.global_position.y)
		_still(p)
		await frames(1)
	check(in_stone == 0, "its body never passes inside the island (frames in stone: %d)" % in_stone)
	check(is_equal_approx(lowest, 320.0 - 32.0 - 26.0) or lowest <= 320.0,
		"it comes down no lower than the island's top (lowest y %.0f, stone at 320)" % lowest)
	check(before - p.hp == 0, "and the hero under the roof loses nothing to it (lost %d)" % (before - p.hp))

	# 2. So a sheltered hero is thrown at instead, in every phase.
	for ph in [1, 2, 3]:
		await _place(b, p, spot, Vector2(600, 180), ph)
		b.set_state("circle")
		b._last = "volley"
		b._last_move = "volley"
		b._choose()
		check(b.state == "volley_seek",
			"in phase %d it throws at a hero under the stone, not stoops (%s)" % [ph, b.state])
	check(b._to.x > 240.0 and b._to.x < 320.0,
		"it throws from the open mouth east of the island (x %.0f)" % b._to.x)
	check(is_equal_approx(b._to.y, FLOOR_Y - 26.0 - 2.0),
		"down at the floor he stands on (y %.0f)" % b._to.y)

	# 3. The drop crosses no stone, and standing still through the whole move is struck.
	await _place(b, p, spot, Vector2(600, 180))
	b.set_state("circle")
	b._last = "volley"
	b._last_move = "volley"
	b._choose()
	var crossed := 0
	for i in 400:
		if b.state != "volley_seek":
			break
		if room.is_solid_at(b.global_position):
			crossed += 1
		_still(p)
		await frames(1)
	check(crossed == 0, "its drop crosses no stone (frames in stone: %d)" % crossed)
	check(b.state == "volley_tell", "it arrives and throws its wings wide (%s)" % b.state)
	check(b.global_position.distance_to(b._to) < 1.0, "at the mouth it came for")
	var still_hp := p.hp
	for i in 200:
		_still(p)
		await frames(1)
	var lost_standing := still_hp - p.hp
	check(lost_standing > 0, "a hero who stands still in the pocket is struck (lost %d)" % lost_standing)

	# 4. Walking out while it drops is clear.
	await _place(b, p, spot, Vector2(600, 180))
	b.set_state("circle")
	b._last = "volley"
	b._last_move = "volley"
	b._choose()
	var walk_hp := p.hp
	for i in 400:
		p.input.move_x = -1
		await frames(1)
		if i > 60 and b.state == "circle":
			break
	_still(p)
	check(walk_hp - p.hp == 0,
		"walking out of the pocket from the drop's first frame answers it (lost %d)" % (walk_hp - p.hp))
	check(p.global_position.x < 96.0, "and he is out from under the island (x %.0f)" % p.global_position.x)

	# 5. Facing it with the shield up answers it where there is no room to step.
	await _place(b, p, spot, Vector2(264, FLOOR_Y - 28.0))
	p.has_shield = true
	p.mp = p.max_mp
	b._flat = true
	b.set_state("volley_tell")
	await _until(func() -> bool: return b.state != "volley_tell", 120)
	var guard_hp := p.hp
	for i in 150:
		_still(p)
		p.facing = 1
		p.input.block_pressed = (i % 6) == 0
		p.input.block_held = true
		await frames(1)
	p.input.block_pressed = false
	p.input.block_held = false
	check(guard_hp - p.hp == 0, "parried in the pocket, it costs nothing (lost %d)" % (guard_hp - p.hp))

	# 6. Pass 731 stands: on an island's top the stoop lands on the stone he stands on.
	await _place(b, p, Vector2(152, 320.0), Vector2(152, 200))
	b.set_state("circle")
	b._last = "volley"
	b._last_move = "volley"
	b._choose()
	check(b.state.begins_with("dive"), "a hero on the island's top is stooped at (%s)" % b.state)
	await _until(func() -> bool: return b.state == "dive", 300)
	var mark := b.stoop_mark()
	check(is_equal_approx(mark.position.y, 320.0), "the mark lies on the island's top")
	check(is_equal_approx(mark.size.x, 64.0), "as wide as the roc")
	var top_hp := p.hp
	while b.state == "dive":
		_still(p)
		await frames(1)
	check(is_equal_approx(b.global_position.y, 320.0 - 26.0), "and it lands on the stone, not in it")
	check(top_hp - p.hp > 0, "a hero who stands on the mark is struck (lost %d)" % (top_hp - p.hp))


## Pass 879 (bible 12.304): the way it will come is dark and gold behind the hero, its light in front of
## him is only the blow's, and the rain thins while it aims and comes back after.
func test_the_dive_is_warned_in_gold_behind_him_and_the_rain_thins_for_it() -> void:
	var s := await _world()
	var w: World = s[0]
	var b: Skyrend = s[1]
	var p := w.player
	check(not b._lane.z_as_relative and b._lane.z_index == TellMark.BEHIND and b._lane.z_index < p.z_index, "the lane lies behind him")
	check((b._lane.material as ShaderMaterial).get_shader_parameter("lane_only") == 1.0 and (b._wind.material as ShaderMaterial).get_shader_parameter("lane_only") == null, "one strip is the lane and the other is the wind")
	await _place(b, p, cell_feet(20, 25), Vector2(cell_feet(20, 25).x + 120.0, 120))
	check(is_equal_approx(w.sheet_rain.hushed(), 1.0), "it rains hard before the tell (%.2f)" % w.sheet_rain.hushed())
	await _dive(b)
	await _until(func() -> bool: return b.state == "dive_tell" and b.state_time > SheetRain.HUSH_TIME + 0.05, 120)
	check(b.state == "dive_tell" and is_equal_approx(w.sheet_rain.hushed(), SheetRain.HUSHED), "while it aims the rain thins (%.2f)" % w.sheet_rain.hushed())
	await _until(func() -> bool: return b.state == "climb", 200)
	await frames(5)
	check(b.state == "climb" and is_equal_approx(w.sheet_rain.hushed(), 1.0), "and it is back once it has landed (%.2f)" % w.sheet_rain.hushed())
	var src := FileAccess.get_file_as_string("res://scripts/bosses/skyrend.gd")
	var marks := src.get_slice("\nfunc _draw_marks() -> void:", 1).get_slice("\n\n\n", 0)
	check(marks.contains("TellMark.split_parts(") and marks.contains("TellMark.gold(k)") and not marks.contains("flight("), "its mark is the ground split in gold, with no feathers over it")
