class_name Taproot
extends Node2D
## The Ylden's taproot (Taproot Vault, a Heartwood landmark): a cable of great
## roots running from the ceiling into the floor, gnawed half through by
## Gnarlmaw, oozing sap from the bites. Once the Heartwood Spring is restored
## the sap in it runs again: amber climbs its furrows and fresh wood closes over
## the bites. Scenery only. The origin is the bottom center. Painted by
## `tools/art/taproot_paint.py` (design bible 12.235).

const ART: Texture2D = preload("res://assets/scenery/taproot.png")
## One picture in the sheet, in its own pixels: bitten, healed, and the sap in it.
const CELL := Vector2(560, 688)
## Canvas pixels to a world pixel.
const DENSITY := 2.0
## The floor's row in a picture; what is below it stands behind the floor.
const FLOOR_ROW := 672.0
## Bites on the root: (height above the floor, side, radius). The painter's BITES agree.
const BITES := [[210.0, 1, 26.0], [128.0, -1, 20.0], [70.0, 1, 16.0]]
## Where a drop of sap gathers, by bite: the tip of a painted thread, across from the
## middle and up from the floor.
const DRIPS := [Vector2(38.5, 133), Vector2(-38.5, 84), Vector2(51, 26)]
const DRIP_FALL := 60.0
const SAP := Color("e0902a")
const SAP_LIT := Color("f0c02e")
## The sap is drawn in bands this tall (picture pixels), each at its own point of the pulse.
const BAND := 8.0
## Its light in the room (RoomLight): faint at the bites, wide once the sap runs.
const GLOW := Color("e0902a")

var healed_flag := "spring:heartwood"
var _t := 0.0


func _ready() -> void:
	z_index = -2
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if healed():
		add_child(FallLight.new(Vector2(0, -80), GLOW, 130.0, 0.6))
	else:
		add_child(FallLight.new(Vector2(36, -200), GLOW, 60.0, 0.4))


func healed() -> bool:
	return GameState.flag(healed_flag)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


## Where picture `i` of the sheet is, from its row `y` down for `tall` rows.
static func cell(i: int, y := 0.0, tall := CELL.y) -> Rect2:
	return Rect2(i * CELL.x, y, CELL.x, tall)


## Where the picture's rows stand in the world.
static func place(y := 0.0, tall := CELL.y) -> Rect2:
	return Rect2(-CELL.x * 0.5 / DENSITY, (y - FLOOR_ROW) / DENSITY, CELL.x / DENSITY, tall / DENSITY)


## How bright the sap is at row `y`: the pulse climbs from the tips to the ceiling.
func pulse(y: float) -> float:
	var wave := 0.5 + 0.5 * sin(y * 0.02 + _t * 3.0)
	return 0.3 + 0.7 * wave * wave


func _draw() -> void:
	if healed():
		draw_texture_rect_region(ART, place(), cell(1))
		var y := 0.0
		while y < CELL.y:
			draw_texture_rect_region(ART, place(y, BAND), cell(2, y, BAND), Color(1, 1, 1, pulse(y)))
			y += BAND
		return
	draw_texture_rect_region(ART, place(), cell(0))
	for i in DRIPS.size():
		var phase := fmod(_t * 0.5 + i * 0.37, 1.0)
		var at: Vector2 = Vector2(DRIPS[i].x, -DRIPS[i].y)
		var fall := maxf(0.0, phase - 0.4) / 0.6
		var y := at.y + minf(DRIP_FALL, -at.y) * fall * fall
		var fade := 1.0 - fall * fall
		draw_rect(Rect2(at.x - 1.0, roundf(y * DENSITY) / DENSITY, 2.0, 3.0), Color(SAP, fade))
		draw_rect(Rect2(at.x - 1.0, roundf(y * DENSITY) / DENSITY + 0.5, 0.5, 1.0), Color(SAP_LIT, fade))
