extends TestSuite
## The painted guardians stand in their rooms' light (pass 795, design bible 12.217), and the
## gale under Skyrend is wind, not a box.

const ROOMS := {"skyrend": "spires", "snapcrown": "boughs", "drowned_warden": "sunken", "gloamweaver": "haar", "bark_captain": "boughs", "thane_vorrund": "vorrhallow", "clockwork_alpha": "vorrhallow", "everbloom_core": "evercrown", "everbloom_heart": "evercrown"}
const SHEETS := {
	"skyrend": ["res://assets/bosses/skyrend/body.png", "res://assets/bosses/skyrend/wings.png"],
	"snapcrown": ["res://assets/bosses/snapcrown/jaws.png", "res://assets/bosses/snapcrown/petals.png", "res://assets/bosses/snapcrown/leaf.png"],
}
## The luma of the wall behind the throne hall's floor, measured in its picture (pass 869).
const HALL_WALL := 0.24
## The ink each guardian's painter lines its parts with (INK in tools/art/*_parts.py).
const INK := {"skyrend": "120f19", "snapcrown": "0d1c12"}


func _hue_gap(a: Color, b: Color) -> float:
	return absf(fposmod(a.h - b.h + 0.5, 1.0) - 0.5) * 360.0


## Every tone of a guardian takes the room's light, the pale ones too, and keeps its own hue.
func test_the_room_lights_the_painted_guardians() -> void:
	check(FoeLight.GUARDIANS.keys() == ROOMS.keys(), "each painted guardian has a light (%s)" % [FoeLight.GUARDIANS.keys()])
	for id: String in ROOMS:
		var zone: String = ROOMS[id]
		var by := FoeLight.cast_for(zone, id)
		var tint := FoeLight.fill_tint(zone)
		check(by.r <= 1.0 and by.g <= 1.0 and by.b <= 1.0 and by.s > 0.05 and _hue_gap(by, tint) < 2.0, "%s: the light cast on it is the room's (%s)" % [id, by])
		var pale := FoeLight.lit(Color("ece8ed"), zone, id)
		check(FoeLight.luma(pale) < FoeLight.luma(Color("ece8ed")) - 0.04 and FoeLight.luma(pale) > 0.6, "%s: its palest tone is under its paint, and still a light (%.2f)" % [id, FoeLight.luma(pale)])
		var mat := FoeLight.material_for(zone, id)
		check((mat.get_shader_parameter("cast") as Vector3).is_equal_approx(Vector3(by.r, by.g, by.b)), "%s: the shader casts the same light" % id)
		var key: Vector2 = mat.get_shader_parameter("key")
		check(key.is_equal_approx(Vector2(FoeLight.GUARDIANS[id][0], FoeLight.GUARDIANS[id][1])), "%s: and is on its key" % id)
	var blue := Color("51a5cd")
	var seen := FoeLight.lit(blue, "spires", "skyrend")
	check(seen.s < blue.s * 0.75 and _hue_gap(seen, blue) < 25.0, "the roc is still blue, and no longer loud (%.2f)" % seen.s)
	var rose := FoeLight.lit(Color("d0508a"), "boughs", "snapcrown")
	check(rose.r > rose.g * 1.25, "and the bloom is still rose (%s)" % rose)
	check(FoeLight.cast_for("spires", "storm_harpy") == Color.WHITE, "no other foe is touched")


