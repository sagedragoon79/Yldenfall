extends TestSuite
## DeepShade: solid mass falls off into darkness away from the walkable edge
## (design bible 12.38, pass 547).


## A `size` grid that is solid except the open cells in `open` (a Rect2i).
func _mass(size: Vector2i, open: Rect2i) -> Dictionary:
	var solids := {}
	for y in size.y:
		for x in size.x:
			if not open.has_point(Vector2i(x, y)):
				solids[Vector2i(x, y)] = true
	return solids


func test_distance_counts_tiles_to_open_air_8_way() -> void:
	var size := Vector2i(12, 5)
	var solids := _mass(size, Rect2i(0, 0, 2, 5))
	var d := DeepShade.distance_field(solids, size)
	check(d[2 * size.x + 1] == 0, "an open cell is 0")
	check(d[2 * size.x + 2] == 1, "the first solid column is 1")
	check(d[2 * size.x + 6] == 5, "five columns in is 5")
	check(d[0 * size.x + 6] == 5, "a diagonal neighbour counts as one step, so the top row is no deeper")


## The search outward from the open cells that `distance_field` replaced (pass 787).
func _searched_distance(solids: Dictionary, size: Vector2i) -> PackedInt32Array:
	var n := size.x * size.y
	var dist := PackedInt32Array()
	dist.resize(n)
	var queue: Array[Vector2i] = []
	for y in size.y:
		for x in size.x:
			var c := Vector2i(x, y)
			if solids.has(c):
				dist[y * size.x + x] = 1 << 30
			else:
				dist[y * size.x + x] = 0
				queue.append(c)
	var head := 0
	while head < queue.size():
		var c := queue[head]
		head += 1
		var d := dist[c.y * size.x + c.x] + 1
		for dy in [-1, 0, 1]:
			for dx in [-1, 0, 1]:
				var m := c + Vector2i(dx, dy)
				if m.x < 0 or m.y < 0 or m.x >= size.x or m.y >= size.y:
					continue
				var i := m.y * size.x + m.x
				if dist[i] > d:
					dist[i] = d
					queue.append(m)
	return dist


func test_the_swept_distance_is_the_searched_one() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 787
	for n in 40:
		var size := Vector2i(rng.randi_range(1, 24), rng.randi_range(1, 18))
		var open_share: float = [0.0, 0.02, 0.1, 0.5][n % 4]
		var solids := {Vector2i(-1, 0): true, size: true}  # cells past the grid are passed over
		for y in size.y:
			for x in size.x:
				if rng.randf() >= open_share:
					solids[Vector2i(x, y)] = true
		check(DeepShade.distance_field(solids, size) == _searched_distance(solids, size), "grid %d (%s, %.0f%% open)" % [n, size, open_share * 100.0])


func test_room_outside_counts_as_solid() -> void:
	var size := Vector2i(10, 3)
	var solids := _mass(size, Rect2i(0, 0, 1, 3))
	var d := DeepShade.distance_field(solids, size)
	check(d[1 * size.x + 9] == 9, "the cell at the room's far edge is measured from the open air, not the frame")
	var all := _mass(size, Rect2i(0, 0, 0, 0))
	var none := DeepShade.distance_field(all, size)
	check(DeepShade.darkness_for(none[0]) == 1.0, "a room with no open air is all dark")


func test_the_lit_edge_and_the_step_in_are_untouched() -> void:
	check(DeepShade.darkness_for(1) == 0.0, "the edge tile is not darkened")
	check(DeepShade.darkness_for(2) == 0.0, "the step-in tile is not darkened")
	check(DeepShade.darkness_for(3) > 0.0, "the interior tile begins to fall off")


func test_darkness_deepens_with_distance_to_full() -> void:
	var last := -1.0
	for d in range(0, 12):
		var v := DeepShade.darkness_for(d)
		check(v >= last, "darkness never lightens deeper in (d %d)" % d)
		last = v
	check(DeepShade.darkness_for(7) == 1.0, "full darkness by START + SPAN")
	check(DeepShade.alpha_for(DeepShade.LEVELS) < 1.0, "a trace of the rock still shows at the back")
	check(DeepShade.alpha_for(DeepShade.LEVELS) > 0.75, "the back is close to black")


