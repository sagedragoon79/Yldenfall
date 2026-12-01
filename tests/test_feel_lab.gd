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
	check(game.air_sharpness == 0.0 and game.turn_time == 0.0 and game.skid_time == 0.0 and game.land_time == 0.0,
		"the game's own tuning has every lab move off")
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
	var game := make_player(room, Vector2i(6, 11))
	var game_apex: float = await _jump_apex(game, 90)
	game.queue_free()
	var p := _lab(room)
	var held: float = await _jump_apex(p, 90)
	await frames(4)
	var tap: float = await _jump_apex(p, 1)
	check(held >= game_apex - 1.0, "held, the lab's jump is no lower than the game's (%.1f, the game %.1f)" % [held, game_apex])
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
	check(PlayerVisual.link_frame(p, "run") == ["hurt", 2], "shown as the lean back on his heels")
	await frames(6)
	check(PlayerVisual.look_dir(p) == -1, "then he looks where he runs")
	await frames(8)
	check(p.link == "", "and the turn ends by itself")
	p.input.move_x = 0
	await frames(2)
	check(p.link == "skid", "letting go at a run braces to a stop (%s)" % p.link)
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
	check(PlayerVisual.link_frame(p, "idle")[0] == "crouch", "shown as the first of the crouch")
	check(PlayerVisual.link_frame(p, "attack_side").is_empty(), "and never over a swing")
	await frames(16)
	check(p.link == "", "which is over in a moment")


func test_feel_lab_the_game_plays_no_linking_moves() -> void:
	var room := make_room(FLAT)
	var p := make_player(room, Vector2i(6, 11))
	await frames(6)
	p.input.move_x = 1
	await frames(12)
	p.input.move_x = -1
	await frames(3)
	check(p.link == "", "on the game's own numbers a reversal links nothing")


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
	var game := make_player(room, Vector2i(12, 11))
	await frames(6)
	check(game.visual.sword_out(), "on the game's own numbers it is always out")
