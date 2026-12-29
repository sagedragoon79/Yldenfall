extends TestSuite
## Pogo and bounce-pod routes on the new movement (pass 706, design bible 6.16 and 14).
## The reach checker knows where a pod throws you and that spikes can be pogoed; it
## does not know how tall the body is in the air or where a bounce carries the head.
## Here a scripted hero plays every pod landing and every spike and thorn run in its
## real room, with the real controller, and is not perfect: he strikes late.

## Frames the hero's down-strike may come late and the route still hold.
const LATE := [0, 2]
## How far over a spike's cell a pogoing body reaches, in rows: a held bounce carries the
## feet 130 px over the floor the spikes stand on (91 px with Jump let go) and the head
## 54 px over the feet, so 184 px, into the eleventh row above the spikes' own.
const POGO_ROWS := 11

## room, the pod's cell (the row the feet stand in), the landing's cell.
const PODS := [
	["boughs/windward_climb", Vector2i(21, 41), Vector2i(26, 36)],
	["boughs/windward_climb", Vector2i(30, 32), Vector2i(33, 26)],
	["boughs/windward_climb", Vector2i(28, 22), Vector2i(32, 15)],
	["boughs/sunlit_bough", Vector2i(18, 30), Vector2i(21, 23)],
	["boughs/sunlit_bough", Vector2i(28, 26), Vector2i(31, 19)],
	["boughs/leaf_landing", Vector2i(33, 19), Vector2i(30, 14)],
	["boughs/leaf_landing", Vector2i(29, 14), Vector2i(32, 8)],
	["boughs/thicket_road", Vector2i(11, 27), Vector2i(14, 20)],
	["boughs/thicket_road", Vector2i(52, 28), Vector2i(55, 21)],
	["boughs/canopy_bridge", Vector2i(22, 16), Vector2i(25, 9)],
	["boughs/north_bough", Vector2i(28, 40), Vector2i(25, 33)],
	["boughs/north_bough", Vector2i(18, 29), Vector2i(15, 22)],
]
## Rooms whose pods lead nowhere (Snapcrown's arena: they are for the fight).
const POD_ARENAS := ["boughs/crown_leaf"]

## room, the hazards' row, their first and last column, where the hero starts going
## east, and going west. Every run of spikes or thorn bulbs the reach checker pogoes.
const RUNS := [
	["boughs/canopy_bridge", 21, 9, 30, Vector2i(8, 19), Vector2i(31, 19)],
	["boughs/sunlit_bough", 32, 36, 42, Vector2i(33, 30), Vector2i(45, 30)],
	["boughs/thicket_road", 32, 31, 37, Vector2i(29, 30), Vector2i(39, 30)],
	["haar/fog_cut", 21, 14, 25, Vector2i(13, 17), Vector2i(26, 17)],
	["haar/lampwick_causeway", 21, 12, 22, Vector2i(11, 16), Vector2i(23, 16)],
	["haar/marsh_road", 27, 10, 16, Vector2i(8, 26), Vector2i(18, 26)],
	["haar/polesend", 21, 15, 34, Vector2i(14, 16), Vector2i(35, 16)],
	["heartwood/hornet_gallery", 21, 12, 20, Vector2i(11, 21), Vector2i(22, 20)],
	["tower/bat_belfry", 19, 34, 46, Vector2i(33, 19), Vector2i(48, 18)],
	["tower/gear_pit", 19, 8, 16, Vector2i(7, 19), Vector2i(17, 19)],
	["tower/kettleforge_stair", 41, 6, 31, Vector2i(5, 41), Vector2i(32, 41)],
	["tower/old_flue", 39, 21, 24, Vector2i(20, 39), Vector2i(25, 39)],
	["tower/rafters", 19, 22, 34, Vector2i(21, 19), Vector2i(35, 19)],
	["tower/rafters", 19, 56, 82, Vector2i(55, 19), Vector2i(83, 19)],
	["tower/rail_gallery", 20, 18, 25, Vector2i(13, 19), Vector2i(28, 19)],
	["tower/rail_gallery", 21, 40, 49, Vector2i(39, 19), Vector2i(50, 19)],
	["tower/slag_heap", 19, 20, 26, Vector2i(19, 15), Vector2i(27, 15)],
	["tower/slag_heap", 19, 62, 65, Vector2i(61, 19), Vector2i(70, 18)],
	["tower/smelter", 30, 44, 50, Vector2i(43, 25), Vector2i(51, 25)],
	["spires/storm_ledge", 32, 24, 30, Vector2i(23, 30), Vector2i(31, 30)],
]

