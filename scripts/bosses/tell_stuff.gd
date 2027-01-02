class_name TellStuff
## What a guardian's mark is made of (pass 796, design bible 12.218). `TellMark` lays the
## line of light that says exactly how wide a blow lands, and it is the same for all of
## them. What stands at the line's ends, breaks up along it and flies to it from the
## guardian is that guardian's own: crystal splits the floor for Thane Vorrund, feathers
## come down in the wind ahead of Skyrend, the Gloamweaver's silk is slung before she rides it. Until
## this pass all of them had the same two posts and the same dotted crosses, which the
## pass 795 grade read as debug markers.
##
## - `ends`: a piece at each end of the line, inside it, never past it.
## - `strew`: what breaks along the ground between them, low enough to leave the feet clear.
## - `flight`: pieces on their way from the guardian to the mark, small where they leave
##   it and full size where they arrive.
##
## Drawn two art pixels to a world pixel, as the cast is. Every part is a (rect, colour)
## like `TellMark`'s, so a test can read what will be drawn.

enum { CRYSTAL, MIRROR, FEATHER, SILK, WATER, STONE, SAP }

const ART := 0.5
## How much of a piece stands in the tell's first frame, and when all of it does.
const GROW_FROM := 0.45
const GROWN_AT := 0.6
## How tall a piece at an end stands, unless the blow says otherwise.
const END_TALL := 17.0
## The highest anything strewn between the ends stands.
const STREW_TOP := 8.0
## How far apart the strewn pieces lie.
const STREW_STEP := 11.0
## Dust is half clear, so it never stands as a post at the mark's end.
const GUST_CLEAR := 0.6
## The gap between two pieces in flight.
const FLIGHT_GAP := 24.0
## Shares of the way at which a piece in flight is drawn small, then full.
const FULL_FROM := 0.45