## Thane Vorrund in his hall, in both looks (bible 12.293): his head is the light mass, his robe sits
## well under it, his glass is the darkest, and only the ends of the glass burn. The robe's open cloth is
## lighter than the hall behind him and its folds darker (12.294): as one tone it was the wall's own.
func test_the_king_is_three_masses_in_his_hall() -> void:
	var robes: Array[float] = []
	for sheet: String in [ThaneVorrund.SHEET, ThaneVorrund.CRACKED_SHEET]:
		var img := (load("res://assets/sprites/%s.png" % sheet) as Texture2D).get_image()
		var head: Array[float] = []
		var robe: Array[float] = []
		var glass: Array[float] = []
		var burns := 0
		for y in range(0, img.get_height(), 3):
			for x in range(0, img.get_width(), 3):
				var c := img.get_pixel(x, y)
				if c.a < 0.8:
					continue
				var hue := c.h * 360.0
				var seen := FoeLight.luma(FoeLight.lit(c, "vorrhallow", "thane_vorrund"))
				if c.s < 0.15 and c.v > 0.6:
					head.append(seen)
				elif hue > 160.0 and hue < 225.0 and c.s > 0.35 and c.v > 0.12:
					robe.append(seen)
				elif hue > 283.0 and hue < 325.0 and c.s > 0.36:
					glass.append(seen)
					burns += 1 if FoeLight.accent_at(c, "thane_vorrund") > 0.5 else 0
		head.sort()
		robe.sort()
		glass.sort()
		var tones := Vector3(head[head.size() / 2], robe[robe.size() / 2], glass[glass.size() / 2])
		check(tones.x > tones.y * 1.7, "%s: his head is far lighter than his robe (%s)" % [sheet, tones])
		var open := robe[int(robe.size() * 0.85)]
		var fold := robe[int(robe.size() * 0.1)]
		check(open > HALL_WALL * 1.25, "%s: the open cloth stands off the wall (%.2f)" % [sheet, open])
		check(fold < HALL_WALL * 0.6, "%s: and so do the folds (%.2f)" % [sheet, fold])
		check(tones.z < tones.y + 0.02, "%s: and his glass is no lighter than his robe (%s)" % [sheet, tones])
		var share := float(burns) / glass.size()
		check(share > 0.04 and share < 0.25, "%s: the ends of his glass burn, and not the rest (%.2f)" % [sheet, share])
		robes.append(tones.y)
	check_near(robes[0], robes[1], 0.05, "one set of steps for both")


## A guardian's inner lines are the deep tones of its own paint; ink is kept for the contour.
func test_no_ink_lines_run_through_a_guardian() -> void:
	for id: String in SHEETS:
		for path: String in SHEETS[id]:
			var img := (load(path) as Texture2D).get_image()
			var w := img.get_width()
			var h := img.get_height()
			var ink := Color(String(INK[id])).to_rgba32()
			var data := img.get_data()
			var inside := 0
			var painted := 0
			for y in range(1, h - 1):
				for x in range(1, w - 1):
					var at := (y * w + x) * 4
					if data[at + 3] == 0:
						continue
					painted += 1
					if data.decode_u32(at) != _swapped(ink):
						continue
					if data[at - 1] > 0 and data[at + 7] > 0 and data[at - w * 4 + 3] > 0 and data[at + w * 4 + 3] > 0:
						inside += 1
			check(painted > 0 and inside < painted * 0.004, "%s: %d of %d px are ink inside the figure" % [path.get_file(), inside, painted])


func _swapped(c: int) -> int:
	return (c >> 24 & 0xff) | (c >> 16 & 0xff) << 8 | (c >> 8 & 0xff) << 16 | (c & 0xff) << 24


## The gale's gusts keep to the column that lifts you, wind round it, and leave no stretch of
## it still at any moment: the way up is always marked.
func test_the_gale_is_wind_the_whole_way_up() -> void:
	var u := Updraft.new()
	u.height = 240.0
	var widest := 0.0
	var fewest := 99
	for step in 60:
		u._t = step * 0.047
		for band in 8:
			var at := (band + 0.5) / 8.0
			var here := 0
			for i in Updraft.GUSTS:
				var g := u.gust_at(i, at)
				widest = maxf(widest, absf(g.x))
				var back := u.head_of(i) - at
				here += 1 if back >= 0.0 and back <= Updraft.TRAIL else 0
			fewest = mini(fewest, here)
	check(widest <= Updraft.HALF_WIDTH and widest > Updraft.HALF_WIDTH * 0.6, "the gusts fill the column and keep to it (%.1f px)" % widest)
	check(fewest >= 3, "no stretch of it is ever still (%d gusts at the least)" % fewest)
	check(Updraft.body_at(0.0) == 0.0 and Updraft.body_at(1.0) == 0.0 and Updraft.body_at(0.5) == 1.0, "and it has no hard end")
	u.free()


