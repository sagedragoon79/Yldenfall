extends TestSuite
## The map is the tree (Sean, 2026-12-27; design bible 3.3): every room wound round the
## trunk, and all of it within reach of the buttons.


func _map(start := "hearthroot/west_gate", walked := true) -> MapScreen:
	var w := make_world({}, start)
	if walked:
		for id: String in w.catalog:
			GameState.visit(id)
	var map := MapScreen.new()
	map.world = w
	# The UI's own frame, as the game hangs it.
	var ui := Control.new()
	ui.size = Vector2(640, 360)
	arena.add_child(ui)
	ui.add_child(map)
	map.toggle()
	return map


func _close(map: MapScreen) -> void:
	if map.is_open:
		map.toggle()


func test_every_room_has_clear_wood_over_it_a_turn_up() -> void:
	var w := make_world({}, "hearthroot/west_gate")
	var s := SpiralMap.of(w.catalog)
	check(s.rooms.size() == w.catalog.size(), "every room on the map is on the trunk")
	var turns := 0.0
	var stacked := 0
	for a: String in s.rooms:
		var ra: Rect2 = s.rooms[a]
		turns = maxf(turns, ra.end.x / SpiralMap.TURN)
		check(ra.size.x < SpiralMap.TURN * 0.5, "%s is seen whole from the front" % a)
		for b: String in s.rooms:
			var rb: Rect2 = s.rooms[b]
			for k in [1, 2, 3]:
				var over := Rect2(rb.position - Vector2(k * SpiralMap.TURN, 0), rb.size)
				if over.position.x < ra.end.x and over.end.x > ra.position.x:
					stacked += 1
					check(over.end.y <= ra.position.y + 0.01, "%s passes clear over %s" % [b, a])
	check(stacked > 10, "the turns do stack (%d pairs)" % stacked)
	check(turns > 2.0 and turns < 4.0, "the climb is about three turns (%.2f)" % turns)


## Sean: "the map needs to be able to be panned in its entirety".
func test_every_room_can_be_brought_to_the_middle() -> void:
	var map := _map()
	await frames(2)
	for id: String in map.world.catalog:
		var p := map.place(map._spiral.point(id))
		var mid := map._screen().size * 0.5
		# Turned by what Move does, which knows only pixels: round first, then up or down.
		var turn := SpiralMap.angle(map._spiral.point(id).x, map.rot)
		map.pan(Vector2(turn * SpiralMap.RADIUS * map.zoom, p.y - mid.y))
		map.settle()
		var at := map.place(map._spiral.point(id))
		check(Vector2(at.x, at.y).distance_to(mid) < 1.0 and at.z > 0.99, "%s comes to the middle (%s)" % [id, at])
	_close(map)


func test_the_whole_tree_fits_at_the_least_zoom() -> void:
	var map := _map()
	await frames(2)
	for i in 12:
		map.zoom_by(1.0 / MapScreen.ZOOM_STEP)
	map.settle()
	check(is_equal_approx(map.zoom, MapScreen.ZOOM_MIN), "it stops at the least zoom")
	map.pan(Vector2(0, ((map._spiral.top + map._spiral.bottom) * 0.5 - map.height) * map.zoom))
	map.settle()
	var screen := map._screen().size
	check(map.place(Vector2(0, map._spiral.top)).y >= MapScreen.HEADER, "the highest room is under the header")
	check(map.place(Vector2(0, map._spiral.bottom)).y <= screen.y - MapScreen.FOOTER, "the lowest is over the footer")
	for i in 20:
		map.zoom_by(MapScreen.ZOOM_STEP)
	map.settle()
	check(is_equal_approx(map.zoom, MapScreen.ZOOM_MAX), "and at the most")
	_close(map)


