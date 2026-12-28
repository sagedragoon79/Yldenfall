class_name SpiralMap
extends RefCounted
## The world wound round the Ylden's trunk (design bible 3.3, "The tree is a spiral"):
## the shape the map screen draws. The rooms' long west-to-east band climbs the trunk a
## turn at a time. A room's place along the band sets its angle round the trunk, and each
## turn rises by `pitch`, the least climb that keeps it clear of the turn below.
##
## Lengths are map units, MapScreen's own: one screen of a room is MapScreen.CELL.
## `u` runs along the band, `y` down the trunk.

## One turn of the trunk, in map units: 25 screens, about three turns for the world.
const TURN := 1000.0
const RADIUS := TURN / TAU
## Clear wood between a room and the one a turn above it.
const GAP := 12.0

## The climb of one turn.
var pitch := 0.0
## The highest and lowest edges of the rooms on the trunk.
var top := 0.0
var bottom := 0.0
## Room id -> Rect2, unwound: x along the band, y already lifted up the trunk.
var rooms := {}


static func of(catalog: Dictionary) -> SpiralMap:
	var m := SpiralMap.new()
	m._wind(catalog)
	return m


func _wind(catalog: Dictionary) -> void:
	if catalog.is_empty():
		return
	var flat := {}
	var west := INF
	for id: String in catalog:
		var r := MapScreen.room_rect(catalog[id])
		flat[id] = r
		west = minf(west, r.position.x)
	for id: String in flat:
		var r: Rect2 = flat[id]
		r.position.x -= west
		flat[id] = r
	# A room `d` along the band is lifted by d / TURN of the pitch, so where two rooms'
	# arcs meet whole turns apart, the pitch must lift the later one's floor over the
	# earlier one's ceiling.
	for a: Rect2 in flat.values():
		for b: Rect2 in flat.values():
			var d := b.position.x - a.position.x
			if d < TURN * 0.5:
				continue
			for k: float in [floorf(d / TURN), ceilf(d / TURN)]:
				var x := b.position.x - k * TURN
				if k >= 1.0 and x < a.end.x and x + b.size.x > a.position.x:
					pitch = maxf(pitch, (b.end.y + GAP - a.position.y) * TURN / d)
	top = INF
	bottom = -INF
	for id: String in flat:
		var r: Rect2 = flat[id]
		r.position.y -= r.position.x / TURN * pitch
		rooms[id] = r
		top = minf(top, r.position.y)
		bottom = maxf(bottom, r.end.y)


## A point of room `id`, `frac` across and down it, as (u, y).
func point(id: String, frac := Vector2(0.5, 0.5)) -> Vector2:
	var r: Rect2 = rooms[id]
	return r.position + r.size * frac


## The turn of the trunk that brings `u` to the front.
static func facing(u: float) -> float:
	return -u / TURN * TAU


## The angle of `u` from the front, with the trunk turned by `rot`: 0 faces you, and past
## a quarter turn either way it is behind the trunk.
static func angle(u: float, rot: float) -> float:
	return wrapf(u / TURN * TAU + rot, -PI, PI)


## The room at (angle, height) on the side facing you, of those in `among`, or "".
func room_at(turned: float, rot: float, y: float, among: Dictionary) -> String:
	var u := fposmod((turned - rot) / TAU * TURN, TURN)
	for id: String in among:
		var r: Rect2 = rooms.get(id, Rect2())
		if y < r.position.y or y >= r.end.y:
			continue
		# The room's own turn: the first whole turn that puts `u` at or past its west edge.
		var at := u + ceilf((r.position.x - u) / TURN) * TURN
		if at < r.end.x:
			return id
	return ""
