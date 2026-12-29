class_name SpringWall
extends Node2D
## The Three Mouths (room prop `spring_wall`, design bible 12.58 and 12.263), the
## Fountain Plaza's back wall: a tall gabled headwall with the Ylden carved on it. Its
## roots run down to three arched niches, and in each a stone mouth once poured one of
## the three springs of the Ylden into the trough at the wall's foot.
##
## A mouth runs again when its spring is restored (heartwood on the left, the Haar in
## the middle, the sky on the right), and the sign cut over it lights. The sap climbs
## the carved tree with them: one spring lights its roots, two its trunk and limbs, and
## all three its leaves. Two lanterns on the outer piers burn from the first.
##
## Scenery only: it stops no one. The Stillstone holds its water and its flames.
## Packed by `tools/art/three_mouths.py`. The origin is the ground at the wall's middle.

const ART: Texture2D = preload("res://assets/scenery/three_mouths.png")
## Canvas pixels to a world pixel.
const DENSITY := 2.0
## How far its foot reaches down behind the floor's lip, in world pixels.
const SUNK := 7.0
## The pictures of the sheet, side by side: the wall, then each part that lights, alone.
enum Part { WALL, LAMPS, ROOTS, TRUNK, LEAVES, SIGNS, WATER }
## The part of the carved tree each restored spring lights, in the order they come.
const SAP: Array[int] = [Part.ROOTS, Part.TRUNK, Part.LEAVES]

## The middle of each niche, and half the width of a sign's cell, in world pixels from the origin.
const NICHE_X: Array[float] = [-58.5, 0.0, 58.5]
const SIGN_HALF := 8.0
## Where the water leaves a mouth, and where it lands in the trough.
const LIP_Y := -78.0
const TROUGH_Y := -18.0
## The trough's water from end to end, where glints run.
const TROUGH_HALF := 78.0
## The two lanterns' flames.
const LAMPS: Array[Vector2] = [Vector2(-87.5, -67.0), Vector2(88.5, -67.0)]
const GLOW := Color("f0c02e")  # gold-4
const REACH := 90.0
const AIR_ALPHA := 0.2
## How dim a lantern falls between two draughts.
const LOW := 0.82
## The wall stands a step under the people who walk past it.
const TONE := Color(0.8, 0.8, 0.8)
## How bright the sap is between two beats of it, and how many beats there are a second.
const SAP_LOW := 0.72
const SAP_BEAT := 0.35
## Water, dark to light (sky-3 to sky-6).
const WATER: Array[Color] = [Color("3677aa"), Color("51a5cd"), Color("84cbd6"), Color("b5e3e1")]
## How fast the water falls (px a second) and the glints in each thread.
const FALL_SPEED := 96.0
const GLINTS := 4

var t := 0.0


func _ready() -> void:
	z_index = -2
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for lamp: Vector2 in LAMPS:
		add_child(FallLight.new(lamp, GLOW, REACH, 0.7))


func _process(delta: float) -> void:
	if TimeStop.active():
		return
	t += delta
	queue_redraw()


## Whether mouth `i` runs: its spring is restored.
static func flows(i: int) -> bool:
	return GameState.flag("spring:" + String(Fountain.SPRINGS[i]))


## The parts of the carved tree that are lit now.
static func lit_parts() -> Array[int]:
	return SAP.slice(0, Fountain.level())


## How far a thread of water falls: from the lip to the trough.
static func fall() -> float:
	return TROUGH_Y - LIP_Y


## How far below the lip glint `k` of a thread is at time `at`.
static func glint_drop(k: int, at: float) -> float:
	return fposmod(at * FALL_SPEED + k * fall() / GLINTS, fall())


## How bright lantern `k` is now: two slow, uneven beats.
func flame(k: int) -> float:
	return lerpf(LOW, 1.0, 0.5 + 0.3 * sin(t * 2.7 + k * 2.1) + 0.2 * sin(t * 7.1 + k))


