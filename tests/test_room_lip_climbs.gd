extends TestSuite
## The last two moves of the ordinary rooms' walk on the new movement (pass 724, design bible
## 6.3, 6.16 and 14), both of the Climbing Glove with something more:
##
## - **The Boots' way back over a wall's lip.** A wall gives one jump, thrown away from it. With
##   the Featherstep Boots the checker lets the second jump carry the hero back over the lip of
##   the wall he jumped from (`Reach._climb`, `Reach.BOOT_WALL_RISE`): up to five rows over the
##   catch, one or two columns in. Here a scripted hero plays every ledge the checker reaches
##   that way and that no lesser kit's checker joins inside the room.
## - **The ceiling doors a climb reaches.** A catch or a wall jump that puts the feet within
##   three rows of the room's top under a ceiling door goes through it (`Reach._climb`). Here
##   the hero plays every ceiling door the checker gives a floor by a climb and by nothing
##   plainer: he must touch the door, as `World` asks, unhurt.

## Cells the bot will not judge (the checker's other moves, with tests of their own).
const SPECIAL := "<>v@al\"f=b|"
## How a wall jump is timed (as in tests/test_room_climbs.gd).
const KICKS := ["top", "row", "late"]
## The speed of his rise or fall (px/s, down is positive) at which the second jump is pressed:
## about the top of the wall jump, or on the way back down to the wall, which is the way under
## a roof (there a second jump at the top strikes the roof out from the wall and is spent).
const SECONDS := [0.0, 160.0, -60.0, 240.0, 80.0]
## How many of a move's ways must make it before it counts as comfortable.
const COMFORT := 2
## How many of the checker's routes for one move the bot tries.
const ROUTES := 6
## The kits the lip is checked against: a ledge is the lip's to play where none joins it.
const LESSER := [{}, {"glove": true}, {"boots": true}]


func _texts() -> Dictionary:
	var out := {}
	for zone: String in DirAccess.get_directories_at("res://levels"):
		if zone in World.OFF_MAP:
			continue
		for file: String in DirAccess.get_files_at("res://levels/" + zone):
			if file.ends_with(".room"):
				out[zone + "/" + file.trim_suffix(".room")] = FileAccess.get_file_as_string("res://levels/%s/%s" % [zone, file])
	return out


## The run of floor a cell stands in: [first column, last column, row].
func _run(reach: Reach, r: String, x: int, y: int) -> Vector3i:
	var x0 := x
	var x1 := x
	while reach.standable(r, x0 - 1, y):
		x0 -= 1
	while reach.standable(r, x1 + 1, y):
		x1 += 1
	return Vector3i(x0, x1, y)


func _special(reach: Reach, r: String, x0: int, x1: int, y0: int, y1: int) -> bool:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if SPECIAL.contains(reach.ch(r, x, y)):
				return true
	return false


## Every chain of catches the checker's climb takes from the floor cell (x, y), shortest
## first: each a list of catches (column, feet row, wall side), as `Reach._climb` walks them.
func _chains(reach: Reach, r: String, x: int, y: int) -> Array:
	var out := []
	for cx: int in [x, x - 1, x + 1]:
		for lift in range(0, 5):
			var y0 := y - lift
			if not reach.body_clear(r, cx, y0) or not reach.body_clear(r, x, y0):
				break
			for s: int in [-1, 1]:
				if not reach._wall_beside(r, cx, y0, s):
					continue
				var c0 := Vector3i(cx, y0, s)
				var chains := {c0: [c0]}
				var queue: Array[Vector3i] = [c0]
				var at := 0
				while at < queue.size():
					var c: Vector3i = queue[at]
					at += 1
					out.append(chains[c])
					for rise in range(0, Reach.WALL_RISE + 1):
						var top := c.y - rise
						if not reach.body_clear(r, c.x, top) or reach._body_hurts(r, c.x, top):
							break
						for dx in range(0, Reach.SHAFT_ACROSS + 1):
							var nx := c.x - c.z * dx
							if not reach.body_clear(r, nx, top) or reach._body_hurts(r, nx, top):
								break
							if reach._wall_beside(r, nx, top, -c.z):
								var next := Vector3i(nx, top, -c.z)
								if not chains.has(next):
									chains[next] = chains[c] + [next]
									queue.append(next)
								break
	return out


