class_name FallBody
extends Node2D
## The falling part of a fall, water or honey (design bible 12.234): one
## rectangle that shaders/fall.gdshader fills from what FallSheet bakes. Its
## owner sets `time` as the liquid runs, and draws the lip and the foot.

const SHADER := preload("res://shaders/fall.gdshader")

## How far the liquid has run (s).
var time := 0.0:
	set(value):
		time = value
		_pour()
## Over 1 lifts every tone (held water).
var tint := Color.WHITE:
	set(value):
		if value != tint:
			tint = value
			_mat.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))

var _liquid := {}
var _size := Vector2.ZERO
var _mat := ShaderMaterial.new()
var _fallen := Vector3i(-1, -1, -1)


## `size` px of a fall `high` px tall in all, from `from` px down it. `roofed`:
## it comes out from under stone.
func setup(liquid: Dictionary, size: Vector2, high: float, from: float, roofed: bool, alpha: float) -> void:
	_liquid = liquid
	_size = size
	var width := int(size.x * FallSheet.DENSITY)
	var rows := int(high * FallSheet.DENSITY)
	_mat.shader = SHADER
	_mat.set_shader_parameter("sheet", FallSheet.texture(liquid, width, -1))
	_mat.set_shader_parameter("threads_a", FallSheet.texture(liquid, width, 0))
	_mat.set_shader_parameter("threads_b", FallSheet.texture(liquid, width, 1))
	_mat.set_shader_parameter("spans", FallSheet.spans(liquid, width, rows, roofed))
	_mat.set_shader_parameter("notches", FallSheet.notches(liquid))
	var ramp := PackedVector3Array()
	for c: Color in FallSheet.ramp(liquid):
		ramp.append(Vector3(c.r, c.g, c.b))
	_mat.set_shader_parameter("ramp", ramp)
	_mat.set_shader_parameter("ropes", FallSheet.rope_count(liquid, width))
	_mat.set_shader_parameter("width", width)
	_mat.set_shader_parameter("rows", rows)
	_mat.set_shader_parameter("from_row", int(from * FallSheet.DENSITY))
	_mat.set_shader_parameter("body_alpha", alpha)
	_mat.set_shader_parameter("veil_alpha", liquid.veil)
	_mat.set_shader_parameter("clear", liquid.id == "honey")
	_mat.set_shader_parameter("shaded", FallSheet.SHADED if roofed else 0)
	_mat.set_shader_parameter("churn", liquid.churn)
	lean(0.0, 0)
	material = _mat
	_pour()


## Thrown off a lip that is fed from one side only (0 west, 1 east), the water's crest
## has dropped `drop` px by the far side, and nothing is drawn over it.
func lean(drop: float, side: int) -> void:
	_mat.set_shader_parameter("crest", drop * FallSheet.DENSITY)
	_mat.set_shader_parameter("fed_from", side)


## Whole art pixels only, so nothing shimmers between two.
func _pour() -> void:
	if _liquid.is_empty():
		return
	var at := FallSheet.fallen(_liquid, time)
	if at != _fallen:
		_fallen = at
		_mat.set_shader_parameter("fallen", at)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, _size), Color.WHITE)
