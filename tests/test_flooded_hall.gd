extends TestSuite
## The Flooded Hall, the dwarves' Hall of Audience (pass 847, bible 12.270; vaulted since pass
## 587, 12.74). The pass 846 grade called it the weakest frame: "one narrow blue-violet band",
## the water a thin strip, both kings cropped by the vault, nothing to lead the eye. It fills
## the view under one great vault now, the first king stands whole before the light in the
## mist, and the flood reaches back to his feet.

const ID := "vorrhallow/flooded_hall"
const HALL := "res://levels/vorrhallow/flooded_hall.room"
## The whole king in assets/bg/vorrhallow_ridge.png, in the layer's world px: his crown's
## top, his feet and his sides.
const KING := Rect2(140, 190, 230, 322)


func _grid() -> Array[String]:
	var text := FileAccess.get_file_as_string(HALL)
	var rows: Array[String] = []
	for line: String in text.split("---\n", false, 1)[1].split("\n", false):
		rows.append(line)
	return rows


## The first open row under the ceiling in column x.
func _underside(grid: Array[String], x: int) -> int:
	var y := 0
	while y < grid.size() and grid[y][x] in "#`'":
		y += 1
	return y


func test_one_great_vault_stands_over_the_hall_and_its_east_side_has_fallen() -> void:
	var grid := _grid()
	check(grid.size() == 34 and grid[0].length() == 60, "the hall fills the view (%d by %d)" % [grid[0].length(), grid.size()])
	check(_underside(grid, 3) >= 20 and _underside(grid, 56) >= 20, "you come in by a low way at either side")
	var high := 0
	for x in 60:
		if _underside(grid, x) <= 6:
			high += 1
	check(high >= 24, "and the vault opens over you, 24 columns or more of it up to row 6 (%d)" % high)
	var hole: Array[int] = []
	for x in range(1, 59):
		if grid[1][x] == ".":
			hole.append(x)
	check(hole.size() >= 4 and hole.min() > 30, "its east side has fallen in, up to the top row of rock (%s)" % [hole])
	# The broken side is lower and rougher than the whole one: it does not mirror it.
	var same := 0
	for k in 20:
		if _underside(grid, 10 + k) == _underside(grid, 49 - k):
			same += 1
	check(same <= 6, "the two sides are not one shape (%d of 20 alike)" % same)


func test_the_first_king_stands_whole_under_the_vault() -> void:
	var grid := _grid()
	var at := KING.position + Vector2(Backdrop.room_shift(ID, "ridge"), Backdrop.OFFSET.y)
	var hidden := 0
	for x in range(floori(at.x / Room.TILE), ceili((at.x + KING.size.x) / Room.TILE)):
		for y in range(floori(at.y / Room.TILE), 23):
			if grid[y][x] in "#`'":
				hidden += 1
	check(hidden == 0, "no stone stands over him, crown to hammer (%d cells)" % hidden)
	check(absf(at.x + KING.size.x * 0.5 - 480.0) < 48.0, "he is the middle of the room (x %.0f)" % (at.x + KING.size.x * 0.5))
	# The near pillars stand to either side of him: nothing of theirs is before him.
	var mid := (load("res://assets/bg/vorrhallow_mid.png") as Texture2D).get_image()
	var per := mid.get_width() / Backdrop.SIZE.x
	var before := 0
	for x in range(int(at.x) + 24, int(at.x + KING.size.x) - 24, 2):
		var lx := fposmod(x - Backdrop.room_shift(ID, "mid"), Backdrop.SIZE.x)
		for y in range(int(KING.position.y), int(KING.end.y), 4):
			if mid.get_pixel(int(lx * per), int(y * per)).a > 0.5:
				before += 1
	check(before == 0, "no pillar stands before him (%d samples)" % before)
	# The light in the mist is behind his head: paler there than at the hall's west wall.
	var far := (load("res://assets/bg/vorrhallow_far.png") as Texture2D).get_image()
	var lit := 0.0
	var dim := 0.0
	for k in 40:
		var y := int((KING.position.y + k) * per)
		lit += far.get_pixel(int(fposmod(at.x + 10.0 - Backdrop.room_shift(ID, "far"), Backdrop.SIZE.x) * per), y).get_luminance()
		dim += far.get_pixel(int(fposmod(930.0 - Backdrop.room_shift(ID, "far"), Backdrop.SIZE.x) * per), y).get_luminance()
	check(lit > dim * 2.0, "the mist's one light is behind him (%.2f, and %.2f at the wall)" % [lit / 40, dim / 40])