func _floor_cells(reach: Reach, r: String) -> Array:
	var size: Vector2i = reach.rooms[r].size
	var out := []
	for y in size.y:
		for x in size.x:
			if y + 1 < size.y and reach.standable(r, x, y) and reach.solid(r, x, y + 1) and not SPECIAL.contains(reach.ch(r, x, y)):
				out.append(Vector2i(x, y))
	return out


func _box(chain: Array, x: int, lx: int) -> Vector3i:
	var x0 := mini(x, lx)
	var x1 := maxi(x, lx)
	var y0 := 9999
	for c: Vector3i in chain:
		x0 = mini(x0, c.x)
		x1 = maxi(x1, c.x)
		y0 = mini(y0, c.y)
	return Vector3i(x0, x1, y0)


func _sorted(pairs: Dictionary) -> Array:
	var out := []
	for k: String in pairs:
		var p: Dictionary = pairs[k]
		var routes: Array = p.routes.values()
		# The plainest first: fewest walls, then a start under the wall, then the highest catch.
		routes.sort_custom(func(a: Array, b: Array) -> bool:
			var ca: Array = a[2]
			var cb: Array = b[2]
			if ca.size() != cb.size():
				return ca.size() < cb.size()
			var da: int = absi(int(a[0]) - int(ca[0].x)) * 100 + int(ca[ca.size() - 1].y)
			var db: int = absi(int(b[0]) - int(cb[0].x)) * 100 + int(cb[cb.size() - 1].y)
			if da != db:
				return da < db
			return int(a[0]) < int(b[0]))
		p.count = routes.size()
		p.routes = routes
		out.append(p)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ca: int = a.routes[0][2].size()
		var cb: int = b.routes[0][2].size()
		if ca != cb:
			return ca < cb
		return str(a.from) + str(a.to) < str(b.from) + str(b.to))
	return out


## Every ledge of a room that the checker reaches over a wall's lip with the Glove and the
## Boots, as {"from": run, "to": run, "routes": [...]}. A route is [x, y, chain, lx, ly]: the
## floor cell he jumps from, the catches in order and the cell he lands in, on the wall the
## last catch is on.
func lips_of(reach: Reach, r: String) -> Array:
	var pairs := {}
	for cell: Vector2i in _floor_cells(reach, r):
		var from := _run(reach, r, cell.x, cell.y)
		for chain: Array in _chains(reach, r, cell.x, cell.y):
			var c: Vector3i = chain[chain.size() - 1]
			for rise in range(1, Reach.BOOT_WALL_RISE + 1):
				var top := c.y - rise
				if not reach.body_clear(r, c.x, top) or reach._body_hurts(r, c.x, top):
					break
				for dx in range(1, 3):
					var nx := c.x + c.z * dx
					if not reach.body_clear(r, nx, top):
						break
					if not reach.standable(r, nx, top):
						continue
					if not reach.solid(r, nx, top + 1) and not "-i".contains(reach.ch(r, nx, top + 1)):
						continue
					var to := _run(reach, r, nx, top)
					if to == from:
						continue
					var box := _box(chain, cell.x, nx)
					if _special(reach, r, mini(box.x, to.x), maxi(box.y, to.y), mini(box.z, top) - Reach.HEAD - 5, maxi(cell.y, top) + 1):
						continue
					var k := "%s>%s" % [from, to]
					if not pairs.has(k):
						pairs[k] = {"from": from, "to": to, "routes": {}}
					var walls := ""
					for w: Vector3i in chain:
						walls += "%d%s" % [w.x, "e" if w.z > 0 else "w"]
					var rk := "%d|%s|%d" % [cell.x, walls, nx]
					var routes: Dictionary = pairs[k].routes
					if not routes.has(rk) or int(routes[rk][2][chain.size() - 1].y) > c.y:
						routes[rk] = [cell.x, cell.y, chain, nx, top]
	return _sorted(pairs)


## Whether a plain jump from somewhere in `flood` goes into ceiling door `n` (`Reach._add_doors`).
func _jumped_into(reach: Reach, r: String, flood: Dictionary, n: int) -> bool:
	for k: String in flood:
		var at := Reach.unkey(k)
		var x: int = at[1]
		var y: int = at[2]
		if at[0] != r or reach.ch(r, x, 0) != str(n) or y - Reach.HEAD - 4 > 0:
			continue
		var yy := y - Reach.BODY_ROWS
		while yy >= 0 and reach.clear(r, x, yy):
			yy -= 1
		if yy < 0:
			return true
	return false


