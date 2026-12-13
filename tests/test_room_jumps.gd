extends TestSuite
## The ordinary rooms' jumps on the new movement (pass 720, design bible 6.16 and 14).
## The reach checker gives a plain jump an envelope in tiles (`Reach.JUMP`) and asks only
## that the body's four rows are clear along the landing's row. It does not know how far
## a jump carries under a ceiling that cuts it short, or how much of a 68.6 px rise is
## left over a four-row step. Here a scripted hero plays the jumps the checker leans on
## hardest, in every room on the map, with the real controller and no abilities: every
## jump at the envelope's edge and every jump over a gap under a low ceiling.

## Rows over the head's row a ceiling can stand in and still cut a jump short: a held jump
## rises 68.6 px, into the fifth row over the row the head starts in.
const CEILING_ROWS := 4
## Cells the bot will not judge: wind, wrong gravity, pods, deep water, ladders and the
## things a strike or a key opens are the checker's other moves, with tests of their own.
const SPECIAL := "<>v@al\"f=b"
## Where in the launch cell the hero stands when he jumps, in px past its middle toward
## the landing, and how many frames Jump is held (99: to the top).
const STANDS := [0.0, 6.0]
const HOLDS := [99, 12, 6, 3]
## How many of the eight ways must make a jump before it counts as comfortable.
const COMFORT := 2


func _texts() -> Dictionary:
	var out := {}
	for zone: String in DirAccess.get_directories_at("res://levels"):
		if zone in World.OFF_MAP:
			continue
		for file: String in DirAccess.get_files_at("res://levels/" + zone):
			if file.ends_with(".room"):
				out[zone + "/" + file.trim_suffix(".room")] = FileAccess.get_file_as_string("res://levels/%s/%s" % [zone, file])
	return out


## Whether a cell in the box the jump passes through is one of the checker's other moves.
func _special(reach: Reach, r: String, x0: int, x1: int, y0: int, y1: int) -> bool:
	for y in range(y0, y1 + 1):
		for x in range(mini(x0, x1), maxi(x0, x1) + 1):
			if SPECIAL.contains(reach.ch(r, x, y)):
				return true
	return false


## The lowest solid cell over the path of a jump, as rows over the head's row at the
## landing's height (1 is the row just over the head), or 0 when there is none in reach.
func _ceiling(reach: Reach, r: String, x0: int, x1: int, top: int) -> int:
	for k in range(1, CEILING_ROWS + 1):
		for x in range(mini(x0, x1), maxi(x0, x1) + 1):
			if reach.solid(r, x, top - Reach.HEAD - k):
				return k
	return 0


## Every jump in a room worth playing: [x, y, side, rise, across, ceiling, onto a ramp]. A jump is
## worth playing at the envelope's edge (the furthest landing of its rise, or any landing
## four rows up), or over a gap with a ceiling in a held jump's way.
func jumps_of(reach: Reach, r: String) -> Array:
	var out := []
	var size: Vector2i = reach.rooms[r].size
	for y in size.y:
		for x in size.x:
			# The foot of a door shaft is the room's edge, not a floor.
			if y + 1 >= size.y or not reach.standable(r, x, y) or not reach.solid(r, x, y + 1):
				continue
			for s: int in [-1, 1]:
				for rise: int in Reach.JUMP:
					var top := y - rise
					var open := true
					for yy in range(top - Reach.HEAD, y - Reach.HEAD):
						if not reach.clear(r, x, yy):
							open = false
					if not open:
						break
					var gap := rise > 0
					for dx in range(1, int(Reach.JUMP[rise]) + 1):
						var cx := x + s * dx
						if not reach.body_clear(r, cx, top):
							break
						if not reach.standable(r, cx, top):
							gap = true
							continue
						if not gap or top + 1 >= size.y or not reach.solid(r, cx, top + 1):
							continue
						if _special(reach, r, x, cx, top - Reach.HEAD - CEILING_ROWS, y + 1):
							continue
						var ceiling := _ceiling(reach, r, x, cx, top)
						var edge: bool = rise == 4 or dx == int(Reach.JUMP[rise])
						# A step of one or two rows with nothing between is a hop, not a jump.
						if edge or (ceiling > 0 and (dx > 1 or rise > 2)):
							out.append([x, y, s, rise, dx, ceiling, "/\\".contains(reach.ch(r, cx, top + 1))])
	return out


func _still(p: Player) -> void:
	p.input.move_x = 0
	p.input.down = false
	p.input.jump_pressed = false
	p.input.jump_held = false


