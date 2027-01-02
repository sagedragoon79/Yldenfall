class_name CrystalBlast
extends Node2D
## The light of a ball of stillglass that swells and bursts (design bible 12.282 and 12.284): the Heart's
## burst as a root lets it go (EvilHeart) and a crystal seed's (MeteorSeed). For `tell` seconds
## strokes of gold stand at `radius` from its middle, bent and pointed in at it, with air between them,
## and light from that edge to what bursts as it draws breath (12.284, 12.305, 12.307 and 12.308); then
## glass bursts out to that same edge over `fire` seconds and is gone. Neither is ever a closed ring, which would read as a shield (pass 880).
##
## A picture only: whoever owns it does the harm. The Stillstone holds it. The origin is the
## middle of the ball. shaders/crystal_blast.gdshader paints it.

## Every one of them, so that what would lie over its warning can stand back (Afterimage).
const GROUP := "crystal_blast"
## How far inside `radius` the body of what bursts has to stay, so the points round it are seen.
const POINTS_SHOW := 2.5
const SHADER := preload("res://shaders/crystal_blast.gdshader")
## Its light is stepped like the core's own.
const STEP_FPS := 20.0
## While it is a tell it lies behind the foes and the hero, and the burst is over them.
const TELL_Z := -1
const FIRE_Z := 3

var radius := 30.0
var tell := 0.7
var fire := 0.3
## How far under its middle the ground cuts it off.
var ground := 10000.0
## How big what bursts is, where its light ends (passes 864 and 883, 12.308).
var body := 0.0
var _t := 0.0


static func make(reach: float, tell_time: float, fire_time: float, ground_at := 10000.0, body_size := 0.0) -> CrystalBlast:
	var b := CrystalBlast.new()
	b.radius = reach
	b.tell = tell_time
	b.fire = fire_time
	b.ground = ground_at
	b.body = body_size
	return b


func _ready() -> void:
	add_to_group(GROUP)
	z_as_relative = false
	z_index = TELL_Z
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	material = mat
	_tell_light()


func bursting() -> bool:
	return _t >= tell


## How far through its tell it is, 0 to 1.
func tell_fraction() -> float:
	return clampf(_t / tell, 0.0, 1.0)


## What is left of the burst, 1 as it goes off to 0; -1 while it is a tell.
func burn() -> float:
	return clampf(1.0 - (_t - tell) / fire, 0.0, 1.0) if bursting() else -1.0


func _physics_process(delta: float) -> void:
	if TimeStop.active():
		return
	_t += delta
	if _t >= tell + fire:
		queue_free()
		return
	z_index = FIRE_Z if bursting() else TELL_Z
	_tell_light()


## Tells the shader what is lit, and when.
func _tell_light() -> void:
	var mat := material as ShaderMaterial
	mat.set_shader_parameter("radius", radius)
	mat.set_shader_parameter("k", tell_fraction())
	mat.set_shader_parameter("burn", burn())
	mat.set_shader_parameter("ground", ground)
	mat.set_shader_parameter("body", body)
	mat.set_shader_parameter("clock", floorf(_t * STEP_FPS) / STEP_FPS)


func _draw() -> void:
	draw_rect(Rect2(-radius, -radius, radius * 2.0, radius * 2.0), Color.WHITE)
