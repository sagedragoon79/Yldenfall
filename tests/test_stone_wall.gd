extends TestSuite
## StoneWall: masonry is not a tile grid (design bible 12.227, pass 805). The pass 802,
## 803 and 804 grades all read the walls as one repeated tile.

const ZONES: Array[String] = ["spires", "vorrhallow", "sunken", "tower"]


## A hall 60 cells wide in walls six thick, with a secret in its west wall.
func _hall(zone: String, secret := "") -> Room:
	var rows: Array = ["zone: " + zone]
	if secret != "":
		rows.append("secret: " + secret)
	rows.append("---")
	for y in 30:
		var row := ""
		for x in 60:
			var hollow := secret != "" and x in [3, 4, 5] and y in [18, 19, 20]
			row += "." if hollow or (x >= 9 and x < 51 and y >= 9 and y < 21) else "#"
		rows.append(row)
	return make_room(rows)


func _wall(layer: TileMapLayer) -> StoneWall:
	return layer.get_node_or_null("StoneWall") as StoneWall


## The wall's vertices as [world position, tone, opacity].
func _corners(wall: StoneWall) -> Array:
	var arrays := wall._mesh.surface_get_arrays(0)
	var verts: PackedVector2Array = arrays[Mesh.ARRAY_VERTEX]
	var cols: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var out: Array = []
	for i in verts.size():
		out.append([verts[i], cols[i].r, cols[i].a])
	return out


func test_the_wall_drawing_has_no_tile_grid() -> void:
	for zone in ZONES:
		if not check(StoneWall.stands_in(zone), "%s has a wall drawing" % zone):
			continue
		var img := (load(StoneWall.path(zone)) as Texture2D).get_image()
		var px := TilesetFactory.TILE * TilesetFactory.DENSITY
		var size := StoneWall.PERIOD * px
		check(img.get_width() == size.x and img.get_height() == size.y * 2 + StoneWall.ARCH.y * px, "%s: a lit half, a calm half and the arches" % zone)
		# Head joints, by where they fall in a tile: a dark pixel, dark above and below it too.
		var falls := PackedInt32Array()
		falls.resize(px)
		var joints := 0
		var plain := 0
		for y in range(2, size.y - 2, 5):
			var run := 0
			for x in size.x:
				var dark := true
				for dy in [-2, 0, 2]:
					dark = dark and img.get_pixel(x, y + dy).get_luminance() < 0.2
				if dark:
					falls[x % px] += 1
					joints += 1
					run = 0
				else:
					run += 1
					# Two tiles and more without a joint: the inside of a great stone.
					if run > px * 2:
						plain += 1
		var most := 0
		for n in falls:
			most = maxi(most, n)
		check(joints > 500, "%s: it is laid stone (%d)" % [zone, joints])
		check(most < joints * 2.5 / px, "%s: no column of the tile takes the joints (%d of %d)" % [zone, most, joints])
		check(plain > size.x * size.y / 5 * 0.02, "%s: some stones are over two tiles wide (%d)" % [zone, plain])


func test_the_wall_lies_over_every_layer_and_leaves_the_edges() -> void:
	for zone in ZONES:
		var room := _hall(zone, "3, 18, 5, 20")
		var on: Array[TileMapLayer] = [room.tiles, room._fill, room.secrets]
		for layer in on:
			if not check(_wall(layer) != null and _wall(layer).quad_count() > 0, "%s: %s has it" % [zone, layer.name]):
				return
		# The floor's cap, the roof's soffit and the walls' dark line stay the tiles' own.
		var open := Rect2(9 * 16, 9 * 16, 42 * 16, 12 * 16)
		var faces := open.grow_individual(StoneWall.FACE, 0, StoneWall.FACE, 0).grow(-0.5)
		var rows := open.grow_individual(0, StoneWall.SOFFIT, 0, StoneWall.CAP).grow(-0.5)
		for v: Array in _corners(_wall(room.tiles)):
			if faces.has_point(v[0]) or rows.has_point(v[0]):
				check(false, "%s: the wall runs over an edge at %s" % [zone, v[0]])
				return
		check(true, "%s: the edges stay" % zone)
	var bark := _hall("heartwood")
	check(_wall(bark.tiles) == null, "bark is not laid stone")


## The wall darkens on a slope: wherever cells or layers meet, they meet at one tone.
func test_the_wall_has_no_stair_of_tones() -> void:
	var room := _hall("vorrhallow", "3, 18, 5, 20")
	var tones := {}
	var low := 1.0
	for layer: TileMapLayer in [room.tiles, room._fill, room.secrets]:
		for v: Array in _corners(_wall(layer)):
			var at: Vector2 = v[0]
			if posmod(int(at.x), 16) != 0 or posmod(int(at.y), 16) != 0:
				continue
			low = minf(low, v[1])
			if tones.has(at) and absf(float(tones[at]) - float(v[1])) > 0.01:
				check(false, "two tones meet at %s (%.2f and %.2f)" % [at, tones[at], v[1]])
				return
			tones[at] = v[1]
	check(low < StoneWall.TONES[2] + 0.02, "the deep wall is dark (%.2f)" % low)


func test_an_arch_stands_whole() -> void:
	var found := 0
	for zone in ZONES:
		# A thick wall with a hole every few cells: an arch just fits between them.
		var rows: Array = ["zone: " + zone, "---"]
		for y in 40:
			var row := ""
			for x in 77:
				row += "." if x % 11 == 5 and y % 8 == 4 else "#"
			rows.append(row)
		var room := make_room(rows)
		for layer: TileMapLayer in [room.tiles, room._fill]:
			for box in _wall(layer).arches:
				found += 1
				for y in range(box.position.y - 1, box.end.y + 1):
					for x in range(box.position.x - 1, box.end.x + 1):
						if not room.looks_solid(Vector2i(x, y)):
							check(false, "%s: the arch at %s runs into the open at %d, %d" % [zone, box, x, y])
							return
	check(found >= 2, "arches stand in thick walls (%d)" % found)


## A guardian tears the floor: the wall goes with it, and the pit has edges of its own.
func test_the_wall_goes_when_the_floor_is_torn() -> void:
	var room := _hall("spires")
	room.tear_floor(20, 24, 21, 24)
	var pit := Rect2(20 * 16, 21 * 16, 5 * 16, 4 * 16).grow(1.5)
	for v: Array in _corners(_wall(room.tiles)):
		if pit.has_point(v[0]):
			check(false, "the wall still stands in the pit at %s" % v[0])
			return
	check(true, "the pit is open")


## The floor's shade has no edge of its own: it runs on under the fill below the room,
## and eases off toward a wall's foot.
func test_the_floors_shade_ends_on_no_line() -> void:
	var room := _hall("vorrhallow")
	var shade := room._floor_shade
	var from := shade.position
	var foot := room.size_tiles.y * Room.TILE
	var under := shade.want_at_pixel(Vector2(30.5 * 16, foot - 1.0) - from)
	var past := shade.want_at_pixel(Vector2(30.5 * 16, foot + 1.0) - from)
	check(under > 0.6 and absf(under - past) < 0.01, "it goes on past the room's foot (%.2f, then %.2f)" % [under, past])
	var last := 0.0
	var step := 0.0
	for x in range(9 * 16, 16 * 16, 4):
		var dark := shade.want_at_pixel(Vector2(x + 0.5, foot - 1.0) - from)
		step = maxf(step, absf(dark - last))
		last = dark
	check(last > 0.6 and step < 0.12, "it eases in from the wall's foot (%.2f at most from one step to the next)" % step)