## Every ceiling door of a room that the checker gives a floor by a climb, as {"from": run,
## "door": n, "routes": [...]}. A route is [x, y, chain, lx, ly]: the floor cell he jumps
## from, the catches in order, and the cell under the door his last wall jump rises to.
func doors_of(reach: Reach, r: String) -> Array:
	var pairs := {}
	var doors: Dictionary = reach.rooms[r].doors
	for cell: Vector2i in _floor_cells(reach, r):
		var from := _run(reach, r, cell.x, cell.y)
		for chain: Array in _chains(reach, r, cell.x, cell.y):
			var c: Vector3i = chain[chain.size() - 1]
			var d := reach.ch(r, c.x, 0)
			if not Room.DOOR_CHARS.contains(d) or not doors.has(int(d)) or doors[int(d)].edge != "top":
				continue
			for rise in range(0, Reach.WALL_RISE + 1):
				var top := c.y - rise
				if not reach.body_clear(r, c.x, top) or reach._body_hurts(r, c.x, top):
					break
				if top > 3:
					continue
				var box := _box(chain, cell.x, c.x)
				if _special(reach, r, box.x, box.y, 0, cell.y + 1):
					break
				var k := "%s>%s" % [from, d]
				if not pairs.has(k):
					pairs[k] = {"from": from, "door": int(d), "to": Vector3i(c.x, c.x, top), "routes": {}}
				var walls := ""
				for w: Vector3i in chain:
					walls += "%d%s" % [w.x, "e" if w.z > 0 else "w"]
				var rk := "%d|%s" % [cell.x, walls]
				var routes: Dictionary = pairs[k].routes
				if not routes.has(rk):
					routes[rk] = [cell.x, cell.y, chain, c.x, top]
				break
	return _sorted(pairs)


var _trace := false


func _still(p: Player) -> void:
	p.input.move_x = 0
	p.input.down = false
	p.input.jump_pressed = false
	p.input.jump_held = false
	p.input.dash_pressed = false


## Plays one route one way: the climb as tests/test_room_climbs.gd plays it, then, off the
## last wall, either the second jump back over that wall's lip (`door` 0: true when he stands
## on the ledge `to`) or the rise into ceiling door `door` (true when he touches it). Unhurt.
func play(room: Room, p: Player, route: Array, to: Vector3i, door: int, kick: String, second_at: float) -> bool:
	var x: int = route[0]
	var y: int = route[1]
	var chain: Array = route[2]
	var tx := int(route[3]) * Room.TILE + 8.0
	var ty := (to.z + 1.0) * Room.TILE
	var gate := Rect2()
	if door > 0:
		gate = room.doors[door].rect
		tx = gate.get_center().x
	_still(p)
	p.hp = p.max_hp
	p.velocity = Vector2.ZERO
	p.global_position = Vector2(x * Room.TILE + 8.0, (y + 1.0) * Room.TILE)
	await frames(3)
	if not p.is_on_floor() or absf(p.global_position.y - (y + 1.0) * Room.TILE) > Room.TILE:
		return false
	var at := 0          # the catch he is going for
	var touched := -1    # the frame he met its wall, once ready to jump from it
	var kicked := -1     # the frame of the last wall jump
	var second := false
	var ok := false
	for f in 300:
		var pos := p.global_position
		if p.hp < p.max_hp or p.dead:
			break
		if door > 0 and gate.intersects(p.body_rect()):
			ok = true
			break
		p.input.jump_pressed = f == 0
		if f > 2 and p.is_on_floor():
			ok = door == 0 and absf(pos.y - ty) <= 1.0 and pos.x >= to.x * Room.TILE - 1.0 and pos.x <= (to.y + 1) * Room.TILE + 1.0
			break
		if at < chain.size():
			var c: Vector3i = chain[at]
			var over := (pos.x - (c.x * Room.TILE + 8.0)) * c.z
			p.input.move_x = c.z if at > 0 or over < -1.0 or pos.y <= (c.y + 1.0) * Room.TILE + 8.0 else 0
			p.input.jump_held = true
			var chimney: bool = (at + 1 < chain.size() and int(chain[at + 1].x) == c.x) or (at > 0 and int(chain[at - 1].x) == c.x)
			var side := p.wall_dir if chimney else c.z
			if side != 0 and p.wall_dir == side and not p.is_on_floor() and not p.wall_spent(side):
				var ready := false
				match kick:
					"top":
						ready = p.velocity.y >= -60.0
					"late":
						ready = p.velocity.y >= 0.0
					_:
						ready = pos.y <= (c.y + 1.0) * Room.TILE or p.velocity.y >= 0.0
				if ready and touched < 0:
					touched = f
				if touched >= 0 and f - touched >= (6 if kick == "late" else 0):
					p.input.jump_pressed = true
					at += 1
					touched = -1
					kicked = f
					if at < chain.size():
						p.input.move_x = int(chain[at].z)
					else:
						# The last wall: he leans on it still, to come back to it.
						p.input.move_x = c.z
		else:
			p.input.jump_held = true
			var last: Vector3i = chain[chain.size() - 1]
			if door > 0:
				var ahead := pos.x + p.velocity.x * 0.08
				p.input.move_x = 0 if absf(tx - ahead) < 2.0 else int(signf(tx - ahead))
			else:
				# Back to the wall and over its lip; once his feet are over the ledge, for the landing.
				var ahead := pos.x + p.velocity.x * 0.08
				p.input.move_x = last.z if pos.y > ty else (0 if absf(tx - ahead) < 2.0 else int(signf(tx - ahead)))
				if not second and f - kicked > 2 and p.velocity.y >= second_at and p.has_double_jump:
					p.input.jump_pressed = true
					second = true
		if _trace and (f % 4 == 0 or p.input.jump_pressed):
			print("    f%d pos %.0f,%.0f cell %d,%d vel %.0f,%.0f wall %d at %d %s" % [f, pos.x, pos.y, int(pos.x / 16), int(pos.y / 16) - 1, p.velocity.x, p.velocity.y, p.wall_dir, at, "JUMP" if p.input.jump_pressed else ""])
		await frames(1)
	if _trace:
		print("    end pos %.0f,%.0f floor %s hp %d ok %s" % [p.global_position.x, p.global_position.y, p.is_on_floor(), p.hp, ok])
	_still(p)
	return ok


