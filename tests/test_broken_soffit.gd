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


## Pass 883 (12.308): a lamp in a roof keeps its cell bare, and a ragged piece beside it was cut off upright,
## so it left a square notch. The piece thins out toward it.
func test_a_ragged_piece_is_never_cut_square_beside_a_lamp() -> void:
	var caps := PackedInt32Array()
	var bases := PackedInt32Array()
	var share := PackedFloat32Array()
	for x in 160:
		caps.append(0 if x >= 72 and x < 88 else BrokenSoffit.VAST)
		bases.append(64)
		share.append(1.0)
	for zone: String in BrokenSoffit.ZONES:
		if BrokenSoffit.COURSES.has(zone):
			continue
		var depths := BrokenSoffit.broken(zone, 0, bases, caps, share)
		check(depths[71] <= 3 and depths[88] <= 3, "%s: it has thinned out at the lamp's cell (%d, %d)" % [zone, depths[71], depths[88]])
		check(depths[60] <= 18 and depths[99] <= 18, "%s: on a slope (%d, %d)" % [zone, depths[60], depths[99]])
		check(depths[10] >= BrokenSoffit.DEEP and depths[150] >= BrokenSoffit.DEEP, "%s: and hangs whole farther off (%d, %d)" % [zone, depths[10], depths[150]])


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


## A hall whose west and east walls climb to the roof by diagonals `run` haunches long,
## over `tall` cells of air at the diagonal's foot (bible 12.225, pass 803).
func _vault(zone: String, run: int, tall: int, extra := {}) -> Room:
	var rows: Array = ["zone: " + zone, "---"]
	for y in run + tall + 6:
		var row := ""
		for x in WIDTH:
			var ch := "."
			var k := run - (y - 3)
			if y < 3 or y >= 3 + run + tall or x == 0 or x == WIDTH - 1:
				ch = "#"
			elif y < 3 + run and (x < k or x > WIDTH - 1 - k):
				ch = "#"
			elif y < 3 + run and x == k:
				ch = "`"
			elif y < 3 + run and x == WIDTH - 1 - k:
				ch = "'"
			row += String(extra.get(Vector2i(x, y), ch))
		rows.append(row)
	return make_room(rows)


## The longest stretch of one diagonal, world px, that is still a ruled 45 degree line.
func _ruled(run: Array) -> int:
	var bases: PackedInt32Array = run[1]
	var depths: PackedInt32Array = run[2]
	var longest := 0
	var same := 0
	for i in range(1, bases.size()):
		same = same + 1 if depths[i] == depths[i - 1] else 0
		longest = maxi(longest, same)
	return longest


func test_a_vaults_diagonals_are_not_ruled_lines() -> void:
	for zone: String in BrokenSoffit.ZONES:
		var room := _vault(zone, 12, 16)
		var s := _soffit(room)
		if not check(s.diagonals.size() == 2, "%s: both diagonals are found (%d)" % [zone, s.diagonals.size()]):
			room.free()
			continue
		for run: Array in s.diagonals:
			var depths: PackedInt32Array = run[2]
			check(depths.size() == 12 * Room.TILE, "%s: a run is the whole diagonal (%d px)" % [zone, depths.size()])
			var deepest := 0
			for d: int in depths:
				deepest = maxi(deepest, d)
			check(_ruled(run) <= (24 if BrokenSoffit.COURSES.has(zone) else 14), "%s: no stretch of it is ruled for long (%d px)" % [zone, _ruled(run)])
			check(deepest >= 16 and deepest <= BrokenSoffit.VAST, "%s: a large piece hangs from it (%d px)" % [zone, deepest])
		room.free()


func test_laid_stone_comes_down_a_vault_in_uneven_corbels() -> void:
	for zone: String in BrokenSoffit.COURSES:
		var room := _vault(zone, 12, 16)
		var high := float(Room.TILE) / int(BrokenSoffit.COURSES[zone][0])
		for run: Array in _soffit(room).diagonals:
			var bases: PackedInt32Array = run[1]
			var depths: PackedInt32Array = run[2]
			var off := 0
			var level := 0
			var treads := {}
			for i in bases.size():
				if depths[i] == 0:
					continue
				var foot := bases[i] + depths[i]
				if roundi(roundf(foot / high) * high) != foot:
					off += 1
				level += 1
				treads[foot] = int(treads.get(foot, 0)) + 1
			var widths := {}
			for foot: int in treads:
				widths[treads[foot]] = true
			check(level > 0 and off == 0, "%s: every foot lies on a course (%d of %d px off)" % [zone, off, level])
			check(widths.size() >= 3, "%s: the steps are of many widths (%s)" % [zone, widths.keys()])
			# A large one is 32 px or more, less its lost block and its open face's set-backs.
			check((widths.keys().max() as int) >= 20 and (widths.keys().min() as int) <= 10, "%s: large ones and small (%s)" % [zone, widths.keys()])
		room.free()


func test_a_vaults_pieces_keep_the_headroom_and_the_perches() -> void:
	for zone: String in ["boughs", "vorrhallow"]:
		var low := _vault(zone, 4, 3)
		for run: Array in _soffit(low).diagonals:
			for i in (run[2] as PackedInt32Array).size():
				var x: int = int(run[0]) + i
				var column := x / Room.TILE
				var rise := column if column < WIDTH / 2 else WIDTH - 1 - column
				if not check(run[2][i] <= BrokenSoffit.depth_cap(3 + rise - 1), "%s: %d px hang %d cells over the floor" % [zone, run[2][i], 3 + rise - 1]):
					break
		low.free()
		# The haunch in column 6 stands in row 9 of a vault of twelve.
		var perch := _vault(zone, 12, 16, {Vector2i(6, 10): "B"})
		var s := _soffit(perch)
		var hung := 0
		for i in range(5 * Room.TILE, 6 * Room.TILE):
			hung += s.diagonals[0][2][i] if s.diagonals[0][0] == Room.TILE else s.diagonals[1][2][i]
		check(hung == 0, "%s: nothing hangs over a foe's perch (%d)" % [zone, hung])
		check(not perch.is_solid_at(Vector2(6, 9) * Room.TILE + Vector2(14, 14)), "%s: a haunch still collides as its diagonal" % zone)
		perch.free()
	var short := _vault("vorrhallow", 2, 16)
	check(_soffit(short).diagonals.is_empty(), "two haunches are a step already")
	short.free()
	for zone: String in ["hearthroot", "gym"]:
		var kept := _vault(zone, 8, 16)
		check(_soffit(kept).diagonals.is_empty(), "%s: its vaults are kept whole" % zone)
		kept.free()
