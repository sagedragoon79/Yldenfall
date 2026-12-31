class_name BloomStalk
extends Node2D
## The Everbloom's stalk (room prop `bloom_stalk`, design bible 12.59 and 12.276), the back
## of the Veins: three great strands of flesh, braided, as thick as the hero is tall, from
## roots on the floor of the shaft to the vault where the core hangs between its two limbs.
## The room's sign tells that "the light that fled the throne runs up these veins to the core".
##
## Six wounds are open in it, one for each LightVein in the room, lowest first. While its vein
## is whole a wound burns, and bands of brighter light climb it to the core. Cut the vein and
## its wound goes dark, for good once the core is starved (the veins stay cut). It is the
## core's health bar at the scale of the room.
##
## Painted (pass 851): `tools/art/bloom_stalk.py` packs it, the stalk with no light in it and
## its light alone, side by side. The light is stepped like the veins' own (12.37). Scenery
## only. The origin is the bottom center of the prop's tile, on the floor; the stalk's axis is
## `AXIS` to its right, the middle of the shaft.

const ART: Texture2D = preload("res://assets/scenery/bloom_stalk.png")
## Canvas pixels to a world pixel.
const DENSITY := 2.0
## The color of its light in the air (sky-2, VeinGlow). The wounds go up to sky-4 and the veins
## themselves to sky-7, so they stay the brightest things in the shaft.
const LINE := Color("2b5278")

## How tall the stalk stands: from the Veins' floor to its vault.
const HEIGHT := 992
## The stalk's axis, from the origin.
const AXIS := 8
## The picture's rectangle, in world pixels from the origin.
const IMG := Rect2i(AXIS - 96, -HEIGHT, 192, HEIGHT)
## The heights over the floor that part the six wounds, one from the next.
const PARTS: Array[float] = [72.0, 212.0, 340.0, 500.0, 656.0, 770.0, 900.0]
const CHANNELS := 6
## How far the trunk reaches to either side of its axis, every REACH_STEP px up from the floor,
## less the roots that wrap its two joins: what a shelf grows from (PlankSupports).
const REACH: Array[float] = [94.0, 69.0, 53.0, 52.0, 46.0, 44.0, 44.0, 46.0, 46.0, 46.0, 46.0, 46.0, 44.0, 45.0, 47.0, 48.0,
		46.0, 44.0, 44.0, 46.0, 46.0, 46.0, 46.0, 46.0, 46.0, 44.0, 55.0, 70.0, 84.0, 96.0, 96.0]
const REACH_STEP := 32.0
## How bright a wound burns between bands of light, how tall a band is, how far apart they
## run, how fast they climb (px a second), and the steps a second the light is drawn at.
const REST := 0.7
const BAND := 20.0
const APART := 124.0
const CLIMB := 46.0
const STEP_FPS := 10.0

var t := 0.0
var _step := -1
var _state := -1
var _veins: Array = []
var _found := false
## The light the veins give the shaft's air (12.140).
var glow: VeinGlow


func _ready() -> void:
	z_index = -2
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	glow = VeinGlow.new()
	glow.name = "VeinGlow"
	glow.stalk = self
	add_child(glow)


func _process(delta: float) -> void:
	# The Stillstone holds the core and its beams (8.9), and the light with them.
	if not TimeStop.active():
		t += delta
	var step := int(t * STEP_FPS)
	var state := lit_mask()
	if step != _step or state != _state:
		if state != _state and glow != null:
			glow.queue_redraw()
		_step = step
		_state = state
		queue_redraw()


## The room's veins, lowest first: wound `i` is fed by vein `i`.
func veins() -> Array:
	if not _found and get_parent() != null:
		_found = true
		for n: Node in get_parent().get_children():
			if n is LightVein:
				_veins.append(n)
		_veins.sort_custom(func(a: LightVein, b: LightVein) -> bool: return a.position.y > b.position.y)
	return _veins


## Whether wound `i` burns: its vein is whole.
func lit(i: int) -> bool:
	var v := veins()
	if i < 0 or i >= v.size():
		return false
	return is_instance_valid(v[i]) and not (v[i] as LightVein).is_cut


## The lit wounds, as bits.
func lit_mask() -> int:
	var mask := 0
	for i in CHANNELS:
		if lit(i):
			mask |= 1 << i
	return mask


## How far the trunk reaches from its axis `h` px over the floor, or -1 past either end.
static func reach(h: float) -> float:
	if h < 0.0 or h > HEIGHT:
		return -1.0
	return REACH[mini(int(h / REACH_STEP), REACH.size() - 1)]


## Wound `i`'s rows of the picture, in world pixels from the origin.
static func wound(i: int) -> Rect2:
	return Rect2(IMG.position.x, -PARTS[i + 1], IMG.size.x, PARTS[i + 1] - PARTS[i])


## Where in the texture the part `at` of the stalk lies (picture 0 the stalk, 1 its light).
static func cell(picture: int, at: Rect2) -> Rect2:
	return Rect2((at.position - Vector2(IMG.position) + Vector2(picture * IMG.size.x, 0)) * DENSITY, at.size * DENSITY)


## The bands of light on wound `i` at step `step`.
static func bands(i: int, step: int) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var on := wound(i)
	var foot := fposmod(roundf(step * CLIMB / STEP_FPS), APART) - APART
	while foot < HEIGHT:
		var band := Rect2(on.position.x, -foot - BAND, on.size.x, BAND).intersection(on)
		if band.has_area():
			out.append(band)
		foot += APART
	return out


func _draw() -> void:
	var all := Rect2(IMG)
	draw_texture_rect_region(ART, all, cell(0, all))
	for i in CHANNELS:
		if not lit(i):
			continue
		draw_texture_rect_region(ART, wound(i), cell(1, wound(i)), Color(1, 1, 1, REST))
		for band in bands(i, _step):
			draw_texture_rect_region(ART, band, cell(1, band))
