extends TestSuite
## A foe stands in its room's light (pass 553, bible 12.43). The pass 550 grade
## saw foes "more saturated and detailed than the muted rooms, so they look
## pasted in": a foe in a zone's room is muted a little and its darks sink toward
## the deep of the zone's haze, while its lights, its flash and its tell are
## left alone.

const ROWS := [
	"####################",
	"#..................#",
	"#..................#",
	"#..................#",
	"#..........H.......#",
	"#..................#",
	"#..................#",
	"#..................#",
	"####################",
	"####################",
]


func _room(zone: String) -> Room:
	var lines := PackedStringArray(ROWS)
	if zone != "":
		lines = PackedStringArray(["zone: " + zone, "---"]) + lines
	var room := Room.from_text("\n".join(lines))
	arena.add_child(room)
	return room


func _hornet(room: Room) -> Hornet:
	for c in room.get_children():
		if c is Hornet:
			return c
	return null


func test_foes_stand_in_their_rooms_light() -> void:
	# Every zone with rooms has a light to stand in.
	var dir := DirAccess.open("res://levels")
	for zone in dir.get_directories():
		if zone == "gym":
			continue
		check(FoeLight.material_for(zone) != null, "foes in %s stand in its light" % zone)
	check(FoeLight.material_for("gym") == null and FoeLight.material_for("") == null,
		"outside a zone a foe is drawn as painted")
	check(FoeLight.lit(Color(0.9, 0.6, 0.1), "gym") == Color(0.9, 0.6, 0.1), "and its colours are untouched")

	# The sum: colour is muted, darks sink toward the zone, lights hold.
	var bee := Color8(232, 168, 36)   # the hornet's yellow
	var teal := Color8(38, 120, 104)  # the adder's scales
	for zone: String in Backdrop.ZONE_HAZE:
		var deep := FoeLight.deep_for(zone)
		var haze: Color = Backdrop.ZONE_HAZE[zone]
		check(FoeLight.luma(deep) < FoeLight.luma(haze), "%s: the darks sink below the haze, never up to it" % zone)
		for c: Color in [bee, teal]:
			var out := FoeLight.lit(c, zone)
			# Saturation, not chroma: the fill (12.89) makes a mid tone lighter,
			# and a lighter pixel of one saturation has more chroma.
			check(out.s < c.s * 0.9, "%s: a strong colour is muted" % zone)
			check(out.s > c.s * 0.5, "%s: but it keeps its hue" % zone)
		var black := FoeLight.lit(Color.BLACK, zone)
		check(black.is_equal_approx(Color.BLACK.lerp(deep, FoeLight.SINK)), "%s: an outline takes the room's shadow colour" % zone)
		check(FoeLight.luma(black) < 0.12, "%s: and stays an outline" % zone)
		check(FoeLight.lit(Color.WHITE, zone).is_equal_approx(Color.WHITE), "%s: white (the flash, the tell) is untouched" % zone)
		check(absf(FoeLight.luma(FoeLight.lit(bee, zone)) - FoeLight.luma(bee)) < 0.04, "%s: a light keeps its value" % zone)
	check(FoeLight.sink_at(0.0) > FoeLight.sink_at(0.5) * 3.0 and is_zero_approx(FoeLight.sink_at(1.0)),
		"the sink falls off fast toward the lights")
	check(not FoeLight.lit(Color.BLACK, "boughs").is_equal_approx(FoeLight.lit(Color.BLACK, "tower")),
		"each zone has its own shadow colour")

	# The material carries the same numbers as the sum.
	var mat := FoeLight.material_for("tower")
	var deep_t := FoeLight.deep_for("tower")
	check((mat.get_shader_parameter("haze") as Vector3).is_equal_approx(Vector3(deep_t.r, deep_t.g, deep_t.b)),
		"the shader sinks toward the zone's deep")
	check(is_equal_approx(mat.get_shader_parameter("mute"), FoeLight.MUTE)
		and is_equal_approx(mat.get_shader_parameter("sink"), FoeLight.SINK), "with the tuned mute and sink")
	check(FoeLight.material_for("tower") == mat, "one material serves every foe of a zone")

	# A foe in a zone's room rests in it; the flash and the death replace it.
	var own := FoeLight.material_for("tower", "hornet", 12.0, 6.0)
	var room := _room("tower")
	var h := _hornet(room)
	await frames(2)
	check(h.material == own, "a hornet in the Tower rests in the Tower's light")
	h.wash(true)
	check(h.washed() and h.material != own, "the white wash replaces it")
	h.wash(false)
	check(h.material == own, "and it comes back when the wash ends")
	h.respawn_time = 0.3
	h.take_hit(999, Vector2(1, 0))
	await frames(2)
	check(h.material != null and h.material != own, "the death's dissolve replaces it")
	await frames(60)
	check(not h.dead and h.material == own, "a foe that respawns is back in the room's light")

	# No zone, no light: the gym and bare test rooms draw as painted.
	var bare := _room("")
	var g := _hornet(bare)
	await frames(2)
	check(g.material == null, "a foe outside a zone has no material")


