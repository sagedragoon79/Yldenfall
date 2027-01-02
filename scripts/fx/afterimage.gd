class_name Afterimage
extends Node2D
## A fading ghost of the player left behind during a dash: his own painted frame, in
## the dyes he wears, with his sword (design bible 12.215). It was a flat green
## silhouette until pass 793, which read as a rendering error behind him.

const LIFE := 0.22
## Dimmed and cooled a little, so the ghost sits behind the hero and is never him.
const TINT := Color(0.72, 0.84, 0.95)
const ALPHA := 0.5

var _sheet := PlayerVisual.SHEET_NAME
var _anim := "dash"
var _frame := 0
var _life := LIFE
var _sword: Array = []
var _reach := 0.0
## How far up him his middle is, and about how far he reaches from it.
const MIDDLE := 24.0


func setup(p: Player) -> void:
	global_position = p.global_position
	scale = Vector2(p.facing, 1)
	_sheet = p.visual.sheet
	_anim = p.visual.anim
	_frame = p.visual.frame
	material = p.visual.material
	modulate = tint()
	visible = not in_warning()
	if _sheet == PlayerVisual.HERO_SHEET:
		_sword = p.visual.sword_place()
		_reach = p.reach_bonus * 0.75
	z_index = -1


## What the ghost is drawn in now: faded from ALPHA to nothing over its life. It is the
## node's modulate and not the draw's tint, which the dye's shader would read as his paint.
func tint() -> Color:
	return Color(TINT, ALPHA * clampf(_life / LIFE, 0.0, 1.0))


func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
	modulate = tint()
	visible = not in_warning()


## Whether it would lie over the warning of a blast. Then it is not drawn: hero, ghost and shell in one
## place were one knot (pass 877, bible 12.302).
func in_warning() -> bool:
	if not is_inside_tree():
		return false
	for b: CrystalBlast in get_tree().get_nodes_in_group(CrystalBlast.GROUP):
		if not b.bursting() and b.global_position.distance_to(global_position - Vector2(0, MIDDLE)) < b.radius + MIDDLE:
			return true
	return false


func _draw() -> void:
	if not _sword.is_empty() and _sword[2]:
		HeroSword.draw(self, _sword[0], _sword[1], Color.WHITE, _reach)
	Sheet.draw(self, _sheet, _anim, _frame)
	if not _sword.is_empty() and not _sword[2]:
		HeroSword.draw(self, _sword[0], _sword[1], Color.WHITE, _reach)
