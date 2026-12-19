extends TestSuite
## The Everbloom's core (pass 753, bible 12.37, as the veins in pass 545): the core
## was two smooth `draw_circle`s and seven flat polygons in eight colours of its own,
## where the shaft around it is painted in whole world pixels on master palette ramps.
## The pass 738 grade called it "a horned box with a straight-line beam". It is painted
## now: seven faceted petals of black stillglass, a fleshy bulb lit as a ball from the
## upper left, and a crystal lens set in a socket, with the pupil, the heartbeat and
## the light gathering for a beam stepped over the baked body.


func _palette() -> Dictionary:
	var palette := {}
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/palette/master.json"))
	for c: String in data.colors:
		palette[c.trim_prefix("#").to_lower()] = true
	return palette


func _tones() -> Dictionary:
	var tones := {}
	for tone: Color in EvilCore.TONES:
		tones[tone.to_html(false)] = true
	return tones


## Every tone the core uses is a master palette value.
func test_core_tones_are_master_palette() -> void:
	var palette := _palette()
	for tone: Color in EvilCore.TONES:
		check(palette.has(tone.to_html(false)), "#%s is a master palette tone" % tone.to_html(false))
	check(EvilCore.TONES.size() <= 20, "and it keeps to a handful of them (%d)" % EvilCore.TONES.size())


## The baked body is pixel art: every pixel clear or one of its own opaque tones,
## with the outline closing every shape.
func test_core_image_is_closed_pixel_art() -> void:
	var tones := _tones()
	var img := EvilCore.build_image()
	var stray := 0
	var open := 0
	var filled := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a == 0.0:
				continue
			filled += 1
			if c.a < 1.0 or not tones.has(c.to_html(false)):
				stray += 1
			if c.to_html(false) == EvilCore.OUTLINE.to_html(false):
				continue
			for d: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var e := Vector2i(x, y) + d
				if e.x < 0 or e.y < 0 or e.x >= img.get_width() or e.y >= img.get_height() or img.get_pixelv(e).a == 0.0:
					open += 1
	check(filled > 2000, "the core is drawn (%d px)" % filled)
	check(stray == 0, "no blended or off-palette pixels (%d)" % stray)
	check(open == 0, "the outline closes every shape (%d gaps)" % open)
	check(img.get_width() == EvilCore.IMG.size.x and img.get_height() == EvilCore.IMG.size.y, "it fills its own rectangle")


## The bulb is lit as a ball, not as a fan of wedges out of its centre: two cells
## the same way out from the middle on the same ray are not forced to one tone, and
## the lit shoulder is lighter than the shaded one. The hottest tone is specular
## only: a handful of pixels, not a cap.
func test_core_bulb_is_lit_as_a_ball() -> void:
	var lit := EvilCore.bulb_tone(Vector2(-11, -14))
	var shade := EvilCore.bulb_tone(Vector2(11, 14))
	check(lit > shade, "the upper left shoulder is lit and the lower right shaded (%d, %d)" % [lit, shade])
	var near := EvilCore.bulb_tone(Vector2(2, 3))
	var far := EvilCore.bulb_tone(Vector2(10, 15))
	check(near > far, "and the tone turns along a ray out of the middle, as a ball does (%d near the middle, %d out at the rim)" % [near, far])
	var seen := {}
	var hottest := 0
	for y in range(-22, 23):
		for x in range(-22, 23):
			var q := Vector2(x + 0.5, y + 0.5)
			if q.length() > 22.0:
				continue
			var t := EvilCore.bulb_tone(q)
			seen[t] = int(seen.get(t, 0)) + 1
			if t == EvilCore.FLESH_TONES.size() - 1:
				hottest += 1
	check(seen.size() >= 4, "the bulb carries at least four tones of its ramp (%d)" % seen.size())
	var area := 0
	for t: int in seen:
		area += int(seen[t])
	check(hottest > 0 and hottest < area / 20, "and its hottest is a specular, not a cap (%d of %d px)" % [hottest, area])


