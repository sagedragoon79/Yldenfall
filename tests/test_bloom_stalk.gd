extends TestSuite
## BloomStalk (pass 572, bible 12.59): the Veins' sign told that "the light
## that fled the throne runs up these veins to the core", and the shaft showed
## six small crystals in the dark. The Everbloom's stalk stands up its back
## wall, and a channel of light on it goes dark with each vein that is cut.


func _palette() -> Dictionary:
	var palette := {}
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/palette/master.json"))
	for c: String in data.colors:
		palette[c.trim_prefix("#").to_lower()] = true
	return palette


func _stalk(room: Node) -> BloomStalk:
	for n: Node in room.get_children():
		if n is BloomStalk:
			return n
	return null


## The picture's two halves, in canvas pixels: the stalk with no light in it, and its light alone.
func _halves() -> Array[Image]:
	var img := BloomStalk.ART.get_image()
	var size := Vector2i(img.get_width() / 2, img.get_height())
	var out: Array[Image] = [img.get_region(Rect2i(Vector2i.ZERO, size)), img.get_region(Rect2i(Vector2i(size.x, 0), size))]
	return out


## The opaque span of image row `row`: [first x, last x], or an empty array.
func _span(img: Image, row: int) -> Array:
	var used := img.get_region(Rect2i(0, row, img.get_width(), 1)).get_used_rect()
	return [used.position.x, used.end.x - 1] if used.has_area() else []


func _count(img: Image) -> int:
	var n := 0
	var data := img.get_data()
	for i in range(3, data.size(), 4):
		n += 1 if data[i] > 0 else 0
	return n


## Painted since pass 851 (12.276), on the master palette, under the veins' brightness, with no red.
func test_bloom_stalk_is_pixel_art_on_the_master_palette() -> void:
	var palette := _palette()
	var halves := _halves()
	check(halves[0].get_size() == Vector2i(Vector2(BloomStalk.IMG.size) * BloomStalk.DENSITY), "the picture fills its place, two canvas pixels to a world pixel (%s)" % halves[0].get_size())
	var top: Array[float] = [0.0, 0.0]
	for k in 2:
		var stray := 0
		var used := {}
		for y in range(0, halves[k].get_height(), 3):
			for x in halves[k].get_width():
				var tone := halves[k].get_pixel(x, y)
				if tone.a > 0.0:
					used[tone] = true
		for tone: Color in used:
			stray += 1 if tone.a < 1.0 or not palette.has(tone.to_html(false)) else 0
			check(not (tone.r > tone.b * 1.5 and tone.r > 0.4), "#%s is not a hazard's red" % tone.to_html(false))
			top[k] = maxf(top[k], tone.v)
		check(stray == 0, "half %d is whole master palette tones (%d stray)" % [k, stray])
		check(used.size() >= 3, "and is painted, not filled (%d tones)" % used.size())
	check(top[1] < LightVein.SKY[5].v, "the veins stay the brightest things in the shaft (%.2f under %.2f)" % [top[1], LightVein.SKY[5].v])
	check(top[0] < top[1] - 0.2, "and the flesh stands dark round its light (%.2f under %.2f)" % top)


## One trunk from roots that spread on the floor to two limbs that part round the core.
func test_bloom_stalk_stands_from_the_floor_to_the_vault() -> void:
	var stalk := _halves()[0]
	var gaps := 0
	var mid := 0.0
	var rows := 0
	for row in stalk.get_height():
		var s := _span(stalk, row)
		if s.is_empty():
			gaps += 1
		elif row > 760 and row < 1240:
			mid += s[1] - s[0] + 1
			rows += 1
	check(gaps <= 8, "it is unbroken from the floor to the vault (%d empty rows)" % gaps)
	mid /= rows * BloomStalk.DENSITY
	check(mid >= 80.0 and mid <= 110.0, "its trunk is thick enough to be the room's landmark (%.0f px)" % mid)
	var foot := _span(stalk, stalk.get_height() - 30)
	check((foot[1] - foot[0]) / BloomStalk.DENSITY > mid * 1.6, "its roots spread on the floor (%d canvas px)" % (foot[1] - foot[0]))
	var axis := stalk.get_width() / 2
	for row in range(60, 180, 10):
		var s := _span(stalk, row)
		check(stalk.get_pixel(axis, row).a == 0.0 and s[0] < axis - 60 and s[1] > axis + 60, "the core hangs in open air between two limbs (row %d)" % row)
	for x: int in [0, stalk.get_width() - 1]:
		var run := 0
		for row in 330:
			run += 1 if stalk.get_pixel(x, row).a > 0.0 else 0
		check(run < 20, "no limb is cut by the picture's side (%d rows at column %d)" % [run, x])


