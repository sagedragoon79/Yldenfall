class_name ScribesPunt
extends Node2D
## The drowned scribe in his punt (room prop `scribes_punt`, design bible 12.246): the flood
## that took him went down and left the punt level in the fork of a dead bog oak. He sits in
## it yet, by his lamp. The lamp burns the largest pocket out of the Marsh Road's fog and
## lights the oak, the knoll and whoever stands on it. The punt's gunwale is a one-way floor
## that the room lays (header `deck:`), seven tiles over the roots. The Stillstone holds the
## flame. Packed by `tools/art/scribes_punt.py`. The origin is the ground at the oak's middle.

const ART: Texture2D = preload("res://assets/scenery/scribes_punt.png")
## Canvas pixels to a world pixel.
const DENSITY := 2.0
## How far the roots reach down into the ground, in world pixels.
const SUNK := 6.0
## The gunwale, and the lamp's flame, in world pixels from the origin.
const GUNWALE := -112.0
const FLAME := Vector2(70, -130)
const GLOW := Color("f0c02e")
## How far the flame clears the fog, and how far it lights the room.
const CLEARS := 176.0
const REACH := 220.0
## How strong its glow in the air is.
const AIR_ALPHA := 0.3
## How bright its light is at the bottom of a flicker.
const LOW := 0.84

var lamp: Lamp
var _t := 0.0


## The flame: a light to the fog and to the room.
class Lamp extends Node2D:
	var light_radius := CLEARS
	var glow_color := GLOW
	var glow_radius := REACH

	func _init() -> void:
		position = FLAME
		add_to_group("light")
		add_to_group(RoomLight.GROUP)


func _ready() -> void:
	z_index = -2
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lamp = Lamp.new()
	add_child(lamp)


func _process(delta: float) -> void:
	if TimeStop.active():
		return
	_t += delta
	queue_redraw()


## How bright the flame is now.
func flicker() -> float:
	return lerpf(LOW, 1.0, 0.5 + 0.5 * sin(_t * 7.0) * sin(_t * 3.1))


## Picture `i` of the sheet: 0 the oak, the punt and the scribe, 1 the light on them.
static func cell(i: int) -> Rect2:
	var wide := ART.get_width() * 0.5
	return Rect2(i * wide, 0, wide, ART.get_height())


## Where a picture stands in the world, from the origin.
static func place() -> Rect2:
	var size := cell(0).size / DENSITY
	return Rect2(Vector2(-size.x * 0.5, SUNK - size.y), size)


func _draw() -> void:
	var reach := Vector2(GreatBud.AIR, GreatBud.AIR)
	draw_texture_rect(GreatBud.air(), Rect2(FLAME - reach, reach * 2.0), false, Color(GLOW, AIR_ALPHA * flicker()))
	draw_texture_rect_region(ART, place(), cell(0))
	draw_texture_rect_region(ART, place(), cell(1), Color(1, 1, 1, flicker()))
