class_name StillFlood
extends Node2D
## The great window of the Hall of Still Water (room prop `still_flood`, design bible 12.252).
## Nine years ago the flood broke through it, and the king's wish stopped it there: a torrent
## that hangs over the hall and never lands. It is the light he fights in. Nothing of it moves
## but its glow, and the Stillstone holds even that. When he weeps at last it falls, all at
## once, and past that the window stands dry.
## Packed by `tools/art/still_flood.py`. The origin is the ground at the picture's middle.

const ART: Texture2D = preload("res://assets/scenery/still_flood.png")
const FLAG := "boss:thane_vorrund"
## Canvas pixels to a world pixel.
const DENSITY := 2.0
## The middle of the torrent, and the light it throws on the stone near it.
const HEART := Vector2(0, -120)
const GLOW := Color("5cb4c8")
const REACH := 330.0
const AIR_ALPHA := 0.26
const LIGHT := 0.9
## One swell of its light (s), and how dim it falls.
const SWELL := 6.0
const LOW := 0.8
## How strong the water is drawn: behind a fight, it is a step under what stands before it.
const STRENGTH := 0.62
## While the king is up the whole window is hushed (12.297): what he and his blows stand before is darker than
## they are. How much of its light is left, and how long it takes to sink (s), which is most of his intro.
const HUSHED := Color(0.66, 0.68, 0.74)
const HUSH := 1.2
## How long it takes to fall once he is beaten (s).
const FALL := 1.5

var _t := 0.0
## How much of the torrent has come down: 0 it hangs, 1 it is gone.
var fallen := 0.0
## Set by the king as he gets up (`ThaneVorrund.set_state`), and how far the window has sunk: 0 to 1.
var fought := false
var hush := 0.0
var _light: FallLight


func _ready() -> void:
	z_index = -4
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if GameState.flag(FLAG):
		fallen = 1.0
		return
	_light = FallLight.new(HEART, GLOW, REACH, LIGHT)
	add_child(_light)


func _process(delta: float) -> void:
	if TimeStop.active():
		return
	_t += delta
	if fallen < 1.0 and GameState.flag(FLAG):
		if fallen == 0.0:
			Sfx.play("splash", 0.0, 2.0)
			Feel.add_trauma(0.35)
		fallen = minf(1.0, fallen + delta / FALL)
		if fallen >= 1.0 and _light != null:
			_light.queue_free()
			_light = null
	var was := hush
	hush = move_toward(hush, 1.0 if fought and not GameState.flag(FLAG) else 0.0, delta / HUSH)
	if _light != null:
		_light.glow_share = LIGHT * lerpf(1.0, HUSHED.g, hush)
	if fallen < 1.0 or _t < 1.0 or hush != was:
		queue_redraw()


## How bright the stopped water is now.
func swell() -> float:
	return lerpf(LOW, 1.0, 0.5 + 0.5 * cos(_t * TAU / SWELL))


## The window's light as it is drawn now: whole, or sunk behind a fight.
func shade() -> Color:
	return Color.WHITE.lerp(HUSHED, hush)


## Picture `i` of the sheet: 0 the window dry, 1 the water.
static func cell(i: int) -> Rect2:
	var wide := ART.get_width() * 0.5
	return Rect2(i * wide, 0, wide, ART.get_height())


## Where a picture stands in the world, from the origin.
static func place() -> Rect2:
	var size := cell(0).size / DENSITY
	return Rect2(Vector2(-size.x * 0.5, -size.y), size)


func _draw() -> void:
	draw_texture_rect_region(ART, place(), cell(0), shade())
	if fallen >= 1.0:
		return
	# It comes down as a fall does: its top edge drops faster and faster, on the art's grid.
	var part := cell(1)
	var at := place()
	var gone := roundf(fallen * fallen * at.size.y)
	var left := 1.0 - fallen * fallen
	var reach := Vector2(GreatBud.AIR, GreatBud.AIR)
	draw_texture_rect(GreatBud.air(), Rect2(HEART - reach, reach * 2.0), false, Color(GLOW, AIR_ALPHA * swell() * left * shade().g))
	draw_texture_rect_region(ART, Rect2(at.position + Vector2(0, gone), at.size - Vector2(0, gone)),
		Rect2(part.position + Vector2(0, gone * DENSITY), part.size - Vector2(0, gone * DENSITY)), Color(shade(), STRENGTH * lerpf(0.85, 1.0, swell())))
