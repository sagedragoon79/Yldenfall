extends TestSuite
## The Heartwood's walls are one drawing of roots grown into one another (design bible 12.259,
## pass 836). The grades read its bark as "visibly tiled", the worst of any zone.

const PX := TilesetFactory.TILE * TilesetFactory.DENSITY


func _image(path: String) -> Image:
	return (load(path) as Texture2D).get_image()


## The share of neighbouring pixels that differ in a part of a picture.
func _busy(img: Image, box: Rect2i) -> float:
	var changed := 0
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			changed += int(img.get_pixel(x, y) != img.get_pixel(x + 1, y))
	return float(changed) / box.get_area()


func _light(img: Image, box: Rect2i) -> float:
	var sum := 0.0
	for y in range(box.position.y, box.end.y, 2):
		for x in range(box.position.x, box.end.x, 2):
			sum += img.get_pixel(x, y).get_luminance()
	return sum * 4.0 / box.get_area()


func test_the_wood_is_quieter_and_darker_than_the_edge() -> void:
	check("heartwood" in StoneWall.GROWN and StoneWall.stands_in("heartwood"), "the Heartwood's wall is grown")
	var wall := _image(StoneWall.path("heartwood"))
	var size := StoneWall.PERIOD * PX
	check(wall.get_size() == Vector2i(size.x, size.y * 2 + StoneWall.ARCH.y * PX), "a lit half, a calm half and the hollows")
	var atlas := _image(TilesetFactory.TILES_DIR + "heartwood.png")
	var tile := Rect2i(TilesetFactory.ground(TilesetFactory.FULL) * PX, Vector2i(PX - 1, PX))
	var edge := _busy(atlas, tile)
	var lit := _busy(wall, Rect2i(Vector2i.ZERO, size - Vector2i.ONE))
	var calm := _busy(wall, Rect2i(Vector2i(0, size.y), size - Vector2i.ONE))
	check(lit < edge * 0.7, "the wall is quieter than the edge's wood (%.3f of its pixels change, %.3f there)" % [lit, edge])
	check(calm < lit * 0.6, "and quieter still away from it (%.3f)" % calm)
	# The walking line stays the brightest: its trim against the drawing's lit face.
	var top := Rect2i(TilesetFactory.ground(TilesetFactory.EDGE_TOP) * PX + Vector2i(0, 8), Vector2i(PX, 12))
	var line := _light(atlas, top)
	var face := _light(wall, Rect2i(Vector2i.ZERO, size))
	check(face < line * 0.8, "it lies darker than the floor's edge (%.3f, %.3f there)" % [face, line])


func test_no_seam_and_no_ruled_line_in_the_roots() -> void:
	var wall := _image(StoneWall.path("heartwood"))
	var size := StoneWall.PERIOD * PX
	var seam := 0
	var inside := 0
	for y in size.y:
		seam += int(wall.get_pixel(size.x - 1, y) != wall.get_pixel(0, y))
		inside += int(wall.get_pixel(size.x / 2, y) != wall.get_pixel(size.x / 2 + 1, y))
	check(seam < inside * 2 + 40, "it runs on across its ends (%d change there, %d inside)" % [seam, inside])
	# A root's side that stood straight for three tiles read as a break in the wall.
	var longest := 0
	for x in size.x - 1:
		var run := 0
		for y in size.y:
			run = run + 1 if wall.get_pixel(x, y) != wall.get_pixel(x + 1, y) else 0
			longest = maxi(longest, run)
	check(longest < PX * 2, "no side stands straight for two tiles (%d px)" % longest)


## The size of every root, in tiles, from the map the deep shade reads.
func test_the_roots_are_of_very_uneven_size() -> void:
	var map := _image(DeepShade.plates_path("heartwood"))
	var size := StoneWall.PERIOD * TilesetFactory.TILE
	check(map.get_size() == size, "a texel to each world px of the drawing")
	var held := {}
	for y in range(0, size.y, 2):
		for x in range(0, size.x, 2):
			var c := map.get_pixel(x, y)
			var at := Vector2i(posmod(x + c.r8 - 128, size.x), posmod(y + c.g8 - 128, size.y)) / 4
			held[at] = int(held.get(at, 0)) + 1
	var areas: Array[float] = []
	for at: Vector2i in held:
		if held[at] >= 16:
			areas.append(held[at] * 4.0 / (TilesetFactory.TILE * TilesetFactory.TILE))
	areas.sort()
	check(areas.size() > 60 and areas.size() < 500, "some hundreds of roots at most (%d)" % areas.size())
	check(areas[-1] >= 15.0, "the greatest shows over %.0f tiles" % areas[-1])
	check(areas[-1] > areas[areas.size() / 2] * 5.0, "many times the middling one's %.1f" % areas[areas.size() / 2])