## Painted pieces: `#` the deep contour, `-` the shaded side, `o` the light, `+` its heart.
const FEATHER_BIG: Array[String] = [
	"...........#########.",
	"........###oooooo---#",
	".......#oooooooo++++#",
	"......#oooooo++++--#.",
	".....#ooooo+++--###..",
	"....#oooo+++----#....",
	"....#ooo++-#--##.....",
	"....#o++----##.......",
	"...##++---##.........",
	"..#++#--##...........",
	".#++#.##.............",
	"#++#.................",
	"#+#..................",
	".#...................",
]
const FEATHER_SMALL: Array[String] = [
	"......#####.",
	"....##ooo-+#",
	"...#oooo++-#",
	"..#ooo++--#.",
	".#oo++#-##..",
	".#o++--#....",
	".#+--##.....",
	"#+###.......",
	".#..........",
]
## Dust the wind of its wings beats up off the ground: torn, highest at the outer side.
const GUST: Array[String] = [
	"....+++++...o.............",
	"...+++++oo.o.o............",
	"..++++ooooo...............",
	".+++oooooooo..............",
	".+ooooooooo-..............",
	".oooooooo---..............",
	".oooooo-----..............",
	".oooo-------..............",
	".ooo-------+oo............",
	"..-------++oooo..o........",
	".++++o-#+oooooooo.o.......",
	"+++ooooooooooo--..........",
	"+ooooooooooo----..........",
	"oooooo--oo------++........",
	"oooo----o------++ooo......",
	"oo----ooo----#+ooooo....o.",
	".+++ooooooo++oooooo--..o..",
	".+oooooooo+ooooooo---.....",
	".oooooooo-oooooo-----.....",
	".oooooo---oooo-----#++oo..",
	".oooo-----oo------#+oooo-.",
	".ooo------o------#.oooo--.",
	"..-------#-----##..oo----.",
	"...----###---###....---#..",
]
const MIRROR_BIG: Array[String] = [
	".........##...",
	"........#++#..",
	".......#++o#..",
	".......#++oo#.",
	"......#++oo-o#",
	".....#++ooo--#",
	"....#+++oo--#.",
	"....#++oo---#.",
	"...#+++oo--#..",
	"..#+++oo--#...",
	"..#++ooo--#...",
	".#+++oo--#....",
	"#+++ooo--#....",
	"#++ooo--#.....",
	".#+oo---#.....",
	"..#oo--#......",
	"..#o--#.......",
	"...#--#.......",
	"....##........",
]
const MIRROR_SMALL: Array[String] = [
	".....##..",
	"....#++#.",
	"...#++oo#",
	"..#++ooo#",
	"..#+ooo#.",
	".#++oo#..",
	"#++oo#...",
	"#+ooo#...",
	".#oo#....",
	"..##.....",
]
const WAVE_BIG: Array[String] = [
	"............#####........",
	"...........#+++++##......",
	"..........#++oooo++#.....",
	".........#++ooooooo+#....",
	"........#++ooooooooo#....",
	".......#++oooo####oo+#...",
	"......#++o---#....#--#...",
	"......#+oo--#......#-#...",
	".....#+ooo--#......#-#...",
	"....#++ooo--#......#-#...",
	"....#+oooo--#.......#....",
	"...#+ooooo--+#...........",
	"..#++ooooo---+####.......",
	"..#+----------+---###....",
	".#+------------------###.",
	"#++---------------------#",
	".#######################.",
]
const WAVE_SMALL: Array[String] = [
	"..###..",
	".#+o#..",
	"#+o-##.",
	"#ooo--#",
]
const SPLASH: Array[String] = [
	"...........##...........",
	"..........#+o#..........",
	"..........#o-#..........",
	"...........##...........",
	"........................",
	"................##......",
	"...........##..#+o#.....",
	"..........#+-#.#o-#.....",
	"..........#+-#..##......",
	".##.......#+-#..........",
	"#+o#......#+-#.......##.",
	"#o-#......#oo#......#+o#",
	".##......#+oo-#.....#o-#",
	".........#+oo-#......##.",
	".##......#+oo-#.........",
	"#+-#.....#+oo-#......##.",
	".#o-#....#+oo-#.....#+-#",
	".#+o-#...#+oo-#....#+o#.",
	".#+o-#...#+oo-#...#+o-#.",
	"..#+o-#..#+oo-#..#+o-#..",
	"..#+oo-#.#+oo-#..#+o-#..",
	"...#+o-#.#+oo-#.#+o--#..",
	"...#+oo-#++oo--#++o-#...",
	"...#++o--++oo--#+o--#...",
	"....#+oo-++oo--+oo--#...",
	"....#+oo--+oo-++oo-#....",
	"....#++o--+oo-++o--#....",
	"....#++oo-+oo-+oo--#....",
	"....#++oo--oo++oo--#....",
	"....#++oo--oo++oo--#....",
]
const DRIP_BIG: Array[String] = [
	"...##...",
	"..#oo#..",
	"..#oo#..",
	"..#oo#..",
	"..#oo#..",
	"..#oo#..",
	"..#oo#..",
	"..#oo#..",
	"..#oo#..",
	"..#oo#..",
	".#o+oo#.",
	".#++oo#.",
	"#o++oo-#",
	"#o++oo-#",
	"#o++oo-#",
	"#o++oo-#",
	"#ooooo-#",
	"#ooooo-#",
	".#oooo#.",
	"..####..",
]
const DRIP_SMALL: Array[String] = [
	".#.",
	".o.",
	"#+#",
	"#o#",
	".#.",
]
const BLOB: Array[String] = [
	".......########.......",
	".....##oooooo--##.....",
	"....#ooooooooo---#....",
	"...#oo++++oooo----#...",
	"..#ooo++++ooooo----#..",
	"..#ooo++++ooooo----#..",
	".#ooooo++ooooooo----#.",
	".#oooooooooooooo----#.",
	"#ooooooooooooooo-----#",
	"#ooooooooooooooo-----#",
	"#--------------------#",
	"#--------------------#",
]
const BUBBLE: Array[String] = [
	".###.",
	"#+oo#",
	"#oo-#",
]
const CHIP_BIG: Array[String] = [
	"......#.........",
	".....#+##.......",
	"....#+++o##.....",
	"...#+++oooo#....",
	"...#++oooooo#...",
	"..#+++ooooo--#..",
	"..#++ooooo---#..",
	".#o+ooooo----#..",
	".#+ooooo------#.",
	".#ooooo-------#.",
	"#ooooo---------#",
	"#oooo---------#.",
	".####------###..",
	".....######.....",
]
const CHIP_MID: Array[String] = [
	"....###....",
	"..##++o#...",
	".#+++oo-#..",
	".#++oo--#..",
	"#++ooo---#.",
	"#+oooo---#.",
	".#oooo----#",
	"..#ooo---#.",
	"...##o-##..",
	".....##....",
]
const CHIP_SMALL: Array[String] = [
	"...##..",
	".##oo#.",
	"#ooo-#.",
	"#ooo--#",
	".#o---#",
	"..####.",
]


