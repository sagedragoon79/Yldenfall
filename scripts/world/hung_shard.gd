class_name HungShard
extends Node2D
## The hung shard of the Drift Well (room prop `hung_shard`, design bible 12.249): a splinter
## of the meteor, three times a man's height, that never finished falling. It hangs in the
## well's great updraft and is why the pull is wrong here. The stillglass in its split lights
## the well, and loose stones drift round it, each on a path of its own. The Stillstone holds
## them all. Scenery only: it stops no one, and the drift is the room's own (`v`).
## Packed by `tools/art/hung_shard.py`. The origin is the ground under it.

const ART: Texture2D = preload("res://assets/scenery/hung_shard.png")
## Canvas pixels to a world pixel.
const DENSITY := 2.0
## The stones' cells, along the sheet's foot, in canvas pixels, and how many there are.
const CELL := 44.0
const STONES := 5
## How far its lowest root hangs over the ground, in world pixels.
const HANGS := 58.0
## The middle of the split, in world pixels from the origin.
const SPLIT := Vector2(3, -168)
const GLOW := Color("51a5cd")  # sky-4
## The light it throws on the walls and floors near it (RoomLight).
const REACH := 330.0
const AIR_ALPHA := 0.46
## How far it rides up and down, in world pixels, and how long one ride takes (s).
const RIDE := 4.0
const RIDE_TIME := 7.0
const LOW := 0.78
## Where the loose stones hang, from the split, in world pixels, and which stone each is.
const LOOSE := [
	[Vector2(-78, -64), 0], [Vector2(70, -92), 1], [Vector2(96, -18), 0], [Vector2(-104, 6), 2],
	[Vector2(-62, 58), 1], [Vector2(74, 52), 2], [Vector2(-92, -108), 3], [Vector2(52, 98), 3],
	[Vector2(-36, 112), 4], [Vector2(112, -62), 4], [Vector2(-54, -22), 4], [Vector2(56, 12), 3],
]

var _t := 0.0


func _ready() -> void:
	z_index = -2
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(FallLight.new(SPLIT, GLOW, REACH, 1.0))


func _process(delta: float) -> void:
	if TimeStop.active():
		return
	_t += delta
	queue_redraw()


## How far up the shard rides now, on the art's own grid.
func ride() -> float:
	return snappedf(sin(_t * TAU / RIDE_TIME) * RIDE, 1.0 / DENSITY)


## How bright its light is now: brightest at the top of its ride.
func glow() -> float:
	return lerpf(LOW, 1.0, 0.5 + 0.5 * sin(_t * TAU / RIDE_TIME))


## Where loose stone `i` is now, from the split: it rides slower than the shard or faster.
func stone_at(i: int) -> Vector2:
	var home: Vector2 = LOOSE[i][0]
	var pace := TAU / (RIDE_TIME * (0.8 + 0.13 * float(i % 5)))
	var off := Vector2(sin(_t * pace * 0.6 + i * 2.1) * 3.0, sin(_t * pace + i * 1.7) * 7.0)
	return (home + off).snapped(Vector2.ONE / DENSITY)


## Picture `i` of the shard: 0 with no light in it, 1 its light.
static func cell(i: int) -> Rect2:
	var wide := ART.get_width() * 0.5
	return Rect2(i * wide, 0, wide, ART.get_height() - CELL)


## Where the shard hangs in the world, from the origin.
static func place() -> Rect2:
	var size := cell(0).size / DENSITY
	return Rect2(Vector2(-size.x * 0.5, -HANGS - size.y), size)


func _draw() -> void:
	var reach := Vector2(GreatBud.AIR, GreatBud.AIR) * 1.3
	draw_texture_rect(GreatBud.air(), Rect2(SPLIT - reach, reach * 2.0), false, Color(GLOW, AIR_ALPHA * glow()))
	var half := Vector2(CELL, CELL) * 0.5 / DENSITY
	for i in LOOSE.size():
		draw_texture_rect_region(ART, Rect2(SPLIT + stone_at(i) - half, half * 2.0), Rect2(LOOSE[i][1] * CELL, ART.get_height() - CELL, CELL, CELL))
	var at := place()
	at.position.y -= ride()
	draw_texture_rect_region(ART, at, cell(0))
	draw_texture_rect_region(ART, at, cell(1), Color(1, 1, 1, glow()))
