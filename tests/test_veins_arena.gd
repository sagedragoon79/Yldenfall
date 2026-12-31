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
## close on the line now (`CoreBeam.edge`). Pass 736, the second round: the band those edges
## draw hangs in the air, so it said nothing about how far along his own ledge the burn lies,
## and the one line that needs saying so is the shallow one along the top ledge. The stretch of
## ground a standing body is burned on is marked from the tell's first frame now
## (`CoreBeam.ground_mark`), measured at a body's middle and growing as the line flattens.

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


## Fires one volley at the hero where he stands and returns the one beam it drew, held on the
## tell's first frame. `pair` fires the second phase's fanned pair instead.
func _one_beam(w: World, c: EvilCore, cell: Vector2i, pair := false) -> Array:
	await _hold(w, c)
	await _put(w, cell)
	await frames(20)
	c._volleys = 1 if pair else 0
	c._fire()
	await frames(2)
	return _beams(w)


## Every guardian's blow since pass 726 marks what it reaches on the ground from the tell's
## first frame. The beam marks the stretch of the hero's own surface a standing body burns on,
## measured at a body's middle (the height the lance burns him at), and what is marked is what
## burns: a body standing on the mark's edge is burned and one a pixel outside is spared.
func test_the_beam_marks_the_ground_a_standing_body_burns_on() -> void:
	var s := await _world()
	var w: World = s[0]
	var c: EvilCore = s[1]
	var p := w.player
	await _hold(w, c)
	check(_beams(w).size() == 0, "while it watches there is nothing to mark")
	for ph: int in [1, 2]:
		c.phase = ph
		# The lowest ledge, two middle ones, the one under the core and the top one beside it.
		for li: int in [0, 9, 16, 17, 18]:
			var l: Array = LEDGES[li]
			var cell := Vector2i((l[0] + l[1]) / 2, l[2])
			var where := "phase %d, the ledge at row %d" % [ph, l[2]]
			var bs := await _one_beam(w, c, cell, false)
			check(bs.size() == 1, "%s: one beam is drawn" % where)
			if bs.size() != 1:
				continue
			var b: CoreBeam = bs[0]
			var m: Rect2 = b.mark
			var ctr := p.body_rect().get_center()
			check(m.size.x > 0.0, "%s: the mark is up on the tell's first frame (%.0f px)" % [where, m.size.x])
			check(absf(m.position.y + 3.0 - p.global_position.y) < 0.01, "%s: it lies on the ground he stands on" % where)
			check(m.position.x <= ctr.x and m.end.x >= ctr.x, "%s: and covers where he stands (%.0f in %.0f-%.0f)" % [where, ctr.x, m.position.x, m.end.x])
			check(m.position.x >= l[0] * 16.0 - 0.5 and m.end.x <= l[1] * 16.0 + 16.5, "%s: clipped to the ledge (%.0f-%.0f in %.0f-%.0f)" % [where, m.position.x, m.end.x, l[0] * 16.0, l[1] * 16.0 + 16.0])
			# What is marked is what burns, at either end of it.
			for case: Array in [[m.position.x + 1.0, true], [m.position.x - 3.0, false], [m.end.x - 1.0, true], [m.end.x + 3.0, false]]:
				var x: float = case[0]
				_still(p)
				p.teleport(Vector2(x + (p.global_position.x - ctr.x), p.global_position.y))
				var hp := p.hp
				for f in 70:
					_still(p)
					await frames(1)
				check((p.hp < hp) == bool(case[1]), "%s: a body standing at %.0f, %s, is %s" % [where, x, "a pixel onto the mark" if case[1] else "three px outside it", "burned" if case[1] else "spared"])
				p.hp = HP
				await _hold(w, c)
				bs = await _one_beam(w, c, cell, false)
				if bs.size() != 1:
					break
				b = bs[0]
	await _hold(w, c)


