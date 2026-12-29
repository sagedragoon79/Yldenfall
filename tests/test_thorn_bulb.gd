extends TestSuite
## ThornBulb (pass 540, bible 12.32): a thorn pod grows from the surface beside
## it, and pods side by side on one surface share a bramble vine, so a column of
## them down a shaft wall reads as a bramble instead of a stack of red orbs.


func _thorny(cells: Array) -> Callable:
	return func(c: Vector2i) -> bool: return cells.has(c)


## Every tone the pod and its vine use is a master palette value.
func test_thorn_tones_are_master_palette() -> void:
	var palette := {}
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/palette/master.json"))
	for c: String in data.colors:
		palette[c.trim_prefix("#").to_lower()] = true
	for tone: Color in ThornBulb.TONES:
		check(palette.has(tone.to_html(false)), "#%s is a master palette tone" % tone.to_html(false))


## A pod grows from a wall first, then the floor, then the ceiling, and floats
## free with nothing beside it.
func test_thorn_a_pod_picks_its_surface() -> void:
	var at := Vector2i(5, 5)
	check(ThornBulb.anchor_for(at, _thorny([Vector2i(4, 5), Vector2i(5, 6)])) == Vector2i.LEFT, "a wall to the west wins over the floor")
	check(ThornBulb.anchor_for(at, _thorny([Vector2i(6, 5)])) == Vector2i.RIGHT, "a wall to the east")
	check(ThornBulb.anchor_for(at, _thorny([Vector2i(5, 6), Vector2i(5, 4)])) == Vector2i.DOWN, "the floor before the ceiling")
	check(ThornBulb.anchor_for(at, _thorny([Vector2i(5, 4)])) == Vector2i.UP, "the ceiling")
	check(ThornBulb.anchor_for(at, _thorny([])) == Vector2i.ZERO, "nothing beside it: it floats free")


## The bud stays inside its own cell, covers the hitbox's center, tapers out
## to a tip that points away from its surface, and alternate pods along a
## surface droop opposite ways, a small lifted bud as much as a full one.
func test_thorn_the_bud_fits_its_cell_and_points_out() -> void:
	for a: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.UP, Vector2i.ZERO]:
		for tilt: float in [0.0, ThornBulb.TILT, -ThornBulb.TILT]:
			for size: float in [1.0, ThornBulb.MIN_SIZE]:
				var lift := roundi((1.0 - size) * 9.0)
				var dir := ThornBulb.pod_dir(a, tilt)
				var cells := ThornBulb.pod_cells(dir, size, lift)
				check(cells.size() > (60 if size == 1.0 else 32), "%s: a whole bud at size %.2f (%d px)" % [a, size, cells.size()])
				check(cells.has(Vector2i(0, 0)) and cells.has(Vector2i(-1, -1)), "%s %.2f: it covers the hitbox's center" % [a, size])
				var tip_reach := 0.0
				var stem_reach := 0.0
				for c: Vector2i in cells:
					check(absi(c.x) <= ThornBulb.HALF - 1 and absi(c.y) <= ThornBulb.HALF - 1, "%s: pixel %s stays in the cell" % [a, c])
					var u := (Vector2(c) + Vector2(0.5, 0.5)).dot(dir)
					tip_reach = maxf(tip_reach, u)
					stem_reach = maxf(stem_reach, -u)
				check(tip_reach > stem_reach + 0.5, "%s: the bud reaches farther to its tip (%.1f) than its stem (%.1f)" % [a, tip_reach, stem_reach])
				if a != Vector2i.ZERO:
					check(dir.dot(Vector2(-a)) > 0.85, "%s: it points away from its surface" % a)
	for k in range(0, 12):
		var w0 := ThornBulb.tilt_for(Vector2i(1, k), Vector2i.LEFT)
		var w1 := ThornBulb.tilt_for(Vector2i(1, k + 1), Vector2i.LEFT)
		check(w0 * w1 < 0.0, "neighbours on a wall droop opposite ways (%.2f, %.2f)" % [w0, w1])
		var f0 := ThornBulb.tilt_for(Vector2i(k, 9), Vector2i.DOWN)
		var f1 := ThornBulb.tilt_for(Vector2i(k + 1, 9), Vector2i.DOWN)
		check(f0 * f1 < 0.0, "neighbours on a floor lean opposite ways (%.2f, %.2f)" % [f0, f1])
		check(absf(w0) <= ThornBulb.TILT and absf(f0) <= ThornBulb.TILT, "no pod leans past TILT")
	check(ThornBulb.tilt_for(Vector2i(4, 9), Vector2i.ZERO) == 0.0, "a free pod stands straight")


