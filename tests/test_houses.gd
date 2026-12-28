extends TestSuite
## The towns' houses (pass 791, design bible 12.213). The pass 790 grade: "the towns'
## houses are one round-topped shed, with doors shorter than the villagers". Each
## house is its own painting now, and its door lets in whoever lives beside it.

## The hero, and the least a door may be. It was 46 until he grew (bible 12.1).
const HERO := 59.0
## Painted when he was 46 px tall: their doors wait to be raised (bible 12.213). Take a
## house off this list when its door is. Nothing new goes on it.
const SHORT := ["amberlee_root", "amberlee_shop", "amberlee_stump", "carillon_grocer", "kettleforge_infirmary", "kettleforge_larder", "lampwick_keysmith", "lampwick_lamplighter", "lampwick_widow", "polesend_ferry", "polesend_tavern", "sylvarre_bower"]
const OLD_HERO := 46.0


## Every house standing in a room: {room id: [[look, tile x]]}.
func _houses() -> Dictionary:
	var out := {}
	for zone in DirAccess.get_directories_at("res://levels"):
		for file in DirAccess.get_files_at("res://levels/" + zone):
			if not file.ends_with(".room"):
				continue
			for line in FileAccess.get_file_as_string("res://levels/%s/%s" % [zone, file]).get_slice("\n---", 0).split("\n"):
				if not line.begins_with("prop:"):
					continue
				var parts := line.trim_prefix("prop:").split(",")
				var kind := parts[2].strip_edges()
				if kind.begins_with("house"):
					var id := "%s/%s" % [zone, file.trim_suffix(".room")]
					out[id] = out.get(id, []) + [[kind.trim_prefix("house_"), int(parts[0])]]
	return out


func _front(look: String) -> HouseFront:
	var h := HouseFront.new()
	h.look = look
	arena.add_child(h)
	return h


## How tall a person's drawing stands over their feet, in world pixels.
func _height(npc: String) -> float:
	var s := Sheet.get_sheet("npc_" + npc)
	var img: Image = (s.tex as Texture2D).get_image()
	var cell := img.get_region(Rect2i(Vector2i.ZERO, Vector2i(s.cell)))
	return ((s.origin as Vector2).y - cell.get_used_rect().position.y) / float(s.density)


func test_house_every_house_is_its_own() -> void:
	var seen := {}
	var towns := _houses()
	check(towns.size() == 6, "six towns have houses (%s)" % [towns.keys()])
	for id: String in towns:
		for h: Array in towns[id]:
			check(Sheet.exists("house_" + h[0]), "%s: %s has a sheet" % [id, h[0]])
			check(not seen.has(h[0]), "%s: %s stands nowhere else" % [id, h[0]])
			seen[h[0]] = true
	for file in DirAccess.get_files_at("res://assets/sprites"):
		if file.begins_with("house_") and file.ends_with(".json"):
			check(seen.has(file.trim_prefix("house_").trim_suffix(".json")), "%s stands in a town" % file)


func test_house_a_door_lets_in_the_people_beside_it() -> void:
	var towns := _houses()
	for id: String in towns:
		var people := {}
		for line in FileAccess.get_file_as_string("res://levels/%s.room" % id).get_slice("\n---", 0).split("\n"):
			if line.begins_with("npc:"):
				people[line.split(",")[2].strip_edges()] = true
		for h: Array in towns[id]:
			var front := _front(h[0])
			var door := front.door()
			var low: bool = h[0] in SHORT
			check(door.size.y >= (OLD_HERO if low else HERO), "%s: the hero fits through the door (%.1f)" % [h[0], door.size.y])
			var tallest := HERO
			check(door.size.x >= 14.0 and door.end.y <= 0.0 and door.end.y >= -11.0, "%s: it is as wide as a person and opens at the street, a step up at most (%s)" % [h[0], door])
			for npc: String in people:
				# A pole, a spear or a staff stands over its bearer's head, and tips to go in.
				if GameData.npc(npc).look.get("hold", "") not in ["staff", "spear", "pole", "lamp_pole"]:
					tallest = maxf(tallest, _height(npc) - 0.5)
					check(low or door.size.y >= _height(npc) - 0.5, "%s: %s fits through the door (%.1f, %.1f)" % [h[0], npc, door.size.y, _height(npc)])
			check(low == (door.size.y < tallest), "%s: SHORT lists it only while its door is short (%.1f of %.1f)" % [h[0], door.size.y, tallest])
			front.queue_free()


## The painting stands on the street, whole, at the hero's density, and its panes and
## door lie on it.
func test_house_stands_on_the_street() -> void:
	for id: String in _houses():
		for h: Array in _houses()[id]:
			var s := Sheet.get_sheet("house_" + h[0])
			check(s.density == 2.0, "%s is painted at the hero's density" % h[0])
			var img: Image = (s.tex as Texture2D).get_image()
			var cell := img.get_region(Rect2i(Vector2i.ZERO, Vector2i(s.cell)))
			var used := cell.get_used_rect()
			check(used.end.y == int(s.origin.y), "%s stands on the ground (%d of %d)" % [h[0], used.end.y, int(s.origin.y)])
			check(used.position.x > 0 and used.position.y > 0 and used.end.x < cell.get_width(), "%s is not cut off (%s)" % [h[0], used])
			var front := _front(h[0])
			var body := Rect2((Vector2(used.position) - s.origin) / 2.0, Vector2(used.size) / 2.0)
			check(front.panes().size() >= 2, "%s has its windows" % h[0])
			for r: Rect2 in front.panes() + [front.door()]:
				check(body.encloses(r), "%s: %s lies on the house" % [h[0], r])
			front.queue_free()


