class_name HitSpark
extends Node2D
## The flash where a blade meets a foe (design bible 6.7): a white core, a ring and
## sharp rays thrown along the swing. It holds through the hit-stop, because hit-stop
## stops the game clock it counts down on, so the frozen frame shows the impact.
##
## Two looks (pass 529, bible 6.7): the code-drawn rays below, or a PixelLab VFX-tool
## sheet (assets/vfx/blade_spark.png, heavy_spark.png: hot sparks that spray forward and
## fall, 7 frames at 24 fps; tools/art/sparkfix.py took out its ring, read as a clock face,
## in pass 609, and its star over the contact in pass 820). SHEET_SHIPPED holds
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
## In the cut's own blue since pass 846 (12.269): it was white, which is the struck foe's alone.
const STREAK := Color("8ebcff")
const STREAK_GLOW := Color("3f6fd0")
## The streak's layer (pass 599): an absolute z under every actor (the hero and the
## foes draw at 0, a struck foe at Enemy.STRUCK_Z), with the room's decor, so the
## struck body covers the cut where they cross and the streak shows only where it
## passes beyond the silhouette. The spark itself stays on top, at the contact.
const STREAK_Z := -1
## The impact burst (pass 654, bible 6.7; a fan since pass 820, 12.239). It was eight
## spikes in an orange rim standing round the contact, over the foe and the hero, and the
## grades of passes 815 to 819 read it as "a small orange star". Now the force goes the way
## of the blow: for the first BURST_LIFE, BURST_RAYS long spikes fan out within
## BURST_SPREAD radians of the swing, from the struck foe's middle (BURST_AHEAD past the
## contact), BURST_INNER to BURST_REACH world px, every other one BURST_SHORT of that. They
## are drawn on the streak's layer, under every actor, so they come out from behind the foe
## and never cover it. Scaled with the spark (the heavy one is 1.6x).
const BURST_LIFE := 0.1
## Since pass 846 (12.269) it is one large spark and a small one to either side: seven
## spikes round a small foe's legs and tail were one tangle with them.
const BURST_RAYS := 3
const BURST_SPREAD := 0.42
const BURST_AHEAD := 12.0
const BURST_INNER := 14.0
const BURST_REACH := 72.0
const BURST_SHORT := 0.55
const BURST_WIDTH := 15.0
## Since pass 848 (12.271) a spike is torn, not a ruled wedge, which the grades read as a
## spear or a beak: barbs down both its edges ([how far along, how wide] of its half width),
## a hot heart, and pieces broken off past it (SCRAPS: [along, across, length], the last two
## in its half widths).
const TORN_UPPER := [[0.0, 0.5], [0.2, 1.0], [0.24, 0.56], [0.46, 0.86], [0.5, 0.4], [0.74, 0.54], [0.77, 0.2]]
const TORN_LOWER := [[0.0, 0.6], [0.12, 0.84], [0.16, 0.5], [0.34, 1.0], [0.38, 0.46], [0.6, 0.62], [0.64, 0.26]]
const SCRAPS := [[0.7, -1.2, 1.0], [1.14, 0.2, 1.2]]
const BURST_HOT := Color("ffe27a")
const HOT_LONG := 0.62
const HOT_WIDE := 0.5
## The flare where the blade bites (pass 848): FLARE spikes stand across the blow at the
## foe's near edge (FLARE_AHEAD past the contact), [radians off the blow, length], under the foe
## and the arc, so only their points show round its edge: a star of its own is 12.239's fault.
## Since pass 854 (12.279) none leans back: a point on the hero's side of the arc read as a flame.
const FLARE := [[-1.2, 28.0], [1.3, 17.0]]
const FLARE_AHEAD := 9.0
const FLARE_WIDTH := 7.0
const BURST_CORE := Color("ffb13a")
const BURST_LINE := Color("120c16")
## A foe shorter than BURST_FIT_FULL px gets a shorter reach, in proportion, down to
## BURST_FIT_MIN of it (pass 657, bible 12.133).
const BURST_FIT_FULL := 30.0
const BURST_FIT_MIN := 0.7
## The hush (pass 838, bible 12.261). A blow lit the room behind it in warm bands (12.172),
## and the pale foe, the pale arc and the pale spikes all stood on a pale disc. It takes the
## light away instead: for the burst's life HUSH_BANDS stepped discs of near-black, HUSH_RADIUS
## world px at the widest, darken the room behind the hero and the foe, drawn on the streak's
## layer under both. The bands stack to HUSH_ALPHA at the heart, each outer one fainter, so
## the rim has no edge; it swells HUSH_SWELL as it fades. The heavy one is 1.6x.
const HUSH_RADIUS := 64.0
const HUSH_BANDS := 8
const HUSH_ALPHA := 0.6
const HUSH_SWELL := 0.25
const HUSH := Color("0c0a14")