## Pass 582 (bible 12.69). The pass 580 grade: foes are "dark on dark", and each
## wants "one saturated color". A foe's accent is a band of hue on its own sheet
## that the room's light leaves out and lifts.
func test_each_foe_keeps_one_colour_of_its_own() -> void:
	check(FoeLight.ACCENTS.size() >= 18, "most foes have an accent (%d)" % FoeLight.ACCENTS.size())
	for id: String in FoeLight.ACCENTS:
		var a: Array = FoeLight.ACCENTS[id]
		check(ResourceLoader.exists("res://scripts/enemies/%s.gd" % id) or ResourceLoader.exists("res://scripts/bosses/%s.gd" % id), "%s is a foe or a guardian" % id)
		check(a.size() == 6 and a[1] > 0.0 and a[1] <= 35.0, "%s: one band of hue, not half the wheel" % id)
		check(a[4] >= 0.5 and a[5] >= 0.3, "%s: the lift shows" % id)
		# The sheet holds the colour, and it is a part of the foe, never its body.
		var img: Image = (load("res://assets/sprites/%s.png" % id) as Texture2D).get_image()
		var solid := 0
		var lit_up := 0
		var gain_s := 0.0
		var gain_v := 0.0
		var hue_drift := 0.0
		for y in range(0, img.get_height(), 3):
			for x in range(0, img.get_width(), 3):
				var c := img.get_pixel(x, y)
				if c.a < 0.8:
					continue
				solid += 1
				if FoeLight.accent_at(c, id) < 0.5:
					continue
				lit_up += 1
				var plain := FoeLight.lit(c, "tower")
				var own := FoeLight.lit(c, "tower", id)
				gain_s += own.s - plain.s
				gain_v += own.v - plain.v
				hue_drift = maxf(hue_drift, absf(fposmod(own.h - c.h + 0.5, 1.0) - 0.5))
		var share := float(lit_up) / float(maxi(solid, 1))
		check(share >= 0.003, "%s: its sheet holds the accent (%.1f%% of it)" % [id, share * 100.0])
		check(share <= 0.2, "%s: the accent is a part of it, not the whole (%.1f%%)" % [id, share * 100.0])
		if lit_up > 0:
			check(gain_s / lit_up > 0.08, "%s: the accent is more saturated than the room's light leaves it (%.2f)" % [id, gain_s / lit_up])
			# A foe lit on its own sheet (12.226) has less left to lift.
			# Nor has Thane Vorrund, whose accent is the ends of his glass, painted light (12.293).
			check(gain_v / lit_up > (0.04 if FoeLight.OWN_LIGHT.has(id) or id == "thane_vorrund" else 0.08), "%s: and lighter (%.2f)" % [id, gain_v / lit_up])
			check(hue_drift < 0.03, "%s: in the hue it was painted" % id)
		# What is not the accent is as it was (on the foe's key, 12.149): the
		# outline, the white, a grey.
		# (One with a light of its own, 12.226, takes less of the fill: only its ends are the same.)
		var tones: Array[Color] = [Color.BLACK, Color.WHITE]
		if not FoeLight.OWN_LIGHT.has(id):
			tones.append_array([Color(0.4, 0.4, 0.4), Color("3a4450")])
		for c: Color in tones:
			# (A painted guardian has the room's light cast on it as well, 12.217.)
			var by := FoeLight.cast_for("tower", id)
			var k := FoeLight.keyed(c, id)
			var was := FoeLight.lit(k, "tower")
			# (One with a share of the sink, 12.240, keeps its darks that much nearer its own paint.)
			var sinks := FoeLight.sink_share(id)
			if sinks < 1.0:
				var g := FoeLight.luma(k)
				var sunk := (FoeLight.deep_for("tower") - k.lerp(Color(g, g, g), FoeLight.MUTE)) * FoeLight.sink_at(g)
				was -= sunk * (1.0 - sinks) * (1.0 + FoeLight.FILL_GAIN * FoeLight.fill_at(g))
			was = Color(was.r * by.r, was.g * by.g, was.b * by.b)
			check(FoeLight.lit(c, "tower", id).is_equal_approx(was), "%s: %s is lit as before" % [id, c.to_html(false)])
		var mat := FoeLight.material_for("tower", id)
		check(mat != FoeLight.material_for("tower"), "%s has a material of its own" % id)
		check(mat == FoeLight.material_for("tower", id), "%s: one per foe and zone" % id)
		var acc: Vector4 = mat.get_shader_parameter("accent")
		var lift: Vector2 = mat.get_shader_parameter("lift")
		check(acc.is_equal_approx(Vector4(a[0], a[1], a[2], a[3])) and lift.is_equal_approx(Vector2(a[4], a[5])), "%s: the shader has its numbers" % id)
		check(is_equal_approx(mat.get_shader_parameter("band_soft"), FoeLight.BAND_SOFT)
			and is_equal_approx(mat.get_shader_parameter("floor_soft"), FoeLight.FLOOR_SOFT), "%s: and the falloffs" % id)

	# A foe with no accent shares the zone's material, and is lit as before.
	for id: String in ["bog_puffcap"]:
		check(not FoeLight.ACCENTS.has(id), "%s has no accent" % id)
	for id: String in ["lantern_ghost", "crystal_dwarf", "bark_knight", "spring_eel", ""]:
		check(not FoeLight.ACCENTS.has(id) and not FoeLight.KEYS.has(id), "%s has no accent and no key" % id)
		check(FoeLight.material_for("haar", id) == FoeLight.material_for("haar"), "%s shares the zone's material" % id)
		check(FoeLight.lit(Color(0.9, 0.5, 0.1), "haar", id).is_equal_approx(FoeLight.lit(Color(0.9, 0.5, 0.1), "haar")), "%s is lit as before" % id)
	var plain_mat := FoeLight.material_for("haar")
	check(is_zero_approx((plain_mat.get_shader_parameter("accent") as Vector4).y if plain_mat.get_shader_parameter("accent") != null else 0.0), "the zone's material has no band")
	check(FoeLight.material_for("gym", "hornet") == null, "and outside a zone a foe still draws as painted")
	check(FoeLight.lit(Color(0.9, 0.6, 0.1), "gym", "hornet") == Color(0.9, 0.6, 0.1), "accent and all")

	# The band: inside it the whole lift, past its soft edge nothing; a dull or a
	# dark pixel of the same hue does not count.
	var horn := Color.from_hsv(35.0 / 360.0, 0.8, 0.8)
	check(is_equal_approx(FoeLight.accent_at(horn, "blinkhop"), 1.0), "the Blinkhop's horn is its accent")
	check(is_zero_approx(FoeLight.accent_at(Color.from_hsv(250.0 / 360.0, 0.8, 0.8), "blinkhop")), "its violet body is not")
	check(is_zero_approx(FoeLight.accent_at(Color.from_hsv(35.0 / 360.0, 0.3, 0.8), "blinkhop")), "nor a dull pixel in the band")
	check(is_zero_approx(FoeLight.accent_at(Color.from_hsv(35.0 / 360.0, 0.8, 0.3), "blinkhop")), "nor a dark one")
	var out := FoeLight.lit(horn, "tower", "blinkhop")
	check(out.s > horn.s and out.v > horn.v, "the horn comes out brighter than it was painted")
	check(FoeLight.lit(horn, "tower").s < horn.s, "where the room's light alone mutes it")

	# In a room: the foe rests in its own material, by its script's name.
	var room := _room("heartwood")
	var h := _hornet(room)
	await frames(2)
	check(FoeLight.id_of(h) == "hornet", "a foe is named by its script")
	check(h.material == FoeLight.material_for("heartwood", "hornet", 12.0, 6.0), "a hornet in the Heartwood rests in its own light")
	check(h.material != FoeLight.material_for("heartwood"), "not the zone's plain one")


