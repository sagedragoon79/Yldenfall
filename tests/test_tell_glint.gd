extends TestSuite
## A tell gathers on the weapon (pass 611, bible 12.88). The pass 610 grade read the
## Rot Dwarf's wind-up in the Heartwood as "a flat yellow full-body tint, a debug
## overlay": the gold rim ran round the whole foe and a tint lay over it. A sheet foe
## with a point in `Enemy.TELL_POINTS` now keeps its own colors through a wind-up and
## wears a four-point glint on its weapon, which grows as the blow nears, with the rim
## only near the weapon on the pulse's lit beats.

const ROWS := [
	"####################",
	"#..................#",
	"#..................#",
	"#..................#",
	"#..................#",
	"#..................#",
	"#..........D.......#",
	"####################",
	"####################",
]


func _dwarf() -> RotDwarf:
	var room := Room.from_text("\n".join(PackedStringArray(ROWS)))
	arena.add_child(room)
	for c in room.get_children():
		if c is RotDwarf:
			return c
	return null


## Every point names a wind-up of a real sheet and sits on the foe, on every frame.
func test_every_point_sits_on_its_foes_wind_up() -> void:
	check(Enemy.TELL_POINTS.size() >= 20, "most sheet foes have a point (%d)" % Enemy.TELL_POINTS.size())
	for sheet: String in Enemy.TELL_POINTS:
		check(Sheet.exists(sheet), "%s is a sheet" % sheet)
		if not Sheet.exists(sheet):
			continue
		var s := Sheet.get_sheet(sheet)
		var mask: Image = (s.mask as Texture2D).get_image()
		if mask.is_compressed():
			mask.decompress()
		for anim: String in Enemy.TELL_POINTS[sheet]:
			check(Sheet.has_anim(sheet, anim), "%s has the wind-up '%s'" % [sheet, anim])
			if not Sheet.has_anim(sheet, anim):
				continue
			check(Enemy.has_tell_point(sheet, anim), "%s/%s is found" % [sheet, anim])
			var frames_seen := {}
			for f: Variant in s.animations[anim].seq:
				frames_seen[int(f)] = true
			for f: int in frames_seen:
				var p := Enemy.tell_point(sheet, anim, f)
				var cell: Vector2 = s.cell
				check(Rect2(Vector2.ZERO, cell).has_point(p), "%s/%s/%d: the point is in the cell (%s)" % [sheet, anim, f, p])
				var at := Sheet.region(sheet, anim, f).position + p
				var near := false
				for dy in range(-6, 7):
					for dx in range(-6, 7):
						var q := Vector2i(at) + Vector2i(dx, dy)
						if q.x >= 0 and q.y >= 0 and q.x < mask.get_width() and q.y < mask.get_height() and mask.get_pixelv(q).a > 0.5:
							near = true
				check(near, "%s/%s/%d: the point is on the foe, within 6 sheet pixels (%s)" % [sheet, anim, f, p])
	check(not Enemy.has_tell_point("rot_dwarf", "walk"), "a walk has no point")
	check(not Enemy.has_tell_point("no_such_sheet", "windup"), "nor a sheet that is not there")


## The glint grows through the wind-up and is whole before any blow can fall.
func test_the_glint_gathers_before_the_blow() -> void:
	check(is_equal_approx(Enemy.glint_arm(0.0, false), Enemy.GLINT_MIN), "it starts at GLINT_MIN")
	check(is_equal_approx(Enemy.glint_arm(Enemy.GLINT_GATHER, false), Enemy.GLINT_MAX), "and is whole after GLINT_GATHER")
	check(Enemy.GLINT_GATHER <= Enemy.MIN_TELEGRAPH, "whole within the shortest wind-up in the game")
	var last := 0.0
	for i in 12:
		var arm := Enemy.glint_arm(Enemy.GLINT_GATHER * i / 11.0, false)
		check(arm > last, "it grows at every step (%.2f after %.2f)" % [arm, last])
		last = arm
	check(Enemy.glint_arm(0.1, true) > Enemy.glint_arm(0.1, false), "it is longer on a lit beat")
	check(Enemy.GLINT_MIN >= 2.0, "seen from its first frame (%.1f px)" % Enemy.GLINT_MIN)
	check(Enemy.GLINT_MAX + Enemy.GLINT_PULSE >= 7.0 and Enemy.GLINT_MAX + Enemy.GLINT_PULSE <= 12.0,
		"whole, it is a spark on a weapon, not a second flash over the foe")
	var core := Enemy.GLINT_CORE
	check(core.v >= 0.95 and core.s < 0.25, "its core is hot, nearly white (%s)" % core)


