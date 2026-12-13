extends TestSuite
## The ordinary rooms' drops on the new movement (pass 722, design bible 6.16 and 14).
## The reach checker lets a fall begin anywhere a walk or a jump can put the body, and
## end straight under it: a walk off a ledge drifts up to four columns in the ledge's own
## row (`Reach.DROP_DRIFT`) and a jump falls from any cell of its envelope that has no
## floor. It asks that the column under that cell is clear. It does not ask how far a
## fall of one row carries, what stands in the slant between the ledge and the landing,
## or whether a jump fits under the ceiling over the gap. Here a scripted hero with no
## abilities plays every drop the checker leans on, in every room on the map that is not
## a guardian's: every pair of floors that the checker joins by a fall with a drift or a
## jump in it, and by nothing plainer.

## Cells the bot will not judge (the checker's other moves, with tests of their own).
const SPECIAL := "<>v@al\"f=b"
## How a drop is taken: run off the edge (0), jumped where he stands with Jump held this
## many frames, or (below zero) jumped at a run as he leaves his cell, held as many.
const WAYS := [0, 99, -99, 12, -6, 4]
## How many cells of his floor he takes for a run-up.
const RUN_UP := 3
## How many of a drop's ways must make it before it counts as comfortable.
const COMFORT := 2
## How many of the checker's routes between one floor and another the bot tries.
const ROUTES := 6
## A route's kind: the rise of its jump in rows, or one of these.
const WALK := -1
const THROUGH := -2


func _texts() -> Dictionary:
	var out := {}
	for zone: String in DirAccess.get_directories_at("res://levels"):
		if zone in World.OFF_MAP:
			continue
		for file: String in DirAccess.get_files_at("res://levels/" + zone):
			if file.ends_with(".room"):
				out[zone + "/" + file.trim_suffix(".room")] = FileAccess.get_file_as_string("res://levels/%s/%s" % [zone, file])
	return out


var _runs := {}


## The run of floor a cell stands in: [first column, last column, row].
func _run(reach: Reach, r: String, x: int, y: int) -> Vector3i:
	var k := Vector2i(x, y)
	if _runs.has(k):
		return _runs[k]
	var x0 := x
	var x1 := x
	while reach.standable(r, x0 - 1, y):
		x0 -= 1
	while reach.standable(r, x1 + 1, y):
		x1 += 1
	var run := Vector3i(x0, x1, y)
	for cx in range(x0, x1 + 1):
		_runs[Vector2i(cx, y)] = run
	return run


func _special(reach: Reach, r: String, x0: int, x1: int, y0: int, y1: int) -> bool:
	for y in range(y0, y1 + 1):
		for x in range(mini(x0, x1), maxi(x0, x1) + 1):
			if SPECIAL.contains(reach.ch(r, x, y)):
				return true
	return false


func _link(links: Dictionary, from: Vector3i, to: Vector3i) -> void:
	if from != to:
		if not links.has(from):
			links[from] = {}
		links[from][to] = true


func _add(reach: Reach, r: String, pairs: Dictionary, from: Vector3i, route: Array) -> void:
	var cx: int = route[4]
	var land: int = route[5]
	if land + 1 >= int(reach.rooms[r].size.y):
		return  # the foot of a door shaft is the room's edge, not a floor
	var to := _run(reach, r, cx, land)
	if to == from:
		return
	var k := str(from) + str(to)
	if not pairs.has(k):
		pairs[k] = {"from": from, "to": to, "routes": []}
	pairs[k].routes.append(route)


