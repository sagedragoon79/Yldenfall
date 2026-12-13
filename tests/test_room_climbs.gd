extends TestSuite
## The ordinary rooms' wall climbs on the new movement (pass 721, design bible 6.3, 6.16 and 14).
## Since 2026-12-10 a wall gives one jump, so a climb is a wall and a ledge, or two walls
## facing each other. The reach checker models it in tiles (`Reach._climb`): a catch up to
## four rows over the floor, a wall jump that rises up to four rows more and lands up to
## six columns off (`Reach.WALL_LAND`), or crosses up to seven columns to a facing wall and
## jumps again. Here a scripted hero with the Climbing Glove alone plays every climb the
## checker leans on, in every room on the map that is not a guardian's: every ledge that
## the checker reaches from a floor by a climb and by nothing plainer.

## Cells the bot will not judge (the checker's other moves, with tests of their own).
const SPECIAL := "<>v@al\"f=b"
## How the wall jump is timed: at the top of the rise, a moment into the cling, or at the
## row where the checker's model catches the wall.
const KICKS := ["top", "late", "row"]
## How many frames Jump is held after the last wall jump (99: to the top).
const HOLDS := [99, 8]
## How many of a climb's ways must make it before it counts as comfortable.
const COMFORT := 2
## How many of the checker's routes between one floor and one ledge the bot tries.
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


## Every climb in a room worth playing, as {"from": run, "to": run, "routes": [...]}: a
## ledge the checker reaches from a floor by a climb (`glove`), and by nothing plainer
## (`plain`, the same room with no abilities). A route is [x, y, catches, lx, ly]: the
## floor cell he jumps from, the checker's catches in order (column, feet row, wall side)
## and the cell he lands in.
func climbs_of(glove: Reach, plain: Reach, r: String) -> Array:
	var size: Vector2i = glove.rooms[r].size
	var floods := {}
	var pairs := {}
	for y in size.y:
		for x in size.x:
			if y + 1 >= size.y or not glove.standable(r, x, y) or not glove.solid(r, x, y + 1):
				continue
			var from := _run(glove, r, x, y)
			if not floods.has(from):
				floods[from] = plain.reachable(Reach.key(r, x, y))
			var flood: Dictionary = floods[from]
			for cx: int in [x, x - 1, x + 1]:
				for lift in range(0, 5):
					var y0 := y - lift
					if not glove.body_clear(r, cx, y0) or not glove.body_clear(r, x, y0):
						break
					for s: int in [-1, 1]:
						if glove._wall_beside(r, cx, y0, s):
							_routes(glove, r, x, y, Vector3i(cx, y0, s), flood, from, pairs)
	var out := []
	for k: String in pairs:
		var p: Dictionary = pairs[k]
		var routes: Array = p.routes.values()
		# The plainest first: fewest walls, then a start under the wall, then the nearest landing.
		routes.sort_custom(func(a: Array, b: Array) -> bool:
			var ca: Array = a[2]
			var cb: Array = b[2]
			if ca.size() != cb.size():
				return ca.size() < cb.size()
			var da: int = absi(int(a[0]) - int(ca[0].x)) * 10 + absi(int(a[3]) - int(ca[ca.size() - 1].x))
			var db: int = absi(int(b[0]) - int(cb[0].x)) * 10 + absi(int(b[3]) - int(cb[cb.size() - 1].x))
			return da < db)
		p.routes = routes
		out.append(p)
	# The shortest climbs first, so a long one can be made of them.
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ca: int = a.routes[0][2].size()
		var cb: int = b.routes[0][2].size()
		if ca != cb:
			return ca < cb
		return str(a.from) + str(a.to) < str(b.from) + str(b.to))
	return out


