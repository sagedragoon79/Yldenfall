extends TestSuite
## Lamps light what stands beside them, with no rings (design bible 12.211).


## A room 24 cells wide: a floor at row 11, a wall at the east end, a roof.
func _room(extra := "", head := "zone: haar\n") -> Room:
	var rows: Array[String] = []
	for y in 13:
		rows.append("########################" if y == 0 or y >= 11 else "#......................#")
	if extra != "":
		rows[6] = extra
	var room := Room.from_text(head + "prop: 8, 10, lamp\n---\n" + "\n".join(PackedStringArray(rows)))
	arena.add_child(room)
	return room


func _wall(room: Room) -> WallLight:
	return room.get_node_or_null("WallLight") as WallLight


## A glow has no edge to read as a ring: it fades to nothing at its reach, and no
## two pixels side by side differ by more than a fine step.
func test_lamp_glow_has_no_ring() -> void:
	for reach: int in [14, 18, 44]:
		var img := FoeGlow.texture_for(Vector2(reach, reach)).get_image()
		var worst := 0.0
		var rim := 0.0
		for y in reach * 2:
			for x in range(1, reach * 2):
				var a := img.get_pixel(x, y).a
				worst = maxf(worst, absf(a - img.get_pixel(x - 1, y).a))
				if Vector2(x + 0.5 - reach, y + 0.5 - reach).length() > reach * 0.95:
					rim = maxf(rim, a)
		check(worst <= 0.27, "reach %d: no step beside another over a quarter of the peak (%.2f)" % [reach, worst])
		check(rim <= 0.08, "reach %d: nothing is left at the rim (%.2f)" % [reach, rim])


## No small light goes back to stacked discs.
func test_lamp_no_light_is_a_flat_disc() -> void:
	for path: String in ["world/town_lamp", "world/decor", "world/house_front", "world/save_shrine", "world/standout", "world/trial_goal", "world/root_heart", "world/stride_seed", "pickups/gold_purse"]:
		var text := FileAccess.get_file_as_string("res://scripts/%s.gd" % path)
		check(text.contains("SoftGlow.draw("), "%s draws its glow soft" % path)
	for path: String in ["world/town_lamp", "world/decor", "world/save_shrine", "world/standout"]:
		check(not FileAccess.get_file_as_string("res://scripts/%s.gd" % path).contains("draw_circle("), "%s draws no disc" % path)


## The floor under a lamp is lit, brightest below it, fading with distance and
## gone past the lamp's reach.
func test_lamp_lights_the_floor_under_it() -> void:
	var room := _room()
	await frames(2)
	var wall := _wall(room)
	check(wall != null, "the room has its lit faces")
	if wall == null:
		return
	var below := wall.lip(Vector2i(8, 11), Vector2i.UP)
	var aside := wall.lip(Vector2i(12, 11), Vector2i.UP)
	check(below > 0.15, "the floor at the post is plainly lit (%.2f)" % below)
	check(aside > 0.0 and aside < below, "and less so four cells off (%.2f)" % aside)
	check(wall.lip(Vector2i(20, 11), Vector2i.UP) == 0.0, "past its reach the floor is dark")
	check(wall.lip(Vector2i(8, 12), Vector2i.UP) == 0.0, "a buried cell has no lit face")
	check(wall.lip(Vector2i(0, 8), Vector2i.RIGHT) > 0.0, "the wall beside it is lit on the face that looks at it")
	var kids := room.get_children()
	for c in kids:
		if c is TownLamp:
			check(kids.find(wall) < kids.find(c), "the lit stone lies under every actor")


## Stone in the way keeps the light off what is behind it.
func test_lamp_light_stops_at_stone() -> void:
	var solid := {Vector2i(3, 2): true}
	check(not WallLight.sees(Vector2(8, 40), Vector2(120, 40), solid, {}), "a block in the way hides the light")
	check(WallLight.sees(Vector2(8, 40), Vector2(120, 40), {}, {}), "open air does not")
	check(WallLight.sees(Vector2(8, 40), Vector2(120, 40), solid, {Vector2i(3, 2): true}), "light passes over a ramp")
	check(WallLight.share(Vector2(0, 50), 100.0, Vector2.ZERO, Vector2.UP) == 0.0, "a face with its back to a light takes none")
	check(WallLight.share(Vector2(0, -50), 100.0, Vector2.ZERO, Vector2.UP) > WallLight.share(Vector2(35, -35.7), 100.0, Vector2.ZERO, Vector2.UP), "a face square to a light takes the most")


## A ramp's top is lit as the floor before it is.
func test_lamp_lights_a_ramp() -> void:
	var wall := WallLight.new()
	arena.add_child(wall)
	var ramp := Vector2i(4, 4)
	wall.setup({ramp: true, Vector2i(5, 4): true}, {ramp: true})
	wall.light([[Vector2(40, 40), Color.GOLD, 112.0, 1.0]])
	check(wall.lip(ramp, Vector2i.UP) > 0.1, "a ramp that rises away from a light is lit")
	check(WallLight.ramp_top(0, true).y > WallLight.ramp_top(7, true).y, "an east ramp's lit top climbs east")
	check(WallLight.ramp_top(0, false).y < WallLight.ramp_top(7, false).y, "and a west one falls east")
	check(wall.lip(Vector2i(5, 4), Vector2i.LEFT) == 0.0, "the stone behind it is not: its face is inside the ground")


