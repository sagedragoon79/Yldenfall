extends TestSuite
## BrokenFace: a wall is not a ruled line (design bible 12.260, pass 837). The pass 836
## grade named rooms "cut out in ruler-straight verticals" once the walls flowed.

const HIGH := 30


## A hall `air` cells wide and `HIGH` tall between two upright walls four thick.
func _hall(zone: String, air: int, extra := {}, header: Array = []) -> Room:
	var rows: Array = ["zone: " + zone]
	rows.append_array(header)
	rows.append("---")
	for y in HIGH + 6:
		var row := ""
		for x in air + 8:
			var solid := y < 3 or y >= 3 + HIGH or x < 4 or x >= 4 + air
			row += String(extra.get(Vector2i(x, y), "#" if solid else "."))
		rows.append(row)
	return make_room(rows)


func _faces(room: Room) -> BrokenFace:
	return room.get_node_or_null("BrokenFace") as BrokenFace


## [farthest, longest stretch of one reach, distinct reaches] of a face.
func _read(out: PackedInt32Array) -> Array:
	var most := 0
	var same := 1
	var longest := 1
	var kinds := {}
	for i in out.size():
		most = maxi(most, out[i])
		kinds[out[i]] = true
		same = same + 1 if i > 0 and out[i] == out[i - 1] else 1
		longest = maxi(longest, same)
	return [most, longest, kinds.size()]


func test_an_upright_wall_is_not_ruled() -> void:
	for zone: String in BrokenSoffit.ZONES:
		var room := _hall(zone, 40)
		var f := _faces(room)
		if not check(f != null and f.faces.size() == 2, "%s: both walls are broken" % zone):
			room.free()
			continue
		for face: Dictionary in f.faces:
			var got := _read(face.out)
			var laid := BrokenSoffit.COURSES.has(zone)
			check(got[0] >= (6 if laid else 9) and got[0] <= (BrokenFace.LAID if laid else BrokenFace.VAST), "%s: it comes out by a good part of a tile (%d px)" % [zone, got[0]])
			check(got[1] <= 7 * Room.TILE, "%s: no stretch is ruled for long (%d px)" % [zone, got[1]])
			check(got[2] >= 4, "%s: by many depths (%d)" % [zone, got[2]])
		check(f.faces[0].out != f.faces[1].out, "%s: the two walls are not alike" % zone)
		room.free()


## A lip with a flat top is a ledge to the eye, and nothing here holds a foot.
func test_no_swell_looks_like_a_ledge() -> void:
	for zone: String in BrokenSoffit.ZONES:
		var room := _hall(zone, 40)
		var most := 0
		for face: Dictionary in _faces(room).faces:
			var out: PackedInt32Array = face.out
			for i in range(1, out.size()):
				most = maxi(most, out[i] - out[i - 1])
		check(most <= (BrokenFace.LAID / 2 if BrokenSoffit.COURSES.has(zone) else 4), "%s: no step out is as wide as a foothold (%d px)" % [zone, most])
		room.free()


func test_a_narrow_way_and_a_standing_body_keep_their_room() -> void:
	check(BrokenFace.reach_cap(2) == 0, "a two cell shaft keeps its walls whole")
	var hall := _hall("heartwood", 40)
	var caps: PackedInt32Array = BrokenFace.face_runs(hall._solid_look, {}, {}, {}, hall.size_tiles)[0][2]
	check(caps[caps.size() - 40] == BrokenFace.NARROW and caps[caps.size() - 90] > BrokenFace.NARROW, "beside a body it may come out %d px, and %d over its head" % [caps[caps.size() - 40], caps[caps.size() - 90]])
	hall.free()
	for zone: String in ["heartwood", "haar", "tower"]:
		for air: int in [2, 5, 9, 40]:
			var room := _hall(zone, air)
			var cap := BrokenFace.reach_cap(air)
			var over := false
			var low := 0
			for face: Dictionary in _faces(room).faces:
				var out: PackedInt32Array = face.out
				for i in out.size():
					over = over or out[i] > cap
					if i >= out.size() - BrokenFace.STANDING * Room.TILE:
						low = maxi(low, out[i])
			check(not over, "%s, %d cells of air: never past %d px" % [zone, air, cap])
			check(low <= BrokenFace.NARROW, "%s, %d cells of air: shallow where a body stands (%d px)" % [zone, air, low])
			room.free()


