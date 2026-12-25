extends TestSuite
## The painted key doors, the sky gate and the throne hall's water-clock (pass 792,
## design bible 12.214). The pass 790 grade: "the Throne Hall's flat blue panel and
## the Deep Roots' plank door read as debug shapes".

const KINDS: Array[String] = ["copper", "silver", "gold", "thorn", "glass", "sky"]


func _image(sheet: String, anim: String) -> Image:
	var s := Sheet.get_sheet(sheet)
	return (s.tex as Texture2D).get_image().get_region(Rect2i(Sheet.region(sheet, anim, 0)))


func _door(kind: String) -> KeyDoor:
	var d := KeyDoor.new()
	d.kind = kind
	arena.add_child(d)
	return d


## How many colors a picture holds.
func _colors(img: Image) -> int:
	var seen := {}
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.5:
				seen[c.to_html(false)] = true
	return seen.size()


func test_every_locked_door_is_a_painting_that_fills_its_passage() -> void:
	for kind in KINDS:
		var d := _door(kind)
		var img := _image(d.sheet(), "shut")
		var used := img.get_used_rect()
		check(d.sheet() == "door_" + kind, "the %s door has its own picture" % kind)
		check(is_equal_approx(used.size.y / 2.0, KeyDoor.SIZE.y), "the %s door stands %.1f px, as tall as it blocks" % [kind, used.size.y / 2.0])
		check(used.size.x / 2.0 > KeyDoor.SIZE.x and used.size.x / 2.0 <= KeyDoor.SIZE.x + 12.0, "its frame stands past the part that blocks (%.1f px)" % (used.size.x / 2.0))
		check(_colors(img) > 20, "the %s door has material and wear (%d colors)" % [kind, _colors(img)])
		d.free()


func test_no_two_doors_share_a_mark() -> void:
	var seen := {}
	for kind in KINDS:
		var d := _door(kind)
		var img := _image(d.sheet(), "shut")
		var at := (d.mark_at() - Sheet.dest_rect(d.sheet()).position) * 2.0
		# The mark is what differs in light from the plate under it: its outline alone.
		var plate := img.get_pixelv(Vector2i(at + Vector2(-8, 1))).get_luminance() if kind != "sky" else 0.85
		var shape := ""
		for y in range(-7, 8):
			for x in range(-7, 8):
				shape += "#" if absf(img.get_pixelv(Vector2i(at) + Vector2i(x, y)).get_luminance() - plate) > 0.12 else "."
		check(shape.count("#") > 25, "the %s door's mark reads on its plate (%d px)" % [kind, shape.count("#")])
		check(not seen.has(shape), "the %s door's mark is its own" % kind)
		seen[shape] = kind
		d.free()


func test_the_clock_shows_its_water_to_the_line() -> void:
	var clock := WaterClock.new()
	arena.add_child(clock)
	var g := clock.glass()
	var cell := Sheet.dest_rect(WaterClock.SHEET)
	check(cell.encloses(g) and g.size.y > 50.0, "the glass lies inside the clock (%s in %s)" % [g, cell])
	check(is_equal_approx(clock.depth(), g.size.y), "full before the fight")
	clock.level = 0.5
	check(absf(clock.depth() - g.size.y * 0.5) <= 0.5, "half the water, half the glass (%.1f)" % clock.depth())
	clock.level = 0.0
	check(clock.depth() == 0.0, "and none once it is empty")
	clock.free()
	# The two pictures differ in the glass and nowhere else.
	var empty := _image(WaterClock.SHEET, "empty")
	var full := _image(WaterClock.SHEET, "full")
	var inside := Rect2i((g.position - cell.position) * 2.0, g.size * 2.0)
	var wet := 0
	var stray := 0
	for y in empty.get_height():
		for x in empty.get_width():
			# (The importer tints clear pixels beside a drawn one, so only drawn ones count.)
			if maxf(empty.get_pixel(x, y).a, full.get_pixel(x, y).a) < 0.5 or empty.get_pixel(x, y).is_equal_approx(full.get_pixel(x, y)):
				continue
			if inside.has_point(Vector2i(x, y)):
				wet += 1
			else:
				stray += 1
	check(stray == 0, "no water outside the glass (%d px)" % stray)
	check(wet > inside.get_area() * 0.8, "the full glass is full (%d of %d px)" % [wet, inside.get_area()])
	check(_colors(empty) > 30, "the clock is painted bronze and glass (%d colors)" % _colors(empty))