func test_falloff_is_dithered_steps_not_a_hard_ring() -> void:
	var size := Vector2i(16, 4)
	var solids := _mass(size, Rect2i(0, 0, 1, 4))
	var shade := DeepShade.new()
	arena.add_child(shade)
	shade.setup(solids, size)
	var y := 2 * DeepShade.TILE + 1
	var levels := []
	var mixed := false
	for x in range(0, size.x * DeepShade.TILE, DeepShade.GRAIN):
		var here := shade.level_at_pixel(Vector2(x + 0.5, y + 0.5))
		var below := shade.level_at_pixel(Vector2(x + 0.5, y + DeepShade.GRAIN + 0.5))
		check(here >= 0 and here <= DeepShade.LEVELS, "every pixel is a quantised step")
		if here != below:
			mixed = true
		if not here in levels:
			levels.append(here)
	check(levels.size() == DeepShade.LEVELS + 1, "every step from bare to full appears along the falloff (%s)" % [levels])
	check(mixed, "neighbouring blocks in a column differ inside the falloff (an ordered dither)")
	check(shade.level_at_pixel(Vector2(1.5 * DeepShade.TILE, y)) == 0, "the edge tile is bare")
	check(shade.level_at_pixel(Vector2(14.5 * DeepShade.TILE, y)) == DeepShade.LEVELS, "deep in it is full")


func test_deep_cells_are_one_rect_each() -> void:
	var size := Vector2i(20, 20)
	var solids := _mass(size, Rect2i(0, 0, 0, 0))
	var shade := DeepShade.new()
	arena.add_child(shade)
	shade.setup(solids, size)
	check(shade.rect_count() == size.x * size.y, "a uniformly deep cell is one rect, not 64 blocks (%d rects)" % shade.rect_count())



func test_ground_held_under_a_floor_is_one_rect_a_cell() -> void:
	# Pass 681: the cap under a floor made every deep cell 64 dithered blocks, and
	# the biggest rooms loaded past the 500 ms budget.
	var size := Vector2i(20, 20)
	var field := PackedFloat32Array()
	field.resize(size.x * size.y)
	field.fill(FloorShade.MAX_ALPHA / DeepShade.MAX_ALPHA)
	var rects := DeepShade.build_rects(field, size)
	check(rects.size() == size.x * size.y, "a held cell is one rect (%d rects)" % rects.size())
	check(is_equal_approx(float(rects[0][1]), FloorShade.MAX_ALPHA), "at the floor shade's full")

func test_skip_and_only_split_the_cells() -> void:
	var size := Vector2i(12, 3)
	var solids := _mass(size, Rect2i(0, 0, 1, 3))
	var secret := {Vector2i(10, 1): true}
	var main := DeepShade.new()
	arena.add_child(main)
	main.setup(solids, size, {}, secret)
	var hidden := DeepShade.new()
	arena.add_child(hidden)
	hidden.setup(solids, size, secret)
	var inside := Vector2(10.5, 1.5) * DeepShade.TILE
	var beside := Vector2(9.5, 1.5) * DeepShade.TILE
	check(main.level_at_pixel(inside) == 0, "the main shade leaves secret cells out")
	check(hidden.level_at_pixel(inside) > 0, "the secret shade draws them")
	check(main.level_at_pixel(beside) > 0, "the main shade draws the rest")
	check(hidden.level_at_pixel(beside) == 0, "the secret shade draws nothing else")