## Pass 694 (bible 12.171): the pass 690 grade read the Canopy Bridge's floor
## row and the Sky Steps' wall columns as one bud stamped in a row. Every pod
## in a run grows its own way: no two neighbours draw the same pixels, the run
## holds buds of several sizes and leans, some pods carry four thorns, and the
## seams do not pulse in step.
func test_thorn_a_run_of_pods_is_grown_not_stamped() -> void:
	for spot: Array in [["boughs/canopy_bridge", Vector2i.DOWN], ["spires/sky_steps", Vector2i.LEFT], ["spires/sky_steps", Vector2i.RIGHT]]:
		var room := Room.from_text(FileAccess.get_file_as_string(World.room_path(spot[0])), spot[0])
		arena.add_child(room)
		var run: Array = []
		for c in room.get_children():
			if c is ThornBulb and c.anchor == spot[1]:
				run.append(c)
		var along_y: bool = spot[1].x != 0
		run.sort_custom(func(p: ThornBulb, q: ThornBulb) -> bool: return (p.position.y < q.position.y) if along_y else (p.position.x < q.position.x))
		check(run.size() >= 20, "%s %s: a long run of pods (%d)" % [spot[0], spot[1], run.size()])
		var sizes := {}
		var leans := {}
		var thorn_counts := {}
		var phases := {}
		var prev := ""
		var same := 0
		for bulb: ThornBulb in run:
			var cell := Vector2i((bulb.position / Room.TILE).floor())
			var look := ThornBulb.look_for(cell)
			sizes[look.size] = true
			leans[snappedf(absf(ThornBulb.tilt_for(cell, bulb.anchor)), 0.01)] = true
			thorn_counts[look.thorns.size()] = true
			phases[snappedf(look.phase, 0.1)] = true
			var key := str(bulb.pod_pixels())
			if key == prev:
				same += 1
			prev = key
		check(same == 0, "%s %s: no two neighbouring pods draw the same bud (%d pairs do)" % [spot[0], spot[1], same])
		check(sizes.size() >= 3, "%s %s: buds of several sizes (%d)" % [spot[0], spot[1], sizes.size()])
		check(leans.size() >= 4, "%s %s: pods of several leans (%d)" % [spot[0], spot[1], leans.size()])
		check(thorn_counts.has(4) and thorn_counts.has(5), "%s %s: four- and five-thorned pods both (%s)" % [spot[0], spot[1], thorn_counts.keys()])
		check(phases.size() * 2 > run.size(), "%s %s: the seams pulse out of step (%d phases in %d pods)" % [spot[0], spot[1], phases.size(), run.size()])
		room.queue_free()


