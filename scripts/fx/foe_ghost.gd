class_name FoeGhost
extends Node2D
## A fading copy of a great foe's own frame, left behind it as it leaps or runs (design bible
## 12.240): it says how fast it goes and which way. It is drawn under every actor, it is dim, and it
## never hurts.

const LIFE := 0.2
const ALPHA := 0.34

## What it is made of, back to front: [place, sheet, animation, frame].
var _parts: Array = []
var _life := LIFE


## `parts` as above, in the foe's own space. Put it where the foe is once it is in the room.
func setup(foe: Enemy, parts: Array) -> void:
	_parts = parts
	material = foe.material
	modulate.a = ALPHA
	z_index = -1


func _physics_process(delta: float) -> void:
	# What a stopped foe left hangs in the air with it.
	if TimeStop.active():
		return
	_life -= delta
	modulate.a = ALPHA * clampf(_life / LIFE, 0.0, 1.0)
	if _life <= 0.0:
		queue_free()


func _draw() -> void:
	for p: Array in _parts:
		draw_set_transform_matrix(p[0])
		Sheet.draw(self, p[1], p[2], p[3])
