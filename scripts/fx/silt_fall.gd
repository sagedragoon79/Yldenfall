class_name SiltFall
extends Node2D
## The trickle of silt a Silt Adder swims in (design bible 12.160, pass 683).
##
## The pass 680 grade: "the snake floats with no contact". The serpent rises and sinks
## along its own column in open air, so nothing in the room said why it hangs there. Now
## its column is a thin fall of silt: it runs from a crack in the ceiling above (or out
## of the dark at the room's top, where the ceiling is out of reach) down to a low heap
## on the floor below (or on down a shaft, fading at the room's foot), and the serpent
## swims in it. The fall stays where
## the serpent lives when it strikes out or dies: it is the room's, not the foe's.
##
## Drawn in whole pixels: a faint sheet, a few streaks whose dashes run down it, a dark
## lip at the crack and a tapering heap with a little spray where it lands.

## Silt: a warm grey-ochre, between the marsh's mud and the Tower's dust.
const SILT := Color("8a7a5c")
## The sheet's alpha, and the streaks' over it.
const SHEET := 0.16
const STREAK := 0.34
## The fall's width in pixels at the floor and at the crack, and how many streaks run in it.
const WIDTH := 12.0
const TOP_WIDTH := 5.0
const STREAKS := 5
## How fast the dashes run down, in pixels a second, and their lengths and gaps.
const SPEED := 90.0
const DASH_MIN := 4.0
const DASH_MAX := 16.0
const GAP_MIN := 5.0
const GAP_MAX := 22.0
## How far up and down the fall looks for a ceiling and a floor, in pixels.
const REACH := 480.0
## Where no ceiling or floor is in reach, the fall fades over this many pixels.
const FADE := 60.0
## The ceiling's lip: a dark notch this wide, the deepest neutral.
const LIP := Color("131217")
const LIP_WIDTH := 16.0
## The heap's rows on the floor, from its top: their half widths.
const HEAP := [3.0, 6.0, 9.0]

## The fall's top and bottom, relative to its origin (the serpent's home).
var top := -FADE
var bottom := FADE
## Whether a ceiling and a floor were found (a lip and a heap are drawn where they were).
var has_ceiling := false
var has_floor := false
var _t := 0.0


## A fall for a serpent at `home` in `room`: its ends found from the room's tiles.
static func make(room: Room, home: Vector2, swing: float) -> SiltFall:
	var f := SiltFall.new()
	f.position = home
	f.measure(room, home, swing)
	return f


## Find the ceiling above `home` and the floor below it in `room`'s tiles.
func measure(room: Room, home: Vector2, swing: float) -> void:
	var up := _scan(room, home, -1.0, swing + 24.0)
	has_ceiling = up >= 0.0
	var down := _scan(room, home, 1.0, 0.0)
	has_floor = down >= 0.0
	# With no end in reach it runs on to the room's edge (down a shaft, out of the dark
	# above), and fades as it gets there; never shorter than the swing and a fade.
	var room_h := float(room.size_tiles.y * Room.TILE) if room != null else 0.0
	var least := swing + 24.0 + FADE * 2.0
	top = -up if has_ceiling else -maxf(home.y, least)
	bottom = down if has_floor else maxf(room_h - home.y, least)


## The distance from `home` to the first solid or one-way tile along `dir` (-1 up, 1 down),
## starting `from` pixels out; -1 when there is none within REACH.
static func _scan(room: Room, home: Vector2, dir: float, from: float) -> float:
	if room == null:
		return -1.0
	var d := from
	while d <= REACH:
		var p := home + Vector2(0, d * dir)
		if room.tiles.get_cell_source_id(room.cell_at(p)) != -1 and not room.is_ladder_at(p):
			# The tile's edge facing the serpent.
			var cell := room.cell_at(p)
			var edge := float(cell.y * Room.TILE + (Room.TILE if dir < 0.0 else 0))
			return absf(edge - home.y)
		d += 4.0
	return -1.0


func _ready() -> void:
	z_as_relative = false
	z_index = 0


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


