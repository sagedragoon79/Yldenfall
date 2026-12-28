extends TestSuite
## The High Boughs' wood is one drawing, quiet behind its edge (design bible 12.243,
## pass 824). The pass 823 grade read the bark as "as bright and busy as the walking edge".

const PX := TilesetFactory.TILE * TilesetFactory.DENSITY


func _image(path: String) -> Image:
	return (load(path) as Texture2D).get_image()


## A hall in thick bark with a ramp in it.
func _hall(zone := "boughs") -> Room:
	var rows: Array = ["zone: " + zone, "---"]
	for y in 40:
		var row := ""
		for x in 70:
			var open := x >= 14 and x < 56 and y >= 12 and y < 24
			if open and y == 23 and x >= 30 and x < 40:
				row += "/" if x == 30 else ("\\" if x == 39 else "#")
			else:
				row += "." if open else "#"
		rows.append(row)
	return make_room(rows)


func _wall(layer: TileMapLayer) -> StoneWall:
	return layer.get_node_or_null("StoneWall") as StoneWall


## The share of neighbouring pixels that differ in a part of a picture.
func _busy(img: Image, box: Rect2i) -> float:
	var changed := 0
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			changed += int(img.get_pixel(x, y) != img.get_pixel(x + 1, y))
	return float(changed) / box.get_area()


func test_the_bark_is_quieter_than_the_edge() -> void:
	var wall := _image(StoneWall.path("boughs"))
	var size := StoneWall.PERIOD * PX
	check(wall.get_size() == Vector2i(size.x, size.y * 2 + StoneWall.ARCH.y * PX), "a lit half, a calm half and the hollows")
	var tile := TilesetFactory.ground(TilesetFactory.FULL)
	var edge := _busy(_image(TilesetFactory.TILES_DIR + "boughs.png"), Rect2i(tile * PX, Vector2i(PX - 1, PX)))
	var lit := _busy(wall, Rect2i(Vector2i.ZERO, size - Vector2i.ONE))
	var calm := _busy(wall, Rect2i(Vector2i(0, size.y), size - Vector2i.ONE))
	check(lit < edge * 0.7, "the wall is quieter than the edge's bark (%.3f of its pixels change, %.3f there)" % [lit, edge])
	check(calm < lit * 0.5, "and quieter still away from it (%.3f)" % calm)
	check(StoneWall.GROWN_TONES[1] < StoneWall.TONES[1] and StoneWall.GROWN_TONES[2] < StoneWall.TONES[2], "it falls away faster than stone")


func test_no_seam_and_no_tile_in_the_bark() -> void:
	var wall := _image(StoneWall.path("boughs"))
	var size := StoneWall.PERIOD * PX
	# Pixels that change across the drawing's own ends, against those across any other line.
	var seam := 0
	var inside := 0
	for y in size.y:
		seam += int(wall.get_pixel(size.x - 1, y) != wall.get_pixel(0, y))
		inside += int(wall.get_pixel(size.x / 2, y) != wall.get_pixel(size.x / 2 + 1, y))
	check(seam < inside * 2 + 40, "it runs on across its ends (%d change there, %d inside)" % [seam, inside])
	# The drawing does not repeat with the tile.
	var same := 0
	var marks := 0
	var body := wall.get_pixel(0, 0)
	var count := {}
	for x in size.x:
		var c := wall.get_pixel(x, 200)
		count[c] = count.get(c, 0) + 1
		if count[c] > count.get(body, 0):
			body = c
	for y in range(0, size.y, 3):
		for x in size.x - PX:
			if wall.get_pixel(x, y) != body:
				marks += 1
				same += int(wall.get_pixel(x + PX, y) != body)
	check(marks > 1000 and same < marks * 0.45, "a mark has no twin a tile along (%d of %d)" % [same, marks])


## Every pixel of a plate points to one middle, so the shade takes the plate as one.
func test_a_plate_has_one_middle() -> void:
	var map := _image(DeepShade.plates_path("boughs"))
	var size := StoneWall.PERIOD * TilesetFactory.TILE
	check(map.get_size() == size, "a texel to each world px of the drawing")
	var middles := {}
	for y in range(0, size.y, 2):
		for x in range(0, size.x, 2):
			var c := map.get_pixel(x, y)
			var at := Vector2i(posmod(x + c.r8 - 128, size.x), posmod(y + c.g8 - 128, size.y))
			middles[at / 4] = int(middles.get(at / 4, 0)) + 1
	var big := 0
	var held := 0
	for m: Vector2i in middles:
		if middles[m] > 150:
			big += 1
			held += middles[m]
	check(big > 25 and big < 260, "a few score of plates (%d)" % big)
	check(held > size.x * size.y / 4 * 0.75, "nearly every pixel is on one (%d of %d)" % [held, size.x * size.y / 4])


