class_name HardAmber
extends Node2D
## The Heartwood's sap once its spring is restored: pools set hard, walked on
## (bible 4.4). Each pool shows one stretch of a painted cross section
## (tools/art/ambergen.py), its worn crust at the top and dark at its foot, with
## a contact shade where it meets the wood. It is drawn over the amber tiles,
## which are what you stand on.

const ART := preload("res://assets/tiles/hard_amber.png")
## Art texels to a room pixel.
const DENSITY := 2.0
## The painting runs this long before its mirror begins (texels).
const RUN := 512
const SHADE := Color(0.05, 0.02, 0.02, 0.4)

## Tile -> true. Set before the node enters the tree.
var cells := {}
## Tile -> where column 0 of the room falls in the painting for its pool (texels).
var _start := {}


func _ready() -> void:
	for c: Vector2i in cells:
		if _start.has(c):
			continue
		# The whole pool, and how wide it is: it keeps to one side of the mirror when it fits.
		var pool: Array[Vector2i] = [c]
		_start[c] = 0
		var i := 0
		var west := c.x
		var east := c.x
		while i < pool.size():
			west = mini(west, pool[i].x)
			east = maxi(east, pool[i].x)
			for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var next := pool[i] + step
				if cells.has(next) and not _start.has(next):
					_start[next] = 0
					pool.append(next)
			i += 1
		var side := Room.TILE * int(DENSITY)
		var spare := maxi(RUN - (east - west + 1) * side, 0)
		var into := posmod(c.x * 97 + c.y * 41, spare / side + 1) * side
		for q in pool:
			_start[q] = into - west * side


## The cell at the crust, straight up from `c`.
func top_of(c: Vector2i) -> Vector2i:
	while cells.has(c + Vector2i.UP):
		c += Vector2i.UP
	return c


## The part of the painting (texels) that `c` shows. Under the painting's foot it stays at its darkest.
func window(c: Vector2i) -> Rect2:
	var side := Room.TILE * DENSITY
	var deep := minf((c.y - top_of(c).y) * side, ART.get_height() - side)
	return Rect2(fposmod(_start[c] + c.x * side, ART.get_width()), deep, side, side)


func _draw() -> void:
	var tile := float(Room.TILE)
	for c: Vector2i in cells:
		var at := Vector2(c) * tile
		draw_texture_rect_region(ART, Rect2(at, Vector2.ONE * tile), window(c))
	for c: Vector2i in cells:
		var at := Vector2(c) * tile
		for i in 3:
			if not cells.has(c + Vector2i.LEFT):
				draw_rect(Rect2(at.x, at.y + 2.0, 3.0 - i, tile - 2.0), Color(SHADE, SHADE.a * 0.5))
			if not cells.has(c + Vector2i.RIGHT):
				draw_rect(Rect2(at.x + tile - 3.0 + i, at.y + 2.0, 3.0 - i, tile - 2.0), Color(SHADE, SHADE.a * 0.5))