## What shelves are told of the trunk's reach is what the picture has.
func test_bloom_stalk_tells_shelves_its_own_reach() -> void:
	var stalk := _halves()[0]
	var axis := stalk.get_width() / 2
	var wrapped := 0
	for i in BloomStalk.REACH.size():
		var h := (i + 0.5) * BloomStalk.REACH_STEP
		var s := _span(stalk, stalk.get_height() - 1 - int(h * BloomStalk.DENSITY))
		var painted := maxf(axis - s[0], s[1] + 1 - axis) / BloomStalk.DENSITY
		var told := BloomStalk.reach(h)
		wrapped += 1 if painted > told + 6.0 else 0
		check(painted > told - 14.0, "%.0f px up the trunk is there to hold on to (%.0f told, %.0f painted)" % [h, told, painted])
	check(wrapped <= 6, "only the roots round its joins reach further (%d heights)" % wrapped)
	check(BloomStalk.reach(-1.0) == -1.0 and BloomStalk.reach(BloomStalk.HEIGHT + 1.0) == -1.0, "and there is none past its ends")


## Six wounds, one to a part, and bands of light that climb them.
func test_bloom_stalk_has_a_wound_for_each_vein() -> void:
	var light := _halves()[1]
	check(BloomStalk.PARTS.size() == BloomStalk.CHANNELS + 1, "a part for each wound")
	var held := 0
	for i in BloomStalk.CHANNELS:
		var at := BloomStalk.wound(i)
		var part := light.get_region(Rect2i(BloomStalk.cell(0, at)))
		var burning := part.get_used_rect()
		check(burning.size.y > 150 and burning.size.x > 40, "wound %d is a long one (%s canvas px)" % [i, burning.size])
		held += _count(part)
		if i > 0:
			check(at.end.y == BloomStalk.wound(i - 1).position.y, "and it stands on the one below it")
		var rises := 0
		for step in 40:
			var a := BloomStalk.bands(i, step)
			var b := BloomStalk.bands(i, step + 1)
			for band in a:
				check(at.encloses(band), "a band keeps to its own wound")
			rises += 1 if a.size() == 1 and b.size() == 1 and b[0].position.y < a[0].position.y else 0
		check(rises > 5, "light climbs it (%d steps up)" % rises)
	check(held == _count(light), "no light lies outside the six (%d of %d px)" % [held, _count(light)])
	check(BloomStalk.STEP_FPS == LightVein.STEP_FPS, "the light steps at the veins' own rate")