## The rim stays near the weapon: its widest square is under half of any foe's cell.
func test_the_rim_never_closes_round_a_whole_foe() -> void:
	check(Enemy.TELL_REACH.size() >= 2, "the rim fades over more than one step")
	var top := 0.0
	for reach: float in Enemy.TELL_REACH:
		check(reach > top, "each square is wider than the last")
		top = reach
	var whole := 1.0 - pow(1.0 - Enemy.TELL_REACH_RIM, Enemy.TELL_REACH.size())
	check(whole >= 0.75, "at the weapon the layers make a nearly solid rim (%.2f)" % whole)
	check(Enemy.TELL_REACH_RIM <= 0.5, "and one layer alone, at its edge, is faint")
	for sheet: String in Enemy.TELL_POINTS:
		if not Sheet.exists(sheet):
			continue
		var s := Sheet.get_sheet(sheet)
		var cell: Vector2 = s.cell
		var side := minf(cell.x, cell.y) / float(s.density)
		var k := Enemy.tell_reach_scale(sheet)
		check(k > 0.0 and k <= 1.0, "%s: the scale is a fraction (%.2f)" % [sheet, k])
		check(top * k * 2.0 < side * 0.5, "%s: the widest square (%.1f px) is under half its cell (%.1f px)" % [sheet, top * k * 2.0, side])


## In a room: the Rot Dwarf's body keeps its colors through the wind-up, and the
## glint sits on his raised axe, above his head, growing.
func test_a_rot_dwarfs_tell_is_a_glint_on_his_axe() -> void:
	var d := _dwarf()
	await frames(2)
	check(d.glint_drawn() == 0.0 and not d.tell_drawn(), "a dwarf on patrol wears no glint and no tell")
	d.set_state("windup")
	var lit := 0
	var dark := 0
	var first := 0.0
	var last := 0.0
	for i in 20:
		await frames(1)
		if d.state != "windup":
			break
		check(d.white_strength() == 0.0, "no tint lies over his body (%.2f)" % d.white_strength())
		check(not d.hit_rim_drawn(), "and no blow's dark rim")
		check(d.glint_drawn() >= Enemy.GLINT_MIN, "the glint is there on every frame (%.2f)" % d.glint_drawn())
		if d.tell_drawn():
			lit += 1
		else:
			dark += 1
			if first == 0.0:
				first = d.glint_drawn()
			last = d.glint_drawn()
		var at := d.glint_at()
		check(at.y < -d.body_size.y, "it sits above his head, on the raised axe (%s)" % at)
		check(absf(at.x) <= d.body_size.x, "over him, not off to one side (%s)" % at)
	check(lit >= 2 and dark >= 2, "the tell still pulses (%d lit, %d between)" % [lit, dark])
	check(last > first, "and the glint has grown between beats (%.2f to %.2f)" % [first, last])

	# It follows his facing.
	d.set_state("windup")
	d.facing = 1
	await frames(1)
	var right := d.glint_at()
	d.facing = -1
	await frames(1)
	var left := d.glint_at()
	check(is_equal_approx(right.x, -left.x) and is_equal_approx(right.y, left.y), "the glint mirrors with him (%s, %s)" % [right, left])

	# A blow in the wind-up is white, with no glint over it.
	d.set_state("windup")
	d.take_hit(1, Vector2(float(d.facing), 0))
	await frames(1)
	check(d.glint_drawn() == 0.0 and not d.tell_drawn(), "struck, the glint gives way to the blow's flash")
	await frames(14)


