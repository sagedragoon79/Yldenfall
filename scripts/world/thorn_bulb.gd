class_name ThornBulb
extends Area2D
## A glowing thorn pod: dangerous to touch, the main pogo target for Delver's Pick routes.
##
## Pass 540 (bible 12.32): the pod grows from the surface beside it. It was a
## flat red disc with six dark lines, and stacked down a shaft wall a run of
## them read as a column of red orbs (the pass 535 grade's "placeholder set
## pieces"). Now each pod is a pixel-drawn bramble bud: outlined, lit from the
## upper left, with a glowing seam and hooked pale thorns, on a woody stem that
## roots into the wall, floor or ceiling it hangs from. Pods that grow side by
## side from the same surface share one thorny bramble vine along it, so a
## column of them reads as a bramble climbing the wall. A pod with no surface
## beside it floats free, thorned all round. The hitbox is unchanged: a circle
## of radius 6 at the cell's center, where the pod sits.
##
## Pass 593 (bible 12.32): a row of the red pods read as strawberries. The
## husk is now dark bark split by an ember seam, with five long bone thorns,
## on a bark-brown vine.
##
## Pass 694 (bible 12.171): a run of pods was one bud stamped in a row (the
## pass 690 grade's "repeated spike rows" on the Canopy Bridge and the Sky
## Steps' walls). Each pod now takes its own growth from its cell
## (`look_for`): a bud size, a lean, a stem that lifts a smaller bud off its
## surface, four or five thorns of their own lengths and spread, and a phase
## of its own in the seam's pulse, so a row reads as a bramble bed grown
## along a vine rather than a picket.
##
## Pass 832 (bible 12.251): up a cliff the vine is one bramble. A second, stouter
## cane wanders out from the wall and back, crosses the first and breaks off where
## it has died, and about a third of the pods are shut, with no ember in them, so
## the lights stand unevenly. The pod is baked once: it was some two hundred
## rectangles a pod, drawn again every tick, and the Sky Steps' fifty pods made
## that room the heaviest in the game.

## The husk's ramp, dark to lit, plus its outline. Pass 593: the husk was a
## four-step bright red, and with pale thorn-tip dots and a green stem a row
## of pods read as strawberries (the pass 590 grade). It is now a dark woody
## husk, so the red lives only in the ember seam that splits it.
const OUTLINE := Color("1c0d0f")
const POD_DARK := Color("200b09")
const POD := Color("48201e")
const POD_MID := Color("783c2b")
const POD_LIT := Color("aa6336")
const SHINE := Color("cd8c51")
## The seam's ember glow pulses between these; its core is hotter.
const GLOW := Color("c02a20")
const GLOW_HOT := Color("e55439")
const EMBER := Color("f0c02e")
## Thorns: long bone spikes, a shadowed flank, a lit flank and a pale point.
const THORN_DARK := Color("797767")
const THORN := Color("ccbe8e")
const THORN_TIP := Color("f1eee4")
## The woody stem and the bramble vine: bark, not leaf.
const VINE_OUT := Color("161413")
const VINE := Color("432d23")
const VINE_LIT := Color("6e5135")
const VINE_THORN := Color("ccbe8e")
## Every tone above, for the palette test.
const TONES := [OUTLINE, POD_DARK, POD, POD_MID, POD_LIT, SHINE, GLOW, GLOW_HOT, EMBER, THORN_DARK, THORN, THORN_TIP, VINE_OUT, VINE, VINE_LIT, VINE_THORN]
## How far a thorn reaches past the husk, in pixels.
const THORN_LEN := 4

