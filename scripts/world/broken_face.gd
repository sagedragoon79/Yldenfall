class_name BrokenFace
extends Node2D
## A wall is not a ruled line (design bible 12.260, pass 837). The top of the ground has
## its mounds (`TopLip`) and every underside its broken pieces (`BrokenSoffit`), but each
## upright face still ended on the tile grid, so a room was cut out with a ruler. Now the
## zone's own wall swells past that edge into the open air:
##
## - **Roots, bark and flesh** (`StoneWall.GROWN`) come out in lips: a long swell down the
##   face that tucks back under itself, large and small by turns, with a line that wanders
##   a little between them. No lip has a flat top, so none reads as a ledge.
## - **Laid stone** stands proud block by block, on its own courses.
## - **Earth** does as roots do, with a frayed edge.
## - It is only dressing, so it stays shallow: how far it comes out follows the open air
##   across from it and the headroom over the nearest floor (`reach_cap`).
## - A secret's cover swells with the wall it hides in, on the cover, so its face is no
##   straighter than the rock beside it and fades with it.
##
## Drawn from the zone's own wall. Built when the ground changes, as a few meshes; no
## collision and no cost per frame.

const TILE := BrokenSoffit.TILE
const DENSITY := BrokenSoffit.DENSITY

## The farthest a face comes out, world px, by the open cells across from it.
const VAST := 15
const WIDE := 10
const NARROW := 5
const VAST_ROOM := 12
const WIDE_ROOM := 7
## A shaft or a passage this narrow keeps its faces whole.
const LEAST_ROOM := 3
## Within this many cells of the floor, where a body stands, it stays within `NARROW`.
const STANDING := 3
## A laid block never stands farther out than this.
const LAID := 10
## The least run of face that breaks, world px.
const LEAST_RUN := 32
## A lip's height down the face, and the face between two, world px.
const LIP := Vector2i(26, 104)
const GAP := Vector2i(6, 34)
## How far the line wanders between the lips, and how far apart its turns are.
const WANDER := 3
const TURN := 13
## How far into the wall it starts, over the wall's own dark edge.
const ROOT := 8

const BODY := 0.8
const LOW := 0.5

## Each face: {x: the edge, world px; from: its first row; east: whether the air is east of
## it; out: how far it comes out, one a row; cover: true for a secret's rows}.
var faces: Array[Dictionary] = []
## What overlaps the wall, for the room to lay over the wall's shades.
var root: Node2D
## The secrets' part, for the room to lay on their cover; null until asked for.
var cover: Node2D
var _tex: Texture2D
var _walled := false
var _meshes: Array = [null, null, null]
var _quads := 0


## How far a face may come out with `room` open cells across from it.
static func reach_cap(room: int) -> int:
	if room < LEAST_ROOM:
		return 0
	if room >= VAST_ROOM:
		return VAST
	return WIDE if room >= WIDE_ROOM else NARROW


## The upright faces: [edge x, first row, caps (one a row, world px), east]. `half` is the
## ground's half-open cells and `bare` the open cells nothing swells into.
static func face_runs(solids: Dictionary, half: Dictionary, bare: Dictionary, stops: Dictionary, size: Vector2i) -> Array:
	var out: Array = []
	for east: bool in [false, true]:
		var side := 1 if east else -1
		for x in size.x:
			var y := 0
			while y < size.y:
				if not _is_face(solids, half, size, Vector2i(x, y), side):
					y += 1
					continue
				var first := y
				var caps := PackedInt32Array()
				while y < size.y and _is_face(solids, half, size, Vector2i(x, y), side):
					var cap := _cell_cap(solids, bare, stops, size, Vector2i(x + side, y), side)
					for i in TILE:
						caps.append(cap)
					y += 1
				if caps.size() >= LEAST_RUN:
					out.append([(x + 1 if east else x) * TILE, first * TILE, _eased(caps), east])
	return out


static func _is_face(solids: Dictionary, half: Dictionary, size: Vector2i, cell: Vector2i, side: int) -> bool:
	var air := cell + Vector2i(side, 0)
	return solids.has(cell) and not half.has(cell) and not solids.has(air) and air.x >= 0 and air.x < size.x


static func _cell_cap(solids: Dictionary, bare: Dictionary, stops: Dictionary, size: Vector2i, air: Vector2i, side: int) -> int:
	if bare.has(air):
		return 0
	var room := 0
	var at := air
	while room < VAST_ROOM and at.x >= 0 and at.x < size.x and not solids.has(at):
		room += 1
		at.x += side
	var cap := reach_cap(room)
	for d in range(1, STANDING + 1):
		var under := air + Vector2i(0, d)
		if solids.has(under) or stops.has(under):
			return mini(cap, NARROW)
	return cap


