extends TestSuite
## BrokenSoffit: a ceiling is not a ruled line (design bible 12.223, pass 801). Six
## grades running named "rooms are boxes cut from tile, with long flat ceilings" first.

const WIDTH := 60


## A hall `WIDTH` tiles wide with a flat roof whose underside is `tall` cells over the floor.
func _hall(zone: String, tall: int, extra := {}) -> Room:
	var rows: Array = ["zone: " + zone, "---"]
	for y in tall + 6:
		var row := ""
		for x in WIDTH:
			var solid := y < 3 or y >= 3 + tall or x == 0 or x == WIDTH - 1
			row += String(extra.get(Vector2i(x, y), "#" if solid else "."))
		rows.append(row)
	return make_room(rows)


func _soffit(room: Room) -> BrokenSoffit:
	return room.get_node_or_null("BrokenSoffit") as BrokenSoffit


## The pieces along a roof at `row`: [first column, columns, deepest].
func _pieces(s: BrokenSoffit, row: int) -> Array:
	var out: Array = []
	var from := -1
	var deepest := 0
	for x in range(Room.TILE, (WIDTH - 1) * Room.TILE + 1):
		var d := s.depth_at(x, row) if x < (WIDTH - 1) * Room.TILE else 0
		if d > 0:
			from = x if from < 0 else from
			deepest = maxi(deepest, d)
		elif from >= 0:
			out.append([from, x - from, deepest])
			from = -1
			deepest = 0
	return out


func test_a_flat_roof_is_broken_by_large_uneven_pieces() -> void:
	for zone: String in BrokenSoffit.ZONES:
		var room := _hall(zone, 16)
		var s := _soffit(room)
		if not check(s != null, "%s: the room builds it" % zone):
			continue
		var pieces := _pieces(s, 2)
		var hung := 0
		var widths := {}
		var deepest := 0
		for p: Array in pieces:
			hung += int(p[1])
			widths[int(p[1])] = true
			deepest = maxi(deepest, p[2])
		var span := (WIDTH - 2) * Room.TILE
		check(pieces.size() >= 5, "%s: several pieces hang from it (%d)" % [zone, pieces.size()])
		check(widths.size() >= 4, "%s: of many widths (%s)" % [zone, widths.keys()])
		check(hung > span * 0.3 and hung < span * 0.9, "%s: with bare edge between them (%d of %d px)" % [zone, hung, span])
		check(deepest >= BrokenSoffit.DEEP and deepest <= BrokenSoffit.VAST, "%s: the largest is a tile and a half deep or more (%d px)" % [zone, deepest])
		# A lamp in the corner keeps it bare.
		var lamps := (room.get_node("Decor") as Decor).glows.map(func(g: Vector2) -> Vector2i: return Vector2i((g / Room.TILE).floor()))
		for side: Array in [[1, Room.TILE], [WIDTH - 2, (WIDTH - 1) * Room.TILE - 1]]:
			var lit := Vector2i(side[0], 3) in lamps
			check((s.depth_at(side[1], 2) > 0) != lit, "%s: the corner at %d is filled, unless a lamp is in it" % [zone, side[0]])
		room.free()


func test_a_low_roof_hangs_no_lower_than_its_headroom_allows() -> void:
	for zone: String in ["boughs", "vorrhallow"]:
		for tall: int in [4, 8, 11, 16]:
			var room := _hall(zone, tall)
			var s := _soffit(room)
			var most := 0
			for x in range(Room.TILE, (WIDTH - 1) * Room.TILE):
				most = maxi(most, s.depth_at(x, 2))
			check(most <= BrokenSoffit.depth_cap(tall), "%s, %d cells of air: %d px deep, %d at most" % [zone, tall, most, BrokenSoffit.depth_cap(tall)])
			room.free()
	check(BrokenSoffit.depth_cap(4) <= 5 and BrokenSoffit.depth_cap(7) <= 5, "a passage keeps its headroom")
	# A plank is a floor too: the roof over it is as low as the air above the plank.
	var planks := {}
	for x in range(20, 40):
		planks[Vector2i(x, 8)] = "-"
	var decked := _hall("boughs", 16, planks)
	var over := 0
	for x in range(20 * Room.TILE, 40 * Room.TILE):
		over = maxi(over, _soffit(decked).depth_at(x, 2))
	check(over <= BrokenSoffit.SHALLOW, "over a high plank the pieces are small (%d px)" % over)
	decked.free()


