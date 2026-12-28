class_name MapScreen
extends Control
## Full-screen map, toggled with the map button. Pauses the game while open.
## Draws the Ylden itself, with every visited room from the World's catalog wound
## round its trunk (SpiralMap, design bible 3.3): each room's own cave, its doors, its
## rests and a blinking player marker. Move turns the tree and climbs it, end to end;
## Block and Throw zoom; Attack brings you back to where you stand. A mouse drags it
## and its wheel zooms. Rooms you have not seen show dimmed once you own the zone's
## chart (sold by the Cartographers), and Jump drops or lifts a pin where you stand.

const CELL := Vector2(40, 22)
const BACKDROP := Color(0.05, 0.04, 0.09, 0.96)
const OUTLINE := Color("1d1a2b")
const EDGE := Color("f1ead2")
const CURRENT := Color("fff4d6")
const SHRINE := Color("7ee0d6")
const PLAYER := Color("e0404a")
const TEXT := Color("f1ead2")
const DIM := Color("8d84a3")
const PIN := Color("f0c02e")
## Treasure Sense's mark on a room that still holds an item or chest.
const TREASURE := Color("ff9a3c")
## The band on a shut key door's mark (the doors' own band of gold).
const LOCK := Color("d8b060")

## The zoom, in UI pixels to a map unit: how the map opens, and its bounds. At the least
## the whole tree is on the screen.
const ZOOM := 1.35
const ZOOM_MIN := 0.3
const ZOOM_MAX := 4.0
const ZOOM_STEP := 1.4
## How fast Move pans, in UI pixels a second, and how quickly the view settles.
const PAN_SPEED := 300.0
const SETTLE := 14.0
## Rooms are drawn in strips this many map units wide, so they curve with the trunk, and
## never narrower than STRIP_PX on the screen, where a finer curve would not show.
const STRIP := 4.0
const STRIP_PX := 4.0
## Marks and doors show only where the trunk faces you this squarely (`place`'s z).
const FACING := 0.15
## The trunk past its rooms, and the crown's height over it, in map units.
const TRUNK_PAD := 44.0
const CROWN_H := 190.0
## How far the trunk climbs into the crown before its leaves swallow it.
const INTO_CROWN := 110.0
## The header's and the footer's bands, in UI pixels.
const HEADER := 48.0
const FOOTER := 28.0
const BARK := [Color("2a3427"), Color("171d16"), Color("2c3629"), Color("171c15"), Color("080a08")]
const BARK_AT := [0.0, 0.06, 0.38, 0.75, 1.0]
const LEAF := [Color("2f4a26"), Color("3d5c2c"), Color("4f6e31"), Color("6b7f36"), Color("8a6a2e"), Color("a0522d")]
const DOOR := Color("e3b14c")

var world: World
var is_open := false
## The frame the map last closed on (a Pause press that closes it must not also pause).
var closed_frame := -1

## The view: the trunk's turn (radians), the height at the screen's middle (map units)
## and the zoom. `_want` is where it is settling to.
var rot := 0.0
var height := 0.0
var zoom := ZOOM

var _want := {"rot": 0.0, "height": 0.0, "zoom": ZOOM}
var _spiral: SpiralMap
var _wound := -1
## Room id -> how it shows ("here", "visited", "charted"), worked out as the map opens.
var _shown := {}
var _t := 0.0
var _pad := false
## The tree and its rooms, drawn again only when the view moves; the marks and the text
## over it are drawn every frame.
var _tree: Control
var _marks: Control
var _bark: Array[Vector3] = []
var _roots: Array[Vector3] = []
var _leaves: Array[Dictionary] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	_tree = _layer(_draw_tree)
	_marks = _layer(_draw_marks)
	_scatter()


func _layer(painter: Callable) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.draw.connect(painter)
	add_child(c)
	return c


## The bark's ridges, the roots and the crown's leaves: a fixed scatter, so they hold
## still on the tree as it turns.
func _scatter() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 90:
		_bark.append(Vector3((i + rng.randf() * 0.6) / 90.0 * TAU, rng.randf() * 9.0, 1.0 if rng.randf() < 0.7 else 0.0))
	for i in 9:
		_roots.append(Vector3((i + rng.randf() * 0.5) / 9.0 * TAU, 0.9 + rng.randf() * 0.9, 0.35 + rng.randf() * 0.2))
	for i in 640:
		_leaves.append({"a": rng.randf() * TAU, "up": pow(rng.randf(), 0.8), "out": sqrt(rng.randf()),
			"r": 0.03 + rng.randf() * 0.06, "color": LEAF[rng.randi() % LEAF.size()]})


