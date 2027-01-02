extends TestSuite
## The Everbloom's core is the eye Sean picked (pass 876, bible 12.301): painted parts that lie in
## register, lids that say when its beam comes, and light that runs in to the eye as it aims.

const PARTS: Array[Texture2D] = [EvilCore.BODY_ART, EvilCore.LIGHT_ART, EvilCore.LIDS_ART, EvilCore.BALL_ART]


## A core outside any arena, held still, with no clock of its own but what the test gives it.
func _core() -> EvilCore:
	var room := make_room(grid_rows(30, 12))
	var c := EvilCore.new()
	room.add_child(c)
	c.global_position = Vector2(240, 60)
	c.set_physics_process(false)
	c.state = "watch"
	return c


func _beam(c: EvilCore) -> CoreBeam:
	var b := CoreBeam.new()
	b.direction = Vector2(0.6, 0.8)
	b.tell = 0.6
	c.get_parent().add_child(b)
	b.global_position = c.eye()
	b.set_physics_process(false)
	return b


func _shown(tex: Texture2D, i: int, columns: int) -> Image:
	return tex.get_image().get_region(Rect2i(EvilCore.cell(i, columns)))


func test_core_parts_are_master_palette_pixels() -> void:
	var palette := {}
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/palette/master.json"))
	for c: String in data.colors:
		palette[Color(c).to_rgba32()] = true
	for tone: Color in EvilCore.LENS:
		check(palette.has(tone.to_rgba32()), "#%s of the lens is a master palette tone" % tone.to_html(false))
	for tex in PARTS:
		var img := tex.get_image()
		img.convert(Image.FORMAT_RGBA8)
		var px := img.get_data().to_int32_array()
		var seen := {}
		for v in px:
			seen[v] = true
		var stray := 0
		for v: int in seen:
			var c := Color8(v & 255, (v >> 8) & 255, (v >> 16) & 255, (v >> 24) & 255)
			if c.a8 != 0 and not palette.has(c.to_rgba32()):
				stray += 1
		check(stray == 0, "%s holds no blended or off-palette pixel (%d of %d tones)" % [tex.resource_path.get_file(), stray, seen.size()])


## The parts close on one another: whichever way the ball turns, the gap between the lids is all ball,
## and nothing of it shows outside them.
func test_core_ball_fills_the_lids_wherever_it_looks() -> void:
	var gaps := {}
	for lid: EvilCore.Lid in [EvilCore.Lid.HALF, EvilCore.Lid.OPEN, EvilCore.Lid.WIDE, EvilCore.Lid.SLACK]:
		var lids := _shown(EvilCore.LIDS_ART, lid, 5)
		var around := _shown(EvilCore.BODY_ART, 0, 4)
		var ball := EvilCore.BALL_ART.get_image().get_region(Rect2i(EvilCore.cell(0, 4, Vector2i(EvilCore.BALL, EvilCore.BALL))))
		for look: Vector2 in [Vector2.ZERO, Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN, Vector2.UP, Vector2(0.7, 0.7), Vector2(-0.7, 0.7)]:
			var at := Vector2i((EvilCore.PUPIL_AT + EvilCore.turned(look, lid)) * EvilCore.DENSITY) - Vector2i.ONE * EvilCore.BALL / 2
			var bare := 0
			var gap := 0
			for y in range(40, 190):
				for x in range(70, 250):
					var open := lids.get_pixel(x, y).a == 0.0 and around.get_pixel(x, y).a == 0.0
					var q := Vector2i(x, y) - at
					var on := Rect2i(0, 0, EvilCore.BALL, EvilCore.BALL).has_point(q) and ball.get_pixelv(q).a > 0.0
					# The lids' oval is where the gap lies; past the frill is open air.
					var inside := Vector2((x - 160) / 72.0, (y - 113) / 62.0).length() < 1.0
					if open and inside:
						gap += 1
						bare += 0 if on else 1
					elif open and on:
						bare += 1
			check(bare == 0, "lids %d, looking %s: no gap and no spill (%d px)" % [lid, look, bare])
			gaps[lid] = gap
	check(gaps[EvilCore.Lid.HALF] * 2 < gaps[EvilCore.Lid.OPEN] and gaps[EvilCore.Lid.OPEN] < gaps[EvilCore.Lid.WIDE], "half shut, open and wide are three sizes of eye (%s)" % [gaps])
	var shut := _shown(EvilCore.LIDS_ART, EvilCore.Lid.SHUT, 5)
	check(shut.get_pixel(160, 114).a == 1.0 and shut.get_pixel(160, 90).a == 1.0, "and shut shows no crystal")