## Every drop in a room worth playing, as {"from": run, "to": run, "routes": [...]}: two
## floors the checker joins by a fall, and by no plain step off a ledge or through a
## one-way floor (a fall straight down beside the floor he left, which nothing can spoil).
## A route is [x, y, side, kind, cx, land]: the cell he leaves, the way he faces, how he
## leaves it (WALK, THROUGH a one-way floor, or a jump's rise in rows), the column he
## falls in and the row he lands in. `links` takes every pair of floors joined without a
## drift: the plain steps, and the jumps that land on a floor (tests/test_room_jumps.gd).
func drops_of(reach: Reach, r: String, links: Dictionary) -> Array:
	var size: Vector2i = reach.rooms[r].size
	var pairs := {}
	_runs = {}
	for y in size.y:
		for x in size.x:
			if y + 1 >= size.y or not reach.standable(r, x, y) or not reach.supported(r, x, y):
				continue
			var from := _run(reach, r, x, y)
			for s: int in [-1, 1]:
				# The checker's walk off a ledge (`Reach.neighbors`).
				if not reach.standable(r, x + s, y) and reach.body_clear(r, x + s, y):
					for dx in range(1, Reach.DROP_DRIFT + 1):
						var cx := x + s * dx
						if not reach.body_clear(r, cx, y):
							break
						var land := reach.drop(r, cx, y)
						if land > y:
							_add(reach, r, pairs, from, [x, y, s, WALK, cx, land])
				# The checker's jump that ends over no floor (`Reach._jump_from`).
				for rise: int in Reach.JUMP:
					var top := y - rise
					var open := true
					for yy in range(top - Reach.HEAD, y - Reach.HEAD):
						if not reach.clear(r, x, yy):
							open = false
					if not open:
						break
					for dx in range(1, int(Reach.JUMP[rise]) + 1):
						var cx := x + s * dx
						if not reach.body_clear(r, cx, top):
							break
						if reach.standable(r, cx, top):
							_link(links, from, _run(reach, r, cx, top))
							continue
						var land := reach.drop(r, cx, top)
						if land >= 0:
							_add(reach, r, pairs, from, [x, y, s, rise, cx, land])
			# Down and Jump through a one-way floor.
			if "-i".contains(reach.ch(r, x, y + 1)):
				var below := reach.drop(r, x, y + 1)
				if below > y:
					_add(reach, r, pairs, from, [x, y, 1, THROUGH, x, below])
	var out := []
	for k: String in pairs:
		var p: Dictionary = pairs[k]
		var routes: Array = p.routes
		# The plainest first: through the floor, a walk off, then the lowest and shortest jump.
		routes.sort_custom(func(a: Array, b: Array) -> bool:
			var ka: int = (int(a[3]) + 2) * 100 + absi(int(a[4]) - int(a[0])) * 10
			var kb: int = (int(b[3]) + 2) * 100 + absi(int(b[4]) - int(b[0])) * 10
			if ka != kb:
				return ka < kb
			return int(a[0]) * 2 + int(a[2]) < int(b[0]) * 2 + int(b[2]))
		var first: Array = routes[0]
		if int(first[3]) == THROUGH or (int(first[3]) == WALK and absi(int(first[4]) - int(first[0])) == 1):
			_link(links, p.from, p.to)
			continue
		# The bot will not judge a route past one of the checker's other moves.
		var plain := []
		for route: Array in routes:
			var top := int(route[1]) - maxi(int(route[3]), 0)
			if plain.size() < ROUTES and not _special(reach, r, route[0], route[4], top - Reach.HEAD - 1, maxi(int(route[5]), int(route[1])) + 1):
				plain.append(route)
		if plain.is_empty():
			continue
		p.routes = plain
		p.count = routes.size()
		out.append(p)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.from) + str(a.to) < str(b.from) + str(b.to))
	return out


## Whether the floor `to` is reached from the floor `from` over the links alone.
func _joined(links: Dictionary, from: Vector3i, to: Vector3i) -> bool:
	var seen := {from: true}
	var queue: Array[Vector3i] = [from]
	while not queue.is_empty():
		var a: Vector3i = queue.pop_back()
		if a == to:
			return true
		for b: Vector3i in links.get(a, {}):
			if not seen.has(b):
				seen[b] = true
				queue.append(b)
	return false