func test_what_stands_by_a_wall_keeps_it_bare() -> void:
	var room := _hall("heartwood", 40, {Vector2i(4, 15): "\"", Vector2i(4, 16): "\""})
	var f := _faces(room)
	var bare := true
	for y in range(15 * Room.TILE, 17 * Room.TILE):
		bare = bare and f.reach_at(4 * Room.TILE, y, true) == 0
	check(bare, "nothing swells over a ladder")
	check(f.get_child_count() == 0 and f.z_index == 0, "it has no body and stands on the play layer")
	check(room.get_node("Tiles").get_index() < f.get_index() and f.get_index() < room.get_node("RoomLight").get_index(), "over the tiles, under the room's light and every actor")
	check(room.get_node("BrokenFaceRoot").get_index() > room.get_node("EdgeShade").get_index(), "what overlaps the wall lies over its shade")
	room.free()
	# What grows on a wall is drawn behind its pieces, so they stay off it.
	room = Room.from_file("res://levels/heartwood/hornet_gallery.room")
	f = _faces(room)
	var grown := 0
	var clear := true
	for piece: Array in (room.get_node("Decor") as Decor).pieces:
		if int(piece[0]) < 2:
			continue
		grown += 1
		var east: bool = piece[0] == 2
		var cell: Vector2i = piece[2]
		for y in range(cell.y * Room.TILE, (cell.y + 2) * Room.TILE):
			clear = clear and f.reach_at((cell.x if east else cell.x + 1) * Room.TILE, y, east) == 0
	check(grown >= 3 and clear, "no fungus is covered (%d of them)" % grown)
	room.free()


## A ruled face among swelling ones would give a secret away, and a swell left standing
## when its cover fades would hang in the air.
func test_a_secret_swells_with_its_wall_and_fades_with_its_cover() -> void:
	var extra := {}
	for y in range(8, 28):
		extra[Vector2i(3, y)] = "%"
	var room := _hall("heartwood", 40, extra)
	var f := _faces(room)
	check(room.secrets != null and f.cover != null and f.cover.get_parent() == room.secrets, "its part lies on the cover")
	var most := 0
	for y in range(8 * Room.TILE, 28 * Room.TILE):
		most = maxi(most, f.reach_at(4 * Room.TILE, y, true))
	check(most >= 6, "the cover's face swells too (%d px)" % most)
	check(f._meshes[2] != null, "and is drawn there")
	room.free()


func test_a_town_and_the_trials_keep_their_walls_whole() -> void:
	for zone: String in ["hearthroot", "trials", "gym"]:
		var room := _hall(zone, 40)
		check(_faces(room).quad_count() == 0, "%s: nothing swells" % zone)
		room.free()


func test_torn_ground_takes_its_swells_with_it() -> void:
	var room := _hall("heartwood", 40)
	var before := _faces(room).faces.size()
	room.tear_floor(12, 20, 3 + HIGH, 5 + HIGH)
	check(_faces(room).faces.size() > before or _faces(room).quad_count() > 0, "the faces are built again")
	var stale := false
	for face: Dictionary in _faces(room).faces:
		for y in range(int(face.from), int(face.from) + (face.out as PackedInt32Array).size(), Room.TILE):
			var wall := Vector2i(int(face.x) / Room.TILE - (1 if face.east else 0), y / Room.TILE)
			stale = stale or not room._solid_look.has(wall)
	check(not stale, "no face stands on ground that is gone")
	room.free()


func test_the_tallest_rooms_build_their_faces_quickly() -> void:
	for id: String in ["boughs/windward_climb", "spires/sky_steps", "tower/mine_shaft"]:
		var room := Room.from_file("res://levels/%s.room" % id)
		var best := INF
		for i in 3:
			var start := Time.get_ticks_usec()
			room._break_faces()
			best = minf(best, (Time.get_ticks_usec() - start) / 1000.0)
		check(best < 80.0, "%s: %.1f ms, %d quads" % [id, best, _faces(room).quad_count()])
		print("    %s: faces %.1f ms, %d quads" % [id, best, _faces(room).quad_count()])
		room.free()