## Half a tile: the surface the pod grows from is this far from its center.
const HALF := 8
## The hitbox radius.
const RADIUS := 6.0
## How far, in radians, alternate pods along a surface droop from straight out
## at most; each pod leans by its own share of it (`look_for`).
const TILT := 0.45
## Of ten pods in a run up a wall, how many are shut.
const SHUT := 3
## How far out from the wall the second cane wanders, in pixels, and how long it runs
## before it may break off.
const CANE_OUT := 7.0
const CANE_REACH := 46
## Half the baked pictures' side, in pixels: the pod, its thorns and the cane's.
const CANVAS := 20
## The smallest bud, as a share of a full one.
const MIN_SIZE := 0.74

## Points from the pod toward the surface it grows from (a unit grid step),
## or zero for a pod that floats free. Set before the pod is added.
var anchor := Vector2i.ZERO
## The grid steps (along the surface) toward neighbouring pods that grow from
## the same surface; the vine runs that way to meet theirs.
var links: Array[Vector2i] = []

var _t := randf() * TAU
var _squish := 0.0
## [pixel, color] pairs, built once for this anchor and these links.
var _vine_px: Array = []
var _pod_px: Array = []
var _seam_px: Array[Vector2i] = []
var _core_px: Array[Vector2i] = []
## The same, baked: what holds the pod, the pod, and its seam and core in white.
var _vine_tex: ImageTexture
var _pod_tex: ImageTexture
var _seam_tex: ImageTexture
var _core_tex: ImageTexture


func _ready() -> void:
	collision_layer = Player.LAYER_HAZARD
	collision_mask = 0
	monitoring = false
	add_to_group("hazard")
	add_to_group("pogo")
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = RADIUS
	shape.shape = circle
	add_child(shape)
	_build()


func take_hit(_damage: int, _dir: Vector2) -> void:
	_squish = 1.0
	Sfx.play("thorn", 0.1)


func _physics_process(delta: float) -> void:
	_t += delta * 3.0
	_squish = maxf(_squish - delta * 6.0, 0.0)
	queue_redraw()


## The surface a pod in `cell` grows from, given which cells are solid: a wall
## to the west or east first (the pods line shaft walls), then the floor, then
## the ceiling. Zero when nothing solid touches it.
static func anchor_for(cell: Vector2i, solid: Callable) -> Vector2i:
	for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.UP]:
		if solid.call(cell + step):
			return step
	return Vector2i.ZERO


## The two directions along a surface: up and down a wall, east and west along
## a floor or ceiling.
static func along(a: Vector2i) -> Array[Vector2i]:
	if a.x != 0:
		return [Vector2i.UP, Vector2i.DOWN]
	return [Vector2i.LEFT, Vector2i.RIGHT]


## The way the bud points: straight out from its surface, tipped by `tilt`
## radians (so a column of pods droops alternately up and down the wall instead
## of standing in a uniform row). A free pod points up.
static func pod_dir(a: Vector2i, tilt: float) -> Vector2:
	var out := Vector2(-a) if a != Vector2i.ZERO else Vector2.UP
	return out.rotated(tilt)


## The tilt of a pod at `cell` growing from `a`: pods alternate along their
## surface, a free pod stands straight.
static func tilt_for(cell: Vector2i, a: Vector2i) -> float:
	if a == Vector2i.ZERO:
		return 0.0
	var k := cell.y if a.x != 0 else cell.x
	var lean: float = [0.35, 1.0, 0.6, 0.85, 0.2, 0.7][posmod(_cell_hash(cell), 6)]
	return TILT * lean * (1.0 if posmod(k, 2) == 0 else -1.0)