## Pass 612 (bible 12.89). The pass 610 grade: foes "sink into dark rooms", one
## "a dark smudge". A foe's mid tones take a fill, so its body stands a step
## above the room's shadows; its outline and its lights are as they were.
func test_a_foes_body_stands_above_the_rooms_dark() -> void:
	# The band: nothing for an outline or a light, the whole for a mid tone.
	check(is_zero_approx(FoeLight.fill_at(0.0)) and is_zero_approx(FoeLight.fill_at(FoeLight.FILL_LO)),
		"an outline takes no fill")
	check(is_equal_approx(FoeLight.fill_at(0.25), 1.0), "a mid tone takes the whole fill")
	check(is_zero_approx(FoeLight.fill_at(FoeLight.FILL_END)) and is_zero_approx(FoeLight.fill_at(1.0)),
		"a light takes none")
	check(FoeLight.FILL_GAIN >= 0.25 and FoeLight.FILL_GAIN <= 0.6, "the fill shows, and is not a wash")

	for zone: String in Backdrop.ZONE_HAZE:
		var deep := FoeLight.deep_for(zone)
		var haze: Color = Backdrop.ZONE_HAZE[zone]
		# A mid grey: what the mute and the sink leave of it, and what the fill adds.
		var mid := Color(0.25, 0.25, 0.25)
		var sunk := mid.lerp(deep, FoeLight.sink_at(0.25))
		var out := FoeLight.lit(mid, zone)
		check(FoeLight.luma(out) > FoeLight.luma(sunk) + 0.08, "%s: a mid tone is lit (%.2f from %.2f)" % [zone, FoeLight.luma(out), FoeLight.luma(sunk)])
		check(FoeLight.luma(out) > FoeLight.luma(haze), "%s: and stands above the room's shadows" % zone)
		check(FoeLight.luma(out) < 0.45, "%s: but is still a mid tone" % zone)
		# The fill is the room's light: a grey leans to the zone's hue, never away.
		var tint := FoeLight.fill_tint(zone)
		check(maxf(tint.r, maxf(tint.g, tint.b)) == 1.0 and minf(tint.r, minf(tint.g, tint.b)) >= 0.5,
			"%s: the fill is a pale light in the zone's hue" % zone)
		# No tone passes another: a lighter paint never comes out darker.
		var last := -1.0
		var ordered := true
		for i in 101:
			var g := i / 100.0
			var l := FoeLight.luma(FoeLight.lit(Color(g, g, g), zone))
			if l < last - 0.0005:
				ordered = false
			last = l
		check(ordered, "%s: the tones keep their order" % zone)

	# The material carries the fill.
	var mat := FoeLight.material_for("vorrhallow")
	var tint_v := FoeLight.fill_tint("vorrhallow")
	check((mat.get_shader_parameter("fill") as Vector2).is_equal_approx(Vector2(FoeLight.FILL_GAIN, FoeLight.FILL_ADD)),
		"the shader has the fill's gain and add")
	check((mat.get_shader_parameter("fill_tint") as Vector3).is_equal_approx(Vector3(tint_v.r, tint_v.g, tint_v.b)),
		"and the zone's tint")
	check((mat.get_shader_parameter("fill_band") as Vector4).is_equal_approx(
		Vector4(FoeLight.FILL_LO, FoeLight.FILL_FULL, FoeLight.FILL_HOLD, FoeLight.FILL_END)), "and its band")
	check((FoeLight.material_for("vorrhallow", "shade_knight").get_shader_parameter("fill") as Vector2).is_equal_approx(
		Vector2(FoeLight.FILL_GAIN, FoeLight.FILL_ADD)), "a foe with an accent is filled too")

	# Every sheet foe: the middle of its body stands above the dark of the
	# darkest and the lightest halls, and its outline has not moved.
	var dir := DirAccess.open("res://scripts/enemies")
	var seen := 0
	for file in dir.get_files():
		if not file.ends_with(".gd"):
			continue
		var id := file.get_basename()
		var path := "res://assets/sprites/%s.png" % id
		if not ResourceLoader.exists(path) or not FileAccess.file_exists("res://assets/sprites/%s.json" % id):
			continue
		var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites/%s.json" % id))
		var cell: Array = meta["cell"]
		var img: Image = (load(path) as Texture2D).get_image()
		var lumas: Array[float] = []
		var plain: Array[float] = []
		for y in range(0, int(cell[1]), 2):
			for x in range(0, int(cell[0]), 2):
				var c := img.get_pixel(x, y)
				if c.a < 0.8:
					continue
				lumas.append(FoeLight.luma(FoeLight.lit(c, "vorrhallow", id)))
				# Against the paint on the cast's key (12.149): the key is the
				# foe's paint now, and the fill is measured from there.
				plain.append(FoeLight.luma(FoeLight.keyed(c, id)))
		if lumas.size() < 40:
			continue
		seen += 1
		lumas.sort()
		plain.sort()
		var mid_lit := lumas[lumas.size() / 2]
		check(mid_lit > FoeLight.luma(Backdrop.ZONE_HAZE["vorrhallow"]) + 0.06,
			"%s: half its body stands a step above Vorrhallow's dark (%.2f)" % [id, mid_lit])
		check(mid_lit < plain[plain.size() / 2] + 0.12, "%s: and is not washed out (%.2f from %.2f)" % [id, mid_lit, plain[plain.size() / 2]])
		check(lumas[0] < 0.12, "%s: its outline is still an outline (%.2f)" % [id, lumas[0]])
	check(seen >= 20, "the sheet foes were all looked at (%d)" % seen)


