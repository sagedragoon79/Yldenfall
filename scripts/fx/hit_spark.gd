class_name HitSpark
extends Node2D
## The flash where a blade meets a foe (design bible 6.7): a white core, a ring and
## sharp rays thrown along the swing. It holds through the hit-stop, because hit-stop
## stops the game clock it counts down on, so the frozen frame shows the impact.
##
## Two looks (pass 529, bible 6.7): the code-drawn rays below, or a PixelLab VFX-tool
## sheet (assets/vfx/blade_spark.png, heavy_spark.png: a hot star that burns down while
## sparks spray forward and fall, 7 frames at 24 fps; its ring, read as a clock face, was
## taken out in pass 609 by tools/art/sparkfix.py). SHEET_SHIPPED holds
## the kept decision; the game option --spark-look=code|sheet forces one for a capture.

## The kept decision after the pass-529 trial (see docs/loop/pass-529.md).
const SHEET_SHIPPED := true
## Forced look for a capture or a test: "" follows SHEET_SHIPPED, else "code" or "sheet".
static var trial := ""
## The sheets, light and heavy, as the VFX tool exported them (PNG + JSON beside it).
const SHEET := "res://assets/vfx/blade_spark"
const HEAVY_SHEET := "res://assets/vfx/heavy_spark"
## The sheets are drawn at the game's detail (GameCamera.DETAIL): two sheet pixels to a
## world pixel, like every sprite and tile, so their grain matches the hero's.
const DENSITY := 2.0
## A spark this big or bigger (Player.HEAVY_SPARK is 1.6) plays the heavy sheet.
const HEAVY_AT := 1.3

const LIFE := 0.14
const CORE := Color("ffffff")
const RAY := Color("fff4d6")
const RING := Color("ffe9a8")
## A hot rim under each ray, so the spark reads even over a foe's white hit flash.
const RIM := Color("f07a28")
const RAYS := 5
## The impact streak (bible 6.7, pass 592): a long, thin, tapered blaze laid across
## the struck foe, the cut itself, for the first STREAK_LIFE of every spark, in
## both looks. Its length is in world pixels (a foe is 24 to 40 tall), scaled with
## the spark; it crosses the swing at STREAK_TILT, so a level swing cuts a diagonal.
## The sheet spark alone was 30 render pixels across on a 1280-wide frame.
const STREAK_LIFE := 0.16
## Since pass 599 it runs behind the foe (STREAK_Z), so it is long enough to come
## out past a 24 to 40 px body on the far side: the cut passes through.
const STREAK_LEN := 60.0
const STREAK_WIDTH := 3.0
const STREAK_TILT := 0.75
const STREAK_HOLD := 0.5
## The spark sits on the foe's near edge; the streak's middle is this far on, over its body.
const STREAK_AHEAD := 12.0
const STREAK := Color("ffffff")
const STREAK_GLOW := Color("ffe9a8")
## The streak's layer (pass 599): an absolute z under every actor (the hero and the
## foes draw at 0, a struck foe at Enemy.STRUCK_Z), with the room's decor, so the
## struck body covers the cut where they cross and the streak shows only where it
## passes beyond the silhouette. The spark itself stays on top, at the contact.
const STREAK_Z := -1
## The impact burst (pass 654, bible 6.7): the pass 650 grade still called the spark
## small. The star stays small so the foe reads through it; round it, for the first
## BURST_LIFE, BURST_RAYS thin spikes stand off the contact from BURST_INNER to
## BURST_REACH world px (every other one shorter, BURST_SHORT of it), BURST_WIDTH at
## the root and pointed at the tip, white in a hot rim, and pull outward as they go. They are lines with gaps between, so the struck
## foe still shows through the burst. Scaled with the spark (the heavy one is 1.6x).
const BURST_LIFE := 0.1
const BURST_RAYS := 8
## Pass 702 (bible 12.179): the pass 700 grade read the Spires hit frame as a tangle in
## orange and gold, and asked for a smaller burst: BURST_REACH 24 (34); the open middle stays.
const BURST_INNER := 10.0
const BURST_REACH := 24.0
const BURST_SHORT := 0.62
const BURST_WIDTH := 3.0
## Pass 657 (bible 12.133): the pass 655 grade found the burst covered a small foe.
## The spikes aimed into the struck foe (within BURST_INTO of the swing, by cosine)
## are not drawn, so the burst opens round the foe and back toward the hero; and a foe
## shorter than BURST_FIT_FULL px gets a shorter reach, in proportion, down to
## BURST_FIT_MIN of it. The middle stays BURST_INNER wide whatever the foe.
const BURST_INTO := 0.8
const BURST_FIT_FULL := 30.0
const BURST_FIT_MIN := 0.7
## The impact glow (pass 695, bible 12.172): the pass 690 grade still found "a small
## starburst, no impact frame". For the burst's life the blow lights the room behind
## it: BLOOM_BANDS stepped discs of warm light, BLOOM_RADIUS world px at the widest,
## centred between the contact and the cut's middle and drawn on the streak's layer
## under the cut, so the room behind the hero and the foe lights up while both stay
## drawn whole over it. Each band is a flat tone (pixel art, no smooth gradient), the
## bands stacked to BLOOM_ALPHA at the heart, each outer one fainter, so the rim
## fades out with no hard edge; it swells
## BLOOM_SWELL as it fades. Scaled with the spark (the heavy one is 1.6x).
const BLOOM_RADIUS := 48.0
const BLOOM_BANDS := 5
const BLOOM_ALPHA := 0.44
const BLOOM_SWELL := 0.25
const BLOOM := Color("ffd88a")
const BLOOM_HEART := Color("fff4d6")