func _still(p: Player) -> void:
	p.input.move_x = 0
	p.input.down = false
	p.input.jump_pressed = false
	p.input.jump_held = false


## Plays one route one way. True when he stands on the floor `to`, unhurt.
func play(reach: Reach, r: String, p: Player, route: Array, to: Vector3i, way: int) -> bool:
	var x: int = route[0]
	var y: int = route[1]
	var s: int = route[2]
	var home := (y + 1.0) * Room.TILE
	var tx := int(route[4]) * Room.TILE + 8.0
	var ty := (to.z + 1.0) * Room.TILE
	# A run-up, where his floor gives one.
	var back := 0
	if way <= 0:
		while back < RUN_UP and reach.standable(r, x - s * (back + 1), y):
			back += 1
	# A ramp is a whole block to the checker: a landing on one stands somewhere down its face.
	var slack := float(Room.TILE) if "/\\".contains(reach.ch(r, int(route[4]), to.z + 1)) else 1.0
	_still(p)
	p.hp = p.max_hp
	p.velocity = Vector2.ZERO
	p.global_position = Vector2((x - s * back) * Room.TILE + 8.0, home)
	await frames(3)
	if not p.is_on_floor() or p.global_position.y < home - 1.0 or p.global_position.y > home + Room.TILE:
		return false
	var ok := false
	var left := false
	var airs := -1
	for f in 420:
		var pos := p.global_position
		if p.hp < p.max_hp or p.dead:
			break
		var grounded := p.is_on_floor()
		if grounded and (left or f > 2) and absf(pos.y - home) > 1.5 or (grounded and left):
			# Down: on the floor he was sent to, or somewhere else.
			ok = pos.y >= ty - 1.0 and pos.y <= ty + slack and pos.x >= to.x * Room.TILE - 2.0 and pos.x <= (to.y + 1.0) * Room.TILE + 2.0
			if ok or absf(pos.y - home) > 1.5 or way > 0 or airs >= 0:
				break
			left = false
		if not grounded:
			left = true
		_still(p)
		if grounded and not left:
			# Still on the floor he leaves: he runs to its edge, jumps as he leaves his
			# cell, or jumps where he stands.
			p.input.move_x = s
			var go := f == 0 if way > 0 else (pos.x - (x * Room.TILE + 8.0)) * s >= 2.0
			if way != 0 and go and airs < 0:
				p.input.jump_pressed = true
				airs = f
			p.input.jump_held = way != 0
			if f > 150:
				break
		else:
			p.input.jump_held = way != 0 and airs >= 0 and f - airs < absi(way)
			# In the air he steers for where he will be.
			var ahead := pos.x + p.velocity.x * 0.08
			p.input.move_x = 0 if absf(tx - ahead) < 2.0 else int(signf(tx - ahead))
		await frames(1)
	_still(p)
	return ok


## Plays every drop of a room, each until COMFORT ways have made it. Returns [drops,
## tight, lost], the last two as lists of text. `text` is a room of the test's own.
func walk(r: String, text: String, made_up := false) -> Array:
	var reach := Reach.new({r: text}, {})
	var links := {}
	var t0 := Time.get_ticks_msec()
	var ds := drops_of(reach, r, links).filter(func(d: Dictionary) -> bool: return not _joined(links, d.from, d.to))
	if OS.get_environment("DROP_SURVEY") != "":
		print("  FOUND %d drops in %d ms" % [ds.size(), Time.get_ticks_msec() - t0])
	if ds.is_empty():
		return [0, [], []]
	var room := Room.from_text(text) if made_up else Room.from_file(World.room_path(r))
	arena.add_child(room)
	for c in room.get_children():
		if c is Enemy:
			c.queue_free()
	var first: Array = ds[0].routes[0]
	var p := make_player(room, Vector2i(first[0], first[1]))
	await frames(3)
	var tight := []
	var lost := []
	var lost_pairs := []
	for d: Dictionary in ds:
		var ways := 0
		for route: Array in d.routes:
			for way: int in WAYS:
				if ways < COMFORT and await play(reach, r, p, route, d.to, way):
					ways += 1
		var what := "%s floor %s to floor %s (%d routes, first %s)" % [r, d.from, d.to, d.count, d.routes[0]]
		if OS.get_environment("DROP_SURVEY") != "":
			print("  PLAYED %d ways: %s" % [ways, what])
		if ways >= COMFORT:
			_link(links, d.from, d.to)
		else:
			d.ways = ways
			d.what = what
			lost_pairs.append(d)
	# A drop lost, or made one way only, where comfortable drops and plain steps join the
	# same floors is as good as made: the long way round is the way.
	for d: Dictionary in lost_pairs:
		if _joined(links, d.from, d.to):
			if OS.get_environment("DROP_SURVEY") != "":
				print("  JOINED: %s" % [d.what])
		elif int(d.ways) == 0:
			lost.append(d.what)
		else:
			tight.append(d.what)
	room.queue_free()
	await frames(2)
	return [ds.size(), tight, lost]