## Pass 672 (bible 12.149). The pass 670 grade saw the foes "in three styles":
## rendered bees and snake, a flat hero, and a third set in the beetle and the
## purple slug. Measured, they were painted in different keys. Each foe off the
## cast's key gets a gamma on its value and a scale on its saturation that bring
## its body's median value and mean saturation to the cast's.
const KEY_V := 0.43
const KEY_S := 0.43
const KEY_SLACK_V := 0.05
const KEY_SLACK_S := 0.08
const KEY_EXEMPT := ["lantern_ghost", "crystal_dwarf", "spring_eel", "leaf_mantis", "seed_bomber", "bark_knight",
	"clockwork_hound", "hornet", "minecart_rider", "thunder_beetle"]


## The median value and mean saturation of a sheet's body (opaque, not the
## outline), as `tools/art/cast_key.py` measures it, after `key`.
func _body_key(id: String, key: Array) -> Vector2:
	var img: Image = (load("res://assets/sprites/%s.png" % id) as Texture2D).get_image()
	var vs: Array[float] = []
	var sat := 0.0
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			var c := img.get_pixel(x, y)
			if c.a <= 0.5 or c.v < 0.12:
				continue
			var k := Color.from_hsv(c.h, minf(c.s * key[1], 1.0), pow(c.v, key[0]))
			vs.append(k.v)
			sat += k.s
	vs.sort()
	return Vector2(vs[vs.size() / 2], sat / maxf(vs.size(), 1.0))


