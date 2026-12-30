extends TestSuite
## The World: doors between rooms, saving, respawn, the gold purse, pickups,
## chests, secrets, the map catalog and dialog.

const SAVE_SLOT := 9


# --- Helpers ---------------------------------------------------------------------

## Room A: shrine, spawn, a right-edge door (1) to B and a floor shaft (2) down to B.
## Room B: a left-edge door (1), a ceiling door (2), an inner door (3) to C.
## Room C: an inner door (1) back to B.
func _rooms(extra_a := {}) -> Dictionary:
	var a := grid_rows(40, 23)
	put_tiles(a, 39, 16, "1", 1, 4)
	put_tiles(a, 5, 19, "P")
	put_tiles(a, 10, 19, "S")
	put_tiles(a, 20, 20, ".", 3, 2)
	put_tiles(a, 20, 22, "2", 3, 1)
	for k: Vector2i in extra_a:
		put_tiles(a, k.x, k.y, extra_a[k])
	var b := grid_rows(40, 23)
	put_tiles(b, 0, 16, "1", 1, 4)
	put_tiles(b, 20, 0, "2", 3, 1)
	put_tiles(b, 30, 19, "3")
	put_tiles(b, 6, 19, "P")
	var c := grid_rows(40, 23)
	put_tiles(c, 10, 19, "1")
	put_tiles(c, 5, 19, "P")
	return {
		"test/a": room_text(["name: Room A", "zone: test", "map: 0, 0", "door: 1, test/b, 1", "door: 2, test/b, 2"], a),
		"test/b": room_text(["name: Room B", "zone: test", "map: 1, 0", "door: 1, test/a, 1", "door: 2, test/a, 2", "door: 3, test/c, 1"], b),
		"test/c": room_text(["name: Room C", "zone: test", "map: 1, 1", "door: 1, test/b, 3"], c),
	}


# --- Doors -----------------------------------------------------------------------

func test_side_door_moves_player_to_next_room() -> void:
	var w := make_world(_rooms(), "test/a", cell_feet(35, 19))
	await frames(5)
	w.player.input.move_x = 1
	await frames(40)
	check(w.room.id == "test/b", "walked through the right door into room B (in %s)" % w.room.id)
	check(w.player.global_position.x < 120.0, "arrived at B's left edge (x %.0f)" % w.player.global_position.x)
	check(GameState.is_visited("test/a") and GameState.is_visited("test/b"), "both rooms marked visited")
	w.player.input.move_x = 0
	await frames(30)
	check(w.room.id == "test/b" and w.player.is_on_floor(), "stays in B, standing (no ping-pong)")
	w.player.input.move_x = -1
	await frames(30)
	check(w.room.id == "test/a", "walking back left returns to A")
	check(w.player.global_position.x > 560.0, "arrived at A's right edge (x %.0f)" % w.player.global_position.x)


func test_floor_and_ceiling_doors() -> void:
	var w := make_world(_rooms(), "test/a", cell_feet(18, 19))
	await frames(5)
	w.player.input.move_x = 1
	await frames(14)
	w.player.input.move_x = 0
	await frames(60)
	check(w.room.id == "test/b", "falling down the shaft leads to room B (in %s)" % w.room.id)
	check(w.player.is_on_floor(), "landed on B's floor")


func test_inner_door_needs_up() -> void:
	var w := make_world(_rooms(), "test/b", cell_feet(30, 19))
	await frames(10)
	check(w.room.id == "test/b", "standing in an inner doorway does nothing by itself")
	w.player.input.up_pressed = true
	await frames(3)
	check(w.room.id == "test/c", "pressing Up goes through (in %s)" % w.room.id)
	check(absf(w.player.global_position.x - (10 * 16 + 8)) < 2.0, "arrives at C's door")
	await frames(5)
	w.player.input.up_pressed = true
	await frames(3)
	check(w.room.id == "test/b", "and back again")


## Pass 411 (bible 3.3): the doors by the buttons. Every door test drove a
## scripted intent (`move_x`, `up_pressed`), which lasts one step. A real Up is
## held for many steps, and `PlayerInput` makes a held Up count as one press
## only, so a hero arriving through an inner door with Up still down does not
## walk straight back out. That rule, and each door itself, is played here
## with the real controller.
func test_the_doors_answer_the_real_controller() -> void:
	var w := make_world(_rooms(), "test/a", cell_feet(35, 19))
	var p := w.player
	p.input = PlayerInput.new()
	await frames(5)
	Input.action_press("move_right")
	var moved := false
	for i in 60:
		await frames(1)
		if w.room.id == "test/b":
			moved = true
			break
	Input.action_release("move_right")
	check(moved and w.player.global_position.x < 120.0, "holding Right walks through the side door into B (in %s)" % w.room.id)
	Input.action_press("move_left")
	moved = false
	for i in 60:
		await frames(1)
		if w.room.id == "test/a":
			moved = true
			break
	Input.action_release("move_left")
	check(moved, "and holding Left walks back to A")
	await frames(2)
	# The inner door: standing in it does nothing, Up goes through.
	w.queue_free()
	await frames(1)
	w = make_world(_rooms(), "test/b", cell_feet(30, 19))
	p = w.player
	p.input = PlayerInput.new()
	await frames(10)
	check(w.room.id == "test/b", "standing in the inner doorway does nothing")
	Input.action_press("move_up")
	await frames(3)
	check(w.room.id == "test/c", "pressing Up goes through (in %s)" % w.room.id)
	# Up still held: one press is one door, so the hero stays in C.
	await frames(30)
	check(w.room.id == "test/c", "Up held on arriving does not go back out (in %s)" % w.room.id)
	Input.action_release("move_up")
	await frames(2)
	Input.action_press("move_up")
	await frames(3)
	Input.action_release("move_up")
	await frames(1)
	check(w.room.id == "test/b", "let go and pressed again, it goes back (in %s)" % w.room.id)
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	check(bible.contains("`test_the_doors_answer_the_real_controller`"), "bible 3.3 names the test")


# --- Saving, death, purse ------------------------------------------------------------

func test_shrine_saves_and_round_trips() -> void:
	var slot_was := GameState.slot
	var w := make_world(_rooms(), "test/a", cell_feet(10, 19))
	GameState.slot = SAVE_SLOT
	await frames(5)
	w.player.gold = 321
	w.player.hp = 30
	w.player.input.up_pressed = true
	await frames(2)
	check(w.player.hp == w.player.max_hp, "resting restores health")
	check(GameState.data.save_room == "test/a", "save point recorded")
	check(GameState.has_save(SAVE_SLOT), "save file written")
	GameState.data.gold = 0
	GameState.data.save_room = ""
	check(GameState.load_game(SAVE_SLOT), "save loads")
	check(int(GameState.data.gold) == 321 and GameState.data.save_room == "test/a", "gold and save room survive the round trip")
	check(GameState.is_visited("test/a"), "visited rooms survive the round trip")
	GameState.delete_save(SAVE_SLOT)
	check(not GameState.has_save(SAVE_SLOT), "save deleted")
	GameState.slot = slot_was



## Bible 5.4 (pass 250): the purse you drop on dying is in the save, and comes
## back with it. The save had kept it as "value" while loading asked for "gold",
## so every purse was thrown away the moment a save was loaded.
func test_a_dropped_purse_survives_a_save_and_load() -> void:
	var slot_was := GameState.slot
	var w := make_world(_rooms(), "test/a", cell_feet(10, 19))
	GameState.slot = SAVE_SLOT
	await frames(5)
	var p := w.player
	p.input.up_pressed = true
	await frames(2)
	p.gold = 100
	p.teleport(cell_feet(30, 19))
	await frames(3)
	p.take_damage(9999)
	check(p.dead and is_instance_valid(p.purse) and p.purse.value == 60, "dying drops 60 of 100 gold in a purse")
	await frames(int(p.combat.respawn_delay * 60.0) + 30)
	check(GameState.data.purse.get("value") == 60, "the purse is in the game state (%s)" % [GameState.data.purse])
	GameState.save_game()
	GameState.new_game()
	check(GameState.load_game(SAVE_SLOT), "the save loads")
	check(GameState.data.purse.get("room") == "test/a" and int(GameState.data.purse.get("value", 0)) == 60, "and the purse is still in it (%s)" % [GameState.data.purse])
	# Legacy and broken purses: one named "gold" is read; an empty one is dropped.
	var old := GameState.fresh()
	old.purse = {"room": "test/a", "x": 1, "y": 2, "gold": 9}
	check(int(GameState.sanitize(old).get("purse", {}).get("value", 0)) == 9, "a purse saved as gold is read")
	old.purse = {"room": "test/a", "x": 1, "y": 2, "value": 0}
	check(GameState.sanitize(old).get("purse", {"x": 1}).is_empty(), "an empty purse is dropped")
	w._enter("test/a")
	await frames(3)
	var bags := w.room.get_children().filter(func(c: Node) -> bool: return c is GoldPurse)
	check(bags.size() == 1 and bags[0].value == 60, "the loaded world lays it where you fell (%d)" % bags.size())
	GameState.delete_save(SAVE_SLOT)
	GameState.slot = slot_was



func test_act_one_state_survives_a_save_round_trip() -> void:
	var slot_was := GameState.slot
	GameState.slot = SAVE_SLOT
	GameState.set_flag("spring:heartwood")
	GameState.set_flag("boss:durgan")
	GameState.meet_ringreader("heartwood/amberlee", Vector2(200, 320))
	GameState.meet_ringreader("tower/kettleforge", Vector2(168, 320))
	GameState.data.tempers["short_sword"] = 2
	GameState.data.named_rank = 3
	GameState.data.grain_shards = 2
	GameState.data.abilities["delvers_pick"] = true
	check(GameState.save_game(), "the save writes")
	GameState.new_game()
	check(GameState.grain_stops("").is_empty() and not GameState.grain_road_open(), "a new game forgets it all")
	check(GameState.load_game(SAVE_SLOT), "and the save loads")
	check(GameState.grain_road_open() and GameState.flag("boss:durgan"), "spring and boss flags survive")
	check(GameState.grain_stops("heartwood/amberlee") == ["tower/kettleforge"], "Grain Road stops survive")
	var at: Array = GameState.data.ringreaders["tower/kettleforge"]
	check(is_equal_approx(float(at[0]), 168.0), "with their positions")
	check(GameState.temper_level("short_sword") == 2, "the blade's temper survives")
	check(int(GameState.data.named_rank) == 3 and int(GameState.data.grain_shards) == 2, "title and shards survive")
	check(GameState.has_ability("delvers_pick"), "the Delver's Pick survives")
	GameState.delete_save(SAVE_SLOT)
	GameState.slot = slot_was



## Pass 120: what passes 113 to 119 added comes back after a save: the card
## keys and the Glass, the Elven Helm and its mask, a trial's best, the
## card vaults opened. A damaged key entry is dropped, never a crash.
func test_late_additions_survive_a_save_round_trip() -> void:
	var slot_was := GameState.slot
	var w := make_world({}, "evercrown/threshold")
	var p := w.player
	await frames(2)
	GameState.slot = SAVE_SLOT
	GameState.add_key("silver", 2)
	GameState.add_key("glass")
	GameState.data.keys["lantern"] = true
	GameState.data.equipment.helmet = "elven_helm"
	GameState.refresh_stats(p)
	var top := p.max_hp
	GameState.data.trials["walls"] = 31.5
	GameState.collect("haar/feather_hollow:4,20")
	check(GameState.save_game(), "the save writes")
	GameState.new_game()
	check(GameState.load_game(SAVE_SLOT), "and loads")
	check(GameState.key_count("silver") == 2 and GameState.key_count("glass") == 1, "the card keys survive")
	check(GameState.data.keys.get("lantern") == true, "and the Lantern Key, kept for good")
	GameState.apply(p)
	check(GameState.data.equipment.helmet == "elven_helm" and p.max_hp == top, "the Elven Helm and its mask survive, health full (%d)" % p.max_hp)
	check(p.hp == p.max_hp, "loading fills the new top, not the old one (%d/%d)" % [p.hp, p.max_hp])
	check(is_equal_approx(float(GameState.data.trials["walls"]), 31.5), "a trial's best survives")
	check(GameState.is_collected("haar/feather_hollow:4,20"), "an opened card door stays open")
	var bad := GameState.sanitize({"save_room": "hearthroot/plaza", "keys": {"copper": "two", "silver": -3, "gold": [1], "thorn": 1, "sky": true}})
	check(bad.keys == {"thorn": 1, "sky": true}, "a damaged key entry is dropped (%s)" % [bad.keys])
	GameState.delete_save(SAVE_SLOT)
	GameState.slot = slot_was



## Act II (the Haar): every world change made there comes back after a save,
## and the rooms rebuild in their changed state.
func test_act_two_state_survives_a_save_round_trip() -> void:
	var slot_was := GameState.slot
	var w := make_world({}, "haar/lantern_landing")
	GameState.slot = SAVE_SLOT
	for f: String in ["boss:gloamweaver", "boss:haar_wyrm", "spring:haar", "curtain:haar/lantern_landing",
			"seal:haar/marsh_road", "basin:haar/dry_cistern:7"]:
		GameState.set_flag(f)
	(GameState.data.rings as Array).append_array(["thaw", "sun", "fall"])
	GameState.add_key("lantern")
	GameState.data.abilities["boots"] = true
	GameState.data.abilities["torrent"] = true
	check(GameState.save_game(), "the save writes")
	GameState.new_game()
	check(not GameState.flag("spring:haar") and (GameState.data.rings as Array).is_empty(), "a new game forgets it all")
	check(GameState.load_game(SAVE_SLOT), "and the save loads")
	check(GameState.flag("boss:haar_wyrm") and GameState.flag("spring:haar"), "boss and spring flags survive")
	check((GameState.data.rings as Array) == ["thaw", "sun", "fall"], "the three rings survive")
	check(GameState.key_count("lantern") == 1, "the Lantern Key survives")
	check(GameState.has_ability("boots") and GameState.has_ability("torrent"), "the Featherstep Boots and Deluge survive")
	var found := {}
	for stop: Array in [["haar/lantern_landing", MistCurtain], ["haar/marsh_road", FireSeal], ["haar/dry_cistern", DryBasin],
			["haar/spring_of_haar", HydraCistern]]:
		w._enter(stop[0])
		await frames(2)
		for c in w.room.get_children():
			if is_instance_of(c, stop[1]):
				var open: bool = c.parted if c is MistCurtain else (c.doused if c is FireSeal else (c.full() if c is HydraCistern else c.filled))
				found[stop[0]] = found.get(stop[0], true) and open
	check(found.get("haar/lantern_landing", false), "the bound fog stays parted")
	check(found.get("haar/marsh_road", false), "the fire seal stays out")
	check(found.get("haar/dry_cistern", false), "the cistern stays full")
	check(found.get("haar/spring_of_haar", false), "the hydra's cistern stays full")
	check(_arena_quiet(w), "and the Haar Wyrm doesn't come back")
	w._enter("haar/lampwick_causeway")
	await frames(2)
	check(w.room.is_one_way_at(Vector2(17 * Room.TILE + 4, 20 * Room.TILE + 4)), "the drowned boardwalks stay risen")
	GameState.delete_save(SAVE_SLOT)
	GameState.slot = slot_was



## Act II (the High Boughs): the Elven Stride, Sylvarre's charts, Snapcrown's fall
## and the skills bought with its point all come back after a save.
func test_boughs_state_survives_a_save_round_trip() -> void:
	var slot_was := GameState.slot
	var w := make_world({}, "boughs/windloft")
	GameState.slot = SAVE_SLOT
	await frames(2)
	var stride_id := ""
	for c in w.room.get_children():
		if c is ItemPickup and (c as ItemPickup).kind == "stride":
			stride_id = (c as ItemPickup).pickup_id
	check(stride_id != "", "the Elven Stride waits in the Windloft")
	GameState.collect(stride_id)
	GameState.data.abilities["stride"] = true
	GameState.set_flag("boss:snapcrown")
	GameState.data.charts["boughs"] = true
	GameState.meet_ringreader("boughs/sylvarre", Vector2(400, 320))
	GameState.data.skills = ["deep_pockets", "gold_sense", "quick_draught", "second_stride"]
	check(GameState.save_game(), "the save writes")
	GameState.new_game()
	check(not GameState.has_ability("stride") and GameState.data.skills.is_empty(), "a new game forgets it all")
	check(GameState.load_game(SAVE_SLOT), "and the save loads")
	check(GameState.has_ability("stride") and GameState.flag("boss:snapcrown"), "the Stride and Snapcrown's fall survive")
	check(GameState.has_chart("boughs"), "the High Boughs chart survives")
	check(GameState.data.ringreaders.has("boughs/sylvarre"), "Sylvarre's ringreader is still met")
	GameState.apply(w.player)
	check(w.player.bonus_air_dashes == 1 and w.player.abilities.get("stride", false), "Second Stride is back on the player")
	w._enter("boughs/windloft")
	await frames(2)
	var left := false
	for c in w.room.get_children():
		left = left or (c is ItemPickup and (c as ItemPickup).kind == "stride")
	check(not left, "the Stride doesn't come back to its plinth")
	w._enter("boughs/crown_leaf")
	await frames(2)
	check(_arena_quiet(w), "and Snapcrown doesn't come back")
	GameState.delete_save(SAVE_SLOT)
	GameState.slot = slot_was



## Passes 822 and 832 (bible 12.241 and 12.251): the grades named the Sky Steps the worst of
## the "rooms assembled from tiles". The room is as wide as the view, one island outweighs
## everything else in the air and carries the great belfry, the ledges are floors of two
## broken towers, and what was found there lies where it lay.
func test_the_sky_steps_hang_round_one_great_ruin() -> void:
	var id := "spires/sky_steps"
	var w := make_world({}, id)
	await frames(2)
	var here: Dictionary = w.catalog[id]
	check(here.size == Vector2i(60, 45) and here.screens == Vector2i(1, 2) and here.map == Vector2i(50, -11),
		"as wide as the view, in the map cells it had (%s, %s at %s)" % [here.size, here.screens, here.map])
	var cam := w.camera
	var seen := Rect2(cam.exact_position - cam.visible_size() * 0.5, cam.visible_size())
	check(w.room.pixel_rect().encloses(seen), "the frame shows nothing past the room (%s)" % seen)
	var keel := w.room.get_node("StoneKeel") as StoneKeel
	var masses: Array = keel.keels.map(func(k: Dictionary) -> int: return k.cells.size())
	masses.sort()
	check(masses.size() == 3 and masses[-1] >= masses[-2] * 4, "one ruin, four times any other island (%s cells)" % [masses])
	var widths := {}
	for k: Dictionary in keel.keels:
		widths[int(k.right) - int(k.left) + 1] = true
	for run: Vector3i in PlankSupports.runs(w.room._planks):
		widths[run.z - run.y + 1] = true
	check(widths.size() >= 5, "footings of five widths or more (%s)" % [widths.keys()])
	# The belfry stands on the great island, under open sky.
	var kids := w.room.get_children()
	var belfries := kids.filter(func(c: Node) -> bool: return c is GreatBelfry)
	check(belfries.size() == 1, "one great belfry (%d)" % belfries.size())
	if belfries.size() == 1:
		var at: Vector2 = belfries[0].position
		var stands := Rect2(at + GreatBelfry.place().position, GreatBelfry.place().size)
		var row := floori(at.y / Room.TILE)
		var footed := true
		for x in range(floori(stands.position.x / Room.TILE) + 1, floori(stands.end.x / Room.TILE)):
			footed = footed and w.room.looks_solid(Vector2i(x, row))
		check(footed, "its whole foot is on the island")
		var clear := true
		for x in range(floori(stands.position.x / Room.TILE), ceili(stands.end.x / Room.TILE)):
			clear = clear and not w.room.looks_solid(Vector2i(x, floori(stands.position.y / Room.TILE)))
		check(clear, "and open air is over its top")
		check(stands.size.y >= 200.0, "it is three heroes tall or more (%.0f px)" % stands.size.y)
	# Four of the five decks are floors of the two towers; only one drifts alone.
	var towers := w.room.towers
	check(towers.size() == 2 and kids.filter(func(c: Node) -> bool: return c is BrokenTower).size() == 2, "two broken towers (%d)" % towers.size())
	var floors := PlankSupports.runs(w.room._planks).filter(func(r: Vector3i) -> bool: return BrokenTower.backs(towers, r))
	check(floors.size() == 4, "four ledges are floors of a tower (%d)" % floors.size())
	var held := w.room.get_node("PlankSupports") as PlankSupports
	check(held.keels.size() == PlankSupports.runs(w.room._planks).size() - floors.size(), "and take no keel of their own (%d keels)" % held.keels.size())
	# No cliff is a straight wall, and no gap in its thorns lets a climber past.
	for side: int in [0, 1]:
		var depths := {}
		var gaps := 0
		for y in range(13, 38):
			var x := 1 if side == 0 else 58
			var step := 1 if side == 0 else -1
			while w.room.looks_solid(Vector2i(x, y)):
				x += step
			depths[x] = true
			var hurts := kids.any(func(c: Node) -> bool: return c is ThornBulb and Vector2i((c.position / Room.TILE).floor()) == Vector2i(x, y))
			gaps += 0 if hurts else 1
		check(depths.size() >= 3 and gaps == 0, "the %s cliff steps in and out (%d faces), thorns all the way (%d gaps)" % ["west" if side == 0 else "east", depths.size(), gaps])
	var chest := Vector2i(-1, -1)
	for c in kids:
		if c is Chest:
			chest = Vector2i(((c as Chest).position / Room.TILE).floor())
	check(chest.x == 6, "the purse is on its floor (%s)" % chest)
	w.queue_free()
	await frames(1)


## Pass 839: the Windward Climb is as wide as the view and stands round the elves' great mill.
## Its three low ledges are the mill's own floors, two great limbs hold the rest, and what was
## found there is found once.
func test_the_windward_climb_stands_round_the_great_mill() -> void:
	var id := "boughs/windward_climb"
	var w := make_world({}, id)
	await frames(2)
	var here: Dictionary = w.catalog[id]
	check(here.size == Vector2i(60, 44) and here.screens == Vector2i(1, 2) and here.map == Vector2i(37, -8),
		"as wide as the view, in the map cells it had (%s, %s at %s)" % [here.size, here.screens, here.map])
	var room := w.room
	var mills := room.get_children().filter(func(c: Node) -> bool: return c is GreatMill)
	check(mills.size() == 1 and room.towers.size() == 1, "one great mill (%d, %d boxes)" % [mills.size(), room.towers.size()])
	if mills.size() == 1:
		var mill: GreatMill = mills[0]
		var stands := Rect2(mill.position + GreatMill.place().position, GreatMill.place().size)
		check(stands.is_equal_approx(room.towers[0]), "its box is where it is drawn (%s, %s)" % [stands, room.towers[0]])
		check(stands.size.y >= 250.0, "it is four heroes tall (%.0f px)" % stands.size.y)
		var row := floori(mill.position.y / Room.TILE)
		var footed := true
		for x in range(floori(stands.position.x / Room.TILE) + 1, floori(stands.end.x / Room.TILE)):
			footed = footed and room.looks_solid(Vector2i(x, row)) and not room.looks_solid(Vector2i(x, row - 1))
		check(footed, "its whole foot is on level ground")
		# Each floor of the room lies on a beam in the picture: the painted wood starts there, and
		# where the beam juts out of the trunk there is open air over it.
		var art := GreatMill.ART.get_image()
		for run: Vector3i in PlankSupports.runs(room._planks):
			var at := (Vector2((run.y + 0.5) * Room.TILE, run.x * Room.TILE) - stands.position) * GreatMill.DENSITY
			if run.x == 37:
				check(art.get_pixelv(Vector2i(at) + Vector2i(0, 4)).a > 0.9 and art.get_pixelv(Vector2i(at) - Vector2i(0, 4)).a < 0.1, "the low balcony lies on its painted beam")
			check(BrokenTower.backs(room.towers, run), "the ledge on row %d is a floor of the mill" % run.x)
		check(PlankSupports.runs(room._planks).size() == 3, "three ledges, and none adrift")
		var held := room.get_node("PlankSupports") as PlankSupports
		check(held.supports.is_empty(), "a floor of the mill hangs on nothing of its own (%s)" % [held.supports])
		var low := INF
		var high := -INF
		for i in 200:
			mill._process(0.05)
			low = minf(low, mill.flame())
			high = maxf(high, mill.flame())
		check(low >= GreatMill.LOW - 0.01 and high > low + 0.08, "its lamp flickers and never goes out (%.2f to %.2f)" % [low, high])
		var before := mill.flame()
		TimeStop.start(5.0)
		mill._process(0.3)
		check(TimeStop.active() and mill.flame() == before, "the Stillstone holds the lamp")
		TimeStop.reset()
	for old: String in ["34,24", "5,27"]:
		var now: String = GameState.MOVED_PICKUPS.get("%s:%s" % [id, old], "")
		var cell := now.get_slice(":", 1).split(",")
		var there := cell.size() == 2 and FileAccess.get_file_as_string("res://levels/%s.room" % id).get_slice("---\n", 1).split("\n")[int(cell[1])][int(cell[0])] in ["*", "$"]
		check(there, "a save that took %s has taken it still (%s)" % [old, now])
	w.queue_free()
	await frames(1)


## Pass 845: the Fallen Bridge has its bearer. It stands on level ground, in the open between the
## far islands, darker than the play plane, and it stops no one.
func test_the_fallen_bridge_has_its_bearer() -> void:
	var id := "spires/fallen_bridge"
	var w := make_world({}, id)
	await frames(2)
	var found := w.room.get_children().filter(func(c: Node) -> bool: return c is BridgeBearer)
	check(found.size() == 1, "one Bridge Bearer (%d)" % found.size())
	if found.size() == 1:
		var bearer: BridgeBearer = found[0]
		var stands := Rect2(bearer.position + BridgeBearer.place().position, BridgeBearer.place().size)
		check(stands.size.y >= 250.0, "it is four heroes tall (%.0f px)" % stands.size.y)
		var row := floori(bearer.position.y / Room.TILE)
		var footed := true
		for x in range(floori(stands.position.x / Room.TILE) + 2, floori(stands.end.x / Room.TILE) - 1):
			footed = footed and w.room.looks_solid(Vector2i(x, row)) and not w.room.looks_solid(Vector2i(x, row - 1))
		check(footed, "its plinth is on level ground")
		check(bearer.find_children("*", "CollisionObject2D", true, false).is_empty(), "it stops no one")
		# Behind it the mid layer is open: no island crosses the statue.
		var mid := (load(Backdrop.DIR + "spires_mid.png") as Texture2D).get_image()
		var per := mid.get_width() / Backdrop.SIZE.x
		var hidden := 0
		for y in range(int(stands.position.y), int(stands.end.y), 4):
			for x in range(int(stands.position.x), int(stands.end.x), 4):
				var u := posmod(int((x - Backdrop.room_shift(id, "mid")) * per), mid.get_width())
				var v := int((y - Backdrop.OFFSET.y) * per)
				hidden += int(v < mid.get_height() and mid.get_pixel(u, v).a > 0.5)
		check(hidden < 20, "no far island crosses it (%d samples)" % hidden)
	w.queue_free()
	await frames(1)


## Pass 832: the belfry's fire is a picture of its own, on the master palette, and it
## flickers, but never out; the Stillstone holds it. The towers stand darker than play.
func test_the_great_belfrys_fire_burns_and_can_be_held() -> void:
	var belfry := GreatBelfry.new()
	arena.add_child(belfry)
	var low := 2.0
	var high := 0.0
	for i in 200:
		belfry._process(0.03)
		low = minf(low, belfry.flame())
		high = maxf(high, belfry.flame())
	check(low >= GreatBelfry.LOW - 0.01 and high > low + 0.1, "the fire flickers and never goes out (%.2f to %.2f)" % [low, high])
	var fire := belfry.get_children().filter(func(c: Node) -> bool: return c is FallLight)
	check(fire.size() == 1 and fire[0].position == GreatBelfry.FIRE, "it lights the stone from the basket")
	var art := GreatBelfry.ART.get_image()
	var lit := 0
	var near := 0
	var from := GreatBelfry.cell(1)
	for y in int(from.size.y):
		for x in int(from.size.x):
			if art.get_pixel(int(from.position.x) + x, y).a > 0.0:
				lit += 1
				var world := GreatBelfry.place().position + Vector2(x, y) / GreatBelfry.DENSITY
				near += 1 if world.distance_to(GreatBelfry.FIRE) < 14.0 else 0
	check(lit > 300 and near > 60, "the fire is a picture of its own (%d px, %d in the basket)" % [lit, near])
	check(BrokenTower.TONE.get_luminance() < 0.7, "the towers stand back in value")
	belfry.queue_free()
	await frames(1)


## Pass 823 (design bible 12.242): the Sunlit Bough fills the view, one limb is plainly its
## largest shape, its road rises and falls, and a save that took its finds keeps them.
func test_the_sunlit_bough_grows_round_one_great_limb() -> void:
	var id := "boughs/sunlit_bough"
	var w := make_world({}, id)
	await frames(2)
	var here: Dictionary = w.catalog[id]
	check(here.size == Vector2i(60, 34) and here.screens == Vector2i(2, 1) and here.map == Vector2i(38, -8),
		"as large as the view, in the map cells it had (%s, %s at %s)" % [here.size, here.screens, here.map])
	var room := w.room
	# The limb: ground with open air under it, away from the roof.
	var reach := 0
	var levels := {}
	for x in range(1, 59):
		var tops: Array[int] = []
		for y in range(1, 34):
			if room.looks_solid(Vector2i(x, y)) and not room.looks_solid(Vector2i(x, y - 1)):
				tops.append(y)
		if tops.size() == 2 and tops[0] < 22:
			reach += 1
		if not tops.is_empty() and not room._slope_cells.has(Vector2i(x, tops[-1])):
			levels[tops[-1]] = true
	check(reach >= 20, "the limb hangs over a third of the room (%d columns)" % reach)
	check(levels.size() >= 5, "the road runs at five heights or more (%s)" % [levels.keys()])
	check(room._plain_slopes().size() >= 12, "it climbs by slopes (%d)" % room._plain_slopes().size())
	check(room._planks.is_empty(), "no trestle stands in it")
	for old: String in ["36,8", "4,19", "5,19"]:
		var now: String = GameState.MOVED_PICKUPS.get("%s:%s" % [id, old], "")
		var c := now.get_slice(":", 1).split(",")
		var found := c.size() == 2 and room.get_children().any(func(n: Node) -> bool:
			return (n is ItemPickup or n is Chest) and Vector2i(((n as Node2D).position / Room.TILE).floor()) in [Vector2i(int(c[0]), int(c[1])), Vector2i(int(c[0]), int(c[1]) + 1)])
		check(found, "the find once at %s is at %s" % [old, now])
	w.queue_free()
	await frames(1)


## Pass 825 (design bible 12.244): the Threshold fills the view round one lit landmark, the
## great bud, with every find, door and rest it had.
func test_the_threshold_hangs_round_the_great_bud() -> void:
	var id := "evercrown/threshold"
	var w := make_world({}, id)
	await frames(2)
	var here: Dictionary = w.catalog[id]
	check(here.size == Vector2i(60, 34) and here.screens == Vector2i(2, 1) and here.map == Vector2i(62, -9),
		"as large as the view, in the map cells it had (%s, %s at %s)" % [here.size, here.screens, here.map])
	var room := w.room
	var levels := {}
	var roofs := {}
	for x in range(1, 59):
		var y := 0
		while room.looks_solid(Vector2i(x, y)):
			y += 1
		roofs[y] = true
		while not room.looks_solid(Vector2i(x, y)):
			y += 1
		if not room._slope_cells.has(Vector2i(x, y)):
			levels[y] = true
	check(roofs.size() >= 8, "the roof is one shape at many heights (%d)" % roofs.size())
	check(levels.size() >= 4, "the floor stands at four heights or more (%s)" % [levels.keys()])
	check(room._plain_slopes().size() >= 8, "and falls between them by slopes (%d)" % room._plain_slopes().size())
	var buds := room.get_children().filter(func(n: Node) -> bool: return n is GreatBud)
	check(buds.size() == 1, "one great bud hangs in it")
	var bud: GreatBud = buds[0]
	var stands := Rect2(bud.global_position + GreatBud.place().position, GreatBud.place().size)
	# Each bat hangs where whoever walks under it wakes it.
	var bats := 0
	for n in room.get_children():
		if n is GearBat:
			var c := (n as GearBat).center()
			var y := int(c.y / 16.0)
			while not room.looks_solid(Vector2i(int(c.x / 16.0), y)):
				y += 1
			var ground := y * 16.0 if c.x > 26 * 16 else 26 * 16.0  # the west one, from the landing's edge
			bats += int(ground - 20.0 - c.y < GearBat.WAKE_RANGE.y)
	check(bats == 2, "both bats wake for a hero under them (%d)" % bats)
	check(absf(stands.get_center().x - room.pixel_rect().get_center().x) < 32.0, "in the middle (%s)" % stands)
	check(room.is_solid_at(stands.position + Vector2(stands.size.x * 0.5, 2.0)), "its stem comes out of the roof")
	check(stands.size.y > 200.0 and stands.end.y < 26 * 16 - 64, "it is taller than four men, and a man walks under it (%s)" % stands)
	# An old save: the helm taken, a rest at the shrine.
	var shrines := room.get_children().filter(func(n: Node) -> bool: return n is SaveShrine)
	var old_at := Vector2(10 * 16 + 8, 20 * 16)  # where the shrine stood in the old room
	var old := GameState.fresh()
	old.save_room = id
	old.save_pos = [old_at.x, old_at.y]
	var now: Dictionary = GameState.sanitize(JSON.parse_string(JSON.stringify(old)))
	var at := Vector2(float(now.save_pos[0]), float(now.save_pos[1]))
	check(shrines.size() == 1 and (shrines[0] as SaveShrine).global_position == at, "an old save wakes at the shrine (%s)" % at)
	var again: Dictionary = GameState.sanitize(JSON.parse_string(JSON.stringify(now)))
	check(again.save_pos == now.save_pos, "and is moved once")
	for cell: String in ["2,19", "2,20"]:
		check(GameState.MOVED_PICKUPS.get("%s:%s" % [id, cell], "") == id + ":2,30", "a save that took the helm at %s has taken it still" % cell)
	w.queue_free()
	await frames(1)


## The bud lights the hall on the Everbloom's beat until the flower is cut, and is on the
## zone's colors: no red, which is for what hurts (12.48).
func test_the_great_bud_goes_dark_with_the_everbloom() -> void:
	var bud := GreatBud.new()
	arena.add_child(bud)
	await frames(2)
	var lights := bud.get_children().filter(func(n: Node) -> bool: return n.is_in_group(RoomLight.GROUP))
	check(bud.alight() and lights.size() == 1, "it is a light in the room")
	var low := 9.0
	var high := 0.0
	for i in 60:
		await frames(1)
		low = minf(low, bud.beat())
		high = maxf(high, bud.beat())
	check(low < 0.8 and high > 0.95, "it beats (%.2f to %.2f)" % [low, high])
	var small := GreatBud.air().get_image()
	var k := FoeGlow.GRAIN
	var same := true
	for at: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(-61, 30), Vector2i(99, -40), Vector2i(-150, -60)]:
		var want := FoeGlow.level_alpha(FoeGlow.level_at(at.x, at.y, Vector2(GreatBud.AIR, GreatBud.AIR)))
		same = same and absf(small.get_pixel((at.x + GreatBud.AIR) / k, (at.y + GreatBud.AIR) / k).a - want) < 0.01
	check(same and small.get_width() * k == GreatBud.AIR * 2, "its glow is the soft glow, painted at a pixel to a block")
	GameState.set_flag("cleared")
	var dead := GreatBud.new()
	arena.add_child(dead)
	await frames(1)
	check(not dead.alight() and dead.get_child_count() == 0, "once the flower is cut it is dark")
	GameState.new_game()
	bud.queue_free()
	dead.queue_free()
	var master := {}
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/palette/master.json"))
	for hex: String in data.colors:
		master[Color(hex).to_rgba32()] = true
	var art := GreatBud.ART.get_image()
	var off := {}
	var red := 0
	var lit := 0
	for y in art.get_height():
		for x in art.get_width():
			var c := art.get_pixel(x, y)
			if c.a == 0.0:
				continue
			if not master.has(c.to_rgba32()):
				off[c.to_html()] = true
			if c.s > 0.5 and (c.h < 0.05 or c.h > 0.95) and c.v > 0.3:
				red += 1
			if x < art.get_width() / 2 and c.v > 0.65:
				lit += 1
	check(off.is_empty(), "it is on the master palette (%s)" % [off.keys()])
	check(red == 0, "nothing on it is red (%d)" % red)
	check(lit == 0, "the dark bud holds no light of its own (%d)" % lit)
	await frames(1)


