class_name HeartLight
extends Node2D
## A spring's stolen light, shut in a withered bud that hangs over the Everbloom's heart (the
## Everbloom, phase 3, design bible 8.9 and 12.282). Each third of the core's life cut away
## with the Severance frees one: the bud opens and the spring's light pours out of it to the
## floor. It harms nobody, so it is dimmer than any blow, and dimmer still (`hush`) while the
## Heart winds one up. The origin is VAULT px under the vault it hangs from.
##
## The buds are painted (`tools/art/bloom_sockets.py`), shut and open; shaders/spring_fall.gdshader
## paints the light.

## Every one of them, for what they light (HeartVault).
const GROUP := "heart_light"
const ART: Texture2D = preload("res://assets/scenery/bloom_sockets.png")
const SHADER := preload("res://shaders/spring_fall.gdshader")
## Canvas pixels to a world pixel, and one bud's cell in the picture (`bloom_sockets.CELL`).
const DENSITY := 2.0
const CELL := Vector2(144, 192)
const BUDS := 3
## How far over the origin the picture's top lies: into the vault, so the stem has no cut end.
const VAULT := 22.0
## The open bud's mouth, from the origin, and half its width and height.
const MOUTH := Vector2(0, 38)
const GAPE := Vector2(15, 8)
## How long the light takes to pour down to the floor, and its first flash to die away.
const POUR_TIME := 0.6
const FRESH_TIME := 0.8
const HUSH_TIME := 0.15
const STEP_FPS := 12.0

var lit := false
## Which of the three painted buds it is.
var which := 0
## How far under the origin the floor lies (pixels).
var depth := 220.0
## Set by the Heart while it winds up a blow.
var hush := false
var _hushed := 0.0
var _t := 0.0
var _since := 0.0
var _light: Node2D


func light() -> void:
	if lit:
		return
	lit = true
	_since = 0.0
	Sfx.play("flood")
	queue_redraw()


func _ready() -> void:
	add_to_group(GROUP)
	z_index = -1
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	_light = Node2D.new()
	_light.name = "Light"
	_light.material = mat
	_light.draw.connect(_draw_light)
	add_child(_light)
	_tell_light()


func _process(delta: float) -> void:
	_t += delta
	_since += delta
	_hushed = move_toward(_hushed, 1.0 if hush else 0.0, delta / HUSH_TIME)
	_tell_light()


## How far it has poured, 0 to 1.
func poured() -> float:
	return minf(1.0, _since / POUR_TIME) if lit else 0.0


## How far it stands back from a blow on its way, 0 to 1.
func hushed() -> float:
	return _hushed


func _tell_light() -> void:
	_light.visible = lit
	var mat := _light.material as ShaderMaterial
	mat.set_shader_parameter("mouth", MOUTH)
	mat.set_shader_parameter("gape", GAPE)
	mat.set_shader_parameter("drop", depth - MOUTH.y)
	mat.set_shader_parameter("open", poured())
	mat.set_shader_parameter("fresh", maxf(0.0, 1.0 - _since / FRESH_TIME))
	mat.set_shader_parameter("hush", _hushed)
	mat.set_shader_parameter("clock", floorf(_t * STEP_FPS) / STEP_FPS)


func _draw_light() -> void:
	_light.draw_rect(Rect2(-60.0, MOUTH.y - 60.0, 120.0, depth - MOUTH.y + 60.0), Color.WHITE)


func _draw() -> void:
	var size := CELL / DENSITY
	draw_texture_rect_region(ART, Rect2(Vector2(-size.x * 0.5, -VAULT), size), Rect2(Vector2(which % BUDS, 1 if lit else 0) * CELL, CELL))