## A fixed number from a cell, so a pod grows the same way every visit.
static func _cell_hash(cell: Vector2i) -> int:
	var h := (cell.x * 73856093) ^ (cell.y * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return absi(h ^ (h >> 16))


## How the pod in `cell` grows (pass 694, bible 12.171), so no two pods in a
## run are the same bud: `size` (MIN_SIZE to 1, a share of a full bud),
## `lift` (pixels its stem holds a smaller bud off its surface), `thorns`
## ([angle off the tip, length] for each of four or five) and `phase` (where
## its seam's pulse starts).
static func look_for(cell: Vector2i) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = _cell_hash(cell)
	var size: float = [1.0, 0.82, MIN_SIZE, 0.92, 0.86][posmod(_cell_hash(cell + Vector2i(7, 3)), 5)]
	var lift := roundi((1.0 - size) * 9.0)
	var thorns: Array = []
	var drop := rng.randi_range(0, 5)  # 1 to 4 drop that thorn: a four-thorned pod
	var base := [0.0, 1.05, -1.05, 2.15, -2.15]
	for i in base.size():
		if i == drop and drop >= 1 and drop <= 2:
			continue
		var ang: float = base[i] + rng.randf_range(-0.22, 0.22)
		thorns.append([ang, THORN_LEN - 1 + rng.randi_range(0, 2)])
	return {"size": size, "lift": lift, "thorns": thorns, "phase": rng.randf() * TAU}


## Pixel offsets (from the pod's center) the pod body covers, for a bud
## pointing along `dir`: round at the stem, tapering to its tip.
static func pod_cells(dir: Vector2, size := 1.0, lift := 0) -> Array[Vector2i]:
	var side := Vector2(-dir.y, dir.x)
	var cells: Array[Vector2i] = []
	for y in range(-HALF, HALF):
		for x in range(-HALF, HALF):
			var p := Vector2(x + 0.5, y + 0.5)
			var u := p.dot(dir) - 0.3 - lift  # along the pod, toward its tip
			var v := p.dot(side)
			var t := clampf((u + 1.0) / (6.0 * size), 0.0, 1.0)
			var rv := 4.8 * size * (1.0 - 0.6 * t * t)
			var ru := (5.0 if u < 0.0 else 6.8) * size
			if (u / ru) * (u / ru) + (v / rv) * (v / rv) <= 1.0:
				cells.append(Vector2i(x, y))
	return cells


func _build() -> void:
	var cell := Vector2i((position / (HALF * 2)).floor())
	var look := look_for(cell)
	if anchor == Vector2i.ZERO:
		look.size = 1.0
		look.lift = 0
	var size: float = look.size
	var lift: int = look.lift
	_t = look.phase
	var dir := pod_dir(anchor, tilt_for(cell, anchor))
	var body := {}
	for c: Vector2i in pod_cells(dir, size, lift):
		body[c] = true
	var side := Vector2(-dir.y, dir.x)
	var light := Vector2(-0.6, -0.8)
	_pod_px.clear()
	_seam_px.clear()
	_core_px.clear()
	for c: Vector2i in body:
		var p := Vector2(c) + Vector2(0.5, 0.5)
		var u := (p.dot(dir) - 0.3 - lift) / size
		var v := p.dot(side)
		# A rough normal: away from the bud's spine.
		var n := (p - dir * (lift + clampf(u, -1.0, 2.0) * 0.6 * size)).normalized()
		var lit := n.dot(light)
		var col := POD
		if lit < -0.35:
			col = POD_DARK
		elif lit > 0.7:
			col = POD_LIT
		elif lit > 0.2:
			col = POD_MID
		_pod_px.append([c, col])
		# The seam: an ember crack down the husk's spine from the stem to the
		# tip, kinked once so it reads as a split, not a stripe.
		var kink := 0.35 if u < 0.8 else -0.45
		if u > -3.2 and absf(v - kink) < 0.75:
			_seam_px.append(c)
			if u > -1.0 and u < 3.0:
				_core_px.append(c)
	# Outline every empty pixel beside the body.
	var rim := {}
	for c: Vector2i in body:
		for s: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not body.has(c + s):
				rim[c + s] = true
	for c: Vector2i in rim:
		_pod_px.insert(0, [c, OUTLINE])
	# A glint up and left of the center, off the seam.
	var g := Vector2i((dir * lift + light * 2.6 * size).floor())
	if body.has(g) and not _seam_px.has(g):
		_pod_px.append([g, SHINE])
	# Thorns: five long spikes, two pixels thick at the husk and tapering to a
	# pale point, lit on their upper-left flank and outlined, so a row of pods
	# bristles instead of being dotted like a berry. Round all but the stem.
	var thorns: Array = look.thorns
	if anchor == Vector2i.ZERO:
		thorns = [[0.0, THORN_LEN], [1.05, THORN_LEN], [-1.05, THORN_LEN], [2.15, THORN_LEN], [-2.15, THORN_LEN], [PI, THORN_LEN]]
	var heart := dir * lift
	var spikes: Array = []
	for th: Array in thorns:
		var d := dir.rotated(th[0])
		var length: int = th[1]
		var r := 1.0
		while body.has(Vector2i((heart + d * r).floor())) and r < HALF:
			r += 0.5
		var base := heart + d * (r - 0.5)
		var flank := d.orthogonal()
		if flank.dot(light) < 0.0:
			flank = -flank
		for i in range(length + 1):
			var q := base + d * i
			var core := Vector2i(q.floor())
			if absi(core.x) > HALF + 3 or absi(core.y) > HALF + 3:
				break
			if not body.has(core):
				spikes.append([core, THORN_TIP if i == length else THORN])
			if i < 2:
				var w := Vector2i((q - flank).floor())
				if not body.has(w) and w != core:
					spikes.append([w, THORN_DARK])
	var spiked := {}
	for px: Array in spikes:
		spiked[px[0]] = true
	for px: Array in spikes:
		for s: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var o: Vector2i = px[0] + s
			if not body.has(o) and not spiked.has(o) and not rim.has(o):
				_pod_px.insert(0, [o, OUTLINE])
				rim[o] = true
	_pod_px.append_array(spikes)
	_build_vine()
	if is_shut(cell, anchor, links):
		for c in _seam_px:
			_pod_px.append([c, OUTLINE if _core_px.has(c) else POD_DARK])
		_seam_px.clear()
		_core_px.clear()
	_vine_tex = _bake(_vine_px)
	_pod_tex = _bake(_pod_px)
	_seam_tex = _bake(_seam_px.map(func(c: Vector2i) -> Array: return [c, Color.WHITE]))
	_core_tex = _bake(_core_px.map(func(c: Vector2i) -> Array: return [c, Color.WHITE]))


## Whether the pod in `cell` has no ember in it: only in a run up a wall, and never two
## together, so what hurts still glows along the whole of it.
static func is_shut(cell: Vector2i, a: Vector2i, linked: Array[Vector2i]) -> bool:
	if a.x == 0 or linked.size() < 2:
		return false
	return _dim(cell) and not _dim(cell + Vector2i.UP)


static func _dim(cell: Vector2i) -> bool:
	return posmod(_cell_hash(cell + Vector2i(3, 11)), 10) < SHUT + 1


static func _bake(px: Array) -> ImageTexture:
	var img := Image.create(CANVAS * 2, CANVAS * 2, false, Image.FORMAT_RGBA8)
	var whole := Rect2i(0, 0, CANVAS * 2, CANVAS * 2)
	for p: Array in px:
		var at: Vector2i = p[0] + Vector2i.ONE * CANVAS
		if whole.has_point(at):
			img.set_pixelv(at, p[1])
	return ImageTexture.create_from_image(img)


## How far off the wall the second cane runs at pixel `k` along it, or -1 where it has
## broken off. A function of the room's own pixels, so it runs on from pod to pod.
static func cane_at(k: int, line: int) -> float:
	var lap := floori(float(k) / CANE_REACH)
	var h := _cell_hash(Vector2i(lap, line))
	if posmod(h, 5) == 0 and posmod(k, CANE_REACH) > 18:
		return -1.0
	var swing := 0.5 + 0.3 * sin(k * 0.083 + line * 1.9) + 0.2 * sin(k * 0.199 + line)
	return swing * CANE_OUT


func _build_vine() -> void:
	_vine_px.clear()
	if anchor == Vector2i.ZERO:
		return
	var out := -anchor
	var dirs := along(anchor)
	# The stem: from the surface to the bud's back, two pixels wide, lit on
	# its upper or left column.
	var wide := dirs[1]
	var lift: int = look_for(Vector2i((position / (HALF * 2)).floor())).lift
	for i in range(HALF - 6 - lift, HALF + 1):
		var c := anchor * i
		_vine_px.append([c, VINE_LIT])
		_vine_px.append([c + wide, VINE])
	# The vine along the surface, a pixel or two off it, out to the cell's
	# edge toward each linked pod (a short root clutch when there is none).
	# Its wobble and thorns follow the room's pixels, so neighbouring pods'
	# vines meet without a jog.
	for d: Vector2i in dirs:
		var reach := HALF if links.has(d) else 3
		var axis := Vector2(absi(d.x), absi(d.y))
		var at := roundi(position.dot(axis))
		var sgn := d.x + d.y
		for i in range(0, reach + 1):
			var k := at + i * sgn
			var wob := 1 if posmod(k, 12) < 6 else 0
			var c := anchor * (HALF - 1 - wob) + d * i
			_vine_px.append([c - out, VINE_OUT])
			_vine_px.append([c, VINE])
			_vine_px.append([c + out, VINE_OUT if i == reach and reach < HALF else VINE_LIT])
			# A thorn off the vine every few pixels, pointing out from the surface.
			if posmod(k, 7) == 3:
				_vine_px.append([c + out * 2, VINE_LIT])
				_vine_px.append([c + out * 3 + d, VINE_THORN])
	if anchor.x != 0 and not links.is_empty():
		_build_cane(dirs)


## The second cane, up a wall: three pixels thick, its own hooked thorns on it.
func _build_cane(dirs: Array[Vector2i]) -> void:
	var out := -anchor
	var line := roundi(position.x)
	var rows: Array = []
	var first := -HALF if links.has(dirs[0]) else -4
	var last := HALF - 1 if links.has(dirs[1]) else 4
	for y in range(first, last + 1):
		var k := roundi(position.y) + y
		var off := cane_at(k, line)
		if off < 0.0:
			continue
		var c := anchor * (HALF - 1) + out * roundi(off) + Vector2i(0, y)
		rows.append([c, k])
		_vine_px.append([c - out, VINE_OUT])
		_vine_px.append([c + out * 3, VINE_OUT])
	for row: Array in rows:
		var c: Vector2i = row[0]
		# Lit on whichever side faces the upper left.
		var west := 0 if out.x > 0 else 2
		for i in 3:
			_vine_px.append([c + out * i, VINE_LIT if i == west else VINE])
		if posmod(row[1], 13) == 5:
			for i in 4:
				_vine_px.append([c + out * (3 + i) + Vector2i(0, -(i * i) / 4), VINE_THORN if i > 1 else VINE_LIT])


## The husk's, outline's and thorns' [pixel, color] pairs. For tests.
func pod_pixels() -> Array:
	return _pod_px


## The ember seam's pixels. For tests.
func seam_pixels() -> Array[Vector2i]:
	return _seam_px


## The stem's and vine's [pixel, color] pairs. For tests.
func vine_pixels() -> Array:
	return _vine_px


func _draw() -> void:
	var at := -Vector2.ONE * CANVAS
	draw_texture(_vine_tex, at)
	var sq := Vector2(1.0 + _squish * 0.4, 1.0 - _squish * 0.35)
	draw_set_transform(Vector2.ZERO, 0.0, sq)
	draw_texture(_pod_tex, at)
	if not _seam_px.is_empty():
		var pulse := 0.5 + 0.5 * sin(_t)
		draw_texture(_seam_tex, at, GLOW.lerp(GLOW_HOT, pulse))
		draw_texture(_core_tex, at, GLOW_HOT.lerp(EMBER, pulse))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
