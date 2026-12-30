class_name BridgeBearer
extends Node2D
## The Bridge Bearer of the Fallen Bridge (room prop `bridge_bearer`, design bible 12.268):
## the colossal elf of stone that held up the middle of the Bridge of Carillon. The storm
## took the span, and it holds up the two broken ends still.
##
## Scenery only: it stops no one, and nothing on it is level enough to look like a floor.
## It stands under the play plane's value. When a far bolt flares behind the spires
## (`Backdrop.flash`), its edges on that side take the light.
## Packed by `tools/art/bridge_bearer.py`. The origin is the ground at the picture's middle.

const ART: Texture2D = preload("res://assets/scenery/bridge_bearer.png")
## Canvas pixels to a world pixel.
const DENSITY := 2.0
## How far its lowest step reaches down into the grass, in world pixels.
const SUNK := 6.0
## How much of the break's light lies on its edges between two flares, and at a flare's height.
const REST := 0.22
const FLARE := 0.85

var _backdrop: Backdrop


func _ready() -> void:
	z_index = -3
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(_delta: float) -> void:
	queue_redraw()


## How strong the light on its edges is now.
func light() -> float:
	if not is_instance_valid(_backdrop):
		_backdrop = get_tree().get_first_node_in_group(Backdrop.GROUP) as Backdrop
	return lerpf(REST, FLARE, _backdrop.flash if _backdrop != null else 0.0)


## Picture `i` of the sheet: 0 the statue in the storm's dark, 1 the light on its edges.
static func cell(i: int) -> Rect2:
	var wide := ART.get_width() * 0.5
	return Rect2(i * wide, 0, wide, ART.get_height())


## Where a picture stands in the world, from the origin.
static func place() -> Rect2:
	var size := cell(0).size / DENSITY
	return Rect2(Vector2(roundf(-size.x * 0.5), SUNK - size.y), size)


func _draw() -> void:
	draw_texture_rect_region(ART, place(), cell(0))
	draw_texture_rect_region(ART, place(), cell(1), Color(1, 1, 1, light()))
