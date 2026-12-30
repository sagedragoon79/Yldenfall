class_name Crucible
extends Node2D
## The great crucible of the Smelter (room prop `crucible`), a Tower landmark: an iron
## pot as wide as a house, hung from a yoke on two chains and tipped to pour molten ore
## into a stone trough. The great furnace behind it (`GreatFurnace`) fills it from its
## spout, so it never runs dry. Sparks jump where the metal lands.
##
## Painted since pass 841 (design bible 12.264): the pass 840 grade saw "an excellent
## crucible that lights almost nothing". The pot and the trough are one PixelLab picture,
## packed by `tools/art/smelter_hall.py`; the metal that falls, the glints that run down
## the trough and the sparks are drawn here in the picture's own pixels, in steps of
## `STEP_FPS`. It is the room's sun: it lights the ground, the air and whoever passes.
##
## Scenery only: the metal never touches the walkway. The Stillstone holds it.
## The origin is the ground at the middle of the trough.

const ART: Texture2D = preload("res://assets/scenery/great_crucible.png")
## Canvas pixels to a world pixel.
const DENSITY := 2.0
## The rows of the picture the pot and the trough are on.
const POT_ROWS := Vector2(0, 360)
const TROUGH_ROWS := Vector2(366, 448)
## Where the pot's picture and the trough's start, in world pixels from the origin.
const POT_AT := Vector2(-164, -233)
const TROUGH_AT := Vector2(-112, -38)
## Where the pour leaves the pot's lip, and where it lands.
const LIP := Vector2(16, -120)
const LAND_Y := -28.0
## Where the furnace's spout lets go of its metal, and where that meets the pot's.
const FEED := Vector2(-82, -199)
const FEED_Y := -162.0
## The trough's channel from end to end, and its row, where glints run.
const CHANNEL := Rect2(-99, -29, 198, 2)
## Where the chains take the yoke, and where they end, above the room's ceiling.
const HOOKS: Array[Vector2i] = [Vector2i(-121, -233), Vector2i(15, -233)]
const CHAIN_TOP := -470

const OUTLINE := Color("120f19")  # night-0
## Iron, dark to lit (stone-1 to stone-4).
const IRON: Array[Color] = [Color("2f2c3a"), Color("4a465d"), Color("645e82"), Color("867ba2")]
## The metal, from its skin to white heat (ember-3, ember-4, gold-4, gold-5, gold-7).
const HEAT: Array[Color] = [Color("c02a20"), Color("e55439"), Color("f0c02e"), Color("edce6e"), Color("f7f1de")]
## Every tone drawn here, for the palette test.
const TONES := [OUTLINE, IRON[0], IRON[1], IRON[2], IRON[3], HEAT[0], HEAT[1], HEAT[2], HEAT[3], HEAT[4]]

## The light it throws: from the pot's mouth and from where the pour lands.
const GLOW := Color("f0923a")
const MOUTH := Vector2(-52, -157)
const REACH := 330.0
## How much of its color hangs in the air round the pour, near and far.
const AIR_ALPHA := 0.3
const AIR_FAR := 380.0
const AIR_FAR_ALPHA := 0.34
## The light on whoever walks past: how wide it falls, and how strong.
const WASH := Vector2(300, 210)
const WASH_ALPHA := 0.1
## Over every actor and under the near layers.
const WASH_Z := 3
## How dim it falls between two breaths.
const LOW := 0.84
## The metal's value on the picture's cold parts.
const TONE := Color(0.86, 0.86, 0.86)
## The metal's frames per second.
const STEP_FPS := 12.0

var t := 0.0
## Live sparks: [position, velocity, life].
var sparks: Array = []
var _rng := RandomNumberGenerator.new()
var _chains: ImageTexture
var _wash: Node2D
## The falling metal, drawn again only as its frame turns, and the sparks over it.
var _metal: Node2D
var _spray: Node2D
var _frame := -1


