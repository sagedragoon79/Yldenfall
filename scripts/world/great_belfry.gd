class_name GreatBelfry
extends Node2D
## The great belfry of the Sky Steps (room prop `great_belfry`, design bible 12.251): what is
## left of the tower the steps climbed to. Its bell still hangs in the last whole arch, and
## a watchfire burns in the basket under it. The fire is the one warm light in the storm, so
## the eye finds the way up from any ledge. You walk under the bell on the way east.
## Scenery only: it stops no one. The Stillstone holds its fire.
## Packed by `tools/art/great_belfry.py`. The origin is the ground at the picture's middle.

const ART: Texture2D = preload("res://assets/scenery/great_belfry.png")
## Canvas pixels to a world pixel.
const DENSITY := 2.0
## How far its foot reaches down into the grass, in world pixels.
const SUNK := 4.0
## The watchfire, in world pixels from the origin.
const FIRE := Vector2(0, -90)
const GLOW := Color("f0c02e")  # gold-4
## The light it throws on the stone near it and on the island under it (RoomLight).
const REACH := 260.0
const AIR_ALPHA := 0.3
## How dim the fire falls between two gusts.
const LOW := 0.8

var _t := 0.0


func _ready() -> void:
	z_index = -2
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(FallLight.new(FIRE, GLOW, REACH, 1.0))


func _process(delta: float) -> void:
	if TimeStop.active():
		return
	_t += delta
	queue_redraw()


## How bright the fire is now: two uneven beats, as wind makes them.
func flame() -> float:
	return lerpf(LOW, 1.0, 0.5 + 0.3 * sin(_t * 5.3) + 0.2 * sin(_t * 12.7))


## Picture `i` of the sheet: 0 the belfry with no light on it, 1 the light.
static func cell(i: int) -> Rect2:
	var wide := ART.get_width() * 0.5
	return Rect2(i * wide, 0, wide, ART.get_height())


## Where a picture stands in the world, from the origin.
static func place() -> Rect2:
	var size := cell(0).size / DENSITY
	return Rect2(Vector2(roundf(-size.x * 0.5), SUNK - size.y), size)


func _draw() -> void:
	var reach := Vector2(GreatBud.AIR, GreatBud.AIR)
	draw_texture_rect(GreatBud.air(), Rect2(FIRE - reach, reach * 2.0), false, Color(GLOW, AIR_ALPHA * flame()))
	draw_texture_rect_region(ART, place(), cell(0))
	draw_texture_rect_region(ART, place(), cell(1), Color(1, 1, 1, flame()))