## Plays one jump one way. True when he stands on the landing's floor, on its cell or
## past it, unhurt.
func play(room: Room, p: Player, j: Array, stand: float, hold: int) -> bool:
	var x: int = j[0]
	var y: int = j[1]
	var s: int = j[2]
	var ty := (y - int(j[3]) + 1.0) * Room.TILE
	var tx := (x + s * int(j[4])) * Room.TILE + 8.0
	# A ramp is a whole block to the checker: a landing on one stands somewhere down its face.
	var slack := float(Room.TILE) if j[6] else 1.0
	_still(p)
	p.hp = p.max_hp
	p.velocity = Vector2.ZERO
	p.global_position = Vector2(x * Room.TILE + 8.0 + s * stand, (y + 1.0) * Room.TILE)
	await frames(3)
	# He stands where the checker says he can (a ramp's face is somewhere down its cell).
	if not p.is_on_floor() or p.global_position.y < (y + 1.0) * Room.TILE - 1.0 or p.global_position.y > (y + 1.0) * Room.TILE + Room.TILE:
		return false
	var ok := false
	for f in 140:
		var pos := p.global_position
		if p.hp < p.max_hp or p.dead:
			break
		if f > 2 and p.is_on_floor():
			# Down early on the landing's own floor, or on a ramp that leads to it, he walks on.
			ok = pos.y >= ty - 1.0 and pos.y <= ty + slack and (pos.x - tx) * s >= -8.0 and (pos.x - tx) * s <= 40.0
			if ok:
				break
		p.input.jump_pressed = f == 0
		p.input.jump_held = f < hold
		# In the air he steers for where he will be; on a floor he stops and starts at once.
		var ahead := pos.x + (0.0 if p.is_on_floor() else p.velocity.x * 0.08)
		p.input.move_x = 0 if absf(tx - ahead) < 2.0 and f > 0 else int(signf(tx - ahead))
		if f == 0:
			p.input.move_x = s
		await frames(1)
	_still(p)
	return ok


## Plays every jump of a room, each until COMFORT ways have made it. Returns [jumps,
## tight, lost], the last two as lists of text. `text` is a room of the test's own.
func walk(reach: Reach, r: String, text := "") -> Array:
	var js := jumps_of(reach, r)
	if js.is_empty():
		return [0, [], []]
	var room := Room.from_file(World.room_path(r)) if text == "" else Room.from_text(text)
	arena.add_child(room)
	for c in room.get_children():
		if c is Enemy:
			c.queue_free()
	var p := make_player(room, Vector2i(js[0][0], js[0][1]))
	await frames(3)
	var tight := []
	var lost := []
	for j: Array in js:
		var ways := 0
		for hold: int in HOLDS:
			for stand: float in STANDS:
				if ways < COMFORT and await play(room, p, j, stand, hold):
					ways += 1
		var what := "%s (%d,%d) %s rise %d across %d ceiling %d" % [r, j[0], j[1], "east" if j[2] > 0 else "west", j[3], j[4], j[5]]
		if ways == 0:
			lost.append(what)
		elif ways < COMFORT:
			tight.append(what)
	room.queue_free()
	await frames(2)
	return [js.size(), tight, lost]


func test_every_hard_jump_in_the_ordinary_rooms_is_made() -> void:
	var texts := _texts()
	var reach := Reach.new(texts, {})
	var total := 0
	var rooms := 0
	var lost := []
	var tight := []
	for r: String in reach.rooms:
		# A guardian's arena is played in its own test, with its guardian.
		if texts[r].contains("\nboss:"):
			continue
		var w: Array = await walk(reach, r)
		total += int(w[0])
		rooms += 1 if int(w[0]) > 0 else 0
		tight.append_array(w[1])
		lost.append_array(w[2])
	check(lost.is_empty(), "every jump the checker leans on is made by the real controller: lost %s" % [lost.slice(0, 8)])
	check(tight.is_empty(), "and in at least %d ways, held or tapped: tight %s" % [COMFORT, tight.slice(0, 8)])
	# The walk can't quietly shrink: 884 jumps in 78 rooms when it was written.
	check(total >= 800 and rooms >= 70, "the walk plays the whole map: %d jumps in %d rooms" % [total, rooms])


## A room of the test's own: a floor, a gap of `gap` cells, a floor `rise` rows up, and a
## ceiling `over` rows over the head at the landing's height (0 for open sky).
func _made_up(gap: int, rise: int, over: int) -> String:
	var w := 10 + gap + 10
	var rows := []
	var floor_y := 14
	for y in 20:
		var row := ""
		for x in w:
			var c := "."
			if x == 0 or x == w - 1 or y == 0 or y >= 18:
				c = "#"
			elif x < 10 and y > floor_y:
				c = "#"
			elif x >= 10 + gap and y > floor_y - rise:
				c = "#"
			elif over > 0 and y <= floor_y - rise - Reach.HEAD - over:
				c = "#"
			row += c
		rows.append(row)
	return "\n".join(PackedStringArray(rows))


func _made_up_walk(gap: int, rise: int, over: int) -> Array:
	var text := _made_up(gap, rise, over)
	var reach := Reach.new({"made/up": text}, {})
	return await walk(reach, "made/up", text)


func test_a_ceiling_over_a_gap_loses_the_jump() -> void:
	# What the walk is for: the checker crosses four open cells whatever hangs over them.
	var open: Array = await _made_up_walk(4, 0, 0)
	check(int(open[0]) > 0 and open[2].is_empty() and open[1].is_empty(), "under open sky the furthest level jump is made: %s" % [open])
	var low: Array = await _made_up_walk(4, 0, 1)
	check(int(low[0]) > 0 and not low[2].is_empty(), "under a ceiling at the head it is lost, and the walk says so: %s" % [low])


func test_the_envelopes_edge_is_made_with_room_to_spare() -> void:
	# The checker's furthest landings, on bare ground: four rows up and two across, three
	# up and four across, two up and five across.
	for shape: Array in [[1, 4], [3, 3], [4, 2]]:
		var w: Array = await _made_up_walk(shape[0], shape[1], 0)
		check(int(w[0]) > 0 and w[1].is_empty() and w[2].is_empty(), "gap %d, %d rows up: %s" % [shape[0], shape[1], w])