## Pass 830 (design bible 12.249): a haunch is lit along its underside, and no square of
## light stands on the stone it leans on, over it or beside it.
func test_lamp_lights_a_haunch_and_not_the_stone_behind() -> void:
	var wall := WallLight.new()
	arena.add_child(wall)
	var at := Vector2i(4, 4)
	for mark: String in ["`", "'"]:
		var side := Vector2i.LEFT if mark == "`" else Vector2i.RIGHT
		wall.setup({at: true, at + Vector2i.UP: true, at + side: true}, {at: mark})
		wall.light([[Vector2(72 - side.x * 40, 112), Color.GOLD, 160.0, 1.0]])
		check(wall.lip(at, Vector2i.DOWN) > 0.1, "%s is lit from under it" % mark)
		check(wall.lip(at + Vector2i.UP, Vector2i.DOWN) == 0.0 and wall.lip(at + side, -side) == 0.0, "and what holds it is not")
		check(wall.lip(at + side, Vector2i.DOWN) > 0.0, "the wall's own open face is lit still")
	check(WallLight.slant(0, "`").y > WallLight.slant(7, "`").y and WallLight.slant(0, "'").y < WallLight.slant(7, "'").y, "each along its own diagonal")


## Two lights on one face: the stronger holds it, so a row never adds to a glare.
func test_lamp_lights_do_not_add_up() -> void:
	var wall := WallLight.new()
	arena.add_child(wall)
	wall.setup({Vector2i(4, 4): true}, {})
	var pool := [Vector2(72, 40), Color.GOLD, 112.0, 1.0]
	wall.light([pool])
	var one := wall.lip(Vector2i(4, 4), Vector2i.UP)
	wall.light([pool, pool, pool])
	check_near(wall.lip(Vector2i(4, 4), Vector2i.UP), one, 0.0001, "three lamps in one place light a face as one does")
	check(one > 0.0 and one <= WallLight.PEAK, "within the peak (%.2f)" % one)


## A secret's cover is lit like the rock beside it, by a light of its own layer,
## so no dark patch gives it away; the room's own layer leaves it alone.
func test_lamp_light_keeps_secrets() -> void:
	var rows: Array[String] = []
	for y in 13:
		rows.append("########################" if y == 0 or y >= 11 else "#......................#")
	rows[11] = "########%%##############"
	var hid := Room.from_text("zone: haar\nprop: 8, 10, lamp\n---\n" + "\n".join(PackedStringArray(rows)))
	arena.add_child(hid)
	await frames(2)
	var over := hid.secrets.get_node_or_null("WallLight") as WallLight if hid.secrets != null else null
	check(over != null, "a cover under a lamp has lit faces")
	if over != null:
		var on_cover := over.lip(Vector2i(8, 11), Vector2i.UP)
		var beside := _wall(hid).lip(Vector2i(7, 11), Vector2i.UP)
		check(on_cover > 0.15 and absf(on_cover - beside) < 0.12, "it is lit as the rock beside it is (%.2f, %.2f)" % [on_cover, beside])
	hid.queue_free()
	await frames(1)
	var seen := 0
	for path: String in ["spires/broken_shrine", "heartwood/entrance", "heartwood/fungus_shaft"]:
		var room := Room.from_text(FileAccess.get_file_as_string("res://levels/%s.room" % path))
		arena.add_child(room)
		await frames(2)
		if room.secrets != null and not room._secret_cells.is_empty():
			seen += 1
			var cover := room.secrets.get_node_or_null("WallLight") as WallLight
			check(cover != null, "%s: the cover has its own lit faces" % path)
			for key: Array in _wall(room)._lit:
				check(not room._secret_cells.has(key[0]), "%s: the room's light leaves the cover to its own" % path)
			if cover != null:
				check((cover.transform * Vector2.ONE * 16.0).is_equal_approx(Vector2.ONE * 16.0 / room.secrets.scale), "%s: it lies where the room's does" % path)
				for key: Array in cover._lit:
					check(room._secret_cells.has(key[0]), "%s: and lights only the cover" % path)
		room.queue_free()
		await frames(1)
	check(seen > 0, "a room with a secret was looked at")


## A townsperson beside a lamp stands in its light; one far off keeps their own colors.
func test_lamp_lights_the_people_beside_it() -> void:
	# No zone, so no scattered lantern of the Haar's stands beside the far one.
	var room := _room("", "npc: 10, 10, lampwick_widow\nnpc: 21, 10, lampwick_keymaster\n")
	await frames(2)
	var by_id := {}
	for c in room.get_children():
		if c is Npc:
			by_id[(c as Npc).npc_id] = c
	check(by_id.size() == 2, "both people are in the room")
	if by_id.size() < 2:
		return
	var near: Color = by_id["lampwick_widow"].self_modulate
	var far: Color = by_id["lampwick_keymaster"].self_modulate
	check(near.r > 1.1 and near.r > near.b, "the widow at the lamp is lit warm (%s)" % near)
	check(near.r <= 1.0 + Npc.LAMPLIGHT, "and no more than a lamp's light")
	check(far.is_equal_approx(Color.WHITE), "the keymaster across the room is not (%s)" % far)


## A light that goes out takes its light off the stone.
func test_lamp_light_goes_with_the_lamp() -> void:
	var room := _room()
	await frames(2)
	var wall := _wall(room)
	check(wall.lip(Vector2i(8, 11), Vector2i.UP) > 0.0, "lit while the lamp burns")
	for c in room.get_children():
		if c is TownLamp:
			c.remove_from_group(RoomLight.GROUP)
	RoomLight.refresh(arena.get_tree())
	check(wall.lip(Vector2i(8, 11), Vector2i.UP) == 0.0, "dark once it is out")
