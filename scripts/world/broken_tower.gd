class_name BrokenTower
extends Node2D
## A broken tower behind its own floors (room props `broken_tower_west` and
## `broken_tower_east`, design bible 12.251). The Sky Steps were a scatter of alike decks in
## the air, because nothing said that some of them are floors of one building. These are the
## walls those floors belong to: one torn out of the ground, still on its rock, and one
## standing on its island. A plank with a tower behind it takes no keel of its own (`backs`).
##
## Scenery only: it stops nothing. It stands well under the play plane's value, so a ledge
## is always the lighter thing. Packed by `tools/art/broken_towers.py`.
## The origin is the picture's top left corner. It is drawn once.

const ART := {
	"broken_tower_west": preload("res://assets/scenery/broken_tower_west.png"),
	"broken_tower_east": preload("res://assets/scenery/broken_tower_east.png"),
}
## Canvas pixels to a world pixel.
const DENSITY := 2.0
## From the prop's cell to the picture's corner, in world pixels, so each painted beam lies
## under the floor the room gives it.
const SHIFT := {"broken_tower_west": Vector2(-2, 2), "broken_tower_east": Vector2(-3, 2)}
const TONE := Color(0.6, 0.57, 0.62)

var kind := "broken_tower_west"


func _init(of := "broken_tower_west") -> void:
	kind = of


func _ready() -> void:
	z_index = -3
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Where the tower whose prop stands in `cell` is drawn, in world pixels.
static func place(of: String, cell: Vector2i) -> Rect2:
	return Rect2(Vector2(cell * Room.TILE) + SHIFT[of], ART[of].get_size() / DENSITY)


## The boxes of every tower in a room's `prop:` lines.
static func boxes(props: Array) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for spec: String in props:
		var parts := spec.split(",")
		if parts.size() >= 3 and ART.has(parts[2].strip_edges()):
			out.append(place(parts[2].strip_edges(), Vector2i(int(parts[0]), int(parts[1]))))
	return out


## True when a run of planks (row, first, last) is a floor of one of `towers`: its middle
## lies before the wall.
static func backs(towers: Array[Rect2], run: Vector3i) -> bool:
	var mid := Vector2((run.y + run.z + 1) * 0.5, run.x) * Room.TILE
	return towers.any(func(r: Rect2) -> bool: return r.has_point(mid))


func _draw() -> void:
	var art: Texture2D = ART[kind]
	draw_texture_rect(art, Rect2(Vector2.ZERO, art.get_size() / DENSITY), false, TONE)
