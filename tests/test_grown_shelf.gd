extends TestSuite
## The Evercrown's shelves (design bible 12.281, pass 856): one painted shape to a run, on the
## flower's own stems, with the tiles that hold the hero unseen under them.

const T := 16


func _rooms() -> Array[String]:
	var out: Array[String] = []
	for file in DirAccess.get_files_at("res://levels/evercrown"):
		if file.ends_with(".room"):
			out.append("res://levels/evercrown/" + file)
	return out


func test_every_evercrown_run_is_one_painted_shelf_over_the_floor_that_holds() -> void:
	var laid := 0
	for path in _rooms():
		var room := Room.from_file(path)
		arena.add_child(room)
		var held := room.get_node_or_null("PlankSupports") as PlankSupports
		var covered := {}
		if held != null:
			for s: Dictionary in held.shelves:
				laid += 1
				var r := GrownShelf.rects(s)
				check(is_equal_approx(absf(r[0].size.x), s.cells * T), "%s: a %s of %d cells is %s px long" % [path, s.shape, s.cells, r[0].size.x])
				check(is_equal_approx(fposmod(r[0].position.y, T), 0.0), "%s: its tread is its cells' top" % path)
				for i: int in s.cells:
					covered[Vector2i(int(s.x) / T + i, int(s.y) / T)] = true
		check(covered.size() == room._planks.size() and room._planks.keys().all(func(c: Vector2i) -> bool: return covered.has(c)),
			"%s: every plank cell is under a shelf (%d of %d)" % [path, covered.size(), room._planks.size()])
		for cell: Vector2i in room._planks:
			check(room.tiles.get_cell_source_id(cell) == -1, "%s: no old strip shows at %s" % [path, cell])
			check(room.grates != null and room.grates.get_cell_atlas_coords(cell) == TilesetFactory.ONE_WAY, "%s: the floor at %s still holds" % [path, cell])
		room.free()
	check(laid >= 24, "the zone has shelves to check (%d)" % laid)


## So that what hangs under it doesn't hide what it stands on.
func test_a_shelf_that_stands_is_a_shallow_one() -> void:
	var stood := 0
	for path in _rooms():
		for seed_value in 6:
			var room := Room.from_file(path)
			var planks := room._planks
			var held := room.get_node_or_null("PlankSupports") as PlankSupports
			if held != null:
				for s: Dictionary in GrownShelf.lay(planks, held.supports, seed_value):
					if held.supports.any(func(h: Dictionary) -> bool: return h.kind == "stand" and h.bottom - (h.tiles + 1) * T == s.y and h.x >= s.x and h.x < s.x + s.cells * T):
						stood += 1
						check(s.shape in GrownShelf.SHALLOW, "%s: a shelf that stands shows its stem: %s at %s, %s" % [path, s.shape, s.x, s.y])
			room.free()
	check(stood >= 24, "some shelves stand (%d)" % stood)


func test_the_veins_shelves_are_four_shapes_and_neighbors_differ() -> void:
	var room := Room.from_file("res://levels/evercrown/veins.room", "evercrown/veins")
	arena.add_child(room)
	var held := room.get_node("PlankSupports") as PlankSupports
	var seen := {}
	for i in held.shelves.size():
		var s: Dictionary = held.shelves[i]
		seen[s.shape] = int(seen.get(s.shape, 0)) + 1
		if i > 0:
			check(s.shape != held.shelves[i - 1].shape, "shelf %d is not the %s over it" % [i, s.shape])
	check(seen.size() == 4 and seen.values().min() >= 2, "all four shapes climb the shaft (%s)" % [seen])
	check(not held.supports.any(func(s: Dictionary) -> bool: return s.kind in ["post", "frame"]), "no drawn post or wire brace is left")
	room.free()


## By a stem, a wall, an arm, the stalk it crosses or its sinew rig.
func test_every_evercrown_shelf_is_held() -> void:
	for path in _rooms():
		var room := Room.from_file(path)
		arena.add_child(room)
		var held := room.get_node_or_null("PlankSupports") as PlankSupports
		if held != null:
			for run in PlankSupports.runs(room._planks):
				var left := float(run.y * T)
				var right := float((run.z + 1) * T)
				var under := run.x * T + PlankSupports.deck_depth(held._look)
				var by := held.supports.filter(func(s: Dictionary) -> bool:
					if s.kind == "stand":
						return s.bottom - (s.tiles + 1) * T == run.x * T and s.x + s.w > left and s.x < right
					return PlankSupports.holds(s, run)).size()
				by += held.arms.filter(func(a: Dictionary) -> bool:
					if a.kind == "collar":
						return a.y == under and a.x + a.half > left and a.x - a.half < right
					return a.tip.y == under - 1.0 and a.tip.x > left and a.tip.x < right).size()
				check(by > 0, "%s: the shelf at %s is held by something" % [path, run])
		room.free()


func test_a_shelfs_arm_is_the_painted_stem_bent() -> void:
	var arm := {"kind": "arm", "anchor": "wall", "side": 1, "root": Vector2(40.25, 90.5), "ctrl": Vector2(70.0, 88.0), "tip": Vector2(96.0, 60.0)}
	var made := GrownShelf.bent(arm)
	var img: Image = made.image
	var at: Vector2 = made.at
	var tones := {}
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.0:
				tones[c.to_html(false)] = true
	check(tones.size() >= 4 and tones.size() <= 6, "it keeps the stem's own few tones (%s)" % [tones.keys()])
	# It has body all the way, wider at its root than at its tip, with no hole along the middle.
	var path := PlankSupports.arm_path(arm)
	var holes := 0
	for p in path:
		if img.get_pixelv(Vector2i((p - at) * GrownShelf.DENSITY)).a < 1.0:
			holes += 1
	check(holes == 0, "no hole along it (%d)" % holes)
	var tall := func(x: float) -> int:
		var n := 0
		for y in img.get_height():
			n += 1 if img.get_pixel(int((x - at.x) * GrownShelf.DENSITY), y).a > 0.0 else 0
		return n
	check(tall.call(44.0) > tall.call(92.0), "it tapers from its root (%d) to the shelf (%d)" % [tall.call(44.0), tall.call(92.0)])


func test_the_flowers_walls_stand_a_step_under_its_shelves() -> void:
	var quiet: Array = StoneWall.QUIET_TONES["evercrown"]
	for i in 3:
		check(quiet[i] < StoneWall.GROWN_TONES[i], "tier %d is quieter than another grown wall (%s)" % [i + 1, quiet[i]])
	var room := Room.from_file("res://levels/evercrown/veins.room", "evercrown/veins")
	arena.add_child(room)
	var wall := room.tiles.get_node_or_null("StoneWall") as StoneWall
	check(wall != null and wall._tones == quiet, "and the Veins' walls wear it")
	room.free()