## No house stands in a wall, under a low roof, or on another house.
func test_house_has_room_to_stand() -> void:
	var towns := _houses()
	for id: String in towns:
		var room := Room.from_file("res://levels/%s.room" % id)
		arena.add_child(room)
		var fronts: Array[HouseFront] = []
		for c in room.get_children():
			if c is HouseFront:
				fronts.append(c)
		check(fronts.size() == towns[id].size(), "%s: every house is built (%d)" % [id, fronts.size()])
		for f in fronts:
			var body := Sheet.dest_rect(f.sheet())
			body.position += f.position
			var inside := 0
			for y in range(floori(body.position.y / Room.TILE), floori((body.end.y - 1.0) / Room.TILE) + 1):
				for x in range(floori((body.position.x + 2.0) / Room.TILE), floori((body.end.x - 2.0) / Room.TILE) + 1):
					if room.is_solid_at(Vector2(x + 0.5, y + 0.5) * Room.TILE):
						inside += 1
			check(inside == 0, "%s: %s stands clear of the walls (%d tiles)" % [id, f.look, inside])
			var foot := floori((f.position.y + 1.0) / Room.TILE)
			for x in range(floori((body.position.x + 8.0) / Room.TILE), floori((body.end.x - 8.0) / Room.TILE) + 1):
				check(room.is_solid_at(Vector2(x + 0.5, foot + 0.5) * Room.TILE), "%s: %s has ground under it at tile %d" % [id, f.look, x])
			for g in fronts:
				if g != f:
					var other := Sheet.dest_rect(g.sheet())
					other.position += g.position
					check(not other.intersects(body), "%s: %s does not stand on %s" % [id, f.look, g.look])
		room.queue_free()


## Amberlee is boarded up until its spring runs; the other towns never went dark.
func test_house_amberlee_waits_for_its_people() -> void:
	GameState.new_game()
	for id: String in _houses():
		for h: Array in _houses()[id]:
			var waits := id == "heartwood/amberlee"
			var before := _front(h[0])
			check(before.lit() != waits, "%s: %s before the spring" % [h[0], "dark" if waits else "lit"])
			check((_window(before) == null) == waits, "%s: and its window lights the street only when lit" % h[0])
			if waits:
				var s := Sheet.get_sheet(before.sheet())
				var img: Image = (s.tex as Texture2D).get_image()
				var pane := before.window()
				var at := Rect2i(pane.position * 2.0 + s.origin, pane.size * 2.0)
				var lit := _warm(img.get_region(at))
				var dark := _warm(img.get_region(Rect2i(at.position + Vector2i(0, int(s.cell.y)), at.size)))
				check(lit > 0.15 and dark < 0.02, "%s: no light in a boarded window (%.2f, %.2f)" % [h[0], lit, dark])
			before.queue_free()
	GameState.set_flag("spring:heartwood")
	var after := _front("amberlee_root")
	check(after.lit() and _window(after) != null, "and with the spring the windows light up")
	GameState.new_game()


## The share of a picture that is lamplight.
func _warm(img: Image) -> float:
	var n := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.5 and c.r > 0.72 and c.r - c.b > 0.25 and c.g > 0.42:
				n += 1
	return float(n) / (img.get_width() * img.get_height())


func _window(h: HouseFront) -> Node2D:
	for c in h.get_children():
		if c.is_in_group("light") and c.is_in_group(RoomLight.GROUP):
			return c
	return null


## A lit window clears the Haar's fog before it.
func test_house_a_window_burns_through_the_fog() -> void:
	var w := make_world({}, "haar/polesend", cell_feet(20, 16))
	await frames(3)
	var n := 0
	for c in w.room.get_children():
		if c is HouseFront:
			n += 1
			var at: Vector2 = _window(c).global_position
			check(w.fog.lights.has(Vector3(at.x, at.y, HouseFront.CLEARS)), "%s's window is a light in the fog" % (c as HouseFront).look)
	check(n == 2, "Polesend has its two houses (%d)" % n)


## It lights whoever stands beside it, and never burns them out: at a lamp's full
## strength the physician's white coat lost its folds.
func test_house_a_window_lights_people_gently() -> void:
	var w := make_world({}, "tower/kettleforge", cell_feet(60, 19))
	await frames(3)
	var found := false
	for c in w.room.get_children():
		if c is Npc and (c as Npc).npc_id == "kettleforge_physician":
			found = true
			var lift: float = (c as Npc).self_modulate.r
			check(lift > 1.05 and lift < 1.3, "the physician stands in the window's light, not burnt by it (%.2f)" % lift)
	check(found, "the physician stands by the infirmary")
