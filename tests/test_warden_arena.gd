extends TestSuite
## The Drowned Warden's Wellspring on the new movement (pass 716, design bible 6.16 and
## 8.10). A scripted hero with what the critical path gives by then (the Glove, the Rune
## Dagger, the Delver's Pick, the Featherstep Boots, the Deluge, the Elven Stride,
## Emberfall, the Tempest Lance, Wisplight, the Seer's Lens, the Stillstone and the
## Severance; with the dagger in his off hand he has no shield) plays, with the real
## controller in the real sealed room, each thing the fight asks of him. The wave (a jump
## from an island, a dive from the water), the geyser (a step aside) and the undertow (a
## run or a jump away) held. Four things did not, all older than the new jump. The back
## of either ledge was out of reach of everything it had for the first two thirds of its
## life: its wave breaks over the steps and across the ledge now. Hanging open after a
## geyser it cost a touch, and a swimmer's cut passed under its feet: it costs nothing and
## hangs in his reach. And the thrust's aim set with nothing to mark it, 0.14 s before the
## blow in the third phase: it sets 0.25 s before in every phase, along a drawn line.

const HP := 9999
## [clip, frame, a patch of his breast, a patch of his shoulder], in the cell's own pixels.
const BREAST_AND_ARM := [["wade", 0, Vector2(110, 156), Vector2(78, 104)], ["thrust", 0, Vector2(103, 154), Vector2(68, 90)],
	["exposed", 0, Vector2(110, 136), Vector2(72, 98)]]
const KIT := ["glove", "rune_dagger", "delvers_pick", "boots", "torrent", "stride", "fire", "thunder", "wisplight", "seers_lens", "stillstone", "severance"]

func _until(cond: Callable, max_frames: int) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await frames(1)
	return cond.call()

var _last: World = null

func _world() -> Array:
	if _last != null and is_instance_valid(_last):
		_last.free()
		await frames(2)
	TimeStop.reset()
	var w := make_world({}, "sunken/wellspring")
	_last = w
	await frames(3)
	var p := w.player
	p.max_hp = HP
	p.hp = HP
	for k: String in p.abilities:
		p.abilities[k] = k in KIT
	p.teleport(cell_feet(6, 14))
	var b: DrownedWarden = null
	for i in 60:
		await frames(1)
		for c in w.room.get_children():
			if c is DrownedWarden:
				b = c
		if b != null:
			break
	await _until(func() -> bool: return b.state == "wade", 300)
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
	p.input.block_pressed = false
	p.input.block_held = false

func _jump(p: Player) -> void:
	p.input.jump_pressed = true
	p.input.jump_held = true
	await frames(1)
	p.input.jump_pressed = false

## Stands him at `at` for `secs` with the Warden in `phase`. Returns [what it cost him,
## the states the Warden went through].
func _stand(at: Vector2, phase: int, secs: float) -> Array:
	var s := await _world()
	var p: Player = s[0].player
	var b: DrownedWarden = s[1]
	b.phase = phase
	p.teleport(at)
	await frames(5)
	p.hp = HP
	var seen := {}
	for i in int(secs * 60.0):
		_still(p)
		await frames(1)
		seen[b.state] = true
	return [HP - p.hp, seen]


## The back of each ledge, where nothing reached: the wave comes over the steps and
## across it, and the Warden does not stab at a hero its trident cannot reach.
func test_no_ledge_is_out_of_its_reach() -> void:
	for spot: Array in [["the entry ledge", cell_feet(2, 14)], ["the far ledge", cell_feet(57, 14)]]:
		for phase in [1, 2]:
			var r := await _stand(spot[1], phase, 12.0)
			check(int(r[0]) > 0, "standing at the back of %s in phase %d costs him (%d in 12 s)" % [spot[0], phase, r[0]])
			check(not r[1].has("thrust_tell"), "and it does not thrust at a hero out of the trident's reach (%s)" % [r[1].keys()])


## A wave raised by hand, running `dir` from `from_x`, with the Warden asleep.
func _wave(w: World, b: DrownedWarden, from_x: float, dir: float) -> TidalWave:
	var t := TidalWave.new()
	t.dir = dir
	t.lane = Vector2(-400, 1400)
	w.room.add_child(t)
	t.global_position = Vector2(from_x, b.surface_y)
	return t


## He stands at `at`; a wave runs west at him from the pool, and he jumps `lead` frames
## before it arrives (never, under 0). Returns [what it cost, the wave's foot as it passed
## him, whether it was gone by the end].
func _jump_wave(at: Vector2, lead: int) -> Array:
	var s := await _world()
	var p: Player = s[0].player
	var b: DrownedWarden = s[1]
	b.set_state("dormant")
	b.global_position.x = 44 * Room.TILE
	p.teleport(at)
	await frames(5)
	p.hp = HP
	var t := _wave(s[0], b, 30 * Room.TILE, -1.0)
	var jumped := false
	var foot := 0.0
	for i in 260:
		_still(p)
		if is_instance_valid(t):
			var gap := (t.global_position.x - p.global_position.x) / TidalWave.SPEED * 60.0
			if lead >= 0 and not jumped and gap <= lead:
				jumped = true
				p.input.jump_pressed = true
			if absf(gap) < 1.0:
				foot = t.global_position.y
		p.input.jump_held = jumped
		await frames(1)
	_still(p)
	return [HP - p.hp, foot, not is_instance_valid(t)]


func test_the_wave_crosses_the_ledge_and_a_jump_clears_it() -> void:
	var ledge := cell_feet(2, 14)
	var r := await _jump_wave(ledge, -1)
	check(int(r[0]) > 0, "a wave reaches a hero standing at the back of the ledge (%d)" % r[0])
	check_near(float(r[1]), ledge.y, 1.0, "its foot on the ledge's stone as it passes him")
	check(r[2], "and it breaks on the wall behind him")
	for lead in [16, 24, 32]:
		r = await _jump_wave(ledge, lead)
		check(int(r[0]) == 0, "a jump %d frames ahead of it clears it on the ledge (%d)" % [lead, r[0]])
	r = await _jump_wave(cell_feet(11, 17), -1)
	check(int(r[0]) > 0, "it catches him on the step (%d)" % r[0])
	check_near(float(r[1]), cell_feet(11, 17).y, 1.0, "its foot on the step")
	var island := cell_feet(21, 19)
	r = await _jump_wave(island, -1)
	check(int(r[0]) > 0, "and on an island, level with the water (%d)" % r[0])
	check_near(float(r[1]), island.y, 1.0, "where it runs on the surface")
	for lead in [16, 24, 32]:
		r = await _jump_wave(island, lead)
		check(int(r[0]) == 0, "a jump %d frames ahead clears it on the island (%d)" % [lead, r[0]])


## From the water the wave is dived under, begun as the arms go up.
func test_the_wave_is_dived_under_from_its_tell() -> void:
	for dive in [false, true]:
		var s := await _world()
		var p: Player = s[0].player
		var b: DrownedWarden = s[1]
		b.set_state("recover")
		b.global_position.x = 40 * Room.TILE
		p.teleport(Vector2(27 * Room.TILE, b.surface_y + 10.0))
		for i in 120:
			b.state_time = 0.0
			await frames(1)
		p.hp = HP
		b.set_state("wave_tell")
		var passed := false
		for i in 300:
			_still(p)
			p.input.down = dive
			if b.state == "wave":
				b.set_state("dormant")
			await frames(1)
			for c in s[0].room.get_children():
				if c is TidalWave and (c as TidalWave).global_position.x < p.global_position.x - 40.0:
					passed = true
			if passed:
				break
		_still(p)
		check(passed, "the wave runs past him")
		if dive:
			check(p.hp == HP, "a dive begun as its arms go up takes him under the wave (%d)" % (HP - p.hp))
		else:
			check(p.hp < HP, "floating at the surface, the wave takes him (%d)" % (HP - p.hp))


