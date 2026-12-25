class_name FireSeal
extends StaticBody2D
## One tile of a fire seal (room legend `Z`, a column of three is usual, bible
## 4.5): red runic flames that block like a wall and burn whoever touches them.
## A Deluge bolt (group "water_target") douses every seal in the room for good,
## in a hiss of steam. The flames light the Haar's fog (group "light").
##
## Pass 544 (bible 12.36): the pass 540 grade called the seals "the Haar's
## stacked orange blocks". Each tile drew the same four rectangle tongues and
## a rune, so a column read as a stack of identical crates. The flames are now
## one sheet of fire painted in whole world pixels on the master palette's heat
## ramp (`cells`): the field is sampled in world coordinates, so tiles that touch
## join without a seam; only a side with no seal beside it is ragged, only the
## top of a column licks upward in tongues, and only its foot sits on a bed of
## coals. Every other tile down a seal's left edge carries one dark rune,
## ringed with gold heat, from a set of three. It steps at `STEP_FPS`, like hand-drawn frames.
##
## Pass 549 (bible 12.40): the pass 545 grade said the seals "cast no glow on
## the walls and floor around them". A seal now casts warm pools (RoomLight) onto
## the stone and floor around it, from tiles down its leftmost column: the middle tile of a short column, every third tile of
## a tall one, so a column of three never stacks three pools. The pools alone
## are too soft to read on dark stone, so each tile also throws a pixel halo of
## heat (`halo_cells`) off its open sides: additive, stepped through a 4 x 4
## ordered dither in 2-pixel blocks, out to `HALO` pixels, shallower onto the
## floor. Douse it and the pools and the halo go out with the fire.
##
## Pass 552 (bible 12.42): the pass 550 grade called the Proving Scar's tall
## seal "a flat noisy rectangle with no glow falloff". Two octaves of round
## noise drove the whole ramp inside the sheet, so a wide seal was mottled like
## lava, with no up or down. The inside is now drawn by tall licks (`lick`, a
## field stretched six to one up the column) over a steady core, with the round
## noise only breaking their edges; the heat banks down a tone toward the top
## of a tall seal, and the halo reaches `HALO` 32 px, bright against the flames
## and falling away on a curve.
##
## Pass 619 (bible 12.96): the pass 615 grade called the Marsh Road's seal "a
## lava column: a saturated orange strip with no glow falloff onto what is
## round it". The halo tints the air, and the Haar's fog drinks most of it; the
## stone that stands against the fire stayed as dark as the stone across the
## room. A seal now lights the faces of the solid ground that look at it
## (`lit_cells`): the floor's top beside its foot, the underside of the arch
## over it and a wall beside it take a hot edge, gold on the lip and red a
## pixel or two into the stone, stepping down along the face out to `LIT_REACH`.
## And embers (`embers`) rise off its open sides and die a tone at a time, so
## the fire is seen to give something off.

## Damage for touching the flames, and how often they can burn you.
## What its blow is made of (design bible 5.6).
const DAMAGE_KIND := DamageKind.FIRE
const BURN := 10
const BURN_EVERY := 0.6
const DOUSE_TIME := 0.7
## The fire, coolest to white heat (red-1 to red-4, gold-4, gold-5, gold-7).
const HEAT: Array[Color] = [Color("501623"), Color("861d25"), Color("c02a20"), Color("e55439"), Color("f0c02e"), Color("edce6e"), Color("f7f1de")]
## The rune, burnt dark into the fire (red-0).
const RUNE := Color("1f0a11")
## The coal bed at a column's foot (bark-1, red-0) and its scorched socket (ash-0 to ash-2).
const COAL := Color("48201e")
const ASH: Array[Color] = [Color("161413"), Color("363330"), Color("58544c")]
## Steam off doused flames (stone-6, stone-7).
const STEAM: Array[Color] = [Color("cec5d3"), Color("ece8ed")]
## Every tone above, for the palette test.
const TONES := [HEAT[0], HEAT[1], HEAT[2], HEAT[3], HEAT[4], HEAT[5], HEAT[6], RUNE, COAL, ASH[0], ASH[1], ASH[2], STEAM[0], STEAM[1]]
## The flames' frames per second.
const STEP_FPS := 10.0
## How far the top of a column licks above its tile, at most.
const TONGUE := 5
## Which sides have a seal beside them (bits of `open`'s complement).
const UP := 1
const DOWN := 2
const LEFT := 4
const RIGHT := 8
## Three runes, 5 x 7, one per tile by its place in the column.
const RUNES := [
	["..#..", ".###.", "#.#.#", "..#..", "..#..", ".#.#.", "#...#"],
	["#...#", ".#.#.", "..#..", ".###.", "..#..", ".#.#.", "#...#"],
	["..#..", "#.#.#", ".###.", "..#..", ".###.", "#.#.#", "..#.."],
]