func _joined(lesser: Array, r: String, from: Vector3i, to: Vector3i) -> bool:
	for l: Array in lesser:
		var reach: Reach = l[0]
		var floods: Dictionary = l[1]
		if not floods.has(from):
			floods[from] = reach._flood(Reach.key(r, from.x, from.z))
		for x in range(to.x, to.y + 1):
			if floods[from].has(Reach.key(r, x, to.z)):
				return true
	return false


## Plays every lip and every climbed ceiling door of a room, each until COMFORT ways have
## made it. Returns [lips, doors, tight, lost], the last two as lists of text. `text` is a
## room of the test's own when `made_up`.
func walk(r: String, text: String, made_up := false) -> Array:
	var survey := OS.get_environment("LIP_SURVEY") != ""
	var both := Reach.new({r: text}, {"glove": true, "boots": true})
	var glove := Reach.new({r: text}, {"glove": true})
	var lesser := []
	for has: Dictionary in LESSER:
		lesser.append([Reach.new({r: text}, has), {}])
	var lips := []
	for l: Dictionary in lips_of(both, r):
		if not _joined(lesser, r, l.from, l.to):
			lips.append(l)
	var doors := []
	var has_top := false
	for n: int in glove.rooms[r].doors:
		has_top = has_top or glove.rooms[r].doors[n].edge == "top"
	if has_top:
		var plain: Array = lesser[0]
		for d: Dictionary in doors_of(glove, r):
			var from: Vector3i = d.from
			if not plain[1].has(from):
				plain[1][from] = plain[0]._flood(Reach.key(r, from.x, from.z))
			if not _jumped_into(plain[0], r, plain[1][from], d.door):
				doors.append(d)
	if lips.is_empty() and doors.is_empty():
		return [0, 0, [], []]
	var room := Room.from_text(text) if made_up else Room.from_file(World.room_path(r))
	arena.add_child(room)
	for c in room.get_children():
		if c is Enemy:
			c.queue_free()
	var first: Array = (lips + doors)[0].routes[0]
	var p := make_player(room, Vector2i(first[0], first[1]), {"glove": true, "boots": true, "delvers_pick": false})
	await frames(3)
	var tight := []
	var lost := []
	# A floor some higher floor of the same climb is made from is as good as made: [from, to] made.
	var made := {}
	for move: Dictionary in lips + doors:
		var door: int = move.get("door", 0)
		p.abilities.boots = door == 0
		var ways := 0
		var routes: Array = move.routes
		for i in mini(ROUTES, routes.size()):
			var route: Array = routes[i if routes.size() <= ROUTES else i * (routes.size() - 1) / (ROUTES - 1)]
			for kick: String in KICKS:
				for second_at: float in (SECONDS if door == 0 else [0.0]):
					if ways < COMFORT and await play(room, p, route, move.to, door, kick, second_at):
						ways += 1
		var what := "%s floor %s %s (%d routes, first %s)" % [r, move.from, ("into ceiling door %d" % door) if door > 0 else ("over the lip to ledge %s" % move.to), routes.size(), routes[0]]
		if survey:
			print("  PLAYED %d ways: %s" % [ways, what])
		move.what = what
		move.ways = ways
		if ways > 0:
			made["%s>%s" % [move.from, door if door > 0 else move.to]] = true
		if ways == 0 and OS.get_environment("LIP_TRACE") != "":
			_trace = true
			print("TRACE ", what)
			await play(room, p, routes[0], move.to, door, "top", 0.0)
			_trace = false
	# A move lost from a low floor is as good as made when the Glove's checker climbs from that
	# floor to one the move is made from (those climbs are played in tests/test_room_climbs.gd).
	var floods := {}
	for move: Dictionary in lips + doors:
		if int(move.ways) >= COMFORT:
			continue
		var from: Vector3i = move.from
		if not floods.has(from):
			floods[from] = glove._flood(Reach.key(r, from.x, from.z))
		var goal := str(int(move.door) if move.has("door") else move.to)
		var by_way := false
		for other: Dictionary in lips + doors:
			var of: Vector3i = other.from
			var other_goal := str(int(other.door) if other.has("door") else other.to)
			if other != move and int(other.ways) >= COMFORT and other_goal == goal and floods[from].has(Reach.key(r, of.x, of.z)):
				by_way = true
		if by_way:
			continue
		if int(move.ways) == 0:
			lost.append(move.what)
		else:
			tight.append(move.what)
	room.queue_free()
	await frames(2)
	return [lips.size(), doors.size(), tight, lost]