## A wind-up is a pose (pass 633, bible 12.109): the rear is quick, whole well inside
## the shortest wind-up, and large enough to change the silhouette.
func test_a_wind_up_rears_the_foe() -> void:
	check(Enemy.rear_at(0.0) == 0.0, "upright as the wind-up starts")
	check(is_equal_approx(Enemy.rear_at(Enemy.REAR_TIME), 1.0) and is_equal_approx(Enemy.rear_at(9.0), 1.0), "whole after REAR_TIME, and it stays")
	check(Enemy.REAR_TIME <= Enemy.MIN_TELEGRAPH * 0.5, "whole in the first half of the shortest wind-up")
	check(Enemy.rear_at(Enemy.REAR_TIME * 0.3) >= 0.5, "half of it in the first frames (%.2f)" % Enemy.rear_at(Enemy.REAR_TIME * 0.3))
	var last := -1.0
	for i in 9:
		var k := Enemy.rear_at(Enemy.REAR_TIME * i / 8.0)
		check(k > last, "it only grows (%.2f after %.2f)" % [k, last])
		last = k
	check(Enemy.REAR_LEAN >= 0.1 and Enemy.REAR_LEAN <= 0.3, "a lean that moves a head 3 px or more, short of a fall (%.2f)" % Enemy.REAR_LEAN)
	check(Enemy.REAR_STRETCH >= 0.06 and Enemy.REAR_STRETCH <= 0.15, "a stretch of two pixels or more on a 30 px foe (%.2f)" % Enemy.REAR_STRETCH)

	var d := _dwarf()
	await frames(2)
	check(d.rear_drawn() == 0.0, "a dwarf on patrol stands as he is drawn")
	var rest: Transform2D = d._sheet_transform(Vector2.ZERO)
	for side: int in [1, -1]:
		d.facing = side
		d.set_state("windup")
		await frames(int(Enemy.REAR_TIME * 60.0) + 3)
		check(d.state == "windup" and d.rear_drawn() > 0.95, "reared, facing %d (%.2f)" % [side, d.rear_drawn()])
		var x: Transform2D = d._sheet_transform(Vector2.ZERO)
		var head := x * Vector2(0, -30)
		check(head.x * side <= -3.0, "his head is back from the way he faces (%.1f px)" % head.x)
		check(head.y <= -32.0, "and higher (%.1f)" % head.y)
		check(absf(x.x.x) < absf(rest.x.x), "he is narrower (%.2f)" % x.x.x)
		check(x * Vector2.ZERO == Vector2.ZERO, "his feet have not moved")
		check(d.lean_drawn() == 0.0, "it is not a blow's recoil")
	d.set_state("swing")
	await frames(1)
	check(d.rear_drawn() == 0.0, "he snaps upright as the blow goes")
	d.set_state("windup")
	await frames(6)
	d.take_hit(1, Vector2(float(d.facing), 0))
	await frames(1)
	check(d.rear_drawn() == 0.0 and d.light_drawn() == 0.0, "struck, the rear and the light give way to the blow")
	await frames(14)