static func tones(col: Color) -> Dictionary:
	return {
		"#": Color(col.darkened(0.78), col.a * 0.9),
		"-": Color(col.darkened(0.34), col.a),
		"o": col,
		"+": Color(col.lerp(Color.WHITE, TellMark.HOT), col.a),
	}


## How much of a piece stands at `k` of the tell.
static func grown(k: float) -> float:
	return lerpf(GROW_FROM, 1.0, clampf(k / GROWN_AT, 0.0, 1.0))


## A steady number from 0 to 1 for the piece `i`, so nothing strewn jitters.
static func chance(i: int, salt := 0) -> float:
	return fposmod(sin(float(i) * 12.9898 + float(salt) * 78.233) * 43758.5453, 1.0)


## A painted piece with its top left at `at`. `rows` keeps only that many from the top, so
## a piece can come up out of the ground.
static func art_parts(art: Array[String], at: Vector2, col: Color, flip := false, rows := -1) -> Array:
	var out: Array = []
	var tone := tones(col)
	var tall := art.size() if rows < 0 else mini(rows, art.size())
	for y in tall:
		var row := art[y]
		if flip:
			row = row.reverse()
		var x := 0
		while x < row.length():
			var ch := row[x]
			var run := 1
			while x + run < row.length() and row[x + run] == ch:
				run += 1
			if ch != ".":
				out.append([Rect2(at.x + x * ART, at.y + y * ART, run * ART, ART), tone[ch]])
			x += run
	return out


static func art_size(art: Array[String]) -> Vector2:
	return Vector2(art[0].length(), art.size()) * ART


## A painted piece standing on the ground at `y`, centred on `x`, as much of it up as `up`.
static func stood_parts(art: Array[String], x: float, y: float, col: Color, up := 1.0, flip := false) -> Array:
	var rows := maxi(2, int(ceilf(art.size() * up)))
	return art_parts(art, Vector2(snappedf(x - art_size(art).x * 0.5, ART), y - rows * ART), col, flip, rows)


static func middle_parts(art: Array[String], at: Vector2, col: Color, flip := false) -> Array:
	return art_parts(art, (at - art_size(art) * 0.5).snapped(Vector2(ART, ART)), col, flip)


## A shard of crystal `h` tall from its foot at (`x`, `y`), its tip `lean` to the side: a
## point, a lit face and a shaded one inside a deep contour. `up` of it is out of the ground.
static func shard_parts(x: float, y: float, h: float, wide: float, lean: float, col: Color, up := 1.0) -> Array:
	var out: Array = []
	var tone := tones(col)
	var rows := maxi(3, int(roundf(h / ART)))
	var shown := maxi(3, int(ceilf(rows * up)))
	for r in shown:
		var s := float(r) / rows
		var half := maxf(ART, snappedf(wide * 0.5 * minf(1.0, s * 1.5), ART))
		var cx := snappedf(x + lean * (1.0 - s), ART)
		var ry := y - (shown - r) * ART
		out.append([Rect2(cx - half - ART, ry, ART, ART), tone["#"]])
		out.append([Rect2(cx + half, ry, ART, ART), tone["#"]])
		if half <= ART:
			out.append([Rect2(cx - half, ry, half * 2.0, ART), tone["+"]])
			continue
		out.append([Rect2(cx - half, ry, ART, ART), tone["o"]])
		out.append([Rect2(cx - half + ART, ry, half - ART, ART), tone["+"]])
		out.append([Rect2(cx, ry, half, ART), tone["-"] if r % 7 != 3 else tone["o"]])
	return out