func _input(event: InputEvent) -> void:
	if is_open:
		if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5):
			_pad = true
		elif event is InputEventKey or event is InputEventMouseButton:
			_pad = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("map"):
		toggle()
		get_viewport().set_input_as_handled()
	elif is_open and event.is_action_pressed("pause"):
		toggle()
		get_viewport().set_input_as_handled()
	elif is_open and event.is_action_pressed("jump"):
		pin()
		get_viewport().set_input_as_handled()
	elif is_open and event.is_action_pressed("attack") and not event is InputEventMouse:
		find_hero()
		get_viewport().set_input_as_handled()
	elif is_open and event.is_action_pressed("throw"):
		zoom_by(ZOOM_STEP)
		get_viewport().set_input_as_handled()
	elif is_open and event.is_action_pressed("block"):
		zoom_by(1.0 / ZOOM_STEP)
		get_viewport().set_input_as_handled()
	elif is_open and event is InputEventMouseButton and event.is_pressed():
		var button := (event as InputEventMouseButton).button_index
		if button == MOUSE_BUTTON_WHEEL_UP or button == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_by(1.15 if button == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.15)
			get_viewport().set_input_as_handled()
	elif is_open and event is InputEventMouseMotion and (event as InputEventMouseMotion).button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_MIDDLE):
		# The tree follows the hand, at the UI's own scale.
		pan(-(event as InputEventMouseMotion).relative / get_global_transform_with_canvas().get_scale(), true)
		get_viewport().set_input_as_handled()


func toggle() -> void:
	if world == null or world.player == null or world.busy:
		return
	if not is_open and (world.player.dead or world.player.frozen or get_tree().paused):
		return
	if is_open:
		closed_frame = Engine.get_process_frames()
	is_open = not is_open
	visible = is_open
	if is_open:
		_open_view()
	get_tree().paused = is_open
	Sfx.play("map_open" if is_open else "map_close", 0.04)


## Drops a pin where the player stands, or lifts the one already there.
func pin() -> String:
	if world == null or world.room == null or world.player == null:
		return ""
	var result := GameState.toggle_pin(world.room.id, world.player.global_position)
	Sfx.play({"full": "menu_refuse", "placed": "pin"}.get(result, "pin_lift"), 0.04)
	return result


## How a room shows on the map: "here", "visited", "charted" (dimmed) or "" (hidden).
static func shown(room_id: String, info: Dictionary, here_id: String) -> String:
	if room_id == here_id:
		return "here"
	if GameState.is_visited(room_id):
		return "visited"
	if GameState.has_chart(String(info.get("zone", ""))):
		return "charted"
	return ""


func _process(delta: float) -> void:
	if not is_open:
		return
	# In real time, like every screen (pass 483).
	var dt := Feel.unscaled(delta)
	_t += dt
	var move := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if move != Vector2.ZERO:
		pan(move * PAN_SPEED * dt)
	var k := 1.0 - exp(-SETTLE * dt)
	var was := Vector3(rot, height, zoom)
	rot = lerpf(rot, _want.rot, k)
	height = lerpf(height, _want.height, k)
	zoom = lerpf(zoom, _want.zoom, k)
	if not was.is_equal_approx(Vector3(rot, height, zoom)):
		_tree.queue_redraw()
	_marks.queue_redraw()


# --- The view ----------------------------------------------------------------------

## Winds the world (once per catalog), works out which rooms show, and opens on the hero.
func _open_view() -> void:
	if _spiral == null or _wound != world.catalog.size():
		_spiral = SpiralMap.of(world.catalog)
		_wound = world.catalog.size()
	_shown.clear()
	for id: String in world.catalog:
		var how := MapScreen.shown(id, world.catalog[id], world.room.id)
		if how != "":
			_shown[id] = how
	# Yours goes last, so it is drawn over any neighbor whose corner laps it.
	if _shown.has(world.room.id):
		_shown.erase(world.room.id)
		_shown[world.room.id] = "here"
	_want.zoom = ZOOM
	if _spiral.rooms.has(world.room.id):
		find_hero()
	else:
		# The Inner Rings lie off the tree, so there the whole of it shows.
		_want.zoom = ZOOM_MIN
		_want.height = (_spiral.top + _spiral.bottom) * 0.5
	settle()
	_tree.queue_redraw()
	_marks.queue_redraw()


