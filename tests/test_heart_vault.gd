extends TestSuite
## HeartVault (pass 883, design bible 12.308): the Heart's arena was "flat, empty, and blurry", under a
## ruled ceiling. Two stems and the roots of the vault part it into three bays, and the flower that
## hangs in each is what lights it.


func _palette() -> Dictionary:
	var out := {}
	for c: String in JSON.parse_string(FileAccess.get_file_as_string("res://art/palette/master.json")).colors:
		out[c.lstrip("#").to_lower()] = true
	return out


func _heart() -> Array:
	TimeStop.reset()
	var w := make_world({}, "evercrown/heart")
	await frames(3)
	var h: EvilHeart = null
	var v: HeartVault = null
	w.player.teleport(cell_feet(14, 20))
	for i in 360:
		await frames(1)
		w.player.hp = w.player.max_hp
		h = runner.get_tree().get_first_node_in_group("boss") as EvilHeart
		if h != null and h.state == "float":
			break
	for n in w.room.get_children():
		if n is HeartVault:
			v = n
	return [w, h, v]


func test_the_vault_fills_its_chamber_and_stays_behind_what_is_played() -> void:
	var s: Array = await _heart()
	var w: World = s[0]
	var h: EvilHeart = s[1]
	var v: HeartVault = s[2]
	if not check(v != null, "the Heart's room has its vault"):
		return
	var middle := v.global_position + Vector2(HeartVault.AXIS, 0)
	check(middle.distance_to(Vector2(h.arena.get_center().x, h.arena.end.y)) < 1.0, "it stands on the floor at the arena's middle (%s)" % middle)
	check(HeartVault.ROOM == h.arena.size, "and its haze fills the arena (%s)" % h.arena.size)
	check(v.z_index < h.z_index and v.z_index < w.room.tiles.z_index, "the stems stand behind the Heart and the floor")
	check(v.vault.z_index == w.room.tiles.z_index and v.get_index() > w.room.tiles.get_index(), "the vault's roots lie over the ceiling")
	check(w.player.z_index == v.vault.z_index and w.player.get_index() > v.get_index(), "and under the hero")
	# The roots cover the ceiling's ruled edge the whole way across.
	var img := HeartVault.ART.get_image()
	var edge := int((HeartVault.STEMS * 2.0 + HeartVault.VAULT_TOP - h.arena.size.y) * HeartVault.DENSITY)
	var bare := 0
	for x in range(32, img.get_width() - 32):
		bare += 1 if img.get_pixel(x, edge).a == 0.0 else 0
	check(bare < img.get_width() / 50, "no stretch of the ceiling's edge shows through them (%d px)" % bare)
	# Each flower hangs in its own bay, clear of the stems.
	for i in 3:
		var l: HeartLight = h.lights[i]
		check(HeartVault.bay(l.global_position.x - middle.x) == i, "bud %d hangs in bay %d" % [i, i])
		check((v.global_position + HeartVault.mouth(i)).distance_to(l.global_position + HeartLight.MOUTH) < 1.0, "and the light comes from its mouth")


func test_an_open_flower_lights_its_own_bay_and_stands_back_from_a_blow() -> void:
	var s: Array = await _heart()
	var h: EvilHeart = s[1]
	var v: HeartVault = s[2]
	h._attack = 9999.0
	h._root = 9999.0
	await frames(20)
	var shut := v.levels()
	check(shut[0] == shut[1] and shut[1] == shut[2] and shut[0] > 0.1 and shut[0] < 0.5, "three shut buds let out a little light each (%s)" % [shut])
	h.lights[1].light()
	await frames(50)
	h._attack = 9999.0
	h._root = 9999.0
	await frames(20)
	var one := v.levels()
	check(one[1] > 0.95 and one[0] == shut[0] and one[2] == shut[2], "an open one floods its own bay and no other (%s)" % [one])
	h.phase = 2
	h.gather()
	await frames(20)
	var hushed := v.levels()
	check(hushed[1] < one[1] and hushed[1] > shut[1], "and stands back while a blow is on its way (%s)" % [hushed])
	h.phase = 1


func test_the_vault_is_on_the_palette_and_darker_than_what_is_played() -> void:
	var palette := _palette()
	var img := HeartVault.ART.get_image()
	var stems := int(HeartVault.STEMS * HeartVault.DENSITY)
	var vault := int(HeartVault.VAULT * HeartVault.DENSITY)
	check(img.get_size() == Vector2i(int(HeartVault.WIDE * HeartVault.DENSITY), (stems + vault) * 2), "its four pictures fill their places (%s)" % img.get_size())
	var rows := [[0, stems], [stems, stems], [stems * 2, vault], [stems * 2 + vault, vault]]
	for k in 4:
		var used := {}
		for y in range(int(rows[k][0]), int(rows[k][0]) + int(rows[k][1]), 3):
			for x in range(0, img.get_width(), 2):
				var tone := img.get_pixel(x, y)
				if tone.a > 0.0:
					used[tone] = true
		var top := 0.0
		var stray := 0
		for tone: Color in used:
			top = maxf(top, tone.v)
			stray += 1 if tone.a < 1.0 or not palette.has(tone.to_html(false)) else 0
		check(used.size() >= 3 and stray == 0, "picture %d is whole master palette tones (%d, %d stray)" % [k, used.size(), stray])
		if k % 2 == 0:
			check(top < 0.5, "its flesh is darker than the shelves (%.2f)" % top)
		else:
			check(top < EvilCore.LENS[-1].v, "and its light is under the eye's (%.2f)" % top)


## The light on the air falls away in clean steps, the same on both sides, and reaches no other bay's flower.
func test_the_flowers_light_falls_away_from_its_mouth() -> void:
	check(HeartVault.air(Vector2.ZERO) == 1.0 and HeartVault.air(Vector2(HeartVault.AIR_REACH.x, 0)) == 0.0, "full at the mouth and gone at its reach")
	var was := 2.0
	for x in range(0, HeartVault.AIR_REACH.x + 8, 8):
		var a := HeartVault.air(Vector2(x, 0))
		check(a <= was and a == HeartVault.air(Vector2(-x, 0)), "%d px off it is no brighter than nearer in" % x)
		was = a
	check(HeartVault.AIR_REACH.x < HeartVault.mouth(1).x - HeartVault.mouth(0).x, "and it stays this side of the next flower")