## The thrust at a hero on the east island, from the pool's middle. `act` begins `before`
## seconds ahead of the blow. Returns what it cost him.
func _thrust(phase: int, act: String, before: float) -> int:
	var s := await _world()
	var p: Player = s[0].player
	var b: DrownedWarden = s[1]
	b.phase = phase
	b.global_position.x = 30 * Room.TILE
	p.teleport(cell_feet(37, 19))
	await frames(5)
	p.hp = HP
	p.facing = -1
	b.set_state("thrust_tell")
	await frames(maxi(0, roundi((b.tell(DrownedWarden.THRUST_TELL) - before) * 60.0)))
	for i in 80:
		_still(p)
		match act:
			"jump":
				p.input.jump_pressed = i == 0
				p.input.jump_held = i < 30
			"run":
				p.input.move_x = 1
		await frames(1)
		if b.state == "recover":
			break
	_still(p)
	return HP - p.hp


func test_the_thrusts_aim_sets_a_quarter_second_before_the_blow_in_every_phase() -> void:
	for phase in [1, 2, 3]:
		check(await _thrust(phase, "stand", 0.0) > 0, "phase %d: stood in, the thrust lands" % phase)
		for before in [0.25, 0.15, 0.05]:
			var cost := await _thrust(phase, "jump", before)
			check(cost == 0, "phase %d: a jump %.2f s before the blow, once the line shows, clears it (%d)" % [phase, before, cost])
		check(await _thrust(phase, "jump", 0.4) > 0, "phase %d: a jump before the aim sets is followed up" % phase)
		check(await _thrust(phase, "run", 0.4) == 0, "phase %d: backing out of its reach from the tell's start clears it" % phase)
	# The aim holds from the set to the blow, and the line runs the thrust's whole reach.
	var s := await _world()
	var p: Player = s[0].player
	var b: DrownedWarden = s[1]
	b.phase = 3
	b.global_position.x = 30 * Room.TILE
	p.teleport(cell_feet(37, 19))
	await frames(5)
	b.set_state("thrust_tell")
	check(not b.aim_set(), "the aim follows him as the tell begins")
	await _until(func() -> bool: return b.aim_set(), 60)
	var left := b.tell(DrownedWarden.THRUST_TELL) - b.state_time
	check_near(left, DrownedWarden.AIM_SET, 0.02, "it sets %.2f s before the blow in the third phase" % DrownedWarden.AIM_SET)
	var aim := b.aim
	var line := b.thrust_line()
	check_near((line[1] as Vector2).distance_to(line[0]), DrownedWarden.THRUST_REACH, 0.5, "its line runs as far as the trident reaches")
	p.teleport(cell_feet(37, 14))
	await _until(func() -> bool: return b.state == "thrust", 60)
	check(b.aim == aim, "and the set aim does not follow him after that")


## The geyser at a hero at `at`: he steps aside as the water boils, then goes in to `stop`
## px and cuts while it hangs open. Returns [cuts, what it cost him].
func _geyser(at: Vector2, stop: float) -> Array:
	var s := await _world()
	var p: Player = s[0].player
	var b: DrownedWarden = s[1]
	b.phase = 2
	b.global_position.x = 30 * Room.TILE
	b.set_state("recover")
	p.teleport(at)
	for i in 120:
		b.state_time = 0.0
		await frames(1)
	p.hp = HP
	b.set_state("dive")
	await _until(func() -> bool: return b.state == "geyser_tell", 200)
	var gx := b.global_position.x
	var cuts := 0
	var last := b.hp
	var fr := 0
	while b.state in ["geyser_tell", "geyser", "exposed"] and fr < 400:
		_still(p)
		if b.state != "exposed":
			if absf(p.global_position.x - gx) < 40.0:
				p.input.move_x = 1
		else:
			var dx := b.global_position.x - p.global_position.x
			var toward := int(signf(dx))
			p.input.move_x = toward if (absf(dx) > stop or p.facing != toward) else 0
			p.input.attack_pressed = fr % 2 == 0
		await frames(1)
		fr += 1
		if b.hp < last:
			cuts += 1
			last = b.hp
	_still(p)
	return [cuts, HP - p.hp]


func test_hanging_open_it_costs_nothing_to_touch_and_a_swimmer_cuts_it() -> void:
	var r := await _geyser(cell_feet(21, 19), 4.0)
	check(int(r[0]) >= 4 and int(r[1]) == 0, "from an island: a step aside, then %d cuts right against it, for nothing (%d)" % [r[0], r[1]])
	r = await _geyser(Vector2(27 * Room.TILE, 330), 4.0)
	check(int(r[0]) >= 3 and int(r[1]) == 0, "from the water: a stroke aside, then %d cuts swimming against it, for nothing (%d)" % [r[0], r[1]])
	# Wading, its touch costs; reeling from a parry, it does not.
	var s := await _world()
	var p: Player = s[0].player
	var b: DrownedWarden = s[1]
	b.set_state("recover")
	b.global_position.x = 22 * Room.TILE
	p.teleport(cell_feet(21, 19))
	b.state_time = 0.0
	await frames(20)
	check(p.hp < HP, "on its feet its touch costs him (%d)" % (HP - p.hp))
	await _until(func() -> bool: return not p.invulnerable, 180)
	b.set_state("thrust")
	b.stagger()
	b.global_position.x = 22 * Room.TILE
	p.teleport(cell_feet(21, 19))
	p.hp = HP
	await frames(30)
	check(b.state == "staggered" and p.hp == HP, "reeling, it costs nothing to stand against (%d)" % (HP - p.hp))


## The undertow: stood in, it drags him under the slam; a run from an island or a jump up
## from the step gets him out of it.
func _undertow(at: Vector2, boss_x: float, act: String) -> int:
	var s := await _world()
	var p: Player = s[0].player
	var b: DrownedWarden = s[1]
	b.phase = 3
	b.global_position.x = boss_x
	p.teleport(at)
	await frames(20)
	p.hp = HP
	b.set_state("undertow_tell")
	var fr := 0
	while b.state in ["undertow_tell", "undertow", "slam_tell", "slam"] and fr < 400:
		_still(p)
		if act != "stand":
			p.input.move_x = 1
		if act == "jump":
			p.input.jump_pressed = p.is_on_floor()
			p.input.jump_held = true
		await frames(1)
		fr += 1
	_still(p)
	return HP - p.hp


func test_the_undertow_is_run_from_or_jumped_out_of() -> void:
	var mid := 30.0 * Room.TILE
	check(await _undertow(cell_feet(38, 19), mid, "stand") > 0, "stood in on an island, the undertow and the slam cost him")
	check(await _undertow(cell_feet(38, 19), mid, "run") == 0, "a run away from the island clears them")
	check(await _undertow(Vector2(34 * Room.TILE, 330), mid, "run") == 0, "and so does a swim away")
	check(await _undertow(cell_feet(48, 17), 46.0 * Room.TILE, "jump") == 0, "from the step, a jump up onto the ledge and on clears them")