func test_a_room_sinks_its_deep_mass_and_the_secret_layer_fades_its_own() -> void:
	var text := "zone: evercrown\nsecret: 12, 2, 13, 3\n---\n"
	var rows: Array[String] = []
	for y in 14:
		rows.append("#".repeat(16))
	rows[2] = "#......#####..##"
	rows[3] = "1......#####..##"
	rows[4] = "################"
	var room := Room.from_text(text + "\n".join(rows))
	arena.add_child(room)
	var shade := room.get_node("DeepShade") as DeepShade
	check(shade != null, "the room has a deep shade")
	# Under a floor the ground stops at the floor shade's full (pass 681), a step short of the deepest.
	var held := roundi(FloorShade.MAX_ALPHA / DeepShade.MAX_ALPHA * DeepShade.LEVELS)
	check(shade.level_at_pixel(Vector2(3.5, 12.5) * Room.TILE) >= held, "mass far below the floor is dark")
	check(room._room_deep_field()[12 * 16 + 3] < 1.0, "but held at the floor shade's full, not the deepest")
	check(shade.level_at_pixel(Vector2(3.5, 4.5) * Room.TILE) == 0, "the floor's lit edge is bare")
	check(shade.level_at_pixel(Vector2(12.5, 2.5) * Room.TILE) == 0, "the hidden room under its cover is not darkened by the main shade")
	check(room.secrets != null and room.secrets.get_node_or_null("DeepShade") != null, "the secret layer carries its own shade, so it fades with the cover")
	_check_cover_shades(room)
	check(not shade.motif_blocks().is_empty(), "the room's deep mass holds its zone's forms")


## A shade over a 40 x 24 mass under a 4-row open band, for `zone`.
## A shade on the secret's cover stands over the cover's own cells (bible 12.209, pass 787).
## The cover's tiles are scaled down to fit, and the shades took that scale: the Broken
## Shrine's stood at half its size, a dark square in the open sky.
func _check_cover_shades(room: Room) -> void:
	var cover := Rect2()
	for c: Vector2i in room._secret_cells:
		var cell := Rect2(Vector2(c) * Room.TILE, Vector2.ONE * Room.TILE)
		cover = cell if cover.size == Vector2.ZERO else cover.merge(cell)
	for shade_name: String in ["DeepShade", "SoffitShade", "FloorShade"]:
		var shade := room.secrets.get_node(shade_name) as Node2D
		var twin := room.get_node(shade_name) as Node2D
		var on_room := room.get_global_transform().affine_inverse() * shade.get_global_transform()
		check(on_room.is_equal_approx(twin.transform), "%s: the cover's %s lies where the room's does (%s)" % [room.id, shade_name, on_room])
	var astray := 0
	var deep := room.secrets.get_node("DeepShade") as DeepShade
	for r: Array in deep._rects:
		var at := (r[0] as Rect2)
		at.position += room._deep_shade.position
		if not cover.grow(0.5).encloses(at):
			astray += 1
	check(astray == 0, "%s: the cover's deep shade keeps to the cover (%d rects astray)" % [room.id, astray])


func test_the_broken_shrines_secret_casts_no_shade_on_the_sky() -> void:
	var room := Room.from_file("res://levels/spires/broken_shrine.room", "spires/broken_shrine")
	arena.add_child(room)
	check(not room._secret_cells.is_empty(), "the shrine hides a room")
	_check_cover_shades(room)
	# And the cover is no pale slab: across its east end (between columns 57 and 58)
	# the ground is as dark on one side as on the other, all the way down.
	var worst := 0.0
	for y in range(26 * Room.TILE, 34 * Room.TILE, DeepShade.GRAIN):
		var dark: Array[float] = []
		for x: float in [58.0 * Room.TILE - 24.0, 58.0 * Room.TILE + 8.0]:
			var sum := 0.0
			for dx in range(0, 16, DeepShade.GRAIN):  # a whole turn of the dither
				var px := Vector2(x + dx, y + 1.0)
				var clear := 1.0
				# (Each deep shade is asked in its own frame: they lie in one place.)
				var in_field := px - room._deep_shade.position
				for shade: DeepShade in [room._deep_shade, room._cover_deep]:
					clear *= 1.0 - DeepShade.alpha_for(shade.level_at_pixel(in_field + shade.position))
				for shade: FloorShade in [room._floor_shade, room._cover_floor]:
					clear *= 1.0 - shade.drawn_alpha_at_pixel(in_field + shade.position if shade.feet else px)
				sum += (1.0 - clear) / 8.0
			dark.append(sum)
		worst = maxf(worst, absf(dark[0] - dark[1]))
	check(worst < 0.2, "the cover's east end is no edge in the ground (%.2f darker on one side)" % worst)