## Pass 830 (design bible 12.249): the Drift Well fills the view round one landmark, a
## shard of the meteor that hangs in the great updraft. Every foe and door it had is here.
func test_the_drift_well_rises_round_the_hung_shard() -> void:
	var id := "evercrown/drift_well"
	var w := make_world({}, id)
	await frames(2)
	var here: Dictionary = w.catalog[id]
	check(here.size == Vector2i(60, 45) and here.screens == Vector2i(1, 2) and here.map == Vector2i(64, -11),
		"as wide as the view, in the map cells it had (%s, %s at %s)" % [here.size, here.screens, here.map])
	var room := w.room
	var shards := room.get_children().filter(func(n: Node) -> bool: return n is HungShard)
	check(shards.size() == 1, "one shard")
	var shard: HungShard = shards[0]
	var hangs := Rect2(shard.global_position + HungShard.place().position, HungShard.place().size)
	check(hangs.size.y > 190.0, "it is three times a man's height (%s)" % hangs)
	var swept := hangs.grow(HungShard.RIDE)
	var clear := true
	for y in range(int(swept.position.y), int(swept.end.y), 8):
		for x in range(int(swept.position.x), int(swept.end.x), 8):
			clear = clear and not room.is_solid_at(Vector2(x, y))
	check(clear, "it hangs clear of roof and floor, through its whole ride")
	check(room.is_solid_at(shard.global_position + Vector2(0, 2)) and hangs.end.y < shard.global_position.y - 32.0, "over ground it doesn't touch")
	var drifts := room.get_children().filter(func(n: Node) -> bool: return n is GravityDrift)
	var great := drifts.filter(func(d: GravityDrift) -> bool: return d.pixel_rect().encloses(hangs))
	check(drifts.size() == 3 and great.size() == 1, "of three updrafts it hangs in one (%d, %d)" % [drifts.size(), great.size()])
	# No jump of the hero's own reaches the way out: the shard's updraft is the way.
	var grid := FileAccess.get_file_as_string(World.room_path(id))
	var up := Reach.new({id: grid}, {}, true).reachable(Reach.key(id, 3, 39))
	check(up.has(Reach.key(id, 6, 16)) and up.has(Reach.key(id, 57, 12)), "with no ability, the drift carries you to the shrine and the way out")
	var still := Reach.new({id: grid.replace("v", ".")}, {}, true).reachable(Reach.key(id, 3, 39))
	check(not still.has(Reach.key(id, 28, 30)) and not still.has(Reach.key(id, 57, 12)), "and without it you stay at the foot")
	var levels := {}
	for k: String in up:
		levels[Reach.unkey(k)[2]] = true
	check(levels.size() >= 9, "its floors stand at nine heights or more (%s)" % [levels.keys()])
	var foes := {}
	for n in room.get_children():
		if n is Enemy:
			var kind := String((n.get_script() as Script).get_global_name())
			foes[kind] = int(foes.get(kind, 0)) + 1
	check(foes == {"GlassSlug": 1, "ClockworkHound": 1, "Hornet": 1, "CrystalDwarf": 1, "LanternGhost": 1, "ShadeKnight": 1},
		"the six foes it had are here (%s)" % foes)
	# An old save's rest, at the shrine as it stood, wakes at the shrine as it stands.
	var old := GameState.fresh()
	old.save_room = id
	old.save_pos = [200.0, 256.0]
	var now: Dictionary = GameState.sanitize(JSON.parse_string(JSON.stringify(old)))
	var again: Dictionary = GameState.sanitize(JSON.parse_string(JSON.stringify(now)))
	var shrine: Node2D = room.get_children().filter(func(n: Node) -> bool: return n is SaveShrine)[0]
	var woke := Vector2(now.save_pos[0], now.save_pos[1])
	check(woke.distance_to(shrine.global_position) < 24.0 and room.is_solid_at(woke + Vector2(0, 4)) and not room.is_solid_at(woke + Vector2(0, -4)),
		"an old save wakes at the shrine (%s, %s)" % [woke, shrine.global_position])
	check(again.save_pos == now.save_pos, "and is moved once only")
	w.queue_free()
	await frames(1)


## The shard rides the updraft with its loose stones, each on its own path, and the
## Stillstone holds them all. It is on the zone's colors: no red (12.48).
func test_the_hung_shard_rides_its_own_updraft() -> void:
	var shard := HungShard.new()
	arena.add_child(shard)
	await frames(2)
	check(shard.get_children().filter(func(n: Node) -> bool: return n.is_in_group(RoomLight.GROUP)).size() == 1, "it is a light in the room")
	var low := 9.0
	var high := -9.0
	var dim := 9.0
	var firsts: Array[Vector2] = []
	var strays: Array[float] = []
	for i in HungShard.LOOSE.size():
		firsts.append(shard.stone_at(i))
		strays.append(0.0)
	for s in 70:
		shard._process(HungShard.RIDE_TIME / 70.0)
		low = minf(low, shard.ride())
		high = maxf(high, shard.ride())
		dim = minf(dim, shard.glow())
		for i in strays.size():
			strays[i] = maxf(strays[i], shard.stone_at(i).distance_to(firsts[i]))
	check(low <= -3.5 and high >= 3.5 and dim < 0.8, "it rides up and down, and dims as it sinks (%.1f to %.1f, %.2f)" % [low, high, dim])
	check(strays.min() > 3.0 and strays.max() < 20.0, "every loose stone drifts, and near its place (%.1f to %.1f)" % [strays.min(), strays.max()])
	var body := HungShard.place()
	var apart := true
	for i in HungShard.LOOSE.size():
		apart = apart and not body.grow_individual(-24, 0, -24, 0).has_point(HungShard.SPLIT + shard.stone_at(i))
		apart = apart and int(HungShard.LOOSE[i][1]) < HungShard.STONES
	check(apart, "and none lies over the shard's middle")
	shard.queue_free()
	var master := {}
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/palette/master.json"))
	for hex: String in data.colors:
		master[Color(hex).to_rgba32()] = true
	var art := HungShard.ART.get_image()
	var foot := art.get_height() - int(HungShard.CELL)
	var off := {}
	var red := 0
	var burns := 0
	var lit := 0
	for y in art.get_height():
		for x in art.get_width():
			var c := art.get_pixel(x, y)
			if c.a == 0.0:
				continue
			if not master.has(c.to_rgba32()):
				off[c.to_html()] = true
			red += int(c.s > 0.5 and (c.h < 0.05 or c.h > 0.95) and c.v > 0.3)
			if y < foot and x >= art.get_width() / 2:
				lit += 1
				burns += int(c.b >= c.r)
	check(off.is_empty(), "it is on the master palette (%s)" % [off.keys()])
	check(red == 0, "nothing on it is red (%d)" % red)
	check(lit > 3000 and burns == lit, "its light is a picture of its own, and all of it cold (%d of %d)" % [burns, lit])
	await frames(1)


## Pass 829 (design bible 12.248): the Drowned Market fills the view round one landmark,
## the great scale that weighed its ore. Every foe, find, person and door it had is here.
func test_the_drowned_market_stands_round_its_great_scale() -> void:
	var id := "vorrhallow/drowned_market"
	var w := make_world({}, id)
	await frames(2)
	var here: Dictionary = w.catalog[id]
	check(here.size == Vector2i(80, 34) and here.screens == Vector2i(2, 1) and here.map == Vector2i(53, -10),
		"as tall as the view, in the map cells it had (%s, %s at %s)" % [here.size, here.screens, here.map])
	var room := w.room
	var levels := {}
	for x in range(1, 79):
		var y := 32
		while room.looks_solid(Vector2i(x, y)):
			y -= 1
		if not room._slope_cells.has(Vector2i(x, y + 1)):
			levels[y] = true
	check(levels.size() >= 6, "the floor stands at six heights or more (%s)" % [levels.keys()])
	var scales := room.get_children().filter(func(n: Node) -> bool: return n is GreatScale)
	check(scales.size() == 1, "one scale")
	var scale: GreatScale = scales[0]
	var stands := Rect2(scale.global_position + GreatScale.place().position, GreatScale.place().size)
	check(stands.size.y > 180.0 and stands.size.x > 220.0, "it is the largest thing there (%s)" % stands)
	var clear := true
	for x in range(int(stands.position.x / 16.0) + 1, int(stands.end.x / 16.0)):
		clear = clear and not room.is_solid_at(Vector2(x * 16 + 8, stands.position.y))
	check(clear, "and stands clear of the roof")
	var level := true
	for x: float in [-64.0, 0.0, 64.0]:
		level = level and room.is_solid_at(scale.global_position + Vector2(x, 2)) and not room.is_solid_at(scale.global_position + Vector2(x, -2))
	check(level, "on level ground")
	# The pans: decks with no plank, where the picture has them.
	var p := w.player
	for pan: Vector2 in [GreatScale.LOW_PAN, GreatScale.HIGH_PAN]:
		var at := scale.global_position + pan
		var cell := Vector2i(int(at.x / 16.0), int(at.y / 16.0))
		var decked := true
		for dx in range(-2, 2):
			decked = decked and room.is_one_way_at(Vector2((cell.x + dx) * 16 + 8, at.y + 2.0)) and not room._planks.has(cell + Vector2i(dx, 0))
		check(decked, "the pan at %s is a deck that only the scale draws" % pan)
		p.teleport(at + Vector2(0, -20))
		await frames(40)
		check(p.is_on_floor() and absf(p.global_position.y - at.y) < 2.0, "and the hero stands in it (%s)" % p.global_position)
	check(room._planks.has(Vector2i(55, 15)), "the hung step past it is a plank still")
	var reach := Reach.new({id: FileAccess.get_file_as_string(World.room_path(id))}, {}, true)
	var east := reach.reachable(Reach.key(id, 30, 25))
	check(east.has(Reach.key(id, 48, 16)) and east.has(Reach.key(id, 63, 13)) and east.has(Reach.key(id, 76, 24)),
		"past the fall the key, the chest and the stair ask for nothing")
	check(not reach.reachable(Reach.key(id, 3, 17)).has(Reach.key(id, 30, 25)), "and the fall is the wall it was")
	var foes := {}
	for n in room.get_children():
		if n is Enemy:
			var kind := String((n.get_script() as Script).get_global_name())
			foes[kind] = int(foes.get(kind, 0)) + 1
	check(foes == {"GlassSlug": 2, "CrystalDwarf": 1}, "its three foes are here (%s)" % foes)
	var lamps := func() -> int: return w.room.get_children().filter(func(n: Node) -> bool: return n is TownLamp).size()
	check(lamps.call() == 0, "no lamp burns while the city is drowned")
	# An old save: the key and the chest taken, and a rest at the old Ringreader's side.
	var old := GameState.fresh()
	old.collected[id + ":49,12"] = true
	old.collected[id + ":63,9"] = true
	old.ringreaders[id] = [57.0 * 16.0 + 8.0, 272.0]
	old.save_room = id
	old.save_pos = [57.0 * 16.0 + 8.0, 272.0]
	var now: Dictionary = GameState.sanitize(JSON.parse_string(JSON.stringify(old)))
	for cell: String in [":49,16", ":63,13"]:
		check(here.treasures.has(id + cell) and now.collected.get(id + cell, false), "an old save's find is taken still (%s)" % cell)
	for at: Array in [now.save_pos, now.ringreaders[id]]:
		check(room.is_solid_at(Vector2(at[0], float(at[1]) + 4.0)) and not room.is_solid_at(Vector2(at[0], float(at[1]) - 4.0)), "and it wakes on the dais (%s)" % [at])
	GameState.set_flag("boss:thane_vorrund")
	w._enter(id)
	await frames(2)
	check(lamps.call() == 3, "once the town wakes three lamps are lit (%d)" % lamps.call())
	var stood := 0
	for n in w.room.get_children():
		if n is Npc:
			var feet := (n as Node2D).global_position
			stood += int(w.room.is_solid_at(feet + Vector2(0, 4)) and not w.room.is_solid_at(feet + Vector2(0, -8)))
	check(stood == 5, "and its five people stand on its floors (%d)" % stood)
	w.queue_free()
	GameState.new_game()
	await frames(1)


## The scale's sheet is on the master palette, and its light is a picture of its own that
## breathes, and holds its breath with the Stillstone.
func test_the_great_scale_breathes_its_own_light() -> void:
	var scale := GreatScale.new()
	arena.add_child(scale)
	await frames(2)
	check(scale.get_children().filter(func(n: Node) -> bool: return n.is_in_group(RoomLight.GROUP)).size() == 1, "it is a light in the room")
	var low := 9.0
	var high := 0.0
	for i in 40:
		scale._process(GreatScale.BREATH / 40.0)
		low = minf(low, scale.breath())
		high = maxf(high, scale.breath())
	check(low < 0.75 and high > 0.98, "it breathes (%.2f to %.2f)" % [low, high])
	scale.queue_free()
	var master := {}
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/palette/master.json"))
	for hex: String in data.colors:
		master[Color(hex).to_rgba32()] = true
	var art := GreatScale.ART.get_image()
	var off := {}
	var pink := 0
	var lit := 0
	for y in art.get_height():
		for x in art.get_width():
			var c := art.get_pixel(x, y)
			if c.a == 0.0:
				continue
			if not master.has(c.to_rgba32()):
				off[c.to_html()] = true
			if x < art.get_width() / 2:
				pink += int(c.s > 0.4 and c.h > 0.78 and c.h < 0.92 and c.v > 0.5)
			else:
				lit += 1
	check(off.is_empty(), "it is on the master palette (%s)" % [off.keys()])
	check(pink == 0 and lit > 3000, "its light is a picture of its own (%d, %d)" % [pink, lit])
	await frames(1)


## Pass 828 (design bible 12.247): the Heart Stair fills the view and climbs round one
## landmark, a lesser heart of the flower, from under it to over its top. Every foe and
## door it had is here.
func test_the_heart_stair_climbs_round_a_lesser_heart() -> void:
	var id := "evercrown/heart_stair"
	var w := make_world({}, id)
	await frames(2)
	var here: Dictionary = w.catalog[id]
	check(here.size == Vector2i(60, 45) and here.screens == Vector2i(1, 2) and here.map == Vector2i(63, -10),
		"as wide as the view, in the map cells it had (%s, %s at %s)" % [here.size, here.screens, here.map])
	var room := w.room
	var hearts := room.get_children().filter(func(n: Node) -> bool: return n is LesserHeart)
	check(hearts.size() == 1, "one heart in it")
	var heart: LesserHeart = hearts[0]
	var stands := Rect2(heart.global_position + LesserHeart.place().position, LesserHeart.place().size)
	check(absf(stands.get_center().x - room.pixel_rect().get_center().x) < 32.0, "in the middle (%s)" % stands)
	check(room.is_solid_at(stands.position + Vector2(stands.size.x * 0.5, 1.0)) or room.is_solid_at(Vector2(stands.get_center().x, stands.position.y - 6.0)),
		"its trunk comes out of the roof")
	var rooted := true
	for x: float in [stands.position.x + 8.0, stands.get_center().x, stands.end.x - 8.0]:
		rooted = rooted and room.is_solid_at(Vector2(x, heart.global_position.y + 2.0)) and not room.is_solid_at(Vector2(x, heart.global_position.y - 2.0))
	check(rooted, "and it roots in level ground")
	# The join of the two pictures is behind the slab grown round the trunk.
	var join := heart.global_position.y + LesserHeart.SUNK - 239.0
	check(room.is_solid_at(Vector2(stands.get_center().x, join - 4.0)) and room.is_solid_at(Vector2(stands.get_center().x, join + 4.0)),
		"a slab has grown round its trunk where the pictures join")
	# Every footing: its height, and how wide it is.
	var widths := {}
	for y in range(5, 43):
		var run := 0
		for x in range(1, 60):
			var c := Vector2i(x, y)
			var foot := (room.looks_solid(c) or room.is_one_way_at(Vector2(x * 16 + 8, y * 16 + 2))) and not room.looks_solid(c + Vector2i.UP)
			if foot:
				run += 1
			if run > 1 and (not foot or x == 59):
				widths[run] = true
			if not foot:
				run = 0
	check(widths.size() >= 6, "its footings are of six widths or more (%s)" % [widths.keys()])
	# The climb passes under the heart, beside it on both sides, and over it.
	var set := {"glove": true}
	var reach := Reach.new({id: FileAccess.get_file_as_string(World.room_path(id))}, set, true)
	var nodes := reach.reachable(Reach.key(id, 3, 39))
	var under := false
	var over := false
	var sides := {}
	var out := false
	for k: String in nodes:
		var u := Reach.unkey(k)
		var at := Vector2(float(u[1]) * 16.0 + 8.0, float(u[2]) * 16.0)
		var beneath := at.x > stands.position.x and at.x < stands.end.x
		under = under or (beneath and at.y > stands.end.y)
		over = over or (beneath and at.y < heart.global_position.y - 239.0)
		if not beneath and at.y < stands.end.y:
			sides[at.x < stands.position.x] = true
		out = out or (int(u[1]) >= 57 and int(u[2]) == 11)
	check(under and over and sides.size() == 2 and out, "the climb goes under it, by both its sides and over it, to the way out (%s, %s, %s, %s)" % [under, over, sides, out])
	var foes := {}
	for n in room.get_children():
		if n is Enemy:
			var kind := String((n.get_script() as Script).get_global_name())
			foes[kind] = int(foes.get(kind, 0)) + 1
	check(foes == {"GlassSlug": 1, "CrystalDwarf": 1, "ClockworkHound": 1, "ThunderBeetle": 1, "ShadeKnight": 2, "IronDwarf": 1, "LeafMantis": 1},
		"the eight foes it had are here (%s)" % foes)
	w.queue_free()
	await frames(1)


## The heart lights the stair on the Everbloom's beat until the flower is cut, and is on
## the zone's colors: no red, which is for what hurts (12.48).
func test_the_lesser_heart_stops_with_the_everbloom() -> void:
	var heart := LesserHeart.new()
	arena.add_child(heart)
	await frames(2)
	var lights := heart.get_children().filter(func(n: Node) -> bool: return n.is_in_group(RoomLight.GROUP))
	check(heart.alight() and lights.size() == 1, "it is a light in the room")
	var low := 9.0
	var high := 0.0
	for i in 60:
		await frames(1)
		low = minf(low, heart.beat())
		high = maxf(high, heart.beat())
	check(low < 0.8 and high > 0.95, "it beats (%.2f to %.2f)" % [low, high])
	GameState.set_flag("cleared")
	var dead := LesserHeart.new()
	arena.add_child(dead)
	await frames(1)
	check(not dead.alight() and dead.get_child_count() == 0, "once the flower is cut it is still and dark")
	GameState.new_game()
	heart.queue_free()
	dead.queue_free()
	var master := {}
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/palette/master.json"))
	for hex: String in data.colors:
		master[Color(hex).to_rgba32()] = true
	var art := LesserHeart.ART.get_image()
	var off := {}
	var red := 0
	var bright := 0
	var lit := 0
	for y in art.get_height():
		for x in art.get_width():
			var c := art.get_pixel(x, y)
			if c.a == 0.0:
				continue
			if not master.has(c.to_rgba32()):
				off[c.to_html()] = true
			red += int(c.s > 0.5 and (c.h < 0.05 or c.h > 0.95) and c.v > 0.3)
			if x < art.get_width() / 2:
				bright += int(c.v > 0.65)
			else:
				lit += 1
	check(off.is_empty(), "it is on the master palette (%s)" % [off.keys()])
	check(red == 0, "nothing on it is red (%d)" % red)
	check(bright == 0 and lit > 800, "its light is a picture of its own (%d, %d)" % [bright, lit])
	await frames(1)


## Pass 826 (design bible 12.245): the Root Shrine fills the view round one landmark, the
## standing stone in its cradle of roots, which is the room's shrine. Every find, door and
## rest it had is here.
func test_the_root_shrine_stands_in_its_cradle() -> void:
	var id := "heartwood/root_shrine"
	var w := make_world({}, id)
	await frames(2)
	var here: Dictionary = w.catalog[id]
	check(here.size == Vector2i(60, 34) and here.screens == Vector2i(1, 1) and here.map == Vector2i(5, 1),
		"as large as the view, in the map cell it had (%s, %s at %s)" % [here.size, here.screens, here.map])
	var room := w.room
	var levels := {}
	var roofs := {}
	for x in range(1, 59):
		var y := 0
		while room.looks_solid(Vector2i(x, y)):
			y += 1
		roofs[y] = true
		while not room.looks_solid(Vector2i(x, y)):
			y += 1
		if not room._slope_cells.has(Vector2i(x, y)):
			levels[y] = true
	check(roofs.size() >= 8, "the roof is one shape at many heights (%d)" % roofs.size())
	check(levels.size() >= 4, "the floor stands at four heights or more (%s)" % [levels.keys()])
	check(room._plain_slopes().size() >= 12, "and falls between them by slopes (%d)" % room._plain_slopes().size())
	var cradles := room.get_children().filter(func(n: Node) -> bool: return n is RootCradle)
	var shrines := room.get_children().filter(func(n: Node) -> bool: return n is SaveShrine)
	check(cradles.size() == 1 and shrines.size() == 1, "one stone in its cradle, and one shrine")
	var cradle: RootCradle = cradles[0]
	var shrine: SaveShrine = shrines[0]
	check(cradle.shrine == shrine and shrine.housed, "the stone is the shrine")
	var stands := Rect2(cradle.global_position + RootCradle.place().position, RootCradle.place().size)
	check(stands.size.y > 200.0, "it is taller than four men (%s)" % stands)
	check(room.is_solid_at(stands.position + Vector2(stands.size.x * 0.5, 2.0)), "its root comes out of the roof")
	var on_ground := true
	for x: float in [stands.position.x + 8.0, stands.get_center().x, stands.end.x - 8.0]:
		on_ground = on_ground and room.is_solid_at(Vector2(x, stands.end.y + 2.0)) and not room.is_solid_at(Vector2(x, stands.end.y - 2.0))
	check(on_ground, "and meets level ground on both sides")
	# A rest there brightens the rune.
	var p := w.player
	p.teleport(shrine.global_position)
	await frames(2)
	var before := cradle.breath()
	var slot := GameState.slot
	GameState.slot = 9
	shrine.interact(p)
	check(cradle.breath() > 0.99 and before < 0.95, "a rest lights the stone (%.2f to %.2f)" % [before, cradle.breath()])
	check(GameState.data.save_room == id, "and saves")
	GameState.delete_save(9)
	GameState.slot = slot
	# An old save: a rest at the shrine, the Mana Dew taken.
	var old := GameState.fresh()
	old.save_room = id
	old.save_pos = [20 * 16 + 8.0, 20 * 16.0]  # where the shrine stood in the old room
	old.collected[id + ":3,11"] = true
	var now: Dictionary = GameState.sanitize(JSON.parse_string(JSON.stringify(old)))
	check(Vector2(float(now.save_pos[0]), float(now.save_pos[1])) == shrine.global_position, "an old save wakes at the stone (%s)" % [now.save_pos])
	check(here.treasures.has(id + ":3,17") and now.collected.get(id + ":3,17", false), "and has its Mana Dew still")
	var again: Dictionary = GameState.sanitize(JSON.parse_string(JSON.stringify(now)))
	check(again.save_pos == now.save_pos, "and is moved once")
	w.queue_free()
	GameState.new_game()
	await frames(1)


## The stone's sheet is on the master palette, and a shrine with no greater stone over it
## still draws its own.
func test_the_root_cradle_is_on_the_palette() -> void:
	var master := {}
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/palette/master.json"))
	for hex: String in data.colors:
		master[Color(hex).to_rgba32()] = true
	var art := RootCradle.ART.get_image()
	var off := {}
	var lit := 0
	for y in art.get_height():
		for x in art.get_width():
			var c := art.get_pixel(x, y)
			if c.a == 0.0:
				continue
			if not master.has(c.to_rgba32()):
				off[c.to_html()] = true
			lit += int(x >= art.get_width() / 2)
	check(off.is_empty(), "it is on the master palette (%s)" % [off.keys()])
	check(lit > 800, "its light is a picture of its own (%d)" % lit)
	var plain := SaveShrine.new()
	arena.add_child(plain)
	var cradle := RootCradle.new()
	cradle.position = plain.position + Vector2(RootCradle.HOUSES * 2.0, 0)
	arena.add_child(cradle)
	await frames(1)
	check(not plain.housed and cradle.shrine == null, "a shrine that stands apart keeps its own stone")
	plain.queue_free()
	cradle.queue_free()
	await frames(1)


## Pass 827 (design bible 12.246): the Marsh Road fills the view round one landmark, the
## scribe's punt in its bog oak, whose lamp burns the largest pocket out of the fog. The
## punt is a deck the hero stands on, and every find, door and foe the road had is here.
func test_the_marsh_road_stands_round_the_scribes_punt() -> void:
	var id := "haar/marsh_road"
	var w := make_world({}, id)
	await frames(2)
	var here: Dictionary = w.catalog[id]
	check(here.size == Vector2i(60, 34) and here.screens == Vector2i(1, 1) and here.map == Vector2i(32, -7),
		"as large as the view, in the map cell it had (%s, %s at %s)" % [here.size, here.screens, here.map])
	var room := w.room
	var levels := {}
	for x in range(1, 59):
		var y := 32
		while room.looks_solid(Vector2i(x, y)):
			y -= 1
		if not room._slope_cells.has(Vector2i(x, y + 1)):
			levels[y] = true
	check(levels.size() >= 4, "the floor stands at four heights or more (%s)" % [levels.keys()])
	var punts := room.get_children().filter(func(n: Node) -> bool: return n is ScribesPunt)
	check(punts.size() == 1, "one punt in one oak")
	var punt: ScribesPunt = punts[0]
	var stands := Rect2(punt.global_position + ScribesPunt.place().position, ScribesPunt.place().size)
	check(stands.size.y > 200.0, "it is taller than four men (%s)" % stands)
	var on_ground := true
	for x: float in [stands.position.x + 24.0, stands.get_center().x, stands.end.x - 24.0]:
		on_ground = on_ground and room.is_solid_at(Vector2(x, punt.global_position.y + 2.0)) and not room.is_solid_at(Vector2(x, punt.global_position.y - 2.0))
	check(on_ground, "and roots in level ground")
	# The gunwale: a deck with no plank, rope or leg, where the picture has it.
	var deck := punt.global_position + Vector2(0, ScribesPunt.GUNWALE)
	var decked := true
	var plain := true
	for x in range(30, 40):
		decked = decked and room.is_one_way_at(Vector2(x * 16 + 8, deck.y + 2.0))
		plain = plain and not room._planks.has(Vector2i(x, 15)) and room.tiles.get_cell_source_id(Vector2i(x, 15)) == -1
	check(decked and plain, "the gunwale is a deck that only the punt draws")
	check(room._planks.has(Vector2i(26, 18)), "and the step beside it is a plank still")
	check(room.surface_at(deck + Vector2(0, 2)) == "plank", "it sounds as wood (%s)" % room.surface_at(deck + Vector2(0, 2)))
	var p := w.player
	p.teleport(deck + Vector2(-8, -24))
	await frames(40)
	check(p.is_on_floor() and absf(p.global_position.y - deck.y) < 2.0, "the hero stands in it (%s, deck %s)" % [p.global_position, deck.y])
	# The lamp is the road's great light, to the fog and to the room.
	var flame := punt.global_position + ScribesPunt.FLAME
	check(punt.lamp.global_position.distance_to(flame) < 0.1 and punt.lamp.is_in_group("light") and punt.lamp.is_in_group(RoomLight.GROUP),
		"its lamp clears the fog and lights the room")
	var widest := 0.0
	for n in runner.get_tree().get_nodes_in_group("light"):
		if n != punt.lamp and room.is_ancestor_of(n):
			widest = maxf(widest, float(n.get("light_radius")))
	check(punt.lamp.light_radius > widest * 1.5, "and no other light there comes near it (%.0f to %.0f)" % [punt.lamp.light_radius, widest])
	# An old save: the scroll and the chest taken in the old room.
	var old := GameState.fresh()
	old.collected[id + ":21,14"] = true
	old.collected[id + ":26,10"] = true
	var now: Dictionary = GameState.sanitize(JSON.parse_string(JSON.stringify(old)))
	for cell: String in [":32,14", ":48,11"]:
		check(here.treasures.has(id + cell) and now.collected.get(id + cell, false), "an old save's find is taken still (%s)" % cell)
	w.queue_free()
	GameState.new_game()
	await frames(1)


## The punt's sheet is on the master palette, and its light is a picture of its own.
func test_the_scribes_punt_is_on_the_palette() -> void:
	var master := {}
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/palette/master.json"))
	for hex: String in data.colors:
		master[Color(hex).to_rgba32()] = true
	var art := ScribesPunt.ART.get_image()
	var off := {}
	var lit := 0
	for y in art.get_height():
		for x in art.get_width():
			var c := art.get_pixel(x, y)
			if c.a == 0.0:
				continue
			if not master.has(c.to_rgba32()):
				off[c.to_html()] = true
			lit += int(x >= art.get_width() / 2)
	check(off.is_empty(), "it is on the master palette (%s)" % [off.keys()])
	check(lit > 800, "its light is a picture of its own (%d)" % lit)


## Carillon: rest at the Broken Shrine with the Life Fruit taken and the Sky
## Steps chest opened; the save brings it all back, and the rooms rebuild that way.
func test_spires_state_survives_a_save_round_trip() -> void:
	var slot_was := GameState.slot
	var w := make_world({}, "spires/sky_steps")
	GameState.slot = SAVE_SLOT
	w.player.abilities["stride"] = true
	await frames(2)
	var chest: Chest = null
	for c in w.room.get_children():
		if c is Chest:
			chest = c
	check(chest != null, "the Sky Steps chest is there")
	chest.interact(w.player)
	w._enter("spires/broken_shrine")
	await frames(2)
	var fruit: ItemPickup = null
	var shrine: SaveShrine = null
	var beetles := 0
	for c in w.room.get_children():
		if c is ItemPickup and (c as ItemPickup).kind == "life_fruit":
			fruit = c
		elif c is SaveShrine:
			shrine = c
		elif c is ThunderBeetle:
			beetles += 1
	check(fruit != null and shrine != null and beetles == 1, "the shrine, its Life Fruit and a beetle are there")
	var hp0 := int(GameState.data.max_hp)
	fruit.grant(w.player)
	w.save_at(shrine.global_position)
	check(GameState.has_save(SAVE_SLOT), "resting at the shrine writes the save")
	GameState.new_game()
	check(int(GameState.data.max_hp) == hp0, "a new game starts without the fruit")
	check(GameState.load_game(SAVE_SLOT), "and the save loads")
	check(GameState.data.save_room == "spires/broken_shrine", "the save room is the Broken Shrine (%s)" % GameState.data.save_room)
	check(GameState.has_ability("stride"), "the Stride survives")
	check(int(GameState.data.max_hp) > hp0, "the Life Fruit's health survives")
	w._enter("spires/broken_shrine")
	await frames(2)
	var left := false
	for c in w.room.get_children():
		left = left or (c is ItemPickup and (c as ItemPickup).kind == "life_fruit")
	check(not left, "the fruit doesn't grow back")
	w._enter("spires/sky_steps")
	await frames(2)
	var open := false
	for c in w.room.get_children():
		if c is Chest:
			open = not (c as Chest).is_in_group("interactable")
	check(open, "and the chest stays open")
	GameState.delete_save(SAVE_SLOT)
	GameState.slot = slot_was



func _arena_quiet(w: World) -> bool:
	return runner.get_tree().get_first_node_in_group("boss") == null


func test_death_respawns_at_last_shrine_and_purse_persists() -> void:
	var slot_was := GameState.slot
	var w := make_world(_rooms(), "test/a", cell_feet(10, 19))
	GameState.slot = SAVE_SLOT
	await frames(5)
	w.player.input.up_pressed = true
	await frames(2)
	w.use_door(1)
	await frames(2)
	check(w.room.id == "test/b", "moved to room B")
	w.player.teleport(cell_feet(25, 19))
	w.player.gold = 100
	w.player.take_damage(9999)
	await frames(2)
	check(GameState.data.purse.get("room", "") == "test/b", "purse recorded in room B")
	await frames(int(w.player.combat.respawn_delay * 60) + 10)
	check(not w.player.dead and w.room.id == "test/a", "respawned in the shrine room (in %s)" % w.room.id)
	check(absf(w.player.global_position.x - (10 * 16 + 8)) < 2.0, "respawned at the shrine")
	w.use_door(1)
	await frames(2)
	var purses := 0
	for c in w.room.get_children():
		if c is GoldPurse:
			purses += 1
	check(purses == 1, "the purse is waiting in room B")
	GameState.delete_save(SAVE_SLOT)
	GameState.slot = slot_was



# --- Pickups ---------------------------------------------------------------------

func test_life_fruit_and_shards() -> void:
	var w := make_world(_rooms({Vector2i(8, 19): "L", Vector2i(12, 19): "F", Vector2i(14, 19): "F", Vector2i(16, 19): "F", Vector2i(18, 19): "*"}), "test/a", cell_feet(6, 19))
	await frames(5)
	var hp0 := w.player.max_hp
	var flask0 := w.player.flask_max
	w.player.input.move_x = 1
	await frames(74)
	w.player.input.move_x = 0
	await frames(10)
	check(w.player.max_hp == hp0 + GameState.LIFE_FRUIT_HP, "Life Fruit adds half a mask (%d)" % w.player.max_hp)
	check(w.player.flask_max == flask0 + 1, "three Potion Shards add a flask charge")
	check(int(GameState.data.grain_shards) == 1, "one Grain Shard counted")
	check(int(GameState.data.max_hp) == w.player.max_hp, "stats captured into the game state")
	w.player.input.move_x = 0
	w.use_door(1)
	await frames(2)
	w.use_door(1)
	await frames(2)
	var items := 0
	for c in w.room.get_children():
		if c is ItemPickup:
			items += 1
	check(items == 0, "collected items don't come back")


func test_grain_shards_give_a_skill_point() -> void:
	var w := make_world(_rooms({Vector2i(8, 19): "*", Vector2i(10, 18): "*", Vector2i(12, 19): "*"}), "test/a", cell_feet(6, 19))
	await frames(5)
	w.player.input.move_x = 1
	await frames(50)
	check(int(GameState.data.skill_points) == 1, "three Grain Shards make a skill point")


func test_glove_pickup_grants_wall_jump() -> void:
	var w := make_world(_rooms({Vector2i(8, 19): "G"}), "test/a", cell_feet(6, 19))
	check(not w.player.abilities.glove, "a new game starts without the glove")
	await frames(5)
	w.player.input.move_x = 1
	await frames(20)
	check(w.player.abilities.glove and GameState.has_ability("glove"), "glove picked up")


func test_chest_opens_once() -> void:
	var w := make_world(_rooms({Vector2i(8, 19): "$"}), "test/a", cell_feet(8, 19))
	await frames(5)
	w.player.input.up_pressed = true
	await frames(2)
	var coins := 0
	var chest: Chest = null
	for c in w.room.get_children():
		if c is Coin:
			coins += 1
		elif c is Chest:
			chest = c
	check(chest != null and chest.is_open(), "chest opened")
	check(coins > 0, "gold sprays out (%d coins)" % coins)
	await frames(90)
	check(w.player.gold == 100, "all chest gold collected (%d)" % w.player.gold)
	w.use_door(1)
	await frames(2)
	w.use_door(1)
	await frames(2)
	for c in w.room.get_children():
		if c is Chest:
			chest = c
	check(chest.is_open() and not chest.is_in_group("interactable"), "chest stays open after leaving")


func test_root_heart_opens_the_root_gate_for_good() -> void:
	var extra := {Vector2i(8, 19): "N", Vector2i(30, 17): "R", Vector2i(30, 18): "R", Vector2i(30, 19): "R"}
	var texts := _rooms(extra)
	var w := make_world(texts, "test/a", cell_feet(27, 19))
	var p := w.player
	await frames(2)
	p.input.move_x = 1
	await frames(40)
	p.input.move_x = 0
	check(p.global_position.x < 30 * Room.TILE, "the roots block the way (x %.0f)" % p.global_position.x)
	# Walk to the heart and strike it.
	p.teleport(cell_feet(6, 19))
	p.facing = 1
	await frames(2)
	p.input.attack_pressed = true
	await frames(12)
	var heart: RootHeart = null
	for c in w.room.get_children():
		if c is RootHeart:
			heart = c
	check(heart != null and heart.struck, "the blade strikes the Root Heart")
	check(GameState.flag("roots:test/a"), "and the room remembers")
	p.teleport(cell_feet(27, 19))
	await frames(45)
	p.input.move_x = 1
	await frames(40)
	p.input.move_x = 0
	check(p.global_position.x > 31 * Room.TILE, "the gate has drawn back (x %.0f)" % p.global_position.x)
	var again := Room.from_text(texts["test/a"], "test/a")
	arena.add_child(again)
	var still_open := true
	var passable := true
	for c in again.get_children():
		if c is RootGate:
			if not (c as RootGate).open:
				still_open = false
			for s in c.get_children():
				if s is CollisionShape2D and not (s as CollisionShape2D).disabled:
					passable = false
	check(still_open, "it stays open on the next visit")
	check(passable, "and its roots don't block the way (no solid shape left behind)")
	again.queue_free()


func test_fake_wall_is_passable() -> void:
	var extra := {}
	for y in range(1, 20):
		extra[Vector2i(14, y)] = "%"
	var w := make_world(_rooms(extra), "test/a", cell_feet(12, 19))
	await frames(5)
	w.player.input.move_x = 1
	await frames(30)
	check(w.player.global_position.x > 15 * 16, "walked through the fake wall (x %.0f)" % w.player.global_position.x)
	check(GameState.flag("secret:test/a"), "secret found flag set")


## Seer's Lens (bible A7): illusory walls shimmer at their seams and hidden
## planks (legend `i`) show faintly, but only while you carry it.
func test_seers_lens_shows_seams_and_hidden_planks() -> void:
	var extra := {}
	for y in range(14, 20):
		extra[Vector2i(14, y)] = "%"
	for x in range(24, 30):
		extra[Vector2i(x, 15)] = "i"
	var w := make_world(_rooms(extra), "test/a", cell_feet(12, 19))
	w.player.abilities["seers_lens"] = false
	await frames(30)
	check(w.room.sheen != null and w.room.phantoms != null, "the room has a sheen and a hidden plank layer")
	check(w.room.sheen.strength == 0.0 and w.room.phantoms.modulate.a == 0.0, "without the Lens nothing shows")
	w.player.abilities["seers_lens"] = true
	await frames(40)
	check(w.room.sheen.strength == 1.0, "with it the seams shimmer (strength %.2f)" % w.room.sheen.strength)
	check(w.room.phantoms.modulate.a > 0.2 and w.room.phantoms.modulate.a < 0.6, "and the hidden planks show faintly (alpha %.2f)" % w.room.phantoms.modulate.a)