## And a light (pass 633, bible 12.109): warm at the weapon, graded, gone by the far
## side of the body, gathering with the glint and never blinking.
func test_the_weapons_light_falls_on_the_body() -> void:
	var whole := Enemy.GLINT_GATHER
	check(Enemy.body_light(0.0, 0.0) == 0.0, "no light as the wind-up starts")
	var top := Enemy.body_light(0.0, whole)
	check(top >= 0.2 and top <= 0.35, "at the weapon it is plain, and under the soft flash (%.2f)" % top)
	check(Enemy.body_light(0.0, whole * 0.5) < top and Enemy.body_light(0.0, whole * 2.0) == top, "it gathers with the glint and holds")
	check(Enemy.LIGHT_REACH.size() >= 6, "it falls off over six steps or more")
	check(Enemy.LIGHT_STEP <= FoeGlow.MAX_STEP, "no step is one the eye picks out (12.108)")
	var last := top
	var wide := 0.0
	for reach: float in Enemy.LIGHT_REACH:
		check(reach > wide, "each square is wider than the last")
		wide = reach
		var here := Enemy.body_light(reach + 0.5, whole)
		check(here < last and last - here <= Enemy.LIGHT_STEP + 0.001, "one step down past %.0f px (%.3f after %.3f)" % [reach, here, last])
		last = here
	check(last == 0.0, "and none past the widest")
	# It is not a tint over a whole figure: a foe as tall as a dwarf keeps its far end.
	for sheet: String in ["rot_dwarf", "iron_dwarf", "shade_knight", "spire_sentinel", "bark_knight"]:
		var s := Sheet.get_sheet(sheet)
		for anim: String in Enemy.TELL_POINTS[sheet]:
			var p := Enemy.tell_point(sheet, anim, 0)
			var far := 0.0
			var mask: Image = (s.mask as Texture2D).get_image()
			if mask.is_compressed():
				mask.decompress()
			var at := Sheet.region(sheet, anim, 0)
			for y in range(0, int(at.size.y), 2):
				for x in range(0, int(at.size.x), 2):
					if mask.get_pixel(int(at.position.x) + x, int(at.position.y) + y).a > 0.5:
						far = maxf(far, maxf(absf(x - p.x), absf(y - p.y)) / float(s.density))
			check(Enemy.body_light(far, whole, Enemy.tell_reach_scale(sheet)) == 0.0,
				"%s/%s: the far end of the body (%.0f px off) keeps its own colors" % [sheet, anim, far])

	var d := _dwarf()
	await frames(2)
	check(d.light_drawn() == 0.0, "a dwarf on patrol wears no light")
	d.set_state("windup")
	var before := 0.0
	var seen := 0
	for i in 24:
		await frames(1)
		if d.state != "windup":
			break
		check(d.light_drawn() >= before, "the light never drops between beats (%.3f after %.3f)" % [d.light_drawn(), before])
		check(d.white_strength() == 0.0, "and it is not a flat tint over him")
		before = d.light_drawn()
		seen += 1
	check(seen >= 20 and is_equal_approx(before, top), "gathered, it is whole (%.2f)" % before)


## A tell is keyed off what stands behind it (pass 674, bible 12.151). The pass 670
## grade read tells "drawn in the background's values": the gold rim and glint over
## the Heartwood gate's tan planks. A near-black keyline runs outside the warm rim and
## the glint sits on a dark backing; the Crystal Dwarf's lane and tips are keyed too.
func test_a_tell_is_keyed_off_the_background() -> void:
	var tint := Enemy.TELL_TINT.get_luminance()
	check(tint - Enemy.TELL_KEY.get_luminance() >= 0.6, "the key is far darker than the tell's gold (%.2f, %.2f)" % [Enemy.TELL_KEY.get_luminance(), tint])
	check(Enemy.TELL_KEY_STEP > 1.0, "the keyline lies outside the warm rim (%.1f px out)" % Enemy.TELL_KEY_STEP)
	check(Enemy.GLINT_KEY >= 2.0, "the glint's backing shows a whole pixel each side (%.1f)" % Enemy.GLINT_KEY)
	check(TellMark.GOLD_WAITING.get_luminance() - TellMark.SEAM_GOLD.get_luminance() >= 0.5, "a mark's seam is dark against its gold, even waiting")

	var d := _dwarf()
	await frames(2)
	check(not d.tell_keyed() and not d.glint_keyed(), "a dwarf on patrol wears no key")
	d.set_state("windup")
	var lit := 0
	for i in 20:
		await frames(1)
		if d.state != "windup":
			break
		check(d.glint_keyed(), "the glint sits on its backing on every frame")
		if d.tell_drawn():
			lit += 1
			check(d.tell_keyed(), "a lit beat's warm rim has its keyline")
		else:
			check(not d.tell_keyed(), "between beats there is no rim to key")
	check(lit >= 2, "the rim was lit on some beats (%d)" % lit)
	d.set_state("windup")
	d.take_hit(1, Vector2(float(d.facing), 0))
	await frames(1)
	check(not d.tell_keyed() and not d.glint_keyed(), "struck, the key gives way to the blow")
	await frames(14)