## The petals are black glass: most of each stays in the deep end of its ramp, and
## the ridge and the lit edge catch the light, brightest out at the tip.
func test_core_petals_are_faceted_black_glass() -> void:
	var ps := EvilCore.petals()
	check(ps.size() == 7, "seven petals splay from the vault (%d)" % ps.size())
	var deep := 0
	var all := 0
	for petal: Array in ps:
		var poly: PackedVector2Array = petal[0]
		var base: Vector2 = petal[1]
		var tip: Vector2 = petal[2]
		check(tip.length() > base.length() + 10.0, "a petal reaches past the bulb (%.0f from %.0f)" % [tip.length(), base.length()])
		for y in range(EvilCore.IMG.position.y, EvilCore.IMG.end.y):
			for x in range(EvilCore.IMG.position.x, EvilCore.IMG.end.x):
				var q := Vector2(x + 0.5, y + 0.5)
				if not EvilCore._inside(poly, q):
					continue
				all += 1
				if EvilCore.petal_tone(petal, q) == 0:
					deep += 1
		var ridge_tip := EvilCore.petal_tone(petal, base.lerp(tip, 0.95))
		var ridge_root := EvilCore.petal_tone(petal, base.lerp(tip, 0.2))
		check(ridge_tip > ridge_root, "its ridge brightens toward the tip (%d from %d)" % [ridge_tip, ridge_root])
	check(all > 400, "the petals are drawn (%d px)" % all)
	check(float(deep) / all > 0.4, "and most of the glass stays black (%.2f)" % (float(deep) / all))


## The living light is drawn over the baked body in the body's own tones: the pupil
## goes where it looks, the heartbeat runs out over the bulb and dies at its rim, and
## the light gathering for a beam only ever rings the pupil.
func test_core_light_is_stepped_over_the_body() -> void:
	var tones := _tones()
	var stray := 0
	for p: Array in EvilCore.pupil_cells(Vector2.DOWN):
		if not tones.has((p[1] as Color).to_html(false)):
			stray += 1
	var down: Array = EvilCore.pupil_cells(Vector2.DOWN)
	var up: Array = EvilCore.pupil_cells(Vector2.UP)
	var dy := 0.0
	for p: Array in down:
		dy += (p[0] as Vector2i).y
	var uy := 0.0
	for p: Array in up:
		uy += (p[0] as Vector2i).y
	check(dy / down.size() > uy / up.size() + 4.0, "the pupil follows the eye (%.1f looking down, %.1f up)" % [dy / down.size(), uy / up.size()])
	var rings: Array[float] = []
	for step in 14:
		var beat := EvilCore.beat_cells(step)
		var far := 0.0
		for p: Array in beat:
			var c: Vector2i = p[0]
			far = maxf(far, Vector2(c).length())
			if not tones.has((p[1] as Color).to_html(false)):
				stray += 1
			check(Vector2(c).length() <= 23.0, "the heartbeat keeps to the bulb")
			check((Vector2(c) - Vector2(EvilCore.EYE)).length() > float(EvilCore.LENS_R), "and runs in the flesh, not across the lens")
		if not beat.is_empty():
			rings.append(far)
	check(rings.size() >= 8, "the heartbeat runs on most steps (%d of 14)" % rings.size())
	var growing := 0
	for i in range(1, rings.size()):
		if rings[i] > rings[i - 1]:
			growing += 1
	check(growing >= rings.size() - 2, "and runs outward (%d of %d steps)" % [growing, rings.size() - 1])
	for step in 6:
		for p: Array in EvilCore.gather_cells(step, Vector2.DOWN):
			if not tones.has((p[1] as Color).to_html(false)):
				stray += 1
			var d: Vector2i = (p[0] as Vector2i) - EvilCore.EYE - Vector2i(0, 4)
			check(Vector2(d).length() >= 2.0, "the gathering light rings the pupil and never fills it")
	check(stray == 0, "every tone of the living light is one of the core's own (%d stray)" % stray)