func test_the_cast_is_painted_in_one_key() -> void:
	for id: String in FoeLight.OWN_LIGHT:
		check(id in KEY_EXEMPT and not FoeLight.KEYS.has(id), "%s carries its own light, which a key would flatten" % id)
	for f in DirAccess.get_files_at("res://scripts/enemies/"):
		if not f.ends_with(".gd") or f == "enemy.gd":
			continue
		var id := f.get_basename()
		if id in KEY_EXEMPT or not Sheet.exists(id) or not ("extends Enemy" in FileAccess.get_file_as_string("res://scripts/enemies/" + f)):
			continue
		var key: Array = FoeLight.KEYS.get(id, [1.0, 1.0])
		var painted := _body_key(id, [1.0, 1.0])
		var on := _body_key(id, key)
		# On the key, or as near as the key's limits let it come, and never further.
		var dv0 := absf(painted.x - KEY_V)
		var dv := absf(on.x - KEY_V)
		var ds0 := absf(painted.y - KEY_S)
		var ds := absf(on.y - KEY_S)
		check(dv <= KEY_SLACK_V or (dv < dv0 and (is_equal_approx(key[0], 0.75) or is_equal_approx(key[0], 1.3))),
			"%s: its body's value is on the cast's key (%.2f, painted %.2f)" % [id, on.x, painted.x])
		check(ds <= KEY_SLACK_S or (ds < ds0 and (is_equal_approx(key[1], 0.8) or is_equal_approx(key[1], 1.15))),
			"%s: its saturation too (%.2f, painted %.2f)" % [id, on.y, painted.y])
		if FoeLight.KEYS.has(id):
			check(key[0] >= 0.75 and key[0] <= 1.3 and key[1] >= 0.8 and key[1] <= 1.15, "%s: a key moves a sheet a step, not a repaint" % id)
			check(dv0 > KEY_SLACK_V or ds0 > KEY_SLACK_S, "%s: a key only where the sheet is off it" % id)
			check(FoeLight.keyed(Color.BLACK, id).is_equal_approx(Color.BLACK), "%s: its outline stays black" % id)
			var w := FoeLight.keyed(Color(1, 1, 1), id)
			check(is_equal_approx(w.v, 1.0), "%s: a light stays a light" % id)
			var mat := FoeLight.material_for("tower", id)
			check(mat != FoeLight.material_for("tower"), "%s: its key has a material" % id)
			check((mat.get_shader_parameter("key") as Vector2).is_equal_approx(Vector2(key[0], key[1])), "%s: the shader has its key" % id)
	# The Iron Dwarf comes up out of his dark plate and the Blinkhop steps down.
	check(FoeLight.lit(Color("403428"), "tower", "iron_dwarf").v > FoeLight.lit(Color("403428"), "tower").v, "the Iron Dwarf's plate is lighter")
	check(FoeLight.lit(Color("8090a0"), "heartwood", "blinkhop").v < FoeLight.lit(Color("8090a0"), "heartwood").v, "the Blinkhop's body is darker")
	check(FoeLight.material_for("gym", "thunder_beetle") == null, "outside a zone a foe still draws as painted")