## What is about to hurt is one gold, in outline, as large as the blow (pass 866, bible 12.291). The pass
## 865 grade read the Crystal Dwarf's tips, 10 px of solid pink, as the Flooded Hall's own crystal.
func test_a_spike_to_come_is_an_empty_gold_line_as_tall_as_the_spike() -> void:
	for at: float in [100.0, 217.0, 480.0]:
		for k: float in [0.0, 0.5, 1.0]:
			var box := Rect2()
			var shape := 0.0
			var gold := 0.0
			var hot := 0.0
			for part: Array in CrystalSpike.outline(at, 0.0, k):
				var r: Rect2 = part[0]
				var c: Color = part[1]
				box = r if box.size == Vector2.ZERO else box.merge(r)
				if c == Color(TellMark.SEAM_GOLD, TellStuff.RISE_SHADE):
					shape += r.get_area()
					continue
				if c == TellMark.SEAM_GOLD:
					continue
				check(c.r > c.g and c.g > c.b + 0.2, "every stroke of it is gold (%s)" % c)
				gold += r.get_area()
				if Color(c, 1.0) == TellMark.gold(k):
					hot = maxf(hot, -r.position.y)
			check_near(-box.position.y, CrystalSpike.HEIGHT, 0.6, "it stands as tall as the spike from the first frame")
			check(box.position.x >= -CrystalSpike.WIDTH * 0.5 - 0.6 and box.end.x <= CrystalSpike.WIDTH * 0.5 + 0.6, "and no wider than it stabs (%s)" % box)
			check(gold > 0.0 and gold < shape * 0.25, "and it is mostly air: what is bright all through is what hurts (%.0f of %.0f px)" % [gold, shape])
			if k == 0.0:
				check(hot == 0.0, "nothing is lit as it begins")
			elif k == 1.0:
				check_near(hot, CrystalSpike.HEIGHT, 0.6, "all of it as it comes")
			else:
				check(hot > CrystalSpike.HEIGHT * 0.3 and hot < CrystalSpike.HEIGHT * 0.8, "and it lights from the floor up (%.1f px)" % hot)


## Pass 873 (bible 12.298): "the spikes' marks are the slowest read". The gold throws light on the dark behind it.
## The light is soft, and the line stays what it was: the halo is drawn first, and never as strong as the gold.
func test_a_spike_to_comes_gold_lights_the_dark_behind_it() -> void:
	for at: float in [100.0, 217.0]:
		var last := -1.0
		for k: float in [0.0, 0.5, 1.0]:
			var box := Rect2()
			var top := 0.0
			var most := 0.0
			for part: Array in CrystalSpike.halo(at, 0.0, k):
				var r: Rect2 = part[0]
				var c: Color = part[1]
				box = r if box.size == Vector2.ZERO else box.merge(r)
				check(Color(c, 1.0) == TellMark.GOLD and c.a <= 0.15, "each step is a faint gold (%s)" % c)
				top = maxf(top, -r.position.y)
			for step: Vector2 in CrystalSpike.HALO:
				most = 1.0 - (1.0 - most) * (1.0 - step.y)
			check(most <= 0.45, "all of them together are under half the gold's strength (%.2f)" % most)
			check(box.size.x >= CrystalSpike.WIDTH * 2.0, "it reaches well past the outline (%s)" % box)
			check(box.end.y <= 0.0, "and never into the floor")
			check(top > last, "and climbs as the time runs out (%.0f px)" % top)
			last = top
	var sp := CrystalSpike.new()
	sp.marked = true
	sp.delay = 60.0
	var cells := sp.cells()
	var light := CrystalSpike.halo(0.0, 0.0, 0.0).size()
	check(cells.size() == light + CrystalSpike.outline(0.0, 0.0, 0.0).size() + CrystalSpike.heave(0.0, 0.0, 0.0, "").size(), "a spike on its way is its halo, its outline and the floor it breaks")
	check(Color(cells[light - 1][1], 1.0) == TellMark.GOLD and cells[light][1] == Color(TellMark.SEAM_GOLD, TellStuff.RISE_SHADE), "the halo under the line")
	sp._t = 60.0 + CrystalSpike.WARN + 0.1
	check(sp.cells().all(func(p: Array) -> bool: return Color(p[1], 1.0) != TellMark.GOLD), "and once it stabs the gold is gone")
	sp.free()