## The lightness the water can show in strip `i`, with the palest mist in the hall mirrored there.
func _water(i: int) -> float:
	return lerpf(0.5, FoeLight.luma(StillMere.tone(i)), StillMere.veil(i))


## Pass 870 (bible 12.295): the pass 869 grade saw the hall's foes "dissolve into the water".
## The water behind them was as light as they are, with dashes of light across their outline.
func test_the_water_is_deep_behind_whoever_wades() -> void:
	# The Crystal Dwarf's own paint in this hall's light, outline left out.
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites/crystal_dwarf.json"))
	check(not d.is_empty(), "his sheet is there")
	var img := (load("res://assets/sprites/crystal_dwarf.png") as Texture2D).get_image()
	var sum := 0.0
	var n := 0
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			var c := img.get_pixel(x, y)
			if c.a > 0.5 and c.v >= 0.12:
				sum += FoeLight.luma(FoeLight.lit(c, "vorrhallow", "crystal_dwarf"))
				n += 1
	var body := sum / n
	var dwarf := CrystalDwarf.new()
	var tall := dwarf.body_size.y
	dwarf.free()
	var last := int(StillMere.RISE / StillMere.STRIP)
	var deep := 0.0
	for i in last:
		if StillMere.RISE - i * StillMere.STRIP <= tall:
			deep = maxf(deep, _water(i))
	check(StillMere.WADER >= tall, "the deep part is as tall as he is (%.0f of %.0f px)" % [StillMere.WADER, tall])
	check(body > deep * 1.5, "his paint is well over the water behind him, head to boot (%.2f over %.2f)" % [body, deep])
	check(_water(0) > deep * 2.0, "and the far water stays pale (%.2f)" % _water(0))
	for t: float in [0.0, 1.7, 3.0]:
		for dash in StillMere.dashes(t):
			check(dash.end.y <= -StillMere.WADER, "no dash of light crosses him (%s)" % dash)


## Pass 873 (bible 12.298): the pass 872 grade saw the fight "tiny, blue-gray on blue-gray". The dwarf is
## warm where the water is blue, the deep water stands as high as the hero's hair, and a light lies on the walk.
func test_the_fight_stands_warm_before_deep_water_in_a_pool_of_light() -> void:
	var img := (load("res://assets/sprites/crystal_dwarf.png") as Texture2D).get_image()
	var body := Vector3.ZERO
	var warm := 0
	var n := 0
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			var c := img.get_pixel(x, y)
			# His glass is left out, and his outline.
			if c.a <= 0.5 or c.v < 0.2 or (c.s > 0.3 and c.h > 0.7 and c.h < 0.95):
				continue
			var lit := FoeLight.lit(c, "vorrhallow", "crystal_dwarf")
			body += Vector3(lit.r, lit.g, lit.b)
			warm += 1 if lit.r > lit.b else 0
			n += 1
	body /= n
	check(body.x > body.z * 1.12, "his steel and cloth are warm in this hall's light (red %.2f, blue %.2f)" % [body.x, body.z])
	check(warm > n * 0.7, "nearly all of them, but what lies next to his outline (%d of %d)" % [warm, n])
	check(StillMere.NEAR.b > StillMere.NEAR.r * 2.0, "and the water behind him is blue")
	var w := make_world({}, ID, cell_feet(28, 27))
	await frames(4)
	# His drawn figure reaches TellLayer.OVER px past his body, to his hair.
	var tall := w.player.body_rect().size.y + TellLayer.OVER
	check(StillMere.WADER >= tall, "the deep water is as high as the hero's hair (%.0f of %.0f px)" % [StillMere.WADER, tall])
	var overlay := w.room.get_node("RoomLight") as RoomLight
	var lit_stone := 0
	var wall := w.room.get_node("WallLight") as WallLight
	var mere: StillMere = w.room.get_children().filter(func(c: Node) -> bool: return c is StillMere)[0]
	var on_walk := overlay._pools.filter(func(p: Array) -> bool: return (p[0] as Vector2).distance_to(mere.position + StillMere.POOL_AT) < 1.0)
	check(on_walk.size() == 1, "one pool of light lies on the walk (%d)" % on_walk.size())
	for x in range(26, 34):
		lit_stone += 1 if wall.lip(Vector2i(x, 28), Vector2i.UP) > 0.15 else 0
	check(lit_stone == 8, "and the stone between the pits takes it, end to end (%d of 8 tiles)" % lit_stone)
	check(wall.lip(Vector2i(6, 28), Vector2i.UP) < 0.05, "where the way in does not")