func test_hidden_planks_hold_you_up_unseen() -> void:
	var extra := {}
	for x in range(8, 14):
		extra[Vector2i(x, 14)] = "i"
	var w := make_world(_rooms(extra), "test/a", cell_feet(11, 12))
	w.player.abilities["seers_lens"] = false
	await frames(40)
	check(w.player.is_on_floor() and absf(w.player.global_position.y - 14 * 16) < 2.0,
		"stood on an unseen plank (y %.0f)" % w.player.global_position.y)
	check(w.room.is_one_way_at(Vector2(11 * 16 + 8, 14 * 16 + 4)), "it is a one-way plank")


func test_the_seers_lens_waits_in_the_crypt_below_the_flooded_hall() -> void:
	GameState.new_game()
	var w := make_world({}, "vorrhallow/seers_lens_crypt")
	w.player.abilities["seers_lens"] = false
	await frames(2)
	var seers_lens: ItemPickup = null
	for c in w.room.get_children():
		if c is ItemPickup and (c as ItemPickup).kind == "seers_lens":
			seers_lens = c
	check(seers_lens != null, "the Seer's Lens lies on the crypt's dais")
	if seers_lens == null:
		return
	seers_lens.grant(w.player)
	check(w.player.abilities.get("seers_lens", false) and GameState.has_ability("seers_lens"), "taking it gives the Lens for good")
	var way_on: Rect2 = w.room.doors[2].rect
	check(w.room.doors[2].target == "vorrhallow/drowned_nave" and w.room.is_secret_at(way_on.get_center()),
		"the way on to the lower halls is behind an illusory wall")
	var hall := Room.from_file("res://levels/vorrhallow/flooded_hall.room")
	check(hall.doors[2].target == "vorrhallow/sunken_stair", "the flooded hall's west door leads down the stair")
	hall.free()


func test_cracked_wall_stays_broken() -> void:
	var w := make_world(_rooms({Vector2i(12, 19): "C"}), "test/a", cell_feet(10, 19))
	w.player.abilities.delvers_pick = true
	await frames(5)
	var block: CrackedBlock = null
	for c in w.room.get_children():
		if c is CrackedBlock:
			block = c
	check(block != null and not block.respawns, "world cracked blocks don't regrow")
	block.break_block()
	w.use_door(1)
	await frames(2)
	w.use_door(1)
	await frames(2)
	var left := 0
	for c in w.room.get_children():
		if c is CrackedBlock:
			left += 1
	check(left == 0, "broken wall is remembered")


# --- Map and dialog --------------------------------------------------------------

func test_catalog_reads_map_and_doors() -> void:
	var w := make_world(_rooms())
	var a: Dictionary = w.catalog["test/a"]
	check(a.map == Vector2i(0, 0) and a.screens == Vector2i(1, 1), "room A at map 0,0, one screen")
	check(a.doors[1].edge == "right" and a.doors[1].target == "test/b", "door 1 is a right edge door to B")
	check(a.doors[2].edge == "bottom", "door 2 is a floor door")
	check(a.shrines.size() == 1, "shrine listed for the map")
	check(w.catalog["test/b"].doors[3].edge == "inner", "B's door 3 is an inner door")
	check(MapScreen.room_rect(w.catalog["test/c"]).position == Vector2(1, 1) * MapScreen.CELL, "map rect uses the map position")


func test_every_real_door_has_a_matching_door() -> void:
	var w := World.new()
	arena.add_child(w)
	w.build_catalog()
	var bad: Array[String] = []
	for room_id: String in w.catalog:
		var info: Dictionary = w.catalog[room_id]
		for n: int in info.doors:
			var d: Dictionary = info.doors[n]
			if not w.catalog.has(d.target):
				bad.append("%s door %d -> missing %s" % [room_id, n, d.target])
				continue
			var back: Dictionary = w.catalog[d.target].doors.get(d.target_door, {})
			if back.is_empty() or back.target != room_id or back.target_door != n:
				bad.append("%s door %d -> %s door %d does not lead back" % [room_id, n, d.target, d.target_door])
	check(bad.is_empty(), "all doors in levels/ pair up: %s" % ", ".join(bad))


func test_tablet_opens_dialog() -> void:
	var rooms := _rooms()
	rooms["test/a"] = rooms["test/a"].replace("---", "sign: 8, 19, First page|Second page\n---")
	var w := make_world(rooms, "test/a", cell_feet(8, 19))
	var got := []
	var listener := func(who: String, pages: Array) -> void: got.append(pages)
	GameState.dialog_requested.connect(listener)
	await frames(5)
	w.player.input.up_pressed = true
	await frames(2)
	GameState.dialog_requested.disconnect(listener)
	check(got.size() == 1 and got[0].size() == 2, "reading a tablet opens a two-page dialog")


## Pass 431: a sign read and put away with the buttons. Pass 430 found the
## press that closes a menu read again by the hero; the dialog box does not
## pause the game but freezes the hero, so it needed its own look. A tablet
## is read with a real Up, and the box put away with each of its buttons,
## held: Jump must not jump, Attack must not swing, and Up must not read the
## tablet straight back open. A fresh Up reads it again.
func test_a_sign_is_read_and_put_away_with_the_buttons() -> void:
	var rooms := _rooms()
	rooms["test/a"] = rooms["test/a"].replace("---", "sign: 8, 19, Hi\n---")
	var w := make_world(rooms, "test/a", cell_feet(8, 19))
	var box := DialogBox.new()
	arena.add_child(box)
	var p := w.player
	p.input = PlayerInput.new()
	await frames(5)
	for button: String in ["jump", "attack", "move_up"]:
		Input.action_press("move_up")
		await frames(2)
		Input.action_release("move_up")
		await frames(2)
		check(box.is_open and p.frozen, "%s: Up reads the tablet, and the hero waits" % button)
		await frames(int(DialogBox.INPUT_GRACE * 60.0) + 10)
		var at := p.global_position
		Sfx.recent.clear()
		Input.action_press(button)
		var moved := false
		var reopened := false
		var closed := false
		for i in 20:
			await frames(1)
			closed = closed or not box.is_open
			if closed and box.is_open:
				reopened = true
			if p.velocity.length() > 1.0 or p.is_attacking:
				moved = true
		Input.action_release(button)
		await frames(2)
		check(closed and not reopened and not box.is_open and not p.frozen, "%s puts the box away and it stays away" % button)
		check(not moved and p.global_position.distance_to(at) < 1.0 and not Sfx.recent.has("jump") and not Sfx.recent.has("slash"),
			"and the hero does not move on it (%s, %s)" % [p.global_position - at, Sfx.recent])
		await frames(5)
	Input.action_press("move_up")
	await frames(2)
	Input.action_release("move_up")
	await frames(2)
	check(box.is_open, "a fresh Up reads it again")
	box.close()
	box.free()
	var note := FileAccess.get_file_as_string("res://docs/design-bible.md")
	check(note.contains("`test_a_sign_is_read_and_put_away_with_the_buttons`"), "the bible names the test")

## Pass 435: a sign read beside a foe. The dialog box froze the hero but not
## the world (pass 431), so a foe walking up while a tablet was read struck a
## reader who could not move. Pass 435 kept a frozen hero from harm, which
## pass 436 found made a tablet read as a blow came down a dodge for any blow,
## guardians' included (thirteen arenas hold tablets). The box now pauses the
## world as a menu does. A Rot Dwarf winds up beside a tablet, and Up reads it
## for real five steps before his blade lands: the dwarf holds still for five
## seconds and nothing lands. Put away with Attack, the same blow lands.
func test_a_sign_is_read_safely_beside_a_foe() -> void:
	var rooms := _rooms({Vector2i(11, 19): "D"})
	rooms["test/a"] = rooms["test/a"].replace("---", "sign: 8, 19, Hi\n---")
	var w := make_world(rooms, "test/a", cell_feet(8, 19))
	var box := DialogBox.new()
	arena.add_child(box)
	var p := w.player
	p.input = PlayerInput.new()
	p.hp = 60
	var dwarf: RotDwarf = null
	for c in w.room.get_children():
		if c is RotDwarf:
			dwarf = c
	check(dwarf != null, "a Rot Dwarf stands by the tablet")
	await frames(5)
	for i in 240:
		if dwarf.state == "windup" and dwarf.state_time >= RotDwarf.WINDUP - 6.0 / 60.0:
			break
		await frames(1)
	check(dwarf.state == "windup", "the dwarf winds up at the hero by the tablet")
	Input.action_press("move_up")
	for i in 3:
		if box.is_open:
			break
		await frames(1)
	Input.action_release("move_up")
	check(box.is_open and p.frozen and arena.get_tree().paused, "Up reads the tablet as the blow comes down, and the world holds")
	var held := dwarf.state_time
	for i in 300:
		await runner.get_tree().process_frame
	check(dwarf.state == "windup" and is_equal_approx(dwarf.state_time, held), "the dwarf holds still while the tablet is read (%s, %.3f s)" % [dwarf.state, dwarf.state_time])
	check(p.hp == 60 and box.is_open, "and nothing lands while the box is open (HP %d)" % p.hp)
	Input.action_press("attack")
	await runner.get_tree().process_frame
	await runner.get_tree().process_frame
	Input.action_release("attack")
	check(not box.is_open and not p.frozen and not arena.get_tree().paused, "Attack puts the box away and the world goes on")
	var landed := -1
	for i in 30:
		await frames(1)
		if landed < 0 and p.hp < 60:
			landed = i
	check(landed >= 0, "the blow the tablet was read under still lands (step %d, HP %d)" % [landed, p.hp])
	box.free()
	var note := FileAccess.get_file_as_string("res://docs/design-bible.md")
	check(note.contains("`test_a_sign_is_read_safely_beside_a_foe`"), "the bible names the test")

## Pass 440: a press buffered as a sign is read. Jump, Dash, Attack and Throw
## wait in a buffer for their moment (6.7), and a sign read with Up freezes
## the hero. Pressed in the same frame as the Up, the other press went into
## its buffer before the sign opened, and once the sign was put away the hero
## leapt, dashed or swung with no press of their own. Up and each button
## pressed together for real at a tablet: the sign opens, and put away, the
## hero stands still. A fresh press afterwards is the hero's. A shop (a pause)
## and an inner door (a hold) are tried the same way.
func test_a_press_made_with_the_up_that_reads_a_sign_is_dropped() -> void:
	for button: String in ["jump", "attack", "dash"]:
		var rooms := _rooms()
		rooms["test/a"] = rooms["test/a"].replace("---", "sign: 8, 19, Hi\n---")
		var w := make_world(rooms, "test/a", cell_feet(8, 19))
		var box := DialogBox.new()
		arena.add_child(box)
		var p := w.player
		p.abilities["stride"] = true
		p.input = PlayerInput.new()
		await frames(5)
		Input.action_press("move_up")
		Input.action_press(button)
		await frames(2)
		Input.action_release("move_up")
		Input.action_release(button)
		check(box.is_open and p.frozen, "%s with Up: the sign opens" % button.capitalize())
		await frames(int(DialogBox.INPUT_GRACE * 60.0) + 4)
		var at := p.global_position
		Input.action_press("move_up")
		await runner.get_tree().process_frame
		await runner.get_tree().process_frame
		Input.action_release("move_up")
		var moved := false
		for i in 20:
			await frames(1)
			if p.velocity.length() > 1.0 or p.is_attacking or p.is_dashing:
				moved = true
		check(not box.is_open and not moved and p.global_position.distance_to(at) < 1.0,
			"and put away, the %s pressed with the Up does not fire (%s)" % [button, p.global_position - at])
		Input.action_press(button)
		var fresh := false
		for i in 4:
			await frames(1)
			fresh = fresh or p.velocity.y < -1.0 or p.is_attacking or p.is_dashing
		Input.action_release(button)
		check(fresh, "a fresh %s afterwards is the hero's" % button.capitalize())
		box.free()
		w.free()
		await frames(2)
	# A shop pauses the game without freezing the hero.
	var rooms := _rooms()
	rooms["test/a"] = rooms["test/a"].replace("---", "npc: 8, 19, arms_dealer\n---")
	var sw := make_world(rooms, "test/a", cell_feet(8, 19))
	var menu := ListMenu.new()
	arena.add_child(menu)
	var sp := sw.player
	sp.input = PlayerInput.new()
	await frames(5)
	Input.action_press("move_up")
	Input.action_press("jump")
	await frames(2)
	Input.action_release("move_up")
	Input.action_release("jump")
	check(menu.is_open and arena.get_tree().paused and not sp.frozen, "Jump with Up at the arms dealer: his shop opens")
	await frames(int(ListMenu.INPUT_GRACE * 60.0) + 4)
	menu.close()
	var leapt := false
	for i in 20:
		await frames(1)
		leapt = leapt or sp.velocity.y < -1.0
	check(not menu.is_open and not leapt, "and with the shop left, the Jump pressed with the Up does not fire")
	menu.free()
	sw.free()
	await frames(2)
	# An inner door freezes the hero through its fade, without a pause.
	for button: String in ["jump", "attack"]:
		var w := make_world(_rooms(), "test/b", cell_feet(30, 19))
		var p := w.player
		p.input = PlayerInput.new()
		await frames(10)
		Input.action_press("move_up")
		Input.action_press(button)
		await frames(2)
		Input.action_release("move_up")
		Input.action_release(button)
		var arrived := false
		var moved := false
		for i in 60:
			await frames(1)
			if w.room.id == "test/c" and not p.frozen:
				arrived = true
			if arrived and (p.velocity.y < -1.0 or p.is_attacking):
				moved = true
		check(arrived and not moved, "%s with Up at an inner door: through it, and the %s does not fire on arrival" % [button.capitalize(), button])
		w.free()
		await frames(2)
	var note := FileAccess.get_file_as_string("res://docs/design-bible.md").get_slice("\n### 6.7 ", 1)
	check(note.contains("`test_a_press_made_with_the_up_that_reads_a_sign_is_dropped`"), "6.7 names the test")



## Pass 251: a sign says what the world has become. Lines on one cell are one
## tablet, and it reads the first whose flags hold at the moment it is read.
func test_a_tablet_reads_what_the_world_has_become() -> void:
	var rooms := _rooms()
	rooms["test/a"] = rooms["test/a"].replace("---", "sign: 8, 19, [spring:heartwood boss:gnarlmaw] Both|Done\nsign: 8, 19, [spring:heartwood] After\nsign: 8, 19, Before\n---")
	var w := make_world(rooms, "test/a", cell_feet(8, 19))
	await frames(3)
	var tablets: Array[LoreTablet] = []
	for n in w.room.get_children():
		if n is LoreTablet:
			tablets.append(n)
	check(tablets.size() == 1, "three lines on one cell make one tablet (%d)" % tablets.size())
	if tablets.is_empty():
		return
	var got := []
	var listener := func(_who: String, pages: Array) -> void: got.append(pages)
	GameState.dialog_requested.connect(listener)
	tablets[0].interact(w.player)
	GameState.set_flag("spring:heartwood")
	tablets[0].interact(w.player)
	GameState.set_flag("boss:gnarlmaw")
	tablets[0].interact(w.player)
	GameState.dialog_requested.disconnect(listener)
	check(got == [["Before"], ["After"], ["Both", "Done"]], "it reads Before, then After, then Both as the flags are set, without leaving the room (%s)" % [got])


## Pass 251: every sign that foretold a change the world makes has a line for
## after it, and every bracketed flag is one the game can set.
func test_every_world_change_rewrites_its_sign() -> void:
	var catalog := {}
	for zone in DirAccess.get_directories_at("res://levels"):
		for f in DirAccess.get_files_at("res://levels/" + zone):
			if f.ends_with(".room"):
				catalog[zone + "/" + f.get_basename()] = Room.parse(FileAccess.get_file_as_string("res://levels/%s/%s" % [zone, f]))
	var bosses := {}
	for id: String in catalog:
		var b := String(catalog[id].header.get("boss", ""))
		if b != "":
			bosses[b] = id
	var bad := []
	for id: String in catalog:
		var cells := {}
		for spec: String in catalog[id].lists.get("sign", []):
			var parts := spec.split(",", true, 2)
			var cell := "%s,%s" % [parts[0].strip_edges(), parts[1].strip_edges()]
			var line := parts[2].strip_edges()
			var conds := ""
			if line.begins_with("["):
				conds = line.substr(1, line.find("]") - 1)
			cells[cell] = cells.get(cell, []) + [conds]
			for c: String in conds.split(" ", false):
				c = c.trim_prefix("!")
				var known := false
				if c.begins_with("boss:"):
					known = bosses.has(c.trim_prefix("boss:"))
				elif c.begins_with("spring:"):
					known = c.trim_prefix("spring:") in ["heartwood", "haar", "sky"]
				elif c.begins_with("conduits:"):
					var r = catalog.get(c.trim_prefix("conduits:"))
					known = r != null and "\n".join(r.grid).contains("c")
				if not known:
					bad.append("%s %s: no such flag %s" % [id, cell, c])
		for cell: String in cells:
			if cells[cell].size() > 1 and cells[cell][-1] != "":
				bad.append("%s %s: no plain line to fall back on" % [id, cell])
	check(bad.is_empty(), "every bracketed sign line names a real flag and falls back: %s" % [bad])
	# The signs that said "when the spring runs" or "something waits" each learn otherwise.
	var told := [["hearthroot/plaza", "40,30", "spring:heartwood"], ["hearthroot/plaza", "40,30", "spring:sky"],
		["heartwood/amber_falls", "28,36", "spring:heartwood"], ["heartwood/spring_of_heartwood", "34,16", "spring:heartwood"],
		["heartwood/boss_gate", "16,19", "boss:gnarlmaw"], ["haar/scorched_hall", "5,19", "spring:haar"],
		["haar/lampwick_causeway", "6,19", "spring:haar"], ["haar/spring_of_haar", "3,19", "spring:haar"],
		["tower/kettleforge_gate", "28,19", "boss:durgan"], ["spires/spire_foot", "50,30", "conduits:spires/spire_foot"],
		["spires/spire_stair", "3,41", "boss:skyrend"], ["spires/sky_spring", "8,19", "spring:sky"],
		["vorrhallow/kings_kennels", "76,23", "boss:thane_vorrund"], ["sunken/source_hall", "40,25", "boss:drowned_warden"],
		["boughs/windloft", "22,19", "boss:snapcrown"]]
	var missing := []
	for t: Array in told:
		var found := false
		for spec: String in catalog.get(t[0], {"lists": {}}).lists.get("sign", []):
			var parts := spec.split(",", true, 2)
			found = found or ("%s,%s" % [parts[0].strip_edges(), parts[1].strip_edges()] == t[1] and parts[2].strip_edges().begins_with("[") and parts[2].substr(0, parts[2].find("]")).contains(t[2]))
		if not found:
			missing.append("%s %s" % [t[0], t[2]])
	check(missing.is_empty(), "each foretold change has its sign line: missing %s" % [missing])


func test_sap_slows_running_and_jumping() -> void:
	var extra := {}
	for x in range(10, 30):
		extra[Vector2i(x, 20)] = "~"
		extra[Vector2i(x, 21)] = "~"
	var w := make_world(_rooms(extra), "test/a", cell_feet(14, 21))
	var p := w.player
	await frames(5)
	p.input.move_x = 1
	await frames(30)
	check(p.in_sap, "standing in the sap pool")
	check_near(p.velocity.x, p.tuning.run_speed * p.tuning.sap_speed, 1.0, "run speed halved in sap")
	p.input.move_x = 0
	p.input.jump_pressed = true
	p.input.jump_held = true
	await frames(1)
	# One frame of gravity has already been applied.
	check_near(-p.velocity.y, p.tuning.jump_velocity * p.tuning.sap_jump - p.tuning.gravity / 60.0, 2.0, "weaker jump out of sap")



## Bible 6.12 (pass 248): sap holds only the run and the ground jump. A dash goes
## out of it at full speed, and the run comes back the moment you step clear.
func test_sap_never_holds_a_dash_and_lets_go_at_its_edge() -> void:
	var extra := {}
	for x in range(10, 30):
		extra[Vector2i(x, 20)] = "~"
		extra[Vector2i(x, 21)] = "~"
	var w := make_world(_rooms(extra), "test/a", cell_feet(14, 21))
	var p := w.player
	p.abilities["stride"] = true
	await frames(5)
	p.input.move_x = 1
	await frames(20)
	check(p.in_sap and is_equal_approx(p.velocity.x, p.tuning.run_speed * p.tuning.sap_speed), "wading at half a run (%.0f)" % p.velocity.x)
	p.input.dash_pressed = true
	await frames(2)
	check(p.is_dashing and is_equal_approx(p.velocity.x, p.tuning.dash_speed), "a dash in the sap goes at full speed (%.0f)" % p.velocity.x)
	var left := false
	for i in 240:
		await frames(1)
		if not p.in_sap:
			left = true
			break
	check(left, "and wading on, you reach the pool's edge")
	await frames(40)
	check(not p.in_sap and absf(p.velocity.x - p.tuning.run_speed) < 1.0, "where the run comes back (%.0f)" % p.velocity.x)


## Bible 4.2 (pass 249): in the source game a keeper stood before each spring. Each
## of the remake's three has one: there while it is dry (at the Haar's and the
## Sky's once their guardian is beaten, never mid-fight), glad once it flows.
func test_every_spring_has_its_keeper() -> void:
	var springs := {"heartwood/spring_of_heartwood": ["heartwood", "", "heartwood_keeper"],
		"haar/spring_of_haar": ["haar", "boss:haar_wyrm", "haar_keeper"],
		"spires/sky_spring": ["sky", "boss:skyrend", "sky_keeper"]}
	var people := func(w: World) -> Array:
		return w.room.get_children().filter(func(c: Node) -> bool: return c is Npc).map(func(n: Npc) -> String: return n.npc_id)
	for room: String in springs:
		var spring: String = springs[room][0]
		var guardian: String = springs[room][1]
		var keeper: String = springs[room][2]
		check(GameData.npc(keeper).has("name") and GameData.npc(keeper + "_glad").get("name") == GameData.npc(keeper).name, "%s and their glad self are one person" % keeper)
		check(Sheet.exists("npc_" + keeper) and Sheet.exists("npc_" + keeper + "_glad"), "with sheets")
		check(GameData.npc(keeper + "_glad").has("lines_cleared"), "and a word once the Tree blooms")
		var w := make_world({}, room)
		await frames(3)
		if guardian != "":
			check(not people.call(w).has(keeper), "no keeper at the %s spring while its guardian holds it (%s)" % [spring, people.call(w)])
			GameState.set_flag(guardian)
			w._enter(room)
			await frames(3)
		check(people.call(w) == [keeper], "the %s spring's keeper waits by it, dry (%s)" % [spring, people.call(w)])
		GameState.set_flag("spring:" + spring)
		w._enter(room)
		await frames(3)
		check(people.call(w) == [keeper + "_glad"], "and is glad once it flows (%s)" % [people.call(w)])
		w.queue_free()
		await frames(2)

# --- Tiles ---------------------------------------------------------------------------

func test_autotiles_match_their_neighbours() -> void:
	check(TilesetFactory.blob_masks().size() == 47, "47 blob autotiles")
	var rows := grid_rows(30, 23)
	put_tiles(rows, 10, 10, "#")
	put_tiles(rows, 3, 19, "P")
	var room := Room.from_text(room_text(["name: T", "zone: heartwood"], rows), "t/tiles")
	arena.add_child(room)
	var lone := room.tiles.get_cell_atlas_coords(Vector2i(10, 10))
	check(lone == TilesetFactory.ground(0), "a lone block uses the all-edges tile (%s)" % lone)
	var floor_top := room.tiles.get_cell_atlas_coords(Vector2i(10, 20))
	var top_mask := TilesetFactory.FULL & ~(TilesetFactory.N | TilesetFactory.NE | TilesetFactory.NW)
	check(floor_top == TilesetFactory.ground(top_mask) or floor_top in TilesetFactory.TOP_VARIANTS, "the floor's top row has a top edge (%s)" % floor_top)
	var mid := room.tiles.get_cell_atlas_coords(Vector2i(10, 21))
	# Each tier here is one row, so each row blends into the one above (bible 12.99).
	check(mid in TilesetFactory.BLEND_MID, "two tiles into the floor is darker (%s)" % mid)
	var deep := room.tiles.get_cell_atlas_coords(Vector2i(10, 22))
	check(deep in TilesetFactory.BLEND_DEEP, "three tiles in is darker still (%s)" % deep)
	check(room.is_solid_at(Vector2(10 * 16 + 8, 22 * 16 + 8)), "darker interior tiles are still solid")
	room.queue_free()



## Pass 382 (bible 13.3): the Ambience and Footsteps lines named the Tower's
## beds and the ground of five zones, and nothing said what the rest play or
## stand on, nor which rooms name their own. The table gives every zone's
## theme, bed and ground; the list names every room that overrides one.
func test_every_zone_sounds_as_the_bible_says() -> void:
	const NAMES := {"hearthroot": "Hearthroot", "heartwood": "Heartwood", "tower": "Hollin Tower", "haar": "The Haar",
		"boughs": "High Boughs", "spires": "Storm Spires", "vorrhallow": "Vorrhallow",
		"sunken": "Sunken Spring", "evercrown": "The Evercrown", "trials": "Inner Rings"}
	const COUNTS := {20: "Twenty", 21: "Twenty-one", 22: "Twenty-two", 23: "Twenty-three", 24: "Twenty-four", 25: "Twenty-five"}
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	var note := bible.get_slice("- **Every zone's sound, as built (pass 382):**", 1).get_slice("\n- **", 0)
	var table := note.get_slice("| Zone | Theme | Bed | Underfoot |", 1).get_slice("\n\n", 0)
	var rest := note.get_slice("\n\n  ", 1)
	for zone: String in DirAccess.get_directories_at("res://levels"):
		if zone in ["gym", "test"]:
			continue
		check(NAMES.has(zone), "the table has a row for %s" % zone)
		var cells := table.get_slice("\n| %s | " % NAMES.get(zone, zone), 1).get_slice("\n", 0).trim_suffix(" |").split(" | ")
		var want := "`%s` | `amb_%s` | %s" % [zone, zone, Room.ZONE_SURFACES.get(zone, "stone")]
		check(" | ".join(cells) == want, "%s: the bible says %s, the game %s" % [zone, " | ".join(cells), want])
		check(Music.path_for(zone) != "" and Music.path_for("amb_" + zone) != "", "%s has its theme and its bed in assets/music" % zone)
	# Every room that names its own music, bed or ground is in the list, with it.
	var rooms := 0
	for zone: String in DirAccess.get_directories_at("res://levels"):
		if zone in ["gym", "test"]:
			continue
		for f: String in DirAccess.get_files_at("res://levels/" + zone):
			if not f.ends_with(".room"):
				continue
			var r := Room.from_file("res://levels/%s/%s" % [zone, f])
			var own := false
			for key: String in ["music", "ambience", "surface"]:
				if not r.header.has(key):
					continue
				own = true
				var value := String(r.header[key])
				var name := String(r.header.get("name", f)).trim_prefix("The ")
				check(rest.contains(name) and rest.contains("`%s`" % value), "the list names %s's %s, %s" % [name, key, value])
				if key != "surface" and value != "none":
					check(Music.path_for(("amb_" if key == "ambience" else "") + value) != "", "%s's %s %s is in assets/music" % [name, key, value])
			if own:
				rooms += 1
			r.free()
	check(rest.begins_with("The High Boughs") and rest.contains("%s rooms name their own" % COUNTS.get(rooms, str(rooms))), "the bible counts the rooms that name their own (%d)" % rooms)

func test_footsteps_follow_the_surface_underfoot() -> void:
	var rows := grid_rows(40, 23)
	put_tiles(rows, 20, 15, "-", 5)
	put_tiles(rows, 30, 19, "~", 4)
	put_tiles(rows, 3, 19, "P")
	var room := Room.from_text(room_text(["name: T", "zone: tower"], rows), "t/steps")
	arena.add_child(room)
	var below := func(x: int, y: int) -> Vector2: return cell_feet(x, y) + Vector2(0, 2)
	check(room.surface_at(below.call(5, 19)) == "iron", "Tower floors ring as iron (%s)" % room.surface_at(below.call(5, 19)))
	check(room.surface_at(below.call(22, 14)) == "plank", "platforms are planks")
	check(room.surface_at(below.call(31, 19)) == "sap", "a sap pool squelches")
	check(room.surface_at(below.call(10, 10)) == "", "nothing underfoot in mid-air")
	for s: String in ["stone", "moss", "mud", "plank", "iron", "sap", "wade"]:
		check(ResourceLoader.exists("res://assets/sfx/step_%s.wav" % s), "a step sound for %s" % s)
	var heard: Array[String] = []
	var p := make_player(room, Vector2i(3, 19))
	p.footstep.connect(func(surface: String) -> void: heard.append(surface))
	await frames(5)
	p.input.move_x = 1
	await frames(60)
	p.input.move_x = 0
	check(heard.size() >= 2 and heard.has("iron"), "running plays iron footsteps (%s)" % [heard])
	room.queue_free()
	await frames(1)
	var heartwood := Room.from_text(room_text(["name: T", "zone: heartwood"], grid_rows(10, 23)), "t/moss")
	var paved := Room.from_text(room_text(["name: T", "zone: heartwood", "surface: stone"], grid_rows(10, 23)), "t/paved")
	arena.add_child(heartwood)
	arena.add_child(paved)
	check(heartwood.surface_at(below.call(5, 19)) == "moss", "the Heartwood is soft moss")
	check(paved.surface_at(below.call(5, 19)) == "stone", "a room's surface header overrides its zone")
	heartwood.queue_free()
	paved.queue_free()
	# Pass 181: The Haar's marsh squelches as mud, and its dwarf-built halls stay stone.
	var marsh := Room.from_text(room_text(["name: T", "zone: haar"], grid_rows(10, 23)), "t/mud")
	arena.add_child(marsh)
	check(marsh.surface_at(below.call(5, 19)) == "mud", "the Haar's marsh is mud (%s)" % marsh.surface_at(below.call(5, 19)))
	marsh.queue_free()
	for id: String in ["haar/scorched_hall", "haar/dry_cistern", "haar/sunken_chapel", "haar/spring_of_haar"]:
		var r := Room.from_file(World.room_path(id))
		check(String(r.header.get("surface", "")) == "stone", "%s, built by dwarves, rings as stone" % id)
		r.free()
	var mire := Room.from_file(World.room_path("haar/hag_mire"))
	check(not mire.header.has("surface"), "the Matriarch's mire is marsh mud underfoot")
	mire.free()


func test_every_zone_has_a_tileset() -> void:
	var missing: Array[String] = []
	for zone: String in DirAccess.get_directories_at("res://levels"):
		if not ResourceLoader.exists(TilesetFactory.TILES_DIR + zone + ".png"):
			missing.append(zone)
	check(missing.is_empty(), "every zone folder has a generated tileset: missing %s" % [missing])


func test_tiles_are_drawn_at_double_density() -> void:
	var size := TilesetFactory.TILE * TilesetFactory.DENSITY
	var small: Array[String] = []
	# 8 rows, 9 with the edge variants (12.53), 10 with the haunches (12.78), or 13 with the patches (12.91): rows 0-6 (blobs, one-way, amber, MID/DEEP, slopes) plus row 7, the
	# masonry variant row that keeps solid fields from banding (design bible 12.8).
	for zone: String in DirAccess.get_directories_at("res://levels"):
		var tex: Texture2D = load(TilesetFactory.TILES_DIR + zone + ".png")
		if tex.get_width() != TilesetFactory.COLUMNS * size or not tex.get_height() in [8 * size, TilesetFactory.EDGE_ROWS * size, TilesetFactory.HAUNCH_ROWS * size, TilesetFactory.PATCH_ROWS * size]:
			small.append(zone)
	check(small.is_empty(), "every atlas holds %d px tiles (wrong: %s)" % [size, small])
	var room := make_room(["##########", "#........#", "#........#", "#........#", "#........#", "##########", "##########"])
	check(room.tiles.map_to_local(Vector2i(3, 5)) * room.tiles.scale == Vector2(3 * 16 + 8, 5 * 16 + 8), "yet each tile still covers 16 world pixels")
	var p := make_player(room, Vector2i(3, 4))
	await frames(20)
	check(p.is_on_floor() and absf(p.global_position.y - 5 * 16) < 0.5, "and the player stands on the floor's top edge (y %.2f)" % p.global_position.y)
	room.queue_free()


func test_decor_and_backgrounds_are_drawn_at_double_density() -> void:
	for zone in ["heartwood", "hearthroot"]:
		var meta: Dictionary = (load(Decor.DIR + zone + ".json") as JSON).data
		var tex: Texture2D = load(Decor.DIR + zone + ".png")
		var density := int(meta.get("density", 1))
		check(density == TilesetFactory.DENSITY, "%s decor is painted at %dx" % [zone, density])
		check(tex.get_height() == 4 * int(meta.cell[1]) * density, "%s decor atlas holds 4 rows of %dx cells" % [zone, density])
	var backdrop := Backdrop.new()
	arena.add_child(backdrop)
	backdrop.set_zone("heartwood")
	# Three back layers (far, ridge, mid), the foreground fringe and the hanging frame (bible 12.12, 12.11, 12.121).
	check(backdrop.get_child_count() == 5, "the trunk has three back layers, a foreground and a frame")
	# The near layers are painted at 2x; the far ones are the same images shown half
	# as large again, so they frame the 960x540 view (bible 12.1, 2026-11-29).
	for layer in backdrop.get_children():
		var sprite := layer.get_child(0) as Sprite2D
		var covers := Backdrop.SIZE if layer.get_index() < 3 else Backdrop.NEAR_SIZE
		check(sprite.texture.get_width() == Backdrop.NEAR_SIZE.x * TilesetFactory.DENSITY, "a background is painted at %dx" % TilesetFactory.DENSITY)
		check(sprite.texture.get_size() * sprite.scale == covers, "and covers %s world pixels" % [covers])
	backdrop.queue_free()


func test_every_zone_is_dressed() -> void:
	# A zone with rooms gets its name on the map, a decor atlas, parallax layers and motes.
	for zone: String in DirAccess.get_directories_at("res://levels"):
		if zone == "gym":
			continue
		check(World.ZONES.has(zone), "%s has a map name and color" % zone)
		check(ResourceLoader.exists(Decor.DIR + zone + ".png"), "%s has a decor atlas" % zone)
		check(Decor.GLOW_COLORS.has(zone), "%s has a glow color for its lights" % zone)
		check(Motes.ZONES.has(zone), "%s has motes in the air" % zone)
		var backdrop := Backdrop.new()
		arena.add_child(backdrop)
		backdrop.set_zone(zone)
		# Three back layers (far, ridge, mid), the foreground fringe and the hanging
		# frame (bible 12.12, 12.11, 12.121).
		check(backdrop.get_child_count() == 5, "%s has three back layers, a foreground and a frame" % zone)
		var fores := 0
		var frames := 0
		for layer: Parallax2D in backdrop.get_children():
			if layer.z_index == Backdrop.FORE_Z and not layer.z_as_relative:
				if layer.scroll_scale.is_equal_approx(Backdrop.HANG_SCROLL):
					frames += 1
				else:
					fores += 1
		check(fores == 1, "%s has exactly one foreground silhouette layer" % zone)
		check(frames == 1, "%s has exactly one hanging frame" % zone)
		# The ridge (bible 12.12) is one of the back layers, scrolling between far and mid.
		var ridges := 0
		for layer: Parallax2D in backdrop.get_children():
			if layer.scroll_scale.is_equal_approx(Backdrop.LAYERS["ridge"]):
				ridges += 1
		check(ridges == 1, "%s has exactly one ridge back layer" % zone)
		backdrop.queue_free()


func test_decor_dresses_open_surfaces_only() -> void:
	var rows := grid_rows(40, 23)
	put_tiles(rows, 3, 19, "P")
	put_tiles(rows, 20, 19, "^")
	put_tiles(rows, 39, 16, "1", 1, 4)
	var text := room_text(["name: T", "zone: heartwood", "door: 1, t/x, 1"], rows)
	var room := Room.from_text(text, "t/decor")
	arena.add_child(room)
	var decor: Decor = room.get_node("Decor")
	check(decor.pieces.size() > 10, "a trunk room gets decor (%d pieces)" % decor.pieces.size())
	var bad: Array = []
	for piece: Array in decor.pieces:
		var cell: Vector2i = piece[2]
		if rows[cell.y][cell.x] != ".":
			bad.append(cell)
		elif piece[0] == 0 and (absi(cell.x - 20) <= 1 and cell.y == 19 or cell.x >= 38):
			bad.append(cell)
	check(bad.is_empty(), "decor sits in open cells, clear of hazards and doors (bad %s)" % [bad])
	var again := Room.from_text(text, "t/decor")
	arena.add_child(again)
	check(str(again.get_node("Decor").pieces) == str(decor.pieces), "the same room always gets the same decor")
	var glowing := false
	for c in decor.get_children():
		glowing = glowing or c is Node2D
		check(not c is CollisionObject2D, "decor has no collision")
	check(glowing == not decor.glows.is_empty(), "light-giving fungus gets a glow layer")
	var gym := Room.from_text(room_text(["name: G", "zone: gym"], rows), "g/decor")
	arena.add_child(gym)
	check((gym.get_node("Decor") as Decor).pieces.is_empty(), "zones without a decor atlas stay bare")


func test_motes_wrap_around_the_view() -> void:
	var motes := Motes.new()
	arena.add_child(motes)
	motes.set_zone("heartwood")
	await frames(120)
	var inside := true
	for m: Array in motes._motes:
		var p: Vector2 = m[0]
		inside = inside and p.x >= 0.0 and p.x < Motes.VIEW.x and p.y >= 0.0 and p.y < Motes.VIEW.y
	check(motes._motes.size() == Motes.ZONES.heartwood[0] and inside, "heartwood spores stay within the screen as they drift")
	motes.set_zone("gym")
	check(motes._motes.is_empty(), "no motes in the gym")