## Ground that is about to be burst from under (pass 874, design bible 12.299): each zone's own floor, as
## [light, middle, dark]. A zone with none breaks in Vorrhallow's stone.
const GROUND := {
	"vorrhallow": [Color("9a94c4"), Color("645e8c"), Color("2a2540")],
	"evercrown": [Color("7e58ac"), Color("4c3a7a"), Color("1d1530")],
}
## A heave's reach to each side and height (px), and how far from its middle its slabs part.
const HEAVE_HALF := 10.0
const HEAVE_TALL := 7.0
const HEAVE_GAP := 2.0
## How much of it stands in the first frame, and the stones it throws up.
const HEAVE_FIRST := 0.7
const HEAVE_STONES := 2
## A plume of earth about to go up: how wide one strand of it is, in art pixels, and how far its edge is torn in.
const STRAND := 2
const TORN := 1.5
## Of its edge the time has not come up to yet, this share is missing.
const GRIT_GONE := 0.5
const GRIT_RUN := 4


static func ground_tones(zone: String) -> Array:
	return GROUND.get(zone, GROUND["vorrhallow"])


## Two slabs of the floor at `x`, pushed up and apart from under, with the tell's gold in the gap and along
## their undersides, and stones thrown up over them, higher as `k` of the time runs out. `seed_value` is the
## place in the room, so no two are alike. It stays under the knee: the ground is breaking, and the shape
## over it says how high the blow comes.
static func heave_parts(x: float, y: float, k: float, zone: String, seed_value: int, stone_top: float) -> Array:
	var out: Array = []
	var tone := ground_tones(zone)
	var hot := TellMark.gold(k)
	var up := lerpf(HEAVE_FIRST, 1.0, clampf(k, 0.0, 1.0))
	out.append([Rect2(x - HEAVE_GAP, y - 1.5, HEAVE_GAP * 2.0, 1.5), hot])
	for side: float in [-1.0, 1.0]:
		var salt := 11 if side < 0.0 else 12
		var tall := HEAVE_TALL * up * lerpf(0.7, 1.0, chance(seed_value, salt))
		var reach := HEAVE_HALF * lerpf(0.75, 1.0, chance(seed_value, salt + 2))
		var d := HEAVE_GAP
		while d < reach:
			var along := (d - HEAVE_GAP) / (reach - HEAVE_GAP)
			# Broken off square at the gap, and down to the floor it still lies on at the other end.
			var top := maxf(ART * 2.0, snappedf(tall * (1.0 - along) + (chance(seed_value + int(d * 2.0) / 3, salt + 4) - 0.5) * 1.5, ART))
			var cx := x + (d if side > 0.0 else -d - ART)
			var thick := minf(top, 2.5)
			out.append([Rect2(cx, y - top - ART, ART, ART), tone[2]])
			out.append([Rect2(cx, y - top, ART, ART), tone[0]])
			out.append([Rect2(cx, y - top + ART, ART, thick - ART), tone[2] if d < HEAVE_GAP + ART else tone[1]])
			# The light under it, brightest near the gap.
			if top > thick:
				out.append([Rect2(cx, y - top + thick, ART, ART), Color(hot, 1.0 - along * 0.7)])
				out.append([Rect2(cx, y - top + thick + ART, ART, top - thick - ART), TellMark.SEAM_GOLD])
			d += ART
	for i in HEAVE_STONES:
		var s := chance(seed_value, 30 + i)
		var at := Vector2(x + snappedf((chance(seed_value, 40 + i) - 0.5) * HEAVE_HALF * 1.6, ART), y - 4.0 - snappedf(stone_top * s * clampf(k, 0.0, 1.0), ART))
		var big := 1.0 if s > 0.5 else ART
		out.append([Rect2(at.x - big - ART, at.y - big, (big + ART) * 2.0, big * 2.0), tone[2]])
		out.append([Rect2(at.x - big, at.y - big - ART, big * 2.0, big * 2.0 + ART * 2.0), tone[2]])
		out.append([Rect2(at.x - big, at.y - big, big * 2.0, big), TellMark.EARTH_LIT])
		out.append([Rect2(at.x - big, at.y, big * 2.0, big), hot])
	return out