## The spark's own z: under a foe in its hit flash (Enemy.STRUCK_Z), with the smear, over all
## else (pass 846, 12.269). At 4 its spray crossed the foe, and the struck body was lost in it.
const Z := 2

var dir := Vector2.RIGHT
var size := 1.0
## How far the burst reaches for the struck foe, BURST_FIT_MIN to 1 (fit_for).
var fit := 1.0
## How deep the struck foe is along the blow, in world px (0 when not given). The burst starts
## past it, so no amber shows between its legs (pass 854, bible 12.279).
var through := 0.0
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
## How strong the hush was in the last drawing (0 when none was drawn).
var hush_drawn := 0.0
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
## `foe_height` is the struck foe's height in world px (0 for one of full size), and `foe_depth`
## its size along the blow.
static func spawn(parent: Node, at: Vector2, swing_dir: Vector2, scale_by := 1.0, foe_height := 0.0, foe_depth := 0.0) -> HitSpark:
	var s := HitSpark.new()
	s.dir = swing_dir.normalized() if swing_dir != Vector2.ZERO else Vector2.RIGHT
	s.size = scale_by
	s.fit = fit_for(foe_height)
	s.through = foe_depth
	parent.add_child(s)
	s.global_position = at
	return s


func _ready() -> void:
	z_index = Z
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


## The hush's bands now, relative to the spark: [radius, color] for each,
## widest first, radii in whole pixels; empty once the burst is gone.
func hush_bands() -> Array:
	var k := burst()
	var out := []
	if k <= 0.0:
		return out
	var r := HUSH_RADIUS * size * (1.0 + HUSH_SWELL * (1.0 - k))
	for i in HUSH_BANDS:
		var f := 1.0 - float(i) / HUSH_BANDS
		# The bands stack, each inner one a bigger share (1, 2, 3...), so the heart
		# holds HUSH_ALPHA and the rim fades out with no hard edge.
		var a := HUSH_ALPHA * k * (i + 1) * 2.0 / (HUSH_BANDS * (HUSH_BANDS + 1))
		out.append([roundf(r * f), Color(HUSH, a)])
	return out


## The hush's middle, relative to the spark: halfway to the cut's middle.
func hush_center() -> Vector2:
	return (streak_center() * 0.5).round()


## The burst's reach for a foe `foe_height` px tall: 1 for a full-sized foe (or 0,
## unknown), less for a small one, never under BURST_FIT_MIN.
static func fit_for(foe_height: float) -> float:
	if foe_height <= 0.0:
		return 1.0
	return clampf(foe_height / BURST_FIT_FULL, BURST_FIT_MIN, 1.0)


## The burst's rays now, relative to the spark: [from, to, width] for each, rounded to
## whole pixels. They fly outward a little as the burst fades.
func burst_rays() -> Array:
	var k := burst()
	var out := []
	if k <= 0.0:
		return out
	var push := (1.0 - k) * 8.0
	var root := dir * maxf(BURST_AHEAD * fit * size, through - BURST_INNER * size)
	for i in BURST_RAYS:
		var v := dir.rotated(lerpf(-BURST_SPREAD, BURST_SPREAD, float(i) / (BURST_RAYS - 1)))
		var reach := BURST_REACH * fit * (1.0 if i % 2 == 1 else BURST_SHORT)
		var from := root + v * (BURST_INNER + push) * size
		var to := root + v * (reach + push) * size
		out.append([from.round(), to.round(), BURST_WIDTH if i % 2 == 1 else BURST_WIDTH * 0.45])
	return out