## The Ring of Thorns' three legs: where he starts, the bounces in order (the middle of
## a spike or bulb and its top, world px), and the footing he must reach.
const THORNS := [
	["the spike trench", Vector2i(6, 12), [Vector2(232, 263), Vector2(360, 263)], Rect2(464, 200, 96, 12)],
	["the bulb chain", Vector2i(32, 12), [Vector2(616, 162), Vector2(680, 162), Vector2(744, 162), Vector2(808, 162), Vector2(872, 162)], Rect2(944, 200, 96, 12)],
	["the two steps to the bell", Vector2i(62, 12), [Vector2(1096, 194), Vector2(1160, 146)], Rect2(1216, 120, 300, 12)],
]


func _room(id: String) -> Room:
	var room := Room.from_file(World.room_path(id))
	arena.add_child(room)
	for c in room.get_children():
		if c is Enemy:
			c.queue_free()
	return room


func _still(p: Player) -> void:
	p.input.move_x = 0
	p.input.down = false
	p.input.attack_pressed = false
	p.input.jump_pressed = false
	p.input.jump_held = false


## Drops onto a pod and steers for the landing. Returns the frames to standing on the
## landing's row (or higher) on its side of the pod, or -1.
func ride(pod: Array) -> int:
	var room := _room(pod[0])
	var from: Vector2i = pod[1]
	var to: Vector2i = pod[2]
	var p := make_player(room, from - Vector2i(0, 2), {"glove": true, "delvers_pick": true})
	var tx := to.x * Room.TILE + 8.0
	var ty := (to.y + 1.0) * Room.TILE
	var sx := from.x * Room.TILE + 8.0
	var side := signf(tx - sx)
	var out := -1
	var launched := false
	for f in 300:
		var pos := p.global_position
		if p.velocity.y < -300.0:
			launched = true
		if launched and p.is_on_floor() and pos.y <= ty + 2.0 and (pos.x - sx) * side > 12.0:
			out = f
			break
		var aim := tx if launched else sx
		var ahead := pos.x + p.velocity.x * 0.12
		p.input.move_x = 0 if absf(aim - ahead) < 3.0 else int(signf(aim - ahead))
		await frames(1)
	_still(p)
	room.queue_free()
	await frames(2)
	return out


## Runs at a hazard run from one side, jumps at its edge and strikes down whenever he
## falls onto it, `late` frames after he could. Returns the frames to standing past
## its far end unhurt, or -1.
func cross(run: Array, dir: int, late: int, hold_jump := true) -> int:
	var room := _room(run[0])
	var row: int = run[1]
	var near: int = run[2] if dir == 1 else run[3]
	var far: int = run[3] if dir == 1 else run[2]
	var p := make_player(room, run[4] if dir == 1 else run[5], {"glove": true, "delvers_pick": true})
	await frames(20)
	var top := row * float(Room.TILE)
	var edge := (near * Room.TILE - 14.0) if dir == 1 else ((near + 1) * Room.TILE + 14.0)
	var goal := ((far + 1) * Room.TILE + 8.0) if dir == 1 else (far * Room.TILE - 8.0)
	var out := -1
	var jumped := -100
	var could := 0
	for f in 900:
		var pos := p.global_position
		_still(p)
		p.input.move_x = dir
		if p.hp < p.max_hp or p.dead:
			break
		if p.is_on_floor() and (pos.x - goal) * dir > 0.0:
			out = f
			break
		if p.is_on_floor() and (pos.x - edge) * dir >= 0.0 and f > jumped + 5:
			p.input.jump_pressed = true
			jumped = f
		p.input.jump_held = hold_jump or f < jumped + 30
		var over: bool = pos.x > int(run[2]) * Room.TILE - 4.0 and pos.x < (int(run[3]) + 1) * Room.TILE + 4.0
		if over and p.velocity.y > 0.0 and pos.y > top - 14.0 and not p.is_attacking:
			could += 1
			if could > late:
				p.input.down = true
				p.input.attack_pressed = true
		else:
			could = 0
		await frames(1)
	_still(p)
	room.queue_free()
	await frames(2)
	return out