## The flag that remembers the room's seals went out: "seal:<room id>".
var flag_id := ""
var doused := false
## The fog pocket each tile clears (the Haar): wide enough that the warm pool
## around the seal shows through the murk.
var light_radius := 40.0
## The warm pool the seal casts (RoomLight): the heat ramp's red-orange.
var glow_color := HEAT[3]
## The pool's reach: none on every tile but the seal's anchor (`glow_anchor`),
## so one seal casts one pool.
var glow_radius: float:
	get:
		return glow_reach(glow_anchor(), column_length())
## Where the pool sits: the middle of the seal, across its columns and down its height.
var glow_offset: Vector2:
	get:
		var wide := _run(Vector2(16, 0)) if is_inside_tree() else 0
		return Vector2(8.0 * wide, 8.0 if column_length() == 2 else 0.0)
## 0 burning, 1 out.
var _t := 0.0
var _burn_cd := 0.0
var _shape: CollisionShape2D
var _halo: Node2D
## Every tile of a seal keeps the same time, so the licks cross the seams whole.
var _clock := 0.0
var _step := -1
## The sides with a seal beside them (UP | DOWN | LEFT | RIGHT), found on the first draw.
var _joined := -1
## Tiles of seal above this one, found on the first draw (the heat's bank).
var _above := -1


func _ready() -> void:
	collision_layer = Player.LAYER_WORLD
	collision_mask = 0
	add_to_group("fire_seal")
	add_to_group("water_target")
	add_to_group("light")
	add_to_group(RoomLight.GROUP)
	_shape = CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(16, 16)
	_shape.shape = rect
	add_child(_shape)
	_halo = Halo.new()
	_halo.seal = self
	add_child(_halo)
	if flag_id != "" and GameState.flag(flag_id):
		_go_out(true)


## A Deluge bolt struck this tile: every seal in the room goes out and stays out.
func douse() -> void:
	if doused:
		return
	if flag_id != "":
		GameState.set_flag(flag_id)
	for s in get_tree().get_nodes_in_group("fire_seal"):
		(s as FireSeal)._go_out(false)
	Sfx.play("douse", 0.0)
	Feel.add_trauma(0.15)


func _go_out(instant: bool) -> void:
	if doused:
		return
	doused = true
	_t = 1.0 if instant else 0.0
	_shape.set_deferred("disabled", true)
	remove_from_group("water_target")
	remove_from_group("light")
	remove_from_group(RoomLight.GROUP)
	if _halo != null:
		_halo.visible = false
	if is_inside_tree():
		RoomLight.refresh(get_tree())
	queue_redraw()


func _physics_process(delta: float) -> void:
	_clock += delta
	var step := int(_clock * STEP_FPS)
	if doused:
		if _t < 1.0:
			_t = minf(1.0, _t + delta / DOUSE_TIME)
			queue_redraw()
		return
	if step != _step:
		_step = step
		queue_redraw()
		_halo.modulate.a = halo_flicker(global_position, step)
	_burn_cd -= delta
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null or p.dead or _burn_cd > 0.0:
		return
	if p.body_rect().grow(1.5).intersects(Rect2(global_position - Vector2(8, 8), Vector2(16, 16))):
		if p.receive_attack(BURN, self, false) != "":
			_burn_cd = BURN_EVERY