func test_doors_within_a_zone_scroll_and_others_fade() -> void:
	var w := make_world(_rooms(), "test/a")
	var a: Dictionary = w.room.doors
	var side := {}
	for n: int in a:
		if a[n].edge in ["left", "right"]:
			side = a[n]
			break
	check(not side.is_empty() and w.transition_kind(side) == "scroll", "a side door to a room of the same zone scrolls")
	var inner := side.duplicate()
	inner.edge = "inner"
	check(w.transition_kind(inner) == "fade", "an inner doorway fades")
	var away := side.duplicate()
	away.target = "elsewhere/room"
	w.catalog["elsewhere/room"] = {"zone": "elsewhere"}
	check(w.transition_kind(away) == "fade", "a door into another zone fades")


func test_sap_falls_are_told_from_pools() -> void:
	# A stream 2 wide pouring from row 0 into a pool walled in at x 0 and x 5.
	var sap := {}
	for y in 4:
		sap[Vector2i(2, y)] = true
		sap[Vector2i(3, y)] = true
	for x in range(1, 5):
		sap[Vector2i(x, 4)] = true
		sap[Vector2i(x, 5)] = true
	var walls := {Vector2i(0, 4): true, Vector2i(5, 4): true, Vector2i(0, 5): true, Vector2i(5, 5): true}
	var falls := SapPool.find_falls(sap, func(c: Vector2i) -> bool: return walls.has(c))
	check(falls.has(Vector2i(2, 0)) and falls.has(Vector2i(3, 3)), "the stream pours")
	check(not falls.has(Vector2i(1, 4)) and not falls.has(Vector2i(3, 4)), "the walled pool is still a pool")
	check(not falls.has(Vector2i(2, 5)), "the pool's bottom row is not a falls")


## The taproot's painted pictures (design bible 12.235): `i` 0 bitten, 1 healed, 2 its sap.
func _taproot_art(i: int) -> Image:
	return Taproot.ART.get_image().get_region(Rect2i(Taproot.cell(i)))


## How many pixels of the root's row `h` world px over the floor are painted, on `side`.
func _taproot_reach(art: Image, h: float, side: int) -> int:
	var n := 0
	for x in int(Taproot.CELL.x * 0.5):
		if art.get_pixel(int(Taproot.CELL.x * 0.5) + side * x, int(Taproot.FLOOR_ROW - h * Taproot.DENSITY)).a > 0.0:
			n += 1
	return n


func test_taproot_is_bitten_until_the_spring_returns() -> void:
	GameState.new_game()
	var root := Taproot.new()
	arena.add_child(root)
	check(not root.healed(), "the root starts bitten")
	var bitten := _taproot_art(0)
	var whole := _taproot_art(1)
	for bite: Array in Taproot.BITES:
		var left := _taproot_reach(bitten, bite[0], bite[1])
		var grown := _taproot_reach(whole, bite[0], bite[1])
		check(left < grown - float(bite[2]) * 0.4 * Taproot.DENSITY,
			"a bite %d px up is taken out of the root (%d px of %d left)" % [bite[0], left, grown])
	GameState.set_flag("spring:heartwood")
	check(root.healed(), "the spring heals the bites")


## The root is a solid with flared feet, not a flat shape: it is lit on the west and in
## shade on the east.
func test_taproot_is_lit_from_the_west_and_flares_at_the_foot() -> void:
	var art := _taproot_art(1)
	var sums := [0.0, 0.0]
	var counts := [0, 0]
	var tones := {}
	for y in range(200, 480, 4):
		for x in int(Taproot.CELL.x):
			var at := art.get_pixel(x, y)
			if at.a > 0.0:
				var east := int(x >= Taproot.CELL.x * 0.5)
				sums[east] += at.get_luminance()
				counts[east] += 1
				tones[at.to_html()] = true
	var west_light: float = sums[0] / counts[0]
	var east_light: float = sums[1] / counts[1]
	check(west_light > east_light * 1.25, "its west is lit and its east in shade (%.3f, %.3f)" % [west_light, east_light])
	check(tones.size() >= 8, "bark, moss and new wood have tones of their own (%d)" % tones.size())
	var waist := _taproot_reach(art, 170.0, -1) + _taproot_reach(art, 170.0, 1)
	var foot := _taproot_reach(art, 6.0, -1) + _taproot_reach(art, 6.0, 1)
	check(foot > waist * 1.4, "its roots spread at the floor (%d px, %d at the waist)" % [foot, waist])


## The sap runs in the root and nowhere else, and each falling drop leaves a painted thread.
func test_taproot_sap_stays_on_the_root() -> void:
	var whole := _taproot_art(1)
	var sap := _taproot_art(2)
	var on := 0
	var off := 0
	for y in range(0, int(Taproot.CELL.y), 2):
		for x in int(Taproot.CELL.x):
			if sap.get_pixel(x, y).a > 0.0:
				if whole.get_pixel(x, y).a > 0.0:
					on += 1
				else:
					off += 1
	check(on > 1000 and off == 0, "the sap is all in the root (%d px in it, %d beside it)" % [on, off])
	var bitten := _taproot_art(0)
	for at: Vector2 in Taproot.DRIPS:
		var cell := Vector2i(int(Taproot.CELL.x * 0.5 + at.x * Taproot.DENSITY), int(Taproot.FLOOR_ROW - at.y * Taproot.DENSITY))
		var hung := false
		for dy in range(-6, 3):
			for dx in range(-2, 3):
				var c := bitten.get_pixelv(cell + Vector2i(dx, dy))
				hung = hung or (c.a > 0.0 and c.r > c.b * 3.0 and c.g > c.b * 2.4 and c.g > 0.4)
		check(hung, "the drop at %s hangs from a thread of sap" % at)
	check(Taproot.place(Taproot.FLOOR_ROW, 0.0).position.y == 0.0, "the picture's floor stands on the room's")


## Every sound and track the code asks for by name exists: a typo would play
## silence, not fail. Scans the scripts for Sfx.play("...") and Music.play("..."),
## and the boss arenas' music.
func test_every_sound_the_code_plays_exists() -> void:
	var sfx := RegEx.create_from_string("(?:Sfx\\.play|_sound)\\(\"([a-z0-9_]+)\"")
	# A choice in the first argument ("a" if x else "b") names both.
	var choice := RegEx.create_from_string("Sfx\\.play\\(\"[a-z0-9_]+\" if [^,\\n]* else \"([a-z0-9_]+)\"")
	var music := RegEx.create_from_string("Music\\.play\\(\"([a-z0-9_]+)\"")
	var missing: Array[String] = []
	var found := 0
	var dirs: Array[String] = ["res://scripts"]
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		var da := DirAccess.open(d)
		for sub in da.get_directories():
			dirs.append(d + "/" + sub)
		for f in da.get_files():
			if not f.ends_with(".gd"):
				continue
			var text := FileAccess.get_file_as_string(d + "/" + f)
			for m in sfx.search_all(text):
				found += 1
				# A name ending in "_" is a prefix completed at runtime ("step_" + surface).
				if not m.get_string(1).ends_with("_") and not ResourceLoader.exists("res://assets/sfx/%s.wav" % m.get_string(1)):
					missing.append("%s: sfx %s" % [f, m.get_string(1)])
			for m in choice.search_all(text):
				found += 1
				if not ResourceLoader.exists("res://assets/sfx/%s.wav" % m.get_string(1)):
					missing.append("%s: sfx %s" % [f, m.get_string(1)])
			for m in music.search_all(text):
				found += 1
				if Music.stream_for(m.get_string(1)) == null:
					missing.append("%s: music %s" % [f, m.get_string(1)])
	for id: String in BossArena.BOSSES:
		var track: String = BossArena.BOSSES[id].get("music", "boss")
		if Music.stream_for(track) == null:
			missing.append("boss %s: music %s" % [id, track])
	check(found > 50, "the scan finds the game's sounds (%d)" % found)
	check(missing.is_empty(), "every sound and track exists: %s" % [missing])



## Pass 254: the pool of voices took turns, so in a busy fight a dozen steps
## and cuts would cut a long sound short. Now a new sound takes a free voice,
## or the one nearest its end, and a burst of one sound in a frame takes one.
func test_a_long_sound_keeps_its_voice_through_a_busy_moment() -> void:
	await frames(1)
	Sfx.play("boss_won", 0.0)
	var held := -1
	for i in Sfx.POOL_SIZE:
		if Sfx.voice_sound(i) == "boss_won":
			held = i
	check(held >= 0, "the victory takes a voice")
	var shorts := ["hit", "step", "slash"]
	for n in Sfx.POOL_SIZE * 2:
		Sfx.play(shorts[n % 3])
		await frames(1)
	check(Sfx.voice_sound(held) == "boss_won", "two pools' worth of short sounds later, the victory still rings (%s)" % Sfx.voice_sound(held))
	await frames(1)
	Sfx.recent.clear()
	for n in 8:
		Sfx.play("coin")
	var voices := 0
	for i in Sfx.POOL_SIZE:
		if Sfx.voice_sound(i) == "coin":
			voices += 1
	check(voices == 1, "eight coins in one frame take one voice (%d)" % voices)
	check(Sfx.recent.count("coin") == 8, "though each is still heard asked for")
	await frames(1)
	Sfx.play("coin")
	voices = 0
	for i in Sfx.POOL_SIZE:
		if Sfx.voice_sound(i) == "coin":
			voices += 1
	check(voices == 2, "and the next frame's coin sounds again (%d)" % voices)


## Pass 270: the hero's hurt sat 8.9 dB over the median sound effect, a tenth
## of a dB inside the mix check's spread, so any new quiet sound tipped the
## check red. The loudest cues are now saved under the line (levels.py keeps
## HEADROOM inside the spread) and Sfx.LIFT plays them back as loud as before.
func test_the_loudest_cues_are_lifted_in_game_not_in_the_file() -> void:
	await frames(1)
	check(Sfx.LIFT.has("hurt") and Sfx.LIFT.has("hit"), "the hurt and the cut landing are lifted (%s)" % [Sfx.LIFT])
	for sound: String in Sfx.LIFT:
		var lift := float(Sfx.LIFT[sound])
		check(lift > 0.0 and lift <= 6.0, "%s is lifted a few dB, not a remix (%.1f)" % [sound, lift])
		check(ResourceLoader.exists("res://assets/sfx/%s.wav" % sound), "a lifted sound has a file (%s)" % sound)
	# Another test may have muted the effects (AudioStreamPlayer floors at -80 dB).
	var base := Sfx.volume_db
	Sfx.volume_db = -6.0
	for sound: String in ["hurt", "hit", "slash"]:
		# The voice this play takes (one ringing from an earlier test can end later
		# than it, so look for the one whose end was just set).
		var before := Sfx._ends.duplicate()
		Sfx._started_on.erase(sound)
		Sfx.play(sound, 0.0, -1.0)
		var voice := -1
		for i in Sfx.POOL_SIZE:
			if Sfx._ends[i] != before[i] and Sfx.voice_sound(i) == sound:
				voice = i
		check(voice >= 0, "%s takes a voice" % sound)
		if voice >= 0:
			var want := Sfx.volume_db - 1.0 + float(Sfx.LIFT.get(sound, 0.0))
			check(is_equal_approx(Sfx._players[voice].volume_db, want),
				"%s plays at %.1f dB, its lift on top of the caller's offset (%.1f)" % [sound, want, Sfx._players[voice].volume_db])
		await frames(1)
	Sfx.volume_db = base
	# The hurt is still the hero's loudest cue in game: its file is as loud as
	# the cut landing's (levels.py), and it is lifted the more.
	check(float(Sfx.LIFT.hurt) > float(Sfx.LIFT.hit), "the hurt is lifted more than the cut landing")
	# The sound generator saves them that much under their old level.
	var gen := FileAccess.get_file_as_string("res://tools/audio/sfxgen.py")
	for pair: Array in [["hit", 0.8, 0.62], ["hurt", 0.6, 0.42]]:
		var drop := -20.0 * log(float(pair[2]) / float(pair[1])) / log(10.0)
		check(absf(drop - float(Sfx.LIFT[pair[0]])) < 0.15, "%s's lift (%.1f) gives back its file's cut (%.2f)" % [pair[0], Sfx.LIFT[pair[0]], drop])
		check(gen.contains('save("%s",' % pair[0]) and gen.contains("%s)" % pair[2]), "sfxgen saves %s at gain %s" % [pair[0], pair[2]])


## Sounds named at runtime (pass 207): the scan above reads only literal names,
## so a helper that picks a sound, or a name built from parts, could play
## silence unnoticed. `Sfx.missing` keeps every name asked for that has no
## file, and the runner fails any test that adds to it. Here: it notices one,
## and every choice the sound-picking helpers can make exists.
func test_a_sound_with_no_file_is_caught_at_runtime() -> void:
	Sfx.missing.clear()
	Sfx.play("no_such_sound")
	check(Sfx.missing == ["no_such_sound"], "a missing sound is kept (%s)" % [Sfx.missing])
	Sfx.missing.clear()
	var names: Array[String] = []
	for v: int in [1] + Array(Coin.DENOMINATIONS):
		names.append(Coin.sound(v))
	for id: String in GameData.items_of_kind("blade") + GameData.items_of_kind("armor") + GameData.items_of_kind("shield") \
			+ GameData.items_of_kind("helmet") + GameData.items_of_kind("dye"):
		names.append(Menus.equipment_sound(id))
	# Footsteps: each zone's ground, and every room's own `surface:` line.
	var surfaces: Array = Room.ZONE_SURFACES.values() + ["sap", "plank"]  # surface_at's own two
	var dirs: Array[String] = ["res://levels"]
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for sub in DirAccess.get_directories_at(d):
			dirs.append(d + "/" + sub)
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".room"):
				for line in FileAccess.get_file_as_string(d + "/" + f).split("\n"):
					if line.begins_with("surface:"):
						surfaces.append(line.trim_prefix("surface:").strip_edges())
	for surface: String in surfaces:
		if not names.has("step_" + surface):
			names.append("step_" + surface)
	var lost := names.filter(func(n: String) -> bool: return not ResourceLoader.exists("res://assets/sfx/%s.wav" % n))
	check(names.size() > 10 and lost.is_empty(), "every sound the helpers can pick exists (%d names; missing %s)" % [names.size(), lost])

func test_the_stillstone_waits_by_the_stopped_water_clock() -> void:
	GameState.new_game()
	var w := make_world({}, "vorrhallow/drowned_nave")
	await frames(2)
	var glass: ItemPickup = null
	for c in w.room.get_children():
		if c is ItemPickup and (c as ItemPickup).kind == "stillstone":
			glass = c
	check(glass != null, "the Stillstone stands by the water-clock in the Drowned Nave")
	check(w.room.doors[2].target == "vorrhallow/waterfall_stair", "and the nave's west door leads to the Waterfall Stair")
	w._enter("vorrhallow/waterfall_stair")
	await frames(2)
	check(w.room.get_children().filter(func(c: Node) -> bool: return c is Waterfall).size() == 2, "where two falls bar the way up")


func test_the_waterfall_stair_gallery_opens_on_the_drowned_market() -> void:
	GameState.new_game()
	var w := make_world({}, "vorrhallow/waterfall_stair")
	await frames(2)
	check(w.room.doors[2].target == "vorrhallow/drowned_market", "the stair's top gallery leads on to the Drowned Market")
	w._enter("vorrhallow/drowned_market")
	await frames(2)
	var falls: Array = w.room.get_children().filter(func(c: Node) -> bool: return c is Waterfall)
	check(falls.size() == 1, "where one fall pours down into a spiked pit")
	var slugs := w.room.get_children().filter(func(c: Node) -> bool: return c is GlassSlug).size()
	check(slugs == 2, "and Stillglass Slugs creep along the market floor (%d)" % slugs)


func test_the_kings_stair_runs_down_from_the_market_to_the_kennels() -> void:
	GameState.new_game()
	var w := make_world({}, "vorrhallow/drowned_market")
	await frames(2)
	check(w.room.doors[2].edge == "inner" and w.room.doors[2].target == "vorrhallow/kings_stair", "the market's cracked stair is a doorway down")
	w._enter("vorrhallow/kings_stair")
	await frames(2)
	check(w.room.get_children().filter(func(c: Node) -> bool: return c is Waterfall).size() == 1, "where the king's fall pours down the stair-well")
	check(w.room.doors[2].target == "vorrhallow/kings_kennels", "and the stair's foot opens on the kennels")
	w._enter("vorrhallow/kings_kennels")
	await frames(2)
	var hounds := w.room.get_children().filter(func(c: Node) -> bool: return c is ClockworkHound).size()
	check(hounds == 3, "where the king's hounds still run (%d)" % hounds)


func test_the_way_past_the_throne_opens_once_the_king_is_at_rest() -> void:
	GameState.new_game()
	var w := make_world({}, "vorrhallow/throne_hall")
	await frames(3)
	check(w.room.doors[2].target == "vorrhallow/meteor_rise", "a door behind the throne leads on to the Glass Rise")
	var arena: BossArena = null
	for c in w.room.get_children():
		if c is BossArena:
			arena = c
	check(arena != null and arena.seals.has(2), "and it is barred while the king still sits his throne")
	var npcs := func(world: World) -> Array: return world.room.get_children().filter(func(c: Node) -> bool: return c is Npc).map(func(n: Npc) -> String: return n.npc_id)
	check(not npcs.call(w).has("vorrhallow_steward"), "no steward wakes while he lives")
	GameState.set_flag("boss:thane_vorrund")
	w._enter("vorrhallow/drowned_market")
	await frames(2)
	check(npcs.call(w).has("vorrhallow_mason"), "once he is at rest the drowned dwarves wake: a mason in the market")
	w.queue_free()
	await frames(2)
	w = make_world({}, "vorrhallow/kings_kennels")
	GameState.set_flag("boss:thane_vorrund")
	w._enter("vorrhallow/throne_hall")
	w.player.teleport(cell_feet(30, 28))
	await frames(3)
	check(npcs.call(w).has("vorrhallow_steward"), "and his steward by the empty throne")
	check(w.room.get_children().all(func(c: Node) -> bool: return not c is ArenaSeal), "and nothing bars the way on")


func test_the_gate_of_evercrown_waits_for_four_rings() -> void:
	GameState.new_game()
	var w := make_world({}, "vorrhallow/meteor_rise")
	await frames(2)
	check(w.room.doors[2].target == "vorrhallow/evercrown_gate", "the Glass Rise climbs to the gate of the Evercrown")
	w._enter("vorrhallow/evercrown_gate")
	await frames(2)
	var gates: Array = w.room.get_children().filter(func(c: Node) -> bool: return c is CrownGate)
	check(gates.size() == 1, "where the gate stands")
	var gate: CrownGate = gates[0]
	GameState.data.rings = ["thaw", "frost"]
	check(gate.lit() == ["thaw", "frost"], "its sockets glow for the rings you hold (%s)" % [gate.lit()])
	check(gate.message().contains("2 of them"), "and it says how many")
	GameState.data.rings = ["thaw", "sun", "fall", "frost"]
	check(gate.lit().size() == 4 and gate.message().contains("does not open"), "with all four it still waits on the shadow before it")
	GameState.set_flag("boss:likeness")
	check(gate.message().contains("nothing watches"), "and once the shadow is broken it says so")


func test_the_gate_of_evercrown_opens_onto_the_meteor() -> void:
	GameState.new_game()
	var w := make_world({}, "vorrhallow/meteor_rise")
	await frames(2)
	# The shadow is beaten (else walking in starts the fight).
	GameState.set_flag("boss:likeness")
	w._enter("vorrhallow/evercrown_gate")
	await frames(2)
	var gate: CrownGate = w.room.get_children().filter(func(c: Node) -> bool: return c is CrownGate)[0]
	check(w.room.doors.has(2) and w.room.doors[2].target == "evercrown/threshold", "the way into the Evercrown lies behind the gate")
	GameState.data.rings = ["thaw", "sun", "fall"]
	check(not gate.is_open(), "three rings do not open it")
	# Shut, it bars the way: walk at it and you stop at its face.
	var p := w.player
	p.teleport(Vector2(gate.global_position.x - 80.0, gate.global_position.y))
	p.input.move_x = 1
	await frames(90)
	check(w.room.id == "vorrhallow/evercrown_gate" and p.global_position.x < gate.global_position.x - 20.0, "shut, it bars the way (%s)" % p.global_position)
	p.input.move_x = 0
	GameState.data.rings = ["thaw", "sun", "fall", "frost"]
	check(gate.is_open(), "four rings and the shadow beaten open it")
	await frames(90)
	check(gate.swing >= 1.0, "its leaves swing wide")
	p.input.move_x = 1
	var through := false
	for i in 180:
		await frames(1)
		if w.room.id == "evercrown/threshold":
			through = true
			break
	p.input.move_x = 0
	check(through, "and you walk through into the Evercrown")
	check(w.room.zone == "evercrown" and Music.track == "evercrown" and Music.ambience_track == "amb_evercrown", "with its own theme and ambience (%s, %s)" % [Music.track, Music.ambience_track])
	check(World.ZONES.has("evercrown") and w.motes.zone == "evercrown", "the map knows the zone, and spores drift in the air")
	check(w.room.doors[2].target == "evercrown/heart_stair", "the Threshold leads on to the Heart Stair")


## Bible 8.9: the Heart Stair leads up into the Drift Well, where wrong gravity
## carries a plain jump up ledges no jump could reach.
func test_the_drift_well_lifts_you_up_its_ledges() -> void:
	GameState.new_game()
	var w := make_world({}, "evercrown/heart_stair")
	await frames(2)
	check(w.room.doors.has(2) and w.room.doors[2].target == "evercrown/drift_well", "the Heart Stair leads on to the Drift Well")
	w._enter("evercrown/drift_well")
	await frames(2)
	check(w.room.get_children().filter(func(c: Node) -> bool: return c is GravityDrift).size() == 3, "three pockets of wrong gravity")
	for e in w.room.get_children():
		if e is Enemy:
			e.queue_free()
	var p := w.player
	p.max_hp = 9999
	p.hp = 9999
	p.teleport(cell_feet(24, 39))
	await frames(10)
	# A full jump straight up the first pocket, then drift right onto the ledge nine tiles up.
	p.input.jump_pressed = true
	p.input.jump_held = true
	var landed := false
	for i in 240:
		await frames(1)
		if p.global_position.y < cell_feet(24, 30).y - 8.0:
			p.input.move_x = 1
		if p.is_on_floor() and i > 10:
			landed = p.global_position.y <= cell_feet(28, 30).y + 1.0
			break
	p.input.move_x = 0
	p.input.jump_held = false
	check(landed, "a jump in the drift lands on the ledge nine tiles up (%s)" % p.global_position)


## Bible 8.9, A10: past the Drift Well the heart's flesh turns every blade but
## the Severance. Since pass 217 Thane Vorrund gives it up, and the altar a
## drift pocket lifts you to is bare.
func test_the_severance_cuts_the_flesh_of_the_heart() -> void:
	GameState.new_game()
	var w := make_world({}, "evercrown/drift_well")
	await frames(2)
	check(w.room.doors.has(2) and w.room.doors[2].target == "evercrown/heart_gate", "the Drift Well leads on to the Heart Gate")
	w._enter("evercrown/heart_gate")
	await frames(2)
	for e in w.room.get_children():
		if e is Enemy:
			e.queue_free()
	var seal: HeartSeal = w.room.get_children().filter(func(c: Node) -> bool: return c is HeartSeal)[0]
	var p := w.player
	p.max_hp = 9999
	p.hp = 9999
	GameState.data.equipment.blade = "long_sword"
	GameState.refresh_stats(p)
	# Walk up to the flesh and cut at it with common steel.
	p.teleport(cell_feet(47, 20))
	await frames(10)
	p.input.move_x = 1
	await frames(30)
	p.input.move_x = 0
	check(p.global_position.x < seal.global_position.x, "the flesh is a wall (%s)" % p.global_position)
	p.input.attack_pressed = true
	await frames(30)
	check(not seal.is_open(), "a long sword glances off it")
	check(w.room.get_children().filter(func(c: Node) -> bool: return c is ItemPickup).is_empty(), "the altar is bare: Thane Vorrund had the sword")
	# The Severance, as Thane Vorrund gives it up (test_boss.gd).
	p.abilities["severance"] = true
	GameState.obtain_gear("severance", p)
	check(p.slash_damage == int(GameData.item("severance").slash), "it cuts harder than any bought blade (%d)" % p.slash_damage)
	p.teleport(cell_feet(48, 20))
	await frames(10)
	p.facing = 1
	p.input.attack_pressed = true
	await frames(30)
	check(seal.is_open(), "and one cut tears the flesh open")
	# Remember the seal before walking on: the way through may lead out of the room.
	var seal_x := seal.global_position.x
	var seal_id := seal.persist_id
	var room_id := w.room.id
	p.input.move_x = 1
	await frames(40)
	p.input.move_x = 0
	check(w.room.id != room_id or p.global_position.x > seal_x + 32.0, "you walk through (%s)" % p.global_position)
	check(GameState.is_collected(seal_id), "and it stays open")


## Bible 8.10: at the foot of the Glass Rise the last stone is cracked; under it
## a flooded shaft drops into the Sunken Spring, a zone of its own, and the
## water carries you back up the way you came.
func test_the_sunken_spring_opens_under_the_last_stone_of_the_rise() -> void:
	var w := make_world({}, "vorrhallow/meteor_rise", cell_feet(14, 59))
	w.player.abilities["delvers_pick"] = true
	var p := w.player
	p.max_hp = 9999
	p.hp = 9999
	for e in w.room.get_children():
		if e is Enemy:
			e.queue_free()
	await frames(4)
	var stones := w.room.get_children().filter(func(c: Node) -> bool: return c is CrackedBlock and absf(c.global_position.y - (60 * Room.TILE + 8)) < 1.0)
	check(stones.size() == 3, "three cracked stones close the shaft at the foot of the Rise (%d)" % stones.size())
	for s: CrackedBlock in stones:
		s.break_block(true)
	p.input.down = true
	var arrived := false
	for i in 400:
		await frames(1)
		if w.room.id == "sunken/spring_gate":
			arrived = true
			break
	p.input.down = false
	check(arrived, "down through the water in the shaft and into the Sunken Spring")
	check(w.room.zone == "sunken" and Music.track == "sunken" and Music.ambience_track == "amb_sunken", "with its own theme and ambience (%s, %s)" % [Music.track, Music.ambience_track])
	check(World.ZONES.has("sunken") and w.motes.zone == "sunken", "the map knows the zone, and specks of light rise in the water")
	await frames(10)
	check(p.swimming, "the shaft is flooded: you arrive swimming")
	# Let go and the water floats you back up the shaft and out into the Rise.
	var back := false
	for i in 900:
		await frames(1)
		if w.room.id == "vorrhallow/meteor_rise":
			back = true
			break
	check(back, "the water floats you back up into the Rise")
	for i in 240:
		await frames(1)
	p.input.move_x = -1
	p.input.jump_pressed = true
	p.input.jump_held = true
	for i in 60:
		await frames(1)
		p.input.jump_held = true
	p.input.move_x = 0
	check(w.room.id == "vorrhallow/meteor_rise" and p.is_on_floor() and p.global_position.y <= 60 * Room.TILE + 0.5, "and a jump from the surface lands you back on the Rise's floor (%s)" % p.global_position)


## Bible 11 (pass 131): every zone of five rooms or more hides at least one
## room behind a fake wall, so each one rewards a closer look.
func test_every_large_zone_hides_a_room() -> void:
	var w := World.new()
	w.build_catalog()
	var rooms := {}
	var hidden := {}
	for id: String in w.catalog:
		var zone: String = w.catalog[id].zone
		rooms[zone] = int(rooms.get(zone, 0)) + 1
		if w.catalog[id].secret:
			hidden[zone] = int(hidden.get(zone, 0)) + 1
	for zone: String in rooms:
		if rooms[zone] >= 5:
			check(hidden.get(zone, 0) >= 1, "%s (%d rooms) hides a room (%d)" % [zone, rooms[zone], hidden.get(zone, 0)])
	for zone: String in ["haar", "boughs", "spires"]:
		check(rooms.has(zone), "the catalog has %s" % zone)
	w.free()



## Pass 379 (bible 11): "at least 3 secrets per zone room-cluster, about 70
## total" was the plan's and nothing counted it. Counted as the completion card
## counts (hidden rooms and catalogued treasures), every zone's row is the
## rooms', every zone but the Evercrown holds three, and the total is the rooms'.
func test_every_zone_holds_the_secrets_the_bible_counts() -> void:
	const NAMES := {"hearthroot": "Hearthroot", "heartwood": "Heartwood", "tower": "Hollin Tower", "haar": "The Haar",
		"boughs": "High Boughs", "spires": "Storm Spires", "vorrhallow": "Vorrhallow",
		"sunken": "Sunken Spring", "evercrown": "The Evercrown"}
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	var note := bible.get_slice("**Secrets per zone, as built (pass 379).**", 1)
	var table := note.get_slice("| Zone | Rooms | Hidden rooms | Treasures | In all |", 1).get_slice("\n\n", 0)
	check(table != "", "bible 11 has the secrets-per-zone table")
	var w := World.new()
	w.build_catalog()
	var count := {}
	for id: String in w.catalog:
		var info: Dictionary = w.catalog[id]
		var c: Array = count.get(info.zone, [0, 0, 0])
		c[0] += 1
		c[1] += 1 if info.secret else 0
		c[2] += (info.treasures as Array).size()
		count[info.zone] = c
	w.free()
	var hidden := 0
	var treasures := 0
	for zone: String in count:
		check(NAMES.has(zone), "the table names the zone %s" % zone)
		var c: Array = count[zone]
		hidden += c[1]
		treasures += c[2]
		var row := table.get_slice("\n| %s | " % NAMES.get(zone, zone), 1).get_slice("\n", 0)
		var said := row.trim_suffix(" |").split(" | ")
		var want := "%d | %d | %d | %d" % [c[0], c[1], c[2], c[1] + c[2]]
		check(" | ".join(said) == want, "%s: the bible says %s, the rooms %s" % [zone, " | ".join(said), want])
		if zone != "evercrown":
			check(c[1] + c[2] >= 3, "%s holds at least three secrets (%d)" % [zone, c[1] + c[2]])
	check(note.get_slice("\n\n", 0).contains("**%d hidden rooms and %d treasures, %d in all**" % [hidden, treasures, hidden + treasures]),
		"bible 11 gives the world's total (%d hidden rooms, %d treasures)" % [hidden, treasures])

## Pass 135: the Delver's Pick breaks cracked stone, and every large zone the player
## walks with it in hand keeps something behind some. The Evercrown, the last climb,
## holds no side treasure at all by design.
func test_every_large_zone_hides_something_behind_cracked_stone() -> void:
	for zone: String in DirAccess.get_directories_at("res://levels"):
		if zone in ["gym", "test", "trials", "evercrown"]:
			continue
		var rooms := 0
		var cracked := 0
		for f: String in DirAccess.get_files_at("res://levels/" + zone):
			if not f.ends_with(".room"):
				continue
			rooms += 1
			var grid := FileAccess.get_file_as_string("res://levels/%s/%s" % [zone, f]).split("---\n", true, 1)
			if grid.size() > 1 and grid[1].contains("C"):
				cracked += 1
		if rooms >= 5:
			check(cracked >= 1, "%s (%d rooms) has cracked stone (%d rooms)" % [zone, rooms, cracked])


## Pass 159: Vorrhallow wakes a town, as the source game's last town was. Once King
## Vorrund falls, the Drowned Market's foes are gone (`calm:`), and a Ringreader and
## Keymaster Sigrun stand there, the last Ringreader and key master before the Evercrown.
func test_vorrhallow_wakes_with_a_ringreader_and_a_key_master() -> void:
	GameState.new_game()
	var w := make_world({}, "vorrhallow/drowned_market")
	await frames(2)
	var kinds := func() -> Dictionary:
		var out := {"enemies": 0, "npcs": []}
		for c in w.room.get_children():
			if c is Enemy:
				out.enemies += 1
			elif c is Npc:
				out.npcs.append((c as Npc).npc_id)
		return out
	var before: Dictionary = kinds.call()
	check(before.enemies > 0 and before.npcs.is_empty(), "under the flood the market is the slugs' and the crystal dwarf's (%d foes)" % before.enemies)
	GameState.set_flag("boss:thane_vorrund")
	w._enter("vorrhallow/drowned_market")
	await frames(2)
	var after: Dictionary = kinds.call()
	check(after.enemies == 0, "with the king at rest, the market is a town again: no foes (%d)" % after.enemies)
	check(after.npcs.has("ringreader") and after.npcs.has("vorrhallow_keymaster") and after.npcs.has("vorrhallow_mason"),
		"a Ringreader, Keymaster Sigrun and the mason stand in it (%s)" % [after.npcs])
	var shop: Dictionary = GameData.shop("vorrhallow_keys")
	var stock: Array = []
	for s: Dictionary in shop.get("stock", []):
		stock.append(String(s.item))
	check(stock.has("copper_key") and stock.has("silver_key") and stock.has("gold_key") and stock.has("thorn_key") and not stock.has("glass_key"),
		"Sigrun cuts every key but the Glass (%s)" % [stock])
	w.queue_free()


## Bible 3.2 and 4.2: The Evercrown's gauntlet, between the Severance and the throne,
## asks for every ability once more (the checker proves each one is needed, in
## test_reachability.gd), and a shrine waits at its end.
func test_the_proving_scar_lies_between_the_slayer_and_the_throne() -> void:
	GameState.new_game()
	var w := make_world({}, "evercrown/heart_gate")
	await frames(2)
	check(w.room.doors[2].target == "evercrown/proving_scar", "past the flesh, the Heart Gate opens on the Proving Scar")
	w._enter("evercrown/proving_scar")
	await frames(2)
	check(w.room.doors[1].target == "evercrown/heart_gate" and w.room.doors[2].target == "evercrown/throne", "and the Scar leads on to the throne")
	var kids := w.room.get_children()
	var count := func(t: Variant) -> int: return kids.filter(func(c: Node) -> bool: return is_instance_of(c, t)).size()
	check(count.call(FireSeal) > 0 and count.call(ConduitGate) > 0 and count.call(CrackedBlock) > 0 and count.call(Waterfall) > 0,
		"its gates: a fire seal, a conduit gate, cracked stone and time-locked water")
	var shrines := kids.filter(func(c: Node) -> bool: return c is SaveShrine)
	check(shrines.size() == 1 and (shrines[0] as Node2D).position.x > 66 * 16, "a shrine stands in its last hall, before the throne")
	var foes := kids.filter(func(c: Node) -> bool: return c is Enemy)
	check(foes.size() == 3 and foes.all(func(e: Enemy) -> bool: return e.corrupted), "its three foes are the Everbloom's, corrupted")
	w._enter("evercrown/throne")
	await frames(2)
	check(w.room.doors[1].target == "evercrown/proving_scar", "the throne's west door leads back into the Scar")


## Pass 199: a fat purse sprays a few big coins, not a thousand small ones
## (the Vorrhallow vault's 5,000 g chest threw 1,004 coins and a 27 ms frame).
func test_a_big_purse_sprays_few_coins() -> void:
	var w := make_world(_rooms({}), "test/a", cell_feet(4, 19))
	await frames(5)
	for total: int in [3, 9, 10, 137, 1000, 5000]:
		for c in w.room.get_children():
			if c is Coin:
				c.free()
		Coin.spray(w.room, cell_feet(6, 19), total)
		var count := 0
		var sum := 0
		for c in w.room.get_children():
			if c is Coin:
				count += 1
				sum += (c as Coin).value
		check(sum == total, "%d g sprays as %d g" % [total, sum])
		check(count <= 64, "%d g is %d coins, at most 64" % [total, count])
		if total < 10:
			check(count == total, "%d g is still that many single coins" % total)
	await frames(90)
	check(w.player.gold > 0, "the big coins fly to you like the small ones (%d g)" % w.player.gold)


## A big coin sounds big (pass 206, bible 13): the 25 and 100 g coins ring
## `coin_big`, lower and longer than the small coins' `coin`, and taking one
## plays it.
func test_a_big_coin_rings_lower_and_longer() -> void:
	check([1, 5].all(func(v: int) -> bool: return Coin.sound(v) == "coin"), "1 and 5 g coins chime as before")
	check([25, 100].all(func(v: int) -> bool: return Coin.sound(v) == "coin_big"), "25 and 100 g coins ring the big coin")
	var small: AudioStreamWAV = load("res://assets/sfx/coin.wav")
	var big: AudioStreamWAV = load("res://assets/sfx/coin_big.wav")
	check(big != null and big.get_length() > small.get_length() * 2.0,
		"and ring longer (%.2f s against %.2f s)" % [big.get_length() if big else 0.0, small.get_length()])
	var w := make_world(_rooms({}), "test/a", cell_feet(4, 19))
	await frames(5)
	Sfx.recent.clear()
	var coin := Coin.new()
	coin.value = 100
	w.room.add_child(coin)
	coin.global_position = w.player.global_position + Vector2(0, -20)
	coin._age = 1.0
	await frames(3)
	check(not is_instance_valid(coin) and Sfx.recent.has("coin_big"), "taking a 100 g coin plays it (%s)" % [Sfx.recent])