## The mark does not follow him: it is where the lance was aimed, as the drive of pass 735 and
## the leap of pass 732 are. And the shallower the line, the longer the stretch it burns, so on
## the top ledge beside the core, where the line lies almost flat along the ledge, the mark
## runs three times as far as it does under a steep line: a step along it will not leave it.
func test_the_mark_holds_where_it_was_aimed_and_grows_as_the_line_flattens() -> void:
	var s := await _world()
	var w: World = s[0]
	var c: EvilCore = s[1]
	var p := w.player
	await _hold(w, c)
	var steep := 0.0
	var flat := 0.0
	for li: int in [9, 18]:
		var l: Array = LEDGES[li]
		var cell := Vector2i((l[0] + l[1]) / 2, l[2])
		var bs := await _one_beam(w, c, cell, false)
		check(bs.size() == 1, "a beam is drawn at row %d" % l[2])
		if bs.size() != 1:
			continue
		var b: CoreBeam = bs[0]
		var was: Rect2 = b.mark
		var ang := rad_to_deg(asin(absf(b.direction.y)))
		if li == 9:
			steep = was.size.x
			check(ang > 70.0, "the line onto the ledge at row %d is steep (%.0f degrees)" % [l[2], ang])
		else:
			flat = was.size.x
			check(ang < 30.0, "the line onto the top ledge lies almost flat (%.0f degrees)" % ang)
		# He walks the length of the tell; the mark stays where it was drawn.
		for f in 24:
			p.input.move_x = -1
			await frames(1)
		_still(p)
		check(b.mark == was, "and the mark at row %d holds where it was aimed while he walks off it" % l[2])
		await _hold(w, c)
	check(steep > 0.0 and absf(steep - 2.0 * CoreBeam.REACH) <= 3.0, "under a steep line the mark is the burn's own width (%.0f px for %.0f)" % [steep, 2.0 * CoreBeam.REACH])
	check(flat >= steep * 3.0, "along the top ledge it runs %.0f px, %.1f times as far" % [flat, flat / maxf(1.0, steep)])
	check(flat <= 2.0 * CoreBeam.MARK_MAX, "and is capped at MARK_MAX either way")


## The pair of the second phase fans to either side of him, so neither mark covers the ground
## he stands on: the gap between them is where he is. On a narrow ledge the pair lands off it
## altogether and there is nothing to mark, which is the truth (nothing of the pair reaches a
## hero who stands); on the wide top ledge the stretch it burns is marked beside him.
func test_the_fanned_pair_marks_beside_him_and_never_where_he_stands() -> void:
	var s := await _world()
	var w: World = s[0]
	var c: EvilCore = s[1]
	var p := w.player
	c.phase = 2
	var marked := 0
	for li: int in [4, 9, 14, 17, 18]:
		var l: Array = LEDGES[li]
		var cell := Vector2i((l[0] + l[1]) / 2, l[2])
		var bs := await _one_beam(w, c, cell, true)
		check(bs.size() == 2, "two beams at row %d (%d)" % [l[2], bs.size()])
		if bs.size() != 2:
			continue
		var ctr := p.body_rect().get_center()
		for b: CoreBeam in bs:
			var m: Rect2 = b.mark
			if m.size.x <= 0.0:
				continue
			marked += 1
			check(m.end.x < ctr.x or m.position.x > ctr.x, "row %d: a fanned mark (%.0f-%.0f) lies beside where he stands (%.0f), never on it" % [l[2], m.position.x, m.end.x, ctr.x])
			check(absf(m.position.y + 3.0 - p.global_position.y) < 0.01, "row %d: and on the ground he stands on" % l[2])
		await _hold(w, c)
	check(marked > 0, "the pair marks the ground where there is ground under it (%d of 10)" % marked)
	await _hold(w, c)


