class_name FallSheet
extends RefCounted
## How a fall is painted, water or honey (design bible 12.208 and 12.234). A fall
## is a sheet of strands in four tones, never one flat fill, and two layers of
## threads run down it at speeds of their own. It shows only where its ropes run:
## water leaves the stone in several that widen and join on the way down, honey in
## one that thins as it falls, with a string or two beside it. All of it is baked
## once a size, as steps on the liquid's ramp, and FallBody's shader puts it
## together, so a fall is one rectangle. Waterfall and SapPool pour with it.

## One repeat of a sheet (art pixels, two to a world pixel).
const PERIOD := 160
## Art pixels to a world pixel.
const DENSITY := 2.0
## Layers of threads over a sheet.
const THREADS := 2
## Rows of a fall in the shadow of the stone it comes out from under (art px).
const SHADED := 26
## The most ropes a fall parts into.
const MOST_ROPES := 5
## How much of the water each rope carries beside the next: a great one, a thin one.
const SHARES: Array[float] = [1.0, 0.5, 1.6, 0.7, 1.1]

## A liquid: its tones from the rim to the lightest strand, the foam at its lip and
## foot, how deep the notches in its edge are (art px)
## and how many there are a repeat, how wide its strands and how long its
## threads run (art px, least and most), and how fast the sheet and each layer of
## threads falls (world px/s). `light` is the share
## of the sheet in its two lighter tones and `dark` in its darkest, `veil` how solid it is between its ropes, and
## `churn` how many rows above its foot run a tone lighter.
const WATER := {
	"id": "water",
	"tones": [Color("1a3244"), Color("23495c"), Color("2e6a7a"), Color("4590a0")],
	"thread": Color("84cbd6"), "foam": Color("e2f3ef"),
	"edge": 7, "knots": [7, 19], "smooth": false, "strand": Vector2i(1, 4), "run": Vector2i(14, 46),
	"light": 0.55, "dark": 0.16, "veil": 0.42, "churn": 44,
	"speed": 120.0, "thread_speed": [165.0, 215.0],
}
const HONEY := {
	"id": "honey",
	"tones": [Color("542512"), Color("8d4e16"), Color("a8691a"), Color("cb8d16")],
	"thread": Color("d9a52a"), "foam": Color("edce6e"),
	"edge": 11, "knots": [4, 9], "smooth": true, "strand": Vector2i(3, 9), "run": Vector2i(90, 155),
	"light": 0.62, "dark": 0.05, "veil": 0.0, "churn": 0,
	"speed": 22.0, "thread_speed": [30.0, 41.0],
}

## Baked textures by liquid, width and layer.
static var _baked := {}


static func hash01(a: int, b: int) -> float:
	var n := (a * 73856093) ^ (b * 19349663)
	n = (n ^ (n >> 13)) * 1274126177
	return float((n ^ (n >> 16)) & 0xffff) / 65535.0


## How deep edge `side` of the ropes is notched at art row `y` of the sheet (art px):
## a rope's left edge is twice its number, its right edge one more. It closes on
## itself every PERIOD.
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


## Every rope's notches, two columns a rope.
static func notches(liquid: Dictionary) -> ImageTexture:
	var key := "%s/notches" % liquid.id
	if not _baked.has(key):
		var img := Image.create(MOST_ROPES * 2, PERIOD, false, Image.FORMAT_R8)
		for side in MOST_ROPES * 2:
			for y in PERIOD:
				img.set_pixel(side, y, _step(edge(liquid, side, y)))
		_baked[key] = ImageTexture.create_from_image(img)
	return _baked[key]


## The liquid's tones as the sheet and threads number them, from 1.
static func ramp(liquid: Dictionary) -> Array:
	return liquid.tones + [liquid.thread, liquid.foam]


## How many ropes a fall `width` art pixels across parts into.
static func rope_count(liquid: Dictionary, width: int) -> int:
	if liquid.id == "honey":
		return 3
	return clampi(roundi(width / 64.0), 2, MOST_ROPES)