## Pass 259 (bible 4.4): "Thane Vorrund defeated: Vorrhallow drains." Until pass
## 259 that was a line two people said; the drowned halls had no water in
## them. Now the Flooded Hall and the Drowned Nave stand a tile deep (the
## `tide:` header) and fill their spike pits, you wade with a splash, and once
## Thane Vorrund is at rest the water is gone and only its mark is left.
func test_vorrhallow_drains_when_thane_vorrund_is_at_rest() -> void:
	for id: String in ["vorrhallow/flooded_hall", "vorrhallow/drowned_nave"]:
		var w := make_world({}, id)
		await frames(3)
		var tide: Tide = w.room.tide
		check(tide != null and not tide.drained(), "%s stands in water" % id)
		if tide == null:
			continue
		var floor_cells := 0
		var pit_cells := 0
		for c: Vector2i in tide.cells:
			check(w.room.tiles.get_cell_source_id(c) == -1, "%s: no water in rock (%s)" % [id, c])
			if c.y == tide.row:
				floor_cells += 1
			elif c.y > tide.row:
				pit_cells += 1
		check(floor_cells >= w.room.size_tiles.x * 0.75, "%s: a tile deep across most of the floor (%d)" % [id, floor_cells])
		check(pit_cells >= 4, "%s: and the spike pit fills (%d)" % [id, pit_cells])
		var wade := Vector2(w.room.size_tiles.x * 0.5 * Room.TILE, (tide.row + 1) * Room.TILE + 2)
		while w.room.tiles.get_cell_source_id(w.room.cell_at(wade)) == -1 or w.room.tiles.get_cell_source_id(w.room.cell_at(wade + Vector2(0, -Room.TILE))) != -1:
			wade.x += Room.TILE
		check(w.room.surface_at(wade) == "wade", "%s: wading sloshes (%s)" % [id, w.room.surface_at(wade)])
		# Pass 262: a step in it sloshes with its own sound, not the Haar's mud.
		w.player.global_position = wade - Vector2(0, 2)
		Sfx.recent.clear()
		w.player.call("_footstep", -10.0)
		check(Sfx.recent.has("step_wade") and not Sfx.recent.has("step_mud"), "%s: a step in the water sloshes (%s)" % [id, Sfx.recent])
		GameState.set_flag(Tide.DRAIN_FLAG)
		w._enter(id)
		await frames(3)
		check(w.room.tide != null and w.room.tide.drained() and not w.room.tide.has_point(wade + Vector2(0, -8)), "%s drains once Thane Vorrund is at rest" % id)
		check(w.room.surface_at(wade) == "stone", "%s: and the floor is stone again (%s)" % [id, w.room.surface_at(wade)])
		GameState.data.flags.erase(Tide.DRAIN_FLAG)
		# Pass 587: free the hall before the next, or the next room's step reads
		# this one's ground (Player._ground takes the first room in the tree).
		w.queue_free()
		await frames(2)
	# No hall above the flood, and no room outside Vorrhallow, stands in it.
	for zone in DirAccess.get_directories_at("res://levels"):
		for f in DirAccess.get_files_at("res://levels/" + zone):
			if f.ends_with(".room"):
				var head: Dictionary = Room.parse(FileAccess.get_file_as_string("res://levels/%s/%s" % [zone, f])).header
				if head.has("tide"):
					check(zone == "vorrhallow", "%s/%s: only Vorrhallow drowned" % [zone, f])


## Pass 267 (bible 4.4): a guardian's hall answers its fall. Most arenas' signs
## read differently once their guardian is beaten (the Heartwood's chewing stops,
## the Spires' nest is empty), but seven still spoke of theirs as alive: the
## Sunken Chapel's lanterns burned on after Gloamweaver went dark, the Bloom
## still grew on the crown-leaf, the Roost still told you to call the storm
## down. Now every sign in an arena outside the Evercrown has a word for after, and so
## do the doorways that named the Singer and the Foreman.
func test_every_guardians_hall_answers_its_fall() -> void:
	var missing := []
	for zone in DirAccess.get_directories_at("res://levels"):
		if zone == "evercrown":
			continue
		for f in DirAccess.get_files_at("res://levels/" + zone):
			if not f.ends_with(".room"):
				continue
			var r := Room.parse(FileAccess.get_file_as_string("res://levels/%s/%s" % [zone, f]))
			var boss := String(r.header.get("boss", ""))
			if boss == "":
				continue
			var cells := {}
			for spec: String in r.lists.get("sign", []):
				var cell := spec.get_slice(",", 0).strip_edges() + "," + spec.get_slice(",", 1).strip_edges()
				cells[cell] = bool(cells.get(cell, false)) or spec.get_slice(",", 2).strip_edges().begins_with("[boss:%s]" % boss)
			for cell: String in cells:
				if not cells[cell]:
					missing.append("%s/%s (%s)" % [zone, f.get_basename(), cell])
	check(missing.is_empty(), "every arena sign has a word for after its guardian (missing: %s)" % [missing])
	# The doorways, read for real: before and after.
	for case: Array in [["haar/lantern_landing", "gloamweaver", "sings in there", "Nothing sings"], ["tower/foreman_gate", "foreman", "foreman's Delver's Pick", "Delver's Pick is yours"], ["haar/sunken_chapel", "gloamweaver", "still burn", "gone out"]]:
		var w := make_world({}, case[0])
		await frames(2)
		var tablet: LoreTablet = null
		for c in w.room.get_children():
			if c is LoreTablet and (c as LoreTablet).current_text().contains(case[2]):
				tablet = c
		check(tablet != null, "%s tells of its guardian before" % case[0])
		GameState.set_flag("boss:" + case[1])
		check(tablet != null and tablet.current_text().contains(case[3]), "and after (%s)" % (tablet.current_text() if tablet else "no tablet"))
		GameState.data.flags.erase("boss:" + case[1])
		w.queue_free()
		await frames(2)


## Pass 275 (bible 7, the Silt Adder): "a climb past it is timed to its swing" was
## not true. Its coil froze it where it was, so by the time it struck, a
## climber holding Up was already above its bite: every climb past both Silt Adders
## went unbitten, whatever the swing. Now the coil follows the climber's height
## along its column, slower than a climb, and its recovery is longer. In each
## Silt Adder's room, for climbs started at eight points of its swing: holding Up
## straight past is met by the bite nearly every time, and baiting it (climb into its
## level, drop back as it hoods, climb again once it has glided off the
## ladder) always gets past.
## Bible 7 (pass 283): the great loaf a slain Silt Adder leaves (pass 281) falls
## down the Tower's ladder shafts. Wherever along its swing and strike the
## serpent dies, and whichever way the loaf pops, it must come to rest on a
## floor inside the room, where you can walk to it, not fall out through the
## gap in the shaft's floor to the room below.
func test_a_silt_adders_loaf_lands_where_you_can_reach_it() -> void:
	for id: String in ["tower/foot", "tower/mine_shaft"]:
		var w := make_world({}, id)
		await frames(2)
		var n: SiltAdder = null
		for c in w.room.get_children():
			if c is SiltAdder:
				n = c
			elif c is Enemy:
				c.queue_free()
		check(n != null, "%s keeps its Silt Adder" % id)
		if n == null:
			w.queue_free()
			await frames(1)
			continue
		var bounds := Rect2(Vector2.ZERO, Vector2(w.room.size_tiles) * Room.TILE)
		# The hero waits up out of the way, so no loaf is eaten before it is judged.
		w.player.teleport(Vector2(3 * Room.TILE, 4 * Room.TILE))
		w.player.frozen = true
		var lost: Array[String] = []
		var tried := 0
		# Its strike carries it up to 104 px toward the ladder (to its right).
		for k in 8:
			for dy in [-SiltAdder.SWING, 0.0, SiltAdder.SWING]:
				for vx in [-40.0, 0.0, 40.0]:
					var at := n.home + Vector2(k * 15.0, dy - 22.0)
					var d := Drop.make(w.room, at, "loaf")
					d.velocity = Vector2(vx, -200)
					tried += 1
					for f in 240:
						await frames(1)
						if not is_instance_valid(d) or d.is_on_floor() and absf(d.velocity.x) < 1.0:
							break
					if not is_instance_valid(d) or not d.is_on_floor() or not bounds.has_point(d.global_position):
						lost.append("(%d, %d) vx %d -> %s" % [at.x, at.y, vx, d.global_position if is_instance_valid(d) else "gone"])
					if is_instance_valid(d):
						d.free()
		w.player.frozen = false
		check(lost.is_empty(), "%s: every loaf lands on a floor in the room (%d of %d lost: %s)" % [id, lost.size(), tried, lost])
		w.queue_free()
		await frames(2)


func test_a_silt_adders_gold_lands_where_you_can_reach_it() -> void:
	for id: String in ["tower/foot", "tower/mine_shaft"]:
		var w := make_world({}, id)
		await frames(2)
		var n: SiltAdder = null
		for c in w.room.get_children():
			if c is SiltAdder:
				n = c
			elif c is Enemy:
				c.queue_free()
		check(n != null, "%s keeps its Silt Adder" % id)
		if n == null:
			w.queue_free()
			await frames(1)
			continue
		var bounds := Rect2(Vector2.ZERO, Vector2(w.room.size_tiles) * Room.TILE)
		# The hero struck from afar (a thrown Rune Dagger, a spell) and waits out
		# of the coins' magnet range, so each coin is judged where it comes to rest.
		w.player.teleport(Vector2(3 * Room.TILE, 4 * Room.TILE))
		w.player.frozen = true
		var lost: Array[String] = []
		var tried := 0
		var start_gold := w.player.gold
		for k in 8:
			for dy in [-SiltAdder.SWING, 0.0, SiltAdder.SWING]:
				for vx in [-80.0, 0.0, 80.0]:
					var at := n.home + Vector2(k * 15.0, dy - 22.0)
					var c := Coin.new()
					c.value = 5
					c.velocity = Vector2(vx, -200)
					w.room.add_child(c)
					c.global_position = at
					tried += 1
					for f in 240:
						await frames(1)
						if not is_instance_valid(c) or c._age > 0.8 and c.is_on_floor() and absf(c.velocity.x) < 1.0:
							break
					if not is_instance_valid(c) or not c.is_on_floor() or not bounds.has_point(c.global_position):
						lost.append("(%d, %d) vx %d -> %s" % [at.x, at.y, vx, c.global_position if is_instance_valid(c) else "gone"])
					if is_instance_valid(c):
						c.free()
		check(w.player.gold == start_gold, "%s: no coin was taken while it was judged" % id)
		w.player.frozen = false
		check(lost.is_empty(), "%s: every coin lands on a floor in the room (%d of %d lost: %s)" % [id, lost.size(), tried, lost])
		w.queue_free()
		await frames(2)


## Pass 291: a foe knocked through a gap in its room's floor dies as it leaves
## and pays out where you can reach it. In every room every walking foe is
## driven by blows to one side, then the other: none may be left alive below
## the room, and a fallen one's coins rest on a floor inside it.
func test_a_foe_knocked_out_of_its_room_falls_to_its_death() -> void:
	var w := make_world({}, Trials.TEMPLE)
	await frames(3)
	var ids: Array[String] = []
	for zone: String in DirAccess.get_directories_at("res://levels"):
		for file: String in DirAccess.get_files_at("res://levels/" + zone):
			if file.ends_with(".room"):
				ids.append(zone + "/" + file.trim_suffix(".room"))
	ids.sort()
	var lost: Array[String] = []
	var fell: Array[String] = []
	var unpaid: Array[String] = []
	for id in ids:
		for side: float in [-1.0, 1.0]:
			w.start(id)
			await frames(2)
			w.player.frozen = true
			w.player.dead = true
			var foes: Array = []
			for e in w.room.get_children():
				if e is Enemy and e.uses_gravity and not e.is_in_group("boss"):
					e.max_hp = 99999
					e.hp = 99999
					# Only a fall kills a foe here: no blow comes near its health.
					e.died.connect(func(x: Enemy) -> void: fell.append("%s %s" % [id, x.get_script().get_global_name()]))
					foes.append(e)
			if foes.is_empty():
				w.player.dead = false
				w.player.frozen = false
				break
			var gold_before := w.player.gold
			var bounds := Rect2(Vector2.ZERO, Vector2(w.room.size_tiles) * Room.TILE)
			for k in 12:
				for e: Variant in foes:
					if is_instance_valid(e) and not e.dead:
						e.take_hit(1, Vector2(side * 1.8, 0))
				await frames(18)
			await frames(90)
			for e: Variant in foes:
				if not is_instance_valid(e):
					continue
				if not e.dead and e.global_position.y > bounds.end.y:
					lost.append("%s %s" % [id, e.get_script().get_global_name()])
			for c in w.room.get_children():
				if c is Coin and not (c.is_on_floor() and bounds.has_point(c.global_position)):
					unpaid.append("%s coin at %s" % [id, c.global_position])
			w.player.dead = false
			w.player.frozen = false
	check(fell.size() >= 10, "foes were knocked through floor gaps (%d fell: %s)" % [fell.size(), fell])
	check(lost.is_empty(), "none is left alive below its room: %s" % [lost])
	check(unpaid.is_empty(), "and a fallen foe's coins rest on a floor in the room: %s" % [unpaid.slice(0, 8)])


func test_a_climb_past_a_silt_adder_is_timed_to_its_strike() -> void:
	for id: String in ["tower/foot", "tower/mine_shaft"]:
		var w := make_world({}, id)
		await frames(2)
		var n: SiltAdder = null
		for c in w.room.get_children():
			if c is SiltAdder:
				n = c
			elif c is Enemy:
				c.queue_free()
		check(n != null, "%s keeps its Silt Adder" % id)
		if n == null:
			w.queue_free()
			await frames(1)
			continue
		# Its ladder, and the floor at the ladder's foot.
		var cell := w.room.cell_at(n.home)
		var lx := -1
		for dx in range(1, 8):
			if w.room.is_ladder_at(Vector2((cell.x + dx) * Room.TILE + 8, cell.y * Room.TILE + 8)):
				lx = cell.x + dx
				break
		var foot := cell.y
		while w.room.is_ladder_at(Vector2(lx * Room.TILE + 8, (foot + 1) * Room.TILE + 8)):
			foot += 1
		var above := (cell.y - 6) * Room.TILE
		var p := w.player
		for bait: bool in [false, true]:
			var bitten := 0
			var past := 0
			for k in 8:
				p.max_hp = 999
				p.hp = 999
				p.teleport(Vector2(lx * Room.TILE + 8, (foot + 1) * Room.TILE))
				n.global_position = n.home
				n.velocity = Vector2.ZERO
				n.set_state("float")
				n._swung = k * SiltAdder.SWING_TIME / 8.0
				n._cooldown = 0.0
				p.input.up = true
				var step := 0
				for f in 600:
					await frames(1)
					if bait and step == 0 and n.state == "coil":
						step = 1
						p.input.up = false
						p.input.down = true
					elif step == 1 and n.state in ["return", "float"] and absf(n.global_position.x - p.global_position.x) > 40.0:
						step = 2
						p.input.down = false
						p.input.up = true
					if p.global_position.y < above:
						break
				p.input.up = false
				p.input.down = false
				if p.hp < 999:
					bitten += 1
				if p.global_position.y < above:
					past += 1
				await frames(20)
			if bait:
				check(bitten == 0 and past == 8, "%s: baited, its strike spent, every climb gets past unbitten (%d bitten, %d past of 8)" % [id, bitten, past])
			else:
				check(bitten >= 6, "%s: holding Up straight past, the bite meets the climber nearly every time (%d of 8)" % [id, bitten])
		w.queue_free()
		await frames(1)


## Bible 10.1 (pass 307): a drop never rests at a side door. A door is three tiles
## tall: a jump over a flask lying on the tile just inside it meets the
## wall above the door and drops you on the flask, so poison there was a toll on
## the way out. It now stops two tiles in, and a hop clears it and lands short
## of the door across a wide window of timings.
func test_a_drop_never_rests_in_a_doorway() -> void:
	for lead: int in [20, 28, 36, 44]:
		var w := make_world(_rooms(), "test/b", cell_feet(8, 19))
		var p := w.player
		await frames(3)
		var flask := Drop.make(w.room, Vector2(4, 19 * 16 + 8), "poison")
		flask.velocity = Vector2(-60, 0)
		await frames(20)
		var door: Rect2 = w.room.doors[1].rect
		var fx := flask.global_position.x
		check(fx >= Drop.DOOR_CLEAR - 0.5 and not door.grow(16).has_point(flask.global_position + Vector2(0, -2)),
			"the flask rests two tiles in from the door (%.1f)" % fx)
		p.input.scripted = true
		p.input.move_x = -1
		var jumped := -1
		for f in 120:
			if jumped < 0 and p.global_position.x < fx + lead:
				p.input.jump_pressed = true
				jumped = f
			else:
				p.input.jump_pressed = false
			p.input.jump_held = jumped >= 0 and f - jumped < 8
			await frames(1)
			if w.room.id != "test/b":
				break
		check(w.room.id == "test/a" and p.poison_left == 0.0,
			"a hop %d px short of it clears it and the door takes you on" % lead)
		p.input.move_x = 0
		p.input.jump_held = false
		w.queue_free()
		await frames(2)


## Bible 5.2 (pass 315): the Hornet Gallery teaches the Rune Dagger, and since
## Sean's off hand (2026-10-31) the dagger goes straight into a shield's hand when
## found there. So every foe in the room must be in a dagger's reach from ground
## you can stand on (no thorns): straight up for a hornet, along the floor for the
## spitter. Each is thrown at for real from the nearest such spot.
func test_the_hornet_gallery_can_be_cleared_with_the_dagger() -> void:
	var text := FileAccess.get_file_as_string("res://levels/heartwood/hornet_gallery.room")
	var grid: PackedStringArray = text.split("---\n")[1].strip_edges().split("\n")
	var spots: Array[Vector2i] = []
	for y in range(grid.size() - 1):
		for x in range(grid[y].length()):
			var c := grid[y][x]
			var below := grid[y + 1][x]
			if c in ".}T$" and below in "#-" and grid[y - 1][x] in ".}T$H" and grid[y - 2][x] in ".}T$H":
				spots.append(Vector2i(x, y))
	var foes := []
	for y in grid.size():
		for x in grid[y].length():
			if grid[y][x] in "HT":
				foes.append(Vector2i(x, y))
	check(foes.size() == 4, "three hornets and a spitter (%s)" % [foes])
	for foe_cell: Vector2i in foes:
		var hornet := grid[foe_cell.y][foe_cell.x] == "H"
		var w := make_world({}, "heartwood/hornet_gallery")
		var p := w.player
		p.abilities["rune_dagger"] = true
		GameState.data.equipment.shield = ""
		await frames(3)
		var foe: Enemy = null
		for e: Node in runner.get_tree().get_nodes_in_group("enemy"):
			if e is Enemy and w.room.cell_at((e as Enemy).center()) == foe_cell:
				foe = e
		check(foe != null, "the foe at %s stands in the room" % [foe_cell])
		if foe == null:
			w.queue_free()
			await frames(2)
			continue
		var target := foe.center()
		var best := Vector2i(-1, -1)
		var best_d := INF
		for s: Vector2i in spots:
			var feet := cell_feet(s.x, s.y)
			var d := INF
			if hornet and absf(feet.x - target.x) <= 8.0 and target.y < feet.y:
				d = (feet.y - 22.0) - target.y
			elif not hornet and s.y == foe_cell.y and absf(feet.x - target.x) > 24.0:
				d = absf(feet.x - target.x) - 10.0
			if d < best_d:
				best_d = d
				best = s
		check(best_d <= RuneDagger.RANGE, "a %s at %s is in the dagger's reach from safe ground (%.0f px from %s)" % ["hornet" if hornet else "spitter", foe_cell, best_d, best])
		if best.x >= 0:
			var hp0 := foe.hp
			p.global_position = cell_feet(best.x, best.y)
			p.velocity = Vector2.ZERO
			p.facing = 1 if target.x > p.global_position.x else -1
			await frames(2)
			p.input.up = hornet
			p.throw_dagger()
			await frames(40)
			p.input.up = false
			check(foe.dead or foe.hp < hp0, "and a throw from there strikes it (hp %d of %d)" % [foe.hp, hp0])
		w.queue_free()
		await frames(2)


## Pass 323: the bible's zone table (3.2) and overview (3.1) count the rooms
## the game has. Until then they carried the plan's counts (about 190 rooms).
func test_the_bible_counts_each_zones_rooms() -> void:
	const ZONES := {"Hearthroot": "hearthroot", "Heartwood": "heartwood", "Hollin Tower": "tower", "The Haar": "haar",
		"High Boughs": "boughs", "Storm Spires": "spires", "Vorrhallow": "vorrhallow",
		"The Evercrown": "evercrown", "Sunken Spring": "sunken", "Inner Rings": "trials"}
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	var table := bible.get_slice("### 3.2 Zones", 1).get_slice("\n\n**", 0)
	var total := 0
	var folders := []
	for dir: String in DirAccess.get_directories_at("res://levels"):
		if dir != "gym":
			folders.append(dir)
	for zone: String in ZONES:
		var folder: String = ZONES[zone]
		var n := 0
		for f: String in DirAccess.get_files_at("res://levels/" + folder):
			if f.ends_with(".room"):
				n += 1
		total += n
		folders.erase(folder)
		var row := table.get_slice("| **%s** |" % zone, 1).get_slice("\n", 0)
		var said := row.get_slice("|", 1).strip_edges()
		check(said.get_slice(" ", 0).to_int() == n, "3.2 counts %s's rooms: \"%s\", and %s/ has %d" % [zone, said, folder, n])
	check(folders.is_empty(), "every zone folder has its row in 3.2 (missing: %s)" % [folders])
	check(bible.contains("**%d rooms** across 7 zones" % total), "3.1 counts the whole tree's rooms (%d)" % total)



## Pass 363 (levels/README.md): the README's legend is the room builder's key,
## but nothing held it to the rooms or the loader. The Everbloom's light veins
## (`x`) had been in the Veins since pass 82 with no row. Every character a room
## grid uses has a legend row, and every row is one the loader places.
func test_the_readme_legend_matches_the_rooms() -> void:
	var readme := FileAccess.get_file_as_string("res://levels/README.md")
	var legend := {}
	var row_start := RegEx.create_from_string("(?m)^\\| (`[^|]*?`(?: `[^|]*?`|-`[^|]*?`)*) \\|")
	for m: RegExMatch in row_start.search_all(readme.replace("\\|", "\u0001")):
		var cell := m.get_string(1).replace("\u0001", "|")
		var range_m := RegEx.create_from_string("^`(.)`-`(.)`$").search(cell)
		if range_m:
			for c in range(range_m.get_string(1).unicode_at(0), range_m.get_string(2).unicode_at(0) + 1):
				legend[String.chr(c)] = true
			continue
		# A backtick itself is written in a double-backtick span (`` ` ``, the
		# haunch, pass 591).
		for part: RegExMatch in RegEx.create_from_string("`` (.) ``|`([^`]+)`").search_all(cell):
			legend[part.get_string(1) if part.get_string(1) != "" else part.get_string(2)] = true
	check(legend.size() > 60, "the README has its legend (%d rows)" % legend.size())
	var used := {}
	var dirs: Array[String] = ["res://levels"]
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for sub: String in DirAccess.get_directories_at(d):
			dirs.append(d + "/" + sub)
		for f: String in DirAccess.get_files_at(d):
			if not f.ends_with(".room"):
				continue
			var text := FileAccess.get_file_as_string(d + "/" + f)
			var grid := text.get_slice("\n---\n", 1) if text.contains("\n---\n") else text
			for ch in grid.replace("\n", "").replace("\r", ""):
				if not used.has(ch):
					used[ch] = d.trim_prefix("res://levels/") + "/" + f
	var unwritten := []
	for ch: String in used:
		if not legend.has(ch):
			unwritten.append("%s (%s)" % [ch, used[ch]])
	check(unwritten.is_empty(), "every character the rooms use has a legend row (missing: %s)" % [unwritten])
	# The loader's own cases, read from Room._place; the rest are placed by
	# their own passes (doors by digit, the basin's stain, empty air).
	var code := FileAccess.get_file_as_string("res://scripts/world/room.gd")
	var body := code.get_slice("func _place(ch: String", 1).get_slice("\nfunc ", 0)
	var placed := {".": true, "=": code.contains("!= \"=\"")}
	for c in range(0x31, 0x3a):
		placed[String.chr(c)] = true
	for line: String in body.split("\n"):
		if line.begins_with("\t\t") and not line.begins_with("\t\t\t") and line.strip_edges().ends_with(":"):
			for q: RegExMatch in RegEx.create_from_string("\"((?:\\\\.|[^\"\\\\])+)\"").search_all(line):
				placed[q.get_string(1).replace("\\\\", "\\").replace("\\\"", "\"")] = true
	var unplaced := []
	for ch: String in legend:
		if not placed.get(ch, false):
			unplaced.append(ch)
	check(unplaced.is_empty(), "and every legend row is one the loader places (not placed: %s)" % [unplaced])


## Pass 331: bible 3.3 said rooms were whole screens, 1x1 to 4x3, and 2 to 3
## shrines a zone. Neither was held, and the levels disagree with both: 14
## rooms are a screen and a half wide, and the zones keep 1 to 5 shrines. The
## bible now says what was built; these hold it to `levels/`.
func test_every_room_keeps_the_bibles_size() -> void:
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	var rule := bible.get_slice("- **Room size:**", 1).get_slice("\n", 0)
	check(rule.contains("at least one screen (40x23 tiles) and no more than 4x3 screens (160x68)"), "3.3 states the bounds as built")
	var odd := []
	var halves := 0
	var count := 0
	for zone: String in DirAccess.get_directories_at("res://levels"):
		if zone in ["gym", "trials"]:
			continue
		for f: String in DirAccess.get_files_at("res://levels/" + zone):
			if not f.ends_with(".room"):
				continue
			count += 1
			var size := _room_size("res://levels/%s/%s" % [zone, f])
			if size.x < 40 or size.y < 23 or size.x > 160 or size.y > 68:
				odd.append("%s/%s %dx%d" % [zone, f, size.x, size.y])
			if size.x == 60:
				halves += 1
	check(count >= 100, "every map room is measured (%d)" % count)
	check(odd.is_empty(), "every map room is one screen to 4x3 screens (not: %s)" % [odd])
	check(rule.contains("%d are a screen and a half wide" % halves), "3.3 counts the screen-and-a-half rooms (%d)" % halves)
	var short := 0
	for f: String in DirAccess.get_files_at("res://levels/trials"):
		if f.ends_with(".room") and _room_size("res://levels/trials/" + f).y < 23:
			short += 1
	check(rule.contains("%s are shorter than a screen" % ["none", "one", "two", "three"][mini(short, 3)]), "3.3 counts the trials shorter than a screen (%d)" % short)


## Pass 347: 3.3's map line names each cartographer's charts and prices, but
## no test read it, so a price changed in `data/shops.json` would leave the
## bible quoting the old one. Every chart sold must be written there with its
## price, and the count of towns with a cartographer must be the shops'.
func test_the_bibles_chart_prices_are_the_shops() -> void:
	const ZONE := {"chart_hearthroot": "Hearthroot", "chart_heartwood": "Heartwood", "chart_tower": "Tower",
		"chart_haar": "Haar", "chart_boughs": "High Boughs", "chart_spires": "Carillon",
		"chart_vorrhallow": "Vorrhallow", "chart_sunken": "Sunken Spring"}
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	var line := bible.get_slice("### 3.3 Room and map rules", 1).get_slice("- **Map:**", 1).get_slice("\n", 0)
	var shops := GameData.table("shops")
	var sellers := 0
	var unwritten := []
	var sold := {}
	for id: String in shops:
		if not id.ends_with("_charts"):
			continue
		sellers += 1
		for entry: Dictionary in shops[id].stock:
			var item := String(entry.item)
			if not check(ZONE.has(item), "%s sells a chart the test knows (%s)" % [id, item]):
				continue
			sold[item] = true
			var re := RegEx.create_from_string("%s \\(?%s g" % [ZONE[item], _thousands(int(entry.price))])
			if re.search(line) == null:
				unwritten.append("%s %d g" % [ZONE[item], int(entry.price)])
	check(unwritten.is_empty(), "3.3 writes every chart at its price (not: %s)" % [unwritten])
	check(sold.size() == ZONE.size(), "every zone the test names has a chart for sale (%s)" % [sold.keys()])
	var words: Array = ["none", "one", "two", "three", "four", "five", "six", "seven", "eight"]
	check(line.contains("A cartographer in %s of the eight towns" % words[mini(sellers, 8)]), "3.3 counts the towns with a cartographer (%d)" % sellers)


func test_every_zone_has_the_shrines_the_bible_counts() -> void:
	const ZONES := {"Heartwood": "heartwood", "Hollin Tower": "tower", "The Haar": "haar",
		"High Boughs": "boughs", "Storm Spires": "spires", "Vorrhallow": "vorrhallow",
		"Sunken Spring": "sunken", "The Evercrown": "evercrown", "Hearthroot": "hearthroot"}
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	var rule := bible.get_slice("- **Save points:**", 1).get_slice("\n", 0).get_slice("**As built (pass 331):**", 1)
	var total := 0
	for zone: String in ZONES:
		var folder: String = ZONES[zone]
		var n := 0
		for f: String in DirAccess.get_files_at("res://levels/" + folder):
			if f.ends_with(".room"):
				n += FileAccess.get_file_as_string("res://levels/%s/%s" % [folder, f]).get_slice("\n---\n", 1).count("S")
		total += n
		var said := rule.get_slice(zone + " ", 1).get_slice(" ", 0).trim_suffix(",")
		check(said == ("none" if n == 0 else str(n)), "3.3 counts %s's shrines: \"%s\", and the rooms hold %d" % [zone, said, n])
	check(total >= 20, "the tree has its shrines (%d)" % total)


func _room_size(path: String) -> Vector2i:
	var rows := FileAccess.get_file_as_string(path).get_slice("\n---\n", 1).split("\n", false)
	var w := 0
	for row: String in rows:
		w = maxi(w, row.length())
	return Vector2i(w, rows.size())


## Pass 334: bible 13.3 planned "about 180" effects and "about 22" tracks, and
## no line said what was built. This holds the as-built counts to `assets/`,
## and the reverse of `test_every_sound_the_code_plays_exists`: every effect on
## disk is named in the code, whole or after a prefix built at runtime.
func test_the_bible_counts_the_games_sounds() -> void:
	var sfx: Array[String] = []
	for f: String in DirAccess.get_files_at("res://assets/sfx"):
		if f.ends_with(".wav"):
			sfx.append(f.get_basename())
	var tracks := 0
	var beds := 0
	for f: String in DirAccess.get_files_at("res://assets/music"):
		if f.get_extension() in ["ogg", "mp3", "wav"]:
			if f.begins_with("amb_"):
				beds += 1
			else:
				tracks += 1
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	var built := bible.get_slice("- **SFX (CODE synth + CC0 packs):**", 1).get_slice("**As built (pass 334):**", 1).get_slice("\n", 0)
	check(built.contains("**%d sound effects**" % sfx.size()), "13.3 counts the sound effects (%d)" % sfx.size())
	check(built.contains("**%d music tracks** with **%d ambience beds**" % [tracks, beds]), "13.3 counts the tracks and beds (%d, %d)" % [tracks, beds])
	var groups := RegEx.create_from_string("(\\d+) (?:for towns|variants|guardians' own)|each of the (\\d+) areas")
	var named := 4 # boss, miniboss, title, ending
	for m: RegExMatch in groups.search_all(built):
		named += int(m.get_string(1) if m.get_string(1) != "" else m.get_string(2))
	check(named == tracks, "13.3's list of tracks adds up to the folder (%d of %d)" % [named, tracks])
	var code := ""
	var dirs: Array[String] = ["res://scripts"]
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for sub: String in DirAccess.get_directories_at(d):
			dirs.append(d + "/" + sub)
		for f: String in DirAccess.get_files_at(d):
			if f.ends_with(".gd"):
				code += FileAccess.get_file_as_string(d + "/" + f)
	var prefixes := RegEx.create_from_string("\"([a-z]+_)\" \\+")
	var built_from: Array[String] = []
	for m: RegExMatch in prefixes.search_all(code):
		built_from.append(m.get_string(1))
	var unplayed := []
	for s: String in sfx:
		if code.contains("\"%s\"" % s):
			continue
		if built_from.any(func(pre: String) -> bool: return s.begins_with(pre)):
			continue
		unplayed.append(s)
	check(unplayed.is_empty(), "every sound effect on disk is played by the code (not: %s)" % [unplayed])


## Pass 339: bible 4.5 gives each gate its look and its numbers (the fog's
## sight, a fire seal's burn, a conduit's reach, time-locked water's push), and
## 3.2 the Haar towns' fog and lamps, but no test read them: a retuned gate
## would have left the bible behind. Each number is held to its constant here.
func test_every_gates_number_is_written_in_bible_4_5() -> void:
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	var gates := bible.get_slice("### 4.5 Gate visual language", 1).get_slice("\n---", 0)
	var tile := float(TilesetFactory.TILE)
	var said := func(gate: String) -> String:
		return gates.get_slice("- **%s:**" % gate, 1).get_slice("\n", 0)
	var fog: String = said.call("Fog (the Haar)")
	check(fog.contains("around you (about %d tiles)" % roundi(Fog.VISION / tile)), "4.5 gives the fog's sight (%d px)" % Fog.VISION)
	check(fog.contains("(about %d tiles each)" % roundi(Fog.LANTERN_RADIUS / tile)), "4.5 gives a lantern's light (%d px)" % Fog.LANTERN_RADIUS)
	check(is_equal_approx(Fog.SPRING_DENSITY, 0.5) and fog.contains("thins it by half"), "4.5: The Haar Spring halves the fog (%s)" % Fog.SPRING_DENSITY)
	check(is_equal_approx(Fog.SPRING_VISION, 1.5) and fog.contains("widens your sight by half"), "4.5: The Haar Spring widens sight by half (%s)" % Fog.SPRING_VISION)
	check(said.call("Fire seals").contains("burn for %d on touch" % FireSeal.BURN), "4.5 gives a fire seal's burn (%d)" % FireSeal.BURN)
	check(is_equal_approx(DryBasin.FILL_TIME, 1.0) and said.call("Dry basins").contains("fills it over a second"), "4.5: a basin fills over a second (%s s)" % DryBasin.FILL_TIME)
	var conduits: String = said.call("Dead conduits")
	check(conduits.contains("within %d px of one" % ThunderBolt.ARC), "4.5 gives a conduit's reach (%d px)" % ThunderBolt.ARC)
	var water: String = said.call("Time-locked water")
	check(water.contains("bears down at %d px/s" % Waterfall.PUSH), "4.5 gives time-locked water's push (%d px/s)" % Waterfall.PUSH)
	check(water.contains("footholds every %s rows" % ["", "one", "two", "three", "four"][mini(Waterfall.STEP, 4)]), "4.5 gives the frozen footholds' spacing (%d rows)" % Waterfall.STEP)
	check(said.call("Key doors").contains("every key door is %s tiles tall" % ["", "one", "two", "three", "four"][mini(roundi(KeyDoor.SIZE.y / tile), 4)]), "4.5 gives a key door's height (%d px)" % KeyDoor.SIZE.y)
	# The Haar's towns (3.2): the marsh's fog, each town's fog and lamp posts,
	# and the pocket each lamp clears.
	var lamp := TownLamp.new()
	var radius := lamp.light_radius
	lamp.free()
	check(bible.contains("(0.88 out in the marsh)") and is_equal_approx(Fog.ZONES["haar"], 0.88), "3.2 gives the marsh's fog (%s)" % Fog.ZONES["haar"])
	check(bible.contains("clears an %d px pocket of fog" % radius), "3.2 gives a town lamp's pocket (%d px)" % radius)
	for town: String in ["lampwick", "polesend"]:
		var text := FileAccess.get_file_as_string("res://levels/haar/%s.room" % town)
		var lamps := 0
		var density := ""
		for line: String in text.get_slice("\n---\n", 0).split("\n"):
			if line.begins_with("prop: ") and line.ends_with(", lamp"):
				lamps += 1
			elif line.begins_with("fog: "):
				density = line.trim_prefix("fog: ")
		var words: String = ["", "one", "two", "three", "four", "five"][mini(lamps, 5)]
		var para := bible.get_slice("**%s (pass " % {"lampwick": "Lampwick", "polesend": "Polesend"}[town], 1).get_slice("\n\n**", 0)
		check(para.contains("%s lamp posts" % words), "3.2 counts %s's lamp posts (%d)" % [town, lamps])
		check(para.contains("at %s" % density) or para.contains("fog at %s" % density), "3.2 gives %s's fog (%s)" % [town, density])