## Whether the ledge `to` is reached from the floor `from` by plain movement and the climbs
## already made (`made`: run -> runs): a long climb the checker takes in one go is as good
## when it is two climbs with a ledge between them.
func _joined(plain: Reach, r: String, from: Vector3i, to: Vector3i, made: Dictionary, floods: Dictionary) -> bool:
	var seen := {from: true}
	var queue: Array[Vector3i] = [from]
	while not queue.is_empty():
		var a: Vector3i = queue.pop_back()
		if not floods.has(a):
			floods[a] = plain.reachable(Reach.key(r, a.x, a.z))
		var flood: Dictionary = floods[a]
		for x in range(to.x, to.y + 1):
			if flood.has(Reach.key(r, x, to.z)):
				return true
		for b: Vector3i in made.get(a, []):
			if not seen.has(b):
				seen[b] = true
				queue.append(b)
		# Any ledge a made climb lands on that plain movement reaches from here.
		for m: Vector3i in made:
			if not seen.has(m) and flood.has(Reach.key(r, m.x, m.z)):
				seen[m] = true
				queue.append(m)
	return false


## The checker's climb from one catch (`Reach._climb`, with the way kept): every landing
## off every wall it leads to, shortest chain of walls first.
func _routes(reach: Reach, r: String, x: int, y: int, c0: Vector3i, flood: Dictionary, from: Vector3i, pairs: Dictionary) -> void:
	var chains := {c0: [c0]}
	var queue: Array[Vector3i] = [c0]
	var at := 0
	while at < queue.size():
		var c: Vector3i = queue[at]
		at += 1
		var chain: Array = chains[c]
		for rise in range(0, Reach.WALL_RISE + 1):
			var top := c.y - rise
			if not reach.body_clear(r, c.x, top) or reach._body_hurts(r, c.x, top):
				break
			for dx in range(0, Reach.SHAFT_ACROSS + 1):
				var nx := c.x - c.z * dx
				if not reach.body_clear(r, nx, top) or reach._body_hurts(r, nx, top):
					break
				if dx > 0 and dx <= int(Reach.WALL_LAND[rise]):
					var land := top if reach.standable(r, nx, top) else reach.drop(r, nx, top)
					if land >= 0 and not flood.has(Reach.key(r, nx, land)):
						_keep(reach, r, x, y, chain, nx, land, from, pairs)
				if reach._wall_beside(r, nx, top, -c.z):
					var next := Vector3i(nx, top, -c.z)
					if not chains.has(next):
						chains[next] = chain + [next]
						queue.append(next)
					break


func _keep(reach: Reach, r: String, x: int, y: int, chain: Array, lx: int, ly: int, from: Vector3i, pairs: Dictionary) -> void:
	if not reach.solid(r, lx, ly + 1) and not "-i".contains(reach.ch(r, lx, ly + 1)):
		return
	var to := _run(reach, r, lx, ly)
	var x0 := mini(mini(x, lx), to.x)
	var x1 := maxi(maxi(x, lx), to.y)
	var y0 := ly
	for c: Vector3i in chain:
		x0 = mini(x0, c.x)
		x1 = maxi(x1, c.x)
		y0 = mini(y0, c.y)
	if _special(reach, r, x0, x1, y0 - Reach.HEAD - 5, maxi(y, ly) + 1):
		return
	var k := "%s>%s" % [from, to]
	if not pairs.has(k):
		pairs[k] = {"from": from, "to": to, "routes": {}}
	# One route for each start column, set of walls and landing column: the highest catch.
	var walls := ""
	for c: Vector3i in chain:
		walls += "%d%s" % [c.x, "e" if c.z > 0 else "w"]
	var rk := "%d|%s|%d" % [x, walls, lx]
	var routes: Dictionary = pairs[k].routes
	if not routes.has(rk) or int(routes[rk][2][0].y) > int(chain[0].y):
		routes[rk] = [x, y, chain, lx, ly]


var _trace := false


func _still(p: Player) -> void:
	p.input.move_x = 0
	p.input.down = false
	p.input.jump_pressed = false
	p.input.jump_held = false