## A cap comes in by one px in two rows at most, so a lip is never cut off short; both ends of
## a run meet the corner they end at.
static func _eased(caps: PackedInt32Array) -> PackedInt32Array:
	var out := caps.duplicate()
	var n := out.size()
	var far := VAST * 2
	var near := 0
	for i in n:
		near = mini(near + 1, mini(caps[i] * 2, far))
		out[i] = near
	near = 0
	for i in range(n - 1, -1, -1):
		near = mini(near + 1, out[i])
		out[i] = near / 2
	return out


## How far a grown or an earthen face comes out, one a row.
static func swell(x: int, first: int, caps: PackedInt32Array, seed_value: int, frayed: bool) -> PackedInt32Array:
	var n := caps.size()
	var share := PackedFloat32Array()
	share.resize(n)
	var s := x * 31 + first * 7 + seed_value % 9973
	var at := BrokenSoffit._between(GAP, BrokenSoffit._hash(s, 0, 51))
	var big := BrokenSoffit._hash(s, 0, 52) > 0.4
	var k := 0
	while at < n - LIP.x / 2:
		var half := (LIP.x + LIP.y) / 2
		var span := Vector2i(half, LIP.y) if big else Vector2i(LIP.x, half - 12)
		var tall := mini(BrokenSoffit._between(span, BrokenSoffit._hash(s, k, 53)), n - at)
		var deep := (0.7 + 0.3 * BrokenSoffit._hash(s, k, 54)) * (1.0 if big else 0.6)
		# It swells slowly down the face and tucks back under in a short curve.
		var peak := 0.55 + 0.25 * BrokenSoffit._hash(s, k, 55)
		for i in tall:
			var u := (i + 0.5) / tall
			share[at + i] = deep * (smoothstep(0.0, peak, u) if u < peak else sqrt(1.0 - pow((u - peak) / (1.0 - peak), 2.0)))
		at += tall + BrokenSoffit._between(GAP, BrokenSoffit._hash(s, k, 56))
		big = not big
		k += 1
	var out := PackedInt32Array()
	out.resize(n)
	for i in n:
		var y := first + i
		var t := float(y) / TURN
		var a := BrokenSoffit._hash(x, floori(t), 57)
		var b := BrokenSoffit._hash(x, floori(t) + 1, 57)
		var d := share[i] * caps[i] + lerpf(a, b, smoothstep(0.0, 1.0, t - floorf(t))) * WANDER
		if frayed:
			d += BrokenSoffit._hash(x, y / 3, 58) * 2.0
		out[i] = mini(int(d), caps[i])
	return out


## How far a laid face comes out: piers of two to nine courses, large and small by turns,
## each stepped back at its head and foot so that none ends in a ledge.
static func proud(laid: Array, x: int, first: int, caps: PackedInt32Array, seed_value: int) -> PackedInt32Array:
	var n := caps.size()
	var out := PackedInt32Array()
	out.resize(n)
	var high := float(TILE) / int(laid[0])
	var courses := roundi(n / high)
	var s := x * 31 + first * 7 + seed_value % 9973
	var c := 1 + int(BrokenSoffit._hash(s, 0, 61) * 4.0)
	var big := BrokenSoffit._hash(s, 0, 66) > 0.4
	var k := 0
	while c < courses:
		var roll := BrokenSoffit._hash(s, k, 62)
		var tall := 5 + int(roll * 5.0) if big else 2 + int(roll * 2.0)
		var far := LAID - int(BrokenSoffit._hash(s, k, 63) * 3.0) if big else 3 + int(BrokenSoffit._hash(s, k, 63) * 2.0)
		for j in mini(tall, courses - c):
			var d := far
			if big and (j == 0 or j == tall - 1):
				d = far / 2
			elif BrokenSoffit._hash(s, k * 16 + j, 64) < 0.3:
				d = maxi(d - 2, 2)  # A block not quite in line, but never gone: two gaps would run together.
			var from := roundi((c + j) * high)
			var to := mini(roundi((c + j + 1) * high), n)
			for i in range(from, to):
				d = mini(d, caps[i])
			for i in range(from, to):
				out[i] = d if d >= 2 else 0
		c += tall + 2 + int(BrokenSoffit._hash(s, k, 65) * 6.0)
		big = not big
		k += 1
	return out


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## `half` is the half-open cells, `hidden` the secrets' covers, the rest as `BrokenSoffit.setup`.
func setup(zone: String, solids: Dictionary, half: Dictionary, bare: Dictionary, stops: Dictionary, hidden: Dictionary, size: Vector2i, seed_value: int) -> void:
	faces.clear()
	_meshes = [null, null, null]
	_quads = 0
	if BrokenSoffit.breaks_in(zone):
		_walled = StoneWall.stands_in(zone)
		_tex = load(StoneWall.path(zone)) if _walled else TilesetFactory._atlas(zone)
		var laid: Array = BrokenSoffit.COURSES.get(zone, [])
		var into: Array = []
		for i in 3:
			into.append([PackedVector2Array(), PackedVector2Array(), PackedColorArray()])
		for run: Array in BrokenFace.face_runs(solids, half, bare, stops, size):
			var x: int = run[0]
			var out := BrokenFace.swell(x, run[1], run[2], seed_value, not zone in StoneWall.GROWN) if laid.is_empty() \
				else BrokenFace.proud(laid, x, run[1], run[2], seed_value)
			var wall := x / TILE - (1 if run[3] else 0)
			var under := PackedByteArray()
			for i in range(0, out.size(), TILE):
				under.append(1 if hidden.has(Vector2i(wall, (int(run[1]) + i) / TILE)) else 0)
			faces.append({"x": x, "from": run[1], "east": run[3], "out": out, "cover": under})
			_build(faces[-1], into)
		for i in 3:
			_meshes[i] = BrokenSoffit._mesh_of(into[i])
	for node: Node2D in [self, root, cover]:
		if node != null:
			node.queue_redraw()


