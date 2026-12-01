extends TestSuite
## The 960x540 view (design bible 12.1; Sean, 2026-11-29). The 128 px hero filled a
## sixth of the old 640x360 view's height, so the view grew half again each way. A
## room smaller than it is centred with solid tree drawn past its edges, the UI is
## scaled so it keeps its size, and a retro room keeps the frame it was built for.

const GAME := preload("res://scripts/game.gd")

const ROWS := [
	"##########",
	"#........#",
	"1........#",
	"1........#",
	"##########",
]


func test_view_is_960_by_540_and_the_ui_keeps_its_size() -> void:
	check(GameCamera.VIEW == Vector2(960, 540), "the view is 960x540 world pixels")
	check(Vector2(GAME.BASE_SIZE) == GameCamera.VIEW, "the game renders the camera's view")
	check(int(ProjectSettings.get_setting("display/window/size/viewport_width")) == 960
		and int(ProjectSettings.get_setting("display/window/size/viewport_height")) == 540, "and so does the window")
	check(GAME.UI_SIZE * GAME.UI_SCALE == GameCamera.VIEW, "the UI's 640x360 frame, scaled, fills the view")
	check(GAME.UI_SIZE == Vector2(640, 360), "laid out on the old view, so it keeps its size on screen")
	var hero_share := float(Player.BODY_SIZE.y) / GameCamera.VIEW.y
	check(hero_share < 0.11, "the hero's body stands under a ninth of the view's height (%.3f)" % hero_share)


func test_view_a_room_smaller_than_the_view_sits_in_its_middle() -> void:
	var cam := GameCamera.new()
	cam.set_room_limits(Rect2(0, 0, 640, 368))
	var c := cam._clamp_to_bounds(Vector2(10, 10))
	check(c == Vector2(320, 184), "a one-old-screen room is centred both ways (%s)" % c)
	cam.set_room_limits(Rect2(0, 0, 1280, 368))
	c = cam._clamp_to_bounds(Vector2(10, 10))
	check(c == Vector2(480, 184), "a wide, short room still stops at its west edge and centres in height (%s)" % c)
	c = cam._clamp_to_bounds(Vector2(5000, 10))
	check(c.x == 800.0, "and at its east edge (%.0f)" % c.x)
	cam.free()


func test_view_solid_tree_is_drawn_past_a_small_rooms_edges() -> void:
	var room := make_room(["zone: heartwood", "door: 1, x, 1", "---"] + ROWS)
	var m := Room.margin_for(room.size_tiles)
	check(room.fill_margin == m, "the room keeps the fill margin it needs (%s)" % m)
	check(m.x >= ceili((GameCamera.VIEW.x / Room.TILE - 10) * 0.5) and m.y >= ceili((GameCamera.VIEW.y / Room.TILE - 5) * 0.5),
		"enough to cover the view round a centred room (%s)" % m)
	check(Room.margin_for(Vector2i(200, 100)) == Vector2i(Room.FILL_SPARE, Room.FILL_SPARE), "a room bigger than the view keeps a spare ring only")
	var fill := room.get_node("Fill") as TileMapLayer
	check(fill != null and not fill.collision_enabled, "the fill has no collision")
	check(fill.get_cell_source_id(Vector2i(-1, 0)) != -1 and fill.get_cell_source_id(Vector2i(10, 2)) != -1,
		"a wall carries on past the edge")
	check(fill.get_cell_source_id(Vector2i(-3, 2)) == -1 and fill.get_cell_source_id(Vector2i(-3, 3)) == -1,
		"a door carries on as an open tunnel")
	check(fill.get_cell_source_id(Vector2i(-3, 4)) != -1 and fill.get_cell_source_id(Vector2i(-m.x, -m.y)) != -1,
		"with tree round it, out to the corner")
	check(fill.get_cell_source_id(Vector2i(-m.x - 1, 0)) == -1, "and nothing past the margin")
	check(fill.get_cell_source_id(Vector2i(4, 2)) == -1 and room.tiles.get_cell_source_id(Vector2i(-1, 0)) == -1,
		"the room's own tiles stay inside it, and the fill outside")
	check(fill.get_index() < room.tiles.get_index(), "the fill draws under the room's tiles")


func test_view_a_retro_room_keeps_the_frame_it_was_built_for() -> void:
	var w := World.new()
	var plain := Room.from_text("\n".join(PackedStringArray(["zone: hearthroot", "---"] + ROWS)))
	var retro := Room.from_text("\n".join(PackedStringArray(["zone: hearthroot", "retro: true", "---"] + ROWS)))
	check(w.framing_for(plain) == 1.0, "a room is framed at 1")
	check(w.framing_for(retro) == 1.5, "a retro room is zoomed in to 640x360 (%.2f)" % w.framing_for(retro))
	plain.free()
	retro.free()
	w.free()
	# The camera frames it at once, zoom and all, so the room fills the view.
	var cam := GameCamera.new()
	cam.set_room_limits(Rect2(0, 0, 640, 368), false, 1.5)
	check(cam.zoom == Vector2.ONE * GameCamera.DETAIL * 1.5 and cam.visible_size() == Vector2(640, 360),
		"the camera zooms in on the frame at once (%s)" % cam.zoom)
	cam.free()


func test_view_the_far_layers_cover_the_taller_view() -> void:
	check(Backdrop.SIZE == Backdrop.NEAR_SIZE * 1.5, "the far layers show half as large again as the near ones")
	check(Backdrop.OFFSET.y <= 0.0 and Backdrop.OFFSET.y + Backdrop.SIZE.y >= GameCamera.VIEW.y,
		"and reach from above the view's top to below its foot")
	check(Backdrop.VIEW_HEIGHT == GameCamera.VIEW.y, "the fringe is seated on the new view's foot")