## The same shard before it comes: a plume of dark earth in its shape, lit from under in the tell's gold
## (bible 12.291, and 12.299 since pass 874). Its shape is whole from the first frame and stands still. Inside
## it is in shadow. Its torn edge catches the gold in flecks, and closes to a lit edge from its foot to its
## point as `k` of the time runs out.
static func shard_outline_parts(x: float, y: float, h: float, wide: float, lean: float, k: float) -> Array:
	var seams: Array = []
	var strands: Array = []
	var lines: Array = []
	var rows := maxi(3, int(roundf(h / ART)))
	var burnt := TellMark.gold(k)
	var salt := int(lean * 8.0)
	# How high each strand reaches, its tone, and the piece of it being drawn: a strand is a few tall pieces
	# and not one for every row, since the avatar lays up to 26 of these at once.
	var across := int(ceilf(wide / (ART * STRAND))) + 2
	var tall: Array[float] = []
	var lit: Array[Color] = []
	var piece: Array = []
	for i in across * 2:
		tall.append(chance(i - across + salt, 7) * 1.15)
		lit.append(TellMark.EARTH_LIT if chance(i - across + salt, 8) > 0.5 else TellMark.EARTH)
		piece.append(null)
	for r in rows:
		var s := float(r) / rows
		var half := maxf(ART, snappedf(wide * 0.5 * minf(1.0, s * 1.5), ART))
		var cx := snappedf(x + lean * (1.0 - s), ART)
		var ry := y - (rows - r) * ART
		var done := 1.0 - s <= k
		var col := burnt if done else TellMark.GOLD_WAITING
		# Closed at its point.
		if half <= ART * 2.0:
			seams.append([Rect2(cx - half - ART, ry, half * 2.0 + ART * 2.0, ART), TellMark.SEAM_GOLD])
			lines.append([Rect2(cx - half, ry, half * 2.0, ART), col])
			continue
		var run := r / GRIT_RUN
		var left := cx - half + snappedf(chance(run + salt, 5) * TORN, ART)
		var right := cx + half - snappedf(chance(run + salt, 6) * TORN, ART)
		seams.append([Rect2(left - ART, ry, right - left + ART * 2.0, ART), TellMark.EARTH_DARK])
		# Strands of thrown earth, each from the floor to a height of its own.
		var i := int(ceilf((left - cx) / (ART * STRAND)))
		while cx + (i + 1) * ART * STRAND <= right:
			if tall[i + across] > 1.0 - s:
				var px := cx + i * ART * STRAND
				var last: Variant = piece[i + across]
				if last != null and (last[0] as Rect2).position.x == px and (last[0] as Rect2).end.y == ry:
					last[0] = (last[0] as Rect2).grow_side(SIDE_BOTTOM, ART)
				else:
					last = [Rect2(px, ry, ART * STRAND, ART), lit[i + across]]
					piece[i + across] = last
					strands.append(last)
			i += 1
		for side: float in [-1.0, 1.0]:
			if not done and chance(run + salt, 9 if side < 0.0 else 10) < GRIT_GONE:
				continue
			# A fleck is heavier at its middle than at its ends.
			var thick := ART * (2.0 if r % GRIT_RUN in [1, 2] or done else 1.0)
			lines.append([Rect2(left if side < 0.0 else right - thick, ry, thick, ART), col])
	return seams + strands + lines


## A thread from `a` to `b`, sagging `sag` at its middle, a dot of it at each half pixel.
static func thread_parts(a: Vector2, b: Vector2, sag: float, col: Color) -> Array:
	var out: Array = []
	var n := maxi(1, int(ceilf(maxf(absf(b.x - a.x), absf(b.y - a.y)) / ART)))
	for i in n + 1:
		var t := float(i) / n
		var p := (a.lerp(b, t) + Vector2(0.0, 4.0 * sag * t * (1.0 - t))).snapped(Vector2(ART, ART))
		out.append([Rect2(p, Vector2(ART, ART)), col])
	return out