## The sides of this tile that touch another seal tile.
func joined() -> int:
	var bits := 0
	for s in get_tree().get_nodes_in_group("fire_seal"):
		if s == self:
			continue
		var d: Vector2 = (s as Node2D).global_position - global_position
		if d.distance_to(Vector2(0, -16)) < 2.0:
			bits |= UP
		elif d.distance_to(Vector2(0, 16)) < 2.0:
			bits |= DOWN
		elif d.distance_to(Vector2(-16, 0)) < 2.0:
			bits |= LEFT
		elif d.distance_to(Vector2(16, 0)) < 2.0:
			bits |= RIGHT
	return bits


## How far the heat halo reaches past a seal's open sides, and onto the floor.
const HALO := 32
const HALO_FLOOR := 6
## The halo's alpha where it meets the flames.
const HALO_PEAK := 0.42
## The falloff's curve: above 1 the halo is bright at the flames and thins out
## in a long tail, as light does, rather than fading on a straight line.
const HALO_CURVE := 1.7
## The 4 x 4 ordered dither, 0 to 15.
const BAYER: Array[int] = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]


## The heat halo a tile throws, local cell to alpha: every pixel within `HALO`
## of the tile on a side with no seal beside it (corners only where both sides
## are open; below only at a column's foot, and only `HALO_FLOOR` deep), the
## alpha falling with distance in four steps dithered in 2-pixel blocks of
## world pixels, so neighbouring tiles join without a seam.
static func halo_cells(origin: Vector2, joined: int) -> Dictionary:
	var px := {}
	var ox := roundi(origin.x)
	var oy := roundi(origin.y)
	for y in range(-8 - HALO, 8 + HALO_FLOOR):
		for x in range(-8 - HALO, 8 + HALO):
			var dx := 0
			var dy := 0
			if x < -8:
				if joined & LEFT != 0:
					continue
				dx = -8 - x
			elif x > 7:
				if joined & RIGHT != 0:
					continue
				dx = x - 7
			if y < -8:
				if joined & UP != 0:
					continue
				dy = -8 - y
			elif y > 7:
				if joined & DOWN != 0:
					continue
				dy = y - 7
			if dx == 0 and dy == 0:
				continue
			var reach := float(HALO_FLOOR if dy > 0 and y > 7 else HALO)
			var t := 1.0 - sqrt(float(dx * dx + dy * dy)) / reach
			if t <= 0.0:
				continue
			t = pow(t, HALO_CURVE)
			var cx := posmod(floori((ox + x) / 2.0), 4)
			var cy := posmod(floori((oy + y) / 2.0), 4)
			var level := floorf(t * 4.0 + (BAYER[cy * 4 + cx] + 0.5) / 16.0) / 4.0
			if level > 0.0:
				px[Vector2i(x, y)] = HALO_PEAK * level
	return px


static var _halo_runs := {}


## `halo_cells` as runs of one alpha along each row, [Rect2, Color] pairs. The halo
## turns only on the tile's joined sides and where it stands on the dither's 8 px
## beat, so tiles alike in both share one: worked out for each of the Proving Scar's
## fourteen, it was a quarter of that room's first frame (pass 798).
static func halo_runs(origin: Vector2, joined: int) -> Array:
	var key := Vector3i(posmod(roundi(origin.x), 8), posmod(roundi(origin.y), 8), joined)
	if _halo_runs.has(key):
		return _halo_runs[key]
	var cells := halo_cells(origin, joined)
	var out: Array = []
	for y in range(-8 - HALO, 8 + HALO_FLOOR):
		var start := 0
		var a := 0.0
		for x in range(-8 - HALO, 9 + HALO):
			var b: float = cells.get(Vector2i(x, y), 0.0)
			if b == a:
				continue
			if a > 0.0:
				out.append([Rect2(start, y, x - start, 1), Color(HEAT[3], a)])
			start = x
			a = b
	_halo_runs[key] = out
	return out


