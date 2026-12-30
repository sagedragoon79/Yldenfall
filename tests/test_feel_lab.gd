extends TestSuite
## The feel lab (Sean, 2026-12-01): a second movement tuning to play beside the
## game's own (F8, `--feel=lab`), and three linking moves shown over the run.
## Nothing here changes the game's numbers: design bible section 6 still holds.

const FLAT := [
	"##############################",
	"#............................#",
	"#............................#",
	"#............................#",
	"#............................#",
	"#............................#",
	"#............................#",
	"#............................#",
	"#............................#",
	"#............................#",
	"#............................#",
	"#............................#",
	"##############################",
]


## A hero with the linking moves, the put-away sword and the wall rules switched off,
## to show each switch still does what it says.
func _plain(room: Room, cell: Vector2i, abilities := {}) -> Player:
	var p := make_player(room, cell, abilities)
	var t := MovementTuning.new()
	t.turn_time = 0.0
	t.skid_time = 0.0
	t.land_time = 0.0
	t.sheathe_time = 0.0
	t.wall_cling_time = 0.0
	t.wall_jump_once = false
	p.tuning = t
	return p


func _lab(room: Room) -> Player:
	var p := make_player(room, Vector2i(6, 11))
	p.tuning = MovementTuning.feel_lab()
	return p


## The apex of a ground jump, in px above the floor, with Jump held `hold` frames.
func _jump_apex(p: Player, hold: int) -> float:
	await frames(6)
	var floor_y := p.global_position.y
	var top := floor_y
	p.input.jump_pressed = true
	p.input.jump_held = true
	for i in 90:
		if i == 1:
			p.input.jump_pressed = false
		if i >= hold:
			p.input.jump_held = false
		await frames(1)
		top = minf(top, p.global_position.y)
		if i > 3 and p.is_on_floor():
			break
	return floor_y - top


func test_feel_lab_leaves_the_games_numbers_alone() -> void:
	var game := MovementTuning.new()
	check(game.air_sharpness > 0.0 and game.turn_time > 0.0 and game.skid_time > 0.0 and game.land_time > 0.0,
		"since 2026-12-10 the lab's setting is the game's own")
	var lab := MovementTuning.feel_lab()
	check(lab.run_speed == game.run_speed, "the lab runs at the game's pace")


func test_feel_lab_ground_answers_at_once() -> void:
	var room := make_room(FLAT)
	var p := _lab(room)
	await frames(6)
	p.input.move_x = 1
	await frames(1)
	check_near(p.velocity.x, p.tuning.run_speed, 0.5, "one frame of Right is a full run")
	p.input.move_x = -1
	await frames(1)
	check_near(p.velocity.x, -p.tuning.run_speed, 0.5, "one frame of Left is a full run the other way")
	p.input.move_x = 0
	await frames(1)
	check_near(p.velocity.x, 0.0, 0.5, "and letting go stops him")


func test_feel_lab_a_held_jump_floats_as_high_as_the_games() -> void:
	var room := make_room(FLAT)
	var game_apex := 72.0
	var p := _lab(room)
	var held: float = await _jump_apex(p, 90)
	await frames(4)
	var tap: float = await _jump_apex(p, 1)
	check(held >= 64.0 + 3.0, "held, the jump clears four tiles with room to spare (%.1f)" % held)
	check(held <= game_apex + 8.0, "nor much higher, so rooms keep their shape (%.1f)" % held)
	check(tap < held * 0.72, "a tap is a short hop (%.1f of %.1f)" % [tap, held])


func test_feel_lab_a_fall_is_slower_than_the_rise() -> void:
	var room := make_room(FLAT)
	var p := _lab(room)
	await frames(6)
	p.input.jump_pressed = true
	p.input.jump_held = true
	var up := 0
	var down := 0
	for i in 120:
		if i == 1:
			p.input.jump_pressed = false
		await frames(1)
		if i > 3 and p.is_on_floor():
			break
		if p.velocity.y < 0.0:
			up += 1
		else:
			down += 1
	check(down >= up, "a held jump falls for as long as it rose, or longer (%d up, %d down)" % [up, down])
	check(up + down <= 66, "and is back down in about a second (%d frames)" % (up + down))