## Pass 882 (bible 12.307): "solid thorns and spikes look already harmful". A spike to come is strokes with air
## between them, pointed the way it will go, and no two of a line are alike. It was a plume of earth (12.299).
func test_a_spike_to_come_is_broken_strokes_that_rise() -> void:
	for i in TellStuff.RISES.size():
		var rise := TellStuff.RISES[i]
		check(rise.z - rise.y < 0.4, "no stroke is most of a spike (%s)" % rise)
		for j in i:
			var other := TellStuff.RISES[j]
			check(absf(other.x - rise.x) * (CrystalSpike.WIDTH - 2.0) * 0.5 > 2.0 or other.z + TellStuff.RISE_SHIFT < rise.y, "air parts strokes %d and %d" % [i, j])
	var shapes := {}
	for at: float in [100.0, 120.0, 140.0, 160.0, 180.0, 200.0]:
		var rows := {}
		for part: Array in CrystalSpike.outline(at, 0.0, 1.0):
			if part[1] == TellMark.GOLD_HOT:
				var r: Rect2 = part[0]
				rows[r.position.y] = rows.get(r.position.y, 0.0) + r.size.x
		for y: float in rows:
			check(rows[y] <= 2.5, "x %d: no row of it is filled (%.1f px at %.1f)" % [at, rows[y], y])
		check(rows[-CrystalSpike.HEIGHT] <= TellStuff.ART, "x %d: and it ends in a point" % at)
		shapes[str(CrystalSpike.outline(at, 0.0, 0.5))] = true
		check(str(CrystalSpike.outline(at, 0.0, 0.5)) == str(CrystalSpike.outline(at, 0.0, 0.5)), "x %d: and it stands still" % at)
	check(shapes.size() >= 5, "six of them are not one stamp (%d shapes)" % shapes.size())


## The avatar lays up to 26 at once, and its fight went over a frame's budget when each was built every frame.
func test_a_spikes_warning_is_built_only_as_its_light_climbs() -> void:
	var sp := CrystalSpike.new()
	sp.marked = true
	sp.delay = 1.0
	arena.add_child(sp)
	sp.set_physics_process(false)
	var built := 0
	var last: Array = []
	for i in 100:
		sp._t = (sp.delay + CrystalSpike.WARN) * i / 101.0
		var now := sp.warning()
		built += 0 if is_same(now, last) else 1
		last = now
	check(built >= 12 and built <= CrystalSpike.WARN_STEPS, "a hundred frames of it are built %d times" % built)
	sp.global_position.x += 40.0
	check(not is_same(sp.warning(), last), "and again when it is set down somewhere else")
	check(CrystalSpike.outline(100.0, 0.0, 1.0).size() < 260, "and it is few enough pieces to lay 26 of (%d parts)" % CrystalSpike.outline(100.0, 0.0, 1.0).size())
	sp.queue_free()


## The floor itself breaks under it, in the floor's own tones, low enough to leave the hero's legs clear.
func test_the_floor_heaves_where_a_blow_comes_up() -> void:
	for zone: String in TellStuff.GROUND:
		var tone := TellStuff.ground_tones(zone)
		check(tone.size() == 3 and tone[0].get_luminance() > tone[1].get_luminance() and tone[1].get_luminance() > tone[2].get_luminance(), "%s has a light, a middle and a dark" % zone)
		for at in [100, 217, 480]:
			var last := 0.0
			for k: float in [0.0, 0.5, 1.0]:
				var slabs := 0.0
				var lit := false
				for part: Array in TellStuff.heave_parts(0.0, 0.0, k, zone, at, 18.0):
					var r: Rect2 = part[0]
					check(absf(r.get_center().x) <= TellStuff.HEAVE_HALF + 1.0 and r.end.y <= 0.01, "it lies at the spike's foot, on the floor (%s)" % r)
					check(-r.position.y <= CrystalSpike.HEIGHT, "no stone flies over the spike's own height")
					slabs = maxf(slabs, -r.position.y) if part[1] == tone[0] else slabs
					lit = lit or Color(part[1], 1.0) == TellMark.gold(k)
				check(slabs > last and slabs <= TellStuff.HEAVE_TALL + 1.5, "%s, k %.1f: the slabs rise, under the knee (%.1f px)" % [zone, k, slabs])
				check(lit, "with the gold under them")
				last = slabs
	check(TellStuff.ground_tones("vorrhallow") != TellStuff.ground_tones("evercrown"), "stone is not flesh")
	# The split along the whole mark is as wide as what comes, to the pixel, and unbroken.
	for w: float in [47.0, 122.0]:
		var to := 30.0
		for part: Array in TellMark.split_parts(30.0, 0.0, w, 0.5):
			if part[1] != TellMark.gold(0.5):
				continue
			check_near(part[0].position.x, to, 0.01, "each stretch starts where the last ended")
			to = part[0].end.x
			check(part[0].position.y >= -4.0 and part[0].end.y <= 0.0, "it lies on the floor")
		check_near(to, 30.0 + w, 0.01, "and it ends where the blow does")
	for who: String in ["enemies/crystal_spike", "enemies/crystal_dwarf", "bosses/thane_vorrund", "bosses/everbloom_heart"]:
		check(FileAccess.get_file_as_string("res://scripts/%s.gd" % who).contains("zone_of(self)"), "%s breaks its own room's floor" % who)


