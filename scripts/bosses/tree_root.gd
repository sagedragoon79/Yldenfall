class_name TreeRoot
extends Node2D
## A root of the Ylden lashing up through the floor of the Everbloom's heart
## to bind the core (the Everbloom, phase 3, design bible 8.9). The Tree fights
## alongside you on a rhythm: the floor under the core cracks and glows green
## for TELL seconds, then the root whips up, wraps the core and drags it down to
## the floor, where the Severance can reach it. It holds it for `hold`
## seconds and sinks back. It never hurts the player. The Stillstone holds it.
## The origin is on the floor where it breaks through.

signal struck

const TELL := 0.8
const LASH := 0.2
const SINK := 0.5
const SAP := Color("9af06a")
## One tall painted root (pass 877, bible 12.302; `tools/art/heart_eye.py`): it slides up out of the floor as
## far as it reaches. Two canvas pixels to a world pixel.
const ART: Texture2D = preload("res://assets/bosses/everbloom_heart/root.png")
const DENSITY := 2.0
## Its tip in the picture, world px from the left.
const TIP_AT := 23.5
## The floor splits this far to either side, over its own tiles, and the Tree's light comes up through it.
const SPLIT := 22.0
const SPLIT_LAYER := 1

## What it binds (the core). It reaches for wherever it is.
var target: Node2D
var hold := 2.4
var _t := 0.0
var _struck := false
var _split: Node2D


func _ready() -> void:
	# Behind the hero, and under the core it grips (EvilHeart._add_under), so it seems to hold it from below.
	z_index = EvilHeart.BODY_Z
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_split = Node2D.new()
	_split.z_as_relative = false
	_split.z_index = SPLIT_LAYER
	_split.draw.connect(_draw_split)
	add_child(_split)


## 0..1: how far up the root has reached toward its target.
func reach() -> float:
	if _t < TELL:
		return 0.0
	if _t < TELL + LASH:
		return (_t - TELL) / LASH
	if _t < TELL + LASH + hold:
		return 1.0
	return clampf(1.0 - (_t - TELL - LASH - hold) / SINK, 0.0, 1.0)


func telling() -> bool:
	return _t < TELL


func _tip() -> Vector2:
	if target == null or not is_instance_valid(target):
		return Vector2(0, -40)
	return target.global_position - global_position


func _physics_process(delta: float) -> void:
	if TimeStop.active():
		queue_redraw()
		return
	_t += delta
	if not _struck and _t >= TELL + LASH:
		_struck = true
		struck.emit()
		Sfx.play("crumble", 0.1)
		Feel.add_trauma(0.35)
	if _t >= TELL + LASH + hold + SINK:
		queue_free()
		return
	# The root's base follows the core across the floor while it is held.
	if _struck and target != null and is_instance_valid(target):
		global_position.x = move_toward(global_position.x, target.global_position.x, 200.0 * delta)
	queue_redraw()


## What of the picture is out of the floor when it reaches `up` px, and where that is drawn.
static func shown(up: float) -> Array[Rect2]:
	var size := ART.get_size()
	var rows := clampf(roundf(up * DENSITY), 0.0, size.y)
	return [Rect2(0, 0, size.x, rows), Rect2(-TIP_AT, -rows / DENSITY, size.x / DENSITY, rows / DENSITY)]


func _draw() -> void:
	_split.queue_redraw()
	var at := shown(-_tip().y * reach())
	if at[0].size.y > 0.0:
		draw_texture_rect_region(ART, at[1], at[0])


## The floor splits where it will come up, and the Tree's green light wells out. It never hurts.
func _draw_split() -> void:
	var k := clampf(_t / TELL, 0.0, 1.0)
	var fade := 1.0 if telling() else clampf(1.0 - (_t - TELL - LASH) / SINK, 0.0, 1.0)
	if fade <= 0.0:
		return
	for c: Array in EvilHeart.crack_cells(-SPLIT, 0.0, SPLIT * 2.0, k):
		_split.draw_rect(c[0], c[1] if c[1] == EvilHeart.OUTLINE else Color(SAP, fade))
	for i in 7:
		# Light stands up out of it in uneven blades, tallest in the middle.
		var x := (i - 3) * 5.0
		var tall := (6.0 + 16.0 * k) * (1.0 - absf(x) / (SPLIT * 1.2)) * (0.7 + 0.3 * sin(_t * 9.0 + i * 2.4))
		if absf(x) < SPLIT * k:
			for j in int(tall * DENSITY):
				_split.draw_rect(Rect2(x - 0.5, -(j + 1) / DENSITY, 1.5, 0.5), Color(SAP, fade * 0.85 * (1.0 - j / (tall * DENSITY))))