## Bounces on each target in turn and lands inside `goal`. Returns the frames, or -1.
func chain(room_id: String, start: Vector2i, targets: Array, goal: Rect2, late: int) -> int:
	var room := _room(room_id)
	var p := make_player(room, start, {"glove": true, "delvers_pick": true})
	await frames(20)
	var i := 0
	var jumped := false
	var was_vy := 0.0
	var could := 0
	var out := -1
	for f in 900:
		var pos := p.global_position
		_still(p)
		p.input.jump_held = true
		if p.hp < p.max_hp:
			break
		if p.is_on_floor() and jumped and goal.has_point(pos):
			out = f
			break
		var aim: float = targets[i].x if i < targets.size() else goal.get_center().x
		var ahead := pos.x + p.velocity.x * 0.10
		p.input.move_x = 0 if absf(aim - ahead) < 2.0 else int(signf(aim - ahead))
		if p.is_on_floor() and not jumped:
			p.input.move_x = int(signf(aim - pos.x))
			if absf(pos.x - start.x * Room.TILE - 8.0) > 20.0:
				p.input.jump_pressed = true
				jumped = true
		if i < targets.size() and p.velocity.y > 0.0 and absf(pos.x - aim) < 11.0 and pos.y > targets[i].y - 24.0 and not p.is_attacking:
			could += 1
			if could > late:
				p.input.down = true
				p.input.attack_pressed = true
		if p.velocity.y < -400.0 and was_vy >= -100.0 and jumped and f > 30:
			i += 1
			could = 0
		was_vy = p.velocity.y
		await frames(1)
	_still(p)
	room.queue_free()
	await frames(2)
	return out


func test_every_bounce_pod_throws_the_hero_to_its_landing() -> void:
	for pod: Array in PODS:
		var n := await ride(pod)
		check(n > 0, "%s: the pod at %s throws him to %s (%d frames)" % [pod[0], pod[1], pod[2], n])


## A pod added to a room must be played here too.
func test_every_pod_on_the_map_is_played() -> void:
	var listed := {}
	for pod: Array in PODS:
		listed["%s %s" % [pod[0], pod[1]]] = true
	for zone: String in DirAccess.get_directories_at("res://levels"):
		if zone in World.OFF_MAP:
			continue
		for file: String in DirAccess.get_files_at("res://levels/" + zone):
			if not file.ends_with(".room"):
				continue
			var id := zone + "/" + file.trim_suffix(".room")
			if id in POD_ARENAS:
				continue
			var grid: PackedStringArray = FileAccess.get_file_as_string("res://levels/%s/%s" % [zone, file]).split("---\n")[1].split("\n")
			for y in grid.size():
				for x in grid[y].length():
					if grid[y][x] == "@":
						check(listed.has("%s %s" % [id, Vector2i(x, y)]), "%s: the pod at (%d, %d) is played in PODS" % [id, x, y])


func test_every_spike_and_thorn_run_is_crossed_both_ways() -> void:
	for run: Array in RUNS:
		for dir: int in [1, -1]:
			for late: int in LATE:
				var n := await cross(run, dir, late)
				check(n > 0, "%s, row %d, columns %d to %d, going %s, striking %d frames late: crossed unhurt (%d frames)" % [run[0], run[1], run[2], run[3], "east" if dir == 1 else "west", late, n])


## The Kettleforge Stair is the Delver's Pick's first lesson, and its sign says to pogo
## the spikes: that line holds with Jump held or let go.
func test_the_kettleforge_stair_is_a_spike_pogo() -> void:
	var stair: Array = RUNS.filter(func(r: Array) -> bool: return r[0] == "tower/kettleforge_stair")[0]
	for dir: int in [1, -1]:
		for late: int in LATE:
			var n := await cross(stair, dir, late, false)
			check(n > 0, "going %s with Jump let go, striking %d frames late: crossed unhurt (%d frames)" % ["east" if dir == 1 else "west", late, n])


## Nothing that hurts hangs where a spike pogo carries the body (pass 706): until then
## four thorn bulbs hung five and six rows over the Kettleforge Stair's spikes, and a
## pogo off the spikes put the hero's head in a bulb. The trials are their own courses.
func test_nothing_hangs_in_a_spike_pogos_way() -> void:
	for zone: String in DirAccess.get_directories_at("res://levels"):
		if zone in World.OFF_MAP:
			continue
		for file: String in DirAccess.get_files_at("res://levels/" + zone):
			if not file.ends_with(".room"):
				continue
			var grid: PackedStringArray = FileAccess.get_file_as_string("res://levels/%s/%s" % [zone, file]).split("---\n")[1].split("\n")
			var bad := []
			for y in grid.size():
				for x in grid[y].length():
					if grid[y][x] != "^":
						continue
					for up in range(1, POGO_ROWS + 1):
						if y - up >= 0 and x < grid[y - up].length() and grid[y - up][x] == "o":
							bad.append("(%d, %d)" % [x, y - up])
			check(bad.is_empty(), "%s/%s: no thorn bulb within %d rows over a spike %s" % [zone, file.trim_suffix(".room"), POGO_ROWS, bad])


func test_the_ring_of_thorns_is_pogoed_end_to_end() -> void:
	for leg: Array in THORNS:
		for late: int in LATE:
			var n := await chain("trials/thorns", leg[1], leg[2], leg[3], late)
			check(n > 0, "the Ring of Thorns, %s, striking %d frames late: made (%d frames)" % [leg[0], late, n])