## A room grows each pod from its wall and links a column of them, whose vine
## then runs unbroken from one pod's cell to the next.
func test_thorn_a_room_roots_a_column_in_its_wall() -> void:
	var room := Room.from_text("zone: spires\n---\n########\n#o..o..#\n#o.....#\n#o.....#\n#......#\n#...o..#\n#......#\n#..ooo.#\n########")
	arena.add_child(room)
	var by_cell := {}
	for c in room.get_children():
		if c is ThornBulb:
			by_cell[Vector2i((c.position / Room.TILE).floor())] = c
	check(by_cell.size() == 8, "eight pods: %d" % by_cell.size())
	if by_cell.size() != 8:
		return
	var top: ThornBulb = by_cell[Vector2i(1, 1)]
	var mid: ThornBulb = by_cell[Vector2i(1, 2)]
	check(mid.anchor == Vector2i.LEFT, "the column grows from the west wall")
	check(top.links.size() == 1 and top.links[0] == Vector2i.DOWN, "the top pod links down only: %s" % [top.links])
	check(mid.links.size() == 2, "the middle pod links both ways: %s" % [mid.links])
	check((by_cell[Vector2i(4, 5)] as ThornBulb).anchor == Vector2i.ZERO, "a pod in open air floats free")
	var hang: ThornBulb = by_cell[Vector2i(4, 1)]
	check(hang.anchor == Vector2i.UP, "a pod under the ceiling hangs from it")
	check(hang.links.is_empty(), "with no pod beside it on the ceiling, it links to none: %s" % [hang.links])
	var floor_mid: ThornBulb = by_cell[Vector2i(4, 7)]
	check(floor_mid.anchor == Vector2i.DOWN and floor_mid.links.size() == 2, "a row on the floor links both ways: %s %s" % [floor_mid.anchor, floor_mid.links])
	# The middle pod's vine reaches both cell edges along the wall.
	var ys := {}
	for px: Array in mid.vine_pixels():
		var p: Vector2i = px[0]
		if p.x <= -ThornBulb.HALF + 3:
			ys[p.y] = true
	for y in range(-ThornBulb.HALF, ThornBulb.HALF + 1):
		check(ys.has(y), "the vine is unbroken along the wall at y %d" % y)
	# A lone pod's vine is only a short root clutch.
	var lone_ys := {}
	for px: Array in hang.vine_pixels():
		var p: Vector2i = px[0]
		if true:
			lone_ys[p.x] = true
	check(not lone_ys.has(-ThornBulb.HALF) and not lone_ys.has(ThornBulb.HALF), "an unlinked vine stops short of the cell's edges")


## Every thorn bulb in the game grows from something or floats free on purpose,
## and the shaft-wall columns (the grade's "red orb columns") are linked.
func test_thorn_every_bulb_in_the_game_is_rooted() -> void:
	var linked := 0
	var rooted := 0
	var total := 0
	for zone in DirAccess.get_directories_at("res://levels"):
		for file in DirAccess.get_files_at("res://levels/" + zone):
			if not file.ends_with(".room"):
				continue
			var text := FileAccess.get_file_as_string("res://levels/%s/%s" % [zone, file])
			if not text.contains("o"):
				continue
			var grid: Array = text.split("---", true, 1)[1].strip_edges().split("\n")
			var solid := func(c: Vector2i) -> bool:
				if c.y < 0 or c.y >= grid.size() or c.x < 0 or c.x >= String(grid[c.y]).length():
					return false
				return String(grid[c.y])[c.x] in Room.THORN_HOLDS
			for y in grid.size():
				var line := String(grid[y])
				for x in line.length():
					if line[x] != "o":
						continue
					total += 1
					var a := ThornBulb.anchor_for(Vector2i(x, y), solid)
					if a == Vector2i.ZERO:
						continue
					rooted += 1
					for d: Vector2i in ThornBulb.along(a):
						var n := Vector2i(x, y) + d
						if n.y >= 0 and n.y < grid.size() and n.x < String(grid[n.y]).length() and String(grid[n.y])[n.x] == "o" and ThornBulb.anchor_for(n, solid) == a:
							linked += 1
							break
	check(total > 150, "the game has its thorn bulbs: %d" % total)
	check(rooted * 10 > total * 8, "most bulbs grow from a surface: %d of %d" % [rooted, total])
	check(linked * 10 > rooted * 8, "most rooted bulbs share a vine with a neighbour: %d of %d" % [linked, rooted])