## The run the wave will take is set as the arms go up and lies on the water until the
## water moves (pass 734): a hero reads which way it comes and which of his stones it
## climbs, instead of learning it when it arrives.
func test_the_waves_run_is_set_and_marked_from_its_tell() -> void:
	var s := await _world()
	var p: Player = s[0].player
	var b: DrownedWarden = s[1]
	b.global_position.x = 30 * Room.TILE
	p.teleport(cell_feet(2, 14))
	await frames(5)
	check(b.wave_run().is_empty(), "nothing is marked while it wades")
	b.set_state("wave_tell")
	await frames(1)
	var run := b.wave_run()
	check(not run.is_empty(), "the run is set on the tell's first frame")
	check(float(run[1]) == -1.0, "it runs the way the hero lies (%.0f)" % run[1])
	check_near(float(run[0]), b.global_position.x - 30.0, 1.0, "its foot starts at the Warden")
	# Its line lies on the stone it climbs, not on the water under it.
	check_near(b.wave_top(cell_feet(21, 19).x), cell_feet(21, 19).y, 0.5, "on the island, level with the water")
	check_near(b.wave_top(cell_feet(11, 17).x), cell_feet(11, 17).y, 0.5, "up onto the step the hero came down")
	check_near(b.wave_top(cell_feet(2, 14).x), cell_feet(2, 14).y, 0.5, "and onto the ledge he stands at the back of")
	check(float(run[2]) <= cell_feet(2, 14).x, "and it runs out past him, to the room's west wall (%.0f)" % run[2])
	check(b.wave_top(29 * Room.TILE + 8.0) == b.surface_y, "under the plank it keeps to the water")
	# Once set it does not follow him: he crosses to the east and the wave still runs west.
	p.teleport(cell_feet(37, 19))
	await frames(2)
	check(float(b.wave_run()[1]) == -1.0, "the set run does not follow him across the pool")
	await _until(func() -> bool: return b.state == "wave", 90)
	check(b.wave_run().is_empty(), "the mark is gone the frame the water moves")
	var west := false
	for c in s[0].room.get_children():
		if c is TidalWave and (c as TidalWave).dir < 0.0:
			west = true
	check(west, "and the wave runs the way it was marked")


## It does not raise a wave at a hero the wave cannot climb to, the way it does not stab
## at one out of the trident's reach (pass 734). On the plank, 64 px over water it cannot
## climb there at all, the wave used to be a third of phase 1 spent on nothing.
func test_it_raises_no_wave_at_a_hero_it_cannot_climb_to() -> void:
	var plank := cell_feet(29, 15)
	var s := await _world()
	var p: Player = s[0].player
	var b: DrownedWarden = s[1]
	b.phase = 1
	p.teleport(plank)
	await frames(20)
	# He rests a few pixels over the one-way plank's own tile top.
	check_near(p.global_position.y, plank.y, 8.0, "he stands on the plank")
	check(not b.wave_reaches(), "a hero on the plank is out of the wave's climb")
	var seen := {}
	for i in 1200:
		_still(p)
		p.hp = HP
		# Put back on the plank when a blow knocks him off it, not pinned there, so he
		# stands on it the way the Warden reads him.
		if p.global_position.distance_to(plank) > 10.0:
			p.teleport(plank)
			p.velocity = Vector2.ZERO
		await frames(1)
		seen[b.state] = true
	check(not seen.has("wave_tell"), "so it raises none at him in 20 s (%s)" % [seen.keys()])
	check(seen.has("thrust"), "and stabs at him instead, which does reach the plank")
	# From the island below it, and in the water, the wave reaches him as before.
	p.teleport(cell_feet(21, 19))
	await frames(3)
	check(b.wave_reaches(), "from the island, level with the water, it reaches")
	p.teleport(Vector2(27 * Room.TILE, b.surface_y + 8.0))
	await frames(3)
	check(b.wave_reaches(), "and it reaches a hero floating in the water")


## The thrust at a hero in the water at `at`, with the Warden parked at `bx`. `dive` holds
## Down from the tell's first frame. Returns [what it cost him, how deep the drive went].
func _thrust_in_water(at: Vector2, bx: float, phase: int, dive: bool) -> Array:
	var s := await _world()
	var p: Player = s[0].player
	var b: DrownedWarden = s[1]
	b.phase = phase
	b.set_state("recover")
	b.global_position.x = bx
	p.teleport(at)
	for i in 60:
		b.state_time = 0.0
		b.global_position.x = bx
		await frames(1)
	p.hp = HP
	b.set_state("thrust_tell")
	var deepest := -INF
	var fr := 0
	while b.state in ["thrust_tell", "thrust"] and fr < 300:
		_still(p)
		p.input.down = dive
		await frames(1)
		deepest = maxf(deepest, (b.thrust_line()[1] as Vector2).y)
		fr += 1
	for i in 20:
		_still(p)
		await frames(1)
	return [HP - p.hp, deepest - b.surface_y]


## The trident is driven across the water, not down into it (pass 751). It was aimed at the
## body's centre, so against a swimmer the line stood on end and followed him down as he
## dived: it plunged as much as 92 px under the surface and he sank onto the tines. The
## dive is the water's one answer to the wave (6.8), and it is the thrust's too; at the
## pool's two ends, where the lane stops against the wall and he cannot be further out,
## the line stood nearest to vertical and no dive at all left it.
func test_the_thrust_is_driven_across_the_water_and_dived_under() -> void:
	var spots := [
		["the open pool", Vector2(480, 330), 560.0],
		["the pool's west end", Vector2(224, 330), 208.0],
		["the pool's east end", Vector2(736, 330), 752.0],
	]
	for spot: Array in spots:
		for phase in [1, 2, 3]:
			var stood := await _thrust_in_water(spot[1], spot[2], phase, false)
			check(int(stood[0]) > 0, "%s, phase %d: floating at the surface the thrust takes him (%d)" % [spot[0], phase, stood[0]])
			check(float(stood[1]) <= DrownedWarden.THRUST_DEPTH + 1.0, "and its line reaches %.0f px under the surface, no more than %.0f" % [stood[1], DrownedWarden.THRUST_DEPTH])
			var dived := await _thrust_in_water(spot[1], spot[2], phase, true)
			check(int(dived[0]) == 0, "%s, phase %d: a dive begun as the trident draws back takes him under it (%d)" % [spot[0], phase, dived[0]])
	# On stone it is unchanged: the line runs the trident's whole reach, and the answer
	# there is the jump, not a crouch.
	var s := await _world()
	var p: Player = s[0].player
	var b: DrownedWarden = s[1]
	b.global_position.x = 30 * Room.TILE
	p.teleport(cell_feet(37, 19))
	await frames(5)
	b.set_state("thrust_tell")
	await frames(2)
	check_near(b.thrust_reach(), DrownedWarden.THRUST_REACH, 0.5, "at a hero on an island the drive runs its full reach (%.0f)" % b.thrust_reach())


