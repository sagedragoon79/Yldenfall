extends TestSuite
## The ordinary rooms' ability jumps on the new movement (pass 723, design bible 6.16 and 14).
## The reach checker gives the Featherstep Boots a taller, longer envelope (`Reach.BOOT_JUMP`),
## the Elven Stride three columns more on any jump (`Reach.STRIDE_REACH`), and a swimmer with
## his head out a jump a little short of the floor's (`Reach.WATER_JUMP`). Here a scripted
## hero plays, in every room on the map that is not a guardian's, every pair of floors that
## one of those joins and nothing plainer does: the second jump pressed for real at the top
## of the first, the dash pressed for real at the top of that, and the jump out of the water
## pressed as he bobs at its surface.

## Cells the bot will not judge (the checker's other moves, with tests of their own).
const SPECIAL := "<>v@al\"f=b|"
## The same for a swimmer, whose own cells are water.
const SPECIAL_SWIM := "<>v@\"f=b|"
## The kits, each with the abilities it holds and the kits it is checked against: a pair of
## floors is a kit's to play where no lesser kit's checker joins them.
const KITS := [
	{"name": "boots", "has": {"boots": true}, "lesser": [{}]},
	{"name": "stride", "has": {"stride": true}, "lesser": [{}]},
	{"name": "boots and stride", "has": {"boots": true, "stride": true}, "lesser": [{}, {"boots": true}, {"stride": true}]},
	{"name": "water", "has": {}, "lesser": []},
]
## How a jump is taken: where in his cell he stands (px past its middle toward the landing, or back from it),
## the speed of his rise or fall (px/s, down is positive) at which the next button is
## pressed (a little before the top, at it, a little after), and how he flies it: steering
## for the landing from the first frame with Jump held (STEER), rising straight until his
## feet are over the landing's floor, as under a ledge's lip (RISE), or with the second
## jump tapped, as under a plank he would otherwise come up through (TAP).
const STEER := 0
const RISE := 1
const TAP := 2
const WAYS := [[0.0, 0.0, STEER], [6.0, 0.0, STEER], [0.0, -60.0, STEER], [0.0, 0.0, RISE], [-5.0, 0.0, RISE], [-5.0, 80.0, RISE], [0.0, 0.0, TAP], [6.0, 80.0, TAP], [6.0, 200.0, TAP], [6.0, 200.0, STEER], [7.0, -60.0, STEER], [7.0, 80.0, STEER]]
## How many frames a tapped second jump is held.
const TAP_FRAMES := 4
## For a swimmer: how many frames he bobs at the surface before he jumps.
const BOBS := [0, 7, 14, 21, 28, 35]
## How many of a jump's ways must make it before it counts as comfortable.
const COMFORT := 2
## How many of the checker's routes between one floor and another the bot tries.
const ROUTES := 6


func _texts() -> Dictionary:
	var out := {}
	for zone: String in DirAccess.get_directories_at("res://levels"):
		if zone in World.OFF_MAP:
			continue
		for file: String in DirAccess.get_files_at("res://levels/" + zone):
			if file.ends_with(".room"):
				out[zone + "/" + file.trim_suffix(".room")] = FileAccess.get_file_as_string("res://levels/%s/%s" % [zone, file])
	return out


## The run of floor (or of water's surface) a cell stands in: [first column, last column, row].
func _run(reach: Reach, r: String, x: int, y: int) -> Vector3i:
	var x0 := x
	var x1 := x
	var wet := Reach.WATER.contains(reach.ch(r, x, y))
	while reach.standable(r, x0 - 1, y) and Reach.WATER.contains(reach.ch(r, x0 - 1, y)) == wet:
		x0 -= 1
	while reach.standable(r, x1 + 1, y) and Reach.WATER.contains(reach.ch(r, x1 + 1, y)) == wet:
		x1 += 1
	return Vector3i(x0, x1, y)


func _special(reach: Reach, r: String, cells: String, x0: int, x1: int, y0: int, y1: int) -> bool:
	for y in range(y0, y1 + 1):
		for x in range(mini(x0, x1), maxi(x0, x1) + 1):
			if cells.contains(reach.ch(r, x, y)):
				return true
	return false