## In the Veins a channel goes dark with each vein that is cut.
func test_the_veins_stalk_goes_dark_vein_by_vein() -> void:
	var w := make_world({}, "evercrown/veins")
	await frames(2)
	var room: Room = w.room
	var stalk := _stalk(room)
	check(stalk != null, "the Veins have the stalk")
	if stalk == null:
		return
	var veins := stalk.veins()
	check(veins.size() == BloomStalk.CHANNELS, "a channel for each of the room's veins (%d)" % veins.size())
	check(stalk.lit_mask() == (1 << BloomStalk.CHANNELS) - 1, "before a cut every channel carries light")
	for i in range(1, veins.size()):
		check(veins[i].position.y <= veins[i - 1].position.y, "channel %d is fed by a vein no lower than the one before" % i)
	(veins[0] as LightVein).take_hit(1, Vector2.RIGHT)
	check(not stalk.lit(0) and stalk.lit_mask() == ((1 << BloomStalk.CHANNELS) - 1) - 1, "cut the lowest vein and its channel alone goes dark")
	(veins[3] as LightVein).take_hit(1, Vector2.RIGHT)
	check(not stalk.lit(3) and stalk.lit(2) and stalk.lit(4), "cut another and its channel follows")
	check(not stalk.lit(-1) and not stalk.lit(BloomStalk.CHANNELS), "there is no seventh channel")
	# The light moves, and the Stillstone holds it.
	var t0 := stalk.t
	await frames(12)
	check(stalk.t > t0 + 0.1, "the light climbs")
	TimeStop.left = 5.0
	await frames(2)
	var held := stalk.t
	await frames(10)
	check(stalk.t == held, "and the Stillstone holds it, like the core's beams")
	TimeStop.left = 0.0
	w.queue_free()
	await frames(2)
	# Once the core is starved the veins stay cut, and the stalk dark.
	GameState.set_flag("boss:everbloom_veins")
	var after := Room.from_file("res://levels/evercrown/veins.room")
	arena.add_child(after)
	await frames(2)
	var dark := _stalk(after)
	check(dark != null and dark.lit_mask() == 0, "after the fight every channel is dark for good")
	GameState.new_game()


## In the Veins it stands up the middle of the shaft's back wall, from the
## floor to the vault, behind everything.
func test_the_veins_have_their_stalk() -> void:
	var w := make_world({}, "evercrown/veins")
	await frames(2)
	var room: Room = w.room
	var stalk := _stalk(room)
	check(stalk != null, "the Veins have the stalk")
	if stalk == null:
		return
	var width := float(room.size_tiles.x * Room.TILE)
	check(stalk.position.x + BloomStalk.AXIS == width * 0.5, "its axis is the middle of the shaft, under the core")
	check(room.is_solid_at(stalk.position + Vector2(BloomStalk.AXIS, 4)) and not room.is_solid_at(stalk.position + Vector2(BloomStalk.AXIS, -4)), "its roots stand on the floor")
	check(room.is_solid_at(stalk.position + Vector2(BloomStalk.AXIS, -BloomStalk.HEIGHT - 4)) and not room.is_solid_at(stalk.position + Vector2(BloomStalk.AXIS, -BloomStalk.HEIGHT + 4)), "and its crown meets the vault")
	check(stalk.position.x + BloomStalk.IMG.position.x >= Room.TILE and stalk.position.x + BloomStalk.IMG.end.x <= width - Room.TILE, "it lies inside the shaft's walls")
	check(stalk.z_index < 0, "behind the hero, the veins and the shelves")
	for n: Node in room.get_children():
		if n is LightVein:
			check((n as LightVein).z_index > stalk.z_index, "a vein is drawn over it")
	for c: Node in stalk.get_children():
		check(c is VeinGlow, "scenery only: nothing to touch or to be hurt by, only its light (%s)" % c.name)
	check(FileAccess.get_file_as_string("res://levels/evercrown/veins.room").contains("runs up these veins to the core"), "the sign still tells of the light that runs up to the core")


func _veins_grid() -> Array[String]:
	var rows: Array[String] = []
	var text := FileAccess.get_file_as_string("res://levels/evercrown/veins.room").replace("\r", "")
	for line: String in text.split("---\n")[1].split("\n"):
		if line != "":
			rows.append(line)
	return rows