func _deep_mass(zone: String, motif_seed := 7, skip := {}) -> DeepShade:
	var size := Vector2i(40, 24)
	var shade := DeepShade.new()
	arena.add_child(shade)
	shade.setup(_mass(size, Rect2i(0, 0, 40, 4)), size, {}, skip, zone, motif_seed)
	return shade


func _extent(shade: DeepShade) -> Vector2:
	var sum := Vector2.ZERO
	for r: Rect2 in shade.motif_strokes():
		sum += r.size
	return sum


func test_the_deepest_mass_holds_its_zones_forms() -> void:
	# The pass 645 grade read the grub burrows' upper mass as a "dead void": the
	# deepest mass was one flat near-black (design bible 12.123, pass 647).
	var deep_area := 0.0
	for y in 24:
		deep_area += 40.0 if DeepShade.darkness_for(y - 3) >= 1.0 else 0.0
	deep_area *= DeepShade.TILE * DeepShade.TILE
	for zone in ["heartwood", "evercrown", "tower"]:
		var shade := _deep_mass(zone)
		var blocks := shade.motif_blocks()
		check(not blocks.is_empty(), "%s: the deep mass holds forms" % zone)
		var sheet := (load(DeepShade.motif_path(zone)) as Texture2D).get_image()
		var area := 0.0
		var outside := 0
		for b: Array in blocks:
			var r := b[0] as Rect2
			var texels := b[1] as Rect2
			check(Rect2(Vector2.ZERO, sheet.get_size()).encloses(texels), "%s: a tile reads its own sheet (%s)" % [zone, texels])
			check(texels.size == r.size * TilesetFactory.DENSITY, "%s: a piece is stamped at the hero's grain" % zone)
			for y in range(int(texels.position.y), int(texels.end.y)):
				for x in range(int(texels.position.x), int(texels.end.x)):
					if sheet.get_pixel(x, y).a > 0.0:
						area += 1.0 / (TilesetFactory.DENSITY * TilesetFactory.DENSITY)
			if shade.level_at_pixel(r.get_center()) < DeepShade.LEVELS - 1:
				outside += 1
		check(outside == 0, "%s: every form lies where the shade is at or near full (%d outside)" % [zone, outside])
		check(area / deep_area > 0.01 and area / deep_area < 0.3,
				"%s: the forms are faint and sparse, not a fill (%.3f of the deep mass)" % [zone, area / deep_area])
		# A form fades out toward the lit rock: nothing of it shows where the shade is short.
		for i in shade._points.size():
			var v := DeepShade.field_at(shade._field, shade._size, shade._points[i] / DeepShade.TILE)
			if v <= DeepShade.MOTIF_FROM and shade._fades[i].a > 0.01:
				check(false, "%s: a form shows %.2f where the shade is %.2f" % [zone, shade._fades[i].a, v])
				break
		var long := 0
		for r: Rect2 in shade.motif_strokes():
			if maxf(r.size.x, r.size.y) >= 2 * DeepShade.TILE:
				long += 1
		check(long * 4 >= shade.motif_strokes().size() * 3, "%s: forms are strokes tiles long, not specks" % zone)
	var roots := _extent(_deep_mass("heartwood"))
	check(roots.y > roots.x * 1.5, "roots hang downward (%s)" % roots)
	var seams := _extent(_deep_mass("tower"))
	check(seams.x > seams.y * 1.5, "bedding seams run level (%s)" % seams)
	for zone: String in DeepShade.MOTIF:
		var box := DeepShade.CELLS[DeepShade.MOTIF[zone]] as Vector2i
		var tex := load(DeepShade.motif_path(zone)) as Texture2D
		check(Vector2i(tex.get_size()) == Vector2i(box.x * DeepShade.FORMS, box.y) * TilesetFactory.DENSITY, "%s: the sheet is cut as DeepShade reads it" % zone)
	var alike := 0
	var stamped := _deep_mass("heartwood")
	var last := -1
	for b: Array in stamped.motif_blocks():
		var piece := int((b[1] as Rect2).position.x) / (96 * TilesetFactory.DENSITY)
		alike += 1 if piece != last else 0
		last = piece
	check(alike >= stamped.motif_strokes().size(), "no root stands beside its twin (%d pieces, %d changes)" % [stamped.motif_strokes().size(), alike])