## Plays one route one way. True when he stands on the ledge the route lands on, unhurt.
func play(p: Player, route: Array, to: Vector3i, kick: String, hold: int) -> bool:
	var x: int = route[0]
	var y: int = route[1]
	var chain: Array = route[2]
	var tx := int(route[3]) * Room.TILE + 8.0
	var ty := (to.z + 1.0) * Room.TILE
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
	var ok := false
	for f in 260:
		var pos := p.global_position
		if p.hp < p.max_hp or p.dead:
			break
		p.input.jump_pressed = f == 0
		if f > 2 and p.is_on_floor():
			ok = absf(pos.y - ty) <= 1.0 and pos.x >= to.x * Room.TILE - 1.0 and pos.x <= (to.y + 1) * Room.TILE + 1.0
			# Down on some other floor: the climb is over, made or not.
			break
		if at < chain.size():
			var c: Vector3i = chain[at]
			# Off the floor he rises in his own column and leans on the wall only near the catch's
			# row: a door's lintel or a shaft's lip is no wall to walk under.
			var over := (pos.x - (c.x * Room.TILE + 8.0)) * c.z
			p.input.move_x = c.z if at > 0 or over < -1.0 or pos.y <= (c.y + 1.0) * Room.TILE + 8.0 else 0
			p.input.jump_held = true
			# In a chimney one body wide he is on both walls at once, and either serves.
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
			# Off the last wall: Jump held as long as this way holds it, steering for the landing.
			p.input.jump_held = f - kicked < hold
			var ahead := pos.x + p.velocity.x * 0.08
			p.input.move_x = 0 if absf(tx - ahead) < 2.0 else int(signf(tx - ahead))
		if _trace and (f % 4 == 0 or p.input.jump_pressed):
			print("    f%d pos %.0f,%.0f cell %d,%d vel %.0f,%.0f wall %d at %d %s" % [f, pos.x, pos.y, int(pos.x / 16), int(pos.y / 16) - 1, p.velocity.x, p.velocity.y, p.wall_dir, at, "KICK" if p.input.jump_pressed else ""])
		await frames(1)
	if _trace:
		print("    end pos %.0f,%.0f floor %s hp %d ok %s" % [p.global_position.x, p.global_position.y, p.is_on_floor(), p.hp, ok])
	_still(p)
	return ok


## Plays every climb of a room, each until COMFORT ways have made it. Returns [climbs,
## tight, lost], the last two as lists of text. `text` is a room of the test's own.
func walk(r: String, room_text: String, made_up := false) -> Array:
	var glove := Reach.new({r: room_text}, {"glove": true})
	var plain := Reach.new({r: room_text}, {})
	var cs := climbs_of(glove, plain, r)
	if cs.is_empty():
		return [0, [], []]
	var room := Room.from_text(room_text) if made_up else Room.from_file(World.room_path(r))
	arena.add_child(room)
	for c in room.get_children():
		if c is Enemy:
			c.queue_free()
	var first: Array = cs[0].routes[0]
	var p := make_player(room, Vector2i(first[0], first[1]), {"glove": true})
	await frames(3)
	var tight := []
	var lost := []
	var made := {}
	var floods := {}
	var played := 0
	var lost_pairs := []
	for c: Dictionary in cs:
		if _joined(plain, r, c.from, c.to, made, floods):
			continue
		played += 1
		var ways := 0
		var routes: Array = c.routes
		for i in mini(ROUTES, routes.size()):
			# Spread over the routes when there are more than the bot tries.
			var route: Array = routes[i if routes.size() <= ROUTES else i * (routes.size() - 1) / (ROUTES - 1)]
			for kick: String in KICKS:
				for hold: int in HOLDS:
					if ways < COMFORT and await play(p, route, c.to, kick, hold):
						ways += 1
		var what := "%s floor %s to ledge %s (%d routes, first %s)" % [r, c.from, c.to, routes.size(), routes[0]]
		if OS.get_environment("CLIMB_SURVEY") != "":
			print("  PLAYED %d ways: %s" % [ways, what])
		if ways == 0:
			lost.append(what)
			lost_pairs.append(c)
			if OS.get_environment("CLIMB_TRACE") != "":
				_trace = true
				print("TRACE ", what)
				await play(p, routes[0], c.to, "top", 99)
				_trace = false
		else:
			if not made.has(c.from):
				made[c.from] = []
			made[c.from].append(c.to)
			if ways < COMFORT:
				tight.append(what)
	# A climb lost before the climbs that make it up were played is as good as made.
	var still := []
	for i in lost.size():
		if not _joined(plain, r, lost_pairs[i].from, lost_pairs[i].to, made, floods):
			still.append(lost[i])
	room.queue_free()
	await frames(2)
	return [played, tight, still]


