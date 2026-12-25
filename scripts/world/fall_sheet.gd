class_name FallSheet
extends RefCounted
## How a fall is painted, water or honey (design bible 12.208). A fall is a sheet
## of strands in four tones between two uneven rims, never one flat fill, and two
## layers of threads run down it at speeds of their own. Each is a texture that
## repeats every PERIOD, baked once a width, so a fall is a few draw calls.
## Waterfall and SapPool draw with it.

## One repeat of a sheet (art pixels, two to a world pixel).
const PERIOD := 160
## Art pixels to a world pixel.
const DENSITY := 2.0
## Layers of threads over a sheet.
const THREADS := 2

## A liquid: its tones from the rim to the lightest strand, the foam at its lip and
## foot, how far its edge wanders (art px)
## and at how many notches a repeat, how wide its strands and how long its
## threads run (art px, least and most), and how fast the sheet and each layer of
## threads falls (world px/s).
const WATER := {
	"id": "water",
	"tones": [Color("1a3244"), Color("23495c"), Color("2e6a7a"), Color("4590a0")],
	"thread": Color("84cbd6"), "foam": Color("e2f3ef"),
	"edge": 7, "knots": [7, 19], "smooth": false, "strand": Vector2i(1, 4), "run": Vector2i(14, 46),
	"speed": 120.0, "thread_speed": [165.0, 215.0],
}
const HONEY := {
	"id": "honey",
	"tones": [Color("542512"), Color("8d4e16"), Color("a8691a"), Color("cb8d16")],
	"thread": Color("d9a52a"), "foam": Color("edce6e"),
	"edge": 11, "knots": [4, 9], "smooth": true, "strand": Vector2i(3, 9), "run": Vector2i(40, 110),
	"speed": 22.0, "thread_speed": [30.0, 41.0],
}

## Baked textures by liquid, width and layer.
static var _baked := {}


static func hash01(a: int, b: int) -> float:
	var n := (a * 73856093) ^ (b * 19349663)
	n = (n ^ (n >> 13)) * 1274126177
	return float((n ^ (n >> 16)) & 0xffff) / 65535.0


## How far in from its cells a sheet's edge stands at art row `y` (art px), on
## `side` 0 (left) or 1 (right). It closes on itself every PERIOD.
static func edge(liquid: Dictionary, side: int, y: int) -> int:
	var smooth: bool = liquid.smooth
	var total := 0.0
	# Two sizes of notch. Honey bends from one to the next; water tears in steps.
	for octave in 2:
		var knots: int = liquid.knots[octave]
		var at := float(posmod(y, PERIOD)) / PERIOD * knots
		var k := int(at)
		var here := hash01(k, 61 + side * 7 + octave)
		if smooth:
			here = lerpf(here, hash01((k + 1) % knots, 61 + side * 7 + octave), smoothstep(0.0, 1.0, at - k))
		total += here * (0.65 if octave == 0 else 0.35)
	return roundi(total * float(liquid.edge))


## The sheet itself, `width` art pixels across.
static func sheet_image(liquid: Dictionary, width: int) -> Image:
	var tones: Array = liquid.tones
	var img := Image.create(width, PERIOD, false, Image.FORMAT_RGBA8)
	img.fill(tones[1])
	var strand: Vector2i = liquid.strand
	var run: Vector2i = liquid.run
	var x := 0
	var i := 0
	while x < width:
		var w := strand.x + int(hash01(i, 11) * (strand.y - strand.x + 1))
		# Lighter toward the middle, as the sheet is thickest there.
		var mid := 1.0 - absf((x + w * 0.5) / width * 2.0 - 1.0)
		var y := int(hash01(i, 12) * PERIOD)
		var end := y + PERIOD
		var k := 0
		while y < end:
			var long := mini(run.x + int(hash01(i * 31 + k, 13) * (run.y - run.x)), end - y)
			var pick := hash01(i * 31 + k, 14) * 0.75 + mid * 0.35
			_run(img, x, y, w, long, tones[3] if pick > 0.82 else tones[2] if pick > 0.4 else tones[1])
			y += long
			k += 1
		x += w
		i += 1
	# The rims: a dark one that wanders, and nothing past it.
	for y in PERIOD:
		for side in 2:
			var e := edge(liquid, side, y)
			img.fill_rect(Rect2i(0 if side == 0 else width - e, y, e, 1), Color(tones[0], 0.0))
			img.fill_rect(Rect2i(e if side == 0 else width - e - 2, y, 2, 1), tones[0])
	return img


