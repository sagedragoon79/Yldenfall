extends TestSuite
## The Smelter's great crucible and the furnaces behind it (bible 12.35 and 12.264): painted
## at pass 841, where the pass 840 grade saw "an excellent crucible that lights almost nothing".


func _palette() -> Dictionary:
	var palette := {}
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/palette/master.json"))
	for c: String in data.colors:
		palette[c.trim_prefix("#").to_lower()] = true
	return palette


## The share of a part of a sheet that is painted.
func _filled(img: Image, part: Rect2) -> float:
	var n := 0
	for y in range(int(part.position.y), int(part.end.y), 2):
		for x in range(int(part.position.x), int(part.end.x), 2):
			n += 1 if img.get_pixel(x, y).a > 0.5 else 0
	return n * 4.0 / part.get_area()


func test_crucible_tones_are_master_palette() -> void:
	var palette := _palette()
	for tone: Color in Crucible.TONES:
		check(palette.has(tone.to_html(false)), "#%s is a master palette tone" % tone.to_html(false))


## Both chains hold the yoke's two arms: each ends on painted iron.
func test_the_crucible_hangs_on_its_chains() -> void:
	var img := Crucible.ART.get_image()
	for hook in Crucible.HOOKS:
		var at := (Vector2(hook) - Crucible.POT_AT) * Crucible.DENSITY
		check(img.get_pixel(clampi(int(at.x), 0, 447), 2).a > 0.5, "the chain at %d ends on the yoke" % hook.x)
	check(Crucible.build_chains().get_used_rect().size.y > 200, "the chains run up into the dark")


## The metal falls unbroken from the furnace's spout to the pot, and from the pot's lip to the
## trough. Both ends of each fall are on what is painted there.
func test_the_metal_falls_unbroken() -> void:
	var heat := {}
	for tone: Color in Crucible.HEAT:
		heat[tone] = true
	for fall: Array in [[Crucible.FEED, Crucible.FEED_Y, "the spout"], [Crucible.LIP, Crucible.LAND_Y, "the lip"]]:
		var rows := {}
		for c: Array in Crucible.fall_cells(fall[0], fall[1], 6.0, 0.3):
			check(heat.has(c[1]), "a tone of the fall is on the heat ramp")
			rows[(c[0] as Rect2).position.y] = true
		check(rows.size() == int((float(fall[1]) - (fall[0] as Vector2).y) * Crucible.DENSITY), "no row is missing under %s" % fall[2])
	var a: Array = Crucible.fall_cells(Crucible.LIP, Crucible.LAND_Y, 8.0, 0.0)
	check(a != Crucible.fall_cells(Crucible.LIP, Crucible.LAND_Y, 8.0, 0.25), "and it moves")
	var img := Crucible.ART.get_image()
	var fire := int(Crucible.cell(Crucible.POT_ROWS, 1).position.x)
	var into := (Vector2(Crucible.FEED.x + 5.0, Crucible.FEED_Y) - Crucible.POT_AT) * Crucible.DENSITY
	check(img.get_pixel(fire + int(into.x), int(into.y)).a > 0.5, "the spout's metal lands on the pot's")
	var lip := (Crucible.LIP - Crucible.POT_AT) * Crucible.DENSITY
	check(_filled(img, Rect2(lip - Vector2(10, 12), Vector2(20, 12))) > 0.5, "the pour leaves the pot's lip")
	var land := (Vector2(Crucible.LIP.x + 5.0, Crucible.LAND_Y) - Crucible.TROUGH_AT) * Crucible.DENSITY + Vector2(0, Crucible.TROUGH_ROWS.x)
	check(_filled(img, Rect2(Vector2(fire, 0) + land - Vector2(8, 6), Vector2(16, 12))) > 0.2, "and lands in the trough's channel")
	for g: Array in Crucible.glints(1.7):
		check(Crucible.CHANNEL.grow(1.0).encloses(g[0]), "a glint stays in the channel (%s)" % g[0])


## The Smelter is the hottest room in the game: its fires light the floor, the walls and
## whoever walks past, and the Stillstone holds them.
func test_the_smelter_is_lit_by_its_fires() -> void:
	var w := make_world({}, "tower/smelter")
	await frames(3)
	var pot: Crucible = null
	var fires: Array[GreatFurnace] = []
	var light: RoomLight = null
	for c in w.room.get_children():
		if c is Crucible:
			pot = c
		elif c is GreatFurnace:
			fires.append(c)
		elif c is RoomLight:
			light = c
	check(pot != null and light != null, "the crucible hangs in its room")
	check(fires.size() == 2 and fires.filter(func(f: GreatFurnace) -> bool: return f.burning).size() == 1, "one furnace burns, and one went out")
	if pot == null or light == null or fires.size() != 2:
		return
	var lit := fires[0] if fires[0].burning else fires[1]
	var cold := fires[1] if fires[0].burning else fires[0]
	check(lit.is_in_group(RoomLight.GROUP) == false and cold.get_child_count() == 0, "a cold hearth throws no light")
	check((lit.position + GreatFurnace.SPOUT).distance_to(pot.position + Crucible.FEED) < 14.0, "the spout stands over the pot (%s, %s)" % [lit.position + GreatFurnace.SPOUT, pot.position + Crucible.FEED])
	# Two tiles off the floor, from the first plank to the far end of the trough, a figure stands in warm light.
	for x in range(18, 40, 3):
		var on := light.light_on(Vector2(x * Room.TILE, pot.position.y - 28.0))
		check(on.a > 0.25 and on.r > on.b + 0.3, "warm light falls at column %d (%.2f)" % [x, on.a])
	check(pot._wash.z_index > 2 and not pot._wash.z_as_relative, "and on whoever walks past")
	for f: GreatFurnace in fires:
		check(f.z_index < pot.z_index and pot.z_index < 0, "the furnace stands behind the pot, and both behind the play plane")
	var before := pot.t
	await frames(5)
	check(pot.t > before, "the metal runs")
	TimeStop.start()
	before = pot.t
	var fire := lit.flame()
	await frames(5)
	check(pot.t == before and lit.flame() == fire, "the Stillstone holds the metal and the fire")
	TimeStop.reset()