## Puts the view where it is settling to, at once.
func settle() -> void:
	rot = _want.rot
	height = _want.height
	zoom = _want.zoom


## Moves the view by `px` UI pixels: along the trunk's face, which turns the tree, and
## up or down it. It turns for ever, and climbs from the lowest room to the highest.
func pan(px: Vector2, at_once := false) -> void:
	_want.rot -= px.x / (SpiralMap.RADIUS * _want.zoom)
	_want.height = clampf(_want.height + px.y / _want.zoom, _spiral.top, _spiral.bottom)
	if at_once:
		rot = _want.rot
		height = _want.height
		_tree.queue_redraw()


func zoom_by(factor: float) -> void:
	_want.zoom = clampf(_want.zoom * factor, ZOOM_MIN, ZOOM_MAX)


## Where the hero stands on the trunk, as SpiralMap.point gives it, or INF off the tree.
func hero_point() -> Vector2:
	if _spiral == null or not _spiral.rooms.has(world.room.id):
		return Vector2.INF
	var size: Vector2i = world.catalog[world.room.id].size
	return _spiral.point(world.room.id, (world.player.global_position / (Vector2(size) * Room.TILE)).clamp(Vector2.ZERO, Vector2.ONE))


## Brings the hero to the middle of the screen, the short way round.
func find_hero() -> void:
	var p := hero_point()
	if p == Vector2.INF:
		return
	_want.rot = rot + wrapf(SpiralMap.facing(p.x) - rot, -PI, PI)
	_want.height = p.y
	_want.zoom = maxf(_want.zoom, ZOOM)


## The visited or charted room under the middle of the screen, or "".
func looking_at() -> String:
	if _spiral == null:
		return ""
	if _shown.has(world.room.id) and _spiral.room_at(0.0, rot, height, {world.room.id: true}) != "":
		return world.room.id
	return _spiral.room_at(0.0, rot, height, _shown)


## Where trunk point `p` (u, y) is drawn, and how squarely it faces you as z: 1 in the
## middle, 0 at the trunk's edge and less behind it.
func place(p: Vector2) -> Vector3:
	var a := SpiralMap.angle(p.x, rot)
	var mid := _screen().size * 0.5
	return Vector3(mid.x + SpiralMap.RADIUS * zoom * sin(a), mid.y + (p.y - height) * zoom, cos(a))


## Map-space rectangle (in pixels relative to the map origin) for a catalog room.
## Items and chests in a room not yet taken (Treasure Sense, design bible 9).
static func unfound(info: Dictionary) -> int:
	var n := 0
	for id: String in info.get("treasures", []):
		if not GameState.is_collected(id):
			n += 1
	return n


## Does the map mark this room for Treasure Sense? Only rooms the map shows.
static func senses_treasure(info: Dictionary, how: String) -> bool:
	return how != "" and GameState.has_skill("treasure_sense") and unfound(info) > 0


## The room's key doors still shut, so a key bought later has somewhere to go.
static func locked_doors(info: Dictionary) -> Array[Dictionary]:
	var shut: Array[Dictionary] = []
	for lock: Dictionary in info.get("locks", []):
		if not GameState.is_collected(lock.id):
			shut.append(lock)
	return shut


## The color a shut door shows on the map: its door's panel, or the sky gate's stone.
static func lock_color(kind: String) -> Color:
	if kind == "sky":
		return KeyDoor.SHRINE
	return KeyDoor.DOORS.get(kind, KeyDoor.DOORS.copper).panel


static func room_rect(info: Dictionary) -> Rect2:
	return Rect2(Vector2(info.map) * CELL, Vector2(info.screens) * CELL)


## The screen this draws on: the UI's 640x360 frame in the game (game.gd's
## UI_SIZE, scaled to the 960x540 view), or the window it stands in alone.
func _screen() -> Rect2:
	return Rect2(Vector2.ZERO, get_parent_area_size())


func _draw_tree() -> void:
	if not is_open or world == null or world.room == null or _spiral == null:
		return
	var screen := _screen().size
	_tree.draw_rect(Rect2(Vector2.ZERO, screen), Color(BACKDROP, 1.0))
	_draw_leaves(false)
	_draw_roots(false)
	_draw_trunk()
	_draw_roots(true)
	# The far side shows through faintly, so the spiral reads as one winding climb.
	for id: String in _shown:
		_draw_room(id, false)
	for id: String in _shown:
		_draw_room(id, true)
	_draw_leaves(true)


