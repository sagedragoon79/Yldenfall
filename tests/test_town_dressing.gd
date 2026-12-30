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
			for x in range(0, img.get_width() - 1):
				worst = maxf(worst, _step(img, x, x + 1))
			check(at_seam <= worst, "%s loops without a seam (%.3f, %.3f elsewhere)" % [path, at_seam, worst])
			check(img.get_pixel(640, 959).a > 0.99, "%s is solid at its foot" % path)


func _step(img: Image, a: int, b: int) -> float:
	var total := 0.0
	for y in range(2, img.get_height(), 8):
		var p := img.get_pixel(a, y)
		var q := img.get_pixel(b, y)
		total += absf(p.a - q.a) + absf(p.get_luminance() * p.a - q.get_luminance() * q.a)
	return total / (img.get_height() / 8.0)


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


const STREETS := ["hearthroot/west_gate", "hearthroot/plaza", "hearthroot/market", "hearthroot/east_gate"]


## Pass 850 (12.275): Hearthroot's streets lie under a whole vault, so no shaft of light falls
## from it and nothing small hangs from its crown, 25 tiles over the street.
func test_hearthroots_vault_lets_no_light_through() -> void:
	for id: String in STREETS:
		var room := Room.from_file("res://levels/%s.room" % id)
		arena.add_child(room)
		check(room.get_node_or_null("LightShaft") == null, "%s: no shaft falls out of the stone" % id)
		var high := 0
		for piece: Array in (room.get_node("Decor") as Decor).pieces:
			high += 1 if (piece[2] as Vector2i).y <= 13 else 0
		check(high == 0, "%s: no small thing hangs at the crown (%d)" % [id, high])
		room.queue_free()
	var other := Room.from_file("res://levels/heartwood/root_shrine.room")
	arena.add_child(other)
	check(other.get_node_or_null("LightShaft") != null, "elsewhere the shafts fall as they did")
	other.queue_free()


## Its windows keep their light through the haze, and its dusk is brighter than a zone's sky.
func test_hearthroots_windows_and_dusk_are_its_light() -> void:
	for suffix: String in ["ridge", "mid"]:
		var town := Backdrop.layer_material("hearthroot", suffix, "roottown")
		check(float(town.get_shader_parameter("pane")) > 0.7, "the %s layer's panes stay lit" % suffix)
		check(is_equal_approx(town.get_shader_parameter("fade"), Backdrop.ATMOS[suffix]["fade"]), "and the rest of it recedes as it did")
		check(Backdrop.layer_material("hearthroot", suffix).get_shader_parameter("pane") == null, "no other backdrop's do")
	var far := Backdrop.layer_material("hearthroot", "far", "roottown")
	check(float(far.get_shader_parameter("fade")) < Backdrop.ATMOS["far"]["fade"] and float(far.get_shader_parameter("desat")) < Backdrop.ATMOS["far"]["desat"], "the dusk shows")
	var b := Backdrop.new()
	arena.add_child(b)
	b.set_zone("hearthroot", "roottown")
	check(float((b.layer_sprite("ridge").material as ShaderMaterial).get_shader_parameter("pane")) > 0.7, "in the room too")
	b.queue_free()


## The two doors on the plaza are painted, each its own, with their lanterns lit.
func test_the_plazas_two_doors_are_painted() -> void:
	var room := Room.from_file("res://levels/hearthroot/plaza.room")
	arena.add_child(room)
	await frames(2)
	var art := DoorMarker.ART.get_image()
	var found := {}
	for c in room.get_children():
		if not c is DoorMarker:
			continue
		var door := c as DoorMarker
		check(door.painted(), "the door to %s is painted" % door.leads_to)
		found[DoorMarker.PAINTED.get(door.leads_to, -1)] = true
		var lamps := door.get_children().filter(func(n: Node) -> bool: return n is FallLight)
		check(lamps.size() == 2, "two lanterns light its stone")
		for lamp: FallLight in lamps:
			var at := Vector2i((lamp.position + Vector2(DoorMarker.CELL.x / DoorMarker.DENSITY / 2.0, DoorMarker.CELL.y / DoorMarker.DENSITY)) * DoorMarker.DENSITY)
			var c2 := art.get_pixel(at.x + int(DoorMarker.CELL.x) * int(DoorMarker.PAINTED[door.leads_to]), at.y)
			check(c2.r > 0.85 and c2.b < 0.5, "a flame is painted at %s (%s)" % [lamp.position, c2.to_html(false)])
	check(found.has(0) and found.has(1) and found.size() == 2, "the Reeve's Hall's and the temple's, each its own")
	room.queue_free()
	var plain := DoorMarker.new()
	check(not plain.painted(), "a door elsewhere is drawn as it was")
	plain.free()