## Half the pour's width at height `y` (relative): narrow at the crack, full at the floor.
func half_width_at(y: float) -> float:
	var t := clampf((y - top) / maxf(bottom - top, 1.0), 0.0, 1.0)
	return lerpf(TOP_WIDTH, WIDTH, sqrt(t)) * 0.5


## A steady pseudo-random number in [0, 1) for `i`.
static func hash01(i: int) -> float:
	return fposmod(sin(float(i) * 12.9898) * 43758.5453, 1.0)


func dash_len(s: int, i: int) -> float:
	return roundf(lerpf(DASH_MIN, DASH_MAX, hash01(s * 31 + i * 3 + 11)))


func gap_len(s: int, i: int) -> float:
	return roundf(lerpf(GAP_MIN, GAP_MAX, hash01(s * 31 + i * 3 + 17)))


## The share of the fall's strength at height `y` (relative): 1 inside, fading toward an
## end that has no ceiling or floor.
func strength_at(y: float) -> float:
	var k := 1.0
	if not has_ceiling:
		k = minf(k, clampf((y - top) / FADE, 0.0, 1.0))
	if not has_floor:
		k = minf(k, clampf((bottom - y) / FADE, 0.0, 1.0))
	return k


func _draw() -> void:
	var step := 4.0
	var y := top
	# The sheet, in bands of four pixels: a pour that widens as it falls, with a
	# denser core, so a fading end steps down smoothly.
	while y < bottom:
		var h := minf(step, bottom - y)
		var k := strength_at(y + h * 0.5)
		if k > 0.0:
			var hw := roundf(half_width_at(y + h * 0.5))
			draw_rect(Rect2(-hw, roundf(y), hw * 2.0, ceilf(h)), Color(SILT, SHEET * k))
			var core := maxf(1.0, roundf(hw * 0.4))
			draw_rect(Rect2(-core, roundf(y), core * 2.0, ceilf(h)), Color(SILT, SHEET * 0.8 * k))
		y += step
	# The streaks: dashes of uneven length and gap running down, each streak at its
	# own place across the pour and its own speed, so it reads as grains, not a rail.
	for s in STREAKS:
		var across := lerpf(-0.8, 0.8, hash01(s * 7 + 1))
		var speed := SPEED * lerpf(0.8, 1.25, hash01(s * 7 + 2))
		var cycle := 0.0
		for i in 8:
			cycle += dash_len(s, i) + gap_len(s, i)
		var d := top - cycle + fposmod(_t * speed + hash01(s * 7 + 3) * cycle, cycle)
		var i := 0
		while d < bottom:
			var len := dash_len(s, i % 8)
			var a := maxf(d, top)
			var b := minf(d + len, bottom)
			if b > a:
				var mid := (a + b) * 0.5
				var k := strength_at(mid)
				if k > 0.0:
					var x := roundf(across * (half_width_at(mid) - 1.0))
					draw_rect(Rect2(x, roundf(a), 1.0, maxf(1.0, roundf(b - a))), Color(SILT.lightened(0.2), STREAK * k))
			d += len + gap_len(s, i % 8)
			i += 1
	if has_ceiling:
		# The crack it pours from: a dark lip under the ceiling, tapering.
		for r in 3:
			var w := LIP_WIDTH - r * 5.0
			draw_rect(Rect2(roundf(-w * 0.5), roundf(top) + r, w, 1.0), Color(LIP, 0.6 - r * 0.15))
	if has_floor:
		# The heap: rows widening down to the floor, lit along its top row.
		var n := HEAP.size()
		for r in n:
			var hw: float = HEAP[r]
			var row_y := roundf(bottom) - n + r
			draw_rect(Rect2(-hw, row_y, hw * 2.0, 1.0), Color(SILT.darkened(0.15 * r), 0.75))
		# Spray: two grains hopping out of the landing, one each side.
		for side: float in [-1.0, 1.0]:
			var ph := fposmod(_t * 2.2 + (0.5 if side > 0.0 else 0.0), 1.0)
			var gx := side * (3.0 + ph * 7.0)
			var gy := roundf(bottom) - n - 6.0 * sin(ph * PI)
			draw_rect(Rect2(roundf(gx), roundf(gy), 1.0, 1.0), Color(SILT.lightened(0.25), 0.7 * (1.0 - ph)))