func test_feel_lab_links_a_turn_a_stop_and_a_landing() -> void:
	var room := make_room(FLAT)
	var p := _lab(room)
	await frames(6)
	p.input.move_x = 1
	await frames(10)
	p.input.move_x = -1
	await frames(2)
	check(p.link == "turn", "reversing at a run plays the turn (%s)" % p.link)
	check(p.velocity.x < 0.0 and p.facing == -1, "while he already runs the new way")
	check(PlayerVisual.look_dir(p) == 1, "still looking the way he ran, at first")
	check(PlayerVisual.link_frame(p, "run") == ["skid", 1], "shown as the lean back on his heels")
	await frames(6)
	check(PlayerVisual.look_dir(p) == -1, "then he looks where he runs")
	check(PlayerVisual.link_frame(p, "run") == ["land", 2], "pushing off low")
	await frames(8)
	check(p.link == "", "and the turn ends by itself")
	p.input.move_x = 0
	await frames(2)
	check(p.link == "skid", "letting go at a run braces to a stop (%s)" % p.link)
	var braked: Array = PlayerVisual.link_frame(p, "idle")
	await frames(6)
	var eased: Array = PlayerVisual.link_frame(p, "idle")
	check(braked[0] == "skid" and eased[0] == "skid" and eased[1] > braked[1], "a clip that plays, not one held picture (%s, %s)" % [braked, eased])
	p.input.move_x = 1
	await frames(1)
	check(p.link != "skid", "which moving again ends at once")
	p.input.move_x = 0
	await frames(14)
	p.input.jump_pressed = true
	p.input.jump_held = true
	await frames(1)
	p.input.jump_pressed = false
	for i in 120:
		await frames(1)
		if i > 3 and p.is_on_floor():
			break
	check(p.link == "land", "a jump lands in a bend of the knees (%s)" % p.link)
	check(PlayerVisual.link_frame(p, "idle")[0] == "land", "shown as the landing's own clip")
	check(PlayerVisual.link_frame(p, "run").is_empty(), "but a run lands straight into the stride")
	check(PlayerVisual.link_frame(p, "attack_side").is_empty(), "and never over a swing")
	await frames(16)
	check(p.link == "", "which is over in a moment")


func test_feel_lab_the_game_plays_no_linking_moves() -> void:
	var room := make_room(FLAT)
	var p := _plain(room, Vector2i(6, 11))
	await frames(6)
	p.input.move_x = 1
	await frames(12)
	p.input.move_x = -1
	await frames(3)
	check(p.link == "", "with the link times at 0 a reversal links nothing")


func test_feel_lab_the_sword_is_put_away_outside_a_fight() -> void:
	var room := make_room(FLAT)
	var p := _lab(room)
	await frames(6)
	check(not p.visual.sword_out(), "standing, his hands are empty")
	p.input.move_x = 1
	await frames(10)
	check(not p.visual.sword_out(), "and running")
	p.input.move_x = 0
	p.input.attack_pressed = true
	await frames(1)
	p.input.attack_pressed = false
	await frames(2)
	check(p.is_attacking and p.visual.sword_out(), "a swing has it in his fist")
	await frames(60)
	check(not p.is_attacking and p.visual.sword_out(), "and it stays out a moment after")
	await frames(int(p.tuning.sheathe_time * 60.0))
	check(not p.visual.sword_out(), "then it is put away")
	var game := _plain(room, Vector2i(12, 11))
	await frames(6)
	check(game.visual.sword_out(), "with sheathe_time at 0 it is always out")


