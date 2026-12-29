extends TestSuite
## Falls of water and honey (design bible 12.208, pass 786; its shape 12.234, pass 812). The pass 785 grade:
## "Amber Falls' honey is a flat yellow rectangle with dashes ... the Drowned
## Market's waterfall is a hard-edged striped rectangle that stops above the
## spikes". A fall is now a sheet of strands between uneven rims, and it lands.

## The widths falls have in the game, in art pixels (3, 6 and 8 tiles).
const WIDTHS: Array[int] = [96, 192, 256]
## The luminance of the one color the honey was before pass 786.
const FLAT_HONEY := 0.68


func test_a_falls_edges_are_uneven_and_join_where_the_sheet_repeats() -> void:
	for liquid: Dictionary in [FallSheet.WATER, FallSheet.HONEY]:
		for side in 2:
			var seen := {}
			for y in FallSheet.PERIOD:
				var e := FallSheet.edge(liquid, side, y)
				seen[e] = true
				check(e >= 0 and e <= int(liquid.edge), "%s: the edge keeps inside its cells (%d)" % [liquid.id, e])
			check(seen.size() >= 4, "%s: side %d stands at four depths or more (%d)" % [liquid.id, side, seen.size()])
			check(FallSheet.edge(liquid, side, 0) == FallSheet.edge(liquid, side, FallSheet.PERIOD), "%s: and closes on itself" % liquid.id)
		var apart := 0
		for y in FallSheet.PERIOD:
			if FallSheet.edge(liquid, 0, y) != FallSheet.edge(liquid, 1, y):
				apart += 1
		check(apart > FallSheet.PERIOD / 3, "%s: the two sides are not mirrored (%d rows differ)" % [liquid.id, apart])


## The sheet is steps on the liquid's ramp (12.234): what a pixel holds, 1 to 4.
func _steps(img: Image) -> Dictionary:
	var counts := {}
	for y in range(0, img.get_height(), 2):
		for x in img.get_width():
			var i := roundi(img.get_pixel(x, y).r * 255.0)
			counts[i] = int(counts.get(i, 0)) + 1
	return counts


func test_a_fall_is_four_tones_and_no_one_of_them_fills_it() -> void:
	for liquid: Dictionary in [FallSheet.WATER, FallSheet.HONEY]:
		check(FallSheet.ramp(liquid).size() == 6, "%s: four tones, a thread and foam" % liquid.id)
		for width in WIDTHS:
			var counts := _steps(FallSheet.sheet_image(liquid, width))
			var all := 0
			for step: int in counts:
				all += counts[step]
			for step in range(1, 5):
				var share := float(counts.get(step, 0)) / all
				check(share >= 0.015 and share <= 0.7, "%s at %d: tone %d covers %.0f%%" % [liquid.id, width, step, share * 100.0])
			check(counts.size() == 4, "%s at %d: and nothing else (%s)" % [liquid.id, width, counts.keys()])


## The stream is at most two thirds as bright as the flat fill the grade named.
func test_honey_is_dimmer_than_its_old_flat_fill() -> void:
	var counts := _steps(FallSheet.sheet_image(FallSheet.HONEY, 96))
	var sum := 0.0
	var n := 0
	for step: int in counts:
		sum += (FallSheet.ramp(FallSheet.HONEY)[step - 1] as Color).get_luminance() * counts[step]
		n += counts[step]
	check(sum / n < FLAT_HONEY * 2.0 / 3.0, "the stream's mean luminance is %.2f (%.2f as one flat fill)" % [sum / n, FLAT_HONEY])
	check(sum / n > 0.2, "and it still reads as honey")


## The share of a fall's width its ropes cover at row `y`.
func _covered(liquid: Dictionary, width: int, rows: int, roofed: bool, y: int) -> float:
	var n := 0
	for x in width:
		for i in FallSheet.rope_count(liquid, width):
			var s := FallSheet.span(liquid, i, width, rows, roofed, y)
			if x >= s.x and x < s.y:
				n += 1
				break
	return float(n) / width


## Pass 811's grade: a waterfall is "a straight-sided box". Water leaves the roof
## in ropes of different sizes, at different heights, that join on the way down.
func test_water_parts_at_its_source_and_joins_as_it_falls() -> void:
	for size: Vector2i in [Vector2i(96, 416), Vector2i(256, 608)]:
		var n := FallSheet.rope_count(FallSheet.WATER, size.x)
		check(n >= 2 and n <= FallSheet.MOST_ROPES, "%d art px: %d ropes" % [size.x, n])
		var high := _covered(FallSheet.WATER, size.x, size.y, true, 40)
		var low := _covered(FallSheet.WATER, size.x, size.y, true, size.y - 40)
		check(high < 0.7, "%d: gaps between the ropes under the roof (%.0f%% covered)" % [size.x, high * 100.0])
		check(low > high + 0.15 and low > 0.75, "%d: and they join lower down (%.0f%%)" % [size.x, low * 100.0])
		var starts := {}
		var wide: Array[float] = []
		for i in n:
			var y := 0
			while FallSheet.span(FallSheet.WATER, i, size.x, size.y, true, y).y <= 0.0:
				y += 1
			starts[y] = true
			var s := FallSheet.span(FallSheet.WATER, i, size.x, size.y, true, size.y / 2)
			wide.append(s.y - s.x)
		check(starts.size() == n, "%d: no two ropes leave the stone at one height (%s)" % [size.x, starts.keys()])
		check(wide.max() > wide.min() * 1.4, "%d: one carries more than another (%s)" % [size.x, wide])
		check(_covered(FallSheet.WATER, size.x, size.y, false, 2) > 0.9, "%d: over an open lip it spills all the way across" % size.x)