## The independent grade after pass 575: "most rooms are a rectangular tile
## frame around a dead-level floor". The sixth room changed for it (12.63's
## rule, pass 581), and the first shaft. The stalk's roots have heaved the
## floor: a hump west of them, and east of them a bank a tile up and a second
## two up. The vault is a vault: it steps down from the crown to both walls,
## lowest in the west corner. The stalk's own floor and the stone over its
## crown are as they were, and so is every shelf and vein of the climb.
func test_the_veins_are_not_a_level_box() -> void:
	var grid := _veins_grid()
	check(grid.size() == 68 and grid[0].length() == 40, "the shaft keeps its size")
	var wide := grid[0].length()
	var back := char(92)
	var slopes := "/" + back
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
		if x == 0 or x == wide - 1:
			continue  # the walls
		ceilings[top] = true
		if not slopes.contains(grid[y + 1][x]):
			floors[y] = true
	var level := 65
	check(floor_of[1] == level and grid[level][0] == "1" and grid[level - 3][0] == "1", "the west door opens on the old floor")
	check(floors.size() == 3, "the floor stands at three heights (%s)" % [floors.keys()])
	check(ceilings.size() >= 5, "the vault's underside stands at five heights (%s)" % [ceilings.keys()])
	# The stalk (12.59) is 256 px wide on the shaft's middle: tiles 12 to 27.
	for x in range(12, 28):
		check(floor_of[x] == level and top_of[x] == 4, "the stalk's floor and the stone over its crown are as they were at tile %d" % x)
	# The ramps.
	check(ramps.size() == 4, "four ramp tiles (%s)" % [ramps])
	if ramps.size() != 4:
		return
	for r: Vector2i in ramps:
		var high := -1 if grid[r.y][r.x] == back else 1
		check(grid[r.y + 1][r.x] == "#" and grid[r.y][r.x + high] == "#", "the ramp at %s has ground under it and on its high side" % r)
		check(grid[r.y][r.x - high] == ".", "and open floor at its foot")
	check(grid[ramps[0].y][ramps[0].x] == "/" and grid[ramps[1].y][ramps[1].x] == back and ramps[0].y == level and ramps[1].y == level, "a hump west of the roots, a ramp up and a ramp down")
	check(ramps[0].x > 8 and ramps[1].x < 12 and ramps[1].x - ramps[0].x <= 3, "between the door's landing and the stalk (tiles %d to %d)" % [ramps[0].x, ramps[1].x])
	check(grid[ramps[2].y][ramps[2].x] == "/" and ramps[2].y == level and ramps[2].x > 27, "east of the roots a ramp climbs to a bank (tile %d)" % ramps[2].x)
	check(grid[ramps[3].y][ramps[3].x] == "/" and ramps[3].y == level - 1 and ramps[3].x >= ramps[2].x + 4, "and a second climbs from the bank to the east wall's (tile %d)" % ramps[3].x)
	for x in range(ramps[2].x + 1, ramps[3].x):
		check(floor_of[x] == level - 1, "the bank stands a tile up at tile %d" % x)
	for x in range(ramps[3].x + 1, wide - 1):
		check(floor_of[x] == level - 2, "the east wall's bank stands two up at tile %d" % x)
	# The vault: highest over the crown, stepping down to both walls, lowest in the west.
	var steps_west := 0
	var steps_east := 0
	for x in range(1, wide - 2):
		if x < 12:
			check(top_of[x] >= top_of[x + 1], "the vault never rises toward the west wall (tile %d)" % x)
			steps_west += 1 if top_of[x] > top_of[x + 1] else 0
		elif x >= 27:
			check(top_of[x + 1] >= top_of[x], "nor toward the east wall (tile %d)" % x)
			steps_east += 1 if top_of[x + 1] > top_of[x] else 0
	check(steps_west >= 3 and steps_east >= 2, "it steps down three times to the west and twice to the east (%d and %d)" % [steps_west, steps_east])
	check(top_of[1] > top_of[wide - 2], "and hangs lowest in the west corner (%d rows against %d)" % [top_of[1], top_of[wide - 2]])
	# The east door, its shelf, and the air a jump to it needs.
	check(grid[8][wide - 1] == "2" and grid[11][wide - 1] == "2" and grid[12].substr(25, 14) == "--------------", "the east door and its shelf are where they were")
	for x in range(25, wide - 1):
		check(12 - top_of[x] >= 6, "six open rows over the shelf at tile %d" % x)
	# Nothing of the climb moved since pass 676: the shelves, the veins, the sign.
	var planks := 0
	var veins: Array[Vector2i] = []
	var hazards := 0
	for row in grid.size():
		planks += grid[row].count("-")
		hazards += grid[row].count("^") + grid[row].count("o")
		for x in wide:
			if grid[row][x] == "x":
				veins.append(Vector2i(x, row))
	# Pass 676 (12.153) replanned the shelves at varied widths and climbs; the veins keep theirs.
	check(planks == 133, "every shelf of the climb is as pass 676 planned it (%d plank tiles)" % planks)
	check(veins == [Vector2i(21, 12), Vector2i(32, 21), Vector2i(21, 30), Vector2i(4, 39), Vector2i(14, 48), Vector2i(32, 57)], "the six veins are where they were (%s)" % [veins])
	check(hazards == 0, "no hazard in the floor: the fight is the veins")
	for x in range(18, 22):
		check(top_of[x] == 4 and grid[7][x] == ".", "the core hangs in open air at tile %d" % x)
	# Done for real: with the core starved, a walk east from the door crosses
	# the hump, passes the roots and climbs both banks with no jump.
	GameState.new_game()
	GameState.set_flag("boss:everbloom_veins")
	var w := make_world({}, "evercrown/veins", cell_feet(3, level))
	await frames(12)
	var p := w.player
	var from_y := p.global_position.y
	var hp := p.hp
	check(p.is_on_floor(), "in from the west door, the hero stands on the old floor")
	var on_hump := from_y
	var past_roots := -1.0
	p.input.move_x = 1
	var steps := 0
	while p.global_position.x < 37 * Room.TILE and steps < 900:
		await frames(1)
		steps += 1
		if p.global_position.x < 12 * Room.TILE:
			on_hump = minf(on_hump, p.global_position.y)
		elif p.global_position.x > 19 * Room.TILE and past_roots < 0.0:
			past_roots = p.global_position.y
	p.input.move_x = 0
	await frames(10)
	check(p.global_position.x >= 37 * Room.TILE, "a walk east from the west door reaches the east wall with no jump (x %.0f after %d frames)" % [p.global_position.x, steps])
	check_near(from_y - on_hump, float(Room.TILE), 2.0, "it goes over the hump, a tile up")
	check_near(past_roots, from_y, 2.0, "passes the roots on the old floor")
	check_near(from_y - p.global_position.y, 2.0 * Room.TILE, 2.0, "and ends two tiles up, on the east wall's bank")
	check(p.is_on_floor() and p.hp == hp, "unhurt")
	var stalk := _stalk(w.room)
	check(stalk != null and w.room.is_solid_at(stalk.position + Vector2(BloomStalk.AXIS, 4)) and not w.room.is_solid_at(stalk.position + Vector2(BloomStalk.AXIS, -4)), "the stalk's roots still stand on the floor")
	check(stalk != null and w.room.is_solid_at(stalk.position + Vector2(BloomStalk.AXIS, -BloomStalk.HEIGHT - 4)) and not w.room.is_solid_at(stalk.position + Vector2(BloomStalk.AXIS, -BloomStalk.HEIGHT + 4)), "and its crown still meets the vault")
	w.queue_free()
	await frames(2)
	GameState.new_game()


