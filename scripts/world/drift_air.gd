class_name DriftAir
extends Node2D
## The air rising through a pocket of wrong gravity (GravityDrift; design bible 12.237):
## strands of pale light that climb, thickest at the floor they leave, with sides that tear
## and a head that breaks up into tongues. `shaders/drift_air.gdshader` draws it on the
## art's own grid (two art px to a world px); `tone_at` is the same sum, for the tests.

const SHADER := preload("res://shaders/drift_air.gdshader")
## The air's tones, from the haze between strands to a strand's crest. They are the
## stillglass's cool blue, not the hall's violet, so the air stands off its walls.
const RAMP: Array[Color] = [
	Color(0.2, 0.38, 0.62, 0.17), Color(0.2, 0.56, 0.72, 0.27),
	Color(0.34, 0.8, 0.86, 0.36), Color(0.7, 0.97, 0.95, 0.52)]
## The grain's side (cells); a power of two, since the shader wraps it with a mask.
const GRAIN := 64

static var _grain: Image
static var _grain_tex: ImageTexture

## The pocket's size (world px), and where in the grain it reads.
var size := Vector2(96, 200)
var seed_at := 0.0

var _mat: ShaderMaterial


static func grain() -> Image:
	if _grain == null:
		var rng := RandomNumberGenerator.new()
		rng.seed = 815
		_grain = Image.create(GRAIN, GRAIN, false, Image.FORMAT_R8)
		for y in GRAIN:
			for x in GRAIN:
				_grain.set_pixel(x, y, Color(rng.randf(), 0, 0))
		_grain_tex = ImageTexture.create_from_image(_grain)
	return _grain


func _ready() -> void:
	grain()
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("grain", _grain_tex)
	_mat.set_shader_parameter("ramp", PackedColorArray(RAMP))
	_mat.set_shader_parameter("size", size * 2.0)
	_mat.set_shader_parameter("seed", seed_at)
	material = _mat


## The air `t` seconds on.
func show_at(t: float) -> void:
	_mat.set_shader_parameter("t", t)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)


static func _cell(x: int, y: int) -> float:
	return grain().get_pixel(x & (GRAIN - 1), y & (GRAIN - 1)).r


static func noise(x: float, y: float) -> float:
	var ix := floori(x)
	var iy := floori(y)
	var fx := smoothstep(0.0, 1.0, x - ix)
	var fy := smoothstep(0.0, 1.0, y - iy)
	return lerpf(lerpf(_cell(ix, iy), _cell(ix + 1, iy), fx), lerpf(_cell(ix, iy + 1), _cell(ix + 1, iy + 1), fx), fy)


## The tone at art pixel `a` of a pocket `of` art px, `t` seconds on: 0 clear, 4 a crest.
static func tone_at(a: Vector2, of: Vector2, t: float, at := 0.0) -> int:
	var slow := a.y + t * 52.0
	var fast := a.y + t * 96.0
	var foot := of.y - a.y
	var spread := 0.25 + 0.75 * clampf(foot / 60.0, 0.0, 1.0)
	var west := (1.0 + 26.0 * noise(at + 3.5, slow / 40.0)) * spread
	var east := (1.0 + 26.0 * noise(at + 9.5, slow / 46.0)) * spread
	var side := clampf(minf(a.x - west, of.x - a.x - east) / 20.0, 0.0, 1.0)
	var head := clampf((a.y - 64.0 * noise(a.x / 15.0 + at, t * 0.5)) / 60.0, 0.0, 1.0)
	var whole := side * head * clampf(0.5 + foot / 16.0, 0.0, 1.0)
	var x := a.x + 60.0 * (noise(at + 21.5 + a.x / 120.0, slow / 58.0) - 0.5)
	var k := 0.55 * noise(x / 7.0 + at, slow / 84.0) + 0.45 * noise(x / 3.0 + at + 31.0, fast / 46.0)
	k += (whole - 1.0) * 0.75
	k += 0.05 - 0.12 * foot / of.y
	k += 0.16 * whole * clampf(1.0 - foot / 70.0, 0.0, 1.0)
	return 4 if k > 0.8 else (3 if k > 0.68 else (2 if k > 0.55 else (1 if k > 0.24 else 0)))
