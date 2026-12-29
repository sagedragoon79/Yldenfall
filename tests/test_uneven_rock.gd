extends TestSuite
## The lit rock round a room is no picture frame (pass 816, design bible 12.238).

## The rooms the grades called boxes: [room, the fewest heights its roof stands at, the longest it runs level].
const VAULTED := [["evercrown/heart_gate", 8, 24], ["evercrown/drift_well", 6, 18], ["heartwood/taproot_vault", 8, 20]]


func _room(id: String) -> Room:
	var room := Room.from_file("res://levels/%s.room" % id, id)
	arena.add_child(room)
	return room


func test_a_swell_only_ever_lifts_the_rock() -> void:
	var lifted := 0
	var held := 0
	for y in range(-20, 60):
		for x in range(-20, 60):
			var cell := Vector2i(x, y)
			for d: int in [1, 2]:
				check_quiet(DeepShade.drawn_depth(d, cell, 7, 40) == float(d), "the edge keeps its two tiles at %s" % cell)
			for d: int in [3, 6, 9]:
				var drawn := DeepShade.drawn_depth(d, cell, 7, 40)
				check_quiet(drawn <= d and drawn >= maxf(DeepShade.SWELL_FLOOR, d - DeepShade.REACH), "%d is drawn at %.1f at %s" % [d, drawn, cell])
				if y >= 40:
					check_quiet(drawn == float(d), "no swell under the room's foot, at %s" % cell)
			if y < 30:
				var far := DeepShade.drawn_depth(9, cell, 7, 40)
				lifted += int(far <= 6.0)
				held += int(far >= 8.5)
	check(lifted > 400 and held > 400, "the rock swells in places and draws back in others (%d, %d of 4000)" % [lifted, held])
	check(_said.is_empty(), "every cell keeps the rule: %s" % [_said.slice(0, 5)])


var _said: Array[String] = []


func check_quiet(ok: bool, what: String) -> void:
	if not ok:
		_said.append(what)


## In every wild zone the lit border beside a wall is narrow here and wide there.
func test_no_wild_room_has_a_border_of_one_width() -> void:
	var rooms := {"heartwood": "taproot_vault", "boughs": "windward_climb", "haar": "hag_mire", "sunken": "spring_gate",
		"vorrhallow": "kings_kennels", "evercrown": "drift_well", "spires": "spire_stair", "tower": "mine_shaft"}
	check(rooms.keys().all(func(z: String) -> bool: return z in DeepShade.UNEVEN) and rooms.size() == DeepShade.UNEVEN.size(), "every uneven zone is looked at")
	for zone: String in rooms:
		var room := _room("%s/%s" % [zone, rooms[zone]])
		var size := room._padded_size
		var dist := DeepShade.distance_field(room._padded_solids, size)
		var field := room._deep_shade.field()
		# Of the cells five tiles in, over the foot, some are lit and some near dark.
		var lit := 0
		var dark := 0
		for i in dist.size():
			if dist[i] == 5 and i / size.x < room.fill_margin.y + room.size_tiles.y - 6:
				lit += int(field[i] <= 0.35)
				dark += int(field[i] >= 0.55)
		var all := maxi(1, lit + dark)
		check(lit > all * 0.12 and dark > all * 0.12, "%s: five tiles in, %d cells are lit and %d dark" % [room.id, lit, dark])
		room.queue_free()
		await frames(1)


func test_a_town_and_the_trials_keep_an_even_edge() -> void:
	for zone: String in ["hearthroot", "trials", "gym"]:
		check(not zone in DeepShade.UNEVEN, "%s is dressed stone or bare blocks" % zone)


## Past a room's top the rock is no lighter than the shaded mass that hangs under it.
func test_the_rock_over_a_ceiling_is_no_lighter_than_the_ceiling() -> void:
	# (Behind the Boughs' bark and the Heartwood's roots the soffit's own shade runs on up: tests/test_bark_wall.gd.)
	var room := _room("haar/hag_mire")
	var field := room._deep_shade.field()
	var dist := DeepShade.distance_field(room._padded_solids, room._padded_size)
	var least := 1.0
	for i in room._padded_size.x * room.fill_margin.y:
		if dist[i] >= 3 and room.looks_solid(Vector2i(i % room._padded_size.x, i / room._padded_size.x) - room.fill_margin):
			least = minf(least, field[i])
	check(least * DeepShade.MAX_ALPHA >= SoffitShade.HOLD * SoffitShade.MAX_ALPHA - 0.001, "the lightest of it is shaded %.2f" % least)
	room.queue_free()


## The ground under a door high in a wall is wall: no floor's shade stands down it as a slab.
func test_a_sill_high_in_a_wall_is_no_floor() -> void:
	var tops := PackedInt32Array([30, 30, 30, 8, 8, 8])
	check(FloorShade.without_cliffs(tops) == PackedInt32Array([30, 30, 30, -1, -1, -1]), "a cliff of 22 rows is a wall")
	check(FloorShade.without_cliffs(PackedInt32Array([30, 30, 22, 22])) == PackedInt32Array([30, 30, 22, 22]), "a step of 8 is a floor")
	check(FloorShade.without_cliffs(PackedInt32Array([-1, 8, 8, 30])) == PackedInt32Array([-1, -1, -1, 30]), "whichever way it falls")
	# (The Drift Well's east wall until pass 830, which gave that room no such sill.)
	var room := _room("tower/kettleforge_stair")
	var shade := room._floor_shade
	var x := (room.fill_margin.x + 39.5) * Room.TILE
	var most := 0.0
	for y in room.size_tiles.y:
		most = maxf(most, shade.want_at_pixel(Vector2(x, (room.fill_margin.y + y + 0.5) * Room.TILE)))
	check(most == 0.0, "the Kettleforge Stair's east wall takes no floor's shade (%.2f)" % most)
	room.queue_free()


## A floor's shade runs on past the room's edge, so it ends on no line there.
func test_a_floors_shade_runs_on_past_the_room() -> void:
	for id: String in ["boughs/windloft", "heartwood/taproot_vault", "haar/hag_mire"]:
		var room := _room(id)
		var shade := room._floor_shade
		var foot := float((room.fill_margin.y + room.size_tiles.y) * Room.TILE)
		var x := (room.fill_margin.x + 12.5) * Room.TILE
		check(shade.want_at_pixel(Vector2(x, foot - 4)) > 0.0 and shade.want_at_pixel(Vector2(x, foot + 4)) >= shade.want_at_pixel(Vector2(x, foot - 4)), "%s: it carries on under the foot" % id)
		room.queue_free()
		await frames(1)


func test_the_boxes_are_vaults() -> void:
	for spec: Array in VAULTED:
		var rows := FileAccess.get_file_as_string("res://levels/%s.room" % spec[0]).split("---\n", false, 1)[1].split("\n", false)
		var wide := rows[0].length()
		var under: Array[int] = []
		for x in range(1, wide - 1):
			var y := 0
			while rows[y][x] in ["#", "`", "'"]:
				y += 1
			under.append(y)
		var heights := {}
		var run := 1
		var longest := 1
		for i in under.size():
			heights[under[i]] = true
			run = run + 1 if i > 0 and under[i] == under[i - 1] else 1
			longest = maxi(longest, run)
		check(heights.size() >= spec[1], "%s: its roof stands at %d heights" % [spec[0], heights.size()])
		check(longest <= spec[2], "%s: and runs level for %d tiles at most" % [spec[0], longest])
		var top: int = under.min()
		check(under[0] >= top + 3 and under[-1] >= top + 3, "%s: both its top corners are cut (%d and %d under %d)" % [spec[0], under[0], under[-1], top])