## The halo's breath at frame `step`: it swells and dips with the fire, each
## seal tile a little out of step.
static func halo_flicker(origin: Vector2, step: int) -> float:
	return 0.82 + 0.18 * hash01(roundi(origin.x / 16.0), roundi(origin.y / 16.0), floori(step / 2.0) + 11)


## How far along the stone a seal's light runs, in pixels from the tile.
const LIT_REACH := 44
## How many pixels into the stone the lit edge goes, and each one's share of the lip's light.
const LIT_DEPTH: Array[float] = [1.0, 0.7, 0.45, 0.28, 0.15]
## The lip's alpha against the flames (added light, so it tints and never covers).
const LIT_PEAK := 0.9
## The steps the light falls through along a face.
const LIT_STEPS := 4
## How far a face may sit past the middle of the fire and still look at it: half
## a tile, so the stone flush over or under a column is lit by its ragged side.
const LIT_FLUSH := 8.0
const FACES: Array[Vector2i] = [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]


## The light a tile lays on the solid ground round it, local cell to colour
## (its alpha is the light): `solid` answers for a cell counted in tiles from
## this one, so (0, 1) is the cell under it. A solid cell's face is lit when the
## cell beyond it is open and the face looks at the fire; the light is whole on
## the lip, less on the pixels behind it, and steps down with distance from
## the tile. As with the halo, a tile lights nothing past a side that has a
## seal beside it, so a column's tiles never light one pixel twice.
static func lit_cells(joined: int, solid: Callable) -> Dictionary:
	var px := {}
	var span := ceili(LIT_REACH / 16.0)
	for j in range(-span, span + 1):
		# A tile lights nothing past a joined side, so those cells are never asked about.
		if (j < 0 and joined & UP != 0) or (j > 0 and joined & DOWN != 0):
			continue
		for i in range(-span, span + 1):
			if (i < 0 and joined & LEFT != 0) or (i > 0 and joined & RIGHT != 0):
				continue
			if (i == 0 and j == 0) or not solid.call(Vector2i(i, j)):
				continue
			var x0 := i * 16 - 8
			var y0 := j * 16 - 8
			for face: Vector2i in FACES:
				if solid.call(Vector2i(i, j) + face):
					continue
				# The face's line, and whether the fire is on its open side.
				if face.y < 0 and 0.0 > float(y0) + LIT_FLUSH:
					continue
				if face.y > 0 and 0.0 < float(y0 + 16) - LIT_FLUSH:
					continue
				if face.x < 0 and 0.0 > float(x0) + LIT_FLUSH:
					continue
				if face.x > 0 and 0.0 < float(x0 + 16) - LIT_FLUSH:
					continue
				for along in 16:
					for k in LIT_DEPTH.size():
						var c := Vector2i(x0 + along, y0 + k)
						if face.y > 0:
							c = Vector2i(x0 + along, y0 + 15 - k)
						elif face.x < 0:
							c = Vector2i(x0 + k, y0 + along)
						elif face.x > 0:
							c = Vector2i(x0 + 15 - k, y0 + along)
						var dx := 0
						var dy := 0
						if c.x < -8:
							if joined & LEFT != 0:
								continue
							dx = -8 - c.x
						elif c.x > 7:
							if joined & RIGHT != 0:
								continue
							dx = c.x - 7
						if c.y < -8:
							if joined & UP != 0:
								continue
							dy = -8 - c.y
						elif c.y > 7:
							if joined & DOWN != 0:
								continue
							dy = c.y - 7
						var t := 1.0 - sqrt(float(dx * dx + dy * dy)) / float(LIT_REACH)
						if t <= 0.0:
							continue
						var level := ceilf(t * LIT_STEPS) / LIT_STEPS
						# The deepest pixels show only close to the fire.
						if k >= 2 and level < 0.25 * float(k):
							continue
						var a := LIT_PEAK * level * LIT_DEPTH[k]
						var was: Color = px.get(c, Color(0, 0, 0, 0))
						if a > was.a:
							var lip: Color = HEAT[4] if k == 0 else HEAT[3]
							px[c] = Color(lip.r, lip.g, lip.b, a)
	return px