## Pass 867 (bible 12.292): the pass 866 grade saw the gold spikes cross the hero's legs, "like small fence
## posts". A warning stands behind him, and in standing water the rest of it is over the water.
func test_a_spike_to_come_stands_behind_the_hero_wet_or_dry() -> void:
	for wet: bool in [false, true]:
		var w := make_world({}, "vorrhallow/flooded_hall", Vector2(19 * 16 + 8, 28 * 16))
		await frames(3)
		if not wet:
			GameState.set_flag(Tide.DRAIN_FLAG)
		check(w.room.tide != null and w.room.tide.drained() != wet, "the hall is %s" % ("flooded" if wet else "dry"))
		var p := w.player
		var sp := CrystalSpike.new()
		sp.marked = true
		sp.delay = 60.0
		w.room.add_child(sp)
		sp.global_position = p.global_position
		await frames(2)
		var layer: TellLayer = sp.get_children().filter(func(c: Node) -> bool: return c is TellLayer)[0]
		check(layer.z_index < p.z_index and not layer.z_as_relative, "it is drawn behind him (%d)" % layer.z_index)
		check(layer.over.z_index > 1 and layer.over.z_index < Enemy.STRUCK_Z, "and the rest over the water, under a struck foe (%d)" % layer.over.z_index)
		var whole := sp.warning().size()
		check(whole > 0, "its warning is drawn")
		var two := layer.split()
		check(two[0].size() + two[1].size() == whole, "each part of it once")
		var body := p.body_rect()
		for part: Array in two[1]:
			var r: Rect2 = part[0]
			check(not body.intersects(Rect2(r.position + sp.global_position, r.size)), "nothing over the water crosses him (%s)" % r)
		if not wet:
			check(two[1].is_empty(), "with no water, all of it is behind")
		# His cloak and shield reach past his body as he moves or guards.
		var still := TellLayer.figure(p)
		p.velocity.x = 90.0 * p.facing
		var moving := TellLayer.figure(p)
		p.velocity.x = 0.0
		var cloak := (still.position.x - moving.position.x) if p.facing > 0 else (moving.end.x - still.end.x)
		check(moving.encloses(still) and cloak >= 12.0, "the gap follows his cloak out behind him (%.0f px)" % cloak)
		p.is_blocking = true
		check(TellLayer.figure(p) == moving, "and his shield before him")
		p.is_blocking = false
		# Clear of him, in water, all of it is bright.
		sp.global_position.x += 60.0
		whole = sp.warning().size()  # each place has a shape of its own (pass 874)
		two = layer.split()
		check(two[1].size() == (whole if wet else 0), "away from him it is all %s" % ("over the water" if wet else "behind"))
		# As it stabs, the spike is over him and its warning is gone.
		sp._t = sp.delay + CrystalSpike.WARN + CrystalSpike.UP * 0.5
		check(sp.warning().is_empty() and not sp.cells().is_empty() and sp.z_index > p.z_index, "the spike itself comes up in front")
	var src := FileAccess.get_file_as_string("res://scripts/bosses/thane_vorrund.gd")
	check(ThaneVorrund.LANDING_Z < 0 and src.contains("\n\tvar cv := _landing\n"), "the cracked king's spikes stand behind him too")