## The Drowned Warden keeps his verdigris and his bronze in the Wellspring (pass 797, 12.219):
## the fill had raised them to mint and straw. His lamp and his eyes are the one bright thing.
func test_the_warden_keeps_his_colors_in_his_room() -> void:
	for paint: Color in [Color("466f5a"), Color("4b7f65"), Color("549976"), Color("7a5a35"), Color("987741")]:
		var plain := FoeLight.lit(paint, "sunken")
		var seen := FoeLight.lit(paint, "sunken", "drowned_warden")
		check(plain.v > paint.v * 1.02 and plain.s < paint.s * 0.8, "%s: the room's light alone washes it" % paint.to_html(false))
		check(seen.v <= paint.v * 1.02, "%s: on him it is no paler than it was painted (%.2f, %.2f)" % [paint.to_html(false), seen.v, paint.v])
		check(seen.v >= paint.v * 0.6, "%s: nor lost in the dark (%.2f)" % [paint.to_html(false), seen.v])
		check(seen.s >= plain.s * 1.1 and seen.s >= paint.s * 0.55 and _hue_gap(seen, paint) < 20.0, "%s: and it is still that color (%.2f, %.2f in the room's light alone, %.2f painted)" % [paint.to_html(false), seen.s, plain.s, paint.s])
	var lamp := FoeLight.lit(Color("1fd6da"), "sunken", "drowned_warden")
	check(lamp.s > 0.85 and lamp.v > 0.85, "his lamp shines (%s)" % lamp)
	check(FoeLight.accent_at(Color("70d2a4"), "drowned_warden") == 0.0, "his brightest verdigris is not taken for it")


