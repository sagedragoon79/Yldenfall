extends TestSuite
## Snapcrown's painted parts (pass 788, design bible 12.210; tools/art/snapcrown_parts.py).

const ROSE := ["3a1030", "6e1c48", "a8326a", "d0508a", "ec84a8", "f8bcc4"]

func _cells() -> Dictionary:
	var head := Vector2i.ONE * Snapcrown.HEAD_CELL
	return {
		"jaws": [Snapcrown.JAWS, head, Snapcrown.JAW_STAGES],
		"petals": [Snapcrown.PETALS, head, Snapcrown.PETAL_FRAMES * 2],
		"leaf": [Snapcrown.LEAF, Vector2i(Snapcrown.LEAF_CELL), Snapcrown.LEAF_FRAMES],
		"crown": [Snapcrown.CROWN, Vector2i(Snapcrown.CROWN_CELL), 1],
		"bud": [Snapcrown.BUD, Vector2i.ONE * Snapcrown.BUD_CELL, 10],
	}

func _cell(tex: Texture2D, size: Vector2i, i: int) -> Image:
	var columns := tex.get_width() / size.x
	return tex.get_image().get_region(Rect2i(Vector2i(i % columns, i / columns) * size, size))

## Every part is painted in the master palette and the petals' six colors, solid or clear,
## fills the cells the game cuts, and is whole: nothing runs off the side or top of its cell.
func test_snapcrowns_parts_are_whole_and_on_the_palette() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/palette/master.json"))
	var known := {}
	for c: String in data["colors"] + ROSE:
		known[c.trim_prefix("#")] = true
	var parts := _cells()
	for part: String in parts:
		var tex: Texture2D = parts[part][0]
		var size: Vector2i = parts[part][1]
		var count: int = parts[part][2]
		check(tex.get_width() % size.x == 0 and tex.get_height() % size.y == 0 and (tex.get_width() / size.x) * (tex.get_height() / size.y) >= count, "%s holds its %d cells (%s)" % [part, count, tex.get_size()])
		var stray := {}
		var soft := 0
		var cut := 0
		for i in count:
			var img := _cell(tex, size, i)
			var tones := {}
			for y in size.y:
				for x in size.x:
					var c := img.get_pixel(x, y)
					if c.a == 0.0:
						continue
					soft += 1 if c.a < 1.0 else 0
					tones[c.to_html(false)] = true
					cut += 1 if x == 0 or y == 0 or x == size.x - 1 else 0
			for t: String in tones:
				if not known.has(t):
					stray[t] = true
			# The pass 785 grade: "flat fills". A painted part runs through a whole ramp's six
			# steps (the crown, all wood and moss, shows no less).
			check(tones.size() >= 6, "%s %d is modelled, not filled (%d tones)" % [part, i, tones.size()])
		check(stray.is_empty(), "%s keeps to the palette (%s)" % [part, stray.keys()])
		check(soft == 0 and cut == 0, "%s has hard edges and runs off no cell (%d soft, %d cut)" % [part, soft, cut])

## The jaws part a step at a time, and the fight shows the stage it is in: shut-lipped at
## rest, wide while they hang open.
func test_snapcrowns_jaws_open_by_stages() -> void:
	var throat := {}
	for c: String in ["1f0a11", "501623", "861d25", "c02a20"]:
		throat[c] = true
	var seen: Array[int] = []
	for i in Snapcrown.JAW_STAGES:
		var img := _cell(Snapcrown.JAWS, Vector2i.ONE * Snapcrown.HEAD_CELL, i)
		var n := 0
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				n += 1 if c.a > 0.0 and throat.has(c.to_html(false)) else 0
		seen.append(n)
	check(seen[-1] > 800 and seen[-1] > seen[4] and seen[4] > seen[0], "the maw shows more as they part (%s)" % [seen])
	var b := Snapcrown.new()
	runner.add_child(b)
	b.process_mode = Node.PROCESS_MODE_DISABLED
	var stages := []
	for o: float in [0.0, 0.1, 0.5, 1.0, 1.2]:
		b.open = o
		stages.append(b.jaw_stage())
	check(stages == [0, 1, 4, 8, 8], "the stage follows how far they are open (%s)" % [stages])
	b.queue_free()
	await frames(1)

## Hanging open on the leaf, the petals under the head stop at the leaf's surface; over a
## gap torn in it, and with the head up, they show whole.
func test_snapcrowns_petals_stay_above_the_leaf() -> void:
	var b := Snapcrown.new()
	runner.add_child(b)
	b.process_mode = Node.PROCESS_MODE_DISABLED
	b.global_position = Vector2(480, 320)
	var low := Vector2(80, -22)
	var bottom := low.y + (b.petal_height(low) - Snapcrown.HEAD_CELL * 0.5) * Snapcrown.ART
	check(bottom >= 0.0 and bottom <= 2.0, "they end at the leaf (%.1f px under its top)" % bottom)
	check(b.petal_height(Vector2(16, -96)) == Snapcrown.HEAD_CELL, "with the head up they are whole")
	var col := int((480 + 80) / Room.TILE)
	b.gaps.append(Vector2i(col - 2, col + 1))
	check(b.petal_height(low) == Snapcrown.HEAD_CELL, "and over a torn gap")
	b.queue_free()
	await frames(1)


## The vine parts from the grass (pass 800, 12.222): what strikes is the far side of green, and
## its runner lies on a dark bed that ends where the lash does.
func test_the_vine_is_not_one_more_stem_in_the_grass() -> void:
	for i in range(1, Snapcrown.VINE_RAMP.size()):
		var c := Snapcrown.VINE_RAMP[i]
		var gap := absf(fposmod(c.h - Snapcrown.STEM_RAMP[3].h + 0.5, 1.0) - 0.5) * 360.0
		check(gap > 90.0, "step %d is no green (%.0f degrees)" % [i, gap])
		check(c.get_luminance() > Snapcrown.VINE_RAMP[i - 1].get_luminance(), "step %d is lighter than the last" % i)
	var k := Snapcrown.new()
	for dir: int in [-1, 1]:
		k._whip_dir = dir
		k._whip_flat = 200.0
		k._whip_rise = 0.0
		k._whip_top = 0.0
		k._whip_len = 200.0
		var flat := k.bed_rects(200.0, 9.0)
		check(flat.size() == 1 and is_equal_approx(flat[0].size.x, 200.0) and is_equal_approx(flat[0].end.y, 0.0), "along the leaf: one run on its surface (%s)" % [flat])
		check(is_equal_approx(flat[0].end.x if dir > 0 else -flat[0].position.x, 212.0), "out to the bud")
		check(is_equal_approx(k.bed_rects(80.0, 9.0)[0].size.x, 80.0), "no farther than the runner has crept")
		k._whip_rise = 60.0
		k._whip_top = 70.0
		k._whip_len = 330.0
		var climb := k.bed_rects(330.0, 9.0)
		check(climb.size() == 3, "and up a ledge: three runs (%d)" % climb.size())
		if climb.size() == 3:
			check(is_equal_approx(climb[1].size.x, 9.0) and absf(climb[1].size.y - 60.0) < 0.1, "the face (%s)" % climb[1])
			check(absf(climb[2].size.x - 70.0) < 0.1 and is_equal_approx(climb[2].end.y, -60.0), "and the top (%s)" % climb[2])
	k.free()