## Stillglass is what Vorrhallow and the Evercrown are made of, so no mark there wears its colors.
func test_no_mark_in_the_glass_halls_is_the_color_of_glass() -> void:
	for who: String in ["thane_vorrund", "everbloom_avatar", "likeness"]:
		var drawn := 0
		for body in FileAccess.get_file_as_string("res://scripts/bosses/%s.gd" % who).split("\nfunc "):
			if not body.contains("TellMark.ground(") and not body.contains("TellMark.split_parts("):
				continue
			drawn += 1
			check(body.contains("TellMark.gold(k)") or body.contains("TellMark.split_parts("), "%s's line on the ground is the tell's gold (%s)" % [who, body.get_slice("(", 0)])
			check(not body.contains("else CRYSTAL"), "and does not pulse in glass")
		check(drawn > 0, "%s has a mark on the ground" % who)
	check(FileAccess.get_file_as_string("res://docs/design-bible.md").contains("### 12.291"), "the bible has the rule")


## A tell runs up the body to its point (pass 701, bible 12.178): no ring over the foe
## (the pass 700 grade's "UI marker"); a sheen of light runs along the foe's own
## pixels from its chest to the weapon's point over the wind-up's first part, stays
## lit there, sits inside the silhouette either way the foe faces, and goes with the blow.
func test_a_tell_runs_up_the_body_to_its_point() -> void:
	check(Enemy.sheen_at(0.0) == 0.0, "it starts at the chest")
	check(is_equal_approx(Enemy.sheen_at(Enemy.SHEEN_TIME), 1.0) and is_equal_approx(Enemy.sheen_at(9.0), 1.0), "at the point by SHEEN_TIME, and held")
	check(Enemy.SHEEN_TIME <= Enemy.MIN_TELEGRAPH * 0.75, "there well inside the shortest wind-up")
	var last := -1.0
	for i in 9:
		var k := Enemy.sheen_at(Enemy.SHEEN_TIME * i / 8.0)
		check(k > last, "it only runs outward (%.2f after %.2f)" % [k, last])
		last = k
	check(Enemy.SHEEN_ALPHA > Enemy.SHEEN_TAIL and Enemy.SHEEN_ALPHA < 0.8, "brightest at its head, short of a blow's white (%.2f)" % Enemy.SHEEN_ALPHA)
	check(Enemy.REAR_LEAN >= 0.25 and Enemy.REAR_STRETCH >= 0.14, "and the rear is the larger one (%.2f, %.2f)" % [Enemy.REAR_LEAN, Enemy.REAR_STRETCH])
	check(not (Enemy as GDScript).get_script_method_list().any(func(m: Dictionary) -> bool: return m.name == "ring_drawn"), "and no ring is drawn over the foe")

	var d := _dwarf()
	await frames(2)
	check(d.sheen_drawn() < 0.0, "a dwarf on patrol wears no sheen")
	for side: int in [1, -1]:
		d.facing = side
		d.set_state("windup")
		await frames(1)
		var opening := d.sheen_drawn()
		await frames(int(Enemy.SHEEN_TIME * 60.0) + 2)
		check(d.state == "windup", "still winding up")
		var there := d.sheen_drawn()
		check(opening >= 0.0 and opening < 0.5 and is_equal_approx(there, 1.0), "it runs out to the point, facing %d (%.2f to %.2f)" % [side, opening, there])
		# Its run is on the body: from the chest, up to the raised axe.
		var run: PackedVector2Array = d.sheen_path(d._sheet_drawn, "windup", 0)
		var s := Sheet.get_sheet(d._sheet_drawn)
		var cell := Rect2(Vector2.ZERO, s.cell as Vector2)
		check(cell.has_point(run[0]) and cell.has_point(run[1]), "both ends inside the cell (%s)" % run)
		check(run[1].y < run[0].y, "the point above the chest (%s)" % run)
	d.set_state("swing")
	await frames(1)
	check(d.sheen_drawn() < 0.0, "the sheen is gone as the blow goes")
	d.set_state("windup")
	await frames(4)
	d.take_hit(1, Vector2(float(d.facing), 0))
	await frames(1)
	check(d.sheen_drawn() < 0.0, "struck, it gives way to the blow")
	await frames(14)