## A shaft four tiles wide on the left, for wall to wall jumps.
const SHAFT := [
	"##############################",
	"#....#.......................#",
	"#....#.......................#",
	"#....#.......................#",
	"#....#.......................#",
	"#....#.......................#",
	"#....#.......................#",
	"#....#.......................#",
	"#....#.......................#",
	"#....#.......................#",
	"#....#.......................#",
	"#....#.......................#",
	"#....#.......................#",
	"#....#.......................#",
	"#....#.......................#",
	"#....#.......................#",
	"#....#.......................#",
	"#....#.......................#",
	"#....#.......................#",
	"#............................#",
	"#............................#",
	"#............................#",
	"##############################",
]


## Jumps beside the left wall and holds Left until he has caught it. Returns the
## frames the catch held him still.
func _catch_left_wall(p: Player) -> int:
	await frames(6)
	p.input.move_x = -1
	p.input.jump_pressed = true
	p.input.jump_held = true
	await frames(1)
	p.input.jump_pressed = false
	var held := 0
	for i in 120:
		await frames(1)
		if p.is_wall_sliding and p.wall_cling_timer > 0.0:
			held += 1
		elif p.is_wall_sliding:
			break
	p.input.jump_held = false
	return held


func _press_jump(p: Player) -> void:
	p.input.jump_pressed = true
	p.input.jump_held = true
	await frames(1)
	p.input.jump_pressed = false


func test_feel_lab_a_caught_wall_holds_before_the_slide() -> void:
	var room := make_room(FLAT)
	var p := make_player(room, Vector2i(1, 11), {"boots": true, "glove": true})
	p.tuning = MovementTuning.feel_lab()
	await frames(6)
	p.input.move_x = -1
	p.input.jump_pressed = true
	p.input.jump_held = true
	await frames(1)
	p.input.jump_pressed = false
	var held := 0
	var hold_y := 0.0
	var drift := 0.0
	for i in 120:
		await frames(1)
		if p.wall_cling_timer > 0.0:
			if held == 0:
				hold_y = p.global_position.y
			held += 1
			drift = maxf(drift, absf(p.global_position.y - hold_y))
		elif held > 0:
			break
	var want := int(round(p.tuning.wall_cling_time * 60.0))
	check(absi(held - want) <= 1, "the wall holds him %d frames before the slide (%d)" % [want, held])
	check(drift < 0.5, "and he doesn't slip in the hold (%.2f px)" % drift)
	await frames(6)
	check(p.is_wall_sliding and p.velocity.y > 20.0, "then he slides")
	var game := _plain(room, Vector2i(1, 11), {"boots": true, "glove": true})
	check(await _catch_left_wall(game) == 0, "with wall_cling_time at 0 the slide starts at once")


func test_feel_lab_one_wall_is_not_a_ladder() -> void:
	var room := make_room(FLAT)
	var p := make_player(room, Vector2i(1, 11), {"boots": false, "glove": true})
	p.tuning = MovementTuning.feel_lab()
	var kinds := []
	p.jumped.connect(func(kind: String) -> void: kinds.append(kind))
	await _catch_left_wall(p)
	var first_y := p.global_position.y
	await _press_jump(p)
	check(kinds == ["ground", "wall"], "the wall gives a jump (%s)" % [kinds])
	check_near(p.velocity.x, p.tuning.wall_jump_x, 0.5, "that throws him clear at full speed with Left still held")
	# Left stays held: he comes back to the same wall and asks again, over and over.
	var top := first_y
	var back := false
	for i in 240:
		await frames(1)
		top = minf(top, p.global_position.y)
		if p.wall_dir == -1 and i > 12:
			back = true
			if i % 6 == 0:
				await _press_jump(p)
		if p.is_on_floor():
			break
	check(back, "he comes back to the wall")
	check(kinds == ["ground", "wall"], "and it gives no second jump (%s)" % [kinds])
	check(p.is_on_floor(), "so he ends on the floor")
	# With the Boots, the spent wall gives no double jump back either.
	var b := make_player(room, Vector2i(1, 11), {"boots": true, "glove": true})
	b.tuning = MovementTuning.feel_lab()
	await _catch_left_wall(b)
	await _press_jump(b)
	var spent := false
	for i in 120:
		await frames(1)
		if b.wall_dir == -1 and i > 12 and not b.is_on_floor():
			# At the wall again, Jump is the double jump: the wall has none to give.
			await _press_jump(b)
			await frames(3)
			spent = b.wall_dir == -1 and not b.has_double_jump
			break
	check(spent, "back at the wall he left, Jump is his double jump, and the wall doesn't give it back")
	# On the game's own numbers the wall still climbs.
	var game := _plain(room, Vector2i(1, 11), {"boots": false, "glove": true})
	var gk := []
	game.jumped.connect(func(kind: String) -> void: gk.append(kind))
	await _catch_left_wall(game)
	await _press_jump(game)
	for i in 120:
		await frames(1)
		if game.wall_dir == -1 and i > 12:
			await _press_jump(game)
			break
	check(gk.count("wall") == 2, "with wall_jump_once off the wall gives a second jump (%s)" % [gk])


