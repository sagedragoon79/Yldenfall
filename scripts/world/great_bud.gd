class_name GreatBud
extends Node2D
## The great bud of the Threshold (room prop `great_bud`, design bible 12.244): a sealed
## flower of the Everbloom, taller than four men, hung by its stem from the vault. Two of
## its petals have parted, and the stillglass in the split lights the hall and whoever
## stands under it. It beats with the Everbloom's heart, and goes dark for good when the
## flower is cut. The Stillstone holds its beat. Scenery only: it stops no one.
## Packed by `tools/art/great_bud.py`. The origin is the top of the prop's tile, under the
## roof, at the stem's middle.

const ART: Texture2D = preload("res://assets/scenery/great_bud.png")
## Canvas pixels to a world pixel.
const DENSITY := 2.0
## How far the stem's top stands up in the roof, in world pixels.
const SUNK := 12.0
## The middle of the split, in world pixels from the origin.
const SPLIT := Vector2(0, 134)
const GLOW := Color("51a5cd")  # sky-4
## How bright its light is between beats and at the top of one.
const REST := 0.74
const LIT := 1.0
## The light it throws on the flesh near it and on the ground under it (RoomLight).
const REACH := 250.0
## How far a glow of its light in the air reaches, and how strong it is round the split.
const AIR := 180
const AIR_ALPHA := 0.3
## The haze its light hangs in over the knoll, so whoever stands there is dark on light:
## its middle from the origin, and its strength.
const HAZE := Vector2(0, 306)
const HAZE_ALPHA := 0.2

## The glow both are drawn with: `SoftGlow`'s falloff at one pixel to a block of its grain.
## At its full size a glow this wide took a third of the room's load to paint.
static var _air: ImageTexture

var _t := 0.0


func _ready() -> void:
	z_index = -2
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if alight():
		add_child(FallLight.new(SPLIT + Vector2(0, 40), GLOW, REACH, 1.0))


## Whether the Everbloom still feeds it.
func alight() -> bool:
	return not GameState.flag("cleared")


func _process(delta: float) -> void:
	if not alight() or TimeStop.active():
		return
	_t += delta
	queue_redraw()


## How bright the light is now: a sharp beat that fades, the corrupted foes' own.
func beat() -> float:
	var k := maxf(0.0, 1.0 - fmod(_t * CorruptionGrowth.BEAT, 1.0) * 2.0)
	return lerpf(REST, LIT, k)


## Picture `i` of the sheet: 0 the bud with no light in it, 1 its light.
static func cell(i: int) -> Rect2:
	var wide := ART.get_width() * 0.5
	return Rect2(i * wide, 0, wide, ART.get_height())


## Where a picture stands in the world, from the origin.
static func place() -> Rect2:
	var size := cell(0).size / DENSITY
	return Rect2(Vector2(-size.x * 0.5, -SUNK), size)


static func air() -> ImageTexture:
	if _air == null:
		var wide := AIR * 2 / FoeGlow.GRAIN
		var img := Image.create(wide, wide, false, Image.FORMAT_RGBA8)
		for y in wide:
			for x in wide:
				var level := FoeGlow.level_at(x * FoeGlow.GRAIN - AIR, y * FoeGlow.GRAIN - AIR, Vector2(AIR, AIR))
				img.set_pixel(x, y, Color(1, 1, 1, FoeGlow.level_alpha(level)))
		_air = ImageTexture.create_from_image(img)
	return _air


func _draw() -> void:
	if alight():
		var reach := Vector2(AIR, AIR)
		draw_texture_rect(air(), Rect2(HAZE - reach, reach * 2.0), false, Color(GLOW, HAZE_ALPHA))
		draw_texture_rect(air(), Rect2(SPLIT - reach, reach * 2.0), false, Color(GLOW, AIR_ALPHA))
	draw_texture_rect_region(ART, place(), cell(0))
	if alight():
		draw_texture_rect_region(ART, place(), cell(1), Color(1, 1, 1, beat()))