func test_honey_thins_as_it_falls_and_spreads_at_its_foot() -> void:
	for size: Vector2i in [Vector2i(96, 704), Vector2i(64, 320)]:
		var at := func(y: int) -> float:
			var s := FallSheet.span(FallSheet.HONEY, 0, size.x, size.y, true, y)
			return (s.y - s.x) / size.x
		check(at.call(0) > 0.9, "%s: as wide as the split it leaves (%.2f)" % [size, at.call(0)])
		check(at.call(size.y * 4 / 5) < 0.66, "%s: two thirds of that or less low down (%.2f)" % [size, at.call(size.y * 4 / 5)])
		check(at.call(size.y - 1) > at.call(size.y * 4 / 5) + 0.15, "%s: and it spreads into its heap" % size)
		for i in [1, 2]:
			var ends := 0
			for y in size.y:
				if FallSheet.span(FallSheet.HONEY, i, size.x, size.y, true, y).y > 0.0:
					ends = y
			check(ends > size.y / 10 and ends < size.y / 2, "%s: string %d ends in the air, in a drop (%d)" % [size, i, ends])


## Every rope stays in the cells that push or slow you, so no water is harmless.
func test_a_falls_ropes_stay_in_its_cells() -> void:
	for liquid: Dictionary in [FallSheet.WATER, FallSheet.HONEY]:
		for width in WIDTHS:
			var out := 0
			for i in FallSheet.rope_count(liquid, width):
				for y in 600:
					var s := FallSheet.span(liquid, i, width, 600, y % 2 == 0, y)
					if s.x < 0.0 or s.y > width or s.y < s.x:
						out += 1
			check(out == 0, "%s at %d: %d rows run past the sides" % [liquid.id, width, out])


## The shader draws what the game's falls bake: its repeat, its ropes, its ramp.
func test_the_shader_and_the_sheet_agree() -> void:
	var code := (FallBody.SHADER as Shader).code
	check(code.contains("PERIOD = %d;" % FallSheet.PERIOD), "one repeat")
	check(code.contains("STEPS = %d;" % FallSheet.ramp(FallSheet.WATER).size()) and code.contains("ramp[%d]" % FallSheet.ramp(FallSheet.WATER).size()), "one ramp")
	check(code.contains("floor(local * %.1f)" % FallSheet.DENSITY), "one density")
	var set_names := {}
	for u: Dictionary in FallBody.SHADER.get_shader_uniform_list():
		set_names[u.name] = true
	var body := FallBody.new()
	body.setup(FallSheet.WATER, Vector2(48, 100), 120.0, 0.0, true, 0.7)
	var mat := body.material as ShaderMaterial
	for u: String in set_names:
		if u != "tint":
			check(mat.get_shader_parameter(u) != null, "the body sets %s" % u)
	body.time = 0.5
	check(mat.get_shader_parameter("fallen") == FallSheet.fallen(FallSheet.WATER, 0.5), "and it runs with time")
	check(FallSheet.fallen(FallSheet.WATER, 0.5) != FallSheet.fallen(FallSheet.WATER, 0.6), "which moves the water")
	body.free()


func test_the_threads_run_at_speeds_of_their_own() -> void:
	for liquid: Dictionary in [FallSheet.WATER, FallSheet.HONEY]:
		var speeds: Array = [liquid.speed] + liquid.thread_speed
		check(speeds.size() == FallSheet.THREADS + 1, "%s: a speed for every layer" % liquid.id)
		for i in range(1, speeds.size()):
			check(speeds[i] > speeds[i - 1] * 1.2, "%s: layer %d outruns the one under it" % [liquid.id, i])
	check(FallSheet.HONEY.speed * 4.0 < FallSheet.WATER.speed, "honey crawls beside water")


## Every room with an `f` cell in its grid.
func _rooms_with_falls() -> Array[String]:
	var out: Array[String] = []
	for zone in DirAccess.get_directories_at("res://levels"):
		for file in DirAccess.get_files_at("res://levels/" + zone):
			if not file.ends_with(".room"):
				continue
			var text := FileAccess.get_file_as_string("res://levels/%s/%s" % [zone, file])
			if text.get_slice("\n---\n", 1).contains("f"):
				out.append(zone + "/" + file.get_basename())
	return out