## The trunk, lit from the left and falling into shadow, with bark that turns with it.
func _draw_trunk() -> void:
	var screen := _screen().size
	var r := SpiralMap.RADIUS * zoom
	var left := screen.x * 0.5 - r
	var head := place(Vector2(0, _spiral.top - TRUNK_PAD - INTO_CROWN)).y
	var y0 := maxf(0.0, head)
	var y1 := minf(screen.y, place(Vector2(0, _spiral.bottom + TRUNK_PAD)).y)
	if y1 <= y0:
		return
	for i in BARK.size() - 1:
		var x0: float = left + BARK_AT[i] * r * 2.0
		var x1: float = left + BARK_AT[i + 1] * r * 2.0
		_tree.draw_polygon(PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]),
			PackedColorArray([BARK[i], BARK[i + 1], BARK[i + 1], BARK[i]]))
	_draw_bark(r, y0, y1)
	# Its head and foot sink into the dark, among the leaves and between the roots.
	var foot := place(Vector2(0, _spiral.bottom + TRUNK_PAD)).y
	var fade := TRUNK_PAD * 0.9 * zoom
	var night := Color(BACKDROP, 1.0)
	_tree.draw_polygon(PackedVector2Array([Vector2(left, foot - fade), Vector2(left + r * 2.0, foot - fade), Vector2(left + r * 2.0, foot + 1.0), Vector2(left, foot + 1.0)]),
		PackedColorArray([Color(night, 0.0), Color(night, 0.0), night, night]))
	var into := INTO_CROWN * 0.8 * zoom
	_tree.draw_polygon(PackedVector2Array([Vector2(left, head - 1.0), Vector2(left + r * 2.0, head - 1.0), Vector2(left + r * 2.0, head + into), Vector2(left, head + into)]),
		PackedColorArray([night, night, Color(night, 0.0), Color(night, 0.0)]))


func _draw_bark(r: float, y0: float, y1: float) -> void:
	var screen := _screen().size
	for ridge in _bark:
		var c := cos(ridge.x + rot)
		if c < 0.05:
			continue
		var line := PackedVector2Array()
		var y := y0
		while y < y1 + 16.0:
			var at := minf(y, y1)
			var h := height + (at - screen.y * 0.5) / zoom
			line.append(Vector2(screen.x * 0.5 + r * sin(ridge.x + rot + sin(h * 0.05 + ridge.y) * 0.015), at))
			y += 16.0
		if line.size() > 1:
			_tree.draw_polyline(line, Color(0, 0, 0, 0.42 * c) if ridge.z > 0.5 else Color(0.5, 0.58, 0.44, 0.1 * c), maxf(1.0, 1.4 * c * zoom))


func _draw_roots(front: bool) -> void:
	var r := SpiralMap.RADIUS * zoom
	var mid := _screen().size.x * 0.5
	var foot := place(Vector2(0, _spiral.bottom + TRUNK_PAD)).y
	if foot - r * 0.25 > _screen().size.y:
		return
	for root in _roots:
		var a := root.x + rot
		if (cos(a) > 0.0) != front:
			continue
		var x0 := mid + r * 0.9 * sin(a)
		var x1 := mid + r * (1.0 + root.y) * sin(a)
		var w := r * 0.2 * (0.5 + 0.4 * absf(cos(a)))
		var color := Color("0d100d") if not front else Color("1c231b").lerp(Color("2f3a2b"), maxf(0.0, cos(a)))
		var over := PackedVector2Array()
		var under := PackedVector2Array()
		# Each root grows out of the bark: it takes its color over its first third.
		var colors := PackedColorArray()
		for i in 9:
			var t := i / 8.0
			var x := lerpf(x0, x1, t * t * 0.4 + t * 0.6)
			var y := foot - r * 0.12 + r * (root.z + 0.12) * t * t
			over.append(Vector2(x - w * (1.0 - t), y))
			under.append(Vector2(x + w * (1.0 - t) + 1.0, y))
			colors.append(Color(color, clampf(t * 3.0, 0.0, 1.0)))
		under.reverse()
		over.append_array(under)
		var back := colors.duplicate()
		back.reverse()
		colors.append_array(back)
		if Geometry2D.triangulate_polygon(over).size() > 0:
			_tree.draw_polygon(over, colors)