func test_the_deep_forms_are_the_rooms_own_and_only_where_meant() -> void:
	check(_deep_mass("").motif_blocks().is_empty(), "no zone, no forms")
	check(_deep_mass("gym").motif_blocks().is_empty(), "a zone with no forms of its own draws none")
	var a := _deep_mass("heartwood", 3).motif_blocks()
	var b := _deep_mass("heartwood", 3).motif_blocks()
	check(a.size() == b.size() and a[0][0] == b[0][0], "the same room draws the same forms each load")
	check(_deep_mass("heartwood", 3).motif_strokes() != _deep_mass("heartwood", 4).motif_strokes(), "another room draws its own")
	var skip := {}
	for y in range(10, 24):
		for x in range(0, 20):
			skip[Vector2i(x, y)] = true
	var drawn := _deep_mass("heartwood", 3, skip)
	var leaked := 0
	for blk: Array in drawn.motif_blocks():
		if skip.has(Vector2i((blk[0] as Rect2).position / DeepShade.TILE)):
			leaked += 1
	check(leaked == 0, "a secret's cells carry no forms of the main shade (%d leaked)" % leaked)


## Pass 798: a cell's dither is worked out once for each set of values round it and
## used again wherever they repeat. Every block must still hold the step its own
## place in the field asks for, in a real room, and so must the soffit's.
func test_a_repeated_pattern_is_the_one_worked_out() -> void:
	var w := make_world({}, "vorrhallow/flooded_hall")
	await frames(1)
	var deep := w.room.get_node("DeepShade") as DeepShade
	var size := deep._size
	var per := DeepShade.TILE / DeepShade.GRAIN
	var drawn := {}
	for r: Array in DeepShade.build_rects(deep._field, size):
		var box: Rect2 = r[0]
		for y in range(int(box.position.y), int(box.end.y), DeepShade.GRAIN):
			for x in range(int(box.position.x), int(box.end.x), DeepShade.GRAIN):
				drawn[Vector2i(x, y) / DeepShade.GRAIN] = r[1]
	var wrong := 0
	for y in size.y * per:
		for x in size.x * per:
			var b := Vector2i(x, y)
			var v := DeepShade.field_at(deep._field, size, (Vector2(b) + Vector2(0.5, 0.5)) / per)
			var want := DeepShade.alpha_for(DeepShade.level_at(v, b))
			# Ground held flat under a floor is one undithered rect (pass 681).
			var held := absf(v - FloorShade.MAX_ALPHA / DeepShade.MAX_ALPHA) < 0.001
			if not held and absf(float(drawn.get(b, 0.0)) - want) > 0.001:
				wrong += 1
	check(wrong == 0, "every block of the deep shade is its own step (%d are not)" % wrong)
	var room := w.room
	var field := SoffitShade.shade_field(room._solid_look, room.size_tiles)
	var img := SoffitShade.build_image(field, room.size_tiles, room._solid_look)
	var off := 0
	var blocks := 0
	for cell: Vector2i in room._solid_look:
		for by in per:
			for bx in per:
				var b := cell * per + Vector2i(bx, by)
				var v := DeepShade.field_at(field, room.size_tiles, (Vector2(b) + Vector2(0.5, 0.5)) / per)
				var a := img.get_pixelv(b).a
				blocks += 1 if a > 0.0 else 0
				if absf(a - SoffitShade.alpha_for(SoffitShade.level_at(v, b))) > 0.01:
					off += 1
	check(off == 0, "every block of the soffit shade is its own step (%d are not)" % off)
	check(blocks == int(img.get_meta("blocks")), "and it counts what it drew (%d)" % blocks)
	w.queue_free()
