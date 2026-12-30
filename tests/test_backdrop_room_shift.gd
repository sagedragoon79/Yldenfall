extends TestSuite
## A room shows its own stretch of the zone's backdrop (design bible 12.101, pass
## 625). The pass 620 grade saw the same floating islands in the same places in
## the Spires' storm ledge and Fallen Bridge: every room started each parallax
## layer at the same spot of the one painting its zone has.


## Where the first king stands in the ridge picture, world px: his middle and half his width.
const KING_X := 255.0
const KING_HALF := 115.0


## The distance between two shifts along the repeating art, world px.
func _apart(a: float, b: float) -> float:
	var d := absf(a - b)
	return minf(d, Backdrop.SIZE.x - d)


func _room_ids(zone: String) -> Array:
	var out := []
	for file: String in DirAccess.get_files_at("res://levels/" + zone):
		if file.ends_with(".room"):
			out.append("%s/%s" % [zone, file.get_basename()])
	return out


func _shifts(id: String) -> Array:
	var out := []
	for suffix: String in Backdrop.LAYERS:
		out.append(Backdrop.room_shift(id, suffix))
	return out


func test_backdrop_shift_a_room_slides_each_layer_its_own_way() -> void:
	for suffix: String in Backdrop.LAYERS:
		var s := Backdrop.room_shift("spires/storm_ledge", suffix)
		check(s >= 0.0 and s < Backdrop.SIZE.x, "%s: the shift is inside one repeat (%.0f)" % [suffix, s])
		check(is_equal_approx(fmod(s, Backdrop.SHIFT_STEP), 0.0), "%s: and on a whole step" % suffix)
		check(s == Backdrop.room_shift("spires/storm_ledge", suffix), "%s: and the same every time" % suffix)
	var shifts := _shifts("spires/storm_ledge")
	check(shifts[0] != shifts[1] or shifts[1] != shifts[2], "the layers are not slid as one sheet (%s)" % [shifts])
	check(Backdrop.room_shift("", "mid") == 0.0, "a room with no id slides nothing")


func test_backdrop_shift_the_graded_spires_rooms_show_different_islands() -> void:
	# The mid layer holds the sky islands: a sixth of the art (one island's share) apart at least.
	var a := Backdrop.room_shift("spires/storm_ledge", "mid")
	var b := Backdrop.room_shift("spires/fallen_bridge", "mid")
	check(_apart(a, b) >= Backdrop.SIZE.x / 6.0, "the storm ledge and the Fallen Bridge start the islands %.0f px apart" % _apart(a, b))


## The kennels' great vault runs from x 23 to 50 tiles. The first king stands whole in its west
## half, clear of the pier and the chest's ledge east of it, with the near pillar off him (12.271).
func test_the_kennels_king_stands_clear_of_the_masonry() -> void:
	var id := "vorrhallow/kings_kennels"
	check(Backdrop.SHIFT_SET.has(id + "/ridge") and Backdrop.SHIFT_SET.has(id + "/mid"), "the kennels set their king and pillars by hand")
	# The camera at the room's east end, and as he is seen from the middle of the room.
	var east := 80.0 * Room.TILE - 960.0
	var at := func(suffix: String, art_x: float, cam: float) -> float:
		return fposmod(art_x + Backdrop.room_shift(id, suffix) - cam * (Backdrop.LAYERS[suffix] as Vector2).x, Backdrop.SIZE.x)
	var king: float = at.call("ridge", KING_X, east)
	check(king > 120.0 and king < 240.0, "the king's middle is %.0f px into the view, under the vault's west half" % king)
	check(king + KING_HALF <= 354.0, "his shoulder clears the chest's ledge at 354 (%.0f)" % (king + KING_HALF))
	var midway: float = at.call("ridge", KING_X, east * 0.5)
	check(midway >= 265.0 and midway + KING_HALF <= 354.0 + east * 0.5, "from the middle of the room his crown clears the vault's haunch (%.0f)" % midway)


## The Marsh Road (12.272): the fog's pale break lies behind the scribe's punt, no great oak of the
## wood stands behind him, and the room's own fog is thin enough to see it by.
func test_the_marsh_roads_break_lies_behind_the_punt() -> void:
	var id := "haar/marsh_road"
	var room := Room.from_file("res://levels/haar/marsh_road.room", id)
	arena.add_child(room)
	var punt := room.get_children().filter(func(n: Node) -> bool: return n is ScribesPunt)[0] as ScribesPunt
	var stands := Rect2(punt.position + ScribesPunt.place().position, ScribesPunt.place().size)
	var scale := Backdrop.SIZE.x / 1280.0
	# HAAR_BREAK in tools/art/tilegen.py. The room is one view, so the camera stands at 0.
	var light := Vector2(720, 440) * scale + Vector2(Backdrop.room_shift(id, "far"), Backdrop.OFFSET.y)
	check(stands.has_point(light), "the light's heart is behind the punt (%s in %s)" % [light, stands])
	# The two standing oaks' trunks in tools/art/marsh_wood.py.
	for trunk: float in [400.0, 1040.0]:
		var x := fposmod(trunk * scale + Backdrop.room_shift(id, "ridge"), Backdrop.SIZE.x)
		check(x < stands.position.x - 40.0 or x > stands.end.x + 40.0, "an oak's trunk is clear of it (%.0f)" % x)
	var fog := float(room.header.get("fog", 1.0))
	check(fog >= 0.5 and fog <= 0.6, "the fog is thinner than the Haar's, and still there (%.2f)" % fog)
	room.queue_free()
	await frames(1)