func test_the_flood_reaches_back_to_his_feet() -> void:
	var w := make_world({}, ID)
	await frames(3)
	var mere: StillMere = null
	for c in w.room.get_children():
		if c is StillMere:
			mere = c
	if not check(mere != null, "the hall has its mere"):
		return
	var b := mere.box()
	check(is_equal_approx(b.size.x, w.room.size_tiles.x * Room.TILE), "it runs from wall to wall (%.0f)" % b.size.x)
	check(b.size.y >= 4 * Room.TILE, "and is deeper than the walk's water by far (%.0f px)" % b.size.y)
	check(is_equal_approx(mere.position.y, (w.room.tide.row + 1) * Room.TILE), "it rises from the floor you wade on")
	check(mere.z_index < 0 and mere.z_index > -50, "behind everyone, before the backdrop")
	# Its value: paler than what hangs behind it, palest far off, in flat steps.
	var steps := {}
	var falling := true
	for i in int(StillMere.RISE / StillMere.STRIP):
		steps[StillMere.tone(i)] = true
		falling = falling and (i == 0 or StillMere.tone(i).get_luminance() <= StillMere.tone(i - 1).get_luminance())
	check(falling and steps.size() == StillMere.TONES, "from the far shore it darkens toward you in %d steps (%d)" % [StillMere.TONES, steps.size()])
	# Still at the far shore, swaying at the near one, in whole pixels, never the same all through.
	var moved := false
	var whole := true
	check(StillMere.sway(0, 1.3) == 0.0 and StillMere.sway(0, 4.1) == 0.0, "the far shore is still")
	for k in 50:
		moved = moved or StillMere.sway(18, k * 0.2) != StillMere.sway(18, 0.0)
		whole = whole and is_equal_approx(fmod(StillMere.sway(18, k * 0.2), 1.0), 0.0)
	check(moved and whole, "the near mirror sways by whole pixels")
	for d in StillMere.dashes(3.0):
		if not (d.position.y >= -StillMere.RISE and d.end.y <= 0.0):
			check(false, "a dash of light lies off the water (%s)" % d)
	# The Stillstone holds it, and it goes with the tide.
	TimeStop.start(1.0)
	var held := mere._t
	await frames(5)
	check(is_equal_approx(mere._t, held), "the Stillstone holds its sway")
	TimeStop.reset()
	await frames(3)
	check(mere._t > held, "and lets it go")
	GameState.set_flag(Tide.DRAIN_FLAG)
	await frames(2)
	check(not mere.visible, "once Thane Vorrund is at rest it is gone")
	GameState.data.flags.erase(Tide.DRAIN_FLAG)


func test_the_fallen_vault_lies_under_the_hole_with_the_chest_on_it() -> void:
	var grid := _grid()
	var heap: Array[int] = []
	for x in range(30, 58):
		if grid[26][x] in "#/\\":
			heap.append(x)
	check(heap.size() >= 5 and heap.min() >= 38 and heap.max() <= 50, "a heap stands in the water, under the fallen side (%s)" % [heap])
	var chest := Vector2i(-1, -1)
	for y in grid.size():
		var x := grid[y].find("$")
		if x >= 0:
			chest = Vector2i(x, y)
	check(chest == Vector2i(45, 23), "the chest is on its top (%s)" % chest)
	check(grid[chest.y + 1][chest.x] == "#", "on the heap's stone")
	check(GameState.MOVED_PICKUPS.get("vorrhallow/flooded_hall:40,15") == "vorrhallow/flooded_hall:%d,%d" % [chest.x, chest.y],
		"and a save that opened it at its old place does not find it again")
	var planks := 0
	for row: String in grid:
		planks += row.count("-")
	check(planks == 0, "the hall has no thin table (%d plank cells)" % planks)
	# Walked for real: out of the water and up the heap to the chest, no jump.
	var w := make_world({}, "vorrhallow/flooded_hall")
	await frames(3)
	for e: Node in runner.get_tree().get_nodes_in_group("enemy"):
		e.queue_free()
	await frames(2)
	var p := w.player
	p.global_position = cell_feet(39, 27)
	p.velocity = Vector2.ZERO
	await frames(10)
	var from_y := p.global_position.y
	p.input.move_x = 1
	var steps := 0
	while p.global_position.x < 45 * Room.TILE + 4 and steps < 400:
		await frames(1)
		steps += 1
	p.input.move_x = 0
	await frames(10)
	check(p.global_position.x >= 45 * Room.TILE, "a walk east out of the water reaches the chest (x %.0f after %d frames)" % [p.global_position.x, steps])
	check_near(from_y - p.global_position.y, 4.0 * Room.TILE, 2.0, "four tiles up, by the heap's slope alone")
	check(p.is_on_floor(), "standing on it")
	w.queue_free()
	await frames(2)
