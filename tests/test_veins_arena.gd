extends TestSuite
## The Everbloom's veins in their shaft on the new movement (pass 718, design bible 6.16
## and 8.9). A scripted hero with the practice kit for this door (the Glove, the Rune
## Dagger, the Delver's Pick, the Featherstep Boots, the Deluge, the Elven Stride,
## Emberfall, the Tempest Lance, Wisplight, the Seer's Lens, the Stillstone and the
## Severance) plays, with the real controller in the real sealed shaft, each thing the
## fight asks of him. All of it held: every leg of the climb is jumped on the new jump,
## every vein is cut from the ledge under it and costs nothing to touch, nothing thrown
## cuts one, and a step or a dash leaves the beam's line. What the fight lacked was in
## its tell: a hairline that said neither how wide the lance burns nor when. Two edges
## close on the line now (`CoreBeam.edge`).

const HP := 9999
const KIT := ["glove", "rune_dagger", "delvers_pick", "boots", "torrent", "stride", "fire", "thunder", "wisplight", "seers_lens", "stillstone", "severance"]
## The ledges of the climb, bottom to top: [first column, last column, row].
const LEDGES := [[15, 20, 62], [24, 33, 59], [16, 21, 56], [9, 13, 52], [14, 22, 50], [22, 26, 46], [13, 18, 44], [4, 11, 41], [13, 16, 37], [20, 28, 34], [14, 21, 32], [5, 10, 29], [12, 16, 27], [19, 22, 25], [26, 34, 23], [18, 23, 20], [9, 14, 17], [15, 21, 14], [25, 38, 12]]

