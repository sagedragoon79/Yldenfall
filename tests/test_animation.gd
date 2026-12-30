extends TestSuite
## The player's sprite animation (design bible 12.4): the generated sheet, which
## animation plays for each action, and swing recovery.

const ARENA := [
	"####################",
	"#..................#",
	"#..................#",
	"#..................#",
	"#..................#",
	"#..................#",
	"#..................#",
	"####################",
]
const POSES := ["idle", "run", "rise", "apex", "fall", "dash", "wall", "attack_side", "attack_up",
	"attack_down", "drink", "block", "cast", "hurt", "death"]


func test_sheet_covers_every_pose() -> void:
	var d := PlayerVisual.data()
	var anims: Dictionary = d.animations
	var missing: Array[String] = []
	for pose: String in POSES:
		var names := ["slash1", "slash2", "slash3"] if pose == "attack_side" else [PlayerVisual.anim_for(null, pose)]
		for n: String in names:
			if not anims.has(n):
				missing.append(n)
	check(missing.is_empty(), "every pose has an animation (missing %s)" % [missing])
	var bad: Array[String] = []
	for n: String in anims:
		var a: Dictionary = anims[n]
		for f: Dictionary in a.frames:
			if not f.has("hand") or not f.has("neck"):
				bad.append(n)
		var swing: bool = n.begins_with("slash") or n == "strike_down"
		for f: Dictionary in a.frames:
			# A swing shows its blade: drawn from the frame's angle, or in the art (Autosprite).
			if swing != (f.has("blade") or f.has("art_blade")):
				bad.append(n)
		for i: Variant in a.seq:
			if int(i) >= a.frames.size():
				bad.append(n)
	check(bad.is_empty(), "frames carry hand and neck points, and blades only in swings (bad %s)" % [bad])
	var sheet := (load(PlayerVisual.SHEET) as Texture2D).get_image()
	var cell: Vector2 = d.cell
	check(sheet.get_width() >= int(d.columns) * cell.x and sheet.get_height() >= anims.size() * cell.y,
		"the sheet is big enough for every row")


## Pass 185: the hero's sheet is bare-headed and the Elven Helm is its own
## layer, so every frame marks the crown of the head (found in the pixels on
## import), and the sheet's pixels really are there.
func test_every_hero_frame_marks_the_crown_for_the_helmet() -> void:
	var d := PlayerVisual.data()
	var sheet := (load(PlayerVisual.SHEET) as Texture2D).get_image()
	var cell: Vector2 = d.cell
	var origin: Vector2 = d.origin
	var den := float(d.get("density", 1))
	var bad: Array[String] = []
	for n: String in d.animations:
		var a: Dictionary = d.animations[n]
		for i in a.frames.size():
			var f: Dictionary = a.frames[i]
			if not f.has("head"):
				bad.append("%s:%d none" % [n, i])
				continue
			var at := Vector2(i * cell.x, int(a.row) * cell.y) + origin + Vector2(f.head[0], f.head[1]) * den
			# The crown is the top of something solid: the sheet is opaque just under it.
			var solid := false
			for dy in range(0, 6):
				solid = solid or sheet.get_pixelv(at + Vector2(0, dy)).a > 0.5
			if not solid or (n != "death" and float(f.head[1]) > -30.0):
				bad.append("%s:%d %s" % [n, i, f.head])
	check(bad.is_empty(), "every frame marks a crown on the head (bad %s)" % [bad])
	GameState.new_game()
	GameState.data.equipment.helmet = "elven_helm"
	var room := make_room(["#####", "#...#", "#####"])
	var p := make_player(room, Vector2i(2, 1))
	await frames(2)
	check(p.visual.frame_info().has("head"), "the drawn frame carries its crown")
	GameState.new_game()