var dir := Vector2.RIGHT
var size := 1.0
## How far the burst reaches for the struck foe, BURST_FIT_MIN to 1 (fit_for).
var fit := 1.0
var _life := LIFE
var _angles: Array[float] = []
## The sheet being played ({} for the code look): frames, pivot, fps.
var _sheet := {}
## How long this spark lives: LIFE for the code look, the sheet's run for the sheet.
var life := LIFE
## How strong the streak was in the last drawing (0 when none was drawn).
var streak_drawn := 0.0
## How strong the burst was in the last drawing (0 when none was drawn).
var burst_drawn := 0.0
## How strong the impact glow was in the last drawing (0 when none was drawn).
var bloom_drawn := 0.0
## The node the streak is drawn on, at STREAK_Z.
var streak_layer: Node2D

static var _sheets := {}


static func uses_sheet() -> bool:
	return trial == "sheet" or (trial == "" and SHEET_SHIPPED)


## A VFX-tool sheet cut into its frames once: {"frames", "pivot", "fps"}.
static func load_sheet(base: String) -> Dictionary:
	if not _sheets.has(base):
		var tex := load(base + ".png") as Texture2D
		var meta: Dictionary = (load(base + ".json") as JSON).data
		var img := tex.get_image()
		var frames: Array[Texture2D] = []
		var pivot := Vector2.ZERO
		var ms := 0.0
		for f: Dictionary in meta.frames:
			var r: Dictionary = f.frame
			frames.append(ImageTexture.create_from_image(
					img.get_region(Rect2i(int(r.x), int(r.y), int(r.w), int(r.h)))))
			pivot = Vector2(roundf(float(f.pivot.x) * r.w), roundf(float(f.pivot.y) * r.h))
			ms += float(f.duration)
		# The exporter writes whole milliseconds (42 for 24 fps), so round back to the tool's fps.
		_sheets[base] = {"frames": frames, "pivot": pivot, "fps": roundf(1000.0 * frames.size() / ms)}
	return _sheets[base]


## Adds a spark to `parent` at global `at`, its rays thrown along `swing_dir`.
## `foe_height` is the struck foe's height in world px (0 for one of full size).
static func spawn(parent: Node, at: Vector2, swing_dir: Vector2, scale_by := 1.0, foe_height := 0.0) -> HitSpark:
	var s := HitSpark.new()
	s.dir = swing_dir.normalized() if swing_dir != Vector2.ZERO else Vector2.RIGHT
	s.size = scale_by
	s.fit = fit_for(foe_height)
	parent.add_child(s)
	s.global_position = at
	return s