## The checker's envelope for a kit, and the widest a lesser kit has (rise -> columns).
func _envelopes(kit: Dictionary) -> Array:
	if kit.name == "water":
		return [Reach.WATER_JUMP, {}]
	var boots: bool = kit.has.get("boots", false)
	var stride: bool = kit.has.get("stride", false)
	var env: Dictionary = Reach.BOOT_JUMP if boots else Reach.JUMP
	if stride:
		env = Reach._strided(env)
	var less := {}
	for rise: int in Reach.JUMP:
		less[rise] = int(Reach.JUMP[rise])
	if boots and stride:
		for rise: int in Reach.BOOT_JUMP:
			less[rise] = maxi(int(less.get(rise, 0)), int(Reach.BOOT_JUMP[rise]))
		for rise: int in Reach.JUMP:
			less[rise] = maxi(int(less[rise]), int(Reach.JUMP[rise]) + Reach.STRIDE_REACH)
	return [env, less]


## Every jump of a kit in a room worth playing, as {"from": run, "to": run, "routes": [...]}:
## two floors the kit's checker joins by one jump past every lesser kit's envelope. A route
## is [x, y, side, rise, cx, land]: the cell he leaves, the way he faces, the rise of the
## jump in rows, the column he comes down in and the row he lands in.
func jumps_of(reach: Reach, r: String, kit: Dictionary) -> Array:
	var size: Vector2i = reach.rooms[r].size
	var envs := _envelopes(kit)
	var env: Dictionary = envs[0]
	var less: Dictionary = envs[1]
	var swim: bool = kit.name == "water"
	var cells := SPECIAL_SWIM if swim else SPECIAL
	var striding: bool = kit.has.get("stride", false)
	var booted: bool = kit.has.get("boots", false)
	var pairs := {}
	for y in size.y:
		for x in size.x:
			if y + 1 >= size.y or not reach.standable(r, x, y):
				continue
			var wet := Reach.WATER.contains(reach.ch(r, x, y))
			if wet != swim:
				continue
			if swim:
				# The highest spot of a column of water: the feet in it and the head out.
				if Reach.WATER.contains(reach.ch(r, x, y - Reach.HEAD)) or reach.standable(r, x, y - 1) and Reach.WATER.contains(reach.ch(r, x, y - 1)):
					continue
			elif not reach.supported(r, x, y) or cells.contains(reach.ch(r, x, y)):
				continue
			var from := _run(reach, r, x, y)
			for s: int in [-1, 1]:
				for rise: int in env:
					var top := y - rise
					var open := true
					for yy in range(top - Reach.HEAD, y - Reach.HEAD):
						if not reach.clear(r, x, yy):
							open = false
					if not open:
						break
					for dx in range(1, int(env[rise]) + 1):
						var cx := x + s * dx
						if not reach.body_clear(r, cx, top):
							break
						# Under a low roof the Stride reaches less (`Reach.LOW_STRIDE_RISE`).
						if striding and rise <= Reach.LOW_STRIDE_RISE and dx > Reach.low_stride(int(env[rise]) - Reach.STRIDE_REACH, booted) and reach.low_roof(r, x, cx, top):
							break
						if dx <= int(less.get(rise, 0)):
							continue
						var land := top if reach.standable(r, cx, top) else reach.drop(r, cx, top)
						if land < 0 or land + 1 >= size.y or Reach.WATER.contains(reach.ch(r, cx, land)):
							continue
						if not reach.supported(r, cx, land):
							continue
						if _special(reach, r, cells, x, cx, top - Reach.HEAD - 1, maxi(land, y) + 1):
							continue
						var to := _run(reach, r, cx, land)
						if to == from:
							continue
						var k := str(from) + str(to)
						if not pairs.has(k):
							pairs[k] = {"from": from, "to": to, "routes": []}
						pairs[k].routes.append([x, y, s, rise, cx, land])
	var out := []
	for k: String in pairs:
		var p: Dictionary = pairs[k]
		var routes: Array = p.routes
		# The plainest first: a landing on the floor before a fall to it, then the lowest and shortest.
		routes.sort_custom(func(a: Array, b: Array) -> bool:
			var ka: int = (0 if int(a[5]) == int(a[1]) - int(a[3]) else 1000) + int(a[3]) * 100 + absi(int(a[4]) - int(a[0])) * 10
			var kb: int = (0 if int(b[5]) == int(b[1]) - int(b[3]) else 1000) + int(b[3]) * 100 + absi(int(b[4]) - int(b[0])) * 10
			if ka != kb:
				return ka < kb
			return int(a[0]) * 2 + int(a[2]) < int(b[0]) * 2 + int(b[2]))
		p.count = routes.size()
		p.routes = routes.slice(0, ROUTES)
		out.append(p)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.from) + str(a.to) < str(b.from) + str(b.to))
	return out