func test_feel_lab_two_walls_still_climb() -> void:
	var room := make_room(SHAFT)
	var p := make_player(room, Vector2i(1, 21), {"boots": false, "glove": true})
	p.tuning = MovementTuning.feel_lab()
	var kinds := []
	p.jumped.connect(func(kind: String) -> void: kinds.append(kind))
	await _catch_left_wall(p)
	var start_y := p.global_position.y
	var top := start_y
	# Jump from each wall as he meets it, holding toward the far one.
	for i in 400:
		if p.wall_dir != 0 and not p.is_on_floor() and not p.wall_spent(p.wall_dir):
			var side := p.wall_dir
			await _press_jump(p)
			p.input.move_x = -side
		await frames(1)
		top = minf(top, p.global_position.y)
		if kinds.count("wall") >= 4:
			break
	for i in 40:
		await frames(1)
		top = minf(top, p.global_position.y)
	check(kinds.count("wall") >= 4, "wall to wall, each gives its jump (%s)" % [kinds])
	check(start_y - top > 96.0, "and he climbs the shaft (%.0f px)" % (start_y - top))


func test_feel_lab_the_sword_travels_to_his_back_and_out() -> void:
	var room := make_room(FLAT)
	var p := _lab(room)
	await frames(30)
	check_near(p.visual.sheath, 1.0, 0.001, "standing, the sword is on his back")
	var rest: Array = p.visual.sword_place()
	check(not rest.is_empty() and rest[2], "drawn behind him")
	p.input.attack_pressed = true
	await frames(1)
	p.input.attack_pressed = false
	await frames(2)
	check(p.is_attacking and p.visual.sheath < 1.0, "a swing starts the draw at once")
	await frames(int(p.tuning.draw_time * 60.0) + 2)
	check_near(p.visual.sheath, 0.0, 0.001, "and it is in his fist within the draw")
	var held: Array = p.visual.sword_place()
	check(not held[2], "in front of him")
	for i in 400:
		await frames(1)
		if p.visual.sheath > 0.3:
			break
	var k: float = p.visual.sheath
	check(k > 0.0 and k < 1.0, "after the fight it travels to his back (%.2f)" % k)
	var mid: Array = p.visual.sword_place()
	check(mid[0].distance_to(rest[0]) > 1.0 and mid[0].distance_to(held[0]) > 1.0, "between his fist and his back")
	await frames(int(p.tuning.sheathe_move * 60.0) + 2)
	check_near(p.visual.sheath, 1.0, 0.001, "and rests there")
	var game := _plain(room, Vector2i(12, 11))
	await frames(10)
	check(game.visual.sheath == 0.0 and not game.visual.sword_place()[2], "with sheathe_time at 0 it never leaves his fist")