## The crown: wide in the middle and narrowing upward, its near leaves over the trunk.
func _draw_leaves(front: bool) -> void:
	var r := SpiralMap.RADIUS * zoom
	var mid := _screen().size.x * 0.5
	var foot := place(Vector2(0, _spiral.top - TRUNK_PAD)).y
	if foot + r * 0.4 < 0.0:
		return
	for leaf in _leaves:
		var a: float = leaf.a + rot
		var c := cos(a)
		if (c > 0.0) != front:
			continue
		var spread: float = sin(PI * (0.15 + 0.85 * (1.0 - leaf.up))) * leaf.out
		var at := Vector2(mid + r * (0.5 + 1.35 * spread) * sin(a), foot - leaf.up * CROWN_H * zoom + r * 0.15)
		var s: float = maxf(2.0, leaf.r * r)
		var color: Color = (leaf.color as Color).darkened(0.25 - 0.25 * c if front else 0.65)
		# A clump: a wide bar and a tall one, stepped like the game's own foliage.
		_tree.draw_rect(Rect2((at - Vector2(s, s * 0.45)).round(), Vector2(s * 2.0, s * 0.9).round()), color)
		_tree.draw_rect(Rect2((at - Vector2(s * 0.6, s * 0.75)).round(), Vector2(s * 1.2, s * 1.5).round()), color)


## Room `id` in strips that curve with the trunk: rock in its zone's color and the open
## ground of its cave dark (the minimap's shape), shaded as it turns away.
func _draw_room(id: String, front: bool) -> void:
	var r: Rect2 = _spiral.rooms[id]
	var screen := _screen().size
	var y := place(r.position).y
	var h := r.size.y * zoom
	if y > screen.y or y + h < 0.0:
		return
	var color: Color = World.ZONES.get(world.catalog[id].zone, {"color": DIM}).color
	var charted: bool = _shown[id] == "charted"
	var rock := color.darkened(0.72 if charted else 0.18)
	var open := color.darkened(0.9 if charted else 0.84)
	var tex := Minimap.shape(world, id)
	var px := Vector2(tex.get_size()) / r.size
	var wide := maxf(STRIP, STRIP_PX / zoom)
	var n := ceili(r.size.x / wide)
	for i in n:
		var u0 := i * wide
		var u1 := minf(u0 + wide, r.size.x)
		var a := place(r.position + Vector2(u0, 0))
		var b := place(r.position + Vector2(u1, 0))
		var c := (a.z + b.z) * 0.5
		if front:
			if c <= 0.02 or b.x <= a.x or b.x < 0.0 or a.x > screen.x:
				continue
			var strip := Rect2(a.x, y, b.x - a.x, h)
			var shade := (1.0 - c) * 0.7
			_tree.draw_rect(strip, rock.darkened(shade))
			_tree.draw_texture_rect_region(tex, strip, Rect2(u0 * px.x, 0, (u1 - u0) * px.x, tex.get_height()), open.darkened(shade))
		elif c < -0.03 and a.x > b.x:
			# Seen through the trunk, its west end lies to the right.
			var strip := Rect2(b.x, y, a.x - b.x, h)
			_tree.draw_rect(strip, Color(rock, 0.13))
			_tree.draw_texture_rect_region(tex, strip, Rect2(u0 * px.x, 0, (u1 - u0) * px.x, tex.get_height()), Color(open, 0.3))
	if front and not charted:
		_draw_doors(id, r)


## A gold sill at each door on the room's edge.
func _draw_doors(id: String, r: Rect2) -> void:
	var info: Dictionary = world.catalog[id]
	for n: int in info.doors:
		var d: Dictionary = info.doors[n]
		var p := place(Minimap.door_point(info, r, d))
		if p.z <= FACING:
			continue
		var k := clampf(zoom, 0.6, 2.0)
		match String(d.edge):
			"left":
				_tree.draw_rect(Rect2(p.x, p.y - 2.0 * k, maxf(1.0, 1.5 * k * p.z), 4.0 * k), DOOR)
			"right":
				_tree.draw_rect(Rect2(p.x - 1.5 * k * p.z, p.y - 2.0 * k, maxf(1.0, 1.5 * k * p.z), 4.0 * k), DOOR)
			"top":
				_tree.draw_rect(Rect2(p.x - 2.0 * k * p.z, p.y, 4.0 * k * p.z, 1.5 * k), DOOR)
			"bottom":
				_tree.draw_rect(Rect2(p.x - 2.0 * k * p.z, p.y - 1.5 * k, 4.0 * k * p.z, 1.5 * k), DOOR)
			"inner":
				_tree.draw_rect(Rect2(p.x - 1.0 * k * p.z, p.y - 1.5 * k, 2.0 * k * p.z, 3.0 * k), EDGE.darkened(0.2))