## Whether a lesser kit's checker gets from the floor `from` to the floor `to` inside the room.
func _joined(lesser: Reach, floods: Dictionary, r: String, from: Vector3i, to: Vector3i) -> bool:
	if not lesser.standable(r, from.x, from.z):
		return false
	if not floods.has(from):
		floods[from] = lesser._flood(Reach.key(r, from.x, from.z))
	var seen: Dictionary = floods[from]
	for x in range(to.x, to.y + 1):
		if seen.has(Reach.key(r, x, to.z)):
			return true
	return false


func _still(p: Player) -> void:
	p.input.move_x = 0
	p.input.down = false
	p.input.jump_pressed = false
	p.input.jump_held = false
	p.input.dash_pressed = false


## Plays one route one way. True when he stands on the floor `to`, unhurt.
func play(reach: Reach, r: String, p: Player, kit: Dictionary, route: Array, to: Vector3i, way: int) -> bool:
	var x: int = route[0]
	var y: int = route[1]
	var s: int = route[2]
	var swim: bool = kit.name == "water"
	var boots: bool = kit.has.get("boots", false)
	var stride: bool = kit.has.get("stride", false)
	var stand: float = 0.0 if swim else float(WAYS[way][0])
	var at: float = 0.0 if swim else float(WAYS[way][1])
	var mode: int = STEER if swim else int(WAYS[way][2])
	var home := (y + 1.0) * Room.TILE
	var tx := int(route[4]) * Room.TILE + 8.0
	var ty := (to.z + 1.0) * Room.TILE
	# A ramp is a whole block to the checker: a landing on one stands somewhere down its face.
	var slack := float(Room.TILE) if "/\\".contains(reach.ch(r, int(route[4]), to.z + 1)) else 1.0
	_still(p)
	p.hp = p.max_hp
	p.velocity = Vector2.ZERO
	p.global_position = Vector2(x * Room.TILE + 8.0 + s * stand, home)
	if swim:
		# He floats up to the surface and bobs there.
		await frames(50 + int(BOBS[way % BOBS.size()]))
		if not p.swimming and not p.in_water:
			return false
	else:
		await frames(3)
		if not p.is_on_floor() or p.global_position.y < home - 1.0 or p.global_position.y > home + Room.TILE:
			return false
	var ok := false
	var second := not boots
	var dashed := not stride
	var top_seen := false
	var second_at := -1
	for f in 240:
		var pos := p.global_position
		if p.hp < p.max_hp or p.dead:
			break
		if f > 2 and p.is_on_floor():
			ok = pos.y >= ty - 1.0 and pos.y <= ty + slack and pos.x >= to.x * Room.TILE - 2.0 and pos.x <= (to.y + 1.0) * Room.TILE + 2.0
			if ok or f > 6:
				break
		_still(p)
		p.input.jump_pressed = f == 0
		p.input.jump_held = true
		var ahead := pos.x + p.velocity.x * 0.08
		p.input.move_x = 0 if absf(tx - ahead) < 2.0 and f > 0 else int(signf(tx - ahead))
		if f == 0:
			p.input.move_x = s
		if mode == RISE and pos.y > ty - 2.0 and not p.is_on_floor():
			p.input.move_x = 0
		if mode == TAP and second_at >= 0 and f - second_at >= TAP_FRAMES:
			p.input.jump_held = false
		if f > 2 and not p.is_on_floor() and not p.is_dashing:
			if not second and p.velocity.y >= at:
				# The second jump, at the top of the first.
				p.input.jump_pressed = true
				second = true
				second_at = f
			elif second and not dashed and p.velocity.y >= at and (boots == false or top_seen or p.velocity.y < at + 40.0):
				# The stride, at the top of the last jump, where there is still far to go.
				if (tx - pos.x) * s > 40.0:
					p.input.dash_pressed = true
					p.input.move_x = s
				dashed = true
			if second and boots and p.velocity.y < at:
				top_seen = true
		await frames(1)
	_still(p)
	return ok