## Embers off each open side of a tile, and how many frames one lives.
const EMBERS := 2
const EMBER_LIFE := 14
## How far an ember climbs and drifts out in its life, in pixels.
const EMBER_RISE := 26.0
const EMBER_DRIFT := 7.0
## An ember's tone by its age: gold, then down the reds as it dies.
const EMBER_TONES: Array[int] = [5, 4, 3, 3, 2, 1]


## The embers a tile gives off at frame `step`, local cell to colour: one pixel
## each, born at an open side, climbing and drifting out from the fire, cooling
## down the heat ramp and gone after `EMBER_LIFE` frames. A side with a seal
## beside it gives none.
static func embers(origin: Vector2, step: int, joined: int) -> Dictionary:
	var px := {}
	var ox := roundi(origin.x / 16.0)
	var oy := roundi(origin.y / 16.0)
	for side: int in [LEFT, RIGHT]:
		if joined & side != 0:
			continue
		var out := -1 if side == LEFT else 1
		for i in EMBERS:
			var which := i * 2 + (0 if side == LEFT else 1)
			var shift := floori(hash01(ox, oy, 31 + which) * EMBER_LIFE)
			var age := posmod(step + shift, EMBER_LIFE)
			var born := floori((step + shift) / float(EMBER_LIFE))
			# A third of the lives are skipped, so the embers come unevenly.
			if hash01(ox + born, oy, 47 + which) < 0.34:
				continue
			var t := float(age) / float(EMBER_LIFE)
			var start_y := -7.0 + 14.0 * hash01(ox, oy + born, 53 + which)
			var sway := sin(float(age) * 0.9 + float(which)) * 1.2
			var x := (7 if side == RIGHT else -8) + out * roundi(1.0 + EMBER_DRIFT * t + sway)
			var y := roundi(start_y - EMBER_RISE * t * (0.7 + 0.3 * t))
			px[Vector2i(x, y)] = HEAT[EMBER_TONES[mini(EMBER_TONES.size() - 1, floori(t * EMBER_TONES.size()))]]
	return px


## The light this tile lays on the room's stone (`lit_cells`): none outside a room.
func lit() -> Dictionary:
	var room := get_parent() as Room
	if room == null:
		return {}
	var at := position
	return lit_cells(joined(), func(c: Vector2i) -> bool: return room.is_solid_at(at + Vector2(c * 16)))


## The heat halo, drawn once (additive, behind the flames, over the stone);
## only its alpha breathes. It carries the light on the stone too (`lit_cells`).
class Halo extends Node2D:
	var seal: FireSeal

	func _ready() -> void:
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = mat
		show_behind_parent = true

	func _draw() -> void:
		for run: Array in FireSeal.halo_runs(seal.global_position, seal.joined()):
			draw_rect(run[0], run[1])
		var lit := seal.lit()
		for c: Vector2i in lit:
			draw_rect(Rect2(c.x, c.y, 1, 1), lit[c])


## Seal tiles in a touching run from this one, a tile at a time along `step`.
func _run(step: Vector2) -> int:
	var n := 0
	var at := position
	while true:
		at += step
		var found := false
		for s in get_tree().get_nodes_in_group("fire_seal"):
			if s != self and (s as Node2D).global_position.distance_to(at) < 2.0:
				found = true
				break
		if not found:
			return n
		n += 1
	return n


## How many tiles tall this tile's column is.
func column_length() -> int:
	if not is_inside_tree():
		return 1
	return 1 + _run(Vector2(0, -16)) + _run(Vector2(0, 16))


## Whether this tile casts one of its seal's pools: in the leftmost column, the
## middle tile of a short column (the upper of two), and every third tile down a
## tall one (`POOL_EVERY`), so a tall seal lights its whole height without a
## pool on every tile.
func glow_anchor() -> bool:
	if not is_inside_tree() or doused:
		return false
	if joined() & LEFT != 0:
		return false
	return anchor_at(_run(Vector2(0, -16)), column_length())