func test_every_climb_in_the_ordinary_rooms_is_made() -> void:
	var texts := _texts()
	var total := 0
	var rooms := 0
	var lost := []
	var tight := []
	for r: String in texts:
		# A guardian's arena is played in its own test, with its guardian.
		if texts[r].contains("\nboss:"):
			continue
		var only := OS.get_environment("CLIMB_ROOMS")
		if only != "" and not Array(only.split(",")).has(r):
			continue
		var w: Array = await walk(r, texts[r])
		total += int(w[0])
		rooms += 1 if int(w[0]) > 0 else 0
		tight.append_array(w[1])
		lost.append_array(w[2])
		if OS.get_environment("CLIMB_SURVEY") != "":
			print("SURVEY %s: %d climbs, %d tight, %d lost" % [r, w[0], w[1].size(), w[2].size()])
			for t: String in w[1]:
				print("  TIGHT ", t)
			for t: String in w[2]:
				print("  LOST ", t)
	check(lost.is_empty(), "every climb the checker takes is made by the real controller: lost %d, %s" % [lost.size(), lost.slice(0, 6)])
	check(tight.is_empty(), "and in at least %d ways: tight %d, %s" % [COMFORT, tight.size(), tight.slice(0, 6)])
	# The walk can't quietly shrink: 43 climbs in 18 rooms when it was written.
	check(total >= 36 and rooms >= 15, "the walk plays the whole map: %d climbs in %d rooms" % [total, rooms])


## A room of the test's own: a hall six rows high under a shaft `wide` columns wide and
## eighteen rows tall. With `side`, the shaft opens at its top onto the blocks it runs
## between; without, it is a closed flue with a shelf `plug` tiles wide across it, one row
## thick, in row `plug_row`, on its west side.
func _made_up(wide: int, side: bool, plug := 0, plug_row := 9) -> String:
	var rows := []
	for y in 30:
		var row := ""
		for x in 20:
			var c := "#"
			if x == 0 or x == 19 or y < 2 or y >= 26:
				c = "#"
			elif y >= 20:
				c = "."
			elif x >= 8 and x < 8 + wide:
				c = "#" if plug > 0 and y == plug_row and x < 8 + plug else "."
			elif side and y <= 5:
				c = "."
			row += c
		rows.append(row)
	return "\n".join(PackedStringArray(rows))


func test_two_facing_walls_are_climbed_and_one_tile_apart_too() -> void:
	# A climb is two walls (6.3): three columns apart, as in the Heartwood Rise, or one, as
	# in the Sorting Floor's chute, where he is on both walls at once (pass 721).
	for wide: int in [3, 5, 1]:
		var w: Array = await walk("made/up", _made_up(wide, true), true)
		check(int(w[0]) > 0 and w[1].is_empty() and w[2].is_empty(), "a shaft %d wide is climbed from the hall to its top: %s" % [wide, w])


func test_a_neck_only_one_wall_climbed_is_lost_and_a_shelf_is_made() -> void:
	# What the walk is for. The Heartwood Rise's Mana Dew lay on a plug two tiles wide across a
	# shaft of three, over a neck of one. The checker threads the neck. The real hero, thrown
	# clear of the far wall, crosses under the plug: whether he comes up into the neck or
	# strikes the plug and is batted from wall to wall under it hangs on how far below it his
	# climb began. One wall climbed like a ladder used to pass it at any height.
	var necks_lost := 0
	var shelves_made := 0
	for plug_row: int in [7, 8, 9, 10, 11, 12]:
		var neck: Array = await walk("made/up", _made_up(3, false, 2, plug_row), true)
		necks_lost += 1 if int(neck[0]) > 0 and not neck[2].is_empty() else 0
		# The fix: a shelf of one tile, so the last wall jump lands on it from the far wall.
		var shelf: Array = await walk("made/up", _made_up(3, false, 1, plug_row), true)
		shelves_made += 1 if int(shelf[0]) > 0 and shelf[1].is_empty() and shelf[2].is_empty() else 0
		if OS.get_environment("CLIMB_SURVEY") != "":
			print("ROW %d neck %s shelf %s" % [plug_row, neck, shelf])
	check(necks_lost > 0, "a plug of two over a neck of one is lost at some heights over the floor, and the walk says so (%d of 6)" % necks_lost)
	check(shelves_made == 6, "a shelf of one is made at every height, in two ways (%d of 6)" % shelves_made)