func _until(cond: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await frames(1)
	return cond.call()

func _world() -> Array:
	TimeStop.reset()
	var w := make_world({}, "evercrown/veins")
	await frames(3)
	var p := w.player
	p.max_hp = HP
	p.hp = HP
	for k: String in p.abilities:
		p.abilities[k] = k in KIT
	p.teleport(cell_feet(8, 65))
	var c: EvilCore = null
	for i in 60:
		await frames(1)
		c = runner.get_tree().get_first_node_in_group("boss") as EvilCore
		if c != null:
			break
	await _until(func() -> bool: return c.state == "watch", 300)
	return [w, c]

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

func _beams(w: World) -> Array:
	return w.room.get_children().filter(func(n: Node) -> bool: return n is CoreBeam and not n.is_queued_for_deletion())

func _hold(w: World, c: EvilCore) -> void:
	c._volley = 9999.0
	for b in _beams(w):
		b.queue_free()
	await frames(2)

func _put(w: World, cell: Vector2i) -> void:
	var p := w.player
	_still(p)
	p.teleport(cell_feet(cell.x, cell.y - 1))
	await _until(func() -> bool: return p.is_on_floor(), 60)
	await _until(func() -> bool: return not p.invulnerable, 180)
	p.hp = HP


func _veins_by_row(c: EvilCore) -> Dictionary:
	var out := {}
	for v: LightVein in c.veins:
		out[int(v.global_position.y) / 16] = v
	return out


## Fires one volley at the hero where he stands on `cell` and plays 80 frames of it.
## `how` is what he does from `late` frames into the tell: "" nothing, "west" or "east" a
## walk, "dash" a stride east, "jump" a held jump. Returns what it cost him.
func _fired_on(w: World, c: EvilCore, cell: Vector2i, how: String, late: int, pair := false) -> int:
	var p := w.player
	await _hold(w, c)
	await _put(w, cell)
	await frames(40)
	c._volleys = 1 if pair else 0
	c._fire()
	var hp := p.hp
	for f in 80:
		_still(p)
		if how != "" and f >= late:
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
		await frames(1)
	return hp - p.hp


func test_every_leg_of_the_climb_is_jumped_on_the_new_jump() -> void:
	var s := await _world()
	var w: World = s[0]
	var c: EvilCore = s[1]
	var p := w.player
	await _hold(w, c)
	for i in LEDGES.size() - 1:
		var a: Array = LEDGES[i]
		var b: Array = LEDGES[i + 1]
		var ax := clampf((b[0] + b[1]) * 8.0 + 8.0, a[0] * 16.0 + 6.0, a[1] * 16.0 + 10.0)
		var made := false
		for start_off in [0, -24, 24, -48, 48]:
			var sx := clampf(ax + start_off, a[0] * 16.0 + 4.0, a[1] * 16.0 + 12.0)
			_still(p)
			p.teleport(Vector2(sx, a[2] * 16.0))
			await _until(func() -> bool: return p.is_on_floor(), 60)
			var tx := clampf(p.global_position.x, b[0] * 16.0 + 8.0, b[1] * 16.0 + 8.0)
			p.input.jump_pressed = true
			p.input.jump_held = true
			for f in 150:
				var dx := tx - p.global_position.x
				p.input.move_x = 0 if absf(dx) < 3.0 else int(signf(dx))
				await frames(1)
				p.input.jump_pressed = false
				if f > 3 and p.is_on_floor():
					made = absf(p.global_position.y - b[2] * 16.0) < 1.0
					break
			if made:
				break
		check(made, "one jump carries him from the ledge at row %d to the one at row %d" % [a[2], b[2]])


func test_every_vein_is_cut_from_the_ledge_under_it_and_costs_nothing_to_touch() -> void:
	var s := await _world()
	var w: World = s[0]
	var c: EvilCore = s[1]
	var p := w.player
	await _hold(w, c)
	check(c.veins.size() == 6, "six veins (%d)" % c.veins.size())
	for v: LightVein in c.veins:
		var cell := Vector2i(int(v.global_position.x) / 16, int(v.global_position.y) / 16)
		for side: int in [-1, 1]:
			await _put(w, Vector2i(cell.x + side, cell.y + 2))
			check(p.is_on_floor() and absf(p.global_position.y - (cell.y + 2) * 16.0) < 1.0, "a ledge runs two rows under the vein at %s, on side %d" % [cell, side])
			p.input.move_x = -side
			await frames(1)
			p.input.move_x = 0
			await frames(20)
			check(p.hp == HP, "standing against the vein at %s costs nothing (%d)" % [cell, HP - p.hp])
			p.input.attack_pressed = true
			await frames(1)
			p.input.attack_pressed = false
			await frames(25)
			check(v.is_cut, "a standing cut from side %d severs the vein at %s" % [side, cell])
			v.is_cut = false
			v.collision_layer = Player.LAYER_ENEMY


## The veins are cut where they run: no spell and no thrown dagger severs one from along
## its ledge, so the climb cannot be skipped from the floor.
func test_nothing_thrown_cuts_a_vein() -> void:
	var s := await _world()
	var w: World = s[0]
	var c: EvilCore = s[1]
	var p := w.player
	await _hold(w, c)
	p.max_mp = 999
	var v: LightVein = _veins_by_row(c)[57]
	for gap: int in [3, 7]:
		for what: String in ["torrent", "fire", "thunder", "wisplight", "dagger"]:
			await _put(w, Vector2i(32 - gap, 59))
			p.input.move_x = 1
			await frames(1)
			_still(p)
			await frames(30)
			p.mp = 999
			var before := w.room.get_child_count() + p.get_parent().get_child_count()
			if what == "dagger":
				p.input.throw_pressed = true
			else:
				p.equipped_spell = what
				p.input.spell_pressed = true
			var flew := false
			for f in 120:
				await frames(1)
				_still(p)
				flew = flew or p.mp < 999 or w.room.get_child_count() + p.get_parent().get_child_count() > before
			check(flew, "the %s is thrown from %d tiles off" % [what, gap])
			check(not v.is_cut, "and does not cut the vein")
			v.is_cut = false
			v.collision_layer = Player.LAYER_ENEMY


func test_a_step_or_a_dash_leaves_the_line_from_every_ledge() -> void:
	var s := await _world()
	var w: World = s[0]
	var c: EvilCore = s[1]
	# The lowest ledge, a middle one, the one under the core, and the top one beside it.
	for ph: int in [1, 2]:
		c.phase = ph
		var tell := int(round(c.tell() * 60.0))
		for li: int in [0, 9, 17, 18]:
			var l: Array = LEDGES[li]
			var cell := Vector2i((l[0] + l[1]) / 2, l[2])
			var where := "phase %d, the ledge at row %d" % [ph, l[2]]
			check(await _fired_on(w, c, cell, "", 0) > 0, "%s: stood in, the beam costs" % where)
			# A third of the tell is the slowest step that clears the top ledge, where the
			# line lies along the ledge; elsewhere two thirds will do.
			for late: int in [0, tell / 3] + ([] if li == 18 else [tell * 2 / 3]):
				check(await _fired_on(w, c, cell, "west", late) == 0, "%s: a step west %d frames into the tell clears it" % [where, late])
				check(await _fired_on(w, c, cell, "east", late) == 0, "%s: a step east %d frames into the tell clears it" % [where, late])
			for late: int in [0, tell / 2, tell * 4 / 5]:
				check(await _fired_on(w, c, cell, "dash", late) == 0, "%s: a dash %d frames into the tell clears it" % [where, late])
		# Under a steep line a jump straight up stays in it; on the top ledge, where the
		# line lies flat, a jump as the edges close is the late answer.
		check(await _fired_on(w, c, Vector2i(24, 34), "jump", tell / 2) > 0, "phase %d: a jump straight up under a steep line is no answer" % ph)
		check(await _fired_on(w, c, Vector2i(31, 12), "jump", tell * 2 / 3) == 0, "phase %d: on the top ledge a jump two thirds into the tell clears the flat line" % ph)


func test_the_fanned_pair_spares_who_stands_and_burns_who_walks_on() -> void:
	var s := await _world()
	var w: World = s[0]
	var c: EvilCore = s[1]
	c.phase = 2
	for li: int in [4, 9, 14, 17]:
		var l: Array = LEDGES[li]
		var cell := Vector2i((l[0] + l[1]) / 2, l[2])
		check(await _fired_on(w, c, cell, "", 0, true) == 0, "stood between the pair on the ledge at row %d, he is spared" % l[2])
		check(_beams(w).size() == 0, "and the pair is spent")
	for li: int in [4, 9, 14]:
		var l: Array = LEDGES[li]
		check(await _fired_on(w, c, Vector2i((l[0] + l[1]) / 2, l[2]), "east", 0, true) > 0, "walking on from the ledge at row %d, he walks into one" % l[2])


## The tell says how wide the lance burns and when: two edges stand wide of the line as
## it is drawn and close to the lance's half width as it fires, and they tell the truth.
func test_the_tell_closes_on_the_lance() -> void:
	var s := await _world()
	var w: World = s[0]
	var c: EvilCore = s[1]
	var p := w.player
	var b := CoreBeam.new()
	for tell: float in [EvilCore.BEAM_TELL, EvilCore.BEAM_TELL_P2]:
		b.tell = tell
		check(is_equal_approx(b.edge(0.0), CoreBeam.EDGE_OPEN) and CoreBeam.EDGE_OPEN >= 3.0 * CoreBeam.WIDTH * 0.5, "drawn, the edges stand %.0f px to either side" % b.edge(0.0))
		check(is_equal_approx(b.edge(tell), CoreBeam.WIDTH * 0.5), "as it fires they have closed to the lance's half width (%.1f)" % b.edge(tell))
		var last := b.edge(0.0)
		var closing := true
		for i in range(1, 21):
			var e := b.edge(tell * i / 20.0)
			closing = closing and e < last
			last = e
		check(closing, "and they only ever close")
		check(b.edge(tell * 0.5) > (CoreBeam.EDGE_OPEN + CoreBeam.WIDTH * 0.5) * 0.5, "slowly at first, fastest at the end (%.1f at half)" % b.edge(tell * 0.5))
	b.free()
	# A lance straight down beside him: a body just outside the closed edges is spared, one
	# just inside is burned.
	var half := p.body_rect().size.x * 0.5
	for case: Array in [[CoreBeam.WIDTH * 0.5 + half + 2.0, false], [CoreBeam.WIDTH * 0.5 + half - 2.0, true], [-(CoreBeam.WIDTH * 0.5 + half + 2.0), false], [-(CoreBeam.WIDTH * 0.5 + half - 2.0), true]]:
		await _hold(w, c)
		await _put(w, Vector2i(24, 34))
		await frames(20)
		var beam := CoreBeam.new()
		beam.direction = Vector2.DOWN
		beam.tell = EvilCore.BEAM_TELL
		w.room.add_child(beam)
		beam.global_position = Vector2(p.body_rect().get_center().x + float(case[0]), p.global_position.y - 300.0)
		var hp := p.hp
		await frames(70)
		check((p.hp < hp) == bool(case[1]), "a body whose side is %.0f px %s the closed edge is %s" % [2.0, "inside" if case[1] else "outside", "burned" if case[1] else "spared"])
