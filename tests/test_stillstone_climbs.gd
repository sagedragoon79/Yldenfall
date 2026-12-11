extends TestSuite
## The stilled falls on the new movement (pass 705, design bible 4.5 and 6.16).
## Lab A's jump floats: a hop between footholds takes 23 frames where the old jump
## took fewer, so one turn of the glass (2.5 s) carries a climber up four footholds
## and no more. Every climb in the game is played here by a hero who is not perfect:
## he waits a fifth of a second after turning the glass and a tenth on every foothold.

## What the climber gives away (frames): after the glass turns, and on each landing.
const START_LAG := 12
const LAND_LAG := 6
## The most footholds one turn of the glass is asked for.
const MOST_FOOTHOLDS := 4

## room, leg, the cell he starts in, the fall's first and last column, the column he
## climbs, the row whose top he must stand on, which way he leaves (1 right), the
## column the dry ground begins at, frames Jump is held for the first hop, and whether
## he leaves the top foothold with a jump (over a gap) or a step.
const LEGS := [
	["vorrhallow/waterfall_stair", "the lower fall", Vector2i(10, 42), 9, 11, 10, 30, 1, 12, 20, false],
	["vorrhallow/waterfall_stair", "the upper fall, to its niche", Vector2i(22, 29), 21, 23, 23, 20, 1, 24, 20, false],
	["vorrhallow/waterfall_stair", "the upper fall, niche to gallery", Vector2i(24, 19), 21, 23, 23, 14, 1, 24, 12, false],
	["vorrhallow/kings_stair", "the foot to the first niche", Vector2i(35, 42), 30, 35, 35, 31, 1, 36, 20, false],
	["vorrhallow/kings_stair", "the first niche to the second", Vector2i(36, 30), 30, 35, 30, 24, -1, 30, 12, false],
	["vorrhallow/kings_stair", "the second niche to the kennel floor", Vector2i(29, 23), 30, 35, 30, 16, -1, 30, 12, false],
	["trials/stillness", "the first fall", Vector2i(13, 52), 12, 14, 13, 40, 1, 15, 20, false],
	["trials/stillness", "the curtain over the pit", Vector2i(24, 38), 27, 33, 32, 33, 1, 37, 20, true],
	["trials/stillness", "the last fall, to its niche", Vector2i(47, 29), 46, 48, 48, 20, 1, 49, 20, false],
	["trials/stillness", "the last fall, niche to the bell's floor", Vector2i(49, 19), 46, 48, 48, 8, 1, 49, 12, false],
]


## Plays one leg in its real room. Returns the frames from the turn of the glass to
## standing on dry ground past the fall, or -1 if time ran on first.
func climb(leg: Array, start_lag := START_LAG, land_lag := LAND_LAG) -> int:
	TimeStop.reset()
	var room := Room.from_file(World.room_path(leg[0]))
	arena.add_child(room)
	for c in room.get_children():
		if c is Enemy:
			c.queue_free()
	var p := make_player(room, leg[2], {"stillstone": true})
	await frames(20)
	var zone_l: float = int(leg[3]) * Room.TILE - 12.0
	var zone_r: float = (int(leg[4]) + 1) * Room.TILE + 12.0
	var aim_x: float = int(leg[5]) * Room.TILE + 8.0
	var top_y: float = int(leg[6]) * Room.TILE
	var dir: int = leg[7]
	var edge: float = int(leg[8]) * Room.TILE
	var leap: bool = leg[10]
	p.input.stillstone_pressed = true
	await frames(1)
	p.input.stillstone_pressed = false
	var out := -1
	var hop := -100
	var landed := start_lag - land_lag
	var was_floor := true
	var hold: int = leg[9]
	for f in 160:
		var x := p.global_position.x
		var floor_now := p.is_on_floor()
		var at_top := p.global_position.y <= top_y + 2.0
		var past := (x - edge) * dir > 6.0
		if floor_now and at_top and past:
			out = f + 1
			break
		if not TimeStop.active():
			break
		if floor_now and not was_floor:
			landed = f
		was_floor = floor_now
		if at_top:
			p.input.move_x = dir
		else:
			# In the air he steers for where he will be, so a hop never carries him off a narrow fall.
			var ahead := x if floor_now else x + p.velocity.x * 0.12
			p.input.move_x = 0 if absf(aim_x - ahead) < 3.0 else int(signf(aim_x - ahead))
		var in_zone := x >= zone_l and x <= zone_r
		if floor_now and in_zone and not past and (not at_top or leap) and f >= landed + land_lag and f > hop + 3:
			hold = int(leg[9]) if hop < 0 else 12
			hop = f
		p.input.jump_pressed = f == hop
		p.input.jump_held = f < hop + hold
		await frames(1)
	p.input.jump_pressed = false
	p.input.jump_held = false
	p.input.move_x = 0
	room.queue_free()
	TimeStop.reset()
	await frames(2)
	return out


func test_every_stilled_climb_fits_one_turn_of_the_glass() -> void:
	var limit := int(TimeStop.DURATION * 60.0)
	for leg: Array in LEGS:
		var n := await climb(leg)
		check(n > 0 and n <= limit, "%s, %s: climbed in %d frames of %d, waiting %d after the glass and %d on each foothold" % [leg[0], leg[1], n, limit, START_LAG, LAND_LAG])


## No dry footing is more than MOST_FOOTHOLDS footholds above the last one: read from
## the rooms, so a new fall can't ask for a fifth.
func test_no_stilled_climb_asks_for_a_fifth_foothold() -> void:
	for leg: Array in LEGS:
		var from_row: int = leg[2].y + 1
		var to_row: int = leg[6]
		var rows := 0
		var room := Room.from_file(World.room_path(leg[0]))
		arena.add_child(room)
		for c in room.get_children():
			if c is Waterfall and c.cells.position.x <= int(leg[5]) and c.cells.end.x > int(leg[5]):
				for r: int in c.foothold_rows():
					if r < from_row and r >= to_row - 1:
						rows += 1
		room.queue_free()
		check(rows >= 1 and rows <= MOST_FOOTHOLDS, "%s, %s: %d footholds between dry footings (at most %d)" % [leg[0], leg[1], rows, MOST_FOOTHOLDS])
