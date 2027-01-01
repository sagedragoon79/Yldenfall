class_name StillMere
extends Node2D
## The water of the Hall of Audience (room prop `still_mere`, design bible 12.270): the flood
## behind the walk, reaching back to the first king's feet. It fills the hall from wall to
## wall, `RISE` px up from the ground it is placed on, and mirrors what stands over its far
## shore: the zone's own backdrop, upside down, in strips that sway.
##
## Pass 870 (bible 12.295): it is pale only far off. Near you the eye goes into still water
## and not along it, so there it is deep and dark, with no light lying on it. That near part
## is as tall as whoever wades before it: their paint is the lighter thing, head to boot.
##
## It is scenery: you wade in the room's `tide:`, which stands in front of it, and it goes
## with that water once Thane Vorrund is at rest. The Stillstone holds its sway.

const RISE := 88.0
## The mirror is laid in strips this tall, and a strip sways this far at the near shore (px).
const STRIP := 4.0
const SWAY := 3.0
const PACE := 0.9
## The water's own tone, from the far shore to the near one in TONES flat steps, laid over the
## mirror (the backdrop's shader draws a layer solid, so the mirror can't be thinned). It lies
## at VEIL at the far shore, and at VEIL_NEAR where you see into it and not along it.
const FAR := Color("6d9fae")
const NEAR := Color("10283a")
const TONES := 6
const VEIL := 0.52
const VEIL_NEAR := 0.86
## How far down the water (0 the far shore, 1 the near one) it is at its deepest: from there
## to your feet is WADER px, the hero's height to his hair (a foe's since pass 870), and no dash of light lies on it.
const WADER := 60.0
const DEEP_AT := 1.0 - WADER / RISE
## The pale far shore, and the light that lies down the water under the break in the mist.
const SHORE := Color("9cc8cc")
const LIGHT := Color("c4e4e2")
## Half the light's width at the far shore and at the near one, px, and its dashes.
const PATH := Vector2(120, 210)
const DASH := Vector2i(6, 26)
## How far to the east of the prop the light lies.
const PATH_AT := 16.0
## The light that falls through the break in the vault onto the walk (bible 12.298), from the prop: a pool on the
## stone you fight on, with nothing in the air behind a figure's chest.
const POOL_AT := Vector2(0, -14)
const POOL_LIGHT := Color("cdd8ff")
const POOL_REACH := 110.0

## The hall's width (px), from the room.
var wide := 960.0
var _t := 0.0
var _mirrors: Array[Node2D] = []
var _backdrop: Backdrop


func _ready() -> void:
	z_index = -4
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if GameState.flag(Tide.DRAIN_FLAG):
		hide()
	for suffix: String in Backdrop.LAYERS:
		var m := Node2D.new()
		m.name = suffix
		m.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		m.draw.connect(_draw_mirror.bind(m, suffix))
		add_child(m)
		_mirrors.append(m)
	var pool := PoolLight.new()
	pool.name = "pool"
	pool.position = POOL_AT
	pool.add_to_group(RoomLight.GROUP)
	add_child(pool)
	var top := Node2D.new()
	top.name = "light"
	top.draw.connect(_draw_light.bind(top))
	add_child(top)
	_mirrors.append(top)


func _process(delta: float) -> void:
	visible = not GameState.flag(Tide.DRAIN_FLAG)
	if not visible:
		return
	if not TimeStop.active():
		_t += delta
	if not is_instance_valid(_backdrop):
		_backdrop = get_tree().get_first_node_in_group(Backdrop.GROUP) as Backdrop
	for m in _mirrors:
		m.queue_redraw()


## The water's box, from the origin.
func box() -> Rect2:
	return Rect2(-wide * 0.5, -RISE, wide, RISE)


## How far strip `i` of the mirror has swayed at `t` (whole px): nothing at the far shore,
## up to SWAY at the near one.
static func sway(i: int, t: float) -> float:
	var near := float(i) * STRIP / RISE
	return roundf(sin(t * PACE + i * 1.7) * SWAY * near)


