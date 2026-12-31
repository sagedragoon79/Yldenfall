class_name StandingSupport
extends RefCounted
## What a platform stands on where the zone's supports are painted (design bible 12.253): stumps and
## log piles in the Heartwood, rotten jetty piles in the Haar, plated legs and furnace piers in the
## Tower, living limbs in the Boughs, market piers in the town, the flower's own stems in the Evercrown (12.281). `PlankSupports` plans which ends of a
## run stand; `lay` puts the zone's supports under it, and never two like legs of a table: a short run
## stands on one, a longer one on a stout one and a slight one, and a long one on as many as it needs.
##
## The pictures and `supports.json` come from tools/art/support_paint.py: each support is cut there to
## each height a platform stands at, so nothing is stretched here.

## Which sheet each zone stands on. The Trials are the Tower's builders', and the spring's jetties are the marsh's.
const SHEETS := {"heartwood": "heartwood", "haar": "haar", "sunken": "haar", "tower": "tower", "trials": "tower", "boughs": "boughs", "hearthroot": "hearthroot", "evercrown": "evercrown"}
const DATA := "res://assets/scenery/supports.json"
const TILE := 16
## Art px to a world px.
const DENSITY := 2.0
## How far a picture's contact shadow runs past its foot, world px (support_paint.py SKIRT).
const SKIRT := 3.0
## A support stands this far in from the run's end, world px.
const EDGE := 1.0
## A run up to this wide stands on one support, world px.
const LONE := 48.0
## A run up to this wide may stand on one stout support, or on two.
const PAIR := 80.0
## A longer run has a support about every this many world px.
const REACH := 104.0
## Two neighbors leave at least this much air between them, world px.
const AIR := 12.0

static var _data := {}


static func has(zone: String) -> bool:
	return SHEETS.has(zone)


## {support: {height: [x, y, w, h]}} of a zone's sheet, art px.
static func cuts(zone: String) -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	return _data[SHEETS[zone]]


static func texture(zone: String) -> Texture2D:
	return load("res://assets/scenery/supports_%s.png" % SHEETS[zone])


## How wide a support stands at `h` open tiles, world px, without its contact shadow.
static func width(zone: String, piece: String, h: int) -> float:
	return cuts(zone)[piece][str(h)][2] / DENSITY - SKIRT * 2.0


## The supports under `run` ([row, first column, last column]), left to right, each
## {kind: "stand", piece, tiles, flip, x, w, bottom}: `x` is its left side and `bottom` the floor.
## `ends` says which ends stand (left, right); `level` gives a column's open tiles down to a floor,
## or 0 where it is no floor to stand on.
static func lay(zone: String, run: Vector3i, ends: Array, level: Callable, seed_value: int) -> Array[Dictionary]:
	var left := run.y * TILE + EDGE
	var right := (run.z + 1) * TILE - EDGE
	var wide := right - left
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector4i(seed_value, run.x, run.y, run.z))
	var order: Array = cuts(zone).keys()
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var kept: String = order[i]
		order[i] = order[j]
		order[j] = kept
	# Where each stands along the run (0 its left end, 1 its right) and how wide it may be.
	var spots: Array[Vector2] = []
	if not (ends[0] and ends[1]) and wide > LONE:
		spots.append(Vector2(0.0 if ends[0] else 1.0, minf(wide * 0.6, REACH)))
	elif wide <= LONE:
		spots.append(Vector2(0.5, wide))
	elif wide <= PAIR and rng.randf() < 0.4:
		spots.append(Vector2(rng.randf_range(0.35, 0.65), wide * 0.9))
	else:
		var n := maxi(2, roundi(wide / REACH) + 1)
		var stout := rng.randi_range(0, 1)
		var share := (wide - AIR * (n - 1)) / n
		for i in n:
			spots.append(Vector2(float(i) / (n - 1), share * (1.4 if i % 2 == stout else 0.6)))
	var out: Array[Dictionary] = []
	var used: Array[String] = []
	for spot in spots:
		var s := _stand(zone, order, used, spot, left, right, level)
		if s.is_empty():
			continue
		if not out.is_empty() and s.x < out[-1].x + out[-1].w + AIR * 0.5:
			continue
		s["bottom"] = float((run.x + 1 + s.tiles) * TILE)
		s["flip"] = rng.randf() < 0.5
		out.append(s)
		# None twice until all have been used, and never two alike side by side.
		used.append(s.piece)
		if used.size() == order.size():
			used = [s.piece]
	return out


## The widest support that fits `spot` and stands on level floor, none of the `used`; where none
## fits, the slightest one over whatever floor is there.
static func _stand(zone: String, order: Array, used: Array[String], spot: Vector2, left: float, right: float, level: Callable) -> Dictionary:
	var best := {}
	var least := {}
	for piece: String in order:
		if piece in used:
			continue
		var w := width(zone, piece, 3)
		var x := roundf(left + (right - left - w) * spot.x)
		var tiles: int = level.call(floori((x + w * 0.5) / TILE))
		if tiles <= 0:
			continue
		w = width(zone, piece, tiles)
		x = roundf(left + (right - left - w) * spot.x)
		var s := {"kind": "stand", "piece": piece, "tiles": tiles, "x": x, "w": w}
		if least.is_empty() or w < least.w:
			least = s
		var flat := true
		for col in range(floori((x + 3.0) / TILE), floori((x + w - 3.0) / TILE) + 1):
			flat = flat and level.call(col) == tiles
		if flat and w <= spot.y and (best.is_empty() or w > best.w * 1.25):
			best = s
	return best if not best.is_empty() else least


## Where a laid support is drawn, world px, and what is drawn there, art px. A flipped one has a
## negative width, as `draw_texture_rect_region` takes it.
static func rects(zone: String, s: Dictionary) -> Array[Rect2]:
	var c: Array = cuts(zone)[s.piece][str(s.tiles)]
	var size := Vector2(c[2], c[3]) / DENSITY
	var at := Rect2(s.x - SKIRT, s.bottom - size.y, size.x, size.y)
	if s.flip:
		at = Rect2(at.position, Vector2(-size.x, size.y))
	return [at, Rect2(c[0], c[1], c[2], c[3])]
