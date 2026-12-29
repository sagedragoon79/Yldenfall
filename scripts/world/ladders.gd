class_name Ladders
extends Node2D
## The room's ladders (legend `"`, design bible 6.11 and 12.257): painted wood, one style to a
## zone, drawn behind the tiles so the top cell's plank sits over the rails. The rails stand
## on above the plank as posts to hold, and a ladder that hangs in the air ends in cut rails.
## Climbing is the player's (`Player.on_ladder`); this only draws them. Packed by
## `tools/art/ladders.py`.

const ART: Texture2D = preload("res://assets/scenery/ladders.png")
## Canvas pixels to a world pixel.
const DENSITY := 2.0
## The sheet, in canvas pixels: a column to a style, and the posts, the run and the foot down it.
const COLUMNS := ["wood", "weathered", "iron", "grown"]
const WIDTH := 76.0
const POSTS := 56.0
const RUN := 96.0
const FOOT := 12.0
## World pixels from one rung to the next, counted from the ladder's top.
const PITCH := 12.0
## The zones whose ladders are not plain lashed wood.
const STYLES := {"haar": "weathered", "tower": "iron", "boughs": "grown"}

var cells := {}
var style := "wood"
## Whether a cell is solid ground, for the ladder's foot.
var stone := func(_c: Vector2i) -> bool: return true


func _ready() -> void:
	z_index = -1
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Each ladder: its x and top cell, and how many cells it runs down.
func runs() -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for c: Vector2i in cells:
		if cells.has(c + Vector2i.UP):
			continue
		var n := 1
		while cells.has(c + Vector2i(0, n)):
			n += 1
		out.append(Vector3i(c.x, c.y, n))
	return out


func _draw() -> void:
	for run in runs():
		var mid := (run.x + 0.5) * Room.TILE
		var top := float(run.y * Room.TILE)
		var tall := float(run.z * Room.TILE)
		_piece(mid, top - POSTS / DENSITY, 0.0, POSTS)
		var y := 0.0
		while y < tall:
			_piece(mid, top + y, POSTS, minf(RUN, (tall - y) * DENSITY))
			y += RUN / DENSITY
		if not stone.call(Vector2i(run.x, run.y + run.z)):
			_piece(mid, top + tall, POSTS + RUN, FOOT)


func _piece(mid: float, y: float, from: float, rows: float) -> void:
	var at := Rect2(mid - WIDTH / DENSITY / 2.0, y, WIDTH / DENSITY, rows / DENSITY)
	draw_texture_rect_region(ART, at, Rect2(COLUMNS.find(style) * WIDTH, from, WIDTH, rows))