## Pass 342: bible 13.3 gives the audio engine's numbers (the voice pool, the
## music's level and its phase lift, the loudest cues' lift) and the mix
## check's limits, but no test read them from the bible, and the ambience's
## level and the crossfade were not written at all. These hold each number to
## its constant, and the mix check's to `levels.py` itself.
func test_the_audio_numbers_are_written_in_bible_13_3() -> void:
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	var audio := bible.get_slice("### 13.3 Full asset list", 1).get_slice("\n### 13.4", 0)
	check(audio.contains("`Sfx` plays through a pool of %d voices" % Sfx.POOL_SIZE), "13.3 gives the voice pool (%d)" % Sfx.POOL_SIZE)
	check(audio.contains("`Music.MUSIC_DB` raised 1.7 dB to %s" % String.num(Music.MUSIC_DB)), "13.3 gives the music's level (%s dB)" % Music.MUSIC_DB)
	check(audio.contains("`Music.AMBIENCE_DB` (%d dB)" % roundi(Music.AMBIENCE_DB)) and is_equal_approx(Music.AMBIENCE_DB, roundf(Music.AMBIENCE_DB)), "13.3 gives the ambience's level (%s dB)" % Music.AMBIENCE_DB)
	check(audio.contains("over `Music.FADE` (%s s)" % String.num(Music.FADE)), "13.3 gives the crossfade (%s s)" % Music.FADE)
	check(is_equal_approx(Music.PHASE_STEP, pow(2.0, 1.0 / 12.0)) and audio.contains("`pitch_scale` 2^(1/12) per phase, eased over %s s" % String.num(Music.PHASE_SHIFT_TIME)), "13.3 gives the phase lift: a semitone over %s s" % Music.PHASE_SHIFT_TIME)
	check(audio.contains("`Sfx.LIFT` plays them back %s and %s dB up" % [String.num(Sfx.LIFT["hurt"]), String.num(Sfx.LIFT["hit"])]), "13.3 gives the lift on hurt and hit (%s)" % [Sfx.LIFT])
	check(Sfx.LIFT.size() == 2, "only hurt and hit are lifted, as 13.3 says (%s)" % [Sfx.LIFT])
	var order := ", then ".join(Music.EXTENSIONS.map(func(e: String) -> String: return "`.%s`" % e))
	check(audio.contains("`Music.EXTENSIONS` now looks for %s" % order), "13.3 gives the order a supplied track is looked for (%s)" % order)
	# The mix check's own limits, read from the script CI runs.
	var levels := FileAccess.get_file_as_string("res://tools/audio/levels.py")
	var limit := func(name: String) -> String:
		var m := RegEx.create_from_string("(?m)^%s = (-?[\\d.]+)$" % name).search(levels)
		return m.get_string(1) if m != null else "?"
	check(audio.contains("peak at %s dBFS or over" % limit.call("CLIP")), "13.3 gives the clip limit (%s)" % limit.call("CLIP"))
	check(audio.contains("strays more than %s dB from its group's median" % str(roundi(String(limit.call("SPREAD")).to_float()))), "13.3 gives the spread (%s)" % limit.call("SPREAD"))
	check(audio.contains("`HEADROOM` (%s dB)" % limit.call("HEADROOM")), "13.3 gives the headroom (%s)" % limit.call("HEADROOM"))


## 1500 -> "1,500", as the bible writes gold.
func _thousands(n: int) -> String:
	return "%d,%03d" % [n / 1000, n % 1000] if n >= 1000 else str(n)


## Bible 3.3 (pass 371): every zone has three landmark rooms a player can
## navigate by. Each is held to its zone and to what marks it (a set-piece prop,
## a guardian's arena, a town's houses, or a person who stands there), and the
## bible's paragraph to the rooms' names.
const LANDMARKS := {
	"hearthroot": [["plaza", "prop:fountain"], ["king_hall", "npc:king"], ["east_gate", "prop:lift"]],
	"heartwood": [["taproot_vault", "prop:taproot"], ["spring_of_heartwood", "prop:spring_heartwood"], ["amberlee", "town"]],
	"tower": [["winch_hall", "prop:winch"], ["kettleforge", "prop:forge"], ["smelter", "prop:crucible"]],
	"haar": [["spring_of_haar", "prop:spring_haar"], ["lampwick", "town"], ["sunken_chapel", "boss:gloamweaver"]],
	"boughs": [["crown_leaf", "boss:snapcrown"], ["thorn_yard", "boss:bark_captain"], ["sylvarre", "town"]],
	"spires": [["sky_spring", "prop:spring_sky"], ["roost", "boss:skyrend"], ["spires", "town"]],
	"vorrhallow": [["throne_hall", "prop:water_clock"], ["evercrown_gate", "prop:evercrown_gate"], ["alpha_den", "boss:clockwork_alpha"]],
	"sunken": [["spring_gate", "prop:drowned_statue"], ["drowned_aqueduct", "prop:aqueduct_spill"], ["wellspring", "boss:drowned_warden"]],
	"evercrown": [["heart", "boss:everbloom"], ["throne", "boss:everbloom_avatar"], ["veins", "boss:everbloom_veins"]],
}


func test_every_zone_has_its_three_landmarks() -> void:
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	var para := ""
	for line in bible.split("\n"):
		if line.begins_with("- **Landmarks:**"):
			para = line
	check(para.contains("**Every zone's three (pass 371):**"), "bible 3.3 names every zone's landmarks")
	for zone: String in World.ZONES:
		if zone in ["trials", "gym", "test"]:
			continue
		check(LANDMARKS.has(zone), "%s has its landmarks" % zone)
	for zone: String in LANDMARKS:
		var marks := {}
		for entry: Array in LANDMARKS[zone]:
			var id := "%s/%s" % [zone, entry[0]]
			var text := FileAccess.get_file_as_string("res://levels/%s.room" % id)
			var head := text.split("\n---")[0]
			var name := ""
			var has := {}
			for line in head.split("\n"):
				var kv := line.split(":", true, 1)
				if kv.size() < 2:
					continue
				var v := kv[1].strip_edges()
				match kv[0]:
					"name":
						name = v
					"zone":
						check(v == zone, "%s stands in %s" % [id, zone])
					"boss":
						has["boss:" + v] = true
					"npc":
						has["npc:" + v.split(",")[-1].strip_edges()] = true
					"prop":
						var kind := v.split(",")[-1].strip_edges()
						has["prop:" + kind] = true
						if kind.begins_with("house_"):
							has["town"] = true
			check(has.has(entry[1]), "%s is marked by its %s" % [id, entry[1]])
			check(name != "" and para.contains(name.trim_prefix("The ")), "the bible names %s (%s)" % [id, name])
			marks[entry[1]] = true
		check(marks.size() == 3, "%s's three landmarks are each marked differently" % zone)


## The Sunken Spring's two set pieces (pass 371) stand in open water: the
## drowned king is not buried in the shaft's rock, and the aqueduct's fall
## drops clear to the flood.
func test_the_sunken_springs_set_pieces_stand_clear() -> void:
	var w := make_world({}, "sunken/spring_gate")
	var statue: DrownedStatue = null
	for c in w.room.get_children():
		if c is DrownedStatue:
			statue = c
	check(statue != null, "Spring Gate has its drowned king")
	if statue != null:
		var clear := true
		var y := 2.0
		while y < DrownedStatue.HEIGHT:
			for x: float in [-DrownedStatue.HALF_WIDTH + 2.0, 0.0, DrownedStatue.HALF_WIDTH - 2.0]:
				if w.room.is_solid_at(statue.position + Vector2(x, -y)):
					clear = false
			y += 8.0
		check(clear, "he stands in open water, head to plinth")
		check(w.room.is_solid_at(statue.position + Vector2(0, 4)), "on the shaft's floor")
	w.free()
	w = make_world({}, "sunken/drowned_aqueduct")
	var spill: AqueductSpill = null
	for c in w.room.get_children():
		if c is AqueductSpill:
			spill = c
	check(spill != null, "the Drowned Aqueduct has its broken channel")
	if spill != null:
		check(w.room.is_solid_at(spill.position + Vector2(0, -4)), "it hangs under the ceiling")
		var falls_clear := true
		var y := 2.0
		while y < AqueductSpill.FALL:
			if w.room.is_solid_at(spill.position + Vector2(0, y)):
				falls_clear = false
			y += 4.0
		check(falls_clear, "its fall drops clear")
		var wet := false
		for c in w.room.get_children():
			if c is SwimWater and (c as SwimWater).has_point(spill.position + Vector2(0, AqueductSpill.FALL + 4.0)):
				wet = true
		check(wet, "into the flood")
	w.free()


## Bible 13.3 (pass 374): the Drowned Aqueduct's fall is heard near it. Its
## pour loops, it is loudest where the water lands and fades with
## distance, and it is silent across the room at the doors.
func test_the_aqueducts_fall_is_heard_near_it() -> void:
	var w := make_world({}, "sunken/drowned_aqueduct")
	await frames(2)
	var spill: AqueductSpill = null
	for c in w.room.get_children():
		if c is AqueductSpill:
			spill = c
	if not check(spill != null, "the aqueduct has its fall"):
		w.queue_free()
		return
	var voice: AudioStreamPlayer = null
	for c in spill.get_children():
		if c is AudioStreamPlayer:
			voice = c
	var wav := voice.stream as AudioStreamWAV if voice != null else null
	check(wav != null and voice.bus == "Sfx", "it has a voice on the sound bus")
	if wav != null:
		check(wav.loop_mode == AudioStreamWAV.LOOP_FORWARD and wav.loop_end > int(wav.mix_rate), "the pour loops (%d samples)" % wav.loop_end)
	check(is_equal_approx(spill.heard_db(spill.foot()), AqueductSpill.LOUD), "loudest where the water lands")
	var near := spill.heard_db(spill.foot() + Vector2(80, 0))
	var far := spill.heard_db(spill.foot() + Vector2(240, 0))
	check(near < AqueductSpill.LOUD and far < near and far > -INF, "fading with distance (%.1f, %.1f)" % [near, far])
	check(spill.heard_db(spill.foot() + Vector2(AqueductSpill.HEAR, 0)) == -INF, "silent past its reach")
	var at_door := spill.heard_db(Vector2(1.5 * Room.TILE, 18 * Room.TILE))
	check(at_door == -INF, "nor at the west door")
	check(spill.heard_db(Vector2(78.5 * Room.TILE, 18 * Room.TILE)) == -INF, "nor at the east door")
	check(FileAccess.get_file_as_string("res://docs/design-bible.md").contains("**The fall you can hear (pass 374):**"), "13.3 says so")
	w.queue_free()
	await frames(2)


## Pass 461 (bible 1, Names): the game stopped being a remake and became
## Yldenfall, with a story and names of its own. `data/rename_map.json` lists
## every retired name; a "checked" one must not be written in any of the
## game's files as a whole word: data, rooms, scripts, tests, shaders, tools
## and the docs (the old loop logs in docs/loop are history and are left as
## they were). 
func test_no_retired_name_is_left() -> void:
	var map: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/rename_map.json"))
	var checked: Dictionary = map.checked
	check(checked.size() >= 40 and map.generic.size() >= 30, "the map lists the retired names (%d checked, %d generic)" % [checked.size(), map.generic.size()])
	for old: String in checked:
		check(String(checked[old]) != "" and String(checked[old]) != old, "%s has a new name (%s)" % [old, checked[old]])
	var texts := {}
	for root: String in ["res://data", "res://levels", "res://scripts", "res://tests", "res://shaders", "res://tools", "res://docs"]:
		_read_texts(root, texts)
	for f: String in ["res://README.md", "res://CLAUDE.md", "res://project.godot", "res://export_presets.cfg"]:
		texts[f] = FileAccess.get_file_as_string(f)
	texts.erase("res://data/rename_map.json")
	for path: String in texts.keys():
		if path.begins_with("res://docs/loop/") or path.begins_with("res://tools/rename/"):
			texts.erase(path)
	check(texts.size() > 300, "the game's own text is read (%d files)" % texts.size())
	check(texts.has("res://docs/design-bible.md") and texts.has("res://data/npcs.json"), "the bible and the people are among them")
	var found := []
	for old: String in checked:
		var re := RegEx.create_from_string("\\b%s\\b" % old)
		for path: String in texts:
			if re.search(texts[path]) != null:
				found.append("%s in %s" % [old, path])
	check(found.is_empty(), "no retired name is left (%s)" % ", ".join(found.slice(0, 12)))
	# Pass 462: the ids too. A word that is not English may not stand in any id,
	# file name or line, and no zone keeps its old folder.
	var ids: Dictionary = map.ids
	var left := []
	for word: String in ids.unique:
		var re := RegEx.create_from_string("(?i)(?<![a-z0-9])%s(?![a-z0-9])" % word)
		for path: String in texts:
			if re.search(path) != null or re.search(texts[path]) != null:
				left.append("%s in %s" % [word, path])
	check(left.is_empty(), "no retired word is left in an id (%s)" % ", ".join(left.slice(0, 12)))
	var zones := DirAccess.get_directories_at("res://levels")
	for pair: Array in ids.segments:
		check(not String(pair[0]) in zones, "no zone folder is still called %s" % pair[0])
		check(GameState.rename_id(String(pair[0])) == String(pair[1]).to_lower() or String(pair[0]).contains("_"), "the save migration reads the same table (%s)" % pair[0])
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	check(bible.contains("`data/rename_map.json`") and bible.contains("`test_no_retired_name_is_left`"), "bible 1 names the map and this test")


## Pass 496 (bible 2, 4.1): signs and labels are prose the player reads, so an
## ability or item must be named, never written as its internal id. Five Tower
## signs had shown the Delver's Pick's id, "delvers_pick", where the name
## belongs (the gym label and the Amberlee miner already wrote it in full).
## This walks every room's sign and label lines, strips the x,y cell and any
## leading [flags] block, and fails on a lowercase_with_underscore token left in
## the prose: English has none, so such a token is always a leaked id.
func test_no_sign_shows_a_raw_ability_id() -> void:
	var token := RegEx.create_from_string("(?<![A-Za-z0-9])[a-z][a-z0-9]*_[a-z0-9_]+")
	var lead_flags := RegEx.create_from_string("^\\[[^\\]]*\\]\\s*")
	var leaks: Array[String] = []
	var lines := 0
	for zone: String in DirAccess.get_directories_at("res://levels"):
		for f: String in DirAccess.get_files_at("res://levels/" + zone):
			if not f.ends_with(".room"):
				continue
			for raw: String in FileAccess.get_file_as_string("res://levels/%s/%s" % [zone, f]).split("\n"):
				var line := raw.strip_edges()
				if not (line.begins_with("sign:") or line.begins_with("label:")):
					continue
				# Drop "sign:"/"label:" then the "x, y," cell; the prose follows.
				var parts := line.split(":", true, 1)[1].split(",", true, 2)
				if parts.size() < 3:
					continue
				var prose: String = lead_flags.sub(parts[2].strip_edges(), "")
				lines += 1
				var m := token.search(prose)
				if m != null:
					leaks.append("%s/%s: %s" % [zone, f.get_basename(), m.get_string()])
	check(lines > 150, "the signs and labels are read (%d lines)" % lines)
	check(leaks.is_empty(), "no sign shows a raw id (%s)" % ", ".join(leaks.slice(0, 12)))


func _read_texts(dir: String, out: Dictionary) -> void:
	for sub: String in DirAccess.get_directories_at(dir):
		_read_texts(dir.path_join(sub), out)
	for f: String in DirAccess.get_files_at(dir):
		if f.get_extension() in ["gd", "json", "room", "md", "py", "gdshader", "sh", "txt"]:
			out[dir.path_join(f)] = FileAccess.get_file_as_string(dir.path_join(f))


## Pass 387 (bible 3.1): the overview's diagram was the plan's. It had the
## Tower meet Polesend, Sylvarre the Canopy Spires and the Spires Vorrhallow, and
## said each zone looped back on earlier ones through shortcuts; no test read
## it. The zones meet in one chain, a pair at one doorway each. This holds 3.1's
## doorway table to the rooms' doors both ways, and its count of loops in each
## zone (links between its rooms, less the rooms a tree would need).
## Pass 395 (bible 3.1): the zones from the Haar up stay trees, so a dead end
## costs the walk back to a Ringreader. Each zone's farthest room from a Ringreader's room,
## in doors walked, is written in 3.1 and held to the rooms.
func test_the_walk_back_to_a_ringreader_is_as_3_1_says() -> void:
	var w := make_world({}, "hearthroot/west_gate")
	var ringreaders: Array[String] = []
	for id: String in w.catalog:
		var head := FileAccess.get_file_as_string("res://levels/%s.room" % id).get_slice("\n---\n", 0)
		for line: String in head.split("\n"):
			if line.begins_with("npc:") and line.get_slice(",", 2).strip_edges() == "ringreader":
				ringreaders.append(id)
				break
	check(ringreaders.size() == 8, "eight rooms hold a Ringreader (%s)" % [ringreaders])
	var dist := {}
	var queue: Array[String] = []
	for g: String in ringreaders:
		dist[g] = 0
		queue.append(g)
	while not queue.is_empty():
		var id: String = queue.pop_front()
		for n: int in w.catalog[id].doors:
			var to := String(w.catalog[id].doors[n].target)
			if w.catalog.has(to) and not dist.has(to):
				dist[to] = int(dist[id]) + 1
				queue.append(to)
	var far := {}
	for id: String in w.catalog:
		var zone := String(w.catalog[id].zone)
		if zone in ["gym", "test", "trials", ""]:
			continue
		var d := int(dist.get(id, 99))
		if d > int(far.get(zone, [-1])[0]):
			far[zone] = [d, [id]]
		elif d == int(far[zone][0]):
			far[zone][1].append(id)
	w.queue_free()
	var section := FileAccess.get_file_as_string("res://docs/design-bible.md").get_slice("**No shortcut loops from the Haar up: decided (pass 395).**", 1).get_slice("\n### 3.2 ", 0)
	var written := {}
	for line: String in section.split("\n"):
		var cells := line.split("|")
		if cells.size() == 5 and cells[1].strip_edges() not in ["Zone", "---"]:
			var ids := Array(cells[2].replace("`", "").split(",")).map(func(r: String) -> String: return r.strip_edges())
			ids.sort()
			written[cells[1].strip_edges()] = [int(cells[3]), ids]
	check(written.size() == far.size(), "3.1 gives every zone's walk back (%d of %d)" % [written.size(), far.size()])
	for zone: String in far:
		var rooms: Array = far[zone][1]
		rooms.sort()
		check(written.has(zone) and written[zone][0] == far[zone][0] and written[zone][1] == rooms,
			"%s's farthest rooms from a Ringreader are %s, %d doors, as 3.1 says (%s)" % [zone, rooms, far[zone][0], written.get(zone, "nothing")])


func test_the_zones_meet_as_the_bible_draws() -> void:
	var w := make_world({}, "hearthroot/west_gate")
	var crossings := {}
	var links := {}
	var rooms := {}
	for id: String in w.catalog:
		var zone := String(w.catalog[id].zone)
		if zone in ["gym", "test", ""]:
			continue
		rooms[zone] = int(rooms.get(zone, 0)) + 1
		for n: int in w.catalog[id].doors:
			var to := String(w.catalog[id].doors[n].target)
			if not w.catalog.has(to) or to == id:
				continue
			var other := String(w.catalog[to].zone)
			var pair := [id, to]
			pair.sort()
			if other == zone:
				if not links.has(zone):
					links[zone] = {}
				links[zone]["%s|%s" % pair] = true
			else:
				var zones := [zone, other]
				zones.sort()
				crossings["%s, %s" % zones] = "%s / %s" % pair
	w.queue_free()
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	var section := bible.get_slice("**How the zones meet, as built (pass 387).**", 1).get_slice("\n### 3.2 ", 0)
	var written := {}
	for line: String in section.split("\n"):
		var cells := line.split("|")
		if cells.size() == 4 and cells[1].strip_edges() not in ["Zones", "---"]:
			# Each pair as the rooms give it: the zones and the rooms in order.
			var zs := Array(cells[1].strip_edges().split(", "))
			zs.sort()
			var rs := Array(cells[2].replace("`", "").split(" / ")).map(func(r: String) -> String: return r.strip_edges())
			rs.sort()
			written["%s, %s" % zs] = "%s / %s" % rs
	check(written.size() == 8, "3.1's table has the eight doorways (%d)" % written.size())
	for pair: String in crossings:
		check(written.get(pair, "") == crossings[pair], "%s meet at %s, as 3.1 says (it says %s)" % [pair, crossings[pair], written.get(pair, "nothing")])
	for pair: String in written:
		check(crossings.has(pair), "the doorway 3.1 gives for %s is in the rooms" % pair)
	var loops := {}
	for zone: String in rooms:
		if zone == "trials":
			continue
		loops[zone] = Dictionary(links.get(zone, {})).size() - (int(rooms[zone]) - 1)
	check(loops.heartwood == 8 and section.contains("Heartwood has 8 loops (%d links among %d rooms)" % [links.heartwood.size(), rooms.heartwood]),
		"Heartwood loops %d times, as 3.1 says" % loops.heartwood)
	check(loops.tower == 4 and section.contains("the Hollin Tower 4 (%d among %d)" % [links.tower.size(), rooms.tower]),
		"the Tower loops %d times, as 3.1 says" % loops.tower)
	for zone: String in loops:
		if zone not in ["heartwood", "tower"]:
			check(loops[zone] == 0, "%s's rooms form a tree, as 3.1 says (%d loops)" % [zone, loops[zone]])
	for id: String in ["tower/foot", "tower/kettleforge", "hearthroot/east_gate"]:
		check(LiftCage.STOPS.any(func(s: Array) -> bool: return s[0] == id), "the Kettleforge lift stops at %s, a way back that is not a door" % id)


## Pass 403 (bible 3.3): the map marked every Meditation Shrine but not a single
## Ringreader, though each town's Ringreader rests and saves as a shrine does. A player
## looking for the nearest rest saw none in Hearthroot, Amberlee or any town. The
## catalog now lists a Ringreader's cell with the shrines, so the map and the
## minimap mark both, and every rest in the world shows.
func test_the_map_marks_every_rest() -> void:
	var w := World.new()
	arena.add_child(w)
	w.build_catalog()
	var missing: Array[String] = []
	var ringreaders := 0
	for zone in DirAccess.get_directories_at("res://levels"):
		if zone == "gym" or zone == "trials":
			continue
		for f in DirAccess.get_files_at("res://levels/" + zone):
			if not f.ends_with(".room"):
				continue
			var id := zone + "/" + f.get_basename()
			var parsed := Room.parse(FileAccess.get_file_as_string("res://levels/%s/%s" % [zone, f]))
			var rests: Array[Vector2i] = []
			for y in parsed.grid.size():
				for x in String(parsed.grid[y]).length():
					if String(parsed.grid[y])[x] == "S":
						rests.append(Vector2i(x, y))
			for spec: String in parsed.lists.get("npc", []):
				var np := spec.split(",")
				if String(GameData.npc(np[2].strip_edges()).get("role", "")) == "ringreader":
					rests.append(Vector2i(int(np[0]), int(np[1])))
					ringreaders += 1
			var shown: Array = w.catalog.get(id, {}).get("shrines", [])
			for cell: Vector2i in rests:
				if not shown.has(cell):
					missing.append("%s %s" % [id, cell])
			if shown.size() != rests.size():
				missing.append("%s marks %d of %d" % [id, shown.size(), rests.size()])
	check(ringreaders >= 8, "the eight towns' Ringreaders are counted (%d)" % ringreaders)
	check(missing.is_empty(), "every shrine and every Ringreader is marked on the map (missing: %s)" % [missing])
	check(not (w.catalog["hearthroot/ringreader_temple"].shrines as Array).is_empty(), "Hearthroot, which has no shrine, shows its Ringreader's rest")
	w.free()
	check(FileAccess.get_file_as_string("res://scripts/ui/map_screen.gd").contains("[\"Rest\", SHRINE"), "the legend calls the mark a rest")
	var note := FileAccess.get_file_as_string("res://docs/design-bible.md").get_slice("### 3.3 ", 1).get_slice("\n### ", 0)
	check(note.contains("`test_the_map_marks_every_rest`"), "3.3 names the test")


## Bible 13.6: Hearthroot's walls are filled from one large texture, not one tile repeated.
func test_hearthroot_walls_fill_from_one_large_texture() -> void:
	check(ResourceLoader.exists(GroundFill.path("hearthroot")), "Hearthroot has a fill texture")
	var tex: Texture2D = load(GroundFill.path("hearthroot"))
	check(tex.get_width() >= 4 * TilesetFactory.TILE * TilesetFactory.DENSITY, "it spans at least four tiles")
	var room := Room.from_text("name: T\nzone: hearthroot\n---\n" + "\n".join(PackedStringArray(["##########", "#........#", "#........#", "##########", "##########"])), "t/fill")
	arena.add_child(room)
	var fill := room.tiles.get_node_or_null("GroundFill") as GroundFill
	check(fill != null and fill.show_behind_parent, "the ground layer draws it behind its edges")
	var deep := room.tiles.get_cell_atlas_coords(Vector2i(4, 4))
	check(TilesetFactory.is_ground(deep), "a buried cell is ground, so the fill shows there")
	room.queue_free()
	var gym := make_room(["####", "####"])
	check(gym.tiles.get_node_or_null("GroundFill") == null, "a zone without a texture keeps its painted tiles")
	gym.queue_free()