func test_backdrop_shift_no_two_rooms_of_a_zone_show_the_same_backdrop() -> void:
	var rooms := 0
	for zone: String in DirAccess.get_directories_at("res://levels"):
		var seen := {}
		var mids := {}
		var ids := _room_ids(zone)
		for id: String in ids:
			rooms += 1
			var key := str(_shifts(id))
			check(not seen.has(key), "%s: %s and %s set the layers the same way" % [zone, id, seen.get(key, "")])
			seen[key] = id
			mids[Backdrop.room_shift(id, "mid")] = true
		# The rooms of a zone are spread along the art, not bunched at one place.
		if ids.size() >= 6:
			check(mids.size() * 2 >= mini(ids.size(), 20), "%s: %d rooms start the mid layer at %d places" % [zone, ids.size(), mids.size()])
	check(rooms > 80, "the game's rooms were looked at (%d)" % rooms)


func test_backdrop_shift_the_world_slides_the_backdrop_for_the_room_it_enters() -> void:
	var b := Backdrop.new()
	arena.add_child(b)
	b.set_zone("spires")
	b.set_room("spires/storm_ledge")
	var found := 0
	var near := 0
	for layer in b.get_children():
		var p := layer as Parallax2D
		if p == null:
			continue
		# The near layers slide too (design bible 12.132): the pass 655 grade saw the
		# foot's masses stamped in the same spots in every room.
		if p.scroll_scale == Backdrop.FORE_SCROLL:
			near += 1
			check(p.scroll_offset == Vector2(Backdrop.room_shift("spires/storm_ledge", Backdrop.NEAR_FORE), 0.0), "the foreground is slid for the room (%s)" % p.scroll_offset)
			continue
		if p.scroll_scale == Backdrop.HANG_SCROLL:
			near += 1
			check(p.scroll_offset == Vector2(Backdrop.room_shift("spires/storm_ledge", Backdrop.NEAR_HANG), 0.0), "the hanging frame is slid for the room (%s)" % p.scroll_offset)
			continue
		for suffix: String in Backdrop.LAYERS:
			if p.scroll_scale == Backdrop.LAYERS[suffix]:
				found += 1
				check(p.scroll_offset == Vector2(Backdrop.room_shift("spires/storm_ledge", suffix), 0.0), "%s is slid for the room (%s)" % [suffix, p.scroll_offset])
	check(found == 3, "the Spires' three layers were found (%d)" % found)
	check(near == 2, "the Spires' two near layers were found (%d)" % near)
	# The next room of the same zone slides them again, though the zone has not changed.
	b.set_zone("spires")
	b.set_room("spires/fallen_bridge")
	for layer in b.get_children():
		var p := layer as Parallax2D
		if p != null and p.scroll_scale == Backdrop.LAYERS["mid"]:
			check(p.scroll_offset.x == Backdrop.room_shift("spires/fallen_bridge", "mid"), "the next room's shift takes over")
		if p != null and p.scroll_scale == Backdrop.FORE_SCROLL:
			check(p.scroll_offset.x == Backdrop.room_shift("spires/fallen_bridge", Backdrop.NEAR_FORE), "and the foreground's")
	b.queue_free()
	check("backdrop.set_room(room.id)" in FileAccess.get_file_as_string("res://scripts/world/world.gd"), "World tells the backdrop which room it entered")


func test_backdrop_shift_the_foot_masses_stand_somewhere_else_in_each_room() -> void:
	# Design bible 12.132 (pass 656): the pass 655 grade saw the near masses at the
	# foot of the view "stamped in the same spots" in every frame. Each room now
	# starts the foreground and the hanging frame at its own place along their art.
	for zone: String in DirAccess.get_directories_at("res://levels"):
		var ids := _room_ids(zone)
		if ids.size() < 6:
			continue
		var fores := {}
		var hangs := {}
		for id: String in ids:
			fores[Backdrop.room_shift(id, Backdrop.NEAR_FORE)] = true
			hangs[Backdrop.room_shift(id, Backdrop.NEAR_HANG)] = true
		var n := mini(ids.size(), 20)
		check(fores.size() * 2 >= n, "%s: %d rooms start the foreground at %d places" % [zone, ids.size(), fores.size()])
		check(hangs.size() * 2 >= n, "%s: %d rooms start the hanging frame at %d places" % [zone, ids.size(), hangs.size()])
	# The two graded rooms with the masses at the same spots now show them far apart.
	var a := Backdrop.room_shift("heartwood/grub_burrows", Backdrop.NEAR_FORE)
	var b := Backdrop.room_shift("tower/foot", Backdrop.NEAR_FORE)
	check(_apart(a, b) >= 48.0, "the grub burrows and the Tower foot start the foreground %.0f px apart" % _apart(a, b))