## Pass 793 (bible 12.215). The pass 792 grade: the Boughs' "green foes hide in the
## green". Its three foes wear autumn: lit by the room, the body of each is a warm color,
## far round the wheel from the leaves behind it.
const AUTUMN := ["leaf_mantis", "bark_knight", "seed_bomber"]


func test_the_boughs_foes_are_not_the_green_of_its_leaves() -> void:
	for id: String in AUTUMN:
		var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites/%s.json" % id))
		var cell := Vector2i(int(meta["cell"][0]), int(meta["cell"][1]))
		var img: Image = (load("res://assets/sprites/%s.png" % id) as Texture2D).get_image()
		for anim: String in meta["animations"]:
			var row := int(meta["animations"][anim]["row"])
			var colored := 0
			var warm := 0
			var green := 0
			for y in range(row * cell.y, (row + 1) * cell.y):
				for x in cell.x:
					var p := img.get_pixel(x, y)
					if p.a < 0.8 or p.v < 0.12:
						continue
					var c := FoeLight.lit(p, "boughs", id)
					if c.s < 0.2:
						continue
					colored += 1
					var hue := c.h * 360.0
					if hue < 58.0 or hue > 330.0:
						warm += 1
					elif hue < 170.0:
						green += 1
			check(colored > 60, "%s.%s: has a colored body (%d px)" % [id, anim, colored])
			check(warm > green * 2, "%s.%s: is warm against the green (%d warm, %d green)" % [id, anim, warm, green])


