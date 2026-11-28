class_name HeroSword
extends RefCounted
## The 128 px hero's sword (Sean, 2026-11-28): the Elven Short Sword, a leaf blade with a
## mossy shadow edge, leaf-wing guard, gold collar and pommel set with green stones, drawn
## as pixels in this script at the hero's own detail (two pixels to the world pixel). The
## game turns it to the swing's angle through the fist ("hand" and "blade" in the sheet),
## so it stays straight in the fist (Sean, 2026-11-14) and follows every frame.
##
## A turned image is built once per angle step: the grid is scaled up eight times with
## Scale2x, which keeps its edges, sampled at the angle, and taken back down, so a turned
## blade stays crisp instead of breaking into stairs (RotSprite's way).

## Tip first; the grip is the "koaak"/"khhok" run, under the fist and never drawn.
const PALETTE := {"a": Color("2f392d"), "b": Color("d6cec2"), "c": Color("ddd6bb"), "d": Color("989885"),
	"e": Color("363330"), "f": Color("728061"), "g": Color("797767"), "h": Color("4f5c47"), "i": Color("b4b4a7"),
	"j": Color("959f7e"), "k": Color("0d1c12"), "l": Color("634a41"), "m": Color("2b782c"), "n": Color("ccbe8e"),
	"o": Color("1e4825"), "p": Color("3c2c2a"), "q": Color("432d23"), "r": Color("edce6e"), "s": Color("bea860"),
	"t": Color("8a6e56"), "u": Color("6e5135"), "v": Color("9c7f44"), "w": Color("49aa36"), "x": Color("aa9173")}
const ROWS: Array[String] = [
	".........a.........",
	"........aba........",
	".......abcde.......",
	"......adccdfa......",
	"......abccgda......",
	".....adbcchdde.....",
	".....edicchfde.....",
	".....edjbchhde.....",
	".....edfbchhde.....",
	".....edfbchhde.....",
	".....edfbchhde.....",
	".....edfichhde.....",
	".....edfichhfk.....",
	"......ejichfe......",
	"......ejichfe......",
	"......kfichfe......",
	"......kfdchfk......",
	"......khdchfk......",
	".....efhgbhhhk.....",
	"..e..ehhglhhhk..a..",
	".kme.aahlnloag.amk.",
	"kmmopfkqnrsqedpammk",
	"kmmmqtlsrasslulmmmk",
	"kmmmqvnnawoxstpmomk",
	".kmoolxamometloomk.",
	"..kmoeltamaulkome..",
	"...kk.eltaule.kk...",
	"......keqtqak......",
	".......koaak.......",
	".......khhok.......",
	".......kaoak.......",
	".......khhok.......",
	".......kaoak.......",
	".......khhok.......",
	".......kaoak.......",
	".......khhok.......",
	".......pqqqp.......",
	"......ptnfvup......",
	".....qusomotuq.....",
	".....pltooauup.....",
	"......putouup......",
	".......puulk.......",
	"........lqq........",
]
## The grip's rows (the fist's width, 8 pixels), and the row the fist's point holds.
const GRIP := Vector2i(28, 35)
const HOLD := 32.0
## A straight row of the blade, repeated for a longer blade.
const BLADE_ROW := 10
## Pixels per world pixel (the hero's density).
const DENSITY := 2.0
## The angle step a turned image is cached at, in degrees.
const STEP := 3.0
## From the fist to the tip, in world pixels.
const LENGTH := HOLD / DENSITY

static var _cache := {}
static var _big := {}


## Draws the sword on `ci` with its grip in the fist at `hand`, pointing at `angle`
## (radians; 0 points along +x). `extra` world pixels lengthen the blade.
static func draw(ci: CanvasItem, hand: Vector2, angle: float, tint := Color.WHITE, extra := 0.0) -> void:
	var rows := _rows(extra)
	var deg := wrapf(roundf(rad_to_deg(angle) / STEP) * STEP, 0.0, 360.0)
	var key := Vector2i(int(deg), rows)
	if not _cache.has(key):
		_cache[key] = _turned(deg, rows)
	var t: Array = _cache[key]
	var tex: Texture2D = t[0]
	var pivot: Vector2 = t[1]
	ci.draw_texture_rect(tex, Rect2(hand - pivot / DENSITY, tex.get_size() / DENSITY), false, tint)