## The pass 660 grade saw the Veins "in one purple": a wine backdrop, violet
## shelves and a violet stalk. The veins light the air of the shaft round the
## stalk in their own cool cyan (12.140): a column that turns the wine to the
## light's hue beside the stalk and leaves the walls' side of the shaft wine.
## It is the light in the channels, so it dims a step with each cut and is gone
## once the core is starved.
func test_the_veins_light_the_shaft_round_the_stalk() -> void:
	var palette := _palette()
	check(palette.has(VeinGlow.COLOR.to_html(false)), "the glow is a master palette tone (#%s)" % VeinGlow.COLOR.to_html(false))
	check(VeinGlow.COLOR == BloomStalk.LINE, "the light of a channel")
	var wine: Color = Backdrop.ZONE_HAZE["evercrown"]
	var lit := wine.lerp(VeinGlow.COLOR, VeinGlow.PEAK)
	var hue_gap := absf(lit.h - wine.h) * 360.0
	check(hue_gap >= 40.0 and hue_gap <= 320.0, "beside the stalk the wine turns to the light's hue (%.0f degrees off it)" % hue_gap)
	check(lit.get_luminance() > wine.get_luminance() * 1.4, "and is lighter: it is light, not fog (%.2f over %.2f)" % [lit.get_luminance(), wine.get_luminance()])
	check(lit.v < LightVein.SKY[5].v, "the veins stay the brightest things in the shaft")
	# The falloff: full round the axis, none at its reach, brighter toward the core, in clean steps.
	check(VeinGlow.strength(0, 900) == 1.0 or VeinGlow.strength(0, 900) >= 0.875, "full at the axis, high up")
	check(VeinGlow.strength(VeinGlow.REACH, 400) == 0.0 and VeinGlow.strength(-VeinGlow.REACH - 1, 400) == 0.0, "nothing at its reach")
	check(VeinGlow.strength(0, 0) < VeinGlow.strength(0, BloomStalk.HEIGHT), "brighter toward the core than at the floor")
	var last := 2.0
	var steps := {}
	for dx in range(0, VeinGlow.REACH + 1, 2):
		var s := VeinGlow.strength(dx, 500)
		check(s <= last, "it only fades going out (%d px)" % dx)
		last = s
		steps[s] = true
		check(is_equal_approx(s * VeinGlow.LEVELS, roundf(s * VeinGlow.LEVELS)), "in clean steps, no dither (%.3f)" % s)
	check(steps.size() >= 5, "a falloff, not a box (%d steps)" % steps.size())
	var tex := VeinGlow.texture()
	check(tex.get_width() == VeinGlow.REACH * 2 and tex.get_height() == BloomStalk.HEIGHT, "baked once, the stalk's height")
	# The shaft keeps its wine at the walls: the column is a band, not the room.
	var w := make_world({}, "evercrown/veins")
	await frames(2)
	var room: Room = w.room
	var stalk := _stalk(room)
	check(stalk != null and stalk.glow != null, "the stalk gives off its glow")
	if stalk == null or stalk.glow == null:
		w.queue_free()
		return
	var width := float(room.size_tiles.x * Room.TILE)
	var half_at := 0
	while VeinGlow.strength(half_at, 500) >= 0.5:
		half_at += 1
	check(half_at * 2 <= width / 3.0, "the glow is a column: at half strength or more over a third of the shaft at most (%d px of %d)" % [half_at * 2, int(width)])
	var wall := width * 0.5 - BloomStalk.AXIS - 4 * Room.TILE
	check(VeinGlow.strength(wall, 500) == 0.0 and VeinGlow.strength(-wall, 500) == 0.0, "and the four tiles off each wall stay wine")
	check(stalk.glow.z_index < -3 and not stalk.glow.z_as_relative, "behind the air's shade, the stalk, the tiles and every actor")
	check(is_equal_approx(stalk.glow.peak(), VeinGlow.PEAK), "every vein lit: the glow at full")
	var veins := stalk.veins()
	(veins[0] as LightVein).take_hit(1, Vector2.RIGHT)
	(veins[4] as LightVein).take_hit(1, Vector2.RIGHT)
	check(is_equal_approx(stalk.glow.peak(), VeinGlow.PEAK * 4.0 / 6.0), "two cut: two sixths of it gone (%.3f)" % stalk.glow.peak())
	w.queue_free()
	await frames(2)
	GameState.set_flag("boss:everbloom_veins")
	var after := Room.from_file("res://levels/evercrown/veins.room")
	arena.add_child(after)
	await frames(2)
	var dark := _stalk(after)
	check(dark != null and dark.glow != null and dark.glow.peak() == 0.0, "the core starved: the shaft is wine again")
	after.queue_free()
	GameState.new_game()