func test_every_drop_in_the_ordinary_rooms_is_made() -> void:
	var texts := _texts()
	var total := 0
	var rooms := 0
	var lost := []
	var tight := []
	for r: String in texts:
		# A guardian's arena is played in its own test, with its guardian.
		if texts[r].contains("\nboss:"):
			continue
		var only := OS.get_environment("DROP_ROOMS")
		if only != "" and not Array(only.split(",")).has(r):
			continue
		var t0 := Time.get_ticks_msec()
		var w: Array = await walk(r, texts[r])
		total += int(w[0])
		rooms += 1 if int(w[0]) > 0 else 0
		tight.append_array(w[1])
		lost.append_array(w[2])
		if OS.get_environment("DROP_SURVEY") != "":
			print("ROOM %s: %d drops, %d tight, %d lost, %d ms" % [r, w[0], w[1].size(), w[2].size(), Time.get_ticks_msec() - t0])
	check(lost.is_empty(), "every fall the checker joins two floors by is made by the real controller: lost %d %s" % [lost.size(), lost.slice(0, 8)])
	check(tight.is_empty(), "and in at least %d ways, walked or jumped: tight %d %s" % [COMFORT, tight.size(), tight.slice(0, 8)])
	if OS.get_environment("DROP_SURVEY") != "":
		print("TOTAL %d drops in %d rooms; lost %s; tight %s" % [total, rooms, lost, tight])
	# The walk can't quietly shrink: 58 drops in 26 rooms when it was written.
	if OS.get_environment("DROP_ROOMS") == "":
		check(total >= 50 and rooms >= 22, "the walk plays the whole map: %d drops in %d rooms" % [total, rooms])


## A room of the test's own: a floor, a pit `gap` cells wide and too deep to jump out of,
## a floor `fall` rows lower beyond it, and a ceiling `over` rows over the head on the
## near floor (0 for open sky).
func _made_up(gap: int, fall: int, over: int) -> String:
	var w := 10 + gap + 10
	var rows := []
	var floor_y := 8
	for y in 30:
		var row := ""
		for x in w:
			var c := "."
			if x == 0 or x == w - 1 or y == 0 or y >= 28:
				c = "#"
			elif x < 10 and y > floor_y:
				c = "#"
			elif x >= 10 + gap and y > floor_y + fall:
				c = "#"
			elif over > 0 and y <= floor_y - Reach.HEAD - over:
				c = "#"
			row += c
		rows.append(row)
	return "\n".join(PackedStringArray(rows))


func _made_up_walk(gap: int, fall: int, over: int) -> Array:
	return await walk("made/up", _made_up(gap, fall, over), true)