## Plays every ability jump of a room, each until COMFORT ways have made it. Returns
## [jumps, tight, lost], the last two as lists of text. `text` is a room of the test's own.
func walk(r: String, text: String, made_up := false, only := "") -> Array:
	var survey := OS.get_environment("ABILITY_SURVEY") != ""
	var found := []
	for kit: Dictionary in KITS:
		if only != "" and kit.name != only:
			continue
		var reach := Reach.new({r: text}, kit.has)
		var lesser := []
		for has: Dictionary in kit.lesser:
			lesser.append([Reach.new({r: text}, has), {}])
		for j: Dictionary in jumps_of(reach, r, kit):
			var plain := false
			for l: Array in lesser:
				if _joined(l[0], l[1], r, j.from, j.to):
					plain = true
			if not plain:
				j.kit = kit
				j.reach = reach
				found.append(j)
	if found.is_empty():
		return [0, [], []]
	var room := Room.from_text(text) if made_up else Room.from_file(World.room_path(r))
	arena.add_child(room)
	for c in room.get_children():
		if c is Enemy:
			c.queue_free()
	var first: Array = found[0].routes[0]
	var p := make_player(room, Vector2i(first[0], first[1]), {"glove": false, "delvers_pick": false})
	await frames(3)
	var tight := []
	var lost := []
	for j: Dictionary in found:
		var kit: Dictionary = j.kit
		p.abilities.boots = kit.has.get("boots", false)
		p.abilities.stride = kit.has.get("stride", false)
		var ways := 0
		for route: Array in j.routes:
			for way in WAYS.size():
				if ways < COMFORT and await play(j.reach, r, p, kit, route, j.to, way):
					ways += 1
		var what := "%s with %s: floor %s to floor %s (%d routes, first %s)" % [r, kit.name, j.from, j.to, j.count, j.routes[0]]
		if survey:
			print("  PLAYED %d ways: %s" % [ways, what])
		if ways == 0:
			lost.append(what)
		elif ways < COMFORT:
			tight.append(what)
	room.queue_free()
	await frames(2)
	return [found.size(), tight, lost]


func test_every_ability_jump_in_the_ordinary_rooms_is_made() -> void:
	var texts := _texts()
	var total := 0
	var rooms := 0
	var lost := []
	var tight := []
	var only := OS.get_environment("ABILITY_ROOMS")
	for r: String in texts:
		# A guardian's arena is played in its own test, with its guardian.
		if texts[r].contains("\nboss:"):
			continue
		if only != "" and not Array(only.split(",")).has(r):
			continue
		var t0 := Time.get_ticks_msec()
		var w: Array = await walk(r, texts[r])
		total += int(w[0])
		rooms += 1 if int(w[0]) > 0 else 0
		tight.append_array(w[1])
		lost.append_array(w[2])
		if OS.get_environment("ABILITY_SURVEY") != "":
			print("ROOM %s: %d jumps, %d tight, %d lost, %d ms" % [r, w[0], w[1].size(), w[2].size(), Time.get_ticks_msec() - t0])
	check(lost.is_empty(), "every jump the Boots, the Stride or water gives the checker is made by the real controller: lost %d %s" % [lost.size(), lost.slice(0, 8)])
	check(tight.is_empty(), "and in at least %d ways: tight %d %s" % [COMFORT, tight.size(), tight.slice(0, 8)])
	if OS.get_environment("ABILITY_SURVEY") != "":
		print("TOTAL %d jumps in %d rooms; lost %s; tight %s" % [total, rooms, lost, tight])
	# The walk can't quietly shrink: 162 jumps in 36 rooms when it was written.
	if only == "":
		check(total >= 145 and rooms >= 32, "the walk plays the whole map: %d jumps in %d rooms" % [total, rooms])


## A room of the test's own: a floor, a pit `gap` cells wide and far too deep to jump out
## of, a floor `rise` rows higher beyond it, and a ceiling `over` rows over the head at the
## landing's height (0 for open sky). With `pool` the near floor is a pool of deep water
## instead, its surface where the floor stood, and the far floor is its bank.
func _made_up(gap: int, rise: int, over: int, pool := false) -> String:
	var w := 12 + gap + 12
	var rows := []
	var floor_y := 16
	for y in 36:
		var row := ""
		for x in w:
			var c := "."
			if x == 0 or x == w - 1 or y == 0 or y >= 34:
				c = "#"
			elif x < 12 and y > floor_y:
				c = "a" if pool and x > 1 and y < floor_y + 7 else "#"
			elif x >= 12 + gap and y > floor_y - rise:
				c = "#"
			elif over > 0 and y <= floor_y - rise - Reach.HEAD - over:
				c = "#"
			row += c
		rows.append(row)
	return "\n".join(PackedStringArray(rows))