func _ready() -> void:
	z_index = 4
	streak_layer = Node2D.new()
	streak_layer.z_as_relative = false
	streak_layer.z_index = STREAK_Z
	streak_layer.draw.connect(_draw_streak)
	add_child(streak_layer)
	if uses_sheet():
		_sheet = load_sheet(HEAVY_SHEET if size >= HEAVY_AT else SHEET)
		life = _sheet.frames.size() / float(_sheet.fps)
		_life = life
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		return
	# Most rays fan forward along the swing; one kicks back.
	var base := dir.angle()
	for i in RAYS - 1:
		_angles.append(base + lerpf(-1.0, 1.0, float(i) / (RAYS - 2)) * 0.9 + randf_range(-0.15, 0.15))
	_angles.append(base + PI + randf_range(-0.4, 0.4))


func _physics_process(delta: float) -> void:
	_life -= delta
	if _life <= 0.0:
		queue_free()
	queue_redraw()
	streak_layer.queue_redraw()


## The sheet frame showing now.
func frame() -> int:
	if _sheet.is_empty():
		return -1
	return clampi(int((life - _life) * float(_sheet.fps)), 0, _sheet.frames.size() - 1)


## How much of the impact streak shows now, 1 to 0 (0 once it is gone): full
## for the first STREAK_HOLD of its life, then fading.
func streak() -> float:
	var t := (life - _life) / STREAK_LIFE
	if t >= 1.0:
		return 0.0
	return 1.0 if t <= STREAK_HOLD else 1.0 - (t - STREAK_HOLD) / (1.0 - STREAK_HOLD)


## How much of the impact burst shows now, 1 to 0: full for its first half, then fading.
func burst() -> float:
	var t := (life - _life) / BURST_LIFE
	if t >= 1.0:
		return 0.0
	return 1.0 if t <= 0.5 else 1.0 - (t - 0.5) / 0.5


## The impact glow's bands now, relative to the spark: [radius, color] for each,
## widest first, radii in whole pixels; empty once the burst is gone.
func bloom_bands() -> Array:
	var k := burst()
	var out := []
	if k <= 0.0:
		return out
	var r := BLOOM_RADIUS * size * (1.0 + BLOOM_SWELL * (1.0 - k))
	for i in BLOOM_BANDS:
		var f := 1.0 - float(i) / BLOOM_BANDS
		# The bands stack, each inner one a bigger share (1, 2, 3...), so the heart
		# holds BLOOM_ALPHA and the rim fades out with no hard edge.
		var a := BLOOM_ALPHA * k * (i + 1) * 2.0 / (BLOOM_BANDS * (BLOOM_BANDS + 1))
		var c := BLOOM_HEART if i == BLOOM_BANDS - 1 else BLOOM
		out.append([roundf(r * f), Color(c, a)])
	return out


## The impact glow's middle, relative to the spark: halfway to the cut's middle.
func bloom_center() -> Vector2:
	return (streak_center() * 0.5).round()


## The burst's reach for a foe `foe_height` px tall: 1 for a full-sized foe (or 0,
## unknown), less for a small one, never under BURST_FIT_MIN.
static func fit_for(foe_height: float) -> float:
	if foe_height <= 0.0:
		return 1.0
	return clampf(foe_height / BURST_FIT_FULL, BURST_FIT_MIN, 1.0)


## The burst's rays now, relative to the spark: [from, to, width] for each, rounded to
## whole pixels. They open outward a little as the burst fades.
func burst_rays() -> Array:
	var k := burst()
	var out := []
	if k <= 0.0:
		return out
	var push := (1.0 - k) * 4.0
	var base := dir.angle() + PI / BURST_RAYS
	for i in BURST_RAYS:
		var v := Vector2.from_angle(base + TAU * i / BURST_RAYS)
		if v.dot(dir) > BURST_INTO:
			continue
		var reach := maxf(BURST_REACH * fit * (1.0 if i % 2 == 0 else BURST_SHORT), BURST_INNER + 4.0)
		var from := v * (BURST_INNER + push) * size
		var to := v * (reach + push) * size
		out.append([from.round(), to.round(), BURST_WIDTH if i % 2 == 0 else BURST_WIDTH - 1.0])
	return out


