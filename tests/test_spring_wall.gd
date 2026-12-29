extends TestSuite
## SpringWall (pass 571, bible 12.58): the Fountain Plaza's sign told that the
## fountain is "fed by the three springs of the Ylden", and the first room of
## the game showed a small fountain in an empty dark hall. The Three Mouths
## stand behind it: a carved headwall whose mouths run as the springs return,
## painted since pass 840 (12.263).


func _palette() -> Dictionary:
	var palette := {}
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/palette/master.json"))
	for c: String in data.colors:
		palette[c.trim_prefix("#").to_lower()] = true
	return palette


func _wall(room: Node) -> SpringWall:
	for n: Node in room.get_children():
		if n is SpringWall:
			return n
	return null


func _fountain(room: Node) -> Fountain:
	for n: Node in room.get_children():
		if n is Fountain:
			return n
	return null


func _pixels(part: int) -> Dictionary:
	var img := SpringWall.ART.get_image()
	var box := Rect2i(SpringWall.cell(part))
	var out := {}
	for y in box.size.y:
		for x in box.size.x:
			var c := img.get_pixel(box.position.x + x, y)
			if c.a > 0.0:
				out[Vector2i(x, y)] = c
	return out


## A point of the wall, in world pixels from its origin, on a picture of the sheet.
func _on_art(at: Vector2) -> Vector2i:
	return Vector2i(((at - SpringWall.place().position) * SpringWall.DENSITY).floor())


## Pass 840: the wall is painted. Every pixel is whole and on the master palette, and each
## part that lights lies on the wall, apart from the others.
func test_the_three_mouths_are_painted_on_the_master_palette() -> void:
	var palette := _palette()
	for tone: Color in SpringWall.WATER + [SpringWall.GLOW]:
		check(palette.has(tone.to_html(false)), "#%s (drawn live) is a master palette tone" % tone.to_html(false))
	var wall := _pixels(SpringWall.Part.WALL)
	check(wall.size() > 150000, "it is a wall, not a sketch (%d pixels)" % wall.size())
	var taken := {}
	for part: int in SpringWall.Part.size():
		var stray := 0
		var off := 0
		var shared := 0
		var cells := _pixels(part)
		for at: Vector2i in cells:
			var c: Color = cells[at]
			stray += 1 if c.a < 1.0 or not palette.has(c.to_html(false)) else 0
			off += 0 if wall.has(at) else 1
			if part != SpringWall.Part.WALL:
				shared += 1 if taken.has(at) else 0
				taken[at] = true
		check(cells.size() > 30 and stray == 0, "picture %d is whole palette pixels (%d, %d stray)" % [part, cells.size(), stray])
		check(off == 0 and shared == 0, "it lies on the wall, on no other lit part (%d off, %d shared)" % [off, shared])


## The points the water, the signs and the flames are drawn at are where they are painted.
func test_the_three_mouths_pour_where_they_are_painted() -> void:
	check(SpringWall.NICHE_X.size() == Fountain.SPRINGS.size(), "one mouth for each spring that feeds the fountain")
	var wall := _pixels(SpringWall.Part.WALL)
	var signs := _pixels(SpringWall.Part.SIGNS)
	var water := _pixels(SpringWall.Part.WATER)
	var flames := _pixels(SpringWall.Part.LAMPS)
	var cuts := {}
	var seen := 0
	for i in 3:
		var cx := SpringWall.NICHE_X[i]
		var hollow: Color = wall[_on_art(Vector2(cx - 18.0, -50.0))]
		var pier: Color = wall[_on_art(Vector2(cx, -112.0))]
		check(hollow.v < pier.v * 0.6, "niche %d is a dark hollow under a lit arch (%.2f, %.2f)" % [i, hollow.v, pier.v])
		check(water.has(_on_art(Vector2(cx, SpringWall.TROUGH_Y))), "the water of mouth %d lands in the trough" % i)
		check(not water.has(_on_art(Vector2(cx, SpringWall.TROUGH_Y - 8.0))), "and not over it")
		var middle := _on_art(Vector2(cx, 0)).x
		var cut := []
		for at: Vector2i in signs:
			if absi(at.x - middle) <= int(SpringWall.SIGN_HALF * SpringWall.DENSITY):
				cut.append(at - Vector2i(middle, 0))
		cuts[str(cut)] = true
		seen += cut.size()
		check(cut.size() >= 20, "a sign is cut over mouth %d (%d pixels)" % [i, cut.size()])
	check(cuts.size() == 3 and seen == signs.size(), "each spring has its own sign, and there are no more")
	check(SpringWall.LAMPS.size() == 2, "two lanterns")
	for lamp: Vector2 in SpringWall.LAMPS:
		var near := 0
		for at: Vector2i in flames:
			near += 1 if Vector2(at - _on_art(lamp)).length() < 12.0 else 0
		check(near > 12, "a flame is painted at %s (%d pixels)" % [lamp, near])
	check(-SpringWall.place().position.y >= 250.0, "the wall stands four heroes tall (%.0f px)" % -SpringWall.place().position.y)