func _ready() -> void:
	z_index = -2
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_rng.seed = 11
	_chains = ImageTexture.create_from_image(build_chains())
	add_child(FallLight.new(Vector2(LIP.x, LAND_Y - 14.0), GLOW, REACH, 1.0))
	add_child(FallLight.new(MOUTH, GLOW, REACH, 1.0))
	_metal = Node2D.new()
	_metal.draw.connect(_draw_metal)
	add_child(_metal)
	_spray = Node2D.new()
	_spray.draw.connect(_draw_sparks)
	add_child(_spray)
	_wash = Node2D.new()
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_wash.material = mat
	_wash.z_as_relative = false
	_wash.z_index = WASH_Z
	_wash.draw.connect(_draw_wash)
	add_child(_wash)


## The point on the pot's lip the stream leaves from.
func lip() -> Vector2:
	return LIP


## How bright the metal is now: two slow, uneven beats.
func heat() -> float:
	return lerpf(LOW, 1.0, 0.5 + 0.3 * sin(t * 1.7) + 0.2 * sin(t * 4.9))


## Where the two pictures stand in the world, from the origin.
static func place(rows: Vector2, at: Vector2) -> Rect2:
	return Rect2(at, Vector2(ART.get_width() * 0.5, rows.y - rows.x) / DENSITY)


## The rows of picture `i` of the sheet: 0 with no light on it, 1 the light.
static func cell(rows: Vector2, i: int) -> Rect2:
	var wide := ART.get_width() * 0.5
	return Rect2(i * wide, rows.x, wide, rows.y - rows.x)


## The two chains, from the dark over the ceiling down to the yoke, baked once.
## The image's top left is at (HOOKS[0].x - 4, CHAIN_TOP - 8).
static func build_chains() -> Image:
	var from := chains_at()
	var img := Image.create(HOOKS[1].x - HOOKS[0].x + 9, HOOKS[0].y - from.y + 4, false, Image.FORMAT_RGBA8)
	var put := func(c: Vector2i, col: Color) -> void:
		var p := c - from
		if p.x >= 0 and p.y >= 0 and p.x < img.get_width() and p.y < img.get_height():
			img.set_pixel(p.x, p.y, col)
	for hook in HOOKS:
		_chain(put, hook)
	return img


static func chains_at() -> Vector2i:
	return Vector2i(HOOKS[0].x - 4, CHAIN_TOP - 8)


## A chain of iron links, face-on and edge-on in turn, every 8 pixels.
static func _chain(put: Callable, hook: Vector2i) -> void:
	var x := hook.x
	var y0 := hook.y - 2
	while y0 > CHAIN_TOP:
		var top := y0 - 8
		# The face-on link: an oval ring, lit on its left.
		for dy in range(1, 5):
			put.call(Vector2i(x - 2, top + dy), OUTLINE)
			put.call(Vector2i(x - 1, top + dy), IRON[3])
			put.call(Vector2i(x + 1, top + dy), IRON[1])
			put.call(Vector2i(x + 2, top + dy), OUTLINE)
		for dx in [-1, 1]:
			put.call(Vector2i(x + dx, top), OUTLINE)
			put.call(Vector2i(x + dx, top + 5), OUTLINE)
		put.call(Vector2i(x, top), IRON[2])
		put.call(Vector2i(x, top + 5), IRON[2])
		# The edge-on link through it.
		for dy in range(6, 8):
			put.call(Vector2i(x - 1, top + dy), OUTLINE)
			put.call(Vector2i(x, top + dy), IRON[2])
			put.call(Vector2i(x + 1, top + dy), OUTLINE)
		y0 = top


## A fall of metal at frame time `tq`, from `top` down to row `foot`: [rectangle, tone] in
## the picture's own pixels, a wavering column that thins as it falls, with a white heart.
static func fall_cells(top: Vector2, foot: float, wide: float, tq: float) -> Array:
	var out: Array = []
	var px := 1.0 / DENSITY
	var rows := int((foot - top.y) * DENSITY)
	for i in rows:
		var k := float(i) / rows
		var w := maxi(3, roundi(lerpf(wide, wide * 0.6, sqrt(k)) * DENSITY))
		var x := top.x + roundf((5.0 * sqrt(k) + sin(tq * 9.0 - i * 0.05) * 0.9) * DENSITY) / DENSITY
		var left := x - floorf(w * 0.5) * px
		var y := top.y + i * px
		out.append([Rect2(left, y, w * px, px), HEAT[1]])
		out.append([Rect2(left + px, y, (w - 2) * px, px), HEAT[2]])
		# Bright beads run down it.
		if w >= 5 and posmod(i - floori(tq * 220.0), 34) < 22:
			out.append([Rect2(left + 2 * px, y, (w - 4) * px, px), HEAT[4] if posmod(i - floori(tq * 220.0), 34) < 14 else HEAT[3]])
	return out