## A slow bend, 0 to 1, that changes every `every` rows.
static func _bend(seed_at: int, y: int, every: int) -> float:
	var k := y / every
	return lerpf(hash01(k, seed_at), hash01(k + 1, seed_at), smoothstep(0.0, 1.0, float(y % every) / every))


## Where rope `i` runs at art row `y` of a fall `width` by `rows`: its left and
## right (art px), or the same twice where it doesn't reach.
static func span(liquid: Dictionary, i: int, width: int, rows: int, roofed: bool, y: int) -> Vector2:
	return _honey_span(i, width, rows, y) if liquid.id == "honey" else _water_span(i, rope_count(liquid, width), width, rows, roofed, y)


## Water finds several ways through the stone. Each rope starts narrow, a little
## higher or lower than the next, and spreads until they join. Over an open lip
## the whole width spills first and gathers into ropes below it.
static func _water_span(i: int, n: int, width: int, rows: int, roofed: bool, y: int) -> Vector2:
	if roofed and y < int(hash01(i, 71) * 30.0):
		return Vector2.ZERO
	# Uneven slots: one rope carries more than its neighbor.
	var left := width * _slot(i, n)
	var right := width * _slot(i + 1, n)
	var slot := right - left
	var spread := smoothstep(0.0, minf(rows * 0.6, 280.0), y)
	var share := lerpf(0.42, 1.0, spread)
	if not roofed:
		share = maxf(share, 1.1 * (1.0 - smoothstep(0.0, 44.0, y)))
	share *= 0.88 + 0.3 * _bend(80 + i, y, 46)
	var mid := (left + right) * 0.5 + (_bend(90 + i, y, 70) - 0.5) * slot * 0.4 * (1.0 - 0.5 * spread)
	var half := (right - left) * 0.5 * share
	# The outer ropes hang in from the sides of the cells, now more, now less.
	var in_from := 12.0 if roofed else 12.0 * smoothstep(0.0, 44.0, y)
	if i == 0:
		mid += in_from * _bend(110, y, 64)
	elif i == n - 1:
		mid -= in_from * _bend(111, y, 82)
	return Vector2(roundf(maxf(0.0, mid - half)), roundf(minf(width, mid + half)))


## Where rope `i` of `n` begins across a fall, 0 to 1.
static func _slot(i: int, n: int) -> float:
	var before := 0.0
	var all := 0.0
	for k in n:
		all += SHARES[k]
		if k < i:
			before += SHARES[k]
	return before / all


## Honey leaves the split as wide as it is, draws out thin, and spreads again
## where it folds into its heap. Ropes 1 and 2 are strings beside it that end in
## a drop.
static func _honey_span(i: int, width: int, rows: int, y: int) -> Vector2:
	if i == 0:
		var share := lerpf(0.98, 0.72, smoothstep(0.0, minf(rows * 0.3, 130.0), y))
		share = lerpf(share, 0.42, smoothstep(rows * 0.25, rows * 0.9, y))
		share = lerpf(share, 0.86, smoothstep(rows - 40.0, rows, y))
		share += 0.08 * (_bend(101, y, 58) - 0.5)
		var mid := width * (0.5 + 0.07 * (_bend(102, y, 96) - 0.5))
		return Vector2(roundf(maxf(0.0, mid - width * 0.5 * share)), roundf(minf(width, mid + width * 0.5 * share)))
	var long := int(rows * (0.16 if i == 1 else 0.3) * (0.8 + 0.4 * hash01(i, 103)))
	if y >= long:
		return Vector2.ZERO
	var half := lerpf(6.0, 1.5, smoothstep(0.0, long * 0.6, y))
	# The drop it ends in, round and heaviest low down.
	var drop := (long - y) / 14.0
	if drop < 1.0:
		half = maxf(half, 4.5 * sqrt(maxf(0.0, 1.0 - pow(absf(drop - 0.35) / 0.65, 2.0))))
	var at := width * (0.1 if i == 1 else 0.9) + 3.0 * (_bend(104 + i, y, 80) - 0.5)
	return Vector2(roundf(at - half), roundf(at + half))


