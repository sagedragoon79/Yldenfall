extends TestSuite
## A town's own backdrop and the scatter between its houses (design bible 12.255).


## {room id: its header lines} for every room.
func _headers() -> Dictionary:
	var out := {}
	for zone in DirAccess.get_directories_at("res://levels"):
		for file in DirAccess.get_files_at("res://levels/" + zone):
			if file.ends_with(".room"):
				out["%s/%s" % [zone, file.trim_suffix(".room")]] = FileAccess.get_file_as_string("res://levels/%s/%s" % [zone, file]).get_slice("\n---", 0).split("\n")
	return out


func test_a_town_backdrop_is_whole_and_loops() -> void:
	var towns := {}
	for id: String in _headers():
		for line: String in _headers()[id]:
			if line.begins_with("backdrop:"):
				towns[line.trim_prefix("backdrop:").strip_edges()] = true
	for town: String in ["lampwick", "polesend", "sylvarre", "amberlee", "carillon", "kettleforge", "roottown"]:
		check(towns.has(town), "%s has a backdrop of its own" % town)
	for town: String in towns:
		for suffix: String in Backdrop.LAYERS:
			var path := Backdrop.DIR + "%s_%s.png" % [town, suffix]
			check(ResourceLoader.exists(path), "%s is there" % path)
			var img := (load(path) as Texture2D).get_image()
			check(img.get_size() == Vector2i(1280, 960), "%s is a layer's size" % path)
			# Across the seam the picture changes no more than it does anywhere else.
			var at_seam := _step(img, img.get_width() - 1, 0)
			var worst := 0.0
			for x in range(0, img.get_width() - 1, 16):
				worst = maxf(worst, _step(img, x, x + 1))
			check(at_seam <= worst, "%s loops without a seam (%.3f, %.3f elsewhere)" % [path, at_seam, worst])
			check(img.get_pixel(640, 959).a > 0.99, "%s is solid at its foot" % path)


func _step(img: Image, a: int, b: int) -> float:
	var total := 0.0
	for y in range(0, img.get_height(), 4):
		var p := img.get_pixel(a, y)
		var q := img.get_pixel(b, y)
		total += absf(p.a - q.a) + absf(p.get_luminance() * p.a - q.get_luminance() * q.a)
	return total / (img.get_height() / 4.0)


## A street with painted houses on it has its own town behind it and scatter between them.
func test_every_town_with_houses_is_dressed() -> void:
	var headers := _headers()
	var towns := 0
	for id: String in headers:
		var lines := Array(headers[id])
		if not lines.any(func(l: String) -> bool: return l.contains(", house_")):
			continue
		towns += 1
		check(lines.any(func(l: String) -> bool: return l.begins_with("backdrop:")), "%s has its backdrop" % id)
		check(lines.filter(func(l: String) -> bool: return l.contains(", scatter_")).size() >= 6, "%s has its scatter" % id)
	check(towns >= 6, "the towns are found (%d)" % towns)


## The next room of the zone gets the zone's layers back.
func test_the_backdrop_is_the_towns_only_in_town() -> void:
	var b := Backdrop.new()
	arena.add_child(b)
	b.set_zone("haar", "lampwick")
	check(_picture(b) == "lampwick_mid.png", "in Lampwick (%s)" % _picture(b))
	b.set_zone("haar")
	check(_picture(b) == "haar_mid.png", "and out of it (%s)" % _picture(b))
	b.queue_free()


func _picture(b: Backdrop) -> String:
	return ((b._layers.mid as Parallax2D).get_child(0) as Sprite2D).texture.resource_path.get_file()


## Every piece is on level ground, clear of the walls, and off the doors.
func test_scatter_stands_in_the_gaps() -> void:
	var headers := _headers()
	var pieces := 0
	for id: String in headers:
		if not Array(headers[id]).any(func(l: String) -> bool: return l.contains("scatter_")):
			continue
		var room := Room.from_file("res://levels/%s.room" % id)
		arena.add_child(room)
		var doors: Array[Rect2] = []
		for c in room.get_children():
			if c is HouseFront:
				var d := (c as HouseFront).door()
				d.position += (c as HouseFront).position
				doors.append(d)
		for c in room.get_children():
			if not (c is SetPiece and (c as SetPiece).sheet.begins_with("scatter_")):
				continue
			pieces += 1
			var piece := c as SetPiece
			var body := Sheet.dest_rect(piece.sheet)
			body.position += piece.position
			for d in doors:
				check(not d.intersects(body), "%s: %s is off the door" % [id, piece.sheet])
			for x in range(floori((body.position.x + 8.0) / Room.TILE), floori((body.end.x - 8.0) / Room.TILE) + 1):
				var foot := floori((piece.position.y + 1.0) / Room.TILE)
				var under := Vector2(x + 0.5, foot + 0.5) * Room.TILE
				check(room.is_solid_at(under) or room.tiles.get_cell_source_id(Vector2i(x, foot)) != -1, "%s: %s has ground at tile %d" % [id, piece.sheet, x])
				check(not room.is_solid_at(under - Vector2(0, Room.TILE)), "%s: %s is not in a wall at tile %d" % [id, piece.sheet, x])
		room.queue_free()
	check(pieces >= 70, "the scatter is built (%d)" % pieces)