## The piece at one end of a mark `h` tall. `inward` is +1 at the left end and -1 at the
## right: the piece stands wholly on that side of `x`, so it never says the blow is wider
## than it is.
static func end_parts(stuff: int, x: float, y: float, h: float, inward: float, col: Color, k: float) -> Array:
	var out: Array = []
	var up := grown(k)
	match stuff:
		CRYSTAL:
			out.append_array(shard_parts(x + inward * 8.5, y, h * 0.5, 4.0, inward * 2.5, col, up))
			out.append_array(shard_parts(x + inward * 4.0, y, h, 5.0, -inward * 1.5, col, up))
		MIRROR:
			var top := y - maxf(10.0, h * up)
			out.append_array(middle_parts(MIRROR_BIG, Vector2(x + inward * 4.0, top + 5.0), col, inward < 0.0))
			out.append_array(middle_parts(MIRROR_SMALL, Vector2(x + inward * 8.0, y - 4.5), col, inward > 0.0))
		FEATHER:
			out.append_array(stood_parts(GUST, x + inward * 6.5, y, Color(col, col.a * GUST_CLEAR), up, inward < 0.0))
		SILK:
			if inward < 0.0:
				x -= ART
			var knot := Vector2(x, y - h)
			var thread := Color(col, col.a * (0.55 + 0.45 * k))
			for reach: float in [0.0, 4.0, 9.0]:
				out.append_array(thread_parts(knot, Vector2(x + inward * reach, y - ART), 0.0, thread))
			out.append_array(thread_parts(Vector2(x, y - h * 0.45), Vector2(x + inward * 5.0, y - h * 0.4), 1.0, thread))
			out.append([Rect2(minf(x, x + inward), y - h - 1.0, 1.0, 1.5), tones(col)["+"]])
		WATER:
			out.append_array(stood_parts(SPLASH, x + inward * 6.5, y, col, up, inward < 0.0))
		STONE:
			# Stones thrown up off the ground, the topmost at the full height.
			var low := h < 10.0
			out.append_array(stood_parts(CHIP_MID if low else CHIP_BIG, x + inward * (3.0 if low else 4.0), y, col, 1.0, inward < 0.0))
			out.append_array(middle_parts(CHIP_SMALL, Vector2(x + inward * 2.0, y - h + 1.5), col))
			if not low:
				out.append_array(middle_parts(CHIP_MID, Vector2(x + inward * 4.0, y - h * 0.62), col, inward < 0.0))
		SAP:
			out.append_array(stood_parts(BLOB, x + inward * 5.5, y, col, up, inward < 0.0))
	return out


## What breaks along the ground between the ends of a mark `w` wide from `x`. `t` is the
## fight's own clock, for what hops, drifts or runs.
static func strew_parts(stuff: int, x: float, y: float, w: float, col: Color, k: float, t: float) -> Array:
	var out: Array = []
	var from := x + 13.0
	var span := w - 26.0
	if span < 4.0:
		return out
	var up := grown(k)
	if stuff == SILK:
		# One thread slung from end to end, sagging onto the line.
		var tied := y - STREW_TOP
		out.append_array(thread_parts(Vector2(x + 1.0, tied), Vector2(x + w - 1.0 - ART, tied), STREW_TOP - 1.0, Color(col, col.a * 0.6)))
		return out
	if stuff == FEATHER:
		# The wind of the wings, driven outward along the ground from under them.
		for i in maxi(2, int(span / STREW_STEP)):
			var run := fposmod(t * 2.2 + chance(i), 1.0)
			var side := 1.0 if i % 2 == 0 else -1.0
			var long := lerpf(3.0, 8.0, chance(i, 1))
			var cx := x + w * 0.5 + side * run * (w * 0.5 - long)
			var ry := y - 1.5 - snappedf(chance(i, 2) * (STREW_TOP - 2.0), ART)
			out.append([Rect2(snappedf(minf(cx, cx + side * long), ART), ry, long, ART).intersection(Rect2(x, ry, w, ART)), Color(tones(col)["+"], col.a * (1.0 - run) * (0.4 + 0.6 * k))])
		return out
	var n := maxi(1, int(span / STREW_STEP))
	for i in n:
		var at := from + span * (i + 0.5) / n + snappedf((chance(i) - 0.5) * 4.0, ART)
		var odd := chance(i, 1) > 0.5
		match stuff:
			CRYSTAL:
				out.append_array(shard_parts(at, y, lerpf(4.0, STREW_TOP, chance(i, 2)), 3.0, (chance(i, 3) - 0.5) * 4.0, col, up))
			MIRROR:
				out.append_array(middle_parts(MIRROR_SMALL, Vector2(at, y - 3.0 - absf(sin(t * 3.0 + i * 2.0))), col, odd))
			WATER:
				out.append_array(stood_parts(WAVE_SMALL, at, y, col, up, odd))
			STONE:
				var hop := absf(sin(t * 16.0 + i * 1.7)) * 3.0 * clampf(k + 0.2, 0.0, 1.0)
				out.append_array(stood_parts(CHIP_MID if odd else CHIP_SMALL, at, y - snappedf(hop, ART), col))
			SAP:
				out.append_array(stood_parts(BUBBLE, at, y, col, clampf(fposmod(t * 1.4 + chance(i), 1.0) * 1.5, 0.4, 1.0), odd))
	return out