## The Bark Knight Captain is bark, not leaf (pass 818): the haze of the Boughs is their leaves'
## own green, and his dark brown sank into it until he was olive from crown to boot.
func test_the_captains_bark_stays_brown_among_the_leaves() -> void:
	var img := (Sheet.get_sheet("bark_captain").tex as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	var at := Rect2i(Sheet.region("bark_captain", "idle", 0))
	var bark := 0
	var kept := 0
	var lost := 0
	for y in range(at.position.y, at.end.y):
		for x in range(at.position.x, at.end.x):
			var c := img.get_pixel(x, y)
			if c.a < 0.5 or c.v < 0.2 or c.v > 0.55 or c.h * 360.0 > 45.0:
				continue
			bark += 1
			kept += int(FoeLight.lit(c, "boughs", "bark_captain").h * 360.0 < 40.0)
			lost += int(FoeLight.lit(c, "boughs").h * 360.0 < 40.0)
	check(bark > 1500 and kept > bark * 0.95, "his bark is brown in the Yard (%d of %d px)" % [kept, bark])
	check(lost < kept, "which the zone's light alone would not leave it (%d)" % lost)


## The Clockwork Alpha is old brass in a dark den, not a loud orange (pass 821, 12.240), and his plates
## keep their planes: the tones of his brass stay as far apart as they were painted, near enough.
func test_the_alphas_brass_belongs_to_his_den() -> void:
	var img := (Sheet.get_sheet("clockwork_alpha").tex as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	var at := Rect2i(Sheet.region("clockwork_alpha", "idle", 0))
	var painted: Array[Color] = []
	for y in range(at.position.y, at.end.y):
		for x in range(at.position.x, at.end.x):
			var c := img.get_pixel(x, y)
			if c.a > 0.5 and c.v > 0.45 and c.s > 0.4 and absf(c.h * 360.0 - 35.0) < 20.0:
				painted.append(c)
	var loud := 0.0
	var seen := 0.0
	var off := 0
	var tones: Array[float] = []
	for c in painted:
		var l := FoeLight.lit(c, "vorrhallow", "clockwork_alpha")
		loud += c.s * c.v
		seen += l.s * l.v
		off += int(_hue_gap(l, c) > 15.0)
		tones.append(FoeLight.luma(l))
	tones.sort()
	var n := maxi(painted.size(), 1)
	check(painted.size() > 1500 and seen < loud * 0.62, "his brass is far quieter than its paint (%.2f of %.2f, %d px)" % [seen / n, loud / n, painted.size()])
	check(off < n * 0.05, "it is still brass (%d px off its hue)" % off)
	if not tones.is_empty():
		var low := tones[int(tones.size() * 0.1)]
		var high := tones[int(tones.size() * 0.9)]
		check(high - low > 0.17 and high > 0.42, "and its planes stand apart (%.2f to %.2f)" % [low, high])


## The Gloamweaver parts from the fog by value (pass 798, 12.220): she was one pale grey, legs,
## body, silk and face. Her body is dark, her legs are bone, and her eyes burn on her face.
func test_the_widow_is_dark_with_bone_legs_and_lit_eyes() -> void:
	var img := (Sheet.get_sheet("gloamweaver").tex as Texture2D).get_image()
	var s := Sheet.get_sheet("gloamweaver")
	for anim: String in s.animations:
		var cell := Sheet.region("gloamweaver", anim, 0)
		var dark := 0
		var bone := 0
		var eyes := 0
		var all := 0
		var body := 0.0
		var washed := 0.0
		var shade := 0
		for y in range(int(cell.position.y), int(cell.end.y)):
			for x in range(int(cell.position.x), int(cell.end.x)):
				var c := img.get_pixel(x, y)
				if c.a < 0.5:
					continue
				all += 1
				var seen := FoeLight.luma(FoeLight.lit(c, "haar", "gloamweaver"))
				dark += 1 if seen < 0.22 else 0
				bone += 1 if seen > 0.45 else 0
				if FoeLight.luma(c) > 0.1 and FoeLight.luma(c) < 0.35:
					shade += 1
					body += seen
					washed += FoeLight.luma(FoeLight.lit(c, "haar"))
				eyes += 1 if FoeLight.accent_at(c, "gloamweaver") > 0.5 else 0
		check(dark > all * 0.35, "%s: her body is dark in her room (%d of %d px)" % [anim, dark, all])
		check(shade > 0 and body < washed * 0.8, "%s: the room's light alone would lift it back to the fog (%.2f, %.2f)" % [anim, body / maxi(shade, 1), washed / maxi(shade, 1)])
		check(bone > all * 0.12, "%s: and her legs are bone (%d)" % [anim, bone])
		if anim == "dropped":
			check(eyes == 0, "fallen, her eyes are shut (%d)" % eyes)
		else:
			check(eyes >= 8 and eyes < 40, "%s: her eyes are lit, and nothing else of her is (%d px)" % [anim, eyes])
	# Her face is the palest thing on her: round her eyes, against her legs (pass 799).
	var idle := Sheet.region("gloamweaver", "idle", 0)
	var face := 0.0
	var faces := 0
	var rest := 0.0
	var rests := 0
	for y in int(idle.size.y):
		for x in int(idle.size.x):
			var c := img.get_pixel(int(idle.position.x) + x, int(idle.position.y) + y)
			if c.a < 0.5 or FoeLight.luma(c) < 0.4 or FoeLight.accent_at(c, "gloamweaver") > 0.5:
				continue
			if Rect2(122, 100, 16, 16).has_point(Vector2(x, y)):
				face += FoeLight.luma(c)
				faces += 1
			else:
				rest += FoeLight.luma(c)
				rests += 1
	check(faces >= 20 and rests > 0 and face / maxi(faces, 1) > rest / maxi(rests, 1) + 0.03, "her face is paler than her legs (%.2f, %.2f, %d px)" % [face / maxi(faces, 1), rest / maxi(rests, 1), faces])
	check(FoeLight.accent_at(Gloamweaver.LAMP, "gloamweaver") == 0.0, "her lanterns are not taken for her eyes")


## Her body is a few flat planes (pass 800, 12.222), not fine scratches on black: most dark
## pixels match the one beside them, and more than two values show.
func test_the_widows_body_is_planes_and_not_scratches() -> void:
	var img := (Sheet.get_sheet("gloamweaver").tex as Texture2D).get_image()
	for anim: String in Sheet.get_sheet("gloamweaver").animations:
		var cell := Sheet.region("gloamweaver", anim, 0)
		var pairs := 0
		var jumps := 0
		var tones := {}
		for y in range(int(cell.position.y), int(cell.end.y)):
			for x in range(int(cell.position.x), int(cell.end.x) - 1):
				var a := img.get_pixel(x, y)
				var b := img.get_pixel(x + 1, y)
				if a.a < 0.5 or b.a < 0.5 or FoeLight.luma(a) > 0.4 or FoeLight.luma(b) > 0.4 or a.b < a.g + 0.03:
					continue
				pairs += 1
				jumps += 1 if absf(FoeLight.luma(a) - FoeLight.luma(b)) > 0.045 else 0
				tones[snappedf(FoeLight.luma(a), 0.06)] = int(tones.get(snappedf(FoeLight.luma(a), 0.06), 0)) + 1
		check(jumps < pairs * 0.33, "%s: her body is calm (%d jumps in %d)" % [anim, jumps, pairs])
		var broad := 0
		for k: float in tones:
			broad += 1 if tones[k] > pairs * 0.08 else 0
		check(broad >= 3, "%s: and has planes (%d values)" % [anim, broad])