## Tiles between the pools down a tall seal.
const POOL_EVERY := 3


## Whether the tile `above` tiles below a column's top casts a pool, in a
## column `tiles` tall.
static func anchor_at(above: int, tiles: int) -> bool:
	if tiles <= POOL_EVERY:
		return above == floori((tiles - 1) / 2.0)
	return posmod(above, POOL_EVERY) == 1


## A pool's reach: a short column's one pool grows with it; a tall seal's
## spaced pools are all one size.
static func glow_reach(anchor: bool, tiles: int) -> float:
	if not anchor:
		return 0.0
	return 40.0 + 14.0 * float(mini(tiles, POOL_EVERY))


func _draw() -> void:
	if _joined < 0:
		_joined = joined()
	var step := int(_clock * STEP_FPS)
	if _above < 0:
		_above = _run(Vector2(0, -16))
	var px := cells(global_position, step, _joined, _t if doused else 0.0, float(_above))
	# Draw each row as runs of one colour.
	var clear := Color(0, 0, 0, 0)
	for y in range(-8 - TONGUE - (30 if doused else 0), 8):
		var start := 0
		var col := clear
		for x in range(-8, 9):
			var c2: Color = px.get(Vector2i(x, y), clear) if x < 8 else clear
			if c2 == col:
				continue
			if col.a > 0.0:
				draw_rect(Rect2(start, y, x - start, 1), col)
			start = x
			col = c2
	if not doused:
		var sparks := embers(global_position, step, _joined)
		for c: Vector2i in sparks:
			draw_rect(Rect2(c.x, c.y, 1, 1), sparks[c])


## An integer hash, 0 to 1.
static func hash01(a: int, b: int, c: int = 0) -> float:
	var h := (a * 374761393 + b * 668265263 + c * 2147483647) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	h = h ^ (h >> 16)
	return float(h & 0xffff) / 65535.0


## Smooth value noise on an integer lattice, 0 to 1.
static func vnoise(x: float, y: float, layer: int = 0) -> float:
	var ix := floori(x)
	var iy := floori(y)
	var fx := x - ix
	var fy := y - iy
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	var a := hash01(ix, iy, layer)
	var b := hash01(ix + 1, iy, layer)
	var c := hash01(ix, iy + 1, layer)
	var d := hash01(ix + 1, iy + 1, layer)
	return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fy)


## Where the heat steps from one ramp tone to the next.
const STEPS: Array[float] = [0.28, 0.4, 0.52, 0.64, 0.76, 0.88]
## The flame field, sampled once: two octaves of value noise that tile every
## `FIELD_W` by `FIELD_H` world pixels, so a seal reads it rather than
## computing noise for every pixel every frame (pass 544, the frame budget).
const FIELD_W := 50
const FIELD_H := 100
static var _field := PackedFloat32Array()
static var _licks := PackedFloat32Array()
## How much of the inside's heat the tall licks carry, and how much the round
## noise that breaks their edges.
const LICK_GAIN := 0.42
const GRAIN_GAIN := 0.2
## The inside's steady heat, and what the deepest part of a wide seal adds.
const CORE_HEAT := 0.68
const CORE_DEEP := 0.08
## How much cooler the top tile of a column burns than its foot, across `BANK` tiles.
const BANK_COOL := 0.1
const BANK := 4.0
## How much cooler the fire burns at an open side than `RIM` pixels in, so a
## column has a gold spine and red flanks: a round body, not a flat sheet.
const RIM_COOL := 0.24
const RIM := 7.0


## How much cooler the fire burns `d` pixels in from an open side: nothing at
## the ragged edge itself (it keeps its shape), most a few pixels in, and
## nothing again by `RIM`, where the spine is.
static func rim_cool(d: float) -> float:
	if d > 90.0:
		return 0.0
	return RIM_COOL * clampf(d / 2.5, 0.0, 1.0) * (1.0 - clampf(d / RIM, 0.0, 1.0))


