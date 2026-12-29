class_name GreatScale
extends Node2D
## The great scale of the Drowned Market (room prop `great_scale`, design bible 12.248): the
## one that weighed the lower city's ore, four times a man's height. The flood stopped it in
## the middle of a sale. Its last load is in the low pan yet, and stillglass has grown up
## through it, which lights the dais and whoever stands there. Both pans are one-way floors
## that the room lays (header `deck:`): the low one a step, the high one empty but for the
## Glass Key. The stillglass breathes, and the Stillstone holds its breath.
## Packed by `tools/art/great_scale.py`. The origin is the ground at the picture's middle.

const ART: Texture2D = preload("res://assets/scenery/great_scale.png")
## Canvas pixels to a world pixel.
const DENSITY := 2.0
## How far the foot of its steps reaches down into the ground, in world pixels.
const SUNK := 4.0
## The rims of the two pans, each from its middle, in world pixels from the origin.
const LOW_PAN := Vector2(-72, -32)
const HIGH_PAN := Vector2(72, -80)
## The stillglass in the low pan.
const GLASS := Vector2(-70, -62)
const GLOW := Color("c65ac6")
## The light it throws on the stone near it and on the ground under it (RoomLight).
const REACH := 250.0
const AIR_ALPHA := 0.34
## How long one breath of its light is (s), and how dim it falls.
const BREATH := 4.2
const LOW := 0.72

var _t := 0.0


func _ready() -> void:
	z_index = -2
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(FallLight.new(GLASS, GLOW, REACH, 1.0))


func _process(delta: float) -> void:
	if TimeStop.active():
		return
	_t += delta
	queue_redraw()


## How bright the stillglass is now.
func breath() -> float:
	return lerpf(LOW, 1.0, 0.5 + 0.5 * cos(_t * TAU / BREATH))


## Picture `i` of the sheet: 0 the scale with no light on it, 1 the light.
static func cell(i: int) -> Rect2:
	var wide := ART.get_width() * 0.5
	return Rect2(i * wide, 0, wide, ART.get_height())


## Where a picture stands in the world, from the origin.
static func place() -> Rect2:
	var size := cell(0).size / DENSITY
	return Rect2(Vector2(-size.x * 0.5, SUNK - size.y), size)


func _draw() -> void:
	var reach := Vector2(GreatBud.AIR, GreatBud.AIR)
	draw_texture_rect(GreatBud.air(), Rect2(GLASS - reach, reach * 2.0), false, Color(GLOW, AIR_ALPHA * breath()))
	draw_texture_rect_region(ART, place(), cell(0))
	draw_texture_rect_region(ART, place(), cell(1), Color(1, 1, 1, breath()))