## The part that overlaps the wall, for the room to lay over the wall's shades.
func make_root() -> Node2D:
	root = _layer("BrokenFaceRoot", 1)
	return root


## The secrets' part, for their cover.
func make_cover() -> Node2D:
	cover = _layer("BrokenFace", 2)
	return cover


func _layer(called: String, mesh: int) -> Node2D:
	var node := Node2D.new()
	node.name = called
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.draw.connect(func() -> void:
		if _meshes[mesh] != null:
			node.draw_mesh(_meshes[mesh], _tex))
	return node


func _build(face: Dictionary, into: Array) -> void:
	var out: PackedInt32Array = face.out
	var x: int = face.x
	var side := 1 if face.east else -1
	var n := out.size()
	var under: PackedByteArray = face.cover
	var i := 0
	while i < n:
		# Rows of one length are one strip, within a cell.
		var j := i + 1
		while j < n and out[j] == out[i] and j % TILE != 0:
			j += 1
		var d := out[i]
		if d > 0:
			var hid := under[i / TILE] == 1
			var air: Array = into[2] if hid else into[0]
			var wall: Array = into[2] if hid else into[1]
			var y: int = int(face.from) + i
			var tall := j - i
			_strip(wall, x - side * ROOT, x, y, tall, BODY, 0.0)
			var edge := x + side * (d - 1)
			var dark := x + side * maxi(0, d - 1 - maxi(1, d / 4))
			_strip(air, x, dark, y, tall, BODY)
			_strip(air, dark, edge, y, tall, LOW)
			_strip(air, edge, edge + side, y, tall, 0.0)
			# Where the row over or under it stops short, its end is a dark line.
			var over := out[i - 1] if i > 0 else 0
			var below := out[j] if j < n else 0
			if over < d - 1:
				_strip(air, x + side * over, edge, y, 1, 0.0)
			if below < d - 1:
				_strip(air, x + side * below, edge, y + tall - 1, 1, 0.0)
		i = j


## A strip of the zone's wall between two world x, `tall` rows from `y`, at `tone` of its
## light (0: the outline). `fade` is its opacity at `from`; it is whole at `to`.
func _strip(into: Array, from: int, to: int, y: int, tall: int, tone: float, fade := 1.0) -> void:
	if from == to:
		return
	var color := Color(tone, tone, tone) if tone > 0.0 else BrokenSoffit.LINE
	var verts: PackedVector2Array = into[0]
	var uvs: PackedVector2Array = into[1]
	var cols: PackedColorArray = into[2]
	var sheet := _tex.get_size()
	var left := mini(from, to)
	var right := maxi(from, to)
	while left < right:
		var cell := Vector2i(floori(float(left) / TILE), floori(float(y) / TILE))
		var stop := mini(right, (cell.x + 1) * TILE)
		var at := StoneWall.spot(Vector2i(left, y)) if _walled \
			else (TilesetFactory.FULL_VARIANTS[TilesetFactory.scatter(cell) % TilesetFactory.FULL_VARIANTS.size()] * TILE + Vector2i(left, y) - cell * TILE) * DENSITY
		var r := Rect2(left, y, stop - left, tall)
		for k: Vector2 in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
			var p := r.position + r.size * k
			verts.append(p)
			uvs.append((Vector2(at) + r.size * k * DENSITY) / sheet)
			cols.append(color if fade == 1.0 else Color(color, lerpf(fade, 1.0, (p.x - from) / (to - from))))
		_quads += 1
		left = stop
	into[0] = verts
	into[1] = uvs
	into[2] = cols


## How far the face whose edge is at world x `x` comes out at world y `y` (0: bare edge).
func reach_at(x: int, y: int, east: bool) -> int:
	for f: Dictionary in faces:
		var i: int = y - int(f.from)
		if f.x == x and f.east == east and i >= 0 and i < (f.out as PackedInt32Array).size():
			return f.out[i]
	return 0


func quad_count() -> int:
	return _quads


func _draw() -> void:
	if _meshes[0] != null:
		draw_mesh(_meshes[0], _tex)