## Its beam leaves the painted pupil.
func test_the_beam_leaves_the_painted_pupil() -> void:
	var c := _core()
	var pupil := c.global_position + EvilCore.AT + EvilCore.PUPIL_AT
	check(pupil.distance_to(c.eye()) < 1.0, "the pupil lies at the eye (%s, %s)" % [pupil, c.eye()])
	check(EvilCore.turned(Vector2.LEFT, EvilCore.Lid.OPEN).length() < CoreBeam.WIDTH, "and never turns out from under its own lance")
	check(EvilCore.BODY_Z < -2, "and its vessels run behind the stalk's limbs")


## The eye is a tell: narrowed for the whole of it, wide as the lance burns, and no blink or flinch
## comes between.
func test_the_lids_tell_the_beam() -> void:
	var c := _core()
	await frames(1)
	var b := _beam(c)
	for k: float in [0.0, 0.3, 0.6, 0.99]:
		b._t = b.tell * k
		for step in EvilCore.BLINK_EVERY:
			c.clock = (step + 0.5) / EvilCore.STEP_FPS
			c._flinch = EvilCore.FLINCH if step % 2 else 0.0
			if c.lids(c.aim()) != EvilCore.Lid.HALF:
				check(false, "the lids are narrowed at %.2f of the tell, step %d" % [k, step])
				return
	check(EvilCore.ball_for(EvilCore.Lid.HALF, 0.5) == EvilCore.Ball.THREAD, "its pupil is a thread as it aims")
	b._t = b.tell + 0.05
	check(c.aim() == 2.0 and c.lids(c.aim()) == EvilCore.Lid.WIDE, "and it is flung wide as the lance burns")
	b.queue_free()
	await frames(2)
	c._flinch = 0.0
	var shut := 0
	for step in EvilCore.BLINK_EVERY:
		c.clock = (step + 0.5) / EvilCore.STEP_FPS
		if c.lids(c.aim()) != EvilCore.Lid.OPEN:
			shut += 1
	check(shut == EvilCore.BLINK.size(), "at rest it is open, and blinks (%d of %d steps)" % [shut, EvilCore.BLINK_EVERY])
	c._flinch = EvilCore.FLINCH
	check(c.lids(c.aim()) == EvilCore.Lid.SHUT, "a cut vein makes it flinch")


## The vessels' light is its health and its charge: dimmer with each vein cut, and drawn in to the eye
## ring by ring as it aims, all of it burning before the lance does.
func test_the_vessels_light_runs_in_as_it_aims() -> void:
	for i in EvilCore.RINGS:
		check(EvilCore.ring_light(i, 1.0, -1.0, 9) > EvilCore.ring_light(i, 0.2, -1.0, 9) + 0.2, "ring %d dims as its veins are cut" % i)
		check(EvilCore.ring_light(i, 0.2, 0.75, 0) == EvilCore.LIGHT_FULL, "ring %d burns by the last quarter of the tell" % i)
	for k: float in [0.0, 0.3, 0.6]:
		var lit := range(EvilCore.RINGS).filter(func(i: int) -> bool: return EvilCore.ring_light(i, 1.0, k, 0) == EvilCore.LIGHT_FULL)
		check(lit == range(int(k * EvilCore.RINGS) + 1), "at %.1f of it the light has come in to ring %d (%s)" % [k, int(k * EvilCore.RINGS), lit])
	# The rings are what they say: each picture lies nearer the eye than the one before.
	var last := INF
	for i in EvilCore.RINGS:
		var img := _shown(EvilCore.LIGHT_ART, i, 4)
		var far := 0.0
		var n := 0
		for y in range(0, EvilCore.CELL.y):
			for x in range(0, EvilCore.CELL.x):
				if img.get_pixel(x, y).a > 0.0:
					far += Vector2(x - 160, y - 114).length()
					n += 1
		check(n > 20 and far / maxi(n, 1) < last, "ring %d has light, and lies nearer the eye (%d px at %.0f)" % [i, n, far / maxi(n, 1)])
		last = far / maxi(n, 1)


