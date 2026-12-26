extends TestSuite
## Rooms the grades called boxes, rebuilt to fill the view with floors at several heights
## (pass 802, design bible 12.224), and the crystal halls' uneven glows.

## room, its map cell, the levels its floor stands on, its longest level run at most.
const REBUILT := [
	["vorrhallow/kings_kennels", Vector2i(80, 34), Vector2i(56, -7), [24, 25, 28], 29],
	["boughs/thicket_road", Vector2i(60, 34), Vector2i(41, -8), [21, 28, 29, 31], 16],
]
## Every pickup that moved: room, old cell, new cell, what stands there.
const MOVED := [
	["vorrhallow/kings_kennels", Vector2i(46, 6), Vector2i(46, 17), "$"],
	["vorrhallow/kings_kennels", Vector2i(48, 6), Vector2i(48, 17), "{"],
	["boughs/thicket_road", Vector2i(30, 9), Vector2i(30, 17), "$"],
	["boughs/thicket_road", Vector2i(38, 8), Vector2i(38, 17), "$"],
	["boughs/thicket_road", Vector2i(56, 12), Vector2i(56, 21), "*"],
]


func _rows(id: String) -> PackedStringArray:
	return FileAccess.get_file_as_string("res://levels/%s.room" % id).split("---\n", false, 1)[1].split("\n", false)


func test_the_rebuilt_rooms_have_floors_at_several_heights() -> void:
	for spec: Array in REBUILT:
		var id: String = spec[0]
		var w := make_world({}, id)
		await frames(3)
		var here: Dictionary = w.catalog[id]
		check(here.size == spec[1] and here.screens == Vector2i(2, 1) and here.map == spec[2], "%s fills the view, in the map cells it had" % id)
		var cam := w.camera
		check(w.room.pixel_rect().encloses(Rect2(cam.exact_position - cam.visible_size() * 0.5, cam.visible_size())), "%s: the frame shows nothing past the room" % id)
		w.queue_free()
		await frames(1)
		var rows := _rows(id)
		var under: Array[int] = []
		var floors: Array[int] = []
		for x in range(1, rows[0].length() - 1):
			var y := 0
			while rows[y][x] in ["#", "`", "'"]:
				y += 1
			under.append(y)
			y = rows.size() - 1
			while y > 0 and rows[y][x] in ["#", "/", "\\"]:
				y -= 1
			floors.append(y + 1)
		for level: int in spec[3]:
			check(floors.count(level) >= 3, "%s: a floor stands at row %d" % [id, level])
		check(_longest(floors) <= spec[4], "%s: no floor runs level past %d tiles (%d)" % [id, spec[4], _longest(floors)])
		check(_longest(under) <= 18, "%s: no roof is ruled past eighteen tiles (%d)" % [id, _longest(under)])


func _longest(line: Array[int]) -> int:
	var run := 1
	var best := 1
	for i in range(1, line.size()):
		run = run + 1 if line[i] == line[i - 1] else 1
		best = maxi(best, run)
	return best


func test_what_you_took_from_the_old_rooms_stays_taken() -> void:
	var old := GameState.fresh()
	for m: Array in MOVED:
		check(_rows(m[0])[m[2].y][m[2].x] == m[3], "%s: it lies at %s" % [m[0], m[2]])
		old.collected["%s:%d,%d" % [m[0], m[1].x, m[1].y]] = true
	old.save_room = "vorrhallow/kings_kennels"
	old.save_pos = [72.5 * Room.TILE, 17.0 * Room.TILE]
	var now: Dictionary = GameState.sanitize(JSON.parse_string(JSON.stringify(old)))
	for m: Array in MOVED:
		check(now.collected.has("%s:%d,%d" % [m[0], m[2].x, m[2].y]), "%s %s stays taken" % [m[0], m[2]])
	check(now.collected.size() == MOVED.size(), "and nothing is counted twice")
	check(is_equal_approx(float(now.save_pos[1]), 24.0 * Room.TILE), "a rest at the old shrine wakes on the terrace (%s)" % [now.save_pos])
	check(_rows("vorrhallow/kings_kennels")[23][72] == "S", "beside the shrine")


func test_the_crystal_halls_burn_unevenly() -> void:
	for id: String in ["vorrhallow/kings_kennels", "vorrhallow/gate_hall"]:
		var room := Room.from_file(World.room_path(id))
		arena.add_child(room)
		var decor := room.get_node("Decor") as Decor
		var lit: Array[int] = []
		for i in decor.glows.size():
			if decor.share_of(i) > Decor.EMBER:
				lit.append(i)
		check(lit.size() >= 2 and lit.size() * 3 <= decor.glows.size() * 2, "%s: at most two thirds of its crystals light it (%d of %d)" % [id, lit.size(), decor.glows.size()])
		for a in lit:
			for b in lit:
				check(a == b or decor.glows[a].distance_to(decor.glows[b]) >= Decor.EMBER_REACH, "%s: no two burn side by side" % id)
		if id.ends_with("kennels"):
			var sizes := {}
			for i in lit:
				sizes[decor.share_of(i)] = true
			check(sizes.size() >= 2, "and those that do are not one size")
		room.free()
	var at: Array[Vector2] = [Vector2.ZERO, Vector2(16, 0), Vector2(32, 0)]
	check(Decor.shares(at, "heartwood", 5).all(func(s: float) -> bool: return s == 1.0), "a lantern elsewhere is a lantern")