func _made_up_walk(kit: String, gap: int, rise: int, over := 0) -> Array:
	return await walk("made/up", _made_up(gap, rise, over, kit == "water"), true, kit)


func test_the_boots_envelope_is_made_to_its_edge() -> void:
	# The checker's furthest landings with the second jump, on bare ground: [pit, rows up].
	for shape: Array in [[1, 7], [2, 6], [4, 5], [5, 4], [5, 3], [6, 0]]:
		var w: Array = await _made_up_walk("boots", shape[0], shape[1])
		check(int(w[0]) > 0 and w[1].is_empty() and w[2].is_empty(), "a pit of %d and %d rows up: %s" % [shape[0], shape[1], w])


func test_the_stride_envelope_is_made_to_its_edge() -> void:
	# A jump and a dash at its top: three columns past the plain jump at every height.
	for shape: Array in [[4, 4], [6, 3], [7, 2], [7, 0]]:
		var w: Array = await _made_up_walk("stride", shape[0], shape[1])
		check(int(w[0]) > 0 and w[1].is_empty() and w[2].is_empty(), "a pit of %d and %d rows up: %s" % [shape[0], shape[1], w])


func test_the_boots_and_the_stride_together_are_made_to_their_edge() -> void:
	for shape: Array in [[4, 7], [5, 6], [7, 5], [9, 0]]:
		var w: Array = await _made_up_walk("boots and stride", shape[0], shape[1])
		check(int(w[0]) > 0 and w[1].is_empty() and w[2].is_empty(), "a pit of %d and %d rows up: %s" % [shape[0], shape[1], w])


func test_the_jump_out_of_water_is_made_to_its_edge() -> void:
	# A swimmer with his head out: three rows over his feet and three columns off, or two
	# rows and four columns.
	for shape: Array in [[2, 2], [3, 1], [3, 0]]:
		var w: Array = await _made_up_walk("water", shape[0], shape[1])
		check(int(w[0]) > 0 and w[1].is_empty() and w[2].is_empty(), "a pit of %d and a bank %d rows over the water: %s" % [shape[0], shape[1], w])



func test_a_roof_at_the_head_takes_the_strides_last_column() -> void:
	# A jump under a roof in the row over the head has no top to dash from. Played level:
	# eight columns with the Stride are lost there, and nine or ten with the Boots as well.
	# The checker no longer gives them, so the walk has nothing to lose; seven are made.
	for probe: Array in [["stride", 7, 0], ["boots and stride", 8, 0], ["boots and stride", 9, 0], ["stride", 7, 2]]:
		var text := _made_up(probe[1], probe[2], 1)
		var kit: Dictionary = KITS.filter(func(k: Dictionary) -> bool: return k.name == probe[0])[0]
		var reach := Reach.new({"made/up": text}, kit.has)
		var near := Reach.key("made/up", 11, 16)
		var far := Reach.key("made/up", 12 + int(probe[1]), 16 - int(probe[2]))
		check(not reach.neighbors(near).has(far), "%s: the checker gives no jump over a pit of %d under a roof at the head (%d rows up)" % [probe[0], probe[1], probe[2]])
		var open := Reach.new({"made/up": _made_up(probe[1], probe[2], 2)}, kit.has)
		check(open.neighbors(near).has(far), "%s: and gives it with one row more over the head" % [probe[0]])
		var w: Array = await _made_up_walk(probe[0], probe[1], probe[2], 2)
		check(int(w[0]) > 0 and w[1].is_empty() and w[2].is_empty(), "%s: where it is made: %s" % [probe[0], w])
	var short: Array = await _made_up_walk("stride", 6, 0, 1)
	check(int(short[0]) > 0 and short[1].is_empty() and short[2].is_empty(), "seven columns with the Stride are made under that roof: %s" % [short])
	var booted: Array = await _made_up_walk("boots", 6, 0, 1)
	check(int(booted[0]) > 0 and booted[1].is_empty() and booted[2].is_empty(), "and seven with the Boots: %s" % [booted])