## The lance ends on the first rock past the hero it is aimed at, and burns nobody beyond it
## (pass 852, bible 12.277). It ran on through the solid wall before. Rock between the eye and
## him doesn't stop it: what is painted is what burns.
func test_the_beam_ends_on_the_rock_it_lands_on() -> void:
	var s := await _world()
	var w: World = s[0]
	var c: EvilCore = s[1]
	var p := w.player
	for li: int in [0, 9, 17, 18]:
		var l: Array = LEDGES[li]
		var bs := await _one_beam(w, c, Vector2i((l[0] + l[1]) / 2, l[2]), false)
		check(bs.size() == 1, "a beam is drawn at row %d" % l[2])
		if bs.size() != 1:
			continue
		var b: CoreBeam = bs[0]
		var aimed := (p.body_rect().get_center() - b.global_position).dot(b.direction)
		check(b.lands and b.run < CoreBeam.LENGTH, "row %d: it lands on rock (%.0f px)" % [l[2], b.run])
		check(w.room.is_solid_at(b.global_position + b.direction * b.run), "row %d: its end is rock" % l[2])
		check(b.run > aimed + CoreBeam.REACH, "row %d: past the hero it is aimed at (%.0f, he is at %.0f)" % [l[2], b.run, aimed])
		var through := 0
		var at := aimed
		while at < b.run - CoreBeam.RUN_STEP:
			if w.room.is_solid_at(b.global_position + b.direction * at):
				through += 1
			at += CoreBeam.RUN_STEP
		check(through == 0, "row %d: and it crosses no rock on the way there (%d)" % [l[2], through])
		check(b.distance_to(b.global_position + b.direction * (b.run - 4.0)) < 0.01, "row %d: it burns up to the rock" % l[2])
		check(b.distance_to(b.global_position + b.direction * (b.run + CoreBeam.REACH + 4.0)) > CoreBeam.REACH, "row %d: and nobody inside it" % l[2])
		# A beam from inside the rock, aimed back at him, still reaches him.
		var from := b.global_position + b.direction * (b.run + 8.0)
		b.global_position = from
		b.direction = (p.body_rect().get_center() - from).normalized()
		check(w.room.is_solid_at(from) and b.measured_run() >= (p.body_rect().get_center() - from).length() - 1.0, "row %d: rock before him is no cover" % l[2])
		await _hold(w, c)


## Its light is painted by the shader in the core's own lens tones, on the sprites' grain, and
## is told the numbers that burn: no line of it is drawn in code.
func test_the_beams_light_is_the_lens_own_and_told_what_burns() -> void:
	var src := FileAccess.get_file_as_string("res://shaders/core_beam.gdshader")
	var tones := 0
	var rx := RegEx.create_from_string("const vec3 \\w+ = vec3\\(([\\d.]+), ([\\d.]+), ([\\d.]+)\\)")
	for m in rx.search_all(src):
		var tone := Color(m.get_string(1).to_float(), m.get_string(2).to_float(), m.get_string(3).to_float())
		tones += 1
		check(EvilCore.LENS.any(func(l: Color) -> bool: return l.to_html(false) == tone.to_html(false)), "#%s is a tone of the lens" % tone.to_html(false))
	check(tones == 5, "five tones (%d)" % tones)
	check(src.contains("const float ART = %.1f;" % TellStuff.ART), "on the sprites' grain")
	var code := FileAccess.get_file_as_string("res://scripts/bosses/core_beam.gd")
	check(not code.contains("draw_line("), "no line of it is drawn in code")
	var s := await _world()
	var w: World = s[0]
	var c: EvilCore = s[1]
	var bs := await _one_beam(w, c, Vector2i(31, 12), false)
	check(bs.size() == 1, "a beam is drawn")
	if bs.size() != 1:
		return
	var b: CoreBeam = bs[0]
	b._tell_light()
	var mat := b._light.material as ShaderMaterial
	check(mat.get_shader_parameter("burn") < 0.0, "a tell is painted as a tell")
	check(is_equal_approx(mat.get_shader_parameter("edge"), b.edge(b._t)), "its threads stand where the edges do")
	check(is_equal_approx(mat.get_shader_parameter("run"), b.run), "it is painted as far as it burns")
	check(is_equal_approx(mat.get_shader_parameter("reach"), CoreBeam.REACH) and is_equal_approx(mat.get_shader_parameter("half_width"), CoreBeam.WIDTH * 0.5), "and as wide")
	b._t = b.tell + CoreBeam.FIRE * 0.5
	b._tell_light()
	check(absf(float(mat.get_shader_parameter("burn")) - 0.5) < 0.05, "and a lance as a lance")
	await _hold(w, c)
