extends TestSuite
## Skyrend's painted parts (pass 794, design bible 12.216; tools/art/skyrend_parts.py).

func _cell(tex: Texture2D, size: Vector2i, i: int) -> Image:
	var columns := tex.get_width() / size.x
	return tex.get_image().get_region(Rect2i(Vector2i(i % columns, i / columns) * size, size))

func _roc() -> Skyrend:
	var b := Skyrend.new()
	runner.add_child(b)
	b.process_mode = Node.PROCESS_MODE_DISABLED
	return b

## Every pose is painted in the master palette, solid or clear, modelled in many tones (the
## pass 793 grade: "smooth circles and sticks"), and whole: nothing runs off its cell.
func test_skyrends_parts_are_whole_and_on_the_palette() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/palette/master.json"))
	var known := {}
	for c: String in data["colors"]:
		known[c.trim_prefix("#")] = true
	var bodies := 0
	for p: String in Skyrend.POSES:
		bodies += int(Skyrend.POSES[p][1])
	var parts := {
		"body": [Skyrend.BODY, Vector2i(Skyrend.BODY_CELL), bodies],
		"wings": [Skyrend.WINGS, Vector2i(Skyrend.WING_CELL), Skyrend.WING_POSES * 2],
	}
	for part: String in parts:
		var tex: Texture2D = parts[part][0]
		var size: Vector2i = parts[part][1]
		var count: int = parts[part][2]
		check(tex.get_width() % size.x == 0 and tex.get_height() % size.y == 0 and (tex.get_width() / size.x) * (tex.get_height() / size.y) == count, "%s holds its %d cells (%s)" % [part, count, tex.get_size()])
		var stray := {}
		var soft := 0
		for i in count:
			var img := _cell(tex, size, i)
			var used := img.get_used_rect()
			check(used.has_area() and used.position.x > 0 and used.position.y > 0 and used.end.x < size.x and used.end.y < size.y, "%s %d is whole inside its cell (%s)" % [part, i, used])
			var bytes := img.get_data()
			var tones := {}
			for y in range(used.position.y, used.end.y):
				for x in range(used.position.x, used.end.x):
					var at := (y * size.x + x) * 4
					var alpha := bytes[at + 3]
					if alpha == 0:
						continue
					soft += 1 if alpha < 255 else 0
					tones[bytes[at] << 16 | bytes[at + 1] << 8 | bytes[at + 2]] = true
			for t: int in tones:
				if not known.has("%06x" % t):
					stray["%06x" % t] = true
			check(tones.size() >= 10, "%s %d is modelled, not filled (%d tones)" % [part, i, tones.size()])
		check(stray.is_empty(), "%s keeps to the palette (%s)" % [part, stray.keys()])
		check(soft == 0, "%s has hard edges (%d soft)" % [part, soft])

## Each wind-up is a shape of its own: both wings flung wide for the volley, folded over its
## bent back for the dive (pass 844); and the stoop and the fall are neither, nor the wingbeat it circles on.
func test_skyrends_moves_each_have_a_shape() -> void:
	var b := _roc()
	var shapes := {}
	for s: String in ["volley_tell", "dive_tell", "dive", "grounded"]:
		b.state = s
		shapes[s] = "%s %d" % [b.pose(), b.wing_cell(0.0, false)]
	check(shapes["volley_tell"] == "cry 9" and shapes["dive_tell"] == "aim 12", "the two tells differ (%s)" % [shapes])
	check(shapes["dive"] == "dive 10" and shapes["grounded"] == "down 11", "it stoops with its wings back and lies with them fallen (%s)" % [shapes])
	b.state = "circle"
	var seen := {}
	for k in 126:
		var i := b.wing_cell(k * 0.01, false)
		seen[i] = true
		check(i >= 0 and i < Skyrend.BEATS, "a beat keeps to its cells (%d)" % i)
	check(b.pose() == "fly" and seen.size() == Skyrend.BEATS, "circling, a beat goes through every cell (%d)" % seen.size())
	b.queue_free()
	await frames(1)