## Builds the blade's eight-times grid ahead of play (about 17 ms, against 1 ms for each
## angle after it), so its first swing doesn't stall a frame. Called when the blade is
## put in hand (`GameState.refresh_stats`), behind a room's fade or in the pause menu.
static func warm(extra := 0.0) -> void:
	_upscaled(_rows(extra))


static func _rows(extra: float) -> int:
	return clampi(roundi(extra * DENSITY), 0, 24)


static func _upscaled(rows: int) -> Image:
	if not _big.has(rows):
		var up := grid(rows)
		for i in 3:
			up = _scale2x(up)
		_big[rows] = up
	return _big[rows]


## The grid as an image, the blade `rows` longer, the grip cleared.
static func grid(rows := 0) -> Image:
	var lines: Array[String] = []
	for i in ROWS.size():
		lines.append(ROWS[i])
		if i == BLADE_ROW:
			for r in rows:
				lines.append(ROWS[i])
	var w := ROWS[0].length()
	var img := Image.create(w, lines.size(), false, Image.FORMAT_RGBA8)
	for y in lines.size():
		var src := y - rows if y > BLADE_ROW + rows else y
		if src >= GRIP.x and src <= GRIP.y:
			continue
		for x in w:
			var c := lines[y][x]
			if c != ".":
				img.set_pixel(x, y, PALETTE[c])
	return img


## Every non-clear pixel, as {Vector2i(along, across): Color}, `along` counted from the
## fist toward the tip and `across` from the blade's middle (tests and the contact sheet).
static func pixels(rows := 0) -> Dictionary:
	var img := grid(rows)
	var out := {}
	var hold := HOLD + rows
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.0:
				out[Vector2i(roundi(hold - y - 0.5), x - img.get_width() / 2)] = c
	return out


static func _turned(deg: float, rows: int) -> Array:
	var src := _upscaled(rows)
	var k := 8.0
	var w := float(ROWS[0].length())
	var h := src.get_height() / k
	var hold := Vector2(w / 2.0, HOLD + rows)
	# The grid points up (tip at row 0); turn "up" onto the angle.
	var a := deg_to_rad(deg) + PI / 2.0
	var ca := cos(a)
	var sa := sin(a)
	# The turned grid's corners, around the fist, bound the pixels worth sampling.
	var lo := Vector2(INF, INF)
	var hi := -lo
	for corner: Vector2 in [Vector2.ZERO, Vector2(w, 0), Vector2(0, h), Vector2(w, h)]:
		var d := corner - hold
		var r := Vector2(d.x * ca - d.y * sa, d.x * sa + d.y * ca)
		lo = lo.min(r)
		hi = hi.max(r)
	lo = (lo - Vector2.ONE).floor()
	hi = (hi + Vector2.ONE).ceil()
	var size := Vector2i(hi - lo)
	var out := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for oy in size.y:
		for ox in size.x:
			var p := Vector2(ox + 0.5, oy + 0.5) + lo
			# Back from the turned image into the grid's own frame.
			var q := Vector2(p.x * ca + p.y * sa, -p.x * sa + p.y * ca) + hold
			var sx := int(floor(q.x * k))
			var sy := int(floor(q.y * k))
			if sx < 0 or sy < 0 or sx >= src.get_width() or sy >= src.get_height():
				continue
			var c := src.get_pixel(sx, sy)
			if c.a > 0.0:
				out.set_pixel(ox, oy, c)
	return [ImageTexture.create_from_image(out), -lo]


## Scale2x (EPX): doubles an image, rounding its diagonals instead of blurring them.
static func _scale2x(img: Image) -> Image:
	var w := img.get_width()
	var h := img.get_height()
	var out := Image.create(w * 2, h * 2, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var p := img.get_pixel(x, y)
			var a := img.get_pixel(x, y - 1) if y > 0 else p
			var b := img.get_pixel(x + 1, y) if x < w - 1 else p
			var c := img.get_pixel(x - 1, y) if x > 0 else p
			var d := img.get_pixel(x, y + 1) if y < h - 1 else p
			var e0 := a if c == a and c != d and a != b else p
			var e1 := b if a == b and a != c and b != d else p
			var e2 := c if d == c and d != b and c != a else p
			var e3 := d if b == d and b != a and d != c else p
			out.set_pixel(x * 2, y * 2, e0)
			out.set_pixel(x * 2 + 1, y * 2, e1)
			out.set_pixel(x * 2, y * 2 + 1, e2)
			out.set_pixel(x * 2 + 1, y * 2 + 1, e3)
	return out