static func flown(stuff: int, full: bool) -> Array[String]:
	match stuff:
		CRYSTAL, MIRROR:
			return MIRROR_BIG if full else MIRROR_SMALL
		FEATHER:
			return FEATHER_BIG if full else FEATHER_SMALL
		WATER:
			return WAVE_BIG if full else WAVE_SMALL
		SAP:
			return DRIP_BIG if full else DRIP_SMALL
	return CHIP_MID if full else CHIP_SMALL


## The pieces on their way from `a` to `b`, `run` (0 to 1) of a step on from where they
## stood, each with a short thin wake behind it. Silk does not fly: it is a thread, let
## down from her to the floor with dew running down it.
static func flight_parts(stuff: int, a: Vector2, b: Vector2, run: float, col: Color, k: float, lift := 0.0) -> Array:
	var out: Array = []
	var s := TellMark.strength(k)
	var ink := Color(col, col.a * s)
	var far := maxf(1.0, a.distance_to(b))
	var n := maxi(1, int(far / FLIGHT_GAP))
	if stuff == SILK:
		out.append_array(thread_parts(a, b, 0.0, Color(col, col.a * (0.4 + 0.5 * k))))
		for i in n:
			var p := a.lerp(b, (i + run) / n).snapped(Vector2(ART, ART))
			out.append([Rect2(p.x - ART, p.y, ART * 3.0, ART * 4.0), ink])
			out.append([Rect2(p.x, p.y + ART, ART, ART), tones(ink)["+"]])
		return out
	for i in n:
		var t := (i + run) / n
		var p := TellMark.along(a, b, t, lift)
		for j in range(1, 7):
			var back := t - j * 2.0 / far
			if back <= 0.0:
				break
			out.append([Rect2(TellMark.along(a, b, back, lift).snapped(Vector2(ART, ART)), Vector2(ART, ART) * (2.0 if j < 3 else 1.0)), Color(col, col.a * 0.5 * s * (1.0 - j / 7.0))])
		# A feather rocks as it falls; the rest point the way they fly.
		var flip := i % 2 == 1 if stuff == FEATHER else b.x < a.x
		var full := t >= FULL_FROM and (stuff != STONE or i % 3 == 1)
		out.append_array(middle_parts(flown(stuff, full), p, ink, flip))
	return out


## The nearest place to `p` that lies on the art's own grid in the room, so a piece keeps
## its shape while the guardian that draws it moves by less than a pixel.
static func on_grid(cv: CanvasItem, p: Vector2) -> Vector2:
	var from := cv.get_global_transform().origin
	return (p + from).snapped(Vector2(ART, ART)) - from


## The whole of a mark's dressing: a piece at each end and what is strewn between.
static func dress(cv: CanvasItem, stuff: int, x: float, y: float, w: float, col: Color, k: float, t: float, h := END_TALL) -> void:
	var at := on_grid(cv, Vector2(x, y))
	TellMark.paint(cv, strew_parts(stuff, at.x, at.y, w, col, k, t))
	TellMark.paint(cv, end_parts(stuff, at.x, at.y, h, 1.0, col, k))
	TellMark.paint(cv, end_parts(stuff, at.x + w, at.y, h, -1.0, col, k))


## One end alone, for a blow that starts at the guardian and stops somewhere.
static func end(cv: CanvasItem, stuff: int, x: float, y: float, h: float, inward: float, col: Color, k: float) -> void:
	var at := on_grid(cv, Vector2(x, y))
	TellMark.paint(cv, end_parts(stuff, at.x, at.y, h, inward, col, k))


static func strew(cv: CanvasItem, stuff: int, x: float, y: float, w: float, col: Color, k: float, t: float) -> void:
	var at := on_grid(cv, Vector2(x, y))
	TellMark.paint(cv, strew_parts(stuff, at.x, at.y, w, col, k, t))


static func flight(cv: CanvasItem, stuff: int, a: Vector2, b: Vector2, run: float, col: Color, k: float, lift := 0.0) -> void:
	var at := on_grid(cv, a)
	TellMark.paint(cv, flight_parts(stuff, at, at + (b - a), run, col, k, lift))