## The glints that run both ways down the trough from where the pour lands.
static func glints(tq: float) -> Array:
	var out: Array = []
	for i in 14:
		var way := -1.0 if i % 2 == 0 else 1.0
		var far := fposmod(tq * (26.0 + i * 1.7) + i * 23.0, 120.0)
		var x := LIP.x + 5.0 + way * far
		var long := 6.0 * (1.0 - far / 140.0)
		if x > CHANNEL.position.x and x + long < CHANNEL.end.x:
			out.append([Rect2(roundf(x * DENSITY) / DENSITY, CHANNEL.position.y + (i % 3) * 0.5, roundf(long * DENSITY) / DENSITY, 0.5), HEAT[4] if far < 40.0 else HEAT[3]])
	return out


func _process(delta: float) -> void:
	if TimeStop.active():
		return
	t += delta
	if _rng.randf() < delta * 26.0:
		var at := Vector2(LIP.x + 5.0 + _rng.randf_range(-4, 4), LAND_Y)
		sparks.append([at, Vector2(_rng.randf_range(-90, 90), _rng.randf_range(-190, -60)), _rng.randf_range(0.35, 0.8)])
	for s: Array in sparks:
		s[1].y += 380.0 * delta
		s[0] += s[1] * delta
		s[2] -= delta
	sparks = sparks.filter(func(s: Array) -> bool: return s[2] > 0.0)
	if floori(t * STEP_FPS) != _frame:
		_frame = floori(t * STEP_FPS)
		_metal.queue_redraw()
	queue_redraw()
	_spray.queue_redraw()
	_wash.queue_redraw()


func _draw() -> void:
	var lit := heat()
	var pour := Vector2(LIP.x, LAND_Y - 20.0)
	_air(self, pour, Vector2(AIR_FAR, AIR_FAR), AIR_FAR_ALPHA)
	_air(self, MOUTH, Vector2(150, 110), AIR_ALPHA * lit)
	_air(self, pour, Vector2(170, 120), AIR_ALPHA * lit)
	draw_texture(_chains, Vector2(chains_at()))
	draw_texture_rect_region(ART, place(POT_ROWS, POT_AT), cell(POT_ROWS, 0), TONE)
	draw_texture_rect_region(ART, place(TROUGH_ROWS, TROUGH_AT), cell(TROUGH_ROWS, 0), TONE)
	draw_texture_rect_region(ART, place(POT_ROWS, POT_AT), cell(POT_ROWS, 1), Color(1, 1, 1, lit))
	draw_texture_rect_region(ART, place(TROUGH_ROWS, TROUGH_AT), cell(TROUGH_ROWS, 1), Color(1, 1, 1, lit))


func _draw_metal() -> void:
	var tq := floorf(t * STEP_FPS) / STEP_FPS
	for c: Array in fall_cells(FEED, FEED_Y, 5.0, tq + 0.4) + fall_cells(LIP, LAND_Y, 8.0, tq) + glints(tq):
		_metal.draw_rect(c[0], c[1])


func _draw_sparks() -> void:
	for s: Array in sparks:
		var life: float = s[2]
		_spray.draw_rect(Rect2((s[0] * DENSITY).floor() / DENSITY, Vector2.ONE * (1.0 if life > 0.3 else 0.5)), HEAT[4] if life > 0.4 else HEAT[2])


## The warm light that falls on whoever walks past.
func _draw_wash() -> void:
	_air(_wash, Vector2(LIP.x, LAND_Y - 20.0), WASH, WASH_ALPHA * heat())


static func _air(on: CanvasItem, at: Vector2, reach: Vector2, alpha: float) -> void:
	on.draw_texture_rect(GreatBud.air(), Rect2(at - reach, reach * 2.0), false, Color(GLOW, alpha))