func test_the_buttons_turn_climb_zoom_and_find_you() -> void:
	var map := _map("tower/kettleforge")
	await frames(2)
	var home := Vector2(map.rot, map.height)
	var hero := map.place(map.hero_point())
	check(Vector2(hero.x, hero.y).distance_to(map._screen().size * 0.5) < 1.0, "the map opens on you")
	Input.action_press("move_right")
	await frames(20)
	Input.action_release("move_right")
	check(map.rot < home.x - 0.05, "Right turns the tree to show what lies east (%.2f)" % (map.rot - home.x))
	Input.action_press("move_up")
	await frames(20)
	Input.action_release("move_up")
	check(map.height < home.y - 20.0, "Up climbs it (%.1f)" % (map.height - home.y))
	Input.action_press("move_up")
	map.pan(Vector2(0, -99999))
	await frames(3)
	Input.action_release("move_up")
	map.settle()
	check(is_equal_approx(map.height, map._spiral.top), "no higher than the highest room")
	var was := map.zoom
	_press(map, "throw")
	map.settle()
	check(map.zoom > was, "Throw zooms in")
	_press(map, "block")
	map.settle()
	check(is_equal_approx(map.zoom, was), "Block zooms out")
	_press(map, "attack")
	map.settle()
	hero = map.place(map.hero_point())
	check(Vector2(hero.x, hero.y).distance_to(map._screen().size * 0.5) < 1.0 and hero.z > 0.99, "Attack finds you again")
	check(map.is_open and GameState.data.pins.is_empty(), "and none of it shuts the map or drops a pin")
	_close(map)


func _press(map: MapScreen, action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	map._unhandled_input(ev)


func test_the_tree_keeps_what_you_have_not_seen() -> void:
	var map := _map("hearthroot/west_gate", false)
	await frames(2)
	check(map._shown.keys() == ["hearthroot/west_gate"], "a new journey's tree bears one room (%s)" % [map._shown.keys()])
	check(map.looking_at() == "hearthroot/west_gate", "which is the one in the middle")
	map.pan(Vector2(60.0 * map.zoom, 0))
	map.settle()
	check(map.looking_at() == "", "the next one east is not named")
	_close(map)
	GameState.data.charts["hearthroot"] = true
	map.toggle()
	check(map._shown.size() > 4 and map._shown["hearthroot/market"] == "charted", "a chart puts its zone on the tree, dimmed")
	check(map._shown["hearthroot/west_gate"] == "here", "yours stays yours")
	_close(map)


func test_the_middle_room_is_named_wherever_you_look() -> void:
	var map := _map()
	await frames(2)
	var named := 0
	for id: String in map.world.catalog:
		var p := map._spiral.point(id)
		map._want.rot = SpiralMap.facing(p.x)
		map._want.height = p.y
		map.settle()
		var seen := map.looking_at()
		check(seen != "", "a room is under the middle at %s" % id)
		if seen == id:
			named += 1
	# A few rooms lap over a neighbor's corner, and there the neighbor is named.
	check(named >= map.world.catalog.size() - 6, "and nearly always the one there (%d of %d)" % [named, map.world.catalog.size()])
	_close(map)


## The Threshold and a hall of Vorrhallow share a screen of the map.
func test_your_room_is_never_under_another() -> void:
	var map := _map("evercrown/threshold")
	await frames(2)
	check(map._shown.keys()[-1] == "evercrown/threshold", "yours is drawn last")
	var r: Rect2 = map._spiral.rooms["evercrown/threshold"]
	for f: float in [0.1, 0.5, 0.9]:
		map._want.rot = SpiralMap.facing(r.position.x + r.size.x * f)
		map._want.height = r.get_center().y
		map.settle()
		check(map.looking_at() == "evercrown/threshold", "and named, %.1f across" % f)
	_close(map)


func test_the_map_opens_off_the_tree_too() -> void:
	var map := _map("trials/" + _a_trial())
	await frames(2)
	check(map.is_open and map.hero_point() == Vector2.INF, "the Inner Rings are not on the trunk")
	check(is_equal_approx(map.zoom, MapScreen.ZOOM_MIN), "so the whole tree shows")
	map.find_hero()
	map.pan(Vector2(50, 50))
	await frames(2)
	_close(map)


func _a_trial() -> String:
	for file in DirAccess.get_files_at("res://levels/trials"):
		if file.ends_with(".room"):
			return file.trim_suffix(".room")
	return ""


func test_the_maps_lines_fit_the_screen() -> void:
	for pad: bool in [false, true]:
		var line := MapScreen.controls_line(pad)
		check(PixelFont.width(line, 8) < 400.0, "the controls fit beside the title (%s)" % line)
	check(MapScreen.controls_line(true).contains("RB"), "a pad reads its own buttons")
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	check(bible.contains("`SpiralMap`"), "3.3 says how the map is drawn")
	check(bible_writes(bible, SpiralMap.TURN / MapScreen.CELL.x), "and how long a turn is")


func bible_writes(bible: String, screens: float) -> bool:
	return bible.contains("a turn is %d screens" % int(screens))
