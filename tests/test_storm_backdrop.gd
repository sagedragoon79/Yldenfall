extends TestSuite
## Carillon's storm stands behind the fight (design bible 12.71, pass 584). The
## independent grade (pass 580) read the Spires fight frame as noisy: a screen of
## white rain over the figures, and three white bolts baked into the far sky that
## never went out. The rain is now thin enough to be weather, and the far layer
## holds nothing as bright as a foe's accent or a tell.

const FAR := "res://assets/bg/spires_far.png"
## The brightest a pixel of the far layer may be (the bolts were 0.94), and the
## most the whole layer may average (it was 0.215). The average was held under 0.15 until the
## storm broke along the horizon (12.268, pass 845); over the break it is held under that still.
const BRIGHTEST := 0.75
const MEAN := 0.25
const STORM_MEAN := 0.15


func test_the_rain_is_thin_enough_to_see_the_fight_through() -> void:
	check(SheetRain.MAX_ALPHA <= 0.5, "no rain layer may cover half of what is behind it (%.2f)" % SheetRain.MAX_ALPHA)
	var far: Array = SheetRain.LAYERS[0]
	var near: Array = SheetRain.LAYERS[1]
	for layer: Array in SheetRain.LAYERS:
		var a: float = layer[3]
		check(a > 0.15 and a <= SheetRain.MAX_ALPHA, "a layer at %.2f still shows and stays under %.2f" % [a, SheetRain.MAX_ALPHA])
	check(float(far[3]) < float(near[3]), "the far layer is the fainter one (%.2f under %.2f)" % [far[3], near[3]])
	# What the layers cover together, at the storm's height.
	var both := 1.0 - (1.0 - float(far[3])) * (1.0 - float(near[3]))
	check(both < 0.65, "where two drops cross they cover %.2f of a figure, under 0.65" % both)


func test_the_rain_comes_in_gusts_and_sheets() -> void:
	# Design bible 12.177 (pass 700): the pass 695 grade read the rain as uniform.
	var lo := INF
	var hi := -INF
	for i in 200:
		var g := SheetRain.gust(SheetRain.GUST_PERIOD * i / 200.0)
		lo = minf(lo, g)
		hi = maxf(hi, g)
	check(lo < 0.05 and hi > 0.8, "a gust rises from calm to its height and falls again (%.2f to %.2f)" % [lo, hi])
	var calm := INF
	var gusting := INF
	var thick := -INF
	for x in range(0, 640, 4):
		calm = minf(calm, SheetRain.sheet(float(x), 0.0, 0.0))
		gusting = minf(gusting, SheetRain.sheet(float(x), 0.0, 1.0))
		thick = maxf(thick, SheetRain.sheet(float(x), 0.0, 0.0))
	check(calm < SheetRain.SHEET_FLOOR + 0.1 and thick > 0.9, "across one screen the rain falls in heavier and lighter curtains (%.2f to %.2f)" % [calm, thick])
	check(gusting > calm + 0.3, "and a gust fills it in between them (%.2f from %.2f)" % [gusting, calm])
	check(thick <= 1.0, "no curtain is stronger than its layer, so MAX_ALPHA holds")
	check(absf(SheetRain.sheet(100.0, 0.0, 0.0) - SheetRain.sheet(100.0, 60.0, 0.0)) > 0.1, "the curtains travel")
	var rain := SheetRain.new()
	arena.add_child(rain)
	rain.set_active(true)
	await frames(30)
	var seen := 0.0
	rain._t = SheetRain.GUST_PERIOD * 0.75
	rain._process(1.0)
	var calm_slide: float = rain._slip[1]
	rain._t = SheetRain.GUST_PERIOD * 0.25 - 1.0
	rain._process(1.0)
	seen = rain._slip[1] - calm_slide
	check(seen > float(SheetRain.LAYERS[1][4]) * 2.0, "in a gust the rain drives harder (%.1f px in a second, %.1f in the calm)" % [seen, float(SheetRain.LAYERS[1][4])])
	rain.set_active(false)


func _row_mean(img: Image, from: int, to: int) -> float:
	var sum := 0.0
	for y in range(from, to):
		for x in img.get_width():
			sum += img.get_pixel(x, y).get_luminance()
	return sum / float(img.get_width() * (to - from))


## Pass 845 (12.268): a stroke flares the break behind the spires, in the same beat as it rims the
## wet stone. Only the far sky takes it, and the flashes option and the Sky Spring quiet it.
func test_a_far_bolt_lights_the_storm_and_nothing_nearer() -> void:
	var rain := RainLanding.new()
	arena.add_child(rain)
	var b := Backdrop.new()
	arena.add_child(b)
	b.set_zone("spires")
	rain._t = RainLanding.stroke_start(2) + 0.03
	b._flare()
	check(b.flash > 0.9 and is_equal_approx(b.flash, rain.light()), "the sky flares in the stroke's own beat (%.2f)" % b.flash)
	var shader := func(layer: String) -> ShaderMaterial:
		return ((b._layers[layer] as Parallax2D).get_child(0) as Sprite2D).material as ShaderMaterial
	check(is_equal_approx(float(shader.call("far").get_shader_parameter("flash")), b.flash), "the far layer is given it")
	for nearer: String in ["ridge", "mid"]:
		check(shader.call(nearer).get_shader_parameter("flash") == null, "%s stands dark before it" % nearer)
	var bearer := BridgeBearer.new()
	arena.add_child(bearer)
	check(bearer.light() > BridgeBearer.REST + 0.5, "the Bearer's edges take it too (%.2f)" % bearer.light())
	Feel.flash_scale = 0.0
	b._flare()
	check(b.flash == 0.0, "with flashes off, none")
	check(is_equal_approx(bearer.light(), BridgeBearer.REST), "and the Bearer has the break's light alone")
	Feel.flash_scale = 1.0
	rain._t = RainLanding.stroke_start(2) + 1.0
	b._flare()
	check(b.flash == 0.0 and float(shader.call("far").get_shader_parameter("flash")) == 0.0, "the stroke goes out")
	for n: Node in [bearer, b, rain]:
		n.queue_free()
	await frames(1)


func test_the_far_sky_holds_no_bright_bolt() -> void:
	var img := (load(FAR) as Texture2D).get_image()
	var top := 0.0
	var sum := 0.0
	var bright := 0
	for y in img.get_height():
		for x in img.get_width():
			var l := img.get_pixel(x, y).get_luminance()
			top = maxf(top, l)
			sum += l
			if l > 0.72:
				bright += 1
	var mean := sum / float(img.get_width() * img.get_height())
	check(top < BRIGHTEST, "the brightest pixel of the far sky is %.2f, under %.2f" % [top, BRIGHTEST])
	check(mean < MEAN, "the far sky averages %.3f, under %.2f" % [mean, MEAN])
	var over := _row_mean(img, 0, 240)
	var at := _row_mean(img, 420, 490)
	check(over < STORM_MEAN, "the storm over the break averages %.3f, under %.2f" % [over, STORM_MEAN])
	check(at > over * 2.5, "and the break stands open under it (%.3f)" % at)
	check(bright < 400, "%d pixels of the far sky outshine the break (a few motes; a bolt is thousands)" % bright)