func test_a_laid_wall_breaks_by_blocks_and_leaves_no_drips() -> void:
	for zone: String in BrokenSoffit.COURSES:
		var room := _hall(zone, 16)
		var s := _soffit(room)
		var narrow := 0
		var row_of: Array[int] = []
		for x in range(Room.TILE, (WIDTH - 1) * Room.TILE):
			row_of.append(s.depth_at(x, 2))
		for p: Array in _pieces(s, 2):
			if int(p[1]) < BrokenSoffit.NARROW:
				narrow += 1
		check(narrow == 0, "%s: no splinter hangs alone (%d)" % [zone, narrow])
		# Its feet lie on the wall's own courses, but for a chipped corner.
		var on := 0
		var hung := 0
		for d: int in row_of:
			if d == 0:
				continue
			hung += 1
			var course := float(Room.TILE) / int(BrokenSoffit.COURSES[zone][0])
			if d == roundi(roundf(d / course) * course):
				on += 1
		check(on > hung * 0.7, "%s: blocks end on the courses (%d of %d px)" % [zone, on, hung])
		room.free()


func test_the_broken_edge_is_dressing_under_every_actor() -> void:
	var foe := {Vector2i(30, 3): "B"}
	var room := _hall("tower", 16, foe)
	var s := _soffit(room)
	check(s.get_child_count() == 0 and s.z_index == 0, "it has no body and stands on the play layer")
	check(room.get_node("Tiles").get_index() < s.get_index() and s.get_index() < room.get_node("RoomLight").get_index(), "over the tiles, under the room's light and every actor")
	check(room.get_node("BrokenSoffitRoot").get_index() > room.get_node("SoffitShade").get_index(), "what overlaps the ceiling lies over its shade")
	var bare := true
	for x in range(30 * Room.TILE, 31 * Room.TILE):
		bare = bare and s.depth_at(x, 2) == 0
	check(bare, "nothing hangs over a foe's perch")
	room.free()


func test_a_town_and_the_trials_keep_their_roofs_whole() -> void:
	for zone: String in ["hearthroot", "trials", "gym"]:
		var room := _hall(zone, 16)
		check(_soffit(room).quad_count() == 0, "%s: nothing hangs" % zone)
		room.free()


## The Smelter, the longest ruled roof of them, is two vaults now.
func test_the_smelter_is_two_vaults_and_fills_the_view() -> void:
	var id := "tower/smelter"
	var w := make_world({}, id)
	await frames(3)
	var here: Dictionary = w.catalog[id]
	check(here.size == Vector2i(80, 34) and here.screens == Vector2i(2, 1) and here.map == Vector2i(25, -6), "80x34, in the map cells it had (%s, %s, %s)" % [here.size, here.screens, here.map])
	var cam := w.camera
	var seen := Rect2(cam.exact_position - cam.visible_size() * 0.5, cam.visible_size())
	check(w.room.pixel_rect().encloses(seen), "the frame shows nothing past the room")
	w.queue_free()
	await frames(1)
	var rows := FileAccess.get_file_as_string("res://levels/%s.room" % id).split("---\n", false, 1)[1].split("\n", false)
	var under: Array[int] = []
	for x in 80:
		var y := 0
		while y < 34 and rows[y][x] in ["#", "`", "'"]:
			y += 1
		under.append(y)
	var flat := 1
	var longest := 1
	for x in range(2, 79):
		flat = flat + 1 if under[x] == under[x - 1] else 1
		longest = maxi(longest, flat)
	check(longest <= 16, "no stretch of roof is ruled past sixteen tiles (%d; it was 78)" % longest)
	check(under[25] <= 2 and under[60] <= 6 and under[40] >= 14, "a high vault over the crucible, a pier, and a lower one (%d, %d, %d)" % [under[25], under[40], under[60]])
	check(rows[15][40] == "B" and rows[30][20] == "I" and rows[30].contains("K"), "its foes are where they were, eleven rows down")
	check(rows[22][5] == "$" and rows[18][73] == "W", "so are the chest and the Mana Dew")
	var origin := 31 * Room.TILE
	check(origin + Crucible.CHAIN_TOP <= under[30] * Room.TILE, "the crucible's chains reach the vault")
	var old := GameState.fresh()
	old.collected = {id + ":5,11": true, id + ":73,7": true}
	var now: Dictionary = GameState.sanitize(JSON.parse_string(JSON.stringify(old)))
	check(now.collected.has(id + ":5,22") and now.collected.has(id + ":73,18") and now.collected.size() == 2, "an old save's chest and Mana Dew stay taken (%s)" % [now.collected.keys()])