func test_a_ceiling_at_the_head_loses_a_drop_past_two_cells() -> void:
	# What the walk found in the Sapwell Deeps: four open cells and a floor one row down,
	# under a ceiling at the head. The checker jumps it; the real jump has nowhere to rise.
	var open: Array = await _made_up_walk(4, 1, 0)
	check(int(open[0]) > 0 and open[1].is_empty() and open[2].is_empty(), "under open sky four cells and a row down are made: %s" % [open])
	var low: Array = await _made_up_walk(4, 1, 1)
	check(int(low[0]) > 0 and not low[2].is_empty(), "under a ceiling at the head they are lost, and the walk says so: %s" % [low])
	var short: Array = await _made_up_walk(2, 1, 1)
	check(int(short[0]) > 0 and short[1].is_empty() and short[2].is_empty(), "two cells under that ceiling are run off and made: %s" % [short])


func test_a_drift_is_made_on_a_short_fall_and_a_long_one() -> void:
	# The checker's furthest drift off a ledge is four columns, whatever the fall: three
	# open cells and a floor one row down, eight rows down and fourteen.
	for fall: int in [1, 8, 14]:
		var w: Array = await _made_up_walk(3, fall, 0)
		check(int(w[0]) > 0 and w[1].is_empty() and w[2].is_empty(), "three cells and %d rows down: %s" % [fall, w])


func test_the_sapwell_deeps_chest_shelf_is_reached() -> void:
	# The platform under the roof runs to two cells from the chest's shelf (it stood four off).
	var text := FileAccess.get_file_as_string("res://levels/heartwood/sapwell_deeps.room")
	var w: Array = await walk("heartwood/sapwell_deeps", text)
	check(int(w[0]) > 0 and w[1].is_empty() and w[2].is_empty(), "every drop of the room is made: %s" % [w])
	var reach := Reach.new({"heartwood/sapwell_deeps": text}, {})
	var links := {}
	var shelf := false
	for d: Dictionary in drops_of(reach, "heartwood/sapwell_deeps", links):
		var to: Vector3i = d.to
		var first: Array = d.routes[0]
		if to.z == 8 and to.y >= 35 and absi(int(first[4]) - int(first[0])) <= 3:
			shelf = true
	check(shelf, "and the shelf with the chest is one of them, three columns' drift off the platform")


## How many ways the hero makes the Spire Stair's step from the plank under the conduit floor
## (columns 16 to 22) down to the plank east of it, in the room as `text` lays it.
func _spire_stair_ways(text: String) -> int:
	var r := "spires/spire_stair"
	var reach := Reach.new({r: text}, {})
	var step := {}
	for d: Dictionary in drops_of(reach, r, {}):
		if d.from == Vector3i(16, 22, 24) and int(d.to.z) == 25 and int(d.to.y) == 31:
			step = d
	if step.is_empty():
		return -1
	var room := Room.from_text(text)
	arena.add_child(room)
	for c in room.get_children():
		if c is Enemy:
			c.queue_free()
	var p := make_player(room, Vector2i(22, 24))
	await frames(3)
	var ways := 0
	for route: Array in step.routes:
		for way: int in WAYS:
			if await play(reach, r, p, route, step.to, way):
				ways += 1
	room.queue_free()
	await frames(2)
	return ways


func test_the_spire_stairs_step_under_its_roof_is_run_off() -> void:
	# The lower plank runs to two cells from the upper (pass 724). It stood four off and a row
	# down, under the conduit floor at the hero's head: the checker jumped it, the real jump
	# had nowhere to rise, and only the long way round joined the two (pass 722's survey).
	var text := FileAccess.get_file_as_string("res://levels/spires/spire_stair.room")
	var ways: int = await _spire_stair_ways(text)
	check(ways >= COMFORT, "the step east off the plank under the roof is made in two ways or more (%d)" % ways)
	var old := text.replace("#........................-------.......#", "#..........................-----.......#")
	check(old != text, "the lower plank is seven tiles long")
	var before: int = await _spire_stair_ways(old)
	check(before == 0, "and four cells off, as it stood, the step is lost every way (%d)" % before)