func test_every_lip_and_climbed_ceiling_door_in_the_ordinary_rooms_is_made() -> void:
	var texts := _texts()
	var lips := 0
	var doors := 0
	var rooms := 0
	var lost := []
	var tight := []
	var only := OS.get_environment("LIP_ROOMS")
	for r: String in texts:
		# A guardian's arena is played in its own test, with its guardian.
		if texts[r].contains("\nboss:"):
			continue
		if only != "" and not Array(only.split(",")).has(r):
			continue
		var t0 := Time.get_ticks_msec()
		var w: Array = await walk(r, texts[r])
		lips += int(w[0])
		doors += int(w[1])
		rooms += 1 if int(w[0]) + int(w[1]) > 0 else 0
		tight.append_array(w[2])
		lost.append_array(w[3])
		if OS.get_environment("LIP_SURVEY") != "":
			print("ROOM %s: %d lips, %d doors, %d tight, %d lost, %d ms" % [r, w[0], w[1], w[2].size(), w[3].size(), Time.get_ticks_msec() - t0])
			for t: String in w[2]:
				print("  TIGHT ", t)
			for t: String in w[3]:
				print("  LOST ", t)
	check(lost.is_empty(), "every lip and every climbed ceiling door the checker takes is made by the real controller: lost %d %s" % [lost.size(), lost.slice(0, 6)])
	check(tight.is_empty(), "and in at least %d ways: tight %d %s" % [COMFORT, tight.size(), tight.slice(0, 6)])
	if OS.get_environment("LIP_SURVEY") != "":
		print("TOTAL %d lips and %d doors in %d rooms" % [lips, doors, rooms])
	# The walk can't quietly shrink: 4 lips and 1 door in 5 rooms when it was written,
	# 3 in 4 since the Windloft's lip has a ladder up it (2026-12-28).
	if only == "":
		check(lips >= 3 and doors >= 1 and rooms >= 4, "the walk plays the whole map: %d lips and %d doors in %d rooms" % [lips, doors, rooms])