## Layer `k` of the threads: thin bright runs, well apart, clear between.
static func thread_image(liquid: Dictionary, width: int, k: int) -> Image:
	var img := Image.create(width, PERIOD, false, Image.FORMAT_RGBA8)
	img.fill(Color(liquid.thread, 0.0))
	var margin: int = liquid.edge + 3
	var run: Vector2i = liquid.run
	var gap := maxi(liquid.strand.y * 2, 6)
	var x := margin + k * gap / 2
	var i := 0
	while x < width - margin:
		var y := int(hash01(i, 21 + k) * PERIOD)
		var long := run.x + int(hash01(i, 23 + k) * (run.y - run.x) * 0.6)
		var c: Color = liquid.foam if hash01(i, 25 + k) > 0.88 else liquid.thread
		_run(img, x, y, 1, long, c)
		# A thread is thickest at its falling end.
		_run(img, x + 1, y + long * 2 / 3, 1, long / 3, c)
		x += gap / 2 + int(hash01(i, 27 + k) * gap)
		i += 1
	return img


## A run down a strand that wraps at the foot of the image.
static func _run(img: Image, x: int, y: int, w: int, long: int, c: Color) -> void:
	y = posmod(y, PERIOD)
	img.fill_rect(Rect2i(x, y, w, mini(long, PERIOD - y)), c)
	if y + long > PERIOD:
		img.fill_rect(Rect2i(x, 0, w, y + long - PERIOD), c)


## The sheet (layer -1) or a layer of threads as a texture, baked once.
static func texture(liquid: Dictionary, width: int, layer: int) -> ImageTexture:
	var key := "%s/%d/%d" % [liquid.id, width, layer]
	if not _baked.has(key):
		var img := sheet_image(liquid, width) if layer < 0 else thread_image(liquid, width, layer)
		_baked[key] = ImageTexture.create_from_image(img)
	return _baked[key]


## Draws a fall over `r` (world px) at time `t`. `canvas` must repeat its textures.
static func draw(canvas: CanvasItem, liquid: Dictionary, r: Rect2, t: float, tint := Color.WHITE, body_alpha := 1.0) -> void:
	var width := int(r.size.x * DENSITY)
	for layer in range(-1, THREADS):
		var speed: float = liquid.speed if layer < 0 else liquid.thread_speed[layer]
		# Whole art pixels, so nothing shimmers between two.
		var down := floorf(fmod(t * speed * DENSITY, PERIOD))
		var c := tint
		c.a *= body_alpha if layer < 0 else 0.9 - 0.25 * layer
		canvas.draw_texture_rect_region(texture(liquid, width, layer), r, Rect2(0, -down, width, r.size.y * DENSITY), c)


## Lump `i` of `n` in the boil across `width` world px: left edge, width and height.
## The lumps heave on beats of their own, and run lower toward the sides.
static func lump(i: int, n: int, width: float, high: float, t: float) -> Vector3:
	var span := width / n
	var mid := 1.0 - absf((i + 0.5) / n * 2.0 - 1.0)
	var heave := 0.7 + 0.3 * sin(t * (6.0 + i % 3) + hash01(i, 31) * TAU)
	return Vector3(roundf(i * span - 1.0), ceilf(span) + 2.0, maxf(2.0, roundf(high * (0.45 + 0.35 * mid + 0.2 * hash01(i, 32)) * heave)))


## A rounded block of one tint.
static func blob(canvas: CanvasItem, r: Rect2, c: Color) -> void:
	canvas.draw_rect(Rect2(r.position + Vector2(1, 0), Vector2(r.size.x - 2.0, 1.0)), c)
	canvas.draw_rect(Rect2(r.position + Vector2(0, 1), r.size - Vector2(0, 1)), c)
