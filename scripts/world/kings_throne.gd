class_name KingsThrone
extends Node2D
## Thane Vorrund's own throne (room prop `kings_throne`, design bible 12.252): carved as a
## crown, twice his height, on the dais he wards himself on. It has stood empty since his queen
## died, and stillglass has grown up through its back. The glass breathes, and the Stillstone
## holds its breath. Once he is at rest it goes dark.
## Packed by `tools/art/still_flood.py`. The origin is the ground at the picture's middle.

const ART: Texture2D = preload("res://assets/scenery/kings_throne.png")
const FLAG := "boss:thane_vorrund"
const DENSITY := 2.0
## The heart of the stillglass, and the light it throws on the stone near it.
const GLASS := Vector2(62, -122)
const GLOW := Color("b04ab4")
const REACH := 150.0
const AIR_ALPHA := 0.2
const BREATH := 4.6
const LOW := 0.62
## How strong the glass is drawn: a step under the light of his tells.
const STRENGTH := 0.72

var _t := 0.0
var _light: FallLight


func _ready() -> void:
	z_index = -3
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if not dark():
		_light = FallLight.new(GLASS, GLOW, REACH, 0.7)
		add_child(_light)


func dark() -> bool:
	return GameState.flag(FLAG)


func _process(delta: float) -> void:
	if TimeStop.active():
		return
	_t += delta
	if dark() and _light != null:
		_light.queue_free()
		_light = null
	queue_redraw()


## How bright the stillglass is now.
func breath() -> float:
	return 0.0 if dark() else lerpf(LOW, 1.0, 0.5 + 0.5 * cos(_t * TAU / BREATH))


## Picture `i` of the sheet: 0 the throne with no light on it, 1 the light.
static func cell(i: int) -> Rect2:
	var wide := ART.get_width() * 0.5
	return Rect2(i * wide, 0, wide, ART.get_height())


## Where a picture stands in the world, from the origin.
static func place() -> Rect2:
	var size := cell(0).size / DENSITY
	return Rect2(Vector2(-size.x * 0.5, -size.y), size)


func _draw() -> void:
	draw_texture_rect_region(ART, place(), cell(0))
	var k := breath()
	if k <= 0.0:
		return
	var reach := Vector2(GreatBud.AIR, GreatBud.AIR) * 0.6
	draw_texture_rect(GreatBud.air(), Rect2(GLASS - reach, reach * 2.0), false, Color(GLOW, AIR_ALPHA * k))
	draw_texture_rect_region(ART, place(), cell(1), Color(1, 1, 1, STRENGTH * k))
