class_name RootCradle
extends Node2D
## The standing stone of the Root Shrine in its cradle of roots (room prop `root_cradle`,
## design bible 12.245): a root as thick as a man is tall comes down from the vault, parts
## over the stone, and meets the ground on both sides without touching it. The stone is the
## room's Meditation Shrine: the shrine under it draws no stone of its own, and its rune
## and the rims it throws on the roots brighten when the player rests. Scenery only: it
## stops no one. Packed by `tools/art/root_cradle.py`. The origin is the middle of its foot.

const ART: Texture2D = preload("res://assets/scenery/root_cradle.png")
## Canvas pixels to a world pixel.
const DENSITY := 2.0
## The rune, in world pixels from the origin.
const RUNE_AT := Vector2(0, -68)
## How near its foot a shrine is the one this stone stands for.
const HOUSES := 24.0
## How bright its light is at the bottom of a breath and at the top, and while someone rests.
const LOW := 0.8
const HIGH := 0.94
## The light it throws on the room (RoomLight).
const REACH := 230.0
## How strong the haze of its light in the hollow is.
const AIR_ALPHA := 0.24

var shrine: SaveShrine
var _t := 0.0


func _ready() -> void:
	z_index = -2
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# A room lays its props after its grid, so the shrine is here already.
	for n in get_parent().get_children():
		if n is SaveShrine and n.position.distance_to(position) < HOUSES:
			shrine = n
			shrine.house(REACH)


func _process(delta: float) -> void:
	if TimeStop.active():
		return
	_t += delta
	queue_redraw()


## How bright the light is now: a slow breath, the shrine's own, and full while someone rests.
func breath() -> float:
	var level := lerpf(LOW, HIGH, 0.5 + 0.5 * sin(_t * 2.0))
	return lerpf(level, 1.0, shrine.rest_glow() if shrine != null else 0.0)


## Picture `i` of the sheet: 0 the stone and the roots, 1 the light on them.
static func cell(i: int) -> Rect2:
	var wide := ART.get_width() * 0.5
	return Rect2(i * wide, 0, wide, ART.get_height())


## Where a picture stands in the world, from the origin.
static func place() -> Rect2:
	var size := cell(0).size / DENSITY
	return Rect2(Vector2(-size.x * 0.5, -size.y), size)


func _draw() -> void:
	var reach := Vector2(GreatBud.AIR, GreatBud.AIR)
	draw_texture_rect(GreatBud.air(), Rect2(RUNE_AT - reach, reach * 2.0), false, Color(SaveShrine.RUNE, AIR_ALPHA))
	draw_texture_rect_region(ART, place(), cell(0))
	draw_texture_rect_region(ART, place(), cell(1), Color(1, 1, 1, breath()))