func test_the_master_palette_has_muted_ramps_and_a_pixellab_copy() -> void:
	# Bible 12.2 (passes 506, 780): 13 ramps of 8, four of them muted and the last cool neutrals, and master.json carries
	# the same colours in order for PixelLab's target_palette.
	var colors: Array = []
	var ramps := {}
	for line in FileAccess.get_file_as_string("res://art/palette/master.gpl").split("
"):
		var parts := line.replace("	", " ").strip_edges().split(" ", false)
		if parts.size() >= 4 and parts[0].is_valid_int():
			colors.append("#%02x%02x%02x" % [int(parts[0]), int(parts[1]), int(parts[2])])
			ramps[parts[3].get_slice("-", 0)] = true
	check(colors.size() == 104 and ramps.size() == 13, "the master palette is 13 ramps of 8 (%d colours, %d ramps)" % [colors.size(), ramps.size()])
	for ramp in ["umber", "ash", "moss", "ochre"]:
		check(ramps.has(ramp), "the master palette has the muted %s ramp" % ramp)
	# The cool neutrals (Sean, 2026-12-21): last, and nearly grey at every step.
	check(ramps.keys().back() == "slate", "the new ramp goes at the end, so no older name moves")
	for hex: String in colors.slice(-8):
		var c := Color(hex)
		check(maxf(c.r, maxf(c.g, c.b)) - minf(c.r, minf(c.g, c.b)) <= 0.1 and c.b >= c.r, "slate is a cool neutral (%s)" % hex)
	var target = JSON.parse_string(FileAccess.get_file_as_string("res://art/palette/master.json"))
	check(target is Dictionary and target.get("colors", []) == colors, "master.json lists the master colours in order for PixelLab")


func test_sheets_use_the_master_palette() -> void:
	var allowed := {}
	for line in FileAccess.get_file_as_string("res://art/palette/master.gpl").split("\n"):
		var parts := line.replace("\t", " ").strip_edges().split(" ", false)
		if parts.size() >= 3 and parts[0].is_valid_int():
			allowed[Color8(int(parts[0]), int(parts[1]), int(parts[2])).to_rgba32()] = true
	var bad: Array[String] = []
	var count := 0
	for file in DirAccess.get_files_at(Sheet.DIR):
		if not file.ends_with(".json"):
			continue
		count += 1
		var img := (load(Sheet.DIR + file.trim_suffix(".json") + ".png") as Texture2D).get_image()
		img.decompress()
		if Sheet.get_sheet(file.trim_suffix(".json")).get("own_palette", false):
			# HD characters keep their own small palette (12.2); still a limited, pixel-art one.
			var seen := {}
			for y in img.get_height():
				for x in img.get_width():
					var c: Color = img.get_pixel(x, y)
					if c.a > 0.0:
						seen[Color(c.r, c.g, c.b, 1.0).to_rgba32()] = true
			if seen.size() > 96:
				bad.append("%s (%d colors)" % [file, seen.size()])
			continue
		var off := 0
		for y in img.get_height():
			for x in img.get_width():
				var c: Color = img.get_pixel(x, y)
				if c.a > 0.0 and not allowed.has(Color(c.r, c.g, c.b, 1.0).to_rgba32()):
					off += 1
		if off > 0:
			bad.append("%s (%d px)" % [file, off])
	check(count >= 4 and bad.is_empty(), "every character sheet is on the master palette (%d sheets; off: %s)" % [count, bad])


func test_cast_has_sheets() -> void:
	var want := {"blinkhop": ["idle", "windup", "hop"], "hornet": ["fly", "windup", "swoop"],
		"rot_dwarf": ["walk", "windup", "swing", "recover", "stagger"], "sap_spitter": ["idle", "windup", "spit"], "grub_lump": ["crawl", "windup", "drop"],
		"iron_dwarf": ["walk", "windup", "slam", "stuck", "recover", "stagger"],
		"gear_bat": ["roost", "fly", "windup", "bare", "stagger"],
		"foreman": ["idle", "walk", "pound_tell", "pound", "charge_tell", "charge", "stunned", "throw_tell", "throw", "recover"]}
	var missing: Array[String] = []
	for sheet: String in want:
		for anim: String in want[sheet]:
			if not Sheet.exists(sheet) or not Sheet.has_anim(sheet, anim):
				missing.append(sheet + ":" + anim)
	for npc_id: String in GameData.table("npcs"):
		if not Sheet.exists("npc_" + npc_id):
			missing.append("npc_" + npc_id)
	check(missing.is_empty(), "every enemy state and every person has a sheet (missing %s)" % [missing])
	check(Sheet.info("blinkhop", "idle", 0).has("eye"), "the Blinkhop's frames mark its eye for the pupil")
	check(Sheet.info("sap_spitter", "windup", 1).has("mouth"), "the Sap Spitter's frames mark its mouth for the glob")


func test_combo_plays_three_swings() -> void:
	var room := make_room(ARENA)
	var p := make_player(room, Vector2i(3, 6))
	await frames(6)
	var seen: Array[String] = []
	var first: Array[int] = []
	for i in 3:
		p.input.attack_pressed = true
		await frames(2)
		seen.append(p.visual.anim)
		first.append(p.visual.frame)
		await frames(int(p.combat.combo_cooldowns[i] * 60.0))
	check(seen == ["slash1", "slash2", "slash3"], "the combo plays each swing (%s)" % [seen])
	check(first == [0, 0, 0], "each swing starts on its strike frame (%s)" % [first])


func test_swing_recovery_holds_then_returns_to_idle() -> void:
	var room := make_room(ARENA)
	var p := make_player(room, Vector2i(3, 6))
	await frames(6)
	p.input.attack_pressed = true
	await frames(int(p.tuning.slash_active * 60.0) + 2)
	check(not p.is_attacking and p.visual.anim == "slash1", "the recovery frames play after the hitbox ends (%s)" % p.visual.anim)
	await frames(20)
	check(p.visual.anim == "idle", "then back to idle (%s)" % p.visual.anim)


func test_actions_pick_their_animations() -> void:
	var room := make_room(ARENA)
	var p := make_player(room, Vector2i(3, 6))
	await frames(6)
	p.input.move_x = 1
	await frames(12)
	var run_frame := p.visual.frame
	await frames(6)
	check(p.visual.anim == "run" and p.visual.frame != run_frame, "running animates (%s %d)" % [p.visual.anim, p.visual.frame])
	p.input.move_x = 0
	p.input.attack_pressed = true
	p.input.up = true
	await frames(2)
	check(p.visual.anim == "slash_up", "up slash (%s)" % p.visual.anim)
	p.input.up = false
	await frames(30)
	p.take_damage(1, false, -1)
	await frames(2)
	check(p.visual.anim == "hurt", "hurt (%s)" % p.visual.anim)
	await frames(30)
	check(p.visual.anim != "hurt", "the hurt pose is brief (%s)" % p.visual.anim)


func test_death_plays_the_collapse() -> void:
	var room := make_room(ARENA)
	var p := make_player(room, Vector2i(3, 6))
	await frames(6)
	p.take_damage(p.hp, false, -1)
	await frames(30)
	check(p.dead and p.visual.anim == "death" and p.visual.visible, "the elf collapses where they fell (%s)" % p.visual.anim)
	check(p.visual.frame > 0, "the collapse plays through (frame %d)" % p.visual.frame)


func test_scarf_hangs_from_the_neck() -> void:
	var room := make_room(ARENA)
	var p := make_player(room, Vector2i(3, 6))
	await frames(6)
	p.input.dash_pressed = true
	await frames(3)
	var neck := p.visual.neck_position()
	check(p.scarf.anchor().distance_to(neck) < 4.0, "the scarf follows the frame's neck (%s vs %s)" % [p.scarf.anchor(), neck])
	check(p.scarf.visible == Sheet.flag("player", "scarf", true), "the scarf shows only when the sheet asks for it")


func test_dense_sheets_keep_world_size() -> void:
	var one := Sheet.dest_rect("player")
	Sheet._cache["test_dense"] = {"cell": Vector2(128, 128), "origin": Vector2(64, 122), "density": 2.0}
	var two := Sheet.dest_rect("test_dense")
	Sheet._cache.erase("test_dense")
	check(two == Rect2(-32, -61, 64, 64), "a density-2 cell covers half its pixels in the world (%s)" % two)
	var d := PlayerVisual.data()
	check(one.size == (d.cell as Vector2) / float(d.density), "the player sheet keeps its world size at its density (%s)" % one)


func test_a_worn_blade_swings_from_its_own_clips() -> void:
	# Swords are drawn into the attacks (design bible 13.5): with any blade but
	# the Short Sword, a set's attacks play from "<set>_<blade>"; the rest of
	# its clips stay the set's own.
	# The armor sets, under the one-body hero (hero128) that wears them all for now.
	PlayerVisual.one_body = false
	for sheet in ["hero_base", "hero_leather", "hero_riveted", "hero_plate", "hero_battle", "hero_battle_helm"]:
		for blade: String in PlayerVisual.BLADE_SHEETS.values():
			for clip in PlayerVisual.BLADE_CLIPS:
				check(Sheet.has_anim(sheet + "_" + blade, clip), "%s_%s has %s" % [sheet, blade, clip])
	GameState.data.equipment["armor"] = "full_plate"
	GameState.data.equipment["blade"] = "long_sword"
	var room := make_room(ARENA)
	var p := make_player(room, Vector2i(3, 6))
	await frames(6)
	check(p.visual.sheet == "hero_plate" and p.visual.anim == "idle", "idle is the set's own (%s %s)" % [p.visual.sheet, p.visual.anim])
	p.input.attack_pressed = true
	await frames(2)
	check(p.visual.anim == "slash1" and p.visual.sheet == "hero_plate_long_sword", "the Wayfarer's Sword swings from its clips (%s %s)" % [p.visual.sheet, p.visual.anim])
	await frames(40)
	GameState.data.equipment["blade"] = "short_sword"
	p.input.attack_pressed = true
	await frames(2)
	check(p.visual.anim == "slash1" and p.visual.sheet == "hero_plate", "the Short Sword is the set's own (%s %s)" % [p.visual.sheet, p.visual.anim])
	GameState.data.equipment["armor"] = ""
	PlayerVisual.one_body = true


func test_a_worn_shield_is_drawn_into_the_block() -> void:
	# Shields are drawn into the block pose (design bible 13.5): with a shield on,
	# a set blocks from "<set>_<shield>" and the code-drawn shield is not added.
	# The armor sets, under the one-body hero (hero128) that wears them all for now.
	PlayerVisual.one_body = false
	for sheet in ["hero_base", "hero_leather", "hero_riveted", "hero_plate", "hero_battle", "hero_battle_helm"]:
		for shield: String in PlayerVisual.SHIELD_SHEETS:
			check(Sheet.has_anim(sheet + "_" + shield, "block"), "%s_%s has block" % [sheet, shield])
	GameState.data.equipment["armor"] = "leather_armor"
	GameState.data.equipment["shield"] = "large_shield"
	var room := make_room(ARENA)
	var p := make_player(room, Vector2i(3, 6))
	await frames(6)
	p.input.block_held = true
	await frames(3)
	check(p.is_blocking, "the hero blocks")
	check(p.visual.anim == "block" and p.visual.sheet == "hero_leather_large_shield", "the block plays from the shield's clip (%s %s)" % [p.visual.sheet, p.visual.anim])
	check(p.visual.shield_drawn(), "its art holds the shield, so none is drawn over it")
	p.input.block_held = false
	await frames(2)
	GameState.data.equipment["armor"] = ""
	GameState.data.equipment["shield"] = "magic_shield"
	p.input.block_held = true
	await frames(3)
	check(p.visual.sheet == "hero_base_magic_shield", "unarmored, the base set holds it (%s)" % p.visual.sheet)
	p.input.block_held = false
	await frames(2)
	PlayerVisual.body_sets = false
	p.input.block_held = true
	await frames(3)
	check(p.visual.sheet == "player" and not p.visual.shield_drawn(), "the old hero holds the drawn shield (%s)" % p.visual.sheet)
	p.input.block_held = false
	PlayerVisual.body_sets = true
	GameState.data.equipment["shield"] = ""
	PlayerVisual.one_body = true


## Design bible 12.273: the 128 px hero holds the shield he wears, painted, over his shield fist
## in every frame of the guard and the catch, and no dye reaches it.
func test_the_hero_holds_the_shield_he_wears() -> void:
	var tall := {}
	for shield: String in PlayerVisual.SHIELD_SHEETS:
		GameState.data.equipment["shield"] = shield
		var art := PlayerVisual.hero_shield()
		check(art != null, "%s is painted for the hero" % shield)
		if art == null:
			continue
		tall[shield] = art.get_height()
		var img := art.get_image()
		var keyed := 0
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				if c.a > 0.0 and c.s > 0.5 and ((c.h >= 0.25 and c.h <= 0.42) or (c.h >= 0.72 and c.h <= 0.9 and c.v > 0.35)):
					keyed += 1
		check(keyed == 0, "no texel of %s takes a dye (%d)" % [shield, keyed])
		for anim: String in ["block", "parry"]:
			for f: Dictionary in Sheet.get_sheet(PlayerVisual.HERO_SHEET).animations[anim].frames:
				check(f.has("off"), "%s marks the shield fist on every frame" % anim)
				var fist := Vector2(f.off[0], f.off[1])
				check(PlayerVisual.shield_rect(art, fist).has_point(fist), "%s covers the fist in %s" % [shield, anim])
	check(tall["large_shield"] > tall["magic_shield"] and tall["magic_shield"] > tall["small_shield"], "the kite is the tallest and the buckler the smallest (%s)" % tall)
	# The fist holds still once the guard is up: no jump between its last frames.
	var last: Array = Sheet.get_sheet(PlayerVisual.HERO_SHEET).animations["block"].frames
	check(absf(last[-1].off[0] - last[-2].off[0]) <= 2.0, "the raised shield doesn't jump (%s to %s)" % [last[-2].off, last[-1].off])
	GameState.data.equipment["shield"] = ""
	check(PlayerVisual.hero_shield() == null, "with none worn there is none to draw")


func test_a_rune_dagger_throw_plays_its_flick() -> void:
	# The Rune Dagger's throw (design bible 13.5): each set flicks it forward, or
	# up when thrown up, over the legs' poses; the old hero has no flick.
	# The armor sets, under the one-body hero (hero128) that wears them all for now.
	PlayerVisual.one_body = false
	for sheet in ["hero_base", "hero_leather", "hero_riveted", "hero_plate", "hero_battle", "hero_battle_helm"]:
		for clip in ["throw", "throw_up"]:
			check(Sheet.has_anim(sheet, clip), "%s has %s" % [sheet, clip])
			# Flicked from the left hand, so each blade's sheet has it too, the sword kept in hand.
			for blade: String in PlayerVisual.BLADE_SHEETS.values():
				check(Sheet.has_anim(sheet + "_" + blade, clip), "%s_%s has %s" % [sheet, blade, clip])
	GameState.data.equipment["armor"] = "full_plate"
	var held := String(GameState.data.equipment.get("blade", ""))
	GameState.data.equipment["blade"] = "short_sword"
	var room := make_room(ARENA)
	var p := make_player(room, Vector2i(3, 6))
	p.abilities["rune_dagger"] = true
	await frames(6)
	p.input.throw_pressed = true
	await frames(2)
	p.input.throw_pressed = false
	check(p.visual.anim == "throw" and p.visual.sheet == "hero_plate", "the forward flick plays (%s %s)" % [p.visual.sheet, p.visual.anim])
	await frames(30)
	GameState.data.equipment["blade"] = "long_sword"
	p.throw_dagger()
	await frames(2)
	check(p.visual.anim == "throw" and p.visual.sheet == "hero_plate_long_sword", "with the Wayfarer's Sword kept in hand (%s %s)" % [p.visual.sheet, p.visual.anim])
	GameState.data.equipment["blade"] = held
	await frames(30)
	check(p.visual.anim == "idle", "and gives way to the idle when done (%s)" % p.visual.anim)
	p.input.up = true
	p.throw_dagger()
	await frames(2)
	p.input.up = false
	check(p.visual.anim == "throw_up", "thrown up, the flick goes up (%s)" % p.visual.anim)
	await frames(30)
	PlayerVisual.body_sets = false
	p.throw_dagger()
	await frames(2)
	check(p.visual.sheet == "player" and p.visual.anim == "idle", "the old hero just stands (%s %s)" % [p.visual.sheet, p.visual.anim])
	PlayerVisual.body_sets = true
	GameState.data.equipment["armor"] = ""
	for d in runner.get_tree().get_nodes_in_group("projectile"):
		d.free()
	PlayerVisual.one_body = true


func test_armor_picks_its_body_set() -> void:
	# Paper doll (design bible 13.4): each armor has a body sheet of its own,
	# with the same clips, and anchors for the layers drawn over it.
	# The armor sets, under the one-body hero (hero128) that wears them all for now.
	PlayerVisual.one_body = false
	var bad: Array[String] = []
	var sheets: Array = PlayerVisual.ARMOR_SHEETS.values() + PlayerVisual.HELMED_SHEETS.values()
	for sheet: String in sheets:
		if not Sheet.exists(sheet):
			bad.append(sheet + " missing")
			continue
		var d := Sheet.get_sheet(sheet)
		var img := (load(Sheet.DIR + sheet + ".png") as Texture2D).get_image()
		var den := float(d.get("density", 1))
		for anim: String in ["idle", "walk", "run"]:
			if not Sheet.has_anim(sheet, anim):
				bad.append(sheet + ":" + anim)
				continue
			var a: Dictionary = d.animations[anim]
			for i in a.frames.size():
				var f: Dictionary = a.frames[i]
				for key: String in ["hand", "neck", "head", "back"]:
					if not f.has(key):
						bad.append("%s:%s no %s" % [sheet, anim, key])
				if not f.has("head"):
					continue
				# The head point is the crown the helmet sits on: the sheet is solid just under it.
				var at := Vector2(i * d.cell[0], int(a.row) * d.cell[1]) + Vector2(d.origin[0], d.origin[1]) + Vector2(f.head[0], f.head[1]) * den
				var solid := false
				for dy in range(0, 6):
					solid = solid or img.get_pixelv(at + Vector2(0, dy)).a > 0.5
				if not solid:
					bad.append("%s:%s:%d crown %s" % [sheet, anim, i, f.head])
	check(bad.is_empty(), "every armor has idle, walk and run with hand, neck, head (on the crown) and back points (%s)" % [bad])
	# The Elven Helm is cut from the PixelLab helmed elf, a little wider than the head at the 2x density.
	var helm := PlayerVisual.HELMET.get_size()
	check(helm.x >= 16 and helm.x <= 26 and helm.y >= 16 and helm.y <= 28, "the helmet layer is a head-sized sprite (%s)" % helm)
	var room := make_room(ARENA)
	var p := make_player(room, Vector2i(3, 6))
	await frames(6)
	check(p.visual.sheet == "hero_base" and p.visual.anim == "idle", "no armor: the base body (%s)" % p.visual.sheet)
	var info := p.visual.frame_info()
	var head: Array = info.head
	var hand: Array = info.hand
	check(head[1] < -38 and head[1] > -50 and hand[1] < -14 and hand[1] > -32, "the head is up top and the hand at the hip (%s, %s)" % [head, hand])
	GameState.data.equipment.armor = "full_plate"
	await frames(2)
	check(p.visual.sheet == "hero_plate", "Knight's Plate swaps the body (%s)" % p.visual.sheet)
	p.input.move_x = 1
	await frames(12)
	check(p.visual.anim == "run" and p.visual.sheet == "hero_plate", "and runs in it (%s %s)" % [p.visual.anim, p.visual.sheet])
	p.input.move_x = 0
	await frames(20)
	p.input.block_held = true
	await frames(4)
	check(p.visual.anim == "block" and p.visual.sheet == PlayerVisual.SHEET_NAME, "a clip the set lacks plays from the old sheet (%s %s)" % [p.visual.anim, p.visual.sheet])
	p.input.block_held = false
	# The Elven Plate worn with the Elven Helm has a body of its own, drawn helmed.
	GameState.data.equipment.armor = "elven_plate"
	GameState.data.equipment.helmet = "elven_helm"
	p.input.jump_pressed = false
	p.input.jump_held = false
	await frames(90)
	check(p.visual.sheet == "hero_battle_helm", "Elven Plate and Elven Helm: the helmed body (%s %s)" % [p.visual.anim, p.visual.sheet])
	GameState.data.equipment.helmet = ""
	await frames(2)
	check(p.visual.sheet == "hero_battle", "the helmet off: the bare-headed Elven Plate (%s)" % p.visual.sheet)
	GameState.data.equipment.armor = ""
	PlayerVisual.one_body = true



func test_the_hood_is_down_in_town_and_up_outside() -> void:
	# The cloak layer (design bible 13.4): its hood is up out in the world,
	# down in a town, and down under a helmet. Every PixelLab set draws its
	# cloak in, in key green (13.5), so over them the layer is not drawn.
	# The armor sets, under the one-body hero (hero128) that wears them all for now.
	PlayerVisual.one_body = false
	GameState.data.equipment["armor"] = "leather_armor"
	var wild := make_room(ARENA)
	var p := make_player(wild, Vector2i(3, 6))
	await frames(10)
	for set: String in PlayerVisual.ARMOR_SHEETS.values() + PlayerVisual.HELMED_SHEETS.values():
		check(Sheet.flag(set, "cloak", false) and Sheet.flag(set, "key_cloak", false), "%s draws its cloak in, in key green" % set)
	check(not wild.is_town() and p.cloak.hood == 1.0 and not p.cloak.shown(), "out in the world the hood is up, and the layer hides over the set")
	var town := make_room(ARENA)
	town.position = Vector2(0, 400)
	town._people = 1
	p.reparent(town)
	await frames(6)
	check(town.is_town() and p.cloak.hood > 0.0 and p.cloak.hood < 1.0, "in a town it comes down, not at once (%.2f)" % p.cloak.hood)
	await frames(int(Cloak.HOOD_TIME * 60.0) + 2)
	check(p.cloak.hood == 0.0, "and stays down")
	p.reparent(wild)
	GameState.data.equipment["helmet"] = "elven_helm"
	await frames(int(Cloak.HOOD_TIME * 60.0) + 2)
	check(p.cloak.hood == 0.0, "under a helmet it stays down outside too")
	GameState.data.equipment["helmet"] = ""
	await frames(int(Cloak.HOOD_TIME * 60.0) + 2)
	check(p.cloak.hood == 1.0, "and goes up again without it")
	var hem: Vector2 = p.cloak._inner[Cloak.SEGMENTS]
	check(hem.y > p.global_position.y - 12.0 and hem.y <= p.global_position.y, "the cape hangs to the ankles (%s, feet %s)" % [hem, p.global_position])
	p.input.block_held = true
	await frames(4)
	check(not p.cloak.shown(), "a clip from the ranger's sheet draws its own cloak too")
	p.input.block_held = false
	GameState.data.equipment["armor"] = ""
	PlayerVisual.one_body = true


## The PixelLab hero (design bible 13.5): the Delver's Pick is drawn on a pogo,
## its iron head reaching under the feet into the strike's hitbox, and the blow
## plays out over the bounce (a pogo ends the attack the frame it lands).
func test_the_delvers_pick_pogo_reaches_under_the_feet_and_plays_out() -> void:
	var s := Sheet.get_sheet("hero_base")
	check(Sheet.has_anim("hero_base", "strike_down"), "the base hero has a Delver's Pick pogo")
	var img := (s.tex as Texture2D).get_image()
	var cell: Vector2 = s.cell
	var origin: Vector2 = s.origin
	var den := float(s.density)
	var a: Dictionary = s.animations["strike_down"]
	var deepest := 0.0
	for i in a.frames.size():
		for y in range(int(origin.y), int(cell.y)):
			for x in range(int(cell.x)):
				if img.get_pixel(int(i * cell.x) + x, int(a.row * cell.y) + y).a > 0.5:
					deepest = maxf(deepest, (y - origin.y) / den)
	check(deepest >= 8.0 and deepest <= 24.0, "the Delver's Pick's head reaches under the feet, into the hitbox (%.1f px)" % deepest)
	GameState.new_game()
	var room := make_room(ARENA)
	var p := make_player(room, Vector2i(5, 2))
	p.global_position.y -= 40.0
	await frames(1)
	p.visual.anim = "strike_down"
	p.visual.anim_time = 0.0
	await frames(3)
	check(not p.is_attacking and p.visual.anim == "strike_down", "the blow plays on after the strike ends (%s)" % p.visual.anim)
	await frames(30)
	check(p.visual.anim != "strike_down", "and then gives way (%s)" % p.visual.anim)
	GameState.new_game()


## Bible 12.24 (pass 527): floor spikes read on any floor. A near-white rim/tip carries
## them over the dark zones (haar, evercrown) the grade flagged; a dark silhouette carries
## them over pale ones. All four tones stay on the master palette.
func test_floor_spikes_read_on_any_floor_and_stay_on_palette() -> void:
	var allowed := {}
	for line in FileAccess.get_file_as_string("res://art/palette/master.gpl").split("\n"):
		var parts := line.replace("\t", " ").strip_edges().split(" ", false)
		if parts.size() >= 3 and parts[0].is_valid_int():
			allowed[Color8(int(parts[0]), int(parts[1]), int(parts[2])).to_rgba32()] = true
	var tones := {"SILHOUETTE": Spikes.SILHOUETTE, "FACE": Spikes.FACE, "RIM": Spikes.RIM, "BASE": Spikes.BASE}
	var off: Array[String] = []
	for tone in tones:
		var col: Color = tones[tone]
		if not allowed.has(Color(col.r, col.g, col.b, 1.0).to_rgba32()):
			off.append("%s %s" % [tone, col.to_html(false)])
	check(off.is_empty(), "every spike tone is on the master palette (off: %s)" % [off])
	# A bright rim for dark floors, a dark silhouette for pale floors, and a wide spread
	# between them so the hazard separates whatever it sits on.
	var rim := Spikes.RIM.get_luminance()
	var sil := Spikes.SILHOUETTE.get_luminance()
	check(rim >= 0.80, "the spike rim/tip is near-white so it reads over a dark floor (%.2f)" % rim)
	check(sil <= 0.30, "the spike silhouette is dark so it reads over a pale floor (%.2f)" % sil)
	check(rim - sil >= 0.55, "the spike carries a wide value spread so it never sinks into its floor (%.2f)" % (rim - sil))


## Sean, 2026-11-28: the hero's sword is the Elven Short Sword, drawn as pixels in
## HeroSword at his own detail, with its grip under the fist and nothing undrawn.
func test_the_hero_sword_is_a_pixel_grid_held_at_the_grip() -> void:
	var w := HeroSword.ROWS[0].length()
	for row: String in HeroSword.ROWS:
		check(row.length() == w, "every row of the grid is %d pixels wide" % w)
		for c in row:
			check(c == "." or HeroSword.PALETTE.has(c), "every pixel's colour is in its palette (%s)" % c)
	var px := HeroSword.pixels()
	var grip := 0
	var tip := 0
	for at: Vector2i in px:
		if absf(at.x) <= (HeroSword.GRIP.y - HeroSword.GRIP.x) / 2.0:
			grip += 1
		tip = maxi(tip, at.x)
	check(grip == 0, "the grip, under the fist, is never drawn (%d pixels)" % grip)
	check(tip == roundi(HeroSword.LENGTH * HeroSword.DENSITY), "the tip is LENGTH from the fist (%.1f)" % HeroSword.LENGTH)
	check(HeroSword.pixels(4).size() > px.size(), "a longer blade (reach) adds rows")
	# It turns: the tip of a sword pointing down is below the fist.
	var t: Array = HeroSword._turned(90.0, 0)
	var img: Image = (t[0] as Texture2D).get_image()
	var pivot: Vector2 = t[1]
	check(img.get_used_rect().end.y > pivot.y + 20.0 and absf(img.get_used_rect().get_center().x - pivot.x) < 6.0, "turned 90 degrees, it points straight down")


## Sean, 2026-11-28: the sword didn't follow the arm. Every frame's fist is tracked
## (tools/art/track_hands.py), so a clip whose arm moves moves its fist too.
func test_the_hero_fist_follows_the_arm() -> void:
	for anim: String in ["idle", "walk", "hurt", "parry", "riposte"]:
		var hands := {}
		var frames: Array = Sheet.get_sheet(PlayerVisual.HERO_SHEET).animations[anim].frames
		for f: Dictionary in frames:
			hands[Vector2(f.hand[0], f.hand[1])] = true
		check(hands.size() > 1, "%s's fist moves over its %d frames (%d places)" % [anim, frames.size(), hands.size()])


## Every frame of `sheet`'s `anim`: its opaque bounds in world pixels, the number
## of 8-connected pieces it is drawn in, and the colours it uses (added to `colors`).
func _sheet_frames(sheet: String, anim: String, colors: Dictionary) -> Array[Dictionary]:
	var d := Sheet.get_sheet(sheet)
	var img := (d.tex as Texture2D).get_image()
	var cw := int(d.cell.x)
	var ch := int(d.cell.y)
	var den := float(d.density)
	var a: Dictionary = d.animations[anim]
	var out: Array[Dictionary] = []
	for i: int in a.frames.size():
		var x0: int = i * cw
		var y0: int = int(a.row) * ch
		var solid := {}
		var box := Rect2i()
		for y in ch:
			for x in cw:
				var c: Color = img.get_pixel(x0 + x, y0 + y)
				if c.a > 0.5:
					solid[Vector2i(x, y)] = true
					colors[c.to_html(false)] = true
					box = Rect2i(x, y, 1, 1) if box.size == Vector2i.ZERO else box.expand(Vector2i(x, y)).expand(Vector2i(x + 1, y + 1))
		var pieces := 0
		var seen := {}
		for p: Vector2i in solid:
			if seen.has(p):
				continue
			pieces += 1
			var todo: Array[Vector2i] = [p]
			seen[p] = true
			while not todo.is_empty():
				var q: Vector2i = todo.pop_back()
				for dy: int in [-1, 0, 1]:
					for dx: int in [-1, 0, 1]:
						var n := q + Vector2i(dx, dy)
						if solid.has(n) and not seen.has(n):
							seen[n] = true
							todo.append(n)
		out.append({"size": Vector2(box.size) / den, "pieces": pieces})
	return out


## Bible 12.175 (pass 698): the bee is drawn at the cast's size, in hard pixels.
## It was imported 28 px tall, over half the hero, from a soft Autosprite clip
## (40 colours of its own and specks where its antennae area-averaged into dots).
## It now flies no larger than the Gear Bat, every frame one piece, on a smaller
## palette.
func test_the_bee_is_drawn_at_the_casts_size_in_hard_pixels() -> void:
	var colors := {}
	var bee: Array[Dictionary] = []
	for anim: String in ["fly", "windup", "swoop"]:
		bee.append_array(_sheet_frames("hornet", anim, colors))
	var bat := 0.0
	for f: Dictionary in _sheet_frames("gear_bat", "fly", {}):
		bat = maxf(bat, f.size.y)
	var tallest := 0.0
	var widest := 0.0
	var specks := 0
	for f: Dictionary in bee:
		tallest = maxf(tallest, f.size.y)
		widest = maxf(widest, f.size.x)
		specks += int(f.pieces) - 1
	check(tallest <= 22.0 and widest <= 22.0, "the bee is at most 22 px either way (%.1f x %.1f)" % [widest, tallest])
	check(tallest <= bat, "no taller than the Gear Bat, the cast's other small flier (%.1f, the bat %.1f)" % [tallest, bat])
	check(tallest >= 16.0, "and still large enough to read (%.1f)" % tallest)
	check(specks == 0, "every frame is one piece: no specks cut off from the body (%d)" % specks)
	check(colors.size() <= 48, "on a palette of a few ramps, not a soft painting's (%d colours)" % colors.size())
	# The wind-up's glint (12.173) is placed in the cell's pixels: it must still land on the bee.
	var d := Sheet.get_sheet("hornet")
	var img := (d.tex as Texture2D).get_image()
	var a: Dictionary = d.animations["windup"]
	var at: Vector2 = Enemy.TELL_POINTS.hornet.windup
	var off := 0
	for i: int in a.frames.size():
		var near := false
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				var px := Vector2i(i * int(d.cell.x) + int(at.x) + dx, int(a.row) * int(d.cell.y) + int(at.y) + dy)
				near = near or img.get_pixelv(px).a > 0.5
		if not near:
			off += 1
	check(off == 0, "the wind-up's glint lands on the bee in every frame (%d off)" % off)


## Pass 755: a jump is its own pose. The first 128 px jump's rise frame stood upright with the legs
## together, so in a fight picture it read as the idle stance lifted off the floor (pass 754). The
## rise (a knee driven up, the cloak streaming) and the fall (the legs apart) must each overlap the
## idle silhouette by less than JUMP_OVERLAP, wherever the idle is slid to; the old rise was 0.77.
const JUMP_OVERLAP := 0.66


func _silhouette(sheet: Image, d: Dictionary, anim: String) -> PackedByteArray:
	var cell := Vector2(d.cell[0], d.cell[1])
	var row := int(d.animations[anim].row)
	var bits := PackedByteArray()
	# Every second pixel: the shapes are large, and the search below slides one over the other.
	for y in range(0, int(cell.y), 2):
		for x in range(0, int(cell.x), 2):
			bits.append(1 if sheet.get_pixel(x, row * int(cell.y) + y).a > 0.5 else 0)
	return bits


## The largest share of two silhouettes that coincides (intersection over union), with the second
## slid up to 40 px up or down and 12 px either way: a pose lifted off the floor is still that pose.
func _best_overlap(a: PackedByteArray, b: PackedByteArray, w: int, h: int) -> float:
	var best := 0.0
	for dy in range(-20, 21):
		for dx in range(-6, 7):
			var both := 0
			var either := 0
			for y in h:
				var sy := y - dy
				for x in w:
					var sx := x - dx
					var bv := b[sy * w + sx] if sy >= 0 and sy < h and sx >= 0 and sx < w else 0
					var av := a[y * w + x]
					both += av & bv
					either += av | bv
			best = maxf(best, both / float(maxi(either, 1)))
	return best


func test_the_jump_is_not_the_idle_stance_in_the_air() -> void:
	# The one-body hero's own sheet (13.5), read from its files: the hero every game plays.
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites/hero128.json"))
	var sheet := (load("res://assets/sprites/hero128.png") as Texture2D).get_image()
	var cell := Vector2(d.cell[0], d.cell[1])
	var w := int(cell.x) / 2
	var h := int(cell.y) / 2
	var idle := _silhouette(sheet, d, "idle")
	for pose: String in ["rise", "fall"]:
		var o := _best_overlap(_silhouette(sheet, d, pose), idle, w, h)
		check(o < JUMP_OVERLAP, "the %s is a pose of its own, not the idle stance in the air (overlap %.2f)" % [pose, o])
	var f: Dictionary = d.animations.rise.frames[0]
	check(f.has("hand") and f.has("blade"), "the rise still marks the sword hand")


func test_the_hero_moves_through_the_air_and_out_of_a_cut() -> void:
	# Design bible 12.274: he was three held pictures in the air, and stood still to finish a cut.
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites/hero128.json"))
	for pose: String in ["rise", "apex", "fall"]:
		check((d.animations[pose].frames as Array).size() >= 4, "the %s moves" % pose)
	check(bool(d.animations.fall.loop) and not bool(d.animations.rise.loop), "the fall flutters for as long as it lasts")
	check((d.animations.run.frames as Array).size() == 12, "twelve frames to a stride")
	for clip: String in ["run", "rise", "apex", "fall", "slash1", "slash2", "slash3", "slash_up", "land", "skid"]:
		for f: Dictionary in d.animations[clip].frames:
			check(f.has("hand") and f.has("blade"), "%s marks the sword hand on every frame" % clip)
	for clip: String in PlayerVisual.RECOVER_FRAME:
		var at: int = PlayerVisual.RECOVER_FRAME[clip]
		check(at > int(PlayerVisual.STRIKE_FRAME[clip]) + 1 and at < (d.animations[clip].frames as Array).size(), "%s follows through before it lets go" % clip)
		check(PlayerVisual.flows_on(clip, at, "run") and not PlayerVisual.flows_on(clip, at - 1, "run"), "%s flows into a run once it is spent" % clip)
		check(not PlayerVisual.flows_on(clip, at, "idle"), "%s settles by itself when he stands" % clip)