func test_the_wardens_polished_base_stands_on_one_ground_line() -> void:
	# The base every clip of it is made from (art pass 12): as tall as its hit box, both
	# feet on one line, and both views on one palette, with the cyan of its eyes and lamp.
	var shared := {}
	# view: the columns of the near foot, and of the far one
	var feet := {"east": [Vector2i(72, 116), Vector2i(124, 146)], "south-east": [Vector2i(54, 90), Vector2i(122, 162)]}
	for view: String in feet:
		var path := "res://art/pixellab/bosses/drowned_warden/polish/%s.png" % view
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		check(img != null and img.get_size() == Vector2i(256, 256), "%s is on the 256 px canvas" % view)
		if img == null:
			continue
		img.convert(Image.FORMAT_RGBA8)
		var soles: Array[int] = []
		for span: Vector2i in feet[view]:
			soles.append(_lowest(img, span))
		check(absi(soles[0] - soles[1]) <= 1, "%s: both feet stand on one line (%s)" % [view, soles])
		var cyan := 0
		var soft := 0
		var top := 256
		for y in 256:
			for x in 256:
				var c := img.get_pixel(x, y)
				if c.a == 0.0:
					continue
				soft += int(c.a < 1.0)
				shared[c.to_rgba32()] = true
				if x < 150:
					top = mini(top, y)
				if c.h > 0.47 and c.h < 0.55 and c.s > 0.6 and c.v > 0.75:
					cyan += 1
		var tall := (soles[0] + 1 - top) / 2.0
		check(tall >= 100.0 and tall <= 116.0, "%s: it is as tall as its hit box (%.1f)" % [view, tall])
		check(soft == 0, "%s: no pixel is half clear (%d)" % [view, soft])
		check(cyan >= 60, "%s: its eyes and lamp are the spring's cyan (%d px)" % [view, cyan])
	check(shared.size() <= 48, "the two views share one palette (%d)" % shared.size())
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	check(bible.contains("`test_the_wardens_polished_base_stands_on_one_ground_line`"), "bible 8.10 names the test")