## The dashes of light on the water at `t`: each a box from the origin, on the strips' rows,
## within the light's width there.
static func dashes(t: float) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for i in range(1, int(RISE * DEEP_AT / STRIP)):
		var near := float(i) * STRIP / RISE
		var half := lerpf(PATH.x, PATH.y, near)
		for k in 5:
			var h := posmod(hash(Vector2i(i, k)), 9973)
			if h % 5 == 0:
				continue
			var long := float(DASH.x + h % (DASH.y - DASH.x)) * lerpf(0.5, 1.0, near)
			# Each breathes at its own time, so the light is never one still pattern.
			long = roundf(long * (0.75 + 0.25 * sin(t * PACE + h)))
			var at := lerpf(-half, half, (k + float(h % 89) / 89.0) / 5.0)
			out.append(Rect2(roundf(PATH_AT + at - long * 0.5) + sway(i, t), -RISE + i * STRIP, long, 1.0 if near < 0.5 else 2.0))
	return out


## How deep you see in strip `i`, in TONES flat steps: 0 at the far shore, 1 from DEEP_AT on.
static func depth(i: int) -> float:
	var near := float(i) * STRIP / RISE
	return minf(floorf(near / DEEP_AT * (TONES - 1)) / (TONES - 1), 1.0)


## The water's tone in strip `i`: palest at the far shore.
static func tone(i: int) -> Color:
	return FAR.lerp(NEAR, depth(i))


## How much of the mirror the water hides in strip `i`.
static func veil(i: int) -> float:
	return lerpf(VEIL, VEIL_NEAR, depth(i))


## The breaks in the far shore's line: each run [first px, length] from the west end.
static func shore_runs(width: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var x := 0.0
	var k := 0
	while x < width:
		var h := posmod(hash(k * 7919 + 847), 9973)
		var long := 14.0 + h % 50
		out.append(Vector2(x, minf(long, width - x)))
		x += long + 3.0 + h % 11
		k += 1
	return out


func _draw() -> void:
	draw_rect(box(), NEAR)


## The backdrop's layer `suffix` upside down over the water, from its far shore toward you.
func _draw_mirror(m: Node2D, suffix: String) -> void:
	var layer: Sprite2D = _backdrop.layer_sprite(suffix) if is_instance_valid(_backdrop) else null
	if layer == null:
		return
	m.material = layer.material
	var b := box()
	var shore := to_global(b.position)
	var per := layer.scale.x
	# What the layer shows at the far shore's west end, in its own pixels.
	var from := (shore - layer.global_position) / per
	var tall := STRIP / per
	for i in int(RISE / STRIP):
		var src := Rect2(from.x - sway(i, _t) / per, from.y - (i + 1) * tall, b.size.x / per, tall)
		if src.position.y < 0.0:
			break
		m.draw_set_transform(Vector2(b.position.x, b.position.y + (i + 1) * STRIP), 0.0, Vector2(1, -1))
		m.draw_texture_rect_region(layer.texture, Rect2(0, 0, b.size.x, STRIP), src)


func _draw_light(top: Node2D) -> void:
	var b := box()
	for i in int(RISE / STRIP):
		top.draw_rect(Rect2(b.position.x, b.position.y + i * STRIP, b.size.x, STRIP), Color(tone(i), veil(i)))
	for d in dashes(_t):
		top.draw_rect(d, Color(LIGHT, 0.55))
	# The far shore: a pale line, broken where the water laps the stone.
	for run in shore_runs(b.size.x):
		top.draw_rect(Rect2(b.position + Vector2(run.x, 0), Vector2(run.y, 1)), Color(SHORE, 0.8))
		top.draw_rect(Rect2(b.position + Vector2(run.x + 3.0, 1), Vector2(maxf(run.y - 6.0, 1.0), 1)), Color(SHORE, 0.3))


## The pool as `RoomLight` gathers it.
class PoolLight extends Node2D:
	var glow_color := POOL_LIGHT
	var glow_radius := POOL_REACH
