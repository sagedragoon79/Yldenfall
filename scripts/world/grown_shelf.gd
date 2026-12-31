class_name GrownShelf
extends RefCounted
## The Evercrown's shelves (design bible 12.281): a petal, a calyx, a seed pod or a run of bud scales,
## one painted picture to a run, where every shelf of the zone was the same strip of tiles. The arms
## they grow on are one painted stem, bent. `PlankSupports` plans the runs and draws what is laid here.
##
## The picture and its `.json` come from tools/art/bloom_shelves.py: each shape is cut there to every
## length a run has, so nothing is stretched here. A shelf's tread is level and its first row is where
## feet stand; the tiles under it hold the hero and are not drawn.

const ART: Texture2D = preload("res://assets/scenery/bloom_shelves.png")
const DATA := "res://assets/scenery/bloom_shelves.json"
const TILE := 16
## Art px to a world px.
const DENSITY := 2.0
## The shapes, and those shallow enough for a run that stands on something or is too short for the rest.
const SHAPES: Array[String] = ["petal", "scales", "pod", "calyx"]
const SHALLOW: Array[String] = ["petal", "pod"]
## A run under this many cells is always a shallow one, and one of `TINY` or fewer always the
## pod: the petal's curl leaves it too little tread.
const SMALL := 4
const TINY := 2
## The longest cut, in cells; a longer run is laid in two.
const LONGEST := 14
## An arm's half width at its root and its tip, world px, and how much of its length flares at the root.
const ROOT := 5.5
const TIP := 2.5
const FLARE := 0.14
const FLARE_BY := 4.0
const OUTLINE := Color("120f19")

static var _data := {}
static var _stem: Image


static func has(zone: String) -> bool:
	return zone == "evercrown"


## {shape: {cells: [x, y, w, h]}}, art px, with the straight "stem" beside them.
static func cuts() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	return _data


## One shelf to a run, from the top of the room down: {shape, cells, x, y, flip}. No shelf is the shape
## of either of the two over it, where its run leaves a choice.
static func lay(planks: Dictionary, held: Array[Dictionary], seed_value: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var last: Array[String] = []
	for run: Vector3i in PlankSupports.runs(planks):
		var y := float(run.x * TILE)
		var from := run.y
		while from <= run.z:
			var cells := mini(run.z - from + 1, LONGEST)
			var stands := held.any(func(s: Dictionary) -> bool:
				return s.kind in ["stand", "brace"] and PlankSupports.holds(s, run))
			var free: Array = (SHALLOW if stands or cells < SMALL else SHAPES).filter(func(n: String) -> bool: return not n in last)
			if cells <= TINY:
				free = ["pod"]
			if free.is_empty():
				free = SHALLOW.filter(func(n: String) -> bool: return n != last[-1])
			var shape: String = free[rng.randi_range(0, free.size() - 1)]
			out.append({"shape": shape, "cells": cells, "x": float(from * TILE), "y": y, "flip": rng.randf() < 0.5})
			last.append(shape)
			if last.size() > 2:
				last.pop_front()
			from += cells
	return out


## Where a laid shelf is drawn, world px, and what is drawn there, art px. A flipped one has a
## negative width, as `draw_texture_rect_region` takes it.
static func rects(s: Dictionary) -> Array[Rect2]:
	var c: Array = cuts()[s.shape][str(s.cells)]
	var size := Vector2(c[2], c[3]) / DENSITY
	return [Rect2(s.x, s.y, -size.x if s.flip else size.x, size.y), Rect2(c[0], c[1], c[2], c[3])]


## The painted stem bent along `arm` (`PlankSupports.arm_path`): {texture, box}, box in world px.
static func bend(arm: Dictionary) -> Dictionary:
	var img := bent(arm)
	return {"texture": ImageTexture.create_from_image(img.image), "box": Rect2(img.at, Vector2(img.image.get_size()) / DENSITY)}


## The same as a picture, {image, at}: each pixel within the taper takes the stem's at the same way along
## and across, so its grain is the art's own, and an outline closes round it.
static func bent(arm: Dictionary) -> Dictionary:
	if _stem == null:
		var c: Array = cuts()["stem"]["1"]
		var whole := ART.get_image()
		if whole.is_compressed():
			whole.decompress()
		_stem = whole.get_region(Rect2i(c[0], c[1], c[2], c[3]))
	var path := PlankSupports.arm_path(arm)
	var most := (ROOT + FLARE_BY + 1.0) * DENSITY
	var low := Vector2.INF
	var high := -Vector2.INF
	for p in path:
		low = low.min(p)
		high = high.max(p)
	var at := (low - Vector2.ONE * (ROOT + FLARE_BY + 2.0)).floor()
	var size := Vector2i(((high - low) + Vector2.ONE * (ROOT + FLARE_BY + 2.0) * 2.0).ceil() * DENSITY)
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var n := path.size()
	var long := 0.0
	for i in range(1, n):
		long += path[i].distance_to(path[i - 1])
	var gone := 0.0
	for i in n:
		var from := path[maxi(i - 1, 0)]
		var to := path[maxi(i, 1)]
		var way := (to - from).normalized()
		gone += path[i].distance_to(from)
		# Up is the lit side, whichever way the arm runs.
		var across := Vector2(-way.y, way.x)
		if across.y < 0.0:
			across = -across
		var t := gone / long
		var half := (lerpf(ROOT, TIP, t) + FLARE_BY * pow(maxf(0.0, 1.0 - t / FLARE), 2.0)) * DENSITY
		var k := -minf(half, most)
		while k <= half:
			var p := (path[i] - at) * DENSITY + across * k
			var texel := Vector2i(posmod(int(gone * DENSITY), _stem.get_width()), clampi(int((k / half * 0.5 + 0.5) * _stem.get_height()), 0, _stem.get_height() - 1))
			var edge := half - absf(k) < 1.0
			image.set_pixelv(Vector2i(p), OUTLINE if edge else _stem.get_pixelv(texel))
			k += 0.5
	return {"image": image, "at": at}