## Pass 593 (bible 12.32): a row of pods read as strawberries (the pass 590
## grade): a bright red body, pale thorn-tip dots like seeds, a green stem.
## The husk is now dark and woody, the red lives only in the ember seam that
## splits it from stem to tip, five long thorns bristle from it, and the vine
## is bark, not leaf.
func test_thorn_the_husk_is_dark_and_bristles() -> void:
	for a: Vector2i in [Vector2i.DOWN, Vector2i.LEFT, Vector2i.ZERO]:
		var bulb := ThornBulb.new()
		bulb.anchor = a
		bulb.position = Vector2(88, 88)
		arena.add_child(bulb)
		var husk := [ThornBulb.POD_DARK, ThornBulb.POD, ThornBulb.POD_MID, ThornBulb.POD_LIT, ThornBulb.SHINE]
		var lum := 0.0
		var n := 0
		var tips: Array[Vector2i] = []
		for px: Array in bulb.pod_pixels():
			var col: Color = px[1]
			check(not (col.r > 0.6 and col.r > col.g * 2.0), "%s: no bright red on the husk (#%s)" % [a, col.to_html(false)])
			if husk.has(col):
				lum += col.get_luminance()
				n += 1
			if col == ThornBulb.THORN_TIP:
				tips.append(px[0])
		check(n > 30 and lum / n < 0.25, "%s: the husk is dark (mean luminance %.2f)" % [a, lum / maxf(n, 1)])
		if a == Vector2i.ZERO:
			check(tips.size() == 6, "a free pod bristles with six thorns (%d)" % tips.size())
		else:
			check(tips.size() >= 4 and tips.size() <= 5, "%s: four or five long thorns (%d)" % [a, tips.size()])
		for tip: Vector2i in tips:
			check(Vector2(tip).length() >= 6.0, "%s: a thorn reaches well past the husk (%s)" % [a, tip])
		var dir := ThornBulb.pod_dir(a, ThornBulb.tilt_for(Vector2i(5, 5), a))
		var along := []
		for c: Vector2i in bulb.seam_pixels():
			along.append((Vector2(c) + Vector2(0.5, 0.5)).dot(dir))
		check(along.size() >= 6, "%s: the seam is a crack, not a dot (%d px)" % [a, along.size()])
		if along.size() > 0:
			check(along.max() - along.min() > 4.0, "%s: the seam splits the husk from stem to tip (%.1f to %.1f)" % [a, along.min(), along.max()])
		for px: Array in bulb.vine_pixels():
			var col: Color = px[1]
			check(col.g <= col.r, "%s: the vine is bark, not leaf (#%s)" % [a, col.to_html(false)])
		bulb.queue_free()


## Pass 832 (bible 12.251): up a cliff the vine is one bramble. A second cane wanders out
## from the wall and back, breaks off here and there, and meets itself from pod to pod; some
## pods are shut, never two together, so the embers stand unevenly.
func test_thorn_a_cliffs_bramble_is_uneven() -> void:
	var room := Room.from_text("zone: spires\n---\n#####\n" + "#o..#\n".repeat(40) + "#####")
	arena.add_child(room)
	var run: Array = room.get_children().filter(func(c: Node) -> bool: return c is ThornBulb)
	run.sort_custom(func(p: ThornBulb, q: ThornBulb) -> bool: return p.position.y < q.position.y)
	var shut := 0
	var pairs := 0
	var before := false
	for bulb: ThornBulb in run:
		var dark: bool = bulb.seam_pixels().is_empty()
		shut += 1 if dark else 0
		pairs += 1 if dark and before else 0
		before = dark
	check(shut >= 5 and shut <= 20, "some pods are shut, most burn (%d of %d)" % [shut, run.size()])
	check(pairs == 0, "never two shut together (%d)" % pairs)
	var least := 99.0
	var most := 0.0
	var gone := 0
	var jump := 0.0
	var last := -1.0
	for k in 640:
		var off := ThornBulb.cane_at(k, 24)
		if off < 0.0:
			gone += 1
		else:
			least = minf(least, off)
			most = maxf(most, off)
			if last >= 0.0:
				jump = maxf(jump, absf(off - last))
		last = off
	check(most - least >= 4.0, "the second cane wanders (%.1f to %.1f px off the wall)" % [least, most])
	check(gone > 0 and gone < 320, "and breaks off here and there (%d of 640 px)" % gone)
	check(jump <= 1.5, "without a jog (%.1f px at most)" % jump)
	room.queue_free()


## Pass 832: a pod was some two hundred rectangles, drawn again every tick. It is baked once.
func test_thorn_a_pod_is_baked() -> void:
	var bulb := ThornBulb.new()
	bulb.anchor = Vector2i.LEFT
	bulb.position = Vector2(88, 88)
	arena.add_child(bulb)
	var img := bulb._pod_tex.get_image()
	var wrong := 0
	var last := {}
	for px: Array in bulb.pod_pixels():
		last[px[0]] = px[1]
	for at: Vector2i in last:
		if not img.get_pixelv(at + Vector2i.ONE * ThornBulb.CANVAS).is_equal_approx(last[at]):
			wrong += 1
	check(wrong == 0, "the picture is the pod, pixel for pixel (%d wrong)" % wrong)
	bulb.queue_free()