## How bright the sap is now.
func sap() -> float:
	return lerpf(SAP_LOW, 1.0, 0.5 + 0.5 * sin(t * SAP_BEAT * TAU))


## The picture of `part` in the sheet.
static func cell(part: int) -> Rect2:
	var wide := ART.get_width() / float(Part.size())
	return Rect2(part * wide, 0, wide, ART.get_height())


## Where a picture stands in the world, from the origin.
static func place() -> Rect2:
	var size := cell(0).size / DENSITY
	return Rect2(Vector2(-size.x * 0.5, SUNK - size.y), size)


## Draws the part of a picture that lies in `box`, in world pixels from the origin.
func _draw_piece(part: int, box: Rect2, tone: Color) -> void:
	var from := cell(part)
	draw_texture_rect_region(ART, box, Rect2(from.position + (box.position - place().position) * DENSITY, box.size * DENSITY), tone)


func _draw() -> void:
	var whole := place()
	draw_texture_rect_region(ART, whole, cell(Part.WALL), TONE)
	for part: int in lit_parts():
		draw_texture_rect_region(ART, whole, cell(part), Color(1, 1, 1, sap()))
	var reach := Vector2(GreatBud.AIR, GreatBud.AIR)
	for k in LAMPS.size():
		draw_texture_rect(GreatBud.air(), Rect2(LAMPS[k] - reach, reach * 2.0), false, Color(GLOW, AIR_ALPHA * flame(k)))
		_draw_piece(Part.LAMPS, Rect2(LAMPS[k] - Vector2(6, 8), Vector2(12, 16)), Color(1, 1, 1, flame(k)))
	var running := Fountain.level()
	if running > 0:
		# The trough fills: deeper, and livelier, with each spring.
		draw_texture_rect_region(ART, whole, cell(Part.WATER), Color(1, 1, 1, 0.4 + 0.2 * running))
		for k in running * 5:
			var gx := fposmod(k * 37.0 + floorf(t * 6.0) * 3.0, TROUGH_HALF * 2.0 - 4.0)
			draw_rect(Rect2(gx - TROUGH_HALF, TROUGH_Y - 2.0 + (k % 3) * 2.0, 4, 0.5), WATER[3])
	for i in NICHE_X.size():
		if flows(i):
			_draw_piece(Part.SIGNS, Rect2(NICHE_X[i] - SIGN_HALF, whole.position.y + 148.0, SIGN_HALF * 2.0, 10), Color.WHITE)
			_draw_thread(i)


## The thread of water from mouth `i`: it widens as it falls, its left edge lit, glints
## sliding down it, and beads hop where it lands.
func _draw_thread(i: int) -> void:
	var cx := NICHE_X[i]
	var long := fall()
	for step in 3:
		var from := floorf(long * step / 3.0)
		var half := 1.5 + step * 0.5
		var box := Rect2(cx - half, LIP_Y + from, half * 2.0, floorf(long * (step + 1) / 3.0) - from)
		draw_rect(box, Color(WATER[0], 0.85))
		draw_rect(Rect2(box.position, Vector2(half, box.size.y)), Color(WATER[1], 0.85))
		draw_rect(Rect2(box.position, Vector2(0.5, box.size.y)), WATER[2])
	for k in GLINTS:
		var drop := floorf(glint_drop(k, t + i * 0.37))
		draw_rect(Rect2(cx - 1.0 + (k % 3) * 0.5, LIP_Y + drop, 0.5, minf(7.0, long - drop)), WATER[3])
	var hop := floorf(fposmod(t * 9.0 + i, 4.0))
	draw_rect(Rect2(cx - 5.0, TROUGH_Y - 0.5, 10, 1), WATER[2])
	draw_rect(Rect2(cx - 3.0 - hop, TROUGH_Y - 1.5 - hop, 1, 1), WATER[3])
	draw_rect(Rect2(cx + 2.0 + hop, TROUGH_Y - 4.0 + hop, 1, 1), WATER[3])