## The mantis stands on all its legs: the importer took a thin dark limb for the
## source's soft rim and dropped it, so a far leg was a few loose specks.
func test_the_mantis_keeps_its_thin_legs() -> void:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites/leaf_mantis.json"))
	var cell := Vector2i(int(meta["cell"][0]), int(meta["cell"][1]))
	var img: Image = (load("res://assets/sprites/leaf_mantis.png") as Texture2D).get_image()
	for anim: String in ["idle", "stalk", "unfold"]:
		var a: Dictionary = meta["animations"][anim]
		for f in (a["frames"] as Array).size():
			var at := Vector2i(f * cell.x, int(a["row"]) * cell.y)
			var least := cell.y
			# Below the body: the lowest third of the figure is legs, and every bit of them
			# hangs from it.
			var frame := img.get_region(Rect2i(at, cell))
			var box := frame.get_used_rect()
			var seen := {}
			var todo: Array[Vector2i] = []
			for y in range(box.position.y, box.end.y):
				for x in range(box.position.x, box.end.x):
					if todo.is_empty() and frame.get_pixel(x, y).a > 0.5 and y > box.position.y + box.size.y / 2:
						todo.append(Vector2i(x, y))
						seen[Vector2i(x, y)] = true
			while not todo.is_empty():
				var p: Vector2i = todo.pop_back()
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var q := p + Vector2i(dx, dy)
						if not seen.has(q) and box.has_point(q) and frame.get_pixelv(q).a > 0.5:
							seen[q] = true
							todo.append(q)
			var loose := 0
			for y in range(box.position.y + box.size.y / 2, box.end.y):
				for x in range(box.position.x, box.end.x):
					if frame.get_pixel(x, y).a > 0.5 and not seen.has(Vector2i(x, y)):
						loose += 1
			check(loose == 0, "%s %d: no leg is cut off from the body (%d loose px)" % [anim, f, loose])
			check(box.size.y < least and seen.size() > 600, "%s %d: and the figure is whole (%d px)" % [anim, f, seen.size()])


## Pass 804 (bible 12.226). The pass 803 grade's first defect: "small foes lack presence",
## the hound, the bee, the cart rider and the beetle by name. Each carries one light on its
## sheet, and the room's light leaves it there: its upper side stands well over its under
## side, and over the darkest of its room.
const LIT_IN := {"clockwork_hound": ["idle", "vorrhallow"], "hornet": ["fly", "heartwood"],
	"minecart_rider": ["roll", "tower"], "thunder_beetle": ["idle", "spires"]}


func test_a_small_foe_has_one_lit_side() -> void:
	check(LIT_IN.size() == FoeLight.OWN_LIGHT.size(), "every foe with a light of its own is measured")
	for id: String in LIT_IN:
		var zone: String = LIT_IN[id][1]
		var d := Sheet.get_sheet(id)
		var img := (d.tex as Texture2D).get_image()
		var row := int(d.animations[LIT_IN[id][0]].row) * int(d.cell.y)
		# The first and last three world px of each column's body: its top and its underside.
		var up: Array[float] = []
		var down: Array[float] = []
		for x in int(d.cell.x):
			var body: Array[float] = []
			for y in int(d.cell.y):
				var c := img.get_pixel(x, row + y)
				if c.a > 0.5 and c.v >= 0.12:
					body.append(FoeLight.luma(FoeLight.lit(c, zone, id)))
			if body.size() >= 12:
				up.append_array(body.slice(0, 6))
				down.append_array(body.slice(-6))
		up.sort()
		var mean := func(of: Array[float]) -> float: return of.reduce(func(a: float, b: float) -> float: return a + b, 0.0) / maxf(of.size(), 1.0)
		var lit: float = mean.call(up)
		var shade: float = mean.call(down)
		check(lit > shade * 1.5, "%s: its top is lit (%.2f over %.2f)" % [id, lit, shade])
		check(up[up.size() * 4 / 5] > FoeLight.luma(Backdrop.ZONE_HAZE[zone]) + 0.25, "%s: and stands well over its room's dark (%.2f)" % [id, up[up.size() * 4 / 5]])
		# The room takes less from it than from the rest of the cast, and the shader agrees.
		var mat := FoeLight.material_for(zone, id)
		check(mat != FoeLight.material_for(zone), "%s: has a material of its own" % id)
		check(FoeLight.fill_share(id) < 1.0 and FoeLight.mute_for(id) < FoeLight.MUTE, "%s: is filled and muted less" % id)
		check((mat.get_shader_parameter("fill") as Vector2).is_equal_approx(Vector2(FoeLight.FILL_GAIN, FoeLight.FILL_ADD) * FoeLight.fill_share(id))
			and is_equal_approx(mat.get_shader_parameter("mute"), FoeLight.mute_for(id)), "%s: in the shader too" % id)
	check(is_equal_approx(FoeLight.mute_for("shade_knight"), FoeLight.MUTE) and FoeLight.fill_share("shade_knight") == 1.0, "the rest of the cast is as it was")