## A mouth runs when its spring is restored, and only then, and the sap climbs the carved tree.
func test_spring_wall_runs_as_the_springs_return() -> void:
	var w := make_world({}, "hearthroot/plaza")
	await frames(2)
	var running := 0
	for i in 3:
		running += 1 if SpringWall.flows(i) else 0
	check(running == 0 and SpringWall.lit_parts().is_empty(), "a new game: every mouth is dry, and the carved tree is stone")
	GameState.set_flag("spring:haar")
	check(not SpringWall.flows(0) and SpringWall.flows(1) and not SpringWall.flows(2), "the Haar Spring runs from the middle mouth alone")
	check(SpringWall.lit_parts() == [SpringWall.Part.ROOTS], "and lights the tree's roots")
	GameState.set_flag("spring:heartwood")
	check(SpringWall.flows(0) and SpringWall.flows(1) and not SpringWall.flows(2), "the Heartwood Spring from the left")
	check(SpringWall.lit_parts() == [SpringWall.Part.ROOTS, SpringWall.Part.TRUNK], "and the sap climbs to its limbs")
	GameState.set_flag("spring:sky")
	check(SpringWall.flows(2) and Fountain.level() == 3, "and all three with the fountain full")
	check(SpringWall.lit_parts().back() == SpringWall.Part.LEAVES, "the tree is in leaf")
	check(SpringWall.fall() > 50.0, "the water falls taller than the hero (%.0f px)" % SpringWall.fall())
	for k in SpringWall.GLINTS:
		var a := SpringWall.glint_drop(k, 1.0)
		check(a >= 0.0 and a < SpringWall.fall(), "glint %d stays in the thread" % k)
	check(SpringWall.glint_drop(0, 1.0) != SpringWall.glint_drop(1, 1.0), "no two together")
	var wall := _wall(w.room)
	check(wall != null, "the plaza has the wall")
	if wall != null:
		await frames(20)
		check(wall.t > 0.2, "and its water and flames move")
		var low := INF
		var high := -INF
		for i in 200:
			wall._process(0.05)
			low = minf(low, wall.flame(0))
			high = maxf(high, wall.flame(0))
		check(low >= SpringWall.LOW - 0.01 and high > low + 0.08, "a lantern flickers and never goes out (%.2f to %.2f)" % [low, high])
		var before := wall.t
		TimeStop.start(5.0)
		wall._process(0.3)
		check(TimeStop.active() and wall.t == before, "the Stillstone holds its water and its flames")
		TimeStop.reset()
	w.queue_free()
	await frames(1)


## In the plaza it stands behind the fountain, on the floor, clear of the
## room's stone and of everything the hero can stand on.
func test_the_fountain_plaza_has_its_spring_wall() -> void:
	var w := make_world({}, "hearthroot/plaza")
	await frames(2)
	var room: Room = w.room
	var wall := _wall(room)
	var fountain := _fountain(room)
	check(wall != null and fountain != null, "the plaza has its wall and its fountain")
	if wall == null or fountain == null:
		return
	check(wall.position == fountain.position, "the wall stands behind the fountain, on one center line")
	check(wall.z_index < fountain.z_index and fountain.z_index < 0, "behind the fountain, and both behind everyone who walks past")
	check(wall.get_children().all(func(c: Node) -> bool: return c is FallLight), "scenery only: nothing to touch or to be hurt by")
	var stands := SpringWall.place()
	check(room.is_solid_at(wall.position + Vector2(stands.position.x + 4, 4)) and room.is_solid_at(wall.position + Vector2(stands.end.x - 4, 4)), "it stands on solid floor from end to end")
	var in_stone := 0
	for y in range(int(stands.position.y), -Room.TILE, 8):
		for x in range(int(stands.position.x), int(stands.end.x), 8):
			if room.is_solid_at(wall.position + Vector2(x, y)):
				in_stone += 1
	check(in_stone == 0, "above the low posts at its feet, no tile of the room stands in it (%d points)" % in_stone)
	check(not room.is_solid_at(wall.position + Vector2(0, stands.position.y - 24)), "and there is air over its gable")
	check(FileAccess.get_file_as_string("res://levels/hearthroot/plaza.room").contains("Fed by the three springs of the Ylden."), "the sign still tells of the three springs")
	w.queue_free()
	await frames(1)


func _plaza_grid() -> Array[String]:
	var rows: Array[String] = []
	var text := FileAccess.get_file_as_string("res://levels/hearthroot/plaza.room").replace("\r", "")
	for line: String in text.split("---\n")[1].split("\n"):
		if line != "":
			rows.append(line)
	return rows