## The dive's tell is told by its outline (pass 844: "her wing arms are bead-like lobes", and her
## wings held high were only another beat): the wing folds back over it, so it stands under three
## quarters as tall as a wing held high, and a quarter wider at least. The far wing stands up ahead
## of it, with open sky between the two (pass 845: folded alike, the two bunched into one lump).
func test_the_stoops_tell_is_a_folded_wing() -> void:
	var size := Vector2i(Skyrend.WING_CELL)
	var high := _cell(Skyrend.WINGS, size, 0).get_used_rect().size
	for k in 2:
		var near := _cell(Skyrend.WINGS, size, Skyrend.WING_POISED + k)
		var fold := near.get_used_rect().size
		check(fold.y * 4 < high.y * 3 and fold.x * 4 > high.x * 5, "the near wing folds (%s beside %s)" % [fold, high])
		var far := _cell(Skyrend.WINGS, size, Skyrend.WING_POSES + Skyrend.WING_POISED + k)
		var ahead := far.get_used_rect().get_center().x - near.get_used_rect().get_center().x
		check(ahead > 60, "the far one stands ahead of it (%d px)" % ahead)
		# Over the back, a row crosses the near wing, then sky, then the far one.
		var open := 0
		for y in range(size.y):
			var last := -1
			var first := size.x
			for x in size.x:
				if near.get_pixel(x, y).a > 0.0:
					last = x
				if far.get_pixel(x, y).a > 0.0:
					first = mini(first, x)
			open += int(last >= 0 and first < size.x and first - last > 12)
		check(open >= 30, "with sky between them (%d rows)" % open)

## A wing is one mass in three values: a pale arm, blue coverts and dark blades. Past the wrist
## (120 art pixels from the shoulder) nothing is pale. (A pale bar crossed every feather, 4 to 17%
## of the blades, and striped the whole fan.)
func test_a_wing_is_one_mass() -> void:
	var size := Vector2i(Skyrend.WING_CELL)
	for i in Skyrend.WING_POSES * 2:
		var img := _cell(Skyrend.WINGS, size, i)
		var arm := 0
		var blades := 0
		var barred := 0
		for y in size.y:
			for x in size.x:
				var c := img.get_pixel(x, y)
				if c.a == 0.0:
					continue
				var pale := c.get_luminance() > 0.45 and c.s < 0.35
				if Vector2(x, y).distance_to(Skyrend.WING_AT) > 120.0:
					blades += 1
					barred += int(pale)
				elif pale:
					arm += 1
		check(blades > 1000 and barred * 100 < blades * 3, "no pale bar crosses the blades of wing %d (%d of %d)" % [i, barred, blades])
		check(i >= Skyrend.WING_POSES or arm > 1000, "and the arm of wing %d is the pale of it (%d)" % [i, arm])

## Struck down, it lies on the floor, not in it or over it.
func test_skyrend_lies_on_the_floor() -> void:
	var floor_at := 52.0 # half its body box's height, in art pixels
	var size := Vector2i(Skyrend.BODY_CELL)
	var p: Array = Skyrend.POSES["down"]
	for i in int(p[1]):
		var low := _cell(Skyrend.BODY, size, int(p[0]) + i).get_used_rect().end.y - Skyrend.BODY_AT.y
		check(absf(low - floor_at) <= 6.0, "its underside meets the floor (%.0f art px off)" % (low - floor_at))
	for far in 2:
		var at: Vector2 = p[2 + far]
		var cell := Skyrend.WING_FALLEN + far * Skyrend.WING_POSES
		var wing := _cell(Skyrend.WINGS, Vector2i(Skyrend.WING_CELL), cell).get_used_rect().end.y - Skyrend.WING_AT.y + at.y
		check(wing <= floor_at + 4.0, "and no wing goes through it (%.0f)" % wing)