## Pass 835 (bible 12.258). The grades of passes 833 and 834 saw small foes "sunk in the
## scene", each body one even value from helm to boot. A small foe is lit from over it.
func test_a_small_foe_is_lit_from_over_it() -> void:
	var last := [-1.0, -1.0]
	var ordered := true
	for i in 101:
		var c := Color(i / 100.0, i / 100.0, i / 100.0)
		for end in 2:
			var l := FoeLight.luma(FoeLight.under_light(c, float(end)))
			ordered = ordered and l >= float(last[end]) - 0.0005
			last[end] = l
	check(ordered, "no tone passes another, at his helm or his feet")
	check(FoeLight.under_light(Color.BLACK, 1.0).is_equal_approx(Color.BLACK), "an outline stays black")
	check(FoeLight.under_light(Color.WHITE, 1.0).is_equal_approx(Color.WHITE), "white stays white")
	check(FoeLight.luma(FoeLight.under_light(Color(0.8, 0.8, 0.8), 1.0)) < 0.92, "a light does not burn out")

	# In every zone a mid tone's top stands well over the haze and over its own feet, and
	# the feet do not sink back into the dark the fill took them out of (12.89).
	for zone: String in Backdrop.ZONE_HAZE:
		if zone == "boughs":
			continue
		var haze := FoeLight.luma(Backdrop.ZONE_HAZE[zone])
		var mid := FoeLight.lit(Color(0.25, 0.25, 0.25), zone)
		var top := FoeLight.luma(FoeLight.under_light(mid, 1.0))
		var feet := FoeLight.luma(FoeLight.under_light(mid, 0.0))
		check(top > feet + 0.12, "%s: his helm is lighter than his boots (%.2f, %.2f)" % [zone, top, feet])
		check(top > haze + 0.12, "%s: and stands over the room's shadows (%.2f)" % [zone, top])
		check(feet > haze, "%s: his boots do not sink into them (%.2f)" % [zone, feet])
		check(top < 0.62, "%s: and his helm is not washed out (%.2f)" % [zone, top])

	# The Boughs' air is pale: a foe there stays dark on light.
	var brown := FoeLight.lit(Color(0.25, 0.25, 0.25), "boughs")
	check(FoeLight.luma(FoeLight.under_light(brown, 1.0, "boughs")) < FoeLight.luma(brown) + 0.05,
		"boughs: a foe's helm is not lifted into the sky")
	var leafy := FoeLight.material_for("boughs", "leaf_mantis", 32.0)
	check((leafy.get_shader_parameter("over") as Vector4).z < FoeLight.OVER_TOP * 0.5, "and its material says so")

	# The light reaches from a foe's feet to its height, wherever its origin is.
	var room := _room("evercrown")
	var knight := ShadeKnight.new()
	room.add_child(knight)
	var over: Vector4 = (knight.material as ShaderMaterial).get_shader_parameter("over")
	check(over.is_equal_approx(Vector4(knight.body_size.y, 0.0, FoeLight.OVER_TOP, FoeLight.OVER_FEET)),
		"a foe that stands on its origin is lit from there to its height (%s)" % over)
	var hornet := _hornet(room)
	over = (hornet.material as ShaderMaterial).get_shader_parameter("over")
	check(hornet.body_centered and over.is_equal_approx(
		Vector4(hornet.body_size.y, hornet.body_size.y * 0.5, FoeLight.OVER_TOP, FoeLight.OVER_FEET)),
		"and one that flies about its middle from half its height under it (%s)" % over)
	check(knight.material != hornet.material, "each on a material of its own height")

	# A guardian has a light of its own.
	var king := ThaneVorrund.new()
	room.add_child(king)
	check(king._rest_material != null and king._rest_material.get_shader_parameter("over") == null, "a guardian takes none")