## The independent grade after pass 575: "most rooms are a rectangular tile
## frame around a dead-level floor". The fifth room changed for it (12.63's
## rule, pass 580), and the first in a town, so its shape is built, not
## broken: the King's Hall stands on a terrace two tiles over the plaza and
## the Ringreader temple on one a tile over it, each reached by ramps, and the
## fountain court between them keeps the old floor. The ceiling steps down
## over both terraces and both gates, so the court is the tallest space.
func test_the_fountain_plaza_is_not_a_level_box() -> void:
	var grid := _plaza_grid()
	check(grid.size() == 34 and grid[0].length() == 80, "the room is as wide as it was, and as tall as the view (pass 769)")
	var wide := grid[0].length()
	var back := char(92)
	var slopes := "/" + back
	var posts := [35, 45]  # the low posts at the wall's feet, as they were
	var floors := {}
	var ceilings := {}
	var floor_of: Array[int] = []
	var top_of: Array[int] = []
	var ramps: Array[Vector2i] = []
	for x in wide:
		var y := grid.size() - 1
		while y > 0 and ("#" + slopes).contains(grid[y][x]):
			y -= 1
		floor_of.append(y)
		var top := 0
		while top < grid.size() and grid[top][x] == "#":
			top += 1
		top_of.append(top)
		for row in grid.size():
			if slopes.contains(grid[row][x]):
				ramps.append(Vector2i(x, row))
		if x == 0 or x == wide - 1 or slopes.contains(grid[y + 1][x]) or x in posts:
			continue  # the walls, a ramp, a post
		floors[y] = true
		ceilings[top] = true
	var level := floor_of[1]
	check(level == 30 and floor_of[wide - 2] == level, "both gates open on the old floor, eleven rows down (pass 769)")
	check(floors.size() == 3, "the floor stands at three heights (%s)" % [floors.keys()])
	check(ceilings.size() >= 4, "the ceiling's underside stands at four heights (%s)" % [ceilings.keys()])
	check(grid[level][35] == "#" and grid[level][45] == "#" and floor_of[35] == level - 1 and floor_of[45] == level - 1, "the posts at the wall's feet are as they were")
	# The Three Mouths need their floor and the air over their crown (12.58).
	for x in range(33, 48):
		check((floor_of[x] == level or x in posts) and top_of[x] == 2, "the fountain court's floor and ceiling are as they were at tile %d" % x)
	check(ramps.size() == 6, "six ramp tiles (%s)" % [ramps])
	if ramps.size() != 6:
		return
	for r: Vector2i in ramps:
		var high := -1 if grid[r.y][r.x] == back else 1
		check(grid[r.y + 1][r.x] == "#" and grid[r.y][r.x + high] == "#", "the ramp at %s has ground under it and on its high side" % r)
		check(grid[r.y][r.x - high] == ".", "and open floor at its foot")
	# The King's Hall terrace, two tiles up, west of the court.
	check(grid[ramps[0].y][ramps[0].x] == "/" and grid[ramps[1].y][ramps[1].x] == "/" and ramps[1] == ramps[0] + Vector2i(1, -1), "two ramp tiles climb from the west gate's floor")
	check(grid[ramps[2].y][ramps[2].x] == back and grid[ramps[3].y][ramps[3].x] == back and ramps[3] == ramps[2] + Vector2i(1, 1), "and two come down to the court")
	check(ramps[0].x > 10, "the west landing is ten tiles of the old floor")
	check(ramps[3].x < 33, "the ramp ends clear of the Three Mouths (tile %d)" % ramps[3].x)
	var hall := 0
	for x in range(ramps[1].x + 1, ramps[2].x):
		if floor_of[x] == level - 2:
			hall += 1
	check(hall == ramps[2].x - ramps[1].x - 1 and hall >= 12, "between them the floor stands two tiles higher (%d tiles)" % hall)
	var door3 := grid[level - 2].find("3")
	check(door3 > ramps[1].x and door3 < ramps[2].x and grid[level].find("3") < 0, "the King's Hall door is on its terrace (tile %d)" % door3)
	# The temple's terrace, a tile up, east of the court.
	check(grid[ramps[4].y][ramps[4].x] == "/" and ramps[4].y == level and grid[ramps[5].y][ramps[5].x] == back and ramps[5].y == level, "one ramp up and one down east of the court")
	check(ramps[4].x > 47 + 3, "clear of the Three Mouths and of Old Wena (tile %d)" % ramps[4].x)
	var temple := 0
	for x in range(ramps[4].x + 1, ramps[5].x):
		if floor_of[x] == level - 1:
			temple += 1
	check(temple == ramps[5].x - ramps[4].x - 1 and temple >= 10, "between them the floor stands a tile higher (%d tiles)" % temple)
	var door4 := grid[level - 1].find("4")
	check(door4 > ramps[4].x and door4 < ramps[5].x and grid[level].find("4") < 0, "the temple door is on its terrace (tile %d)" % door4)
	for e in range(ramps[5].x + 1, wide - 1):
		if floor_of[e] != level:
			check(false, "the east gate's floor is level (tile %d)" % e)
	# Nothing to pick up moved, and nothing here hurts: it is a town.
	check(grid[level - 6][26] == "$" and grid[level - 5].substr(24, 6) == "------", "the chest is on its plank, where it was")
	check(floor_of[24] == level - 2 and floor_of[29] == level - 2, "and the plank stands over the terrace, three tiles up")
	var hazards := 0
	for row: String in grid:
		hazards += row.count("^") + row.count("o")
	check(hazards == 0, "no hazard")
	# The ceiling: low over both gates, lower over the terraces than the court.
	check(top_of[1] >= 5 and top_of[wide - 2] >= 5, "the ceiling hangs low over both gates (%d and %d)" % [top_of[1], top_of[wide - 2]])
	check(top_of[door3] > 2 and top_of[door4] > 2, "and steps down over both terraces")
	var run := 0
	var longest := 0
	var longest_at := 0
	for c in range(1, wide - 1):
		run = run + 1 if c > 1 and top_of[c] == top_of[c - 1] else 1
		if run > longest:
			longest = run
			longest_at = c
	check(longest <= 20 and longest_at >= 40 and longest_at <= 52, "the longest straight run of ceiling is the court's (%d tiles, ending at %d)" % [longest, longest_at])
	# Done for real. The festival's people stand on their floors.
	GameState.new_game()
	GameState.set_flag("spring:sky")
	var room := Room.from_file("res://levels/hearthroot/plaza.room")
	arena.add_child(room)
	var people := 0
	for c in room.get_children():
		if c is Npc:
			people += 1
			var at: Vector2 = (c as Npc).position
			check(room.is_solid_at(at + Vector2(0, 4)) and not room.is_solid_at(at + Vector2(0, -4)), "%s stands on the floor, not in it" % (c as Npc).npc_id)
	check(people == 2, "the piper and Wena")
	room.queue_free()
	await frames(2)
	# Both inner doors put the hero on their terraces.
	var w := make_world({}, "hearthroot/plaza")
	await frames(3)
	var p := w.player
	w.travel_to_door("hearthroot/plaza", 3)
	await frames(20)
	check(p.is_on_floor(), "out of the King's Hall, the hero stands")
	check_near(p.global_position.y, float((level - 1) * Room.TILE), 2.0, "on the terrace two tiles up")
	w.travel_to_door("hearthroot/plaza", 4)
	await frames(20)
	check(p.is_on_floor(), "out of the temple, the hero stands")
	check_near(p.global_position.y, float(level * Room.TILE), 2.0, "on the terrace a tile up")
	# Walked with no jump, in two legs: the posts at the wall's feet are a hop,
	# as they always were. West gate to the court, over the King's Hall terrace.
	p.global_position = cell_feet(3, level)
	p.velocity = Vector2.ZERO
	await frames(10)
	var from_y := p.global_position.y
	var hp := p.hp
	var highest := from_y
	p.input.move_x = 1
	var steps := 0
	while p.global_position.x < 34 * Room.TILE and steps < 900:
		await frames(1)
		steps += 1
		highest = minf(highest, p.global_position.y)
	p.input.move_x = 0
	await frames(10)
	check(p.global_position.x >= 34 * Room.TILE, "a walk east from the west gate reaches the court with no jump (x %.0f after %d frames)" % [p.global_position.x, steps])
	check_near(from_y - highest, 2.0 * Room.TILE, 2.0, "it climbs the King's Hall terrace, two tiles up")
	check_near(p.global_position.y, from_y, 2.0, "and comes down to the old floor")
	# The court to the east gate, over the temple's terrace.
	p.global_position = cell_feet(47, level)
	p.velocity = Vector2.ZERO
	await frames(10)
	highest = p.global_position.y
	p.input.move_x = 1
	steps = 0
	while p.global_position.x < 76 * Room.TILE and steps < 900:
		await frames(1)
		steps += 1
		highest = minf(highest, p.global_position.y)
	p.input.move_x = 0
	await frames(10)
	check(p.global_position.x >= 76 * Room.TILE, "a walk east from the court reaches the east gate with no jump (x %.0f after %d frames)" % [p.global_position.x, steps])
	check_near(from_y - highest, float(Room.TILE), 2.0, "it climbs the temple's terrace, one up")
	check_near(p.global_position.y, from_y, 2.0, "and ends on the old floor")
	check(p.is_on_floor() and p.hp == hp, "unhurt")
	w.queue_free()
	await frames(2)