## The burst: each ray a spike, broad at its root behind the foe and pointed at its tip,
## in amber round a hot heart, inside a near-black line. It thins as it goes and never
## turns see-through.
func _draw_burst() -> void:
	var k := burst()
	burst_drawn = k
	if k <= 0.0:
		return
	var rays := burst_rays()
	var flare := flare_rays()
	for r: Array in flare:
		colored_spike(r[0], r[1], float(r[2]) * 0.5 * k + 1.0, 3.0, BURST_LINE)
	for r: Array in rays:
		var half := float(r[2]) * 0.5 * k * size
		_fill(torn(r[0], r[1], half + 1.0, 2.0), BURST_LINE)
		for s: PackedVector2Array in scraps(r[0], r[1], half, 1.0):
			_fill(s, BURST_LINE)
	for r: Array in flare:
		colored_spike(r[0], r[1], float(r[2]) * 0.5 * k, 0.0, BURST_CORE)
	for r: Array in rays:
		var half := float(r[2]) * 0.5 * k * size
		_fill(torn(r[0], r[1], half, 0.0), BURST_CORE)
		for s: PackedVector2Array in scraps(r[0], r[1], half, 0.0):
			_fill(s, BURST_CORE)
		_fill(torn(r[0], (r[0] as Vector2).lerp(r[1], HOT_LONG), half * HOT_WIDE, 0.0), BURST_HOT)
	for r: Array in flare:
		colored_spike(r[0], (r[0] as Vector2).lerp(r[1], HOT_LONG), float(r[2]) * 0.25 * k, 0.0, BURST_HOT)


## Fills one torn shape, unless the burst has thinned it to a sliver the engine can't fill.
func _fill(shape: PackedVector2Array, c: Color) -> void:
	if not Geometry2D.triangulate_polygon(shape).is_empty():
		streak_layer.draw_colored_polygon(shape, c)


## The flare's spikes now, as `burst_rays`: they stand across the blow, from the contact.
func flare_rays() -> Array:
	var k := burst()
	var out := []
	if k <= 0.0:
		return out
	var root := dir * FLARE_AHEAD * fit * size
	for f: Array in FLARE:
		var side := -1.0 if dir.x < 0.0 else 1.0
		var v := dir.rotated(float(f[0]) * side)
		out.append([root.round(), (root + v * float(f[1]) * fit * size).round(), FLARE_WIDTH * size])
	return out


## A torn spike from `from` to `to`, `half` wide each side at its widest, drawn `over` past
## both ends: the barbs of TORN_UPPER down one edge and TORN_LOWER up the other.
static func torn(from: Vector2, to: Vector2, half: float, over: float) -> PackedVector2Array:
	var v := (to - from).normalized()
	var a := from - v * over * 0.5
	var b := to + v * over
	var n := Vector2(-v.y, v.x) * half
	var out := PackedVector2Array()
	for p: Array in TORN_UPPER:
		out.append(a.lerp(b, float(p[0])) - n * float(p[1]))
	out.append(b)
	for i in range(TORN_LOWER.size() - 1, -1, -1):
		out.append(a.lerp(b, float(TORN_LOWER[i][0])) + n * float(TORN_LOWER[i][1]))
	return out


## The pieces broken off a torn spike: small kites that point its way, `over` larger all round.
static func scraps(from: Vector2, to: Vector2, half: float, over: float) -> Array[PackedVector2Array]:
	var v := (to - from).normalized()
	var n := Vector2(-v.y, v.x)
	var out: Array[PackedVector2Array] = []
	for s: Array in SCRAPS:
		var at := from.lerp(to, float(s[0])) + n * half * float(s[1])
		var long := v * (half * float(s[2]) + over * 1.5)
		var wide := n * (half * 0.3 + over)
		out.append(PackedVector2Array([at + long, at + wide, at - long * 0.6, at - wide]))
	return out


## A spike from `from` to `to`, `half` wide each side at its root, its tip `over` past `to`.
func colored_spike(from: Vector2, to: Vector2, half: float, over: float, c: Color) -> void:
	var v := (to - from).normalized()
	var n := Vector2(-v.y, v.x) * half
	streak_layer.draw_colored_polygon(PackedVector2Array([from - v * over * 0.5 + n, to + v * over, from - v * over * 0.5 - n]), c)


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
	var bands := hush_bands()
	hush_drawn = burst() if not bands.is_empty() else 0.0
	for b: Array in bands:
		streak_layer.draw_circle(hush_center(), float(b[0]), b[1])
	_draw_burst()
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
