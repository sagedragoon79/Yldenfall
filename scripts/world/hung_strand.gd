class_name HungStrand
extends RefCounted
## What a hung deck hangs in where the zone grows or builds its own hold (design
## bible 12.205, pass 783). The pass 780 grade read "the same rope-hung trays in
## every zone": the rigs over the decks differed (12.148), but the Heartwood, the
## Boughs and the Haar all still hung a tray from a triangle of two ropes. Their
## decks now hang by each end, and the two ends are never a matched pair:
##
## - "root" (the Heartwood): a living root comes down through the roof, wandering
##   and shedding rootlets, and curls in under the deck. One is stout, one lean.
## - "vine" (the High Boughs): lianas in leaf, one of two strands twisted together
##   and one a single thin runner, their tails trailing under the deck.
## - "timber" (the Haar): squared drop posts from a bolted head, strapped with iron
##   and kneed in to the deck. Some have snapped, and are spliced with rope.
##
## Drawn in whole world pixels (12.186) and baked to one texture a hanger.
## Dressing only: collision is untouched.

const STYLES := ["root", "vine", "timber"]
## Tones, lit to dark, then the outline: all master palette values.
const ROOT := ["8a6e56", "634a41", "48201e", "1c0d0f"]
const VINE := ["728061", "4f5c47", "2f392d", "121613"]
const LEAF := ["74cd51", "2b782c", "1e4825"]
## A leaf column by column from its stalk: its first and last rows (the last not drawn), below the stalk's.
const LEAF_SHAPES := [[Vector2i(-1, 1), Vector2i(-2, 2), Vector2i(-2, 3), Vector2i(-1, 3), Vector2i(1, 3)],
	[Vector2i(-1, 1), Vector2i(-1, 3), Vector2i(0, 4), Vector2i(2, 4)]]
const TIMBER := ["8a6e56", "634a41", "48201e", "3c2c2a"]
const IRON := ["797767", "363330"]
const FLAX := ["cd8c51", "783c2b"]
## The most a root or a vine wanders off its line, world px: a deck's hangers stand
## `PlankSupports.INSET` in from its ends, so nothing strays far past them.
const WANDER := 3.0
## How far a root's foot curls in under its deck, world px.
const CURL := 13.0
## A stout timber post's width (the lean one is a pixel less), the gap between its iron straps, and the height a snapped one needs.
const POST := 5
const STRAP := 48
const SNAP_MIN := 56.0
const SNAP := 12


## The pixels of a hanger at `x` from `top` down to its deck's `foot`: world cell -> hex tone.
## `side` is the deck's end it holds (-1 left, 1 right, 0 a lone hanger).
static func pixels(style: String, x: float, top: float, foot: float, side: int, seed_value: int) -> Dictionary:
	match style:
		"root":
			return _root(x, top, foot, side, seed_value)
		"vine":
			return _vine(x, top, foot, side, seed_value)
	return _timber(x, top, foot, side, seed_value)


## Whether the hanger at the deck's `side` is its stouter one. One end of every deck is.
static func stout(side: int, seed_value: int) -> bool:
	return side == 0 or (side == 1) == (_hash(seed_value, 1) < 0.5)


## Whether a timber post `rise` long has snapped: about one deck in two has one, never both its ends.
static func has_snapped(side: int, rise: float, seed_value: int) -> bool:
	return side != 0 and rise >= SNAP_MIN and not stout(side, seed_value) and _hash(seed_value, 2) < 0.5


## {texture, origin} of `px`; a hanger with nothing over it (`anchored` false) fades out toward its top.
static func bake(px: Dictionary, anchored: bool) -> Dictionary:
	if px.is_empty():
		return {}
	var box := Rect2i(px.keys()[0], Vector2i.ONE)
	for c: Vector2i in px:
		box = box.expand(c).expand(c + Vector2i.ONE)
	var img := Image.create_empty(box.size.x, box.size.y, false, Image.FORMAT_RGBA8)
	for c: Vector2i in px:
		var col := Color(String(px[c]))
		if not anchored:
			col.a = clampf(float(c.y - box.position.y) / box.size.y * 1.5, 0.0, 1.0)
		img.set_pixelv(c - box.position, col)
	return {"texture": ImageTexture.create_from_image(img), "origin": Vector2(box.position)}


static func _hash(a: int, b: int) -> float:
	return float(absi(hash(Vector2i(a, b))) % 10007) / 10007.0