## The Stillstone holds the eye with its beams, and a starved eye is dark.
func test_the_stillstone_holds_the_eye_and_starving_darkens_it() -> void:
	var c := _core()
	c.set_physics_process(true)
	await frames(4)
	var ran := c.clock
	check(ran > 0.0, "it runs on its own clock")
	TimeStop.start()
	await frames(6)
	check(is_equal_approx(c.clock, ran) or c.clock - ran < 0.02, "the Stillstone holds it (%.3f, %.3f)" % [ran, c.clock])
	TimeStop.reset()
	c.state = "dying"
	c.state_time = EvilCore.DYING_TIME * 0.6
	var lid := c.lids(-1.0)
	check(lid == EvilCore.Lid.SLACK and EvilCore.ball_for(lid, -1.0) == EvilCore.Ball.DEAD, "starved, its lids hang and its crystal is out")
	var dead := EvilCore.BALL_ART.get_image().get_region(Rect2i(EvilCore.cell(EvilCore.Ball.DEAD, 4, Vector2i(EvilCore.BALL, EvilCore.BALL))))
	var live := EvilCore.BALL_ART.get_image().get_region(Rect2i(EvilCore.cell(EvilCore.Ball.REST, 4, Vector2i(EvilCore.BALL, EvilCore.BALL))))
	var at := Vector2i(EvilCore.BALL / 2 + 20, EvilCore.BALL / 2)
	check(FoeLight.luma(dead.get_pixelv(at)) < FoeLight.luma(live.get_pixelv(at)) * 0.65, "and far darker than a fed one")


## The air a tell will burn is darkened behind the hero, to the tell's own threads and no wider (pass 878,
## bible 12.303), and the same strip tells it where they are.
func test_a_beams_tell_darkens_what_is_behind_the_hero() -> void:
	var c := _core()
	var b := _beam(c)
	b._measured = true
	b._t = b.tell * 0.5
	b._tell_light(b._shade)
	var mat := b._shade.material as ShaderMaterial
	var light := b._light.material as ShaderMaterial
	check(mat != light and float(mat.get_shader_parameter("dark")) == 1.0 and float(light.get_shader_parameter("dark")) == 0.0, "one strip is dark and the other is light")
	check(is_equal_approx(mat.get_shader_parameter("edge"), b.edge(b._t)), "as wide as its threads stand")
	var p := make_player(c.get_parent(), Vector2i(4, 8))
	await frames(1)
	check(not b._shade.z_as_relative and b._shade.z_index < p.z_index and b._shade.z_index > EvilCore.BODY_Z, "over the room, under the hero")
	var src := FileAccess.get_file_as_string("res://shaders/core_beam.gdshader")
	check(src.contains("float wide = telling ? edge : reach;"), "and never past what the tell says")