## Every rope's span at every row, one column a rope, baked once a size.
static func spans(liquid: Dictionary, width: int, rows: int, roofed: bool) -> ImageTexture:
	var key := "%s/spans/%d/%d/%s" % [liquid.id, width, rows, roofed]
	if not _baked.has(key):
		var n := rope_count(liquid, width)
		var img := Image.create(n, rows, false, Image.FORMAT_RGF)
		for i in n:
			for y in rows:
				var s := span(liquid, i, width, rows, roofed, y)
				img.set_pixel(i, y, Color(s.x, s.y, 0.0))
		_baked[key] = ImageTexture.create_from_image(img)
	return _baked[key]


## Step `i` of the ramp as an image holds it.
static func _step(i: int) -> Color:
	return Color(i / 255.0, 0.0, 0.0)


## The sheet's strands, `width` art pixels across, as steps 1 to 4 of the ramp.
static func sheet_image(liquid: Dictionary, width: int) -> Image:
	var img := Image.create(width, PERIOD, false, Image.FORMAT_R8)
	img.fill(_step(2))
	var strand: Vector2i = liquid.strand
	var run: Vector2i = liquid.run
	var light: float = liquid.light
	var x := 0
	var i := 0
	while x < width:
		var w := strand.x + int(hash01(i, 11) * (strand.y - strand.x + 1))
		var y := int(hash01(i, 12) * PERIOD)
		var end := y + PERIOD
		var k := 0
		while y < end:
			var long := mini(run.x + int(hash01(i * 31 + k, 13) * (run.y - run.x)), end - y)
			var pick := hash01(i * 31 + k, 15)
			_strand(img, x, y, w, long, _step(4 if pick < light * 0.35 else 3 if pick < light else 2 if pick < 1.0 - float(liquid.dark) else 1))
			y += long
			k += 1
		x += w
		i += 1
	return img


## Layer `k` of the threads: thin bright runs, well apart, clear (step 0) between.
static func thread_image(liquid: Dictionary, width: int, k: int) -> Image:
	var img := Image.create(width, PERIOD, false, Image.FORMAT_R8)
	img.fill(_step(0))
	var run: Vector2i = liquid.run
	var gap := maxi(liquid.strand.y * 2, 6)
	var x := 3 + k * gap / 2
	var i := 0
	while x < width - 3:
		var y := int(hash01(i, 21 + k) * PERIOD)
		var long := run.x + int(hash01(i, 23 + k) * (run.y - run.x) * 0.6)
		var c := _step(6 if hash01(i, 25 + k) > 0.88 else 5)
		_run(img, x, y, 1, long, c)
		# A thread is thickest at its falling end.
		_run(img, x + 1, y + long * 2 / 3, 1, long / 3, c)
		x += gap / 2 + int(hash01(i, 27 + k) * gap)
		i += 1
	return img


## A strand of the sheet drawn out to a point at both ends, so a wide one is not a brick.
static func _strand(img: Image, x: int, y: int, w: int, long: int, c: Color) -> void:
	for j in w:
		# The longest column stands off the middle, a different one each strand.
		var off := absi(j - int(w * hash01(x, 16)))
		var short := mini(off * 7 if w > 3 else 0, long / 2 - 1)
		_run(img, x + j, y + short, 1, long - short * 2, c)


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


## How far the sheet and each layer of threads have fallen after `t` seconds, in
## whole art pixels of a repeat.
static func fallen(liquid: Dictionary, t: float) -> Vector3i:
	var out := Vector3i.ZERO
	for layer in THREADS + 1:
		var speed: float = liquid.speed if layer == 0 else liquid.thread_speed[layer - 1]
		out[layer] = int(fposmod(t * speed * DENSITY, PERIOD))
	return out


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