## The tone for a heat from 0 to 1, or clear below the flame's edge.
static func tone(h: float) -> Color:
	if h < 0.16:
		return Color(0, 0, 0, 0)
	for i in STEPS.size():
		if h < STEPS[i]:
			return HEAT[i]
	return HEAT[6]


## Value noise whose lattice wraps every `wx` by `wy` cells, 0 to 1.
static func vnoise_wrap(x: float, y: float, layer: int, wx: int, wy: int) -> float:
	var ix := floori(x)
	var iy := floori(y)
	var fx := x - ix
	var fy := y - iy
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	var a := hash01(posmod(ix, wx), posmod(iy, wy), layer)
	var b := hash01(posmod(ix + 1, wx), posmod(iy, wy), layer)
	var c := hash01(posmod(ix, wx), posmod(iy + 1, wy), layer)
	var d := hash01(posmod(ix + 1, wx), posmod(iy + 1, wy), layer)
	return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fy)


## The flame field at a world pixel (x) and a rise (y), 0 to 1.
static func field(x: int, y: int) -> float:
	if _field.is_empty():
		_field.resize(FIELD_W * FIELD_H)
		for fy in FIELD_H:
			for fx in FIELD_W:
				# 0.32 and 0.7 across 50 pixels, 0.16 and 0.4 down 100: whole lattices, so it tiles.
				_field[fy * FIELD_W + fx] = vnoise_wrap(fx * 0.32, fy * 0.16, 1, 16, 16) * 0.65 + vnoise_wrap(fx * 0.7, fy * 0.4, 2, 35, 40) * 0.35
	return _field[posmod(y, FIELD_H) * FIELD_W + posmod(x, FIELD_W)]


## The lick field at a world pixel (x) and a rise (y), 0 to 1: the same noise
## stretched six to one up the column, so the fire inside a seal runs in tall
## tongues, and it tiles like `field`.
static func lick(x: int, y: int) -> float:
	if _licks.is_empty():
		_licks.resize(FIELD_W * FIELD_H)
		for fy in FIELD_H:
			for fx in FIELD_W:
				# 0.36 across 50 pixels (18 lattices), 0.06 and 0.12 down 100 (6 and 12).
				_licks[fy * FIELD_W + fx] = vnoise_wrap(fx * 0.36, fy * 0.06, 6, 18, 6) * 0.7 + vnoise_wrap(fx * 0.72, fy * 0.12, 7, 36, 12) * 0.3
	return _licks[posmod(y, FIELD_H) * FIELD_W + posmod(x, FIELD_W)]


## How far a tile sits below its column's top, in tiles, for the heat's bank:
## 0 at the top. Static callers (tests) pass it; a tile in a room counts it.
static func bank(above: float) -> float:
	return BANK_COOL * (1.0 - clampf(above / BANK, 0.0, 1.0))


## Whether a tile carries a rune: the leftmost tile of a seal, every other
## row, so a column holds a few runes rather than a grid of them.
static func has_rune(origin: Vector2, joined: int) -> bool:
	return joined & LEFT == 0 and posmod(floori(origin.y / 16.0), 2) == 0


