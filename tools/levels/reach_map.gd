extends Node
## Prints the rooms named after `--` with the spots the reach checker stands on marked
## `+`, for one ability set (a development tool for layout work):
##   godot --headless --path . res://tools/levels/reach_map.tscn -- glove,delvers_pick room/a room/b [from=room/a]
## With no rooms, prints the rooms not reached at all.

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var set := {}
	for a: String in String(args[0]).split(","):
		set[a] = true
	var texts := {}
	for zone: String in DirAccess.get_directories_at("res://levels"):
		for f: String in DirAccess.get_files_at("res://levels/" + zone):
			if f.ends_with(".room"):
				texts[zone + "/" + f.trim_suffix(".room")] = FileAccess.get_file_as_string("res://levels/%s/%s" % [zone, f])
	var reach := Reach.new(texts, set, true)
	# `from=room` (or `from=room,x,y`) as the last argument starts there instead of at the game's start.
	var start := reach.spot_of("hearthroot/west_gate", "P")
	if String(args[-1]).begins_with("from="):
		var f := String(args[-1]).trim_prefix("from=").split(",")
		start = Reach.key(f[0], int(f[1]), int(f[2])) if f.size() == 3 else reach.spot_of(f[0], "P")
		args.remove_at(args.size() - 1)
	var nodes := reach.reachable(start)
	var by_room := {}
	for k: String in nodes:
		var u := Reach.unkey(k)
		if not by_room.has(u[0]):
			by_room[u[0]] = {}
		by_room[u[0]][Vector2i(u[1], u[2])] = true
	if args.size() == 1:
		var out := []
		for id: String in texts:
			if not by_room.has(id):
				out.append(id)
		print("not reached: ", out)
	for i in range(1, args.size()):
		var id := String(args[i])
		print("== ", id, "  (", by_room.get(id, {}).size(), " spots)")
		var grid: Array[String] = reach.rooms[id].grid
		for y in grid.size():
			var row := ""
			for x in grid[y].length():
				row += "+" if by_room.get(id, {}).has(Vector2i(x, y)) and grid[y][x] == "." else grid[y][x]
			print("%2d %s" % [y, row])
	get_tree().quit()