## How far a strand has wandered off its line at `y`: nothing at either end.
static func _wander(y: float, top: float, foot: float, seed_value: int, side: int) -> float:
	var t := clampf((y - top) / maxf(foot - top, 1.0), 0.0, 1.0)
	var phase := _hash(seed_value, 10 + side) * TAU
	var free := minf(1.0, minf(t, 1.0 - t) * (foot - top) / 24.0)
	return WANDER * free * (0.65 * sin(y * 0.071 + phase) + 0.35 * sin(y * 0.163 + phase * 2.0))


## Adds the cells within `r` of `p` to `body`.
static func _stamp(body: Dictionary, p: Vector2, r: float) -> void:
	for cy in range(floori(p.y - r), ceili(p.y + r) + 1):
		for cx in range(floori(p.x - r), ceili(p.x + r) + 1):
			if Vector2(cx + 0.5, cy + 0.5).distance_to(p) <= r:
				body[Vector2i(cx, cy)] = true


## A body's cells in `tones`: lit on the left, shaded on the right, outlined all round.
static func _shade(body: Dictionary, tones: Array) -> Dictionary:
	var out := {}
	for c: Vector2i in body:
		var left := body.has(c + Vector2i.LEFT)
		var right := body.has(c + Vector2i.RIGHT)
		out[c] = tones[0] if not left and right else (tones[2] if not right else tones[1])
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not body.has(c + d):
				out[c + d] = tones[3]
	return out


static func _root(x: float, top: float, foot: float, side: int, seed_value: int) -> Dictionary:
	var body := {}
	var girth := 1.0 if stout(side, seed_value) else 0.62
	var rise := maxf(foot - top, 1.0)
	var y := top
	while y <= foot:
		var t := (y - top) / rise
		var r := lerpf(3.4, 2.3, t) * girth + 2.6 * maxf(0.0, 1.0 - (y - top) / 7.0)
		_stamp(body, Vector2(x + _wander(y, top, foot, seed_value, side), y), r)
		y += 0.5
	# Its foot curls in under the deck, thinning to a tip.
	var way := -side if side != 0 else 1
	for i in int(CURL * 2.0):
		var t := i / (CURL * 2.0)
		_stamp(body, Vector2(x + way * t * CURL, foot + 1.0 + sin(t * PI) * 1.5), lerpf(2.2 * girth + 0.4, 0.7, t))
	# Rootlets, away from the deck's middle and in by turns.
	var at := top + 14.0 + _hash(seed_value, 20 + side) * 12.0
	var k := 0
	while at < foot - 20.0:
		var dir := 1 if (k % 2 == 0) == (side >= 0) else -1
		var reach := 7.0 + _hash(seed_value, 30 + k * 3 + side) * 7.0
		var from := Vector2(x + _wander(at, top, foot, seed_value, side), at)
		for i in int(reach * 2.0):
			var t := i / (reach * 2.0)
			_stamp(body, from + Vector2(dir * (2.0 + 4.0 * sin(t * PI * 0.5)), t * reach), 0.72)
		at += 24.0 + _hash(seed_value, 40 + k * 3 + side) * 18.0
		k += 1
	return _shade(body, ROOT)


static func _vine(x: float, top: float, foot: float, side: int, seed_value: int) -> Dictionary:
	var twin := stout(side, seed_value)
	var body := {}
	# The tail runs on under the deck.
	var end := foot + (8.0 if twin else 15.0) + _hash(seed_value, 50 + side) * 7.0
	var y := top
	while y <= end:
		var at := x + _wander(minf(y, foot), top, foot, seed_value, side)
		if twin and y <= foot:
			_stamp(body, Vector2(at + 1.6 * sin(y * 0.22), y), 1.3)
			_stamp(body, Vector2(at - 1.6 * sin(y * 0.22), y), 0.9)
		else:
			_stamp(body, Vector2(at, y), 0.95 if y <= foot else 0.6)
		y += 0.5
	var out := _shade(body, VINE)
	# Leaves by turns down each side, close at the crown and the tail, sparse between.
	_leaves(out, x, top, foot, end, side, seed_value, twin)
	return out


