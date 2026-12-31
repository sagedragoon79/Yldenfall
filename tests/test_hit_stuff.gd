extends TestSuite
## What a blow throws out of a foe says what the foe is made of, and is never lost in the
## foe's own color (bible 12.283, pass 858).

const ALL := [HitStuff.SOFT, HitStuff.METAL, HitStuff.WOOD, HitStuff.STONE, HitStuff.GLASS]


## Every script a blade can strike that is an `Enemy`, by name.
func _foes() -> Array[String]:
	var out: Array[String] = []
	for dir: String in ["res://scripts/enemies/", "res://scripts/bosses/"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".gd") and (load(dir + f) as Script).get_base_script() == (Enemy as Script):
				out.append(f.get_basename())
	return out


func test_every_foe_is_made_of_something() -> void:
	var foes := _foes()
	check(foes.size() >= 40, "the foes and guardians were found (%d)" % foes.size())
	for id in foes:
		check(HitStuff.OF.get(id, "") in ALL, "%s is made of something" % id)
	for id: String in HitStuff.OF:
		check(id in foes, "%s is a foe" % id)
	# A guardian's piece is made of what its guardian is.
	var boss := ClockworkHound.new()
	var piece := BossSegment.new()
	piece.boss = boss
	check(HitStuff.of(piece) == HitStuff.METAL and HitStuff.body(piece) == boss, "a guardian's piece is its guardian's stuff")
	piece.boss = null
	check(HitStuff.of(piece) == HitStuff.SOFT, "a piece with no guardian is soft")
	piece.free()
	boss.free()


func test_the_pieces_fill_and_keep_to_the_burst() -> void:
	var seen := {}
	for stuff: String in ALL:
		var shapes := 0
		var bad := 0
		var back := 0
		var far := 0
		for turn in 8:
			var v := Vector2.from_angle(TAU * turn / 8.0)
			for half: float in [2.0, 7.5, 12.0]:
				for large: bool in [true, false]:
					for p: Array in HitStuff.pieces(stuff, v * 30.0, v * 90.0, half, large):
						shapes += 1
						if Geometry2D.triangulate_polygon(p[0]).is_empty():
							bad += 1
						for at: Vector2 in p[0]:
							if at.dot(v) < 30.0 - half:
								back += 1
							if at.dot(v) > 90.0 + 60.0 * 0.12 + half:
								far += 1
		check(bad == 0, "%s: every piece fills, whichever way it is thrown (%d of %d did not)" % [stuff, bad, shapes])
		check(back == 0, "%s: none reaches back toward the foe" % stuff)
		check(far == 0, "%s: none reaches past the burst" % stuff)
		check((shapes == 0) == (stuff == HitStuff.SOFT), "%s: only a soft body keeps the torn spike" % stuff)
		var large_one := HitStuff.pieces(stuff, Vector2(30, 0), Vector2(90, 0), 7.5, true)
		seen[str(large_one)] = true
		# A chip in the air has a shape of its own too.
		var chip := HitStuff.chip(stuff, Vector2.ZERO, Vector2.RIGHT, 1.0)
		check(not Geometry2D.triangulate_polygon(chip).is_empty(), "%s: its chip fills" % stuff)
		seen["chip" + str(chip)] = true
	check(seen.size() == ALL.size() * 2, "no two kinds throw the same thing (%d looks)" % seen.size())


func test_a_warm_foe_throws_cold_force() -> void:
	for id: String in ["clockwork_hound", "bark_knight", "iron_dwarf", "seed_bomber"]:
		check(Enemy.sheet_warmth(id) >= Enemy.WARM_AT, "%s is painted warm (%.2f)" % [id, Enemy.sheet_warmth(id)])
	for id: String in ["thunder_beetle", "blinkhop", "shade_knight", "bog_puffcap"]:
		check(Enemy.sheet_warmth(id) < Enemy.WARM_AT, "%s is not (%.2f)" % [id, Enemy.sheet_warmth(id)])
	var hound := ClockworkHound.new()
	arena.add_child(hound)
	hound.set_physics_process(false)
	var knight := ShadeKnight.new()
	arena.add_child(knight)
	knight.set_physics_process(false)
	await frames(1)
	var off_brass := HitSpark.spawn(arena, Vector2(100, 100), Vector2.RIGHT, 1.0, 30.0, 40.0, hound)
	var off_steel := HitSpark.spawn(arena, Vector2(100, 100), Vector2.RIGHT, 1.0, 30.0, 40.0, knight)
	var plain := HitSpark.spawn(arena, Vector2(100, 100), Vector2.RIGHT)
	await frames(1)
	check(off_brass.cold and off_brass.stuff == HitStuff.METAL, "a blow on brass throws cold sparks")
	check(not off_steel.cold and off_steel.stuff == HitStuff.METAL, "one on a gray knight, amber ones")
	check(not plain.cold and plain.stuff == HitStuff.SOFT, "one on nothing in particular is as it was")
	for s: HitSpark in [off_brass, off_steel, plain]:
		check(s.burst_drawn == 1.0, "and each burst is drawn")
	check(off_brass.tones() == [HitSpark.COLD_CORE, HitSpark.COLD_HOT] and off_steel.tones() == [HitSpark.BURST_CORE, HitSpark.BURST_HOT], "in its own two tones")
	check(HitSpark.COLD_CORE.b > HitSpark.COLD_CORE.r + 0.1 and HitSpark.COLD_CORE.s < 0.4, "silver: cooler than the foe, paler than the arc's blue")
	var bark := HitSpark.tones_for(HitStuff.WOOD, true)
	check(bark[0].r > bark[0].b + 0.2 and bark[0].s < 0.5 and bark[1].v > bark[0].v, "bark shows pale sapwood, not ice (%s)" % [bark])
	# The spray off the contact turns cold with the burst.
	var warm := 0
	var lit := 0
	for f: Texture2D in HitSpark.cold_sheet(HitSpark.SHEET).frames:
		var img := f.get_image()
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				if c.a > 0.0:
					lit += 1
					if c.r > c.b + 0.02:
						warm += 1
	check(lit > 100 and warm == 0, "the spray is cold too (%d of %d pixels warm)" % [warm, lit])


func test_a_blows_chips_are_cut_from_the_foe() -> void:
	var hound := ClockworkHound.new()
	arena.add_child(hound)
	hound.set_physics_process(false)
	await frames(1)
	hound.max_hp = 99
	hound.hp = 99
	hound.take_hit(1, Vector2.RIGHT)
	check(hound.chips != null and hound.chips.stuff == HitStuff.METAL, "a brass hound sheds filings")
