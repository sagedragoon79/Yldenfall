extends TestSuite
## Falls of water and honey (design bible 12.208, pass 786). The pass 785 grade:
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


func test_a_fall_is_four_tones_and_no_one_of_them_fills_it() -> void:
	for liquid: Dictionary in [FallSheet.WATER, FallSheet.HONEY]:
		for width in WIDTHS:
			var img := FallSheet.sheet_image(liquid, width)
			var counts := {}
			var solid := 0
			var rim_off := 0
			for y in range(0, FallSheet.PERIOD, 2):
				if (img.get_pixel(0, y).a == 0.0) != (FallSheet.edge(liquid, 0, y) > 0):
					rim_off += 1
				for x in width:
					var c := img.get_pixel(x, y)
					if c.a > 0.0:
						solid += 1
						counts[c.to_html()] = int(counts.get(c.to_html(), 0)) + 1
			check(rim_off == 0, "%s at %d: the sheet stops where its edge says (%d rows off)" % [liquid.id, width, rim_off])
			check(counts.size() == 4, "%s at %d: four tones (%d)" % [liquid.id, width, counts.size()])
			for tone: String in counts:
				var share := float(counts[tone]) / solid
				check(share >= 0.015 and share <= 0.7, "%s at %d: tone %s covers %.0f%%" % [liquid.id, width, tone, share * 100.0])


## The stream is at most two thirds as bright as the flat fill the grade named.
func test_honey_is_dimmer_than_its_old_flat_fill() -> void:
	var img := FallSheet.sheet_image(FallSheet.HONEY, 96)
	var sum := 0.0
	var n := 0
	for y in range(0, FallSheet.PERIOD, 2):
		for x in 96:
			var c := img.get_pixel(x, y)
			if c.a > 0.0:
				sum += c.get_luminance()
				n += 1
	check(sum / n < FLAT_HONEY * 2.0 / 3.0, "the stream's mean luminance is %.2f (%.2f as one flat fill)" % [sum / n, FLAT_HONEY])
	check(sum / n > 0.2, "and it still reads as honey")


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
				check(fall.below == 1 and fall.roofed, "the market's goes on through the spikes' row, out of a slot in the roof")
			if id.ends_with("waterfall_stair"):
				check(fall.below == 0 and not fall.roofed, "the stair's come over a lip")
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
	check(pool.streams.size() == 1 and pool.streams[0] == Rect2i(2, 0, 2, 4), "the stream is one sheet (%s)" % [pool.streams])
	for x in range(1, 5):
		check(pool.is_surface(Vector2i(x, 4)), "column %d of the pool has a skin, with no dark box under the stream" % x)
		check(not pool.is_surface(Vector2i(x, 5)), "and its bottom row has none")
	pool.free()
	var two := {Vector2i(1, 0): true, Vector2i(1, 1): true, Vector2i(5, 1): true, Vector2i(5, 2): true}
	check(SapPool.stream_blocks(two).size() == 2, "two streams are two sheets")