## A room of the test's own: a floor and, east of it, a lone wall `high` rows tall with a
## broad top. With `spare` >= 0 a roof lies over the whole room, that many rows over the head
## of a hero standing on the wall's top.
func _wall(high: int, spare := -1) -> String:
	var rows := []
	var top := 29 - high
	for y in 40:
		var row := ""
		for x in 26:
			var c := "."
			if x == 0 or x == 25 or y == 0 or y >= 30:
				c = "#"
			elif x >= 13 and y > top:
				c = "#"
			elif spare >= 0 and y <= top - Reach.BODY_ROWS - spare:
				c = "#"
			row += c
		rows.append(row)
	return "\n".join(PackedStringArray(rows))


## A room of the test's own: a hall six rows high under a flue `wide` columns wide and
## fifteen rows tall, with ceiling door 2 across its top.
func _flue(wide: int) -> String:
	var rows := []
	for y in 26:
		var row := ""
		for x in 20:
			var c := "#"
			if x == 0 or x == 19 or y >= 22:
				c = "#"
			elif y >= 16:
				c = "."
			elif x >= 8 and x < 8 + wide:
				c = "2" if y == 0 else "."
			row += c
		rows.append(row)
	return "door: 2, made/other, 1\n---\n" + "\n".join(PackedStringArray(rows))


func test_the_lip_of_a_lone_wall_is_made_to_its_edge() -> void:
	# A ground jump, a wall jump and the second jump (6.3): the checker takes a catch four
	# rows up and five more, a wall of nine. The Boots alone clear seven.
	for high: int in [8, 9]:
		var w: Array = await walk("made/up", _wall(high), true)
		check(int(w[0]) == 1 and w[2].is_empty() and w[3].is_empty(), "a lone wall %d rows tall is climbed over its lip: %s" % [high, w])
	var both := Reach.new({"made/up": _wall(10)}, {"glove": true, "boots": true})
	var seen := both._flood(Reach.key("made/up", 12, 29))
	check(not seen.has(Reach.key("made/up", 13, 19)), "the checker takes no wall of ten")
	for kit: Dictionary in LESSER:
		var less := Reach.new({"made/up": _wall(8)}, kit)
		check(not less._flood(Reach.key("made/up", 12, 29)).has(Reach.key("made/up", 13, 21)), "a wall of eight is past the kit %s" % [kit])


func test_the_lip_is_made_under_a_roof_by_a_late_second_jump() -> void:
	# The same walls under a roof: resting on the head of a hero stood on the wall's top, and
	# one and two rows over it. On his head, a second jump at the top of the wall jump strikes
	# the roof out from the wall and he falls short of the lip; pressed as he falls back to the
	# wall (160 to 240 px/s down) it carries his feet over it. The walk plays both.
	for high: int in [8, 9]:
		for spare: int in [0, 1, 2]:
			var w: Array = await walk("made/up", _wall(high, spare), true)
			check(int(w[0]) == 1 and w[2].is_empty() and w[3].is_empty(), "a wall of %d under a roof %d rows over the head is climbed over its lip: %s" % [high, spare, w])
	# What the late jump is for: under the roof on his head, no second jump at the top makes it.
	var text := _wall(9, 0)
	var both := Reach.new({"made/up": text}, {"glove": true, "boots": true})
	var lip: Dictionary = lips_of(both, "made/up")[0]
	var room := Room.from_text(text)
	arena.add_child(room)
	var p := make_player(room, Vector2i(12, 29), {"glove": true, "boots": true})
	await frames(3)
	var early := 0
	var late := 0
	for kick: String in KICKS:
		early += 1 if await play(room, p, lip.routes[0], lip.to, 0, kick, 0.0) else 0
		late += 1 if await play(room, p, lip.routes[0], lip.to, 0, kick, 160.0) else 0
	check(early == 0, "under a roof on the head a second jump at the top is lost however the wall jump is timed (%d of 3 made)" % early)
	check(late == 3, "and one pressed on the way back to the wall is made however it is timed (%d of 3)" % late)


func test_a_ceiling_door_over_a_flue_is_climbed_into() -> void:
	# Two facing walls three columns apart, five, and one (a chimney): the climb ends in the door.
	for wide: int in [3, 5, 1]:
		var w: Array = await walk("made/up", _flue(wide), true)
		check(int(w[1]) == 1 and w[2].is_empty() and w[3].is_empty(), "a flue %d wide is climbed into the door at its top: %s" % [wide, w])

