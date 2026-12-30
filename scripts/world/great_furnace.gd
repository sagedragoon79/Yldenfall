class_name GreatFurnace
extends Node2D
## A great blast furnace of the Smelter (room props `great_furnace` and `great_furnace_cold`,
## design bible 12.264): a tower of scorched brick in iron hoops, whose stack goes up into
## the vault. The lit one burns behind the crucible and fills it from its spout; its twin
## across the hall went out with the dwarves, and never woke.
##
## Scenery only: it stops no one. It stands under the play plane's value, and its hearth is
## over a head's height, so whoever passes is dark on light only at a leap.
## The Stillstone holds its fire. Packed by `tools/art/smelter_hall.py`.
## The origin is the ground at the picture's middle.

const ART: Texture2D = preload("res://assets/scenery/great_furnace.png")
## Canvas pixels to a world pixel.
const DENSITY := 2.0
## How far its foot reaches down behind the floor's lip, in world pixels.
const SUNK := 4.0
## The middle of its hearth and of its peephole, in world pixels from the origin.
const HEARTH := Vector2(-11, -93)
const PEEP := Vector2(-11, -168)
## The end of its spout.
const SPOUT := Vector2(94, -199)
const GLOW := Color("f0923a")
const REACH := 280.0
const AIR := Vector2(150, 120)
const AIR_ALPHA := 0.34
## How dim the fire falls between two draughts.
const LOW := 0.78
const TONE := Color(0.78, 0.78, 0.78)
## The cold one stands farther back in the dark.
const TONE_COLD := Color(0.42, 0.42, 0.52)

var burning := true
var _t := 0.0


func _init(lit := true) -> void:
	burning = lit


func _ready() -> void:
	z_index = -3
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_process(burning)
	if burning:
		add_child(FallLight.new(HEARTH, GLOW, REACH, 1.0))


func _process(delta: float) -> void:
	if TimeStop.active():
		return
	_t += delta
	queue_redraw()


## How bright the fire is now: a draught, and the crackle on it.
func flame() -> float:
	return lerpf(LOW, 1.0, 0.5 + 0.3 * sin(_t * 2.3) + 0.2 * sin(_t * 9.1))


## Picture `i` of the sheet: 0 the furnace with no fire in it, 1 the fire.
static func cell(i: int) -> Rect2:
	var wide := ART.get_width() * 0.5
	return Rect2(i * wide, 0, wide, ART.get_height())


## Where a picture stands in the world, from the origin.
static func place() -> Rect2:
	var size := cell(0).size / DENSITY
	return Rect2(Vector2(roundf(-size.x * 0.5), SUNK - size.y), size)


func _draw() -> void:
	draw_texture_rect_region(ART, place(), cell(0), TONE if burning else TONE_COLD)
	if not burning:
		return
	var lit := flame()
	draw_texture_rect(GreatBud.air(), Rect2(HEARTH - AIR, AIR * 2.0), false, Color(GLOW, AIR_ALPHA * lit))
	draw_texture_rect_region(ART, place(), cell(1), Color(1, 1, 1, lit))
