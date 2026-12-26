extends TestSuite
## The workbench's fight pictures show the hero playing (pass 754, design bible 12.0): the
## capture puts his answer to a tell on his own input (`--act`), and takes its options from
## the defaults, not from this PC's settings file.

const Shot := preload("res://workbench/capture/shot.gd")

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


func _hero() -> Player:
	var p := make_player(make_room(ARENA), Vector2i(10, 6))
	await frames(6)
	return p


func test_a_guard_is_raised_and_held() -> void:
	var p: Player = await _hero()
	check(p.has_shield and not p.is_blocking, "a hero with a shield starts with it down")
	Shot.act(p.input, PackedStringArray(["guard"]), true)
	await frames(2)
	check(p.is_blocking, "the guard is up two frames after the press")
	for i in 20:
		Shot.act(p.input, PackedStringArray(["guard"]), false)
		await frames(1)
	check(p.is_blocking, "and it is still up twenty frames on, with no second press")
	p.has_shield = false
	await frames(2)
	check(not p.is_blocking, "a hero with no shield raises none (so a guard picture wears one)")


func test_a_dash_goes_the_way_he_leans() -> void:
	var p: Player = await _hero()
	var from := p.global_position.x
	Shot.act(p.input, PackedStringArray(["dash", "left"]), true)
	await frames(1)
	var dashed := false
	for i in 5:
		Shot.act(p.input, PackedStringArray(["dash", "left"]), false)
		await frames(1)
		dashed = dashed or p.is_dashing
	check(dashed, "the dash is under way within five frames of the press")
	check(p.facing == -1 and p.global_position.x < from - 12.0, "and it carries him left (%.1f px)" % (p.global_position.x - from))


func test_a_jump_leaves_the_floor() -> void:
	var p: Player = await _hero()
	var floor_y := p.global_position.y
	Shot.act(p.input, PackedStringArray(["jump"]), true)
	for i in 10:
		await frames(1)
		Shot.act(p.input, PackedStringArray(["jump"]), false)
	check(not p.is_on_floor() and p.global_position.y < floor_y - 16.0, "ten frames on he is in the air (%.1f px up)" % (floor_y - p.global_position.y))


func test_an_attack_swings_once() -> void:
	var p: Player = await _hero()
	Shot.act(p.input, PackedStringArray(["attack"]), true)
	await frames(1)
	check(p.is_attacking and p.combo_index == 1, "the blade is swung on the press")
	for i in 4:
		Shot.act(p.input, PackedStringArray(["attack"]), false)
		await frames(1)
	check(p.combo_index == 1, "and holding the button swings no second cut (combo %d)" % p.combo_index)


func test_the_press_is_made_once() -> void:
	var input := PlayerInput.new()
	Shot.act(input, PackedStringArray(["jump", "right"]), false)
	check(input.scripted and input.jump_held and not input.jump_pressed, "without `press` the button is held and not pressed")
	check(input.move_x == 1, "and he leans the way the word says")
	for kind: String in Shot.ACTS:
		var i := PlayerInput.new()
		Shot.act(i, PackedStringArray([kind]), true)
		check(i.jump_pressed or i.dash_pressed or i.block_pressed or i.attack_pressed, "%s presses a button" % kind)


## Every guardian's moment has the hero doing something, bar the one the fight holds him
## still for; a guard wears the shield it needs; and the pictures ignore this PC's options.
func test_every_guardian_picture_has_the_hero_playing() -> void:
	var py := FileAccess.get_file_as_string("res://workbench/capture/capture_all.py")
	var from := py.find("GUARDIAN_MOMENTS = [")
	var block := py.substr(from, py.find("\n]", from) - from)
	var rows := 0
	for line: String in block.split("\n"):
		if not line.begins_with("    ('"):
			continue
		rows += 1
		var id := line.get_slice("'", 1)
		if id == "likeness-rise-tell":
			check(not line.contains("--act="), "the Likeness's cut from behind keeps the hero held still (pass 750)")
			continue
		check(line.contains("--act=") or line.contains("--shot-attack="), "%s has the hero answer the tell" % id)
		if line.contains("--act=guard"):
			check(line.contains("--wear=") and line.contains("_shield"), "%s wears a shield to guard with" % id)
		if line.contains("--act="):
			check(Shot.ACTS.has(line.get_slice("--act=", 1).get_slice("'", 0).get_slice(",", 0)), "%s names an action the capture knows" % id)
	check(rows >= 18, "all the guardians' moments were read (%d)" % rows)
	var gd := FileAccess.get_file_as_string("res://workbench/capture/shot.gd")
	var points := gd.find("Settings.path = CAPTURE_SETTINGS")
	check(points >= 0 and points < gd.find("main.tscn\").instantiate()"), "the capture points Settings away from the PC's file before the game loads them")
	check(not FileAccess.file_exists(Shot.CAPTURE_SETTINGS), "and the file it points at does not exist, so every option is its default")


## Pass 782: the catalogue drew the Haar Wyrm's cistern behind everything it captured
## after him. Each thing stands on a stage of its own, which goes with all it built.
func test_a_guardian_leaves_nothing_on_the_captures_stage() -> void:
	var things: GDScript = load("res://workbench/capture/things.gd")
	var view := Node2D.new()
	arena.add_child(view)
	var stage: Node2D = things.stage(view, HaarWyrm.new(), true)
	await frames(2)
	check(stage.find_children("*", "HydraCistern", true, false).size() == 1, "the Haar Wyrm builds his cistern on his stage")
	check(view.get_child_count() == 1, "and nothing beside it (%d)" % view.get_child_count())
	stage.queue_free()
	var pickup := ItemPickup.new()
	pickup.kind = "boots"
	things.stage(view, pickup, false)
	await frames(2)
	check(view.get_child_count() == 1 and view.get_child(0).is_ancestor_of(pickup), "the next thing has the stage to itself")
	view.queue_free()
	await frames(2)


## Pass 798: the stage turned the Gloamweaver after her lanterns were hung, so her
## catalogue picture had one across her face.
func test_the_captures_stage_hangs_her_lanterns_the_way_she_faces() -> void:
	var things: GDScript = load("res://workbench/capture/things.gd")
	var view := Node2D.new()
	arena.add_child(view)
	var widow := Gloamweaver.new()
	things.stage(view, widow, true)
	await frames(2)
	check(widow.facing == 1, "she faces east on the stage")
	for i in widow.lanterns.size():
		var spot: Vector2 = Gloamweaver.LANTERN_SPOTS[i]
		var off := widow.lanterns[i].global_position.x - widow.global_position.x
		check(absf(off - spot.x) < 2.0, "lantern %d hangs on the side she faces (%.0f, want %.0f)" % [i, off, spot.x])
	view.queue_free()
	await frames(2)