## A still must say whether a beam is coming or burning (pass 879, bible 12.304): the tell is gold, a
## line, and behind the hero; the lance is filled, in the lens's blue, and in front of him.
func test_a_beams_tell_is_gold_behind_him_and_its_lance_is_light_before_him() -> void:
	var c := _core()
	var p := make_player(c.get_parent(), Vector2i(4, 8))
	await frames(1)
	var b := _beam(c)
	b._measured = true
	b._t = b.tell * 0.5
	b._stand()
	b._tell_light()
	var mat := b._light.material as ShaderMaterial
	check(mat.get_shader_parameter("gold_waiting") == TellMark.GOLD_WAITING and mat.get_shader_parameter("gold") == TellMark.gold(0.5) and mat.get_shader_parameter("gold_seam") == TellMark.SEAM_GOLD, "its tell is told the tells' own gold")
	check(not b._light.z_as_relative and b._light.z_index < p.z_index and b._light.z_index > EvilCore.BODY_Z, "it stands behind him, before the core")
	check(b._light.z_index == b._shade.z_index and b._light.get_index() > b._shade.get_index(), "and over its own dark")
	b._t = b.tell
	b._stand()
	check(b._light.z_as_relative and b.z_index + b._light.z_index > p.z_index, "the lance burns in front of him")
	var src := FileAccess.get_file_as_string("res://shaders/core_beam.gdshader")
	var tell := src.get_slice("		if (telling) {\n			// Strokes", 1).get_slice("		} else {\n			// The lance", 0)
	check(tell.length() > 200 and tell.contains("gold"), "the tell's own part of the shader is found")
	for tone: String in ["NIGHT", "MID", "PALE", "BRIGHT", "HOT"]:
		check(not tell.contains(tone), "no %s of the lens is in it" % tone)
	var rx := RegEx.create_from_string("float thick = \\(run_out \\? ([\\d.]+) : ([\\d.]+)\\)")
	var m := rx.search(tell)
	check(m != null and m.get_string(1).to_float() <= 1.0 and m.get_string(2).to_float() < m.get_string(1).to_float(), "strokes no thicker than 2 px, thinner where the time is still to run")


## Pass 880 (bible 12.305): an unbroken line that bursts at the wall is still half a blow. The tell is strokes
## with air between them, pointed the way the lance goes, and nothing breaks at the rock until it lands.
func test_a_beams_tell_is_broken_and_bursts_nowhere() -> void:
	var src := FileAccess.get_file_as_string("res://shaders/core_beam.gdshader").replace("\r\n", "\n")
	var tell := src.get_slice("		if (telling) {\n			// Strokes", 1).get_slice("		} else {\n			// The lance", 0)
	var number := func(what: String) -> float: return src.get_slice("const float %s = " % what, 1).get_slice(";", 0).to_float()
	check(number.call("STROKE") >= 16.0 and number.call("STROKE") <= 48.0, "a stroke and its gap are shorter than he is tall")
	check(number.call("DRAWN") + 0.06 <= 0.7 and number.call("DRAWN") >= 0.3, "with a third of it air at least (%.2f drawn)" % number.call("DRAWN"))
	check(tell.contains("if (whole && t < 1.0) {") and tell.contains("* (1.0 - t)"), "each is cut to a point the way it goes")
	check(tell.contains("(slot + DRAWN + 0.06) * STROKE < run"), "and none runs into the rock")
	check(tell.contains("bool run_out = CLEAR + slot * STROKE < run * k;"), "they light from the eye to the rock")
	check(src.contains("\n\tif (lands > 0.5 && !telling) {"), "the rock breaks only for the lance")
	check(src.contains("\n\tif (struck >= 0.0 && !telling) {"), "and so does the hero")


## The lance breaks on the hero where it struck him. One that misses, or that he dashes through, breaks on nobody.
func test_a_lance_breaks_on_whom_it_strikes() -> void:
	for how: String in ["struck", "missed", "dodged"]:
		var hits := how == "struck"
		var c := _core()
		var p := make_player(c.get_parent(), Vector2i(20, 9))
		await frames(2)
		var b := CoreBeam.new()
		b.tell = 0.6
		c.get_parent().add_child(b)
		b.global_position = c.eye()
		b.set_physics_process(false)
		var to := p.body_rect().get_center() - c.eye()
		b.direction = (to if how != "missed" else Vector2(-to.x, to.y)).normalized()
		p._invuln_timer = 2.0 if how == "dodged" else 0.0
		b._t = b.tell - 0.01
		b._physics_process(0.001)
		check(b.struck < 0.0, "nothing is struck in the tell")
		b._t = b.tell
		b._physics_process(0.02)
		if hits:
			check(absf(b.struck - to.length()) < 2.0, "it breaks where he was (%.0f px along, he was at %.0f)" % [b.struck, to.length()])
		else:
			check(b.struck < 0.0, "%s, it breaks on nobody (%.0f)" % [how, b.struck])
		b._tell_light()
		check(is_equal_approx((b._light.material as ShaderMaterial).get_shader_parameter("struck"), b.struck), "and the shader is told")
		check(how == "missed" or b._hit, "%s: the lance reached him" % how)
		c.get_parent().free()