func test_feel_lab_a_pogo_bounces_higher() -> void:
	var game := MovementTuning.new()
	var lab := MovementTuning.feel_lab()
	check(lab.pogo_bounce > 425.0 and lab.pogo_bounce_held > lab.pogo_bounce, "the lab's pogo is raised (%.0f, %.0f held)" % [lab.pogo_bounce, lab.pogo_bounce_held])
	check(game.pogo_bounce == lab.pogo_bounce and game.wall_jump_once and game.wall_cling_time > 0.0, "and they are the game's own")
	# Sean, 2026-12-08: 15% higher than the 49 px and 82 px it reached.
	var tap: Array = await _launches(lab, false)
	var held: Array = await _launches(lab, true)
	check_near(tap[1], 49.0 * 1.15, 1.0, "a pogo rises 15%% higher (%.1f px)" % tap[1])
	check_near(held[1], 82.3 * 1.15, 1.0, "and so does one with Jump held (%.1f px)" % held[1])


## How far up a launch carries him, in px, over the next two seconds.
func _rise(p: Player, from_y: float) -> float:
	var top := from_y
	for i in 120:
		await frames(1)
		top = minf(top, p.global_position.y)
		if i > 3 and p.velocity.y > 0.0:
			break
	return from_y - top


## [wall jump, pogo, pod] rises in px on a tuning, with Jump held or not.
func _launches(tuning: MovementTuning, held: bool) -> Array:
	var room := make_room(FLAT)
	var p := make_player(room, Vector2i(1, 11), {"boots": false, "glove": true})
	p.tuning = tuning
	await _catch_left_wall(p)
	var y := p.global_position.y
	await _press_jump(p)
	p.input.jump_held = held
	var wall: float = await _rise(p, y)
	var out := [wall]
	for pogo: bool in [true, false]:
		var q := make_player(room, Vector2i(14, 11))
		q.tuning = tuning
		await frames(6)
		q.input.jump_held = held
		var from := q.global_position.y
		if pogo:
			q._pogo_bounce()
		else:
			q.pod_launch()
		out.append(await _rise(q, from))
		q.queue_free()
	p.queue_free()
	return out


func test_feel_lab_b_jumps_as_high_in_less_time() -> void:
	var room := make_room(FLAT)
	var p := make_player(room, Vector2i(6, 11))
	p.tuning = MovementTuning.feel_lab_b()
	check_near(p.tuning.gravity, 4110.7, 0.5, "the heavy gravity off the ground")
	check_near(p.tuning.jump_velocity, 630.11, 0.1, "and its launch")
	var held: float = await _jump_apex(p, 90)
	await frames(4)
	var tap: float = await _jump_apex(p, 1)
	check_near(held, 72.0, 2.0, "held, it reaches the game's jump height (%.1f)" % held)
	check_near(tap, 43.0, 3.0, "a tap is a short hop (%.1f)" % tap)


func test_feel_lab_b_keeps_the_first_settings_launch_heights() -> void:
	for held: bool in [true, false]:
		var a: Array = await _launches(MovementTuning.feel_lab(), held)
		var b: Array = await _launches(MovementTuning.feel_lab_b(), held)
		for i in 3:
			var what: String = ["wall jump", "pogo", "pod"][i]
			check(absf(a[i] - b[i]) <= 5.0, "the %s rises the same, Jump %s (A %.1f, B %.1f)" % [what, "held" if held else "let go", a[i], b[i]])


func test_feel_lab_b_a_caught_wall_eases_into_a_creep() -> void:
	var room := make_room(["######", "#....#", "#....#", "#....#", "#....#", "#....#", "#....#", "#....#",
		"#....#", "#....#", "#....#", "#....#", "#....#", "#....#", "#....#", "#....#", "######"])
	var p := make_player(room, Vector2i(1, 15), {"boots": false, "glove": true})
	p.tuning = MovementTuning.feel_lab_b()
	var held: int = await _catch_left_wall(p)
	check(absi(held - 10) <= 1, "the catch holds him 10 frames (%d)" % held)
	p.input.move_x = -1
	await frames(4)
	var early := p.velocity.y
	await frames(30)
	check(early < 20.0, "it leaves the hold gently (%.1f px/s)" % early)
	check_near(p.velocity.y, 38.0, 1.0, "and settles to a creep (%.1f px/s)" % p.velocity.y)