## Room `id`'s outline on the side facing you, or an empty rect when it is behind.
func face(id: String) -> Rect2:
	var r: Rect2 = _spiral.rooms[id]
	var x0 := INF
	var x1 := -INF
	var u := 0.0
	while true:
		var p := place(r.position + Vector2(u, 0))
		if p.z > 0.0:
			x0 = minf(x0, p.x)
			x1 = maxf(x1, p.x)
		if u >= r.size.x:
			break
		u = minf(u + STRIP, r.size.x)
	return Rect2(x0, place(r.position).y, x1 - x0, r.size.y * zoom) if x1 > x0 else Rect2()


func _draw_marks() -> void:
	if not is_open or world == null or world.room == null or _spiral == null:
		return
	var screen := _screen().size
	for id: String in _shown:
		var info: Dictionary = world.catalog[id]
		if _shown[id] != "charted":
			for cell: Vector2i in info.shrines:
				var sp := place(_spiral.point(id, Vector2(cell) / Vector2(info.size)))
				if sp.z > FACING:
					var rest := Rect2(Vector2(sp.x, sp.y) - Vector2(1.5, 2.5), Vector2(3, 4))
					_marks.draw_rect(rest.grow(1), OUTLINE)
					_marks.draw_rect(rest, SHRINE)
			for lock: Dictionary in MapScreen.locked_doors(info):
				var lp := place(_spiral.point(id, (Vector2(lock.cell) + Vector2(0.5, 1)) / Vector2(info.size)))
				if lp.z > FACING:
					_draw_lock(Vector2(lp.x, lp.y), lock.kind)
		if MapScreen.senses_treasure(info, _shown[id]):
			var tp := place(_spiral.point(id, Vector2(1, 0)) + Vector2(-5, 5))
			if tp.z > FACING:
				_draw_treasure(Vector2(tp.x, tp.y))
	if _shown.has(world.room.id):
		var here := face(world.room.id)
		if here.size.x > 0.0:
			_marks.draw_rect(here.grow(1), Color(CURRENT, 0.65 + 0.35 * sin(_t * 4.0)), false, 1.0)
	for p: Array in GameState.data.pins:
		var id := String(p[0])
		if not _spiral.rooms.has(id) or not world.catalog.has(id):
			continue
		var at := place(_spiral.point(id, Vector2(float(p[1]), float(p[2])) / (Vector2(world.catalog[id].size) * Room.TILE)))
		if at.z <= FACING:
			continue
		var pp := Vector2(at.x, at.y)
		_marks.draw_colored_polygon(PackedVector2Array([pp + Vector2(0, -5), pp + Vector2(3, -2), pp + Vector2(0, 1), pp + Vector2(-3, -2)]), OUTLINE)
		_marks.draw_colored_polygon(PackedVector2Array([pp + Vector2(0, -4), pp + Vector2(2, -2), pp + Vector2(0, 0), pp + Vector2(-2, -2)]), PIN)
	var hero := hero_point()
	if hero != Vector2.INF and fmod(_t, 0.6) < 0.4:
		var at := place(hero)
		# Behind the trunk the marker shows through, dimmed.
		var alpha := 1.0 if at.z > 0.0 else 0.4
		_marks.draw_rect(Rect2(at.x - 3, at.y - 5, 6, 7), Color(OUTLINE, alpha))
		_marks.draw_rect(Rect2(at.x - 2, at.y - 4, 4, 5), Color(PLAYER, alpha))
	_draw_text(screen)