func test_the_dark_falls_by_plates_in_bark_alone() -> void:
	var room := _hall()
	var shade := room._deep_shade
	check(shade._rects.is_empty() and shade._plates != null and shade._plates.show_behind_parent, "one quad, under the roots")
	var mat := shade._plates.material as ShaderMaterial
	var field := (mat.get_shader_parameter("field") as Texture2D).get_image()
	var cells := (mat.get_shader_parameter("cells") as Texture2D).get_image()
	check(field.get_size() == room._padded_size and cells.get_size() == room._padded_size, "a texel to a cell")
	var m := room.fill_margin
	check(cells.get_pixelv(m + Vector2i(30, 18)).r8 == 0, "none in the open air")
	check(cells.get_pixelv(m + Vector2i(4, 18)).r8 == 255 and field.get_pixelv(m + Vector2i(4, 18)).r8 > 60, "by plates in a wall")
	check(cells.get_pixelv(m + Vector2i(30, 32)).r8 == 128, "as the field lies under a floor")
	check(mat.get_shader_parameter("from") == Vector2(-m * Room.TILE), "it is laid from the drawing's own corner")
	var stone := _hall("vorrhallow")
	check(stone._deep_shade._plates == null and stone._deep_shade.rect_count() > 0, "stone keeps the shade it had")


## The bark runs on through a footing and past a slope's trim; no small plates stand there.
func test_the_bark_reaches_every_trim() -> void:
	var foot := TilesetFactory.FULL & ~TilesetFactory.NE
	check(StoneWall.inset(foot).size == Vector2i.ZERO, "stone leaves a footing to its tile")
	check(StoneWall.inset(foot, true) == Rect2i(0, 0, 16, 16), "bark covers it")
	var room := _hall()
	var arrays := _wall(room.tiles)._mesh.surface_get_arrays(0)
	var verts: PackedVector2Array = arrays[Mesh.ARRAY_VERTEX]
	# (Points that no other cell's corner shares.)
	for at: Vector2 in [Vector2(30, 23) * 16 + Vector2(10, 16), Vector2(39, 23) * 16 + Vector2(6, 16)]:
		check(verts.has(at), "it comes up to the slope's trim at %s" % at)
	for i in range(0, verts.size(), 3):
		var mid := (verts[i] + verts[i + 1] + verts[i + 2]) / 3.0
		var in_east := Rect2(30 * 16, 23 * 16, 16, 16).has_point(mid)
		if in_east and mid.x - 30 * 16 + mid.y - 23 * 16 < 25.0:
			check(false, "it covers the slope's cap at %s" % mid)
			return
	check(true, "the cap is the tile's")


## A soffit's shade ended at the room's edge on a ruled line.
func test_a_soffits_shade_runs_on_past_the_room() -> void:
	var room := Room.from_file("res://levels/boughs/thorn_yard.room", "boughs/thorn_yard")
	arena.add_child(room)
	var shade := room._soffit_shade
	var m := room.fill_margin
	check(shade._image.get_size() == room._padded_size * (Room.TILE / SoffitShade.GRAIN), "it covers the fill")
	check(shade.position == -Vector2(m * Room.TILE), "and lies where the room does")
	var x := room.size_tiles.x * 8.0
	var inside := shade.level_at_pixel(Vector2(x, 4))
	check(inside > 0 and shade.level_at_pixel(Vector2(x, -4)) == inside, "over the ceiling it goes on up (step %d)" % inside)
	check(shade.level_at_pixel(Vector2(-8, 11 * 16 + 8)) > 0 or shade.level_at_pixel(Vector2(-8, 200)) > 0, "and along the way in")
	room.queue_free()


func test_a_hollow_is_whole_and_rare() -> void:
	var found := 0
	for name: String in ["thorn_yard", "sunlit_bough", "thicket_road", "windloft"]:
		var room := Room.from_file("res://levels/boughs/%s.room" % name, "boughs/" + name)
		arena.add_child(room)
		for layer: TileMapLayer in [room.tiles, room._fill]:
			var holes := _wall(layer).arches
			found += holes.size()
			for i in holes.size():
				for k in i:
					check(Vector2(holes[i].position - holes[k].position).length() >= StoneWall.HOLLOW_APART, "%s: two hollows stand apart" % name)
				for y in range(holes[i].position.y, holes[i].end.y):
					for x in range(holes[i].position.x, holes[i].end.x):
						if not room.looks_solid(Vector2i(x, y)):
							check(false, "%s: a hollow runs into the open at %d, %d" % [name, x, y])
							return
		room.queue_free()
		await frames(1)
	check(found >= 3 and found <= 16, "there are a few (%d)" % found)