## Bible 12.90: the fill's roots and moss live in patches, so a wall does not wear one
## overlay on every block, and the fill repeats no sooner than every 16 tiles.
func test_hearthroots_fill_grows_in_patches() -> void:
	var img := (load(GroundFill.path("hearthroot")) as Texture2D).get_image()
	var tile := TilesetFactory.TILE * TilesetFactory.DENSITY
	check(img.get_width() >= 16 * tile and img.get_height() >= 16 * tile, "the fill repeats no sooner than every 16 tiles")
	check(img.get_width() % tile == 0 and img.get_height() % tile == 0, "a cell never straddles the fill's seam")
	# Growth (a root, a leaf, moss) has far less blue than red or green; stone is grey-violet.
	var block := 4 * tile
	var alive: Array[int] = []
	for by in img.get_height() / block:
		for bx in img.get_width() / block:
			var n := 0
			for y in block:
				for x in block:
					var c := img.get_pixel(bx * block + x, by * block + y)
					var m := maxf(c.r, c.g)
					if m > 35.0 / 255.0 and c.b < 0.72 * m:
						n += 1
			alive.append(n)
	var most: int = alive.max()
	var least: int = alive.min()
	check(most > block * block / 8, "some stretch of wall is overgrown (%d px of growth)" % most)
	check(least * 5 < most, "and some stretch is nearly bare stone (%d against %d)" % [least, most])
	var note := FileAccess.get_file_as_string("res://docs/design-bible.md").get_slice("### 12.90 ", 1).get_slice("
### ", 0)
	check(note.contains("`test_hearthroots_fill_grows_in_patches`"), "12.90 names the test")





## Pass 443 (bible 6.5): a dash taken through a side door, by the buttons.
## The door's `teleport` cut the dash at the door with no cooldown, and the
## World gave its 380 px/s back, so the hero skidded into the next room at dash
## speed for 8 frames without the dash, and could dash again at once.
func test_a_dash_through_a_door_goes_on_in_the_next_room() -> void:
	var tuning := MovementTuning.new()
	var seen := {}
	for where: String in ["open", "door"]:
		var w := make_world(_rooms(), "test/a", cell_feet(36, 19) if where == "door" else cell_feet(12, 19))
		var p := w.player
		p.input = PlayerInput.new()
		p.abilities.stride = true
		await frames(5)
		var x0 := p.global_position.x
		Input.action_press("move_right")
		Input.action_press("dash")
		await frames(1)
		Input.action_release("dash")
		# Steps the dash ran (its clock moved, or it ended): the door's hold
		# stops the clock, so the hold's own step is not counted.
		var dash_steps := 0
		var dashed_in_b := false
		var skid := 0.0
		var was := p._dash_timer
		var was_dashing := p.is_dashing
		for i in 14:
			await frames(1)
			if (p.is_dashing and p._dash_timer < was) or (was_dashing and not p.is_dashing):
				dash_steps += 1
			if p.is_dashing:
				dashed_in_b = dashed_in_b or w.room.id == "test/b"
			else:
				skid = maxf(skid, absf(p.velocity.x))
			was = p._dash_timer
			was_dashing = p.is_dashing
		var cooldown := p._dash_cooldown
		# A press now, on the cooldown: held, not dashed at once.
		Input.action_press("dash")
		await frames(2)
		var again_at_once := p.is_dashing
		Input.action_release("dash")
		Input.action_release("move_right")
		seen[where] = [dash_steps, dashed_in_b, skid, cooldown, again_at_once, w.room.id]
		w.queue_free()
		await frames(2)
	var o: Array = seen.open
	var d: Array = seen.door
	check(d[5] == "test/b" and d[1], "dashed into the side door, the hero is still dashing in B (%s)" % [d])
	check(d[0] == o[0], "and the dash lasts its %d steps, as on open ground (%d)" % [o[0], d[0]])
	check(d[2] <= tuning.run_speed + 0.5, "once it ends the hero runs at %.0f px/s, no skid at dash speed (%.0f)" % [tuning.run_speed, d[2]])
	check(d[3] > 0.0 and not d[4], "the dash's cooldown runs after it, so a press then is held (%.2f s)" % d[3])
	# Any other door ends a dash as a dash ends: at a run, on its cooldown.
	var w2 := make_world(_rooms(), "test/a", cell_feet(12, 19))
	var p2 := w2.player
	p2.abilities.stride = true
	await frames(5)
	p2.input.dash_pressed = true
	p2.input.move_x = 1
	await frames(2)
	check(p2.is_dashing, "a dash is under way")
	p2.arrive_through_door(cell_feet(14, 19), p2.velocity, false)
	check(not p2.is_dashing and absf(p2.velocity.x) <= tuning.run_speed + 0.5 and p2._dash_cooldown > 0.0,
		"through a floor or inner door it ends at a run, on its cooldown (%.0f px/s, %.2f s)" % [p2.velocity.x, p2._dash_cooldown])
	p2.input.move_x = 0
	w2.queue_free()
	await frames(2)
	var note := FileAccess.get_file_as_string("res://docs/design-bible.md").get_slice("\n### 6.5 ", 1).get_slice("\n### 6.6 ", 0)
	check(note.contains("Through a door (pass 443)"), "6.5 says so")



## Pass 448 (bible 3.3): every door hands the hero their air moves back.
## `Player.teleport` refreshes the double jump and the air dash, and every door
## arrives through it, so a hero who spent both on the way up a shaft comes up
## through the next room's floor door with both again. Neither was written or
## tested. Here the hero rises through a ceiling door with both spent, and in
## the room above the real Jump double jumps and the real Dash air dashes.
## Pass 456 (bible 5.4): the rise, by the buttons. A player falls holding a
## direction and often keeps holding it. Right held through the fall moves
## nothing while the hero lies dead, and once he rises the same held Right,
## never pressed again, walks him on at a run; a Jump pressed in the first
## step after the rise jumps; and for 1.0 s spikes touched do no harm, then
## they do.
func test_the_rise_answers_the_real_controller() -> void:
	var was := GameState.slot
	GameState.slot = SAVE_SLOT
	var rows := grid_rows(40, 23)
	put_tiles(rows, 4, 19, "S")
	put_tiles(rows, 30, 19, "^", 2)
	var w := make_world({"test/r": room_text(["name: R", "zone: test"], rows)}, "test/r", cell_feet(4, 19))
	var p := w.player
	p.input = PlayerInput.new()
	await frames(3)
	w.save_at(p.global_position)
	p.teleport(cell_feet(12, 19))
	await frames(2)
	Input.action_press("move_right")
	await frames(4)
	p.take_damage(99999)
	var x_dead := p.global_position.x
	var moved_dead := 0.0
	while p.dead:
		await frames(1)
		if p.dead:
			moved_dead = maxf(moved_dead, absf(p.global_position.x - x_dead))
	check(moved_dead < 0.5, "Right held does nothing while he lies dead (%.1f px)" % moved_dead)
	var x0 := p.global_position.x
	check(absf(x0 - cell_feet(4, 19).x) < 2.0, "he rises at the shrine")
	await frames(20)
	var walked := p.global_position.x - x0
	Input.action_release("move_right")
	check(walked > 20.0 and absf(p.velocity.x - p.tuning.run_speed) < 1.0, "the same held Right walks him on at a run (%.0f px, %.0f px/s)" % [walked, p.velocity.x])
	await frames(10)
	# Again, and Jump in the first step after the rise.
	p.take_damage(99999)
	while p.dead:
		await frames(1)
	Input.action_press("jump")
	await frames(2)
	Input.action_release("jump")
	check(p.velocity.y < -100.0, "Jump in the first step after the rise jumps (%.0f px/s)" % p.velocity.y)
	await frames(60)
	# The rise's 1.0 s of i-frames: spikes touched at once do no harm.
	p.take_damage(99999)
	while p.dead:
		await frames(1)
	p.teleport(cell_feet(30, 19))
	var hp0 := p.hp
	await frames(30)
	check(p.hp == hp0, "spikes touched in the rise's first half second do no harm (%d)" % p.hp)
	await frames(40)
	check(p.hp < hp0 or p.dead, "and after 1.0 s they do (%d)" % p.hp)
	GameState.delete_save(SAVE_SLOT)
	GameState.slot = was
	var note := FileAccess.get_file_as_string("res://docs/design-bible.md").get_slice("\n### 5.4 ", 1).get_slice("\n### 5.5 ", 0)
	check(note.contains("`test_the_rise_answers_the_real_controller`"), "5.4 names the test")


func test_a_door_gives_back_the_air_moves() -> void:
	var w := make_world(_rooms(), "test/b", cell_feet(21, 19))
	var p := w.player
	p.input = PlayerInput.new()
	p.abilities.stride = true
	p.abilities.boots = true
	await frames(5)
	# Rising under B's ceiling door, the double jump and the air dash spent.
	p.teleport(cell_feet(21, 4))
	p.velocity = Vector2(0, -420)
	await frames(1)
	p.has_double_jump = false
	p.air_dash_charges = 0
	var rose := false
	for i in 30:
		await frames(1)
		if w.room.id == "test/a":
			rose = true
			break
	check(rose and p.velocity.y < 0.0, "rising through the ceiling door, the hero comes up into A still rising (%s, vy %.0f)" % [w.room.id, p.velocity.y])
	check(p.has_double_jump and p.air_dash_charges == p.tuning.air_dash_charges, "with the double jump and the air dash given back (%s, %d)" % [p.has_double_jump, p.air_dash_charges])
	# Near the top of the rise, the double jump sets a fresh rise (6.3).
	for i in 40:
		if p.velocity.y > -60.0:
			break
		await frames(1)
	var vy0 := p.velocity.y
	Input.action_press("jump")
	await frames(2)
	Input.action_release("jump")
	check(not p.has_double_jump and p.velocity.y < vy0 - 150.0, "the real Jump double jumps in A (vy %.0f -> %.0f)" % [vy0, p.velocity.y])
	Input.action_press("move_right")
	Input.action_press("dash")
	await frames(2)
	Input.action_release("dash")
	check(p.is_dashing and p.air_dash_charges == 0, "and the real Dash air dashes (%d left)" % p.air_dash_charges)
	Input.action_release("move_right")
	w.queue_free()
	await frames(2)
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	check(bible.contains("`test_a_door_gives_back_the_air_moves`"), "the bible names the test")


## Pass 673 (design bible 12.150): a room's lowest floor is not one flat line from wall
## to wall. Past boss arenas, rooms with standing water and towns, every room whose floor ran
## flat has a bank raised on it (tools/levels/floor_banks.py): two slopes and a top, clear of
## doors, the header's things and the grid's foes, with a hero's height of air over it.
func test_a_rooms_floor_is_not_one_flat_line() -> void:
	# Rooms where no bank fits, each for a reason the bible gives.
	var kept := {
		"tower/cistern": "grubs, a chest and a low plank leave no room",
		"tower/kettleforge_stair": "a row of floor spikes is its floor",
		"vorrhallow/meteor_rise": "its floor is the lip of the Sunken Spring's shaft",
	}
	var solid := "#/\\`'CRZkw[J"
	var flat_rooms: Array[String] = []
	var banked := 0
	for zone: String in DirAccess.get_directories_at("res://levels"):
		for file: String in DirAccess.get_files_at("res://levels/" + zone):
			if not file.ends_with(".room"):
				continue
			var id := "%s/%s" % [zone, file.get_basename()]
			var parsed := Room.parse(FileAccess.get_file_as_string("res://levels/%s/%s" % [zone, file]))
			var head: Dictionary = parsed.header
			var town := false
			for p: String in parsed.lists.get("prop", []):
				var name := p.get_slice(",", 2).strip_edges()
				town = town or name.begins_with("house_") or name.begins_with("shop_")
			if head.has("boss") or head.has("tide") or town:
				continue
			var grid: Array[String] = parsed.grid
			var w := 0
			for r in grid:
				w = maxi(w, r.length())
			var cell := func(x: int, y: int) -> String:
				return grid[y][x] if x < grid[y].length() else "#"
			# The lowest floor's top in each inner column, and its longest flat stretch.
			var run := 0
			var best := 0
			var prev := -1
			for x in range(1, w - 1):
				var fy := -1
				for y in range(grid.size() - 1, 0, -1):
					if solid.contains(cell.call(x, y)) and not solid.contains(cell.call(x, y - 1)):
						fy = y
						break
				run = run + 1 if fy == prev and fy >= 0 else 1
				prev = fy
				best = maxi(best, run)
			var flat := float(best) / float(w - 2)
			if flat >= 0.9 and not kept.has(id):
				flat_rooms.append("%s (%.2f)" % [id, flat])
			var slopes := 0
			for r in grid:
				slopes += r.count("/") + r.count("\\")
			if slopes >= 2 and flat < 0.9:
				banked += 1
	check(flat_rooms.is_empty(), "no room's floor runs flat from wall to wall: %s" % [flat_rooms])
	check(banked >= 17, "and the banks are there (%d rooms with a floor that rises and falls)" % banked)
	for id: String in kept:
		check(FileAccess.file_exists("res://levels/%s.room" % id), "%s, kept flat, is still a room" % id)
	# A bank's slopes take no square rim from the edge shade, which drew a dark box
	# round each slope's open half.
	var steps := Room.from_file(World.room_path("spires/sky_steps"))
	arena.add_child(steps)
	await frames(2)
	var shade := steps.get_node("EdgeShade") as EdgeShade
	var slope_cells: Array = []
	var haunches := steps._haunch_cells()
	for c: Vector2i in steps._slope_cells:
		if not haunches.has(c):  # the roof's slopes go to the shade apart (12.78)
			slope_cells.append(c)
	check(not slope_cells.is_empty() and slope_cells.all(func(c: Vector2i) -> bool: return shade._slopes.has(c)),
		"the Sky Steps' bank slopes are known to the edge shade (%d)" % slope_cells.size())
	steps.queue_free()
	await frames(1)
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	check(bible.contains("`test_a_rooms_floor_is_not_one_flat_line`"), "the bible names the test")


## Pass 762 (bible 12.187): the view is 60 by 34 tiles, and a room built one old screen
## (40x23) shows as a window in the trunk, 44% of the frame. A rebuilt room fills the
## view; its header's `screens:` keeps its place on the map, which counts 40x23 screens.
func test_a_rebuilt_room_fills_the_view_and_keeps_its_map_cell() -> void:
	var full := Vector2i(60, 34)
	check(Room.screens_for(full) == Vector2i(2, 2), "by its size, a room of one view would take four map cells")
	check(Room.header_screens({"screens": "1, 1"}, full) == Vector2i(1, 1), "its header keeps it to one")
	check(Room.header_screens({"screens": "2, 1"}, full) == Vector2i(2, 1), "or to any cells it names")
	check(Room.header_screens({}, full) == Vector2i(2, 2) and Room.header_screens({"screens": "0, 1"}, full) == Vector2i(2, 2)
		and Room.header_screens({"screens": "wide"}, full) == Vector2i(2, 2), "no header, or a bad one, is the size's count")
	check(Vector2(full * Room.TILE).x >= GameCamera.VIEW.x and Vector2(full * Room.TILE).y >= GameCamera.VIEW.y,
		"60x34 tiles cover the view")
	check(Room.margin_for(full) == Vector2i(Room.FILL_SPARE, Room.FILL_SPARE), "so no fill is in the frame past its edges")
	check(Room.margin_for(Vector2i(40, 23)).x > Room.FILL_SPARE + 9, "as it is beside an old screen")
	# Market Row, the first room rebuilt.
	var w := make_world({}, "hearthroot/market")
	await frames(2)
	var market: Dictionary = w.catalog["hearthroot/market"]
	check(market.size == full, "Market Row is one view (%s)" % market.size)
	check(market.screens == Vector2i(1, 1) and market.map == Vector2i(3, 0), "and still one cell of the map, where it was")
	var east: Dictionary = w.catalog["hearthroot/east_gate"]
	var plaza: Dictionary = w.catalog["hearthroot/plaza"]
	var cell := Rect2i(market.map, market.screens)
	check(not cell.intersects(Rect2i(east.map, east.screens)) and not cell.intersects(Rect2i(plaza.map, plaza.screens)),
		"it covers neither neighbour on the map")
	check(plaza.map.x + plaza.screens.x == market.map.x and market.map.x + market.screens.x == east.map.x, "and still joins both")
	var cam := w.camera
	var seen := Rect2(cam.exact_position - cam.visible_size() * 0.5, cam.visible_size())
	check(w.room.pixel_rect().encloses(seen), "the frame shows nothing past the room (%s in %s)" % [seen, w.room.pixel_rect()])
	check(market.doors[1].edge == "left" and market.doors[2].edge == "right", "its doors are where they were, west and east")
	w.queue_free()
	await frames(1)
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	check(bible.contains("### 12.187") and bible.contains("`screens: 1, 1`") and bible.contains("`test_a_rebuilt_room_fills_the_view_and_keeps_its_map_cell`"), "the bible says so")
	check(FileAccess.get_file_as_string("res://levels/README.md").contains("`screens: w, h`"), "and the levels' README")


## Pass 764 (bible 12.189): the Storm Ledge is the second room rebuilt to fill the view.
## An open ledge under a broken island, it was a window in dark stone: the trunk's fill
## made a cave of it. Its floor, pit, crag and doors are the old ones, eleven rows down
## and nine columns east; the eleven rows went to the sky under the island.
func test_the_storm_ledge_fills_the_view_and_keeps_its_map_cell() -> void:
	var full := Vector2i(60, 34)
	var w := make_world({}, "spires/storm_ledge")
	await frames(2)
	var ledge: Dictionary = w.catalog["spires/storm_ledge"]
	check(ledge.size == full, "the Storm Ledge is one view (%s)" % ledge.size)
	check(ledge.screens == Vector2i(1, 1) and ledge.map == Vector2i(49, -10), "and still one cell of the map, where it was")
	var leaf: Dictionary = w.catalog["boughs/crown_leaf"]
	var steps: Dictionary = w.catalog["spires/sky_steps"]
	var cell := Rect2i(ledge.map, ledge.screens)
	check(not cell.intersects(Rect2i(leaf.map, leaf.screens)) and not cell.intersects(Rect2i(steps.map, steps.screens)),
		"it covers neither neighbour on the map")
	check(leaf.map.x + leaf.screens.x == ledge.map.x and ledge.map.x + ledge.screens.x == steps.map.x, "and still joins both")
	var cam := w.camera
	var seen := Rect2(cam.exact_position - cam.visible_size() * 0.5, cam.visible_size())
	check(w.room.pixel_rect().encloses(seen), "the frame shows nothing past the room (%s in %s)" % [seen, w.room.pixel_rect()])
	check(ledge.doors[1].edge == "left" and ledge.doors[2].edge == "right", "its doors are where they were, west and east")
	w.queue_free()
	await frames(1)
	# The grid: the sky under the island, and the old floor under that.
	var rows: Array[String] = []
	for line: String in FileAccess.get_file_as_string("res://levels/spires/storm_ledge.room").split("---\n", false, 1)[1].split("\n", false):
		rows.append(line)
	var lowest := 0
	for x in range(1, full.x - 1):
		var y := 0
		while rows[y][x] == "#":
			y += 1
		lowest = maxi(lowest, y)
	var floor_top := full.y
	for x in range(1, full.x - 1):
		var y := full.y - 1
		while rows[y][x] == "#":
			y -= 1
		floor_top = mini(floor_top, y + 1)
	check(floor_top - lowest >= 10, "ten rows of open storm or more run wall to wall between the island and the crag (%d)" % (floor_top - lowest))
	var pit := rows[32].count("o")
	check(pit == 7 and rows[32].find("o") == 24 and rows[31].substr(24, 7) == ".......", "the thorn pit is seven bulbs wide, as it was (%d)" % pit)
	check(rows[26][35] == "$" and rows[27].substr(33, 5) == "#####" and rows[27][32] == "." and rows[31][32] == "#" and rows[30][32] == ".",
		"the chest's crag stands four rows over the low floor, as it did")
	check(GameState.MOVED_PICKUPS.get("spires/storm_ledge:26,15", "") == "spires/storm_ledge:35,26", "a save that took the chest has taken it still")
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	check(bible.contains("### 12.189") and bible.contains("`test_the_storm_ledge_fills_the_view_and_keeps_its_map_cell`"), "the bible says so")


## Pass 765 (bible 12.190): Amber Falls is the third room rebuilt to fill the view. One
## old screen wide and two tall, it showed with the trunk's fill down both sides, a third
## of the frame. It is sixty wide now: the hall is the old hall, ten columns east, and
## the twenty new columns are open air, a brace of root under the west ledge and a
## hanging mass in the east bay.
func test_amber_falls_fills_the_view_and_keeps_its_map_cells() -> void:
	var size := Vector2i(60, 45)
	var w := make_world({}, "heartwood/amber_falls")
	await frames(2)
	var falls: Dictionary = w.catalog["heartwood/amber_falls"]
	check(falls.size == size, "Amber Falls is the view's width and its old height (%s)" % falls.size)
	check(falls.screens == Vector2i(1, 2) and falls.map == Vector2i(10, 0), "and still two cells of the map, one over the other, where it was")
	var cells := Rect2i(falls.map, falls.screens)
	var joined := true
	for id: String in ["heartwood/glove_shrine", "heartwood/fungus_shaft", "heartwood/grub_warren", "heartwood/hornet_gallery"]:
		var other: Dictionary = w.catalog[id]
		var theirs := Rect2i(other.map, other.screens)
		if cells.intersects(theirs) or not cells.grow(1).intersects(theirs):
			joined = false
	check(joined, "it covers none of its four neighbours on the map and still touches each")
	var cam := w.camera
	var seen := Rect2(cam.exact_position - cam.visible_size() * 0.5, cam.visible_size())
	check(w.room.pixel_rect().encloses(seen), "the frame shows nothing past the room (%s in %s)" % [seen, w.room.pixel_rect()])
	check(Room.margin_for(size).x == Room.FILL_SPARE, "and no fill stands beside it")
	check(falls.doors[1].edge == "left" and falls.doors[2].edge == "left" and falls.doors[3].edge == "right" and falls.doors[4].edge == "right",
		"its doors are where they were, two west and two east")
	w.queue_free()
	await frames(1)
	var rows: Array[String] = []
	for line: String in FileAccess.get_file_as_string("res://levels/heartwood/amber_falls.room").split("---\n", false, 1)[1].split("\n", false):
		rows.append(line)
	# The hall is the old hall, ten columns east: the falls, their basin, the hangers.
	var fall := true
	for y in range(2, 25):
		if rows[y].substr(34, 3) != "~~~":
			fall = false
	check(fall and rows[25].substr(30, 11) == "#~~~~~~~~~#", "the falls drop 23 rows into their basin, as they did")
	var planks := [[14, 15], [17, 19], [21, 24], [25, 19], [29, 24], [33, 19], [25, 43]]
	var hung := true
	for p: Array in planks:
		if not rows[p[0]].substr(p[1]).begins_with("-----") and not rows[p[0]].substr(p[1]).begins_with("---."):
			hung = false
	check(hung, "every hanger is its old run, ten columns east")
	check(rows[13][41] == "L" and rows[14].substr(39, 7) == "#######", "the Life Fruit is in its alcove still")
	check(GameState.MOVED_PICKUPS.get("heartwood/amber_falls:31,13", "") == "heartwood/amber_falls:41,13", "and a save that took it has taken it still")
	# The new columns are air, not trunk: count what is open in each strip.
	var west := 0
	var east := 0
	for y in range(2, 43):
		west += rows[y].substr(1, 9).count(".")
		east += rows[y].substr(50, 9).count(".")
	check(west >= 250, "the west strip is open air under and over the ledge (%d cells of 369)" % west)
	check(east >= 150, "the east strip is open over both ledges (%d cells of 369)" % east)
	check(rows[10].substr(0, 10) == "#########`" and rows[18].substr(0, 3) == "#`.", "a brace of root runs from the west ledge down into the wall")
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	check(bible.contains("### 12.190") and bible.contains("`test_amber_falls_fills_the_view_and_keeps_its_map_cells`"), "the bible says so")


## Pass 766 (bible 12.191): the Source Hall is the fourth room rebuilt to fill the view.
## A vault over a basin (12.156), it was a window in dark brick, the vault a hole in a
## wall. Its shore, shelf, Life Fruit and doors are the old ones, eleven rows down and
## fourteen columns east; the vault is the room's whole roof and the pool runs 36 wide.
func test_the_source_hall_fills_the_view_and_keeps_its_map_cell() -> void:
	var full := Vector2i(60, 34)
	var w := make_world({}, "sunken/source_hall")
	await frames(2)
	var hall: Dictionary = w.catalog["sunken/source_hall"]
	check(hall.size == full, "the Source Hall is one view (%s)" % hall.size)
	check(hall.screens == Vector2i(1, 1) and hall.map == Vector2i(63, -5), "and still one cell of the map, where it was")
	var duct: Dictionary = w.catalog["sunken/drowned_aqueduct"]
	var well: Dictionary = w.catalog["sunken/wellspring"]
	var cell := Rect2i(hall.map, hall.screens)
	check(not cell.intersects(Rect2i(duct.map, duct.screens)) and not cell.intersects(Rect2i(well.map, well.screens)),
		"it covers neither neighbour on the map")
	check(duct.map.x + duct.screens.x == hall.map.x and hall.map.x + hall.screens.x == well.map.x, "and still joins both")
	var cam := w.camera
	var seen := Rect2(cam.exact_position - cam.visible_size() * 0.5, cam.visible_size())
	check(w.room.pixel_rect().encloses(seen), "the frame shows nothing past the room (%s in %s)" % [seen, w.room.pixel_rect()])
	check(hall.doors[1].edge == "left" and hall.doors[2].edge == "right", "its doors are where they were, west and east")
	w.queue_free()
	await frames(1)
	var rows: Array[String] = []
	for line: String in FileAccess.get_file_as_string("res://levels/sunken/source_hall.room").split("---\n", false, 1)[1].split("\n", false):
		rows.append(line)
	# The vault is the roof: open air from under it to the water and the shore.
	var air := 0
	for y in range(2, 26):
		air += rows[y].count(".")
	check(air >= 1000, "the vault stands over a thousand cells of open air or more (%d)" % air)
	var ground := 0
	for y in range(0, 26):
		ground += rows[y].substr(1, 58).count("#")
	check(ground <= 360, "and no more than a quarter of the picture over the floor is brick (%d cells of 1508)" % ground)
	check(rows[26].substr(1, 36) == "a".repeat(36) and rows[26].substr(37, 4) == "####", "the pool runs 36 columns to the shore, level with it")
	check(rows[26].substr(41, 8) == "........" and rows[27].substr(41, 8) == "########" and rows[26][49] == "#", "the shore's dip is eight wide and one deep, as it was")
	check(rows[25][38] == "S" and rows[25][40] == "P" and rows[25][49] == "e", "the shrine, the way in and the Shade Knight stand on the shore as they did")
	check(rows[21][45] == "L" and rows[22].substr(41, 8) == ".######.", "the Life Fruit is on its shelf, four rows over the shore, still")
	check(GameState.MOVED_PICKUPS.get("sunken/source_hall:31,10", "") == "sunken/source_hall:45,21", "a save that took it has taken it still")
	check(rows[28].substr(22, 2) == "##" and rows[27].substr(22, 2) == "aa" and rows[30].substr(9, 3) == "###" and rows[29][10] == "#",
		"a broken column and the fallen block stand on the bed under two rows of water or more")
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	check(bible.contains("### 12.191") and bible.contains("`test_the_source_hall_fills_the_view_and_keeps_its_map_cell`"), "the bible says so")


## Pass 767 (bible 12.192): the West Gate, where a new game begins, was one old screen, a lit
## box in a wall of brick. It is the whole view now, in its old map cell; the old gate is cell
## for cell what it was, eleven rows down, under one shallow vault, and the road leaves under
## a gatehouse.
func test_the_west_gate_fills_the_view_and_keeps_its_map_cell() -> void:
	var w := make_world({}, "hearthroot/west_gate")
	await frames(2)
	var gate: Dictionary = w.catalog["hearthroot/west_gate"]
	check(gate.size == Vector2i(60, 34), "the West Gate is one view (%s)" % gate.size)
	check(gate.screens == Vector2i(1, 1) and gate.map == Vector2i(0, 0), "and still one cell of the map, where it was")
	var plaza: Dictionary = w.catalog["hearthroot/plaza"]
	check(not Rect2i(gate.map, gate.screens).intersects(Rect2i(plaza.map, plaza.screens)) and gate.map.x + gate.screens.x == plaza.map.x,
		"it does not cover the plaza on the map, and still joins it")
	var cam := w.camera
	var seen := Rect2(cam.exact_position - cam.visible_size() * 0.5, cam.visible_size())
	check(w.room.pixel_rect().encloses(seen), "the frame shows nothing past the room (%s in %s)" % [seen, w.room.pixel_rect()])
	check(gate.doors[1].edge == "right", "its door is where it was, east")
	var stood := Vector2i((w.player.global_position / 16.0).floor())
	check(stood.x == 7 and stood.y in [30, 31], "a new game begins on the old spot, eleven rows down (%s)" % stood)
	w.queue_free()
	await frames(1)
	var rows: Array[String] = []
	for line: String in FileAccess.get_file_as_string("res://levels/hearthroot/west_gate.room").split("---\n", false, 1)[1].split("\n", false):
		rows.append(line)
	var air := 0
	var ground := 0
	for y in range(2, 27):
		air += rows[y].count(".")
		ground += rows[y].substr(1, 58).count("#")
	check(air >= 1200, "the vault stands over twelve hundred cells of open air or more (%d)" % air)
	check(ground <= 200, "and no more than a seventh of the picture over the road is brick (%d cells of 1450)" % ground)
	# The old gate, cell for cell, eleven rows down.
	check(rows[27].substr(0, 26) == "#####.................####" and rows[28].substr(0, 26) == "#...C..................[.#"
		and rows[29].substr(0, 26) == "#...C.........####.....[.#" and rows[30].substr(0, 26) == "#...C..P......####.....[.#"
		and rows[31].substr(0, 26) == "#.L.C.###############..[$#", "the cache, the way in, the step and the sealed vault are the old ones")
	var moved := true
	for cell: Vector2i in [Vector2i(2, 20), Vector2i(24, 20), Vector2i(4, 17), Vector2i(4, 18), Vector2i(4, 19), Vector2i(4, 20),
			Vector2i(23, 17), Vector2i(23, 18), Vector2i(23, 19), Vector2i(23, 20)]:
		moved = moved and GameState.MOVED_PICKUPS.get("hearthroot/west_gate:%d,%d" % [cell.x, cell.y], "") == "hearthroot/west_gate:%d,%d" % [cell.x, cell.y + 11]
	check(moved, "a save keeps the fruit and the chest taken and each broken cell broken")
	# A save from before pass 508 took the fruit a row higher and broke walls three cells tall.
	var old := GameState.fresh()
	old.collected = {"hearthroot/west_gate:2,19": true, "hearthroot/west_gate:4,17": true, "hearthroot/west_gate:4,18": true, "hearthroot/west_gate:4,19": true}
	var now: Dictionary = GameState.sanitize(JSON.parse_string(JSON.stringify(old)))
	var keys: Array = now.collected.keys()
	keys.sort()
	check(keys == ["hearthroot/west_gate:2,31", "hearthroot/west_gate:4,28", "hearthroot/west_gate:4,29", "hearthroot/west_gate:4,30", "hearthroot/west_gate:4,31"],
		"a save older than pass 508 comes all the way over, the wall's fourth cell with it (%s)" % [keys])
	# The gatehouse: ten rows of wall with five merlons, the road a passage four tall under it.
	check(rows[16].substr(50, 10) == "#.#.#.#.##" and rows[17].substr(50, 10) == "##########" and rows[26].substr(50, 10) == "'#########",
		"the gatehouse stands over the road out, merlons on its head")
	check(rows[27].substr(26, 34) == ".".repeat(33) + "1" and rows[30].substr(45, 15) == ".".repeat(14) + "1" and rows[31].substr(25, 35) == "#".repeat(35),
		"the road runs under it to the plaza's door, four tiles tall")
	check(rows[2].substr(8, 44) == "`" + ".".repeat(42) + "'" and rows[9].substr(0, 3) == "#`." and rows[9].substr(57, 3) == ".'#",
		"one shallow vault: a diagonal at each wall and a crown of 42 columns")
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	check(bible.contains("### 12.192") and bible.contains("`test_the_west_gate_fills_the_view_and_keeps_its_map_cell`"), "the bible says so")


## Pass 768 (bible 12.193): the East Gate, the stair up to the Heartwood, was one old screen, a
## lit box in a wall of brick. It is the whole view now, in its old map cell; the old stair is
## cell for cell what it was, twenty columns east and eleven rows down, under one shallow
## vault, and the lift's chain runs to the roof.
func test_the_east_gate_fills_the_view_and_keeps_its_map_cell() -> void:
	var w := make_world({}, "hearthroot/east_gate")
	await frames(3)
	var gate: Dictionary = w.catalog["hearthroot/east_gate"]
	check(gate.size == Vector2i(60, 34), "the East Gate is one view (%s)" % gate.size)
	check(gate.screens == Vector2i(1, 1) and gate.map == Vector2i(4, 0), "and still one cell of the map, where it was")
	var market: Dictionary = w.catalog["hearthroot/market"]
	check(not Rect2i(gate.map, gate.screens).intersects(Rect2i(market.map, market.screens)) and market.map.x + market.screens.x == gate.map.x,
		"it does not cover Market Row on the map, and still joins it")
	var cam := w.camera
	var seen := Rect2(cam.exact_position - cam.visible_size() * 0.5, cam.visible_size())
	check(w.room.pixel_rect().encloses(seen), "the frame shows nothing past the room (%s in %s)" % [seen, w.room.pixel_rect()])
	check(gate.doors[1].edge == "left" and gate.doors[2].edge == "right", "its doors are where they were, west and east")
	# The lift: its cage on the road, its stop the cage's tile, its chain up to the vault's crown.
	var cage: LiftCage = null
	for child in w.room.get_children():
		if child is LiftCage:
			cage = child
	var stop: Array = LiftCage.STOPS.filter(func(s: Array) -> bool: return s[0] == "hearthroot/east_gate")[0]
	check(cage != null and Vector2i((cage.position / 16.0).floor()) == Vector2i(24, 31) and stop[2] == Vector2i(24, 30),
		"the lift's cage stands on the road at 24, 30, and a ride sets you down there")
	var roof := cage.position.y - LiftCage.H - cage.chain
	check(cage.chain > LiftCage.CHAIN_MIN and roof >= 16.0 and roof < 32.0,
		"its chain runs up a tile into the vault's crown (%d px long, to y %d)" % [cage.chain, roof])
	check(not w.room.is_solid_at(Vector2(24.5, 30.5) * 16.0) and w.room.is_solid_at(Vector2(24.5, 31.5) * 16.0), "onto open road")
	w.queue_free()
	await frames(1)
	var rows: Array[String] = []
	for line: String in FileAccess.get_file_as_string("res://levels/hearthroot/east_gate.room").split("---\n", false, 1)[1].split("\n", false):
		rows.append(line)
	var air := 0
	var ground := 0
	for y in range(2, 27):
		air += rows[y].count(".")
		ground += rows[y].substr(1, 58).count("#")
	check(air >= 1200, "the vault stands over twelve hundred cells of open air or more (%d)" % air)
	check(ground <= 200, "and no more than a seventh of the picture over the road is brick (%d cells of 1450)" % ground)
	# The old stair, cell for cell, twenty columns east and eleven rows down.
	check(rows[27].substr(20, 40) == ".".repeat(16) + "#".repeat(24) and rows[28].substr(20, 40) == ".".repeat(16) + "%%...." + "#".repeat(18)
		and rows[30].substr(20, 40) == rows[28].substr(20, 40) and rows[31].substr(20, 40) == "#".repeat(15) + ".%%..$." + "#".repeat(18),
		"the road, the dip, the hidden cache and the first step are the old ones")
	check(rows[26].substr(36, 24) == "......" + "#".repeat(18) and rows[23].substr(36, 24) == rows[26].substr(36, 24)
		and rows[22].substr(42, 18) == "......" + "#".repeat(12) and rows[19].substr(42, 18) == rows[22].substr(42, 18)
		and rows[18].substr(42, 18) == ".".repeat(17) + "2" and rows[15].substr(42, 18) == rows[18].substr(42, 18) and rows[14][59] == "#",
		"three steps of four tiles climb to the Heartwood's door")
	check(rows[27].substr(0, 20) == "1" + ".".repeat(19) and rows[30].substr(0, 20) == rows[27].substr(0, 20) and rows[31].substr(0, 20) == "#".repeat(20),
		"the road runs twenty columns longer, from Market Row's door")
	check(rows[2].substr(8, 44) == "`" + ".".repeat(42) + "'" and rows[9].substr(0, 3) == "#`." and rows[9].substr(57, 3) == ".'#",
		"one shallow vault: a diagonal at each wall and a crown of 42 columns")
	check(GameState.MOVED_PICKUPS.get("hearthroot/east_gate:20,20", "") == "hearthroot/east_gate:40,31"
		and GameState.MOVED_PICKUPS.get("hearthroot/east_gate:20,19", "") == "hearthroot/east_gate:40,31", "a save that opened the chest has opened it still")
	var old := GameState.fresh()
	old.collected = {"hearthroot/east_gate:20,19": true}
	var now: Dictionary = GameState.sanitize(JSON.parse_string(JSON.stringify(old)))
	check(now.collected.keys() == ["hearthroot/east_gate:40,31"], "a save older than pass 508 comes all the way over (%s)" % [now.collected.keys()])
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	check(bible.contains("### 12.193") and bible.contains("`test_the_east_gate_fills_the_view_and_keeps_its_map_cell`"), "the bible says so")


## Pass 769 (bible 12.194): the Fountain Plaza, the town's square, was two old screens side by
## side: a strip 23 tiles tall with a band of brick over it and under it. It is as tall as the
## view now, in its two map cells; the vault is the vault it was, the square is cell for cell
## what it was eleven rows down, and the eleven rows between are open hall.
func test_the_fountain_plaza_fills_the_view_and_keeps_its_map_cells() -> void:
	var w := make_world({}, "hearthroot/plaza")
	await frames(3)
	var plaza: Dictionary = w.catalog["hearthroot/plaza"]
	check(plaza.size == Vector2i(80, 34), "the plaza is as tall as the view (%s)" % plaza.size)
	check(plaza.screens == Vector2i(2, 1) and plaza.map == Vector2i(1, 0), "and still two cells of the map, where it was")
	var gate: Dictionary = w.catalog["hearthroot/west_gate"]
	var market: Dictionary = w.catalog["hearthroot/market"]
	check(gate.map.x + gate.screens.x == plaza.map.x and plaza.map.x + plaza.screens.x == market.map.x and gate.map.y == plaza.map.y and market.map.y == plaza.map.y,
		"it still joins the West Gate and Market Row on the map")
	var cam := w.camera
	var seen := Rect2(cam.exact_position - cam.visible_size() * 0.5, cam.visible_size())
	check(w.room.pixel_rect().encloses(seen), "the frame shows nothing past the room (%s in %s)" % [seen, w.room.pixel_rect()])
	check(w.room.pixel_rect().size.y - seen.size.y < 16.0, "top to bottom, the frame is the room")
	check(plaza.doors[1].edge == "left" and plaza.doors[2].edge == "right" and plaza.doors.has(3) and plaza.doors.has(4),
		"its gates are where they were, west and east, and the hall's and the temple's doors are its own")
	var wall: Node2D = null
	var fountain: Node2D = null
	for child in w.room.get_children():
		if child is SpringWall:
			wall = child
		elif child is Fountain:
			fountain = child
	check(wall != null and fountain != null and Vector2i((fountain.position / 16.0).floor()).x == 40
		and w.room.is_solid_at(Vector2(40.5, 31.5) * 16.0) and not w.room.is_solid_at(Vector2(40.5, 30.5) * 16.0),
		"the fountain and its headwall stand on the court's floor at column 40, eleven rows down")
	w.queue_free()
	await frames(1)
	var rows: Array[String] = []
	for line: String in FileAccess.get_file_as_string("res://levels/hearthroot/plaza.room").replace("\r", "").split("---\n", false, 1)[1].split("\n", false):
		rows.append(line)
	var air := 0
	var ground := 0
	for y in range(2, 29):
		air += rows[y].count(".")
		ground += rows[y].substr(1, 78).count("#")
	check(air >= 1900, "the vault stands over nineteen hundred cells of open air (%d)" % air)
	check(ground <= 175, "and no more than a twelfth of the picture over the square is brick (%d cells of 2106)" % ground)
	var hall := true
	for y in range(9, 20):
		hall = hall and rows[y] == "#" + ".".repeat(78) + "#"
	check(hall, "eleven rows of open hall stand between the vault's feet and the old square")
	# The vault, as pass 663 built it (test_the_plaza_ceiling_is_one_vault holds its shape).
	check(rows[2].substr(33, 17) == "`" + ".".repeat(15) + "'" and rows[8] == "#`" + ".".repeat(76) + "'#", "the vault is the one it was: the crown over the court at row 2, its feet at row 8")
	# The square, cell for cell, eleven rows down.
	check(rows[24].substr(20, 12) == "......$....." and rows[25].substr(20, 12) == "....------..", "the chest is on its trestle")
	check(rows[29] == "1.........../#################\\...............................4................2"
		and rows[30] == "1........../###################\\...#.........#........./##############\\........2"
		and rows[28].substr(0, 19) == "1" + ".".repeat(17) + "3", "the two terraces, their ramps and doors, the court and its posts are the old ones")
	check(rows[26][0] == "#" and rows[27][0] == "1" and rows[30][79] == "2" and rows[31] == "#".repeat(80), "the gates are four tiles tall on the square's floor")
	check(GameState.MOVED_PICKUPS.get("hearthroot/plaza:26,13", "") == "hearthroot/plaza:26,24", "a save that opened the chest has opened it still")
	var old := GameState.fresh()
	old.collected = {"hearthroot/plaza:26,13": true}
	var now: Dictionary = GameState.sanitize(JSON.parse_string(JSON.stringify(old)))
	check(now.collected.keys() == ["hearthroot/plaza:26,24"], "and its save comes over (%s)" % [now.collected.keys()])
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	check(bible.contains("### 12.194") and bible.contains("`test_the_fountain_plaza_fills_the_view_and_keeps_its_map_cells`"), "the bible says so")


## Pass 770 (bible 12.195): the King's Hall, where the Reeve stands, was one old screen, a lit
## box in a wall of brick. It is the whole view now, in its old map cell: the door where it
## was, the old dais twelve columns up the hall, and the two piers framing it under one vault.
func test_the_kings_hall_fills_the_view_and_keeps_its_map_cell() -> void:
	var w := make_world({}, "hearthroot/king_hall")
	await frames(3)
	var hall: Dictionary = w.catalog["hearthroot/king_hall"]
	check(hall.size == Vector2i(60, 34), "the King's Hall is one view (%s)" % hall.size)
	check(hall.screens == Vector2i(1, 1) and hall.map == Vector2i(1, -1), "and still one cell of the map, where it was")
	var plaza: Dictionary = w.catalog["hearthroot/plaza"]
	check(not Rect2i(hall.map, hall.screens).intersects(Rect2i(plaza.map, plaza.screens)) and hall.map.y + hall.screens.y == plaza.map.y,
		"it does not cover the plaza on the map, and still stands over it")
	var cam := w.camera
	var seen := Rect2(cam.exact_position - cam.visible_size() * 0.5, cam.visible_size())
	check(w.room.pixel_rect().encloses(seen), "the frame shows nothing past the room (%s in %s)" % [seen, w.room.pixel_rect()])
	check(hall.doors[1].edge == "inner", "its door is an inner door still (%s)" % hall.doors[1].edge)
	# The Reeve on the middle of the dais, a tile over the floor.
	check(w.room.is_solid_at(Vector2(43.5, 30.5) * 16.0) and not w.room.is_solid_at(Vector2(43.5, 29.5) * 16.0)
		and not w.room.is_solid_at(Vector2(38.5, 30.5) * 16.0) and not w.room.is_solid_at(Vector2(48.5, 30.5) * 16.0),
		"the dais stands a tile over the floor, with floor either side of it")
	w.queue_free()
	await frames(1)
	var parts := FileAccess.get_file_as_string("res://levels/hearthroot/king_hall.room").split("---\n", false, 1)
	check(parts[0].contains("npc: 43, 29, king") and parts[0].contains("door: 1, hearthroot/plaza, 3"), "the Reeve stands on the middle of the dais, and the door leads to the plaza")
	var rows: Array[String] = []
	for line: String in parts[1].split("\n", false):
		rows.append(line)
	var air := 0
	var ground := 0
	for y in range(2, 30):
		air += rows[y].count(".")
		ground += rows[y].substr(1, 58).count("#")
	check(air >= 1500, "the vault stands over fifteen hundred cells of open air or more (%d)" % air)
	check(ground <= 110, "and no more than a fifteenth of the picture over the floor is brick (%d cells of 1624)" % ground)
	check(rows[30] == "#.....1" + ".".repeat(32) + "/#######\\" + ".".repeat(11) + "#" and rows[31] == "#".repeat(60),
		"the door where it was, and the old dais twelve columns up the hall")
	var framed := true
	for y in range(2, 21):
		framed = framed and rows[y][37] == "#" and rows[y][49] == "#" and rows[y][36] != "#" and rows[y][38] == "." and rows[y][48] == "." and rows[y][50] != "#"
	check(framed and rows[21][37] == "." and rows[21][49] == "." and rows[29].substr(1, 58) == ".".repeat(58),
		"two piers a tile wide hang to row 20, a tile clear of each ramp, with open hall under them")
	check(rows[2].substr(8, 44) == "`" + ".".repeat(28) + "#" + ".".repeat(11) + "#." + "'" and rows[9].substr(0, 3) == "#`." and rows[9].substr(57, 3) == ".'#",
		"one shallow vault: a diagonal at each wall and a crown the piers hang from")
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	check(bible.contains("### 12.195") and bible.contains("`test_the_kings_hall_fills_the_view_and_keeps_its_map_cell`"), "the bible says so")


## Pass 771 (bible 12.196): the Hall of Rings, the Ringreader's temple, was one old screen. It
## is the whole view now, in its old map cell: three ring windows hang from one vault, the
## Ringreader stands on a dais under the middle one, and the hidden chamber is at the east wall
## still. A save that rested here wakes on the dais.
func test_the_hall_of_rings_fills_the_view_and_keeps_its_map_cell() -> void:
	var id := "hearthroot/ringreader_temple"
	var w := make_world({}, id)
	await frames(3)
	var hall: Dictionary = w.catalog[id]
	check(hall.size == Vector2i(60, 34), "the Hall of Rings is one view (%s)" % hall.size)
	check(hall.screens == Vector2i(1, 1) and hall.map == Vector2i(2, -1), "and still one cell of the map, where it was")
	var plaza: Dictionary = w.catalog["hearthroot/plaza"]
	check(not Rect2i(hall.map, hall.screens).intersects(Rect2i(plaza.map, plaza.screens)) and hall.map.y + hall.screens.y == plaza.map.y,
		"it does not cover the plaza on the map, and still stands over it")
	var cam := w.camera
	var seen := Rect2(cam.exact_position - cam.visible_size() * 0.5, cam.visible_size())
	check(w.room.pixel_rect().encloses(seen), "the frame shows nothing past the room (%s in %s)" % [seen, w.room.pixel_rect()])
	check(hall.doors[1].edge == "inner" and hall.doors[2].edge == "inner", "both its doors are inner doors still")
	# The Ringreader on the dais, a tile over the floor, where an old save's rest is moved to.
	check(w.room.is_solid_at(Vector2(29.5, 30.5) * 16.0) and not w.room.is_solid_at(Vector2(29.5, 29.5) * 16.0)
		and not w.room.is_solid_at(Vector2(24.5, 30.5) * 16.0) and not w.room.is_solid_at(Vector2(35.5, 30.5) * 16.0),
		"the dais stands a tile over the floor, with floor either side of it")
	var readers := w.room.get_children().filter(func(c: Node) -> bool: return c is Npc and (c as Npc).npc_id == "ringreader")
	var old_at := Vector2(22 * 16 + 8, 20 * 16)  # where the Ringreader stood in the old hall
	var move: Vector2 = GameState.MOVED_RESTS[id][1]
	check(readers.size() == 1 and (readers[0] as Npc).global_position == old_at + move,
		"the Ringreader stands where the old rest is moved to (%s)" % [readers.map(func(c: Npc) -> Vector2: return c.global_position)])
	var old := GameState.fresh()
	old.save_room = id
	old.save_pos = [old_at.x, old_at.y]
	old.ringreaders = {id: [old_at.x, old_at.y], "heartwood/amberlee": [200.0, 320.0]}
	var now: Dictionary = GameState.sanitize(JSON.parse_string(JSON.stringify(old)))
	var at := Vector2(float(now.save_pos[0]), float(now.save_pos[1]))
	check(at == old_at + move and Vector2(float(now.ringreaders[id][0]), float(now.ringreaders[id][1])) == old_at + move,
		"a save that rested in the old hall rests on the dais, and its Grain Road stop with it (%s)" % at)
	check(float(now.ringreaders["heartwood/amberlee"][1]) == 320.0, "another town's stop stays where it was")
	var again: Dictionary = GameState.sanitize(JSON.parse_string(JSON.stringify(now)))
	check(again.save_pos == now.save_pos and again.ringreaders[id] == now.ringreaders[id], "and a save moved once is not moved again")
	# The Grain Road's arrival, a step past the stop: on the dais, in no stone.
	w.player.teleport(at + Vector2(Menus.GRAIN_STEP, 0))
	await frames(20)
	var body := w.player.body_rect().grow(-3.0)
	check(w.player.is_on_floor() and not w.room.is_solid_at(body.position) and not w.room.is_solid_at(body.end)
		and absf(w.player.global_position.y - 480.0) < 1.0, "an old save's arrival stands on the dais (%s)" % w.player.global_position)
	w.queue_free()
	await frames(1)
	var parts := FileAccess.get_file_as_string("res://levels/%s.room" % id).split("---\n", false, 1)
	check(parts[0].contains("npc: 29, 29, ringreader") and parts[0].contains("sign: 50, 30, ") and parts[0].contains("secret: 53, 28, 58, 31")
		and parts[0].contains("door: 1, hearthroot/plaza, 4") and parts[0].contains("door: 2, hearthroot/old_hearthroot, 1"),
		"the Ringreader, the tablet, the hidden chamber and the two doors")
	var rows: Array[String] = []
	for line: String in parts[1].split("\n", false):
		rows.append(line)
	var air := 0
	var ground := 0
	for y in range(2, 31):
		air += rows[y].count(".")
		ground += rows[y].substr(1, 58).count("#")
	check(air >= 1400, "the vault stands over fourteen hundred cells of open air or more (%d)" % air)
	check(ground <= 240, "and no more than a seventh of the picture over the floor is brick (%d cells of 1682)" % ground)
	check(rows[30] == "#.....1" + ".".repeat(18) + "/########\\" + ".".repeat(18) + "%.....#" and rows[31] == "#".repeat(52) + ".%..2..#"
		and rows[27] == "#" + ".".repeat(52) + "#".repeat(7) and rows[32] == "#".repeat(60),
		"the door where it was, the dais under the middle ring, and the old chamber behind its false wall at the east end")
	var rings: Array[String] = [
		"########`.....################################.....'########",
		"#######`......################################......'#######",
		"######`.......##`....'####`......'####`....'##.......'######",
		"#####`........#`......'##`........'##`......'#........'#####",
		"####`.........#........#`..........'#........#.........'####",
		"###`..........#........#............#........#..........'###",
		"##`...........#........#............#........#...........'##",
		"#`............#........#............#........#............'#",
		"#.............#\\....../#............#\\....../#.............#",
		"#.............##\\..../##............##\\..../##.............#",
		"#.............##########............##########.............#",
		"#......................#\\........../#......................#",
		"#......................##\\......../##......................#",
		"#......................###\\....../###......................#",
		"#......................##############......................#",
	]
	check(rows.slice(2, 17) == rings, "three ring windows hang from one vault: two of eight tiles and one of twelve between them")
	var clear := true
	for y in range(17, 30):
		clear = clear and rows[y].substr(1, 51) == ".".repeat(51)
	check(clear, "and the hall under them is open from wall to chamber")
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	check(bible.contains("### 12.196") and bible.contains("`test_the_hall_of_rings_fills_the_view_and_keeps_its_map_cell`"), "the bible says so")


## Pass 772 (bible 12.197): the Fallen Bridge was sixty tiles wide and one old screen tall, a
## strip of storm between a roof of brick and its floor. It is the whole view now, in its two
## map cells: the piers, the four spans and the footing as they were, eleven rows down, and
## the eleven rows gone to the sky, under what is left of the bridge's great arch.
func test_the_fallen_bridge_fills_the_view_and_keeps_its_map_cells() -> void:
	var w := make_world({}, "spires/fallen_bridge")
	await frames(3)
	var bridge: Dictionary = w.catalog["spires/fallen_bridge"]
	check(bridge.size == Vector2i(60, 34), "the Fallen Bridge is one view (%s)" % bridge.size)
	check(bridge.screens == Vector2i(2, 1) and bridge.map == Vector2i(52, -11), "and still two cells of the map, where it was (%s at %s)" % [bridge.screens, bridge.map])
	var shrine: Dictionary = w.catalog["spires/broken_shrine"]
	var town: Dictionary = w.catalog["spires/spires"]
	check(shrine.map.x + shrine.screens.x == bridge.map.x and bridge.map.x + bridge.screens.x == town.map.x and shrine.map.y == bridge.map.y and town.map.y == bridge.map.y,
		"between the Broken Shrine and Carillon, touching both")
	var cam := w.camera
	var seen := Rect2(cam.exact_position - cam.visible_size() * 0.5, cam.visible_size())
	check(w.room.pixel_rect().encloses(seen), "the frame shows nothing past the room (%s in %s)" % [seen, w.room.pixel_rect()])
	check(bridge.doors[1].edge == "left" and bridge.doors[2].edge == "right", "its doors are walked through still (%s, %s)" % [bridge.doors[1].edge, bridge.doors[2].edge])
	w.queue_free()
	await frames(1)
	var parts := FileAccess.get_file_as_string("res://levels/spires/fallen_bridge.room").split("---\n", false, 1)
	check(parts[0].contains("sign: 4, 23, THE BRIDGE OF CARILLON"), "the sign stands on the near pier still")
	var rows: Array[String] = []
	for line: String in parts[1].split("\n", false):
		rows.append(line)
	# What is played is the old room, row for row: the piers, the four spans, the footing.
	const PLAYED: Array[String] = [
		"#..........................................................#",
		"#..........................................................#",
		"#..........................................................#",
		"#..........................................................#",
		"#....................H.....................................#",
		"1........................................y.................2",
		"1..........................................................2",
		"1..........................................................2",
		"1.......................####...............................2",
		"#######......#####......####................###.....########",
		"#######......#####................####......###....o########",
		"#######...........................####.............o########",
		"#######............................................o########",
		"#######............................................o########",
		"#######............................................o########",
		"#######.......................t....................o########",
		"############################################################",
		"############################################################",
		"############################################################",
	]
	var same := rows.size() == 34
	for i in PLAYED.size():
		same = same and rows[15 + i] == PLAYED[i]
	check(same, "the piers, the spans, the footing and all three foes are the old room's, eleven rows down")
	# The sky: the west springer, the east stub, three stones afloat between them.
	var air := 0
	var ground := 0
	for y in range(1, 15):
		air += rows[y].substr(1, 58).count(".")
		ground += rows[y].substr(1, 58).count("#")
	check(air >= 560, "five hundred and sixty cells of the new rows or more are open storm (%d)" % air)
	check(ground <= 240, "and no more than three tenths of them are stone (%d of 812)" % ground)
	check(rows[0] == "#".repeat(60) and rows[14] == "##`" + ".".repeat(56) + "#", "the arch springs from the west wall four rows over the door")
	check(rows[3].substr(1, 22) == "#".repeat(22) and rows[4].substr(16, 10) == "`" + ".".repeat(9) and rows[1][24] == "`",
		"its crown runs three rows deep to column 22 and is broken off there")
	check(rows[11].substr(56, 4) == ".'##" and rows[8].substr(52, 2) == ".'" and rows[4].substr(48, 3) == "..#" and rows[2][49] == "#",
		"the east stub is shorter: seven columns of haunch and a sheer break")
	var stones := 0
	for cell: Array in [[26, 3, 4], [34, 4, 3], [42, 5, 3]]:
		var x: int = cell[0]
		var y: int = cell[1]
		var wide: int = cell[2]
		if rows[y].substr(x - 1, wide + 2) == "." + "#".repeat(wide) + "." and rows[y + 1].substr(x - 1, wide + 2) == "." + "#".repeat(wide) + "." \
				and rows[y - 1].substr(x, wide).count("#") == 0 and rows[y + 2].substr(x, wide).count("#") == 0:
			stones += 1
	check(stones == 3, "three stones of the lost arch float between them, each lower than the last (%d)" % stones)
	var open := true
	for y in range(8, 19):
		open = open and rows[y].substr(9, 43) == ".".repeat(43)
	check(open, "under the stones eleven rows of storm run open, forty-three columns wide")
	var room := Room.from_file("res://levels/spires/fallen_bridge.room")
	arena.add_child(room)
	var keel := room.get_node_or_null("StoneKeel") as StoneKeel
	var lefts: Array = keel.keels.map(func(k: Dictionary) -> int: return k.left) if keel != null else []
	check(26 in lefts and 34 in lefts and 42 in lefts and 13 in lefts and 44 in lefts, "and each floating stone, old and new, hangs on a keel (%s)" % [lefts])
	room.queue_free()
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	check(bible.contains("### 12.197") and bible.contains("`test_the_fallen_bridge_fills_the_view_and_keeps_its_map_cells`"), "the bible says so")


## Pass 773 (bible 12.198): the Broken Shrine was one old screen, a lit box in a wall of brick,
## and nothing in it was a shrine with its roof torn away. It is the whole view now, in its old
## map cell: the shrine stands on a stair between two lamps, what is left of the roof hangs
## from the west wall, three stones of it float over the stair, and the hidden chamber is at
## the east wall still. A save that rested here wakes on the stair.
func test_the_broken_shrine_fills_the_view_and_keeps_its_map_cell() -> void:
	var id := "spires/broken_shrine"
	var w := make_world({}, id)
	await frames(3)
	var here: Dictionary = w.catalog[id]
	check(here.size == Vector2i(60, 34), "the Broken Shrine is one view (%s)" % here.size)
	check(here.screens == Vector2i(1, 1) and here.map == Vector2i(51, -11), "and still one cell of the map, where it was (%s at %s)" % [here.screens, here.map])
	var steps: Dictionary = w.catalog["spires/sky_steps"]
	var bridge: Dictionary = w.catalog["spires/fallen_bridge"]
	check(steps.map.x + steps.screens.x == here.map.x and here.map.x + here.screens.x == bridge.map.x,
		"between the Sky Steps and the Fallen Bridge, touching both")
	var cam := w.camera
	var seen := Rect2(cam.exact_position - cam.visible_size() * 0.5, cam.visible_size())
	check(w.room.pixel_rect().encloses(seen), "the frame shows nothing past the room (%s in %s)" % [seen, w.room.pixel_rect()])
	check(here.doors[1].edge == "left" and here.doors[2].edge == "right", "its doors are walked through still (%s, %s)" % [here.doors[1].edge, here.doors[2].edge])
	# The shrine on the stair, three rows over the floor, where an old save's rest is moved to.
	var shrines := w.room.get_children().filter(func(c: Node) -> bool: return c is SaveShrine)
	var old_at := Vector2(20 * 16 + 8, 20 * 16)  # where the shrine stood in the old room
	var rest: Array = GameState.MOVED_RESTS.get(id, [0.0, Vector2.ZERO])
	var move: Vector2 = rest[1]
	check(move == Vector2(192, 128) and shrines.size() == 1 and (shrines[0] as SaveShrine).global_position == old_at + move,
		"the shrine stands where the old rest is moved to (%s)" % [shrines.map(func(c: Node2D) -> Vector2: return c.global_position)])
	var lamps := w.room.get_children().filter(func(c: Node) -> bool: return c is TownLamp)
	check(lamps.size() == 2 and (lamps[0] as Node2D).global_position.x < 24 * 16 and (lamps[1] as Node2D).global_position.x > 42 * 16,
		"a lamp burns either side of the stair (%d)" % lamps.size())
	var old := GameState.fresh()
	old.save_room = id
	old.save_pos = [old_at.x, old_at.y]
	var now: Dictionary = GameState.sanitize(JSON.parse_string(JSON.stringify(old)))
	var at := Vector2(float(now.save_pos[0]), float(now.save_pos[1]))
	check(at == old_at + Vector2(192, 128), "a save that rested in the old room rests on the stair (%s)" % at)
	var again: Dictionary = GameState.sanitize(JSON.parse_string(JSON.stringify(now)))
	check(again.save_pos == now.save_pos, "and a save moved once is not moved again")
	w.player.teleport(at)
	await frames(20)
	var body := w.player.body_rect().grow(-3.0)
	check(w.player.is_on_floor() and not w.room.is_solid_at(body.position) and not w.room.is_solid_at(body.end)
		and absf(w.player.global_position.y - 448.0) < 1.0, "an old save wakes standing on the stair's top (%s)" % w.player.global_position)
	for moved: Array in [["8,9", "8,20"], ["32,20", "52,31"], ["35,20", "55,31"], ["32,19", "52,31"], ["35,19", "55,31"]]:
		check(GameState.MOVED_PICKUPS.get("%s:%s" % [id, moved[0]], "") == "%s:%s" % [id, moved[1]], "a save that took the find at %s has taken it still" % moved[0])
	w.queue_free()
	await frames(1)
	var parts := FileAccess.get_file_as_string("res://levels/%s.room" % id).split("---\n", false, 1)
	check(parts[0].contains("sign: 36, 27, A shrine of the elves") and parts[0].contains("sign: 56, 23, The bridge to Carillon")
		and parts[0].contains("secret: 51, 28, 57, 31") and parts[0].contains("chest: 55, 31, 700"),
		"the two tablets, the hidden chamber and its chest's gold")
	var rows: Array[String] = []
	for line: String in parts[1].split("\n", false):
		rows.append(line)
	# What was played is here still: the planks, the fruit, the beetle, the ledge and the chamber.
	const PLAYED: Array[String] = [
		"#.......L..................................................2",
		"#.....-----................................................2",
		"#..........................................................2",
		"#..........................................................2",
		"#.....................................................######",
		"#............----.....................................######",
		"#.....................................................######",
		"1...............................S.................##########",
		"1........................./############\\..........%.......##",
		"1......................../##############\\.........%.......##",
		"1........t............../################\\........%.......##",
		"#################################################.%.(..$..##",
		"############################################################",
		"############################################################",
	]
	var same := rows.size() == 34
	for i in PLAYED.size():
		same = same and rows[20 + i] == PLAYED[i]
	check(same, "the planks, the Life Fruit, the beetle, the stair with its shrine, the east ledge and the old chamber")
	var air := 0
	var ground := 0
	for y in range(1, 20):
		air += rows[y].substr(1, 58).count(".")
		ground += rows[y].substr(1, 58).count("#")
	check(air >= 980, "nine hundred and eighty cells over the planks or more are open storm (%d)" % air)
	check(ground <= 110, "and no more than a tenth of them are stone (%d of 1102)" % ground)
	check(rows[0] == "#".repeat(60) and rows[1].substr(1, 23) == "#".repeat(22) + "." and rows[2].substr(1, 18) == "#".repeat(17) + "."
		and rows[3].substr(1, 12) == "#".repeat(11) + "." and rows[4].substr(0, 7) == "#####`." and rows[8].substr(0, 3) == "#`.",
		"the roof that is left hangs from the west wall, thinning to its break at column 22")
	check(rows[1].substr(49, 2) == ".'" and rows[4].substr(56, 4) == ".'##" and rows[5].substr(55, 5) == "....#",
		"the east stub is shorter: eight columns and four rows")
	var stones := 0
	for cell: Array in [[24, 2, 5], [31, 5, 5], [40, 3, 6]]:
		var x: int = cell[0]
		var y: int = cell[1]
		var wide: int = cell[2]
		if rows[y].substr(x - 1, wide + 2) == "." + "#".repeat(wide) + "." and rows[y + 1].substr(x - 1, wide + 2) == "." + "#".repeat(wide) + "." \
				and rows[y + 2].substr(x, wide).count("#") == 0:
			stones += 1
	check(stones == 3, "three stones of the roof float over the stair, the middle one fallen lowest (%d)" % stones)
	var open := true
	for y in range(9, 20):
		open = open and rows[y].substr(1, 58) == ".".repeat(58)
	check(open, "under them eleven rows of storm run open from wall to wall")
	var room := Room.from_file("res://levels/%s.room" % id)
	arena.add_child(room)
	var keel := room.get_node_or_null("StoneKeel") as StoneKeel
	var lefts: Array = keel.keels.map(func(k: Dictionary) -> int: return k.left) if keel != null else []
	check(24 in lefts and 31 in lefts and 40 in lefts, "and each floating stone hangs on a keel (%s)" % [lefts])
	room.queue_free()
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	check(bible.contains("### 12.198") and bible.contains("`test_the_broken_shrine_fills_the_view_and_keeps_its_map_cell`"), "the bible says so")


## Pass 774 (bible 12.199): the Spire Foot, the old lift-house, was one old screen, a lit
## box in a wall of brick. It is the whole view and keeps its map cell; what was played is
## eleven rows down (and, past the gate, twenty columns east), the spire is the east wall,
## and three stones climb toward it. An old save keeps its finds and its broken wall.
func test_the_spire_foot_fills_the_view_and_keeps_its_map_cell() -> void:
	var id := "spires/spire_foot"
	var w := make_world({}, id)
	await frames(3)
	var here: Dictionary = w.catalog[id]
	check(here.size == Vector2i(60, 34), "the Spire Foot is one view (%s)" % here.size)
	check(here.screens == Vector2i(1, 1) and here.map == Vector2i(56, -11), "and still one cell of the map, where it was (%s at %s)" % [here.screens, here.map])
	var cam := w.camera
	var seen := Rect2(cam.exact_position - cam.visible_size() * 0.5, cam.visible_size())
	check(w.room.pixel_rect().encloses(seen), "the frame shows nothing past the room (%s in %s)" % [seen, w.room.pixel_rect()])
	check(here.doors[1].edge == "left" and here.doors[2].edge == "right", "its doors are walked through still (%s, %s)" % [here.doors[1].edge, here.doors[2].edge])
	var gates := runner.get_tree().get_nodes_in_group("conduit_gate")
	var conduits := runner.get_tree().get_nodes_in_group("conductor")
	check(gates.size() == 4 and gates.all(func(g: Node2D) -> bool: return int(g.global_position.x / 16.0) == 53),
		"the gate is four tiles of the spire's face, at column 53 (%d)" % gates.size())
	check(conduits.size() == 1 and int((conduits[0] as Node2D).global_position.x / 16.0) == 46, "one conduit stands before it, at column 46")
	var lamps := w.room.get_children().filter(func(c: Node) -> bool: return c is TownLamp)
	check(lamps.size() == 2 and (lamps[0] as Node2D).global_position.x < 53 * 16 and (lamps[1] as Node2D).global_position.x > 54 * 16,
		"a lamp burns before the gate and another behind it (%d)" % lamps.size())
	# An old save: the shard, the scroll and the broken wall, each at its old cell.
	for moved: Array in [["5,19", "5,30"], ["16,19", "16,30"], ["8,16", "8,27"], ["8,17", "8,28"], ["8,18", "8,29"], ["8,19", "8,30"]]:
		check(GameState.MOVED_PICKUPS.get("%s:%s" % [id, moved[0]], "") == "%s:%s" % [id, moved[1]], "a save that took or broke %s has it still" % moved[0])
	check(GameState.GROWN_GATES.get(id + ":8,27", "") == id + ":8,28" and not GameState.GROWN_GATES.has(id + ":8,16"),
		"the wall's cell grown by pass 508 is named where it stands now")
	var old := GameState.fresh()
	old.collected = {id + ":8,17": true, id + ":8,18": true, id + ":8,19": true, id + ":5,19": true}  # a save from before pass 508
	var now: Dictionary = GameState.sanitize(JSON.parse_string(JSON.stringify(old)))
	var whole := true
	for cell: String in ["8,27", "8,28", "8,29", "8,30", "5,30"]:
		whole = whole and now.collected.has("%s:%s" % [id, cell])
	check(whole and now.collected.size() == 5, "a save that broke the old wall of three has broken all four cells, and took the shard (%s)" % [now.collected.keys()])
	w.queue_free()
	await frames(1)
	var parts := FileAccess.get_file_as_string("res://levels/%s.room" % id).split("---\n", false, 1)
	check(parts[0].contains("sign: 4, 24, THE SPIRES.") and parts[0].contains("sign: 50, 30, [conduits:spires/spire_foot]")
		and parts[0].contains("sign: 50, 30, The gate is cold."), "the two tablets, the gate's with both its lines")
	var rows: Array[String] = []
	for line: String in parts[1].split("\n", false):
		rows.append(line)
	# What was played is here still: the west door, the ledge, the wall and its shard, the plank
	# and the scroll, eleven rows down; the gate, its room and the east door, twenty columns east too.
	const WEST: Array[String] = [
		"1...............", "1...............", "1...............", "1...............",
		"#########.......", "#########.......",
		"####....C.......", "####....C.----..", "####....C.......", "####.*..C.......",
	]
	const EAST: Array[String] = ["k.....2", "k.....2", "k.....2", "k.....2"]
	var same := rows.size() == 34
	for i in WEST.size():
		same = same and rows[21 + i].substr(0, 16) == WEST[i]
	for i in EAST.size():
		same = same and rows[27 + i].substr(53, 7) == EAST[i]
	check(same and rows[30][16] == "h" and rows[20][21] == "H", "the door, the ledge, the cracked stone and its shard, the plank, the scroll, the hornet, the gate and its room")
	check(rows[30][30] == "]" and rows[30][46] == "c" and rows[30].substr(9, 44).count("#") == 0 and rows[31] == "#".repeat(60),
		"the floor from the ledge to the gate is 44 columns, with the sentinel and the conduit on it")
	# The spire: a face from the floor to the roof at column 53, flaring into the roof.
	var face := true
	for y in range(5, 27):
		face = face and rows[y].substr(52, 8) == ".#######" if y < 19 else face and rows[y].substr(52, 8) == ".#.....#"
	check(face and rows[18].substr(53, 7) == "#######", "the spire's face runs to the roof, and the room behind the gate is twelve rows under its mass")
	check(rows[1].substr(42, 3) == ".'#" and rows[2].substr(46, 3) == ".'#" and rows[3].substr(49, 3) == ".'#" and rows[4].substr(51, 3) == ".'#",
		"the spire flares into the roof in four steps")
	check(rows[0] == "#".repeat(60) and rows[1].substr(0, 22) == "#".repeat(20) + "`." and rows[2].substr(0, 15) == "#".repeat(13) + "`."
		and rows[3].substr(0, 9) == "#######`." and rows[7].substr(0, 3) == "#`." and rows[8].substr(0, 2) == "#.",
		"the west roof hangs over the door and thins to the wall at row 8")
	var stones := 0
	for cell: Array in [[23, 14, 6, 2], [32, 9, 7, 3], [43, 5, 4, 2]]:
		var x: int = cell[0]
		var y: int = cell[1]
		var wide: int = cell[2]
		var deep: int = cell[3]
		var whole_stone := rows[y - 1].substr(x, wide).count("#") == 0 and rows[y + deep].substr(x, wide).count("#") == 0
		for dy in deep:
			whole_stone = whole_stone and rows[y + dy].substr(x - 1, wide + 2) == "." + "#".repeat(wide) + "."
		if whole_stone:
			stones += 1
	check(stones == 3, "three stones climb east toward the spire, the middle one the largest (%d)" % stones)
	var air := 0
	for y in range(1, 21):
		air += rows[y].substr(1, 52).count(".")
	check(air >= 910, "over the door's sill seven eighths of the hall or more is open storm (%d of 1040)" % air)
	var room := Room.from_file("res://levels/%s.room" % id)
	arena.add_child(room)
	var keel := room.get_node_or_null("StoneKeel") as StoneKeel
	var lefts: Array = keel.keels.map(func(k: Dictionary) -> int: return k.left) if keel != null else []
	check(23 in lefts and 32 in lefts and 43 in lefts, "and each floating stone hangs on a keel (%s)" % [lefts])
	room.queue_free()
	# No one reaches the stones: with every ability the checker stands on the floor, the plank and the ledge only.
	var texts := {id: FileAccess.get_file_as_string("res://levels/%s.room" % id)}
	var reach := Reach.new(texts, {"glove": true, "boots": true, "stride": true, "delvers_pick": true, "thunder": true}, true)
	var spots: Dictionary = reach.reachable(Reach.key(id, 2, 24))
	var high := 99
	var east := false
	for k: String in spots:
		var u: Array = Reach.unkey(k)
		high = mini(high, int(u[2]))
		east = east or int(u[1]) > 53
	check(high == 24 and east, "with every ability the highest footing is the west ledge, and the gate's room is reached (row %d)" % high)
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	check(bible.contains("### 12.199") and bible.contains("`test_the_spire_foot_fills_the_view_and_keeps_its_map_cell`"), "the bible says so")


## Pass 775 (bible 12.200): the Bell Loft, the top of Hollin Tower, was one old screen under
## a flat roof, a lit box in brick. It is the whole view and keeps its map cell; what was
## played is eleven rows down, the roof is pitched, the bell lies under the beam it fell from,
## two more planks climb to that beam, and the floor has a bank. An old save keeps its chest.
func test_the_bell_loft_fills_the_view_and_keeps_its_map_cell() -> void:
	var id := "tower/bell_loft"
	var w := make_world({}, id)
	await frames(3)
	var here: Dictionary = w.catalog[id]
	check(here.size == Vector2i(60, 34), "the Bell Loft is one view (%s)" % here.size)
	check(here.screens == Vector2i(1, 1) and here.map == Vector2i(16, -7), "and still one cell of the map, where it was (%s at %s)" % [here.screens, here.map])
	var cam := w.camera
	var seen := Rect2(cam.exact_position - cam.visible_size() * 0.5, cam.visible_size())
	check(w.room.pixel_rect().encloses(seen), "the frame shows nothing past the room (%s in %s)" % [seen, w.room.pixel_rect()])
	check(here.doors.size() == 1 and here.doors[1].edge == "right", "its one door is walked through still (%s)" % here.doors[1].edge)
	check(GameState.MOVED_PICKUPS.get(id + ":3,19", "") == id + ":3,30", "a save that opened the chest has it open still")
	var old := GameState.fresh()
	old.collected = {id + ":3,19": true}
	var now: Dictionary = GameState.sanitize(JSON.parse_string(JSON.stringify(old)))
	check(now.collected.has(id + ":3,30") and now.collected.size() == 1, "an old save's chest is the chest at its new cell (%s)" % [now.collected.keys()])
	w.queue_free()
	await frames(1)
	var parts := FileAccess.get_file_as_string("res://levels/%s.room" % id).split("---\n", false, 1)
	check(parts[0].contains("sign: 46, 30, BELL LOFT.") and parts[0].contains("prop: 52, 30, fallen_bell") and parts[0].contains("secret: 2, 27, 8, 30"),
		"the tablet, the bell and the secret's cover, eleven rows down, the tablet six columns west of the bell as before")
	var rows: Array[String] = []
	for line: String in parts[1].split("\n", false):
		rows.append(line)
	# What was played is here still: the ledge, the secret and its chest, and the two planks.
	const WEST: Array[String] = ["#########.", "#########.", "##.....%%.", "##.....%%.", "##.....%%.", "##.$...%%."]
	var same := rows.size() == 34
	for i in WEST.size():
		same = same and rows[25 + i].substr(0, 10) == WEST[i]
	check(same and rows[27].substr(13, 8) == ".------." and rows[23].substr(19, 8) == ".------.", "the ledge, the secret, the chest and the two old planks")
	for y in range(27, 31):
		same = same and rows[y][59] == "1"
	check(same and rows[26][59] == "#" and rows[31] == "#".repeat(60), "the door is four cells of the east wall, on the floor")
	check(rows[19].substr(25, 8) == ".------." and rows[16].substr(31, 7) == ".-----.", "two more planks climb east, each within a jump of the last")
	# The bell beam: two rows of stone from column 38 to the east wall, sixteen rows over the floor.
	var beam := rows[12].substr(1, 58).count("#") == 0 and rows[15].substr(1, 58).count("#") == 0
	for y in [13, 14]:
		beam = beam and rows[y].substr(37, 23) == "." + "#".repeat(22) and rows[y].substr(1, 37).count("#") == 0
	check(beam, "the bell beam runs from column 38 to the east wall, open under and over")
	check(rows[15][44] == "B" and rows[30][30] == "I", "the Gear Bat roosts under the beam and the Iron Dwarf walks the floor")
	check(rows[29].substr(32, 12) == "./########\\." and rows[30].substr(31, 14) == "./##########\\.",
		"a bank two tiles high rises on the floor between the dwarf and the tablet")
	# The roof is pitched: it steps down from a ridge eighteen columns wide to the walls at row 7.
	var pitch := rows[0] == "#".repeat(60)
	for step: Array in [[1, 20], [2, 13], [3, 7], [4, 4], [5, 2], [6, 1]]:
		var y: int = step[0]
		var k: int = step[1]
		pitch = pitch and rows[y] == "#".repeat(k) + "`" + ".".repeat(58 - 2 * k) + "'" + "#".repeat(k)
	check(pitch and rows[7] == "#" + ".".repeat(58) + "#", "the roof is pitched, six steps a side from the ridge to the walls")
	var air := 0
	for y in range(1, 25):
		air += rows[y].substr(1, 58).count(".")
	check(air >= 1200, "over the ledge six sevenths of the loft or more is open (%d of 1392)" % air)
	# With the Delver's Pick alone (what the road here asks) the chest is touched and the beam is stood on.
	var texts := {id: FileAccess.get_file_as_string("res://levels/%s.room" % id)}
	var reach := Reach.new(texts, {"delvers_pick": true}, true)
	var spots: Dictionary = reach.reachable(Reach.key(id, 58, 30))
	var high := 99
	var west := 99
	for k: String in spots:
		var u: Array = Reach.unkey(k)
		high = mini(high, int(u[2]))
		west = mini(west, int(u[1]))
	check(high == 12 and west <= 3, "from the door the chest is reached, and the highest footing is the beam's top (row %d, column %d)" % [high, west])
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	check(bible.contains("### 12.200") and bible.contains("`test_the_bell_loft_fills_the_view_and_keeps_its_map_cell`"), "the bible says so")


## Pass 776 (bible 12.201): the Crown Lookout, west of the Bell Loft, was one old screen under
## a flat roof, a lit box in brick. It is the whole view and keeps its map cell; what was
## played is eleven rows down with no column moved, the roof matches the Bell Loft's next
## door, and the floor opens further east of the chest. An old save keeps its shrine, its
## chest and its two shards.
func test_the_crown_lookout_fills_the_view_and_keeps_its_map_cell() -> void:
	var id := "tower/crown_lookout"
	var w := make_world({}, id)
	await frames(3)
	var here: Dictionary = w.catalog[id]
	check(here.size == Vector2i(60, 34), "the Crown Lookout is one view (%s)" % here.size)
	check(here.screens == Vector2i(1, 1) and here.map == Vector2i(17, -7), "and still one cell of the map, where it was (%s at %s)" % [here.screens, here.map])
	var cam := w.camera
	var seen := Rect2(cam.exact_position - cam.visible_size() * 0.5, cam.visible_size())
	check(w.room.pixel_rect().encloses(seen), "the frame shows nothing past the room (%s in %s)" % [seen, w.room.pixel_rect()])
	check(here.doors[1].edge == "left" and here.doors[2].edge == "bottom", "the west door and the floor shaft are walked and dropped through still (%s, %s)" % [here.doors[1].edge, here.doors[2].edge])
	# The shrine on the floor, where an old save's rest is moved to.
	var shrines := w.room.get_children().filter(func(c: Node) -> bool: return c is SaveShrine)
	var old_at := Vector2(12 * 16 + 8, 20 * 16)  # where the shrine stood in the old room
	var move: Vector2 = GameState.MOVED_RESTS[id][1]
	check(move == Vector2(0, 176) and shrines.size() == 1 and (shrines[0] as SaveShrine).global_position == old_at + move,
		"the shrine stands where the old rest is moved to (%s)" % [shrines.map(func(c: Node2D) -> Vector2: return c.global_position)])
	var old := GameState.fresh()
	old.save_room = id
	old.save_pos = [old_at.x, old_at.y]
	var now: Dictionary = GameState.sanitize(JSON.parse_string(JSON.stringify(old)))
	var at := Vector2(float(now.save_pos[0]), float(now.save_pos[1]))
	check(at == old_at + move, "a save that rested in the old room rests on the new floor (%s)" % at)
	var again: Dictionary = GameState.sanitize(JSON.parse_string(JSON.stringify(now)))
	check(again.save_pos == now.save_pos, "and a save moved once is not moved again")
	# The chest and the two shards: an old save's taken state follows them to their new cells.
	for moved: Array in [["34,19", "34,30"], ["37,4", "37,15"], ["35,7", "35,18"]]:
		check(GameState.MOVED_PICKUPS.get("%s:%s" % [id, moved[0]], "") == "%s:%s" % [id, moved[1]], "a save that took %s has it still" % moved[0])
	old = GameState.fresh()
	old.collected = {id + ":34,19": true, id + ":37,4": true, id + ":35,7": true}
	now = GameState.sanitize(JSON.parse_string(JSON.stringify(old)))
	var whole := true
	for cell: String in ["34,30", "37,15", "35,18"]:
		whole = whole and now.collected.has("%s:%s" % [id, cell])
	check(whole and now.collected.size() == 3, "an old save's chest and shards are at their new cells (%s)" % [now.collected.keys()])
	w.queue_free()
	await frames(1)
	var parts := FileAccess.get_file_as_string("res://levels/%s.room" % id).split("---\n", false, 1)
	check(parts[0].contains("sign: 20, 30, From the crown of the tower:") and parts[0].contains("chest_gold: 250"),
		"the tablet, eleven rows down, and the chest's gold unchanged")
	var rows: Array[String] = []
	for line: String in parts[1].split("\n", false):
		rows.append(line)
	check(rows.size() == 34, "the room is 34 rows (%d)" % rows.size())
	check(rows[15][14] == "B" and rows[15][26] == "B" and rows[15][37] == "(", "the two Gear Bats and the Stillglass Shard are where they were, eleven rows down")
	check(rows[18][35] == "F", "the Potion Shard is where it was, eleven rows down")
	check(rows[19].substr(33, 5) == "-----" and rows[23].substr(29, 5) == "-----" and rows[27].substr(24, 5) == "-----",
		"the three planks climb where they did, eleven rows down")
	var doorway := true
	for y in range(27, 31):
		doorway = doorway and rows[y][0] == "1"
	check(doorway and rows[26][0] == "#", "the west door is four cells tall, on the floor")
	check(rows[30][12] == "S" and rows[30][34] == "$", "the shrine and the chest are on the floor where they were, eleven rows down")
	check(rows[30].substr(35, 24) == ".".repeat(24), "the floor runs on east of the chest to the wall, 24 columns where it was 4")
	var shaft := true
	for y in [31, 32, 33]:
		shaft = shaft and rows[y].substr(5, 3) == "222"
	check(shaft, "the floor shaft to the Rafters is the same three columns, at the room's bottom edge")
	# The roof matches the Bell Loft's, next door: six steps a side from an 18-wide ridge to the walls at row 7.
	var pitch := rows[0] == "#".repeat(60)
	for step: Array in [[1, 20], [2, 13], [3, 7], [4, 4], [5, 2], [6, 1]]:
		var y: int = step[0]
		var k: int = step[1]
		pitch = pitch and rows[y] == "#".repeat(k) + "`" + ".".repeat(58 - 2 * k) + "'" + "#".repeat(k)
	check(pitch and rows[7] == "#" + ".".repeat(58) + "#", "the roof is pitched, six steps a side from the ridge to the walls, as the Bell Loft's")
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	check(bible.contains("### 12.201") and bible.contains("`test_the_crown_lookout_fills_the_view_and_keeps_its_map_cell`"), "the bible says so")

func test_the_ore_vault_fills_the_view_and_keeps_its_map_cell() -> void:
	var id := "tower/ore_vault"
	var w := make_world({}, id)
	await frames(3)
	var here: Dictionary = w.catalog[id]
	check(here.size == Vector2i(60, 34), "the Ore Vault is one view (%s)" % here.size)
	check(here.screens == Vector2i(1, 1) and here.map == Vector2i(13, -2), "and still one cell of the map, where it was (%s at %s)" % [here.screens, here.map])
	var cam := w.camera
	var seen := Rect2(cam.exact_position - cam.visible_size() * 0.5, cam.visible_size())
	check(w.room.pixel_rect().encloses(seen), "the frame shows nothing past the room (%s in %s)" % [seen, w.room.pixel_rect()])
	check(here.doors[1].edge == "right", "the door is still walked through on the east wall (%s)" % here.doors[1].edge)
	# The two chests, the Mana Dew, and each cell of the cracked stone and its seal: an old
	# save's taken or broken state follows them to their new cells, eleven rows down.
	for moved: Array in [["8,20", "8,31"], ["15,20", "15,31"], ["20,20", "20,31"], ["10,16", "10,27"], ["11,16", "11,27"], ["12,16", "12,27"], ["19,17", "19,28"], ["19,18", "19,29"], ["19,19", "19,30"], ["19,20", "19,31"]]:
		check(GameState.MOVED_PICKUPS.get("%s:%s" % [id, moved[0]], "") == "%s:%s" % [id, moved[1]], "a save that took or broke %s has it still" % moved[0])
	var old := GameState.fresh()
	old.collected = {id + ":8,20": true, id + ":15,20": true, id + ":20,20": true, id + ":10,16": true, id + ":11,16": true, id + ":12,16": true, id + ":19,17": true, id + ":19,18": true, id + ":19,19": true, id + ":19,20": true}
	var now: Dictionary = GameState.sanitize(JSON.parse_string(JSON.stringify(old)))
	var whole := true
	for cell: String in ["8,31", "15,31", "20,31", "10,27", "11,27", "12,27", "19,28", "19,29", "19,30", "19,31"]:
		whole = whole and now.collected.has("%s:%s" % [id, cell])
	check(whole and now.collected.size() == 10, "an old save's chests, Mana Dew, cracked stone and seal are at their new cells (%s)" % [now.collected.keys()])
	# The grown gate (pass 508) followed the seal's cells down eleven rows too.
	check(GameState.GROWN_GATES.get("%s:19,28" % id, "") == "%s:19,29" % id, "the grown seal cell still knows the cell it grew from")
	w.queue_free()
	await frames(1)
	var parts := FileAccess.get_file_as_string("res://levels/%s.room" % id).split("---\n", false, 1)
	check(parts[0].contains("sign: 33, 26, The ore vault of Kettleforge.") and parts[0].contains("chest_gold: 260"),
		"the tablet, eleven rows down, and the chest's gold unchanged")
	var rows: Array[String] = []
	for line: String in parts[1].split("\n", false):
		rows.append(line)
	check(rows.size() == 34, "the room is 34 rows (%d)" % rows.size())
	check(rows[23].substr(20, 5) == "-----" and rows[23][59] == "1", "the one-way platform and the door are where they were, eleven rows down")
	check(rows[26][28] == "I" and rows[26][59] == "1", "the Iron Dwarf is where it was, eleven rows down")
	var doorway := true
	for y in range(23, 27):
		doorway = doorway and rows[y][59] == "1"
	check(doorway, "the door is four cells tall, on the east wall")
	check(rows[27].substr(10, 3) == "CCC", "the cracked stone is where it was, eleven rows down")
	var seal := true
	for y in range(28, 32):
		seal = seal and rows[y][19] == "["
	check(seal, "the cracked stone seal is where it was, eleven rows down")
	check(rows[31][8] == "$" and rows[31][15] == "W" and rows[31][20] == "$", "the two chests and the Mana Dew are where they were, eleven rows down")
	# The roof is one shallow vault, the gates' (12.192): a diagonal of eight haunches at each
	# wall, from row 9 down to a crown at row 2 that runs 42 columns.
	var vault := rows[0] == "#".repeat(60) and rows[1] == "#".repeat(60)
	for step: Array in [[2, 8], [3, 7], [4, 6], [5, 5], [6, 4], [7, 3], [8, 2], [9, 1]]:
		var y: int = step[0]
		var k: int = step[1]
		vault = vault and rows[y] == "#".repeat(k) + "`" + ".".repeat(58 - 2 * k) + "'" + "#".repeat(k)
	check(vault, "the roof is one shallow vault, eight haunches a side from a 42-wide crown to the walls at row 9")
	var bible2 := FileAccess.get_file_as_string("res://docs/design-bible.md")
	check(bible2.contains("### 12.202") and bible2.contains("`test_the_ore_vault_fills_the_view_and_keeps_its_map_cell`"), "the bible says so")