## The tile's pixels at frame `step`: local cell (from the tile's center, the
## tile spanning -8 to 7) to colour. `origin` is the tile's world position,
## `joined` the sides with a seal beside it, `out` 0 burning to 1 doused.
static func cells(origin: Vector2, step: int, joined: int, out: float = 0.0, above: float = BANK) -> Dictionary:
	var px := {}
	var ox := roundi(origin.x)
	var oy := roundi(origin.y)
	var top := joined & UP == 0
	var foot := joined & DOWN == 0
	if out >= 1.0:
		# Out: a scorched socket of ash at the column's foot, nothing else.
		if foot:
			for x in range(-8, 8):
				var r := hash01(ox + x, oy, 7)
				var hgt: int = (1 + int(r * 3.0)) if absi(x) < 7 else 1
				for k in hgt:
					px[Vector2i(x, 7 - k)] = ASH[0] if k == 0 else (ASH[2] if r > 0.8 and k == hgt - 1 else ASH[1])
		return px
	var lo := -8 - (TONGUE if top else 0)
	var lift := floori(step * 1.5)
	var reaches := PackedFloat32Array()
	if top:
		reaches.resize(16)
		for x in range(-8, 8):
			reaches[x + 8] = vnoise((ox + x) * 0.38, float(step) * 0.35, 4)
	for y in range(lo, 8):
		var wy := oy + y
		# Each open side rags on its own.
		var rag_l := vnoise(float(wy) * 0.45 + float(step) * 0.9, float(ox) * 0.05, 3) * 3.0
		var rag_r := vnoise(float(wy) * 0.45 + float(step) * 0.9, float(ox) * 0.05 + 7.3, 3) * 3.0
		for x in range(-8, 8):
			var wx := ox + x
			# The fire rises: the field scrolls up a pixel and a half a frame.
			var n := field(wx, wy + lift)
			# Deeper from an open side is hotter.
			var d := 99.0
			if joined & LEFT == 0:
				d = minf(d, float(x + 8) - rag_l)
			if joined & RIGHT == 0:
				d = minf(d, float(7 - x) - rag_r)
			var side := clampf((d + 1.5) / 4.0, -1.0, 1.0)
			# Inside: tall licks over a steady core, the round noise only breaking
			# their edges. At an open side the round noise still rags the flame.
			var inside := clampf((d - 1.0) / 3.0, 0.0, 1.0)
			var deep := clampf((d - 2.5) / 6.0, 0.0, 1.0) if d < 90.0 else 1.0
			var rise := lick(wx, wy + floori(step * 2.5))
			var h_edge := 0.12 + 0.6 * side + 0.7 * (n - 0.5)
			var h_core := CORE_HEAT + CORE_DEEP * deep + LICK_GAIN * (rise - 0.5) + GRAIN_GAIN * (n - 0.5) - bank(above + float(y + 8) / 16.0)
			var h := lerpf(h_edge, h_core, inside) - rim_cool(d)
			if y < -8:
				# Tongues above the column: each lick has its own height this frame.
				var reach := 3.0 + TONGUE * 0.9 * reaches[x + 8] * side
				var up := float(-8 - y)
				if up > reach:
					continue
				h -= 0.55 * up / maxf(reach, 1.0)
			if foot and y >= 6:
				# The coal bed the column stands on.
				var r := hash01(wx, wy, 5 + floori(step / 4.0))
				px[Vector2i(x, y)] = HEAT[3] if r > 0.86 else (HEAT[1] if r > 0.55 else COAL)
				continue
			h -= out * 1.1
			var c := tone(h + (hash01(wx, wy, step) - 0.5) * 0.06)
			if c.a > 0.0:
				px[Vector2i(x, y)] = c
	if out <= 0.0:
		if not has_rune(origin, joined):
			return px
		# The rune, burnt dark into the fire, ringed with gold heat that pulses.
		var glyph: Array = RUNES[posmod(floori(origin.y / 16.0) + floori(origin.x / 16.0), RUNES.size())]
		var ring := HEAT[5] if posmod(step, 8) < 4 else HEAT[4]
		for gy in glyph.size():
			var line: String = glyph[gy]
			for gx in line.length():
				if line[gx] != "#":
					continue
				for o: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
					px[Vector2i(gx - 2, gy - 4) + o] = ring
		for gy in glyph.size():
			var line: String = glyph[gy]
			for gx in line.length():
				if line[gx] == "#":
					px[Vector2i(gx - 2, gy - 4)] = RUNE
	else:
		# Steam rises off the dying flames.
		for i in 4:
			var sx := -5 + i * 3 + roundi(sin(float(step) * 0.6 + i) * 2.0)
			var sy := -6 - roundi(out * 18.0) - (i % 2) * 4
			var puff := STEAM[1] if out < 0.5 else STEAM[0]
			for q in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, -1)]:
				if out < 0.85 or hash01(i, q.x, q.y) > 0.5:
					px[Vector2i(sx, sy) + q] = puff
	return px