## Every fall in the game reaches stone, water or sap; none stops in the air.
func test_every_fall_lands() -> void:
	var seen := 0
	for id in _rooms_with_falls():
		var room := Room.from_file("res://levels/%s.room" % id, id)
		arena.add_child(room)
		await frames(1)
		for c in room.get_children():
			if not c is Waterfall:
				continue
			seen += 1
			var fall := c as Waterfall
			var under := Vector2(fall.position.x + 8.0, fall.position.y + fall.foot() + 8.0)
			check(room.is_solid_at(under), "%s: the fall at %s lands on stone" % [id, fall.cells])
			check(fall.pixel_rect().size.y == fall.cells.size.y * 16.0, "%s: and pushes only in its own cells" % id)
			if id.ends_with("market"):
				check(fall.below == 1 and not fall.roofed, "the market's goes on through the spikes' row, over the lip of the king's conduit")
				check(fall._fed.x > 0 and fall._fed.y == 0 and fall.crest() > 16.0, "it is fed from the west, so its crest falls away to the east (%s, %.0f px)" % [fall._fed, fall.crest()])
				check(fall.crest_at(1.0) == 0.0 and fall.crest_at(127.0) > fall.crest_at(64.0) * 2.0, "in an arc, from nothing at the lip")
				check(fall._sheet._mat.get_shader_parameter("crest") == fall.crest() * FallSheet.DENSITY and fall._sheet._mat.get_shader_parameter("fed_from") == 0, "and the sheet is cut to it")
				check(fall.great() and (fall.get_children().filter(func(n: Node) -> bool: return n is FallLight)[0] as FallLight).glow_radius >= Waterfall.GREAT_REACH, "a great fall's light reaches its banks")
			if id.ends_with("waterfall_stair"):
				check(fall.below == 0 and not fall.roofed, "the stair's come over a lip")
				check(fall._fed.x + fall._fed.y > 0, "fed by a stream over the floor beside it (%s)" % fall._fed)
				check(fall._open[0] != fall._open[1], "and they run off over the floor on their open side")
			if id.ends_with("market"):
				check(fall._corners.size() == 2, "the market's breaks on both corners of its pit (%s)" % [fall._corners])
			var lights := fall.get_children().filter(func(n: Node) -> bool: return n is FallLight and n.is_in_group(RoomLight.GROUP))
			check(lights.size() == 1 and (lights[0] as FallLight).position.y > fall.foot() - 24.0, "%s: it lights the stone at its foot" % id)
		room.queue_free()
		await frames(1)
	check(seen >= 8, "eight falls or more in the game (%d)" % seen)


func test_a_pool_is_lit_on_top_under_the_stream_too() -> void:
	var pool := SapPool.new()
	for y in 4:
		pool.cells[Vector2i(2, y)] = true
		pool.cells[Vector2i(3, y)] = true
	for x in range(1, 5):
		pool.cells[Vector2i(x, 4)] = true
		pool.cells[Vector2i(x, 5)] = true
	pool.falls = SapPool.find_falls(pool.cells, func(c: Vector2i) -> bool: return c.y >= 4)
	check(pool.get_children().filter(func(n: Node) -> bool: return n is FallLight).size() == 1, "and it lights the pool it lands in")
	check(pool.streams.size() == 1 and pool.streams[0] == Rect2i(2, 0, 2, 4), "the stream is one sheet (%s)" % [pool.streams])
	for x in range(1, 5):
		check(pool.is_surface(Vector2i(x, 4)), "column %d of the pool has a skin, with no dark box under the stream" % x)
		check(not pool.is_surface(Vector2i(x, 5)), "and its bottom row has none")
	pool.free()
	var two := {Vector2i(1, 0): true, Vector2i(1, 1): true, Vector2i(5, 1): true, Vector2i(5, 2): true}
	check(SapPool.stream_blocks(two).size() == 2, "two streams are two sheets")


## Pass 811's grade called the Amber Falls "a hard-edged slab": its top was a box
## of pool in the roof. What runs down the split is the stream itself.
func test_the_amber_fall_comes_out_of_the_roof() -> void:
	var room := Room.from_file("res://levels/heartwood/amber_falls.room", "heartwood/amber_falls")
	arena.add_child(room)
	await frames(1)
	var pool: SapPool = room._sap_node
	check(pool.streams.size() == 1, "one stream (%s)" % [pool.streams])
	var s: Rect2i = pool.streams[0]
	check(pool._split(s), "stone stands right over it (%s)" % s)
	check(pool.is_surface(s.position + Vector2i(0, s.size.y)), "and its pool still has a skin")
	room.queue_free()
	await frames(1)
	# A pool wider than what drains it is still a pool.
	var wide := {}
	for x in 5:
		wide[Vector2i(x, 0)] = true
	for y in range(1, 4):
		wide[Vector2i(2, y)] = true
	var falls := SapPool.find_falls(wide, func(c: Vector2i) -> bool: return c.y == 0)
	check(falls.has(Vector2i(2, 1)) and not falls.has(Vector2i(2, 0)), "a pool over a narrower stream is not part of it")
