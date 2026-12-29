extends TestSuite
## The Evercrown's flesh is one drawing of petals of very uneven size (design bible 12.250,
## pass 831). The grades read its cells as "hex scales, one size over huge masses".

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


func test_the_flesh_is_quieter_than_the_edge() -> void:
	check("evercrown" in StoneWall.GROWN and StoneWall.stands_in("evercrown"), "the Evercrown's wall is grown")
	var wall := _image(StoneWall.path("evercrown"))
	var size := StoneWall.PERIOD * PX
	check(wall.get_size() == Vector2i(size.x, size.y * 2 + StoneWall.ARCH.y * PX), "a lit half, a calm half and the hollows")
	var tile := TilesetFactory.ground(TilesetFactory.FULL)
	var edge := _busy(_image(TilesetFactory.TILES_DIR + "evercrown.png"), Rect2i(tile * PX, Vector2i(PX - 1, PX)))
	var lit := _busy(wall, Rect2i(Vector2i.ZERO, size - Vector2i.ONE))
	var calm := _busy(wall, Rect2i(Vector2i(0, size.y), size - Vector2i.ONE))
	check(lit < edge * 0.7, "the wall is quieter than the edge's cells (%.3f of its pixels change, %.3f there)" % [lit, edge])
	check(calm < lit * 0.6, "and quieter still away from it (%.3f)" % calm)
	var seam := 0
	var inside := 0
	for y in size.y:
		seam += int(wall.get_pixel(size.x - 1, y) != wall.get_pixel(0, y))
		inside += int(wall.get_pixel(size.x / 2, y) != wall.get_pixel(size.x / 2 + 1, y))
	check(seam < inside * 2 + 40, "it runs on across its ends (%d change there, %d inside)" % [seam, inside])


## The size of every petal, in tiles, from the map the deep shade reads.
func test_no_two_petals_are_of_a_size() -> void:
	var map := _image(DeepShade.plates_path("evercrown"))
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
	check(areas.size() > 50 and areas.size() < 400, "a hundred or so petals (%d)" % areas.size())
	check(areas[-1] >= 15.0, "the greatest holds %.0f tiles" % areas[-1])
	check(areas[-1] > areas[areas.size() / 2] * 5.0, "many times the middling one's %.1f" % areas[areas.size() / 2])


## A piece that hangs from a grown ceiling was striped, column by column.
func test_what_hangs_from_a_grown_ceiling_is_in_one_shade() -> void:
	for zone: String in ["evercrown", "boughs", "heartwood", "haar"]:
		var rows: Array = ["zone: " + zone, "---"]
		for y in 40:
			var row := ""
			for x in 70:
				row += "." if x >= 8 and x < 62 and y >= 10 and y < 30 else "#"
			rows.append(row)
		var room := make_room(rows)
		var soffit: BrokenSoffit = null
		for n: Node in room.find_children("*", "", true, false):
			if n is BrokenSoffit:
				soffit = n
		check(soffit != null and soffit._mesh != null, "%s: pieces hang" % zone)
		if soffit == null or soffit._mesh == null:
			continue
		var tones := {}
		for c: Color in soffit._mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
			tones[snappedf(c.r, 0.01)] = true
		var striped := tones.has(snappedf(BrokenSoffit.LIT, 0.01))
		check(striped == (zone == "haar"), "%s: its pieces' tones are %s" % [zone, tones.keys()])