## The burst: each ray a spike, broad at its root by the contact and pointed at its
## tip, white inside a hot rim one pixel wider.
func _draw_burst() -> void:
	var k := burst()
	burst_drawn = k
	if k <= 0.0:
		return
	var rays := burst_rays()
	for r: Array in rays:
		colored_spike(r[0], r[1], float(r[2]) * 0.5 + 1.0, 2.0, Color(RIM, k))
	for r: Array in rays:
		colored_spike(r[0], r[1], float(r[2]) * 0.5, 0.0, Color(CORE, k))


## A spike from `from` to `to`, `half` wide each side at its root, its tip `over` past `to`.
func colored_spike(from: Vector2, to: Vector2, half: float, over: float, c: Color) -> void:
	var v := (to - from).normalized()
	var n := Vector2(-v.y, v.x) * half
	draw_colored_polygon(PackedVector2Array([from - v * over * 0.5 + n, to + v * over, from - v * over * 0.5 - n]), c)


## The streak's axis: across the swing, tilted so its far end leans forward.
func streak_axis() -> Vector2:
	var side := -1.0 if dir.x < 0.0 else 1.0
	return dir.rotated(-STREAK_TILT * side)


## The streak's middle, relative to the spark: on along the swing, over the foe.
func streak_center() -> Vector2:
	return dir * STREAK_AHEAD * size


## The streak's tapered blaze: pointed ends, widest at the middle, a warm glow
## under a white core. It stretches a little as it fades.
func _draw_streak() -> void:
	var bands := bloom_bands()
	bloom_drawn = burst() if not bands.is_empty() else 0.0
	for b: Array in bands:
		streak_layer.draw_circle(bloom_center(), float(b[0]), b[1])
	var k := streak()
	streak_drawn = k
	if k <= 0.0:
		return
	var a := streak_axis()
	var n := Vector2(-a.y, a.x)
	var c := streak_center()
	var half := STREAK_LEN * size * (0.5 + 0.1 * (1.0 - k))
	var w := STREAK_WIDTH * size * (0.4 + 0.6 * k)
	var glow := PackedVector2Array([c + a * (half + 3.0), c + n * (w + 1.5), c - a * (half + 3.0), c - n * (w + 1.5)])
	streak_layer.draw_colored_polygon(glow, Color(STREAK_GLOW, 0.75 * k))
	var core := PackedVector2Array([c + a * half, c + n * w, c - a * half, c - n * w])
	streak_layer.draw_colored_polygon(core, Color(STREAK, k))


func _draw() -> void:
	_draw_burst()
	if not _sheet.is_empty():
		_draw_sheet()
		return
	var k := clampf(_life / LIFE, 0.0, 1.0)
	var grow := 1.0 - k
	# The ring opens as it fades.
	draw_arc(Vector2.ZERO, (5.0 + 9.0 * grow) * size, 0.0, TAU, 16, Color(RING, k * 0.8), 1.5)
	for i in _angles.size():
		var a: float = _angles[i]
		var reach := (20.0 if i < _angles.size() - 1 else 10.0) * size
		var v := Vector2.from_angle(a)
		var from := v * reach * grow * 0.5
		var to := v * reach * (0.55 + 0.45 * grow)
		var w := 2.0 if i % 2 == 0 else 1.0
		draw_line(from, to, Color(RIM, k), w + 2.0)
		draw_line(from, to, Color(RAY, k), w)
	draw_circle(Vector2.ZERO, (4.0 * size + 1.5) * k, Color(RIM, k))
	draw_circle(Vector2.ZERO, 4.0 * size * k, Color(CORE, k))


## The sheet sprays to the right (+x) and its sparks fall. A leftward swing mirrors it
## (so the sparks still fall); an up or down swing turns it a quarter, which keeps
## every pixel whole.
func _draw_sheet() -> void:
	var flip := 1.0
	var turn := 0.0
	if absf(dir.y) > absf(dir.x):
		turn = -PI / 2.0 if dir.y < 0.0 else PI / 2.0
	elif dir.x < 0.0:
		flip = -1.0
	draw_set_transform(Vector2.ZERO, turn, Vector2(flip, 1.0) / DENSITY)
	draw_texture(_sheet.frames[frame()], -_sheet.pivot)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
