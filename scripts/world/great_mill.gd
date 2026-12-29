class_name GreatMill
extends Node2D
## The elves' great windmill in the Windward Climb (room prop `great_mill`, design bible
## 12.262): the hollow trunk of a dead tree, with a wheel of four torn leaf-silk sails on
## its face. It caught the wind that comes up off the fog. The three low ledges of the
## climb are its balconies, so a plank before it hangs on nothing of its own (`boxes`).
## One lamp still burns in its window, the one warm light in the green.
##
## Scenery only: it stops no one. It stands under the play plane's value, so a ledge is
## always the lighter thing. The Stillstone holds its lamp.
## Packed by `tools/art/great_mill.py`. The origin is the ground at the picture's middle.

const ART: Texture2D = preload("res://assets/scenery/great_mill.png")
const NAME := "great_mill"
## Canvas pixels to a world pixel.
const DENSITY := 2.0
## How far its roots reach down into the grass, in world pixels.
const SUNK := 13.0
## The lit window, in world pixels from the origin.
const WINDOW := Vector2(3, -108)
const GLOW := Color("f0c02e")  # gold-4
const REACH := 170.0
const AIR_ALPHA := 0.22
## How dim the lamp falls between two draughts.
const LOW := 0.82
const TONE := Color(0.74, 0.74, 0.74)

var _t := 0.0


func _ready() -> void:
	z_index = -3
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(FallLight.new(WINDOW, GLOW, REACH, 0.8))


func _process(delta: float) -> void:
	if TimeStop.active():
		return
	_t += delta
	queue_redraw()


## How bright the lamp is now: two slow, uneven beats.
func flame() -> float:
	return lerpf(LOW, 1.0, 0.5 + 0.3 * sin(_t * 2.9) + 0.2 * sin(_t * 7.3))


## Picture `i` of the sheet: 0 the mill with no light on it, 1 the light.
static func cell(i: int) -> Rect2:
	var wide := ART.get_width() * 0.5
	return Rect2(i * wide, 0, wide, ART.get_height())


## Where a picture stands in the world, from the origin.
static func place() -> Rect2:
	var size := cell(0).size / DENSITY
	return Rect2(Vector2(roundf(-size.x * 0.5), SUNK - size.y), size)


## The box of every mill in a room's `prop:` lines, in world pixels.
static func boxes(props: Array) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for spec: String in props:
		var parts := spec.split(",")
		if parts.size() >= 3 and parts[2].strip_edges() == NAME:
			var foot := Vector2((int(parts[0]) + 0.5) * Room.TILE, (int(parts[1]) + 1) * Room.TILE)
			out.append(Rect2(foot + place().position, place().size))
	return out


func _draw() -> void:
	var reach := Vector2(GreatBud.AIR, GreatBud.AIR)
	draw_texture_rect_region(ART, place(), cell(0), TONE)
	draw_texture_rect(GreatBud.air(), Rect2(WINDOW - reach, reach * 2.0), false, Color(GLOW, AIR_ALPHA * flame()))
	draw_texture_rect_region(ART, place(), cell(1), Color(1, 1, 1, flame()))