func _draw_text(screen: Vector2) -> void:
	_marks.draw_rect(Rect2(0, 0, screen.x, HEADER), Color(BACKDROP, 0.88))
	_marks.draw_rect(Rect2(0, screen.y - FOOTER, screen.x, FOOTER), Color(BACKDROP, 0.88))
	# The room in the middle of the screen, or yours when there is none there.
	var id := looking_at()
	var zone: String = world.room.zone if id == "" else String(world.catalog[id].zone)
	var room_name: String = world.room.title if id == "" else String(world.catalog[id].name)
	_text(Vector2(20, 22), "MAP", 14, TEXT)
	_text(Vector2(70, 22), World.ZONES.get(zone, {}).get("name", ""), 10, DIM)
	_text(Vector2(20, screen.y - 12), room_name, 10, TEXT)
	var status := "%s   XP %d" % [GameState.rank_name(), int(GameState.data.xp)]
	if GameState.next_rank_xp() > 0:
		status += " / %d" % GameState.next_rank_xp()
	status += "   Skill points %d   %s" % [int(GameState.data.skill_points), key_line()]
	_text(Vector2(20, 40), status, 9, DIM)
	var hint := controls_line(_pad)
	_text(Vector2(screen.x - 16 - PixelFont.width(hint, 8), 20), hint, 8, DIM)
	# The legend, laid out right to left from measured widths: swatch, label, gap.
	var legend := [["Map: %s" % _button("map", _pad), Color.TRANSPARENT, Vector2.ZERO], ["You", PLAYER, Vector2(2, 2)],
		["Rest", SHRINE, Vector2(3, 4)], ["Pin: Jump (%d/%d)" % [GameState.data.pins.size(), GameState.MAX_PINS], PIN, Vector2(3, 3)]]
	legend.insert(3, ["Locked door", LOCK, Vector2(3, 5)])
	if GameState.has_skill("treasure_sense"):
		legend.insert(3, ["Treasure", TREASURE, Vector2(3, 3)])
	var lx := screen.x - 16
	for item: Array in legend:
		var label: String = item[0]
		lx -= PixelFont.width(label, 8)
		_text(Vector2(lx, screen.y - 14), label, 8, DIM)
		var swatch: Vector2 = item[2]
		if swatch != Vector2.ZERO:
			lx -= swatch.x + 4
			_marks.draw_rect(Rect2(Vector2(lx, screen.y - 15 - swatch.y), swatch), item[1])
		lx -= 14


static func _button(action: String, pad: bool) -> String:
	return Controls.button_name(action) if pad else Controls.key_name(action)


## What the buttons do here, by the names of the ones you hold.
static func controls_line(pad: bool) -> String:
	return "Move: turn and climb   %s / %s: zoom   %s: find yourself" % [_button("block", pad), _button("throw", pad), _button("attack", pad)]


## A shut key door: a little upright slab in its door's color with a gold band,
## standing on the door's floor cell.
func _draw_lock(foot: Vector2, kind: String) -> void:
	var rect := Rect2(foot - Vector2(1.5, 5), Vector2(3, 5))
	_marks.draw_rect(rect.grow(1), OUTLINE)
	_marks.draw_rect(rect, MapScreen.lock_color(kind))
	_marks.draw_rect(Rect2(rect.position + Vector2(0, 1), Vector2(3, 1)), LOCK)


## A small twinkling star at `c`, the room's top-right corner.
func _draw_treasure(c: Vector2) -> void:
	var k := 2.0 + sin(_t * 5.0)
	_marks.draw_rect(Rect2(c - Vector2(1.5, k + 1.5), Vector2(3, k * 2 + 3)), OUTLINE)
	_marks.draw_rect(Rect2(c - Vector2(k + 1.5, 1.5), Vector2(k * 2 + 3, 3)), OUTLINE)
	_marks.draw_rect(Rect2(c - Vector2(0.5, k + 0.5), Vector2(1, k * 2 + 1)), TREASURE)
	_marks.draw_rect(Rect2(c - Vector2(k + 0.5, 0.5), Vector2(k * 2 + 1, 1)), TREASURE)


func _text(pos: Vector2, s: String, size: int, color: Color) -> void:
	PixelFont.draw(_marks, pos, s, size, color, OUTLINE)


## The door keys you hold, by name ("Keys: Copper 2, Silver 1"), or "Keys: none".
static func key_line() -> String:
	var held: Array[String] = []
	for kind: String in KeyDoor.DOORS:
		if GameState.key_count(kind) > 0:
			held.append("%s %d" % [KeyDoor.label(kind), GameState.key_count(kind)])
	return "Keys: " + (", ".join(held) if not held.is_empty() else "none")