func test_the_warden_is_drawn_from_his_sheet() -> void:
	# Pass 779: every state he can be in has a clip, and the trident is a part that turns
	# at his fist, so what is drawn is what the thrust measures.
	var b := DrownedWarden.new()
	for way: int in [1, -1]:
		b.facing = way
		for s: String in ["dormant", "intro", "wade", "thrust_tell", "thrust", "wave_tell", "wave", "dive", "geyser", "exposed",
				"undertow_tell", "undertow", "slam_tell", "slam", "recover", "staggered", "roar", "dying"]:
			for after: String in ["thrust", "slam"]:
				b.state = s
				b._after = after
				for t: float in [0.0, 0.1, 0.4, 5.0]:
					b.state_time = t
					var now := b.pose()
					check(Sheet.has_anim(DrownedWarden.SHEET, now[0]), "%s has a clip (%s)" % [s, now[0]])
					var held: bool = now[0] in ["front", "turn", "wade"]
					check(b.trident().is_empty() == held, "%s at %.1f: the trident is in his fist, once" % [s, t])
	for s: String in ["thrust_tell", "wave_tell", "undertow_tell", "slam_tell"]:
		b.state = s
		check(b.pose()[0] == s, "each tell of his has a pose of its own (%s)" % s)
	# The drive's tines end where the thrust does, aimed level, up and down, either way.
	for way: int in [1, -1]:
		b.facing = way
		for aim: Vector2 in [Vector2(1, 0), Vector2(1, -0.4), Vector2(1, 0.5), Vector2(0.4, -1), Vector2(0.6, 1)]:
			b.aim = Vector2(aim.x * way, aim.y).normalized()
			b.global_position = Vector2(480, b.surface_y + DrownedWarden.WADE_DEPTH)
			var end: Vector2 = b.thrust_line()[1] - b.global_position
			b.state = "thrust"
			b.state_time = DrownedWarden.THRUST_TIME * 0.5
			check(b.tines().distance_to(end) <= 12.0, "aimed %s the tines end at the thrust's end (%.1f px off)" % [b.aim, b.tines().distance_to(end)])
			b.state = "thrust_tell"
			b.state_time = DrownedWarden.THRUST_TELL
			var fist: Vector2 = b.trident()[0]
			fist.x *= way
			check((end - fist).normalized().dot((b.tines() - fist).normalized()) > 0.99, "drawn back it points down the line it will take (%s)" % b.aim)
			check(b.tines().distance_to(end) >= 20.0, "and is not there yet (%s)" % b.aim)
	# The fight's own numbers did not move with the drawing.
	b.facing = 1
	check(b.hand() == b.global_position + Vector2(27.5, -77.5), "the thrust is measured from where it was")
	# The slam drives them under the water, inside the box it strikes.
	b.state = "slam"
	b.state_time = 0.1
	var at := b.global_position + b.tines()
	check(at.y > b.surface_y and b.slam_rect().grow(4.0).has_point(at), "the slam's tines go down inside its box (%s)" % at)
	b.free()
	# As tall as his box, on one ground line, and no wider a sheet than a guardian's needs.
	var sheet := Sheet.get_sheet(DrownedWarden.SHEET)
	var img: Image = (sheet.mask as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	for anim: String in ["thrust_tell", "wave_tell", "slam_tell", "roar"]:
		var box := img.get_region(Rect2i(Sheet.region(DrownedWarden.SHEET, anim, 0))).get_used_rect()
		var tall := box.size.y / 2.0
		check(tall >= 104.0 and tall <= 122.0, "%s: he stands as tall as his box (%.1f)" % [anim, tall])
		check(absf(box.end.y - (sheet.origin as Vector2).y) <= 3.0, "%s: on the ground line (%d)" % [anim, box.end.y])
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	check(bible.contains("`test_the_warden_is_drawn_from_his_sheet`"), "bible 8.10 names the test")


func test_the_beaten_warden_is_seen_to_fall() -> void:
	# Each frame of his death reaches the screen, and the killing blow's flash goes out.
	var b := DrownedWarden.new()
	arena.add_child(b)
	b.set_physics_process(false)
	b.set_state("staggered")
	b.hp = 1
	b.take_hit(500, Vector2.RIGHT)
	check(b.state == "dying", "beaten, he dies (%s)" % b.state)
	# Enemy draws a fall and runs out its flash on the physics step (pass 781).
	b.set_physics_process(true)
	var drawn := {}
	b.draw.connect(func() -> void:
		var now := b.pose()
		drawn[Sheet.frame_at(DrownedWarden.SHEET, now[0], now[1])] = now[0])
	# The kill's slow motion stretches it, so it is given time.
	for i in 600:
		if not is_instance_valid(b) or b.state != "dying":
			break
		if b.state_time > 1.0:
			check(not b.flashing(), "the flash has gone out")
		await frames(1)
	check(drawn.size() == 8 and drawn.values().all(func(a: String) -> bool: return a == "death"), "every frame of his fall is drawn (%s)" % [drawn])


## The lowest painted row in a span of columns.
func _lowest(img: Image, columns: Vector2i) -> int:
	for y in range(img.get_height() - 1, -1, -1):
		for x in range(columns.x, columns.y):
			if img.get_pixel(x, y).a > 0.0:
				return y
	return -1


## Pass 797 (bible 12.219). All of him wore the tell's gold rim and tint, which washed him to
## mint and his trident to silver. A tell gathers on the trident's points now, or on the lamp
## as his chest opens, and no tint lies on his body.
func test_the_wardens_tell_gathers_on_his_trident_or_his_lamp() -> void:
	var s := await _world()
	var p: Player = s[0].player
	var b: DrownedWarden = s[1]
	check(b.glint_drawn() == 0.0, "wading he wears no glint")
	for tell: String in ["thrust_tell", "wave_tell", "slam_tell", "undertow_tell"]:
		_still(p)
		p.hp = HP
		b.phase = 1
		b.set_state(tell)
		var lit := 0
		for i in 24:
			await frames(1)
			if b.state != tell:
				break
			check(b.white_strength() == 0.0 and not b.hit_rim_drawn(), "%s: no tint on his body" % tell)
			check(b.glint_drawn() >= Enemy.GLINT_MIN, "%s: the glint is there on every frame" % tell)
			check(b.rear_drawn() == 0.0, "%s: he does not lean off the line he marks" % tell)
			lit += 1 if b.tell_drawn() else 0
			if tell == "undertow_tell":
				check(b.glint_at().distance_to(Vector2(DrownedWarden.LAMP_AT.x * b.facing, DrownedWarden.LAMP_AT.y)) < 16.0, "%s: it is on his lamp (%s)" % [tell, b.glint_at()])
			else:
				check(b.glint_at().distance_to(b.tines()) < 14.0, "%s: it is on the trident's points (%s, %s)" % [tell, b.glint_at(), b.tines()])
		check(lit >= 6, "%s: and it pulses (%d lit frames)" % [tell, lit])
	b.set_state("geyser")
	await frames(2)
	check(b.glint_drawn() == 0.0, "the geyser borrows the slam's pose, and warns of nothing")


# --- Pass 808 (bible 12.230): he stands in the water, and his wave is one surge -------------

func _wave_sheet() -> Image:
	var img := TidalWave.SHEET.get_image()
	if img.is_compressed():
		img.decompress()
	return img


## The crest and the face fill the box that hits, nothing solid stands past its front but the
## lip, and what trails behind it is too low to be taken for the blow.
func test_the_waves_picture_is_the_box_that_hits() -> void:
	var img := _wave_sheet()
	var d := TidalWave.DENSITY
	check(img.get_size() == Vector2i(int(TidalWave.CELL.x) * TidalWave.FRAMES, int(TidalWave.CELL.y)), "a cell a frame (%s)" % img.get_size())
	for f in TidalWave.FRAMES:
		var tops := {}
		for ahead: float in [-60.0, -40.0, -TidalWave.WIDTH * 0.5, 0.0, 8.0, TidalWave.WIDTH * 0.5 + 6.0]:
			var x := f * int(TidalWave.CELL.x) + int(TidalWave.FOOT.x + ahead * d)
			tops[ahead] = 0.0
			# From the surface up, spray left out: solid paint two pixels deep.
			for y in int(TidalWave.FOOT.y) - 1:
				if img.get_pixel(x, y).a > 0.9 and img.get_pixel(x, y + 4).a > 0.9:
					tops[ahead] = (TidalWave.FOOT.y - y) / d
					break
		check(absf(tops[0.0] - TidalWave.HEIGHT) < 4.0, "frame %d: its crest is as high as the box (%s)" % [f, tops[0.0]])
		check(tops[8.0] > TidalWave.HEIGHT * 0.8, "frame %d: and the lip hangs over its front (%s)" % [f, tops[8.0]])
		check(tops[-14.0] > TidalWave.HEIGHT * 0.6, "frame %d: its back fills the box (%s)" % [f, tops[-14.0]])
		check(tops[-40.0] < TidalWave.HEIGHT * 0.4 and tops[-60.0] < TidalWave.HEIGHT * 0.25, "frame %d: its tail is low (%s)" % [f, tops])
		check(tops[20.0] == 0.0, "frame %d: nothing solid stands past its reach (%s)" % [f, tops[20.0]])


## One continuous surge: from the tail to the lip no column of a frame is bare, and no two
## frames are the same picture.
func test_the_wave_is_one_unbroken_surge() -> void:
	var img := _wave_sheet()
	var seen := {}
	for f in TidalWave.FRAMES:
		var cell := img.get_region(Rect2i(f * int(TidalWave.CELL.x), 0, int(TidalWave.CELL.x), int(TidalWave.CELL.y)))
		seen[cell.get_data().hex_encode().md5_text()] = true
		var bare := 0
		for x in range(int(TidalWave.FOOT.x) - 140, int(TidalWave.FOOT.x) + 26):
			var any := false
			for y in int(TidalWave.FOOT.y):
				any = any or cell.get_pixel(x, y).a > 0.9
			bare += 0 if any else 1
		check(bare == 0, "frame %d: unbroken from tail to lip (%d bare columns)" % [f, bare])
	check(seen.size() == TidalWave.FRAMES, "every frame is its own (%d)" % seen.size())


## Its back lies on what it has run over: the water while the crest is up on the ledge, the
## same whichever way it runs, and it never reaches back past where it was raised.
func test_the_waves_back_lies_on_what_it_ran_over() -> void:
	for dir: float in [-1.0, 1.0]:
		var s := await _world()
		var b: DrownedWarden = s[1]
		var p: Player = s[0].player
		b.set_physics_process(false)
		p.teleport(cell_feet(28, 5))
		var t := _wave(s[0], b, 480.0, dir)
		await frames(2)
		check(t.grown_behind(60.0) == 0.0, "just raised, it has no tail behind where it rose")
		var climbed := false
		for i in 200:
			p.teleport(cell_feet(28, 5))
			await frames(1)
			if not is_instance_valid(t):
				break
			if t.global_position.y < b.surface_y - 20.0 and not climbed:
				climbed = true
				check(is_equal_approx(t.foot_behind(0.0), t.global_position.y), "its crest stands on its foot")
				check(absf(t.foot_behind(40.0) - b.surface_y) < 0.5, "running %s: up on the step, its back is still on the water (%s, %s)" % [dir, t.foot_behind(40.0), b.surface_y])
				var last := t.global_position.y
				for back in range(0, 60, 2):
					var y := t.foot_behind(back)
					check(y >= last - 0.01, "and it slopes down unbroken")
					last = y
		check(climbed, "running %s it climbs the step" % dir)


## His feet are lost in the deep water: nobody sees a foot on nothing beside an island. Stalking
## under it his shape and bubbles are his only sign, and they are drawn whole.
func test_the_wardens_feet_are_lost_in_deep_water() -> void:
	check(DrownedWarden.seen_under(-10.0) == 1.0 and DrownedWarden.seen_under(0.0) == 1.0, "over the water he is whole")
	check(DrownedWarden.seen_under(8.0) > 0.2, "his legs are seen going down into it")
	check(DrownedWarden.seen_under(DrownedWarden.WADE_DEPTH - 4.0) == 0.0, "and his feet are not")
	var s := await _world()
	var b: DrownedWarden = s[1]
	b.set_physics_process(false)
	var shared := FoeLight.material_for("sunken", "drowned_warden")
	check(b.material != shared, "the pool's surface is held by a material of his own")
	for state: String in ["wade", "thrust_tell", "dive"]:
		b.set_state(state)
		b.queue_redraw()
		await frames(2)
		var got: Vector2 = (b.material as ShaderMaterial).get_shader_parameter("deep_water")
		check(got == Vector2(b.surface_y, DrownedWarden.LOST_BY), "%s: lost from this pool's surface down (%s)" % [state, got])
	for state: String in ["stalk", "geyser_tell"]:
		b.set_state(state)
		b.queue_redraw()
		await frames(2)
		check(((b.material as ShaderMaterial).get_shader_parameter("deep_water") as Vector2).y == 0.0, "%s: his sign under the water is whole" % state)
	var plain: Variant = shared.get_shader_parameter("deep_water")
	check(plain == null or (plain as Vector2).y == 0.0, "no one else's paint is lost")


## His breast is a step darker than the arm and the shoulder in front of it.
func test_the_wardens_breast_is_a_step_behind_his_arms() -> void:
	var sheet := Sheet.get_sheet(DrownedWarden.SHEET)
	var img := (sheet.tex as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	for spot: Array in BREAST_AND_ARM:
		var at := Sheet.region(DrownedWarden.SHEET, spot[0], spot[1]).position
		var breast := _green_value(img, Rect2i(Rect2(at + spot[2], Vector2(14, 14))))
		var arm := _green_value(img, Rect2i(Rect2(at + spot[3], Vector2(14, 14))))
		check(breast > 0.0 and arm > 0.0, "%s: both are verdigris (%.2f, %.2f)" % [spot[0], breast, arm])
		check(breast < arm * 0.75, "%s: his breast (%.2f) stands behind his arm (%.2f)" % [spot[0], breast, arm])


## The mean value of the verdigris in a patch.
func _green_value(img: Image, patch: Rect2i) -> float:
	var sum := 0.0
	var n := 0
	for y in range(patch.position.y, patch.end.y):
		for x in range(patch.position.x, patch.end.x):
			var c := img.get_pixel(x, y)
			if c.a > 0.5 and c.v > 0.15 and c.g > c.r + 0.02:
				sum += c.v
				n += 1
	return sum / n if n > 20 else 0.0


## The mark for the wave is one run (pass 809): from where the wave is raised to the wall it breaks
## on, its stretches meet end to end, and each lies on the very water or stone the wave runs over.
func test_the_waves_mark_is_one_run_on_what_it_will_climb() -> void:
	for to: Vector2i in [Vector2i(2, 14), Vector2i(45, 14)]:
		var s := await _world()
		var b: DrownedWarden = s[1]
		var room: Room = s[0].room
		b.set_physics_process(false)
		(s[0].player as Player).teleport(cell_feet(to.x, to.y))
		await frames(2)
		b.global_position.x = 27.0 * Room.TILE + 5.0
		b.set_state("wave_tell")
		var runs := b._wave_runs
		var run := b.wave_run()
		var dir := float(run[1])
		check(runs.size() >= 3, "it lies on the pool, a step and a ledge (%s)" % [runs])
		check_near(runs[0].x, float(run[0]), 0.01, "it starts where the wave is raised")
		check_near(runs[-1].y, float(run[2]), 0.01, "and ends where the wave breaks")
		check(b.wave_top(runs[-1].y + dir) == INF or runs[-1].y <= Room.TILE or runs[-1].y >= (room.size_tiles.x - 1) * Room.TILE, "which is a wall (%s)" % runs[-1])
		for i in runs.size():
			var r := runs[i]
			check((r.y - r.x) * dir > 0.0, "stretch %d runs the wave's way" % i)
			if i > 0:
				check(r.x == runs[i - 1].y and r.z != runs[i - 1].z, "stretch %d starts on the face of the step, where the last one ends (%s)" % [i, r])
			var x := r.x + dir
			while (x - r.y) * dir < 0.0:
				if not is_equal_approx(b.wave_top(x), r.z):
					check(false, "stretch %d hangs over nothing at %s (%s, %s)" % [i, x, r.z, b.wave_top(x)])
					break
				x += dir


## It is strokes with air between them, no two alike, that brighten through the tell and stay low enough to see the
## hero's feet over (pass 881, design bible 12.306). An unbroken run of foam looked like the wave already come.
func test_the_waves_mark_is_broken_gold_that_brightens() -> void:
	for strip: Array in [[DrownedWarden.MARK_ALONG, true], [DrownedWarden.MARK_CLIMB, false]]:
		var img := _read(strip[0])
		var ground: bool = strip[1]
		var long := img.get_width() if ground else img.get_height()
		var deep := img.get_height() / DrownedWarden.MARK_GROWS if ground else img.get_width() / DrownedWarden.MARK_GROWS
		var last := 0.0
		for g in DrownedWarden.MARK_GROWS:
			var on: Array[bool] = []
			var high := 0
			var sum := 0.0
			var n := 0
			for a in long:
				var any := false
				for d in deep:
					var px := img.get_pixel(a, g * deep + d) if ground else img.get_pixel(g * deep + d, a)
					if px.a > 0.95:
						any = true
						sum += px.get_luminance()
						n += 1
						high = maxi(high, int(DrownedWarden.MARK_FOOT / TellStuff.ART) - d if ground else deep - d)
				on.append(any)
			var runs: Array[int] = []
			var gaps: Array[int] = []
			# Counted from the start of a stroke, so nothing is cut in two where the strip meets itself.
			var start := 0
			while start < long - 1 and not (on[start] and not on[start - 1]):
				start += 1
			var count := 0
			for i in long:
				var here := on[(start + i) % long]
				count += 1
				if here != on[(start + i + 1) % long]:
					(runs if here else gaps).append(count)
					count = 0
			var at := "%s, step %d: " % ["ground" if ground else "climb", g]
			check(runs.size() >= 4 and gaps.min() >= 6, at + "strokes with air between them (%s, %s)" % [runs, gaps])
			var sizes := {}
			for r in runs:
				sizes[r] = true
			check(sizes.size() == runs.size(), at + "no two as long (%s)" % [runs])
			check(high <= 20, at + "under 10 px (%d)" % high)
			check(n > 0 and sum / n > last, at + "brighter than the last (%.3f, %.3f)" % [sum / maxi(n, 1), last])
			last = sum / maxi(n, 1)


## Raising the wave his face stays clear, with his eye lit in every frame, and the fist with the
## trident only goes up (pass 809: both his fists came up in front of his helm).
func test_the_wardens_face_is_clear_as_he_raises_the_wave() -> void:
	var s := Sheet.get_sheet(DrownedWarden.SHEET)
	var img := (s.tex as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	var origin: Vector2 = s.origin
	var fist := INF
	for f in 6:
		var at := Sheet.region(DrownedWarden.SHEET, "wave_tell", f).position + origin
		var eye := 0
		for y in range(-190, -160):
			for x in range(0, 40):
				var c := img.get_pixel(int(at.x) + x, int(at.y) + y)
				eye += 1 if c.a > 0.9 and c.b > 0.8 and c.g > 0.75 and c.r < 0.5 else 0
		check(eye >= 20, "frame %d: his eye is seen (%d px)" % [f, eye])
		var hand: Array = Sheet.info(DrownedWarden.SHEET, "wave_tell", f).hand
		check(float(hand[1]) < fist, "frame %d: the trident is higher than before (%s)" % [f, hand[1]])
		fist = float(hand[1])


# --- Pass 843 (bible 12.266): the spring answers him -------------------------------------------

## A tell lights the air behind his trident (or his lamp), and the water he draws on heaves.
## The light grows with the tell and is out before and after it.
func test_the_spring_gathers_round_the_wardens_tells() -> void:
	var s := await _world()
	var p: Player = s[0].player
	var b: DrownedWarden = s[1]
	check(b.shine() == 0.0 and b.churn() == 0.0, "wading, the air is dark and the pool lies flat")
	for tell: String in ["thrust_tell", "wave_tell", "slam_tell", "undertow_tell"]:
		_still(p)
		b.phase = 1
		b.set_state(tell)
		await frames(1)
		var first := b.shine()
		await _until(func() -> bool: return b.state != tell or b.state_time >= DrownedWarden.CHURN_TIME, 60)
		check(b.state == tell, "%s: it is whole before the blow comes" % tell)
		check(first < 0.3 and b.shine() >= DrownedWarden.SHINE_LOW, "%s: the light grows to the full (%.2f, %.2f)" % [tell, first, b.shine()])
		check(b.shine_at().distance_to(b.glint_at()) < 20.0, "%s: round what the tell gathers on (%s, %s)" % [tell, b.shine_at(), b.glint_at()])
		check(b.churn() == (0.0 if tell == "thrust_tell" else 1.0), "%s: the water heaves only for a blow out of the water (%.2f)" % [tell, b.churn()])
	b.set_state("wade")
	check(b.shine() == 0.0 and b.churn() == 0.0, "and it is over with the tell")
	check(DrownedWarden.LAP_HALF + DrownedWarden.CHURN_WIDE < 60.0 and DrownedWarden.CHURN_HIGH < 8.0, "the heave stays under a hero's knee, so it is never taken for the wave")


func _read(tex: Texture2D) -> Image:
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	return img


func _ghost_image() -> Image:
	return _read(DrownedWarden.GHOST)


## How large each separate stroke in a cell of a sheet is, in pixels.
func _strokes(img: Image, cell: Rect2i) -> Array[int]:
	var seen := {}
	var out: Array[int] = []
	for y in range(cell.position.y, cell.end.y):
		for x in range(cell.position.x, cell.end.x):
			var from := Vector2i(x, y)
			if seen.has(from) or img.get_pixelv(from).a < 0.95:
				continue
			var n := 0
			var open: Array[Vector2i] = [from]
			seen[from] = true
			while not open.is_empty():
				var at: Vector2i = open.pop_back()
				n += 1
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var to := at + Vector2i(dx, dy)
						if cell.has_point(to) and not seen.has(to) and img.get_pixelv(to).a >= 0.95:
							seen[to] = true
							open.append(to)
			out.append(n)
	return out


## The pass 880 grade: a filled wave with a foaming crest was read as a warning by only 60%. It is strokes with air
## between them now, and the wave that hits is one whole body (pass 881, design bible 12.306).
func test_the_waves_warning_is_broken_and_the_wave_is_whole() -> void:
	var img := _ghost_image()
	var size := Vector2i(img.get_width() / DrownedWarden.MARK_GROWS, img.get_height() / DrownedWarden.GHOST_STAGES)
	for row in DrownedWarden.GHOST_STAGES:
		var parts := _strokes(img, Rect2i(Vector2i(0, row * size.y), size))
		var all := 0
		var long := 0
		for n in parts:
			all += n
			long += 1 if n >= 20 else 0
		check(long >= 6, "stage %d is strokes that stand apart (%s)" % [row, parts])
		check(parts.max() < all * 0.6, "stage %d: no one of them is the wave's whole outline (%s)" % [row, parts])
		check(all < size.x * size.y * 0.12, "stage %d is not filled (%d px)" % [row, all])
	var wave := _wave_sheet()
	var cell := Vector2i(TidalWave.CELL)
	var body := _strokes(wave, Rect2i(Vector2i.ZERO, cell))
	check(body.max() > 4000, "and the wave is one body (%d px)" % body.max())


## The warning is the wave to come (pass 863, design bible 12.288), drawn at each stage of its run (pass 875, 12.300):
## as high as the box that hits from the first step, the same shape at every step, and leaning the way the wave goes.
func test_the_waves_warning_is_the_wave_to_come() -> void:
	var img := _ghost_image()
	var wide := img.get_width() / DrownedWarden.MARK_GROWS
	var tall := img.get_height() / DrownedWarden.GHOST_STAGES
	var foot := int(DrownedWarden.GHOST_FOOT / TellStuff.ART)
	for row in DrownedWarden.GHOST_STAGES:
		for g: int in [0, 3, DrownedWarden.MARK_GROWS - 1]:
			var high := 0.0
			var moved := 0
			var ahead := 0
			var lit := 0
			for y in tall:
				for x in wide:
					var c := img.get_pixel(g * wide + x, row * tall + y)
					moved += 1 if (c.a > 0.7) != (img.get_pixel(x, row * tall + y).a > 0.7) else 0
					if c.a < 0.95:
						continue
					lit += 1
					high = maxf(high, (tall - y) * TellStuff.ART)
					ahead = maxi(ahead, x - foot)
			var at := "stage %d, step %d: " % [row, g]
			check(lit > 200, at + "gold that is seen (%d px)" % lit)
			check(absf(high - TidalWave.HEIGHT) <= 1.0, at + "as high as the wave (%.1f)" % high)
			check(moved == 0, at + "the shape of the first step (%d px moved)" % moved)
			check(ahead * TellStuff.ART > TidalWave.WIDTH * 0.5, at + "its lip is ahead of its foot (%.1f)" % (ahead * TellStuff.ART))
			check(ahead * TellStuff.ART < TidalWave.WIDTH * 0.5 + 12.0, at + "and no farther than spray is thrown (%.1f)" % (ahead * TellStuff.ART))


## Pass 875 (design bible 12.300): four copies of one outline "read as hooks or tusks, not water". Along a run the
## wave swells, rears and falls: every drawing is its own, and the strokes grow heavier toward the fall.
func test_the_waves_warnings_run_from_its_swell_to_its_fall() -> void:
	check(DrownedWarden.ghost_stage(0, 4) == 0 and DrownedWarden.ghost_stage(3, 4) == DrownedWarden.GHOST_STAGES - 1, "the first is the swell and the last the fall")
	check(DrownedWarden.ghost_stage(0, 1) == DrownedWarden.GHOST_STAGES - 1, "one alone is the wave about to fall")
	for n in range(2, DrownedWarden.GHOST_STAGES + 1):
		for i in range(1, n):
			check(DrownedWarden.ghost_stage(i, n) > DrownedWarden.ghost_stage(i - 1, n), "of %d, no two are alike" % n)
	var img := _ghost_image()
	var wide := img.get_width() / DrownedWarden.MARK_GROWS
	var tall := img.get_height() / DrownedWarden.GHOST_STAGES
	var foam: Array[int] = []
	for row in DrownedWarden.GHOST_STAGES:
		var lit := 0
		var unlike := 0
		for y in tall:
			for x in wide:
				var on := img.get_pixel(x, row * tall + y).a > 0.95
				lit += 1 if on else 0
				if row > 0:
					unlike += 1 if on != (img.get_pixel(x, (row - 1) * tall + y).a > 0.95) else 0
		check(row == 0 or unlike > 150, "stage %d is a drawing of its own (%d px)" % [row, unlike])
		foam.append(lit)
	check(foam[-1] > foam[0] * 1.25, "and the fall is drawn heavier than the swell (%s)" % [foam])


## One stands on every stretch the wave will climb, where the wave's own foot will pass, and none of them
## moves while the time goes: a mark that ran would be jumped in the wave's place.
func test_the_waves_outlines_stand_still_where_it_will_run() -> void:
	for dir: float in [-1.0, 1.0]:
		var s := await _world()
		var b: DrownedWarden = s[1]
		var p: Player = s[0].player
		b.set_physics_process(false)
		p.teleport(cell_feet(2 if dir < 0.0 else 57, 14))
		b.global_position.x = 480.0
		b.set_state("wave_tell")
		var run := b.wave_run()
		check(float(run[1]) == dir, "it is marked toward him (%s)" % [run])
		var stand := b.ghosts()
		for r: Vector3 in b._wave_runs:
			var held := 0
			for at in stand:
				held += 1 if at.y == r.z and (at.x - r.x) * (at.x - r.y) < 0.0 else 0
			check(held >= 1, "running %s the stretch %s holds one" % [dir, r])
		b.state_time = b.tell(DrownedWarden.WAVE_TELL) * 0.9
		check(b.ghosts() == stand, "running %s they stand still" % dir)
		var t := _wave(s[0], b, float(run[0]), dir)
		var next := 0
		var worst := 0.0
		for i in 300:
			p.teleport(cell_feet(28, 5))
			await frames(1)
			if not is_instance_valid(t) or next >= stand.size():
				break
			if (t.global_position.x - stand[next].x) * dir >= 0.0:
				worst = maxf(worst, absf(t.global_position.y - stand[next].y))
				next += 1
		check(next == stand.size(), "running %s the wave passes them all (%d of %d)" % [dir, next, stand.size()])
		check(worst < 1.0, "running %s with its foot on theirs (%.1f off)" % [dir, worst])


## They stand behind the hero, and the line a dive must pass lies only where he can dive.
func test_the_waves_outlines_stand_behind_the_hero() -> void:
	var s := await _world()
	var b: DrownedWarden = s[1]
	check(not b._ghosts.z_as_relative and b._ghosts.z_index < (s[0].player as Player).z_index, "behind him (%d)" % b._ghosts.z_index)
	check(b.dives_at(17 * Room.TILE + 8.0) and b.dives_at(30 * Room.TILE + 8.0), "the open pool is dived")
	check(not b.dives_at(cell_feet(21, 19).x) and not b.dives_at(cell_feet(37, 19).x), "an island is not")
	check(not b.dives_at(cell_feet(11, 17).x) and not b.dives_at(cell_feet(50, 14).x), "nor a step or a ledge")


## Its water is in shadow (pass 875, design bible 12.300), so the warning is not taken for the wave, which is lit;
## and it is seen through a little.
func test_the_waves_warning_is_never_taken_for_the_wave() -> void:
	var img := _ghost_image()
	var dark := 0.0
	var n := 0
	var clear := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.b > c.r and c.a > 0.3:
				dark = maxf(dark, c.get_luminance())
				n += 1
				clear += 1 if c.a < 0.95 else 0
	check(n > 10000 and dark < 0.25, "its water is never brighter than a shadow (%.2f)" % dark)
	check(clear == n, "and what stands behind it shows through")
	var wave := _wave_sheet()
	var lit := 0
	var all := 0
	for y in wave.get_height():
		for x in wave.get_width():
			var c := wave.get_pixel(x, y)
			if c.a > 0.9:
				all += 1
				lit += 1 if c.get_luminance() > 0.25 else 0
	check(lit > all * 0.6, "the wave itself is light (%.0f%%)" % (100.0 * lit / all))


## The warning's light is the tell's gold (pass 862, design bible 12.287): every lit pixel of it is warm, it burns
## brighter with each step from the foot up, and the wave and its foam are cool.
func test_the_waves_warning_is_gold_and_water_is_not() -> void:
	var img := _ghost_image()
	var wide := img.get_width() / DrownedWarden.MARK_GROWS
	var last := 0.0
	for g in DrownedWarden.MARK_GROWS:
		var cool := 0
		var lit := 0.0
		var n := 0
		for y in img.get_height():
			for x in wide:
				var c := img.get_pixel(g * wide + x, y)
				if c.a < 0.05 or c.get_luminance() < 0.25:
					continue
				cool += 0 if c.r > c.g and c.g > c.b and c.r - c.b > 0.25 else 1
				if c.a > 0.95:
					lit += c.get_luminance()
					n += 1
		check(cool == 0, "step %d: no light in it is the color of water (%d px)" % [g, cool])
		check(lit / n > last, "step %d burns brighter than the last (%.3f, %.3f)" % [g, lit / n, last])
		last = lit / n
	# Nor is there water in the strokes along its run (pass 881): the cyan foam there looked like the wave come early.
	for tex: Texture2D in [DrownedWarden.MARK_ALONG, DrownedWarden.MARK_CLIMB]:
		var mark := _read(tex)
		var wet := 0
		for y in mark.get_height():
			for x in mark.get_width():
				var c := mark.get_pixel(x, y)
				wet += 1 if c.a > 0.05 and c.get_luminance() > 0.15 and not (c.r > c.g and c.g > c.b) else 0
		check(wet == 0, "no water lies where the wave has not been (%d px)" % wet)
	check(Enemy.TELL_TINT.r > Enemy.TELL_TINT.b and DrownedWarden.MARK_WAIT.r > DrownedWarden.MARK_WAIT.b, "nor does any break on the stone at its end")
	var src := FileAccess.get_file_as_string("res://scripts/bosses/drowned_warden.gd").replace("\r\n", "\n")
	check(not src.get_slice("\nfunc _draw_marks() -> void:", 1).get_slice("\n\n\n", 0).contains("LAMP"), "the spray to come is gold, not his lamp's blue")
	var wave := _wave_sheet()
	var warm := 0
	for y in wave.get_height():
		for x in wave.get_width():
			var c := wave.get_pixel(x, y)
			warm += 1 if c.a > 0.9 and c.r > c.b else 0
	check(warm == 0, "and water has none of the gold (%d px)" % warm)


## The third phase's second wave is told too (pass 861): its run is set and marked as the first is
## raised, and it comes from there though the hero has crossed the pool since.
func test_the_second_wave_comes_the_way_it_was_marked() -> void:
	check(DrownedWarden.SECOND_WAVE >= Enemy.MIN_TELEGRAPH, "its mark is up as long as any tell must be")
	for side: Array in [[Vector2i(6, 14), Vector2i(57, 14), -1.0], [Vector2i(57, 14), Vector2i(6, 14), 1.0]]:
		var s := await _world()
		var p: Player = s[0].player
		var b: DrownedWarden = s[1]
		var stood: Vector2i = side[0]
		var crossed: Vector2i = side[1]
		var dir: float = side[2]
		b.phase = 3
		p.teleport(cell_feet(stood.x, stood.y))
		await frames(2)
		b.set_state("wave_tell")
		await _until(func() -> bool: return b.state == "wave", 90)
		var run := b.wave_run()
		if not check(not run.is_empty(), "it is marked the frame the first is raised"):
			continue
		check(float(run[1]) == dir, "toward the side he is on (%s)" % [run])
		check_near(float(run[0]), (b.lane.y if dir < 0.0 else b.lane.x) + dir * 30.0, 0.5, "from the pool's other end")
		check(b.wave_told() < 0.1, "its spray starts low (%.2f)" % b.wave_told())
		var first := _waves_in(s[0])
		p.teleport(cell_feet(crossed.x, crossed.y))
		var waited := 0
		while b.second_told() and waited < 120:
			await frames(1)
			waited += 1
		check(waited >= int(Enemy.MIN_TELEGRAPH * 60.0), "it waits out its mark (%d frames)" % waited)
		var late: Array = _waves_in(s[0]).filter(func(t: TidalWave) -> bool: return not first.has(t))
		if check(late.size() == 1, "one more wave comes (%d)" % late.size()):
			var t: TidalWave = late[0]
			check(t.dir == dir, "the way it was marked")
			check_near(t.global_position.x, float(run[0]), 10.0, "from where the mark began")
		check(b.wave_run().is_empty(), "and the mark is gone as it moves")


## Only the third phase marks a second wave, and one that is called off takes its mark with it.
func test_no_mark_stands_for_a_wave_that_will_not_come() -> void:
	for phase in [2, 3]:
		var s := await _world()
		var b: DrownedWarden = s[1]
		b.phase = phase
		(s[0].player as Player).teleport(cell_feet(6, 14))
		await frames(2)
		b.set_state("wave_tell")
		await _until(func() -> bool: return b.state == "wave", 90)
		check(b.wave_run().is_empty() == (phase == 2), "phase %d: marked only where one follows" % phase)
		var before := _waves_in(s[0]).size()
		b.stagger()
		check(b.wave_run().is_empty(), "phase %d: reeling, he has nothing marked" % phase)
		await frames(45)
		check(_waves_in(s[0]).size() <= before, "phase %d: and none comes" % phase)


func _waves_in(w: World) -> Array:
	return w.room.get_children().filter(func(c: Node) -> bool: return c is TidalWave)