## Puts the leaves on a vine's cells `out`: blades by turns either side, lit along their tops.
static func _leaves(out: Dictionary, x: float, top: float, foot: float, end: float, side: int, seed_value: int, twin: bool) -> void:
	var y := top + 2.0
	var k := 0
	while y < end - 2.0:
		var dir := 1 if k % 2 == 0 else -1
		var root := Vector2i(floori(x + _wander(minf(y, foot), top, foot, seed_value, side)) + dir * (2 if twin else 1), floori(y))
		# A broad blade on a short stalk, drooping: round, so it never reads as a thorn.
		var blade: Array = LEAF_SHAPES[int(_hash(seed_value, 60 + k * 5 + side) * LEAF_SHAPES.size()) % LEAF_SHAPES.size()]
		out[root] = VINE[1]
		for i in blade.size():
			var col: Vector2i = blade[i]
			for j in range(col.x - 1, col.y + 1):
				var c := root + Vector2i(dir * (i + 1), j)
				out[c] = LEAF[2] if j < col.x or j >= col.y else (LEAF[0] if j == col.x else LEAF[1])
		out[root + Vector2i(dir * (blade.size() + 1), (blade[-1] as Vector2i).x)] = LEAF[2]
		var near := y < top + 16.0 or y > foot - 14.0
		y += (7.0 if near else 12.0) + _hash(seed_value, 70 + k * 5 + side) * (3.0 if near else 10.0)
		k += 1


static func _timber(x: float, top: float, foot: float, side: int, seed_value: int) -> Dictionary:
	var out := {}
	var wide := POST if stout(side, seed_value) else POST - 1
	var x0 := floori(x - wide * 0.5)
	var y0 := floori(top)
	var y1 := floori(foot) + 3
	var way := -side if side != 0 else 1
	# The knee, from the post down to the deck.
	for i in 13:
		for j in 3:
			out[Vector2i(x0 + wide / 2 + way * (i + 1), floori(foot) - 28 + i + j)] = [TIMBER[0], TIMBER[1], TIMBER[3]][j]
	var broken := has_snapped(side, foot - top, seed_value)
	var crack := y0 + int((foot - top) * (0.3 + 0.2 * _hash(seed_value, 80)))
	for y in range(y0, y1):
		for i in range(-1, wide + 1):
			if broken:
				# The break: each column of the grain parts at its own height.
				var jag := int(_hash(seed_value, 90 + i) * 6.0)
				if y >= crack + jag and y < crack + SNAP - int(_hash(seed_value, 100 + i) * 5.0) + 3:
					continue
			var tone: String = TIMBER[3] if i < 0 or i >= wide else (TIMBER[0] if i == 0 else (TIMBER[2] if i == wide - 1 else TIMBER[1]))
			# Grain: a dark tick here and there down the face.
			if i > 0 and i < wide - 1 and _hash(seed_value + i * 7, y / 5) < 0.16:
				tone = TIMBER[2]
			out[Vector2i(x0 + i, y)] = tone
	# Iron straps.
	for y in range(y0 + STRAP / 2, floori(foot) - 30, STRAP):
		if broken and absi(y - crack) < 16:
			continue
		for i in range(-1, wide + 1):
			out[Vector2i(x0 + i, y)] = IRON[0]
			out[Vector2i(x0 + i, y + 1)] = IRON[1]
			out[Vector2i(x0 + i, y + 2)] = IRON[1]
	# The head: a bolted plate against the roof.
	for i in range(-3, wide + 3):
		out[Vector2i(x0 + i, y0)] = IRON[0]
		out[Vector2i(x0 + i, y0 + 1)] = IRON[1]
	# The peg through its foot, under the deck.
	for i in range(-2, wide + 2):
		out[Vector2i(x0 + i, y1 - 2)] = TIMBER[0] if i in [-2, -1, wide, wide + 1] else TIMBER[1]
	if broken:
		# Rope over the break: a wrap above it, a wrap below, and two turns between that carry the deck.
		for y in range(crack - 4, crack + SNAP + 8):
			var wrap := y < crack + 1 or y > crack + SNAP + 2
			for i in range(-1, wide + 1):
				if wrap:
					out[Vector2i(x0 + i, y)] = FLAX[0] if posmod(y + i / 2, 3) == 0 else FLAX[1]
			if not wrap:
				for i: int in [0, 1, wide - 2, wide - 1]:
					out[Vector2i(x0 + i, y)] = FLAX[0] if posmod(y + i, 3) == 0 else FLAX[1]
	return out
