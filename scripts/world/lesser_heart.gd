class_name LesserHeart
extends Node2D
## The lesser heart of the Heart Stair (room prop `lesser_heart`, design bible 12.247): the
## heart that drives the Everbloom's light on up the stair, five times a man's height from
## its roots to the vault its trunk comes out of. The stillglass in its wound lights the
## great shelf and whoever stands on it. It beats with the flower's own heart, and stops for
## good when that is cut. The Stillstone holds its beat. Scenery only: it stops no one.
## Packed by `tools/art/lesser_heart.py`. The origin is the ground at the picture's middle.

const ART: Texture2D = preload("res://assets/scenery/lesser_heart.png")
## Canvas pixels to a world pixel.
const DENSITY := 2.0
## How far the roots reach down into the ground, in world pixels.
const SUNK := 5.0
## The middle of the wound, in world pixels from the origin.
const WOUND := Vector2(0, -132)
const GLOW := Color("51a5cd")  # sky-4
## The light it throws on the flesh near it and on the ground under it (RoomLight).
const REACH := 260.0
## How strong its glow in the air is, round the wound and in the haze at its foot.
const AIR_ALPHA := 0.42
const HAZE := Vector2(0, -20)
const HAZE_ALPHA := 0.2

var _t := 0.0


func _ready() -> void:
	z_index = -2
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if alight():
		add_child(FallLight.new(WOUND + Vector2(0, 30), GLOW, REACH, 1.0))


## Whether the Everbloom still drives it.
func alight() -> bool:
	return not GameState.flag("cleared")


func _process(delta: float) -> void:
	if not alight() or TimeStop.active():
		return
	_t += delta
	queue_redraw()


## How bright the light is now: the great bud's beat, which is the corrupted foes' own.
func beat() -> float:
	var k := maxf(0.0, 1.0 - fmod(_t * CorruptionGrowth.BEAT, 1.0) * 2.0)
	return lerpf(GreatBud.REST, GreatBud.LIT, k)


## Picture `i` of the sheet: 0 the heart with no light in it, 1 its light.
static func cell(i: int) -> Rect2:
	var wide := ART.get_width() * 0.5
	return Rect2(i * wide, 0, wide, ART.get_height())


## Where a picture stands in the world, from the origin.
static func place() -> Rect2:
	var size := cell(0).size / DENSITY
	return Rect2(Vector2(-size.x * 0.5, SUNK - size.y), size)


func _draw() -> void:
	if alight():
		var reach := Vector2(GreatBud.AIR, GreatBud.AIR)
		draw_texture_rect(GreatBud.air(), Rect2(HAZE - reach, reach * 2.0), false, Color(GLOW, HAZE_ALPHA))
		draw_texture_rect(GreatBud.air(), Rect2(WOUND - reach, reach * 2.0), false, Color(GLOW, AIR_ALPHA * beat()))
	draw_texture_rect_region(ART, place(), cell(0))
	if alight():
		draw_texture_rect_region(ART, place(), cell(1), Color(1, 1, 1, beat()))
