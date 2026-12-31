extends TestSuite
## The hit frame reads (pass 592, bible 6.7). The pass 590 grade scored combat
## readability 4.5: "the spark is small, and the struck foe shows no flash or
## knockback pose". Every spark now lays a long tapered streak across the foe, the
## cut itself, and a foe drawn from a sheet leans away from the blow through its
## hitstun, easing upright as it ends.

const ROWS := [
	"####################",
	"#..................#",
	"#..................#",
	"#..................#",
	"#..........H.......#",
	"#..................#",
	"#..................#",
	"#..................#",
	"####################",
	"####################",
]


func _hornet() -> Hornet:
	var room := Room.from_text("\n".join(PackedStringArray(ROWS)))
	arena.add_child(room)
	for c in room.get_children():
		if c is Hornet:
			return c
	return null


func test_a_spark_lays_a_streak_across_the_foe() -> void:
	var s := HitSpark.spawn(arena, Vector2(100, 100), Vector2.RIGHT)
	await frames(1)
	check(s.streak() == 1.0 and s.streak_drawn == 1.0, "the streak is drawn at full the moment the blade bites")
	var a := s.streak_axis()
	check(a.x > 0.3 and a.y < -0.3, "a level cut to the right lays it on a rising diagonal (%s)" % a)
	check(HitSpark.STREAK_LEN >= 36.0, "it is longer than a foe is wide (%s px)" % HitSpark.STREAK_LEN)
	check(s.streak_center().x > 0.0, "its middle lies on past the spark, over the foe")
	await frames(int(ceil(HitSpark.STREAK_LIFE * HitSpark.STREAK_HOLD * 60.0)) - 2)
	check(s.streak() == 1.0, "it holds at full for the first part of its life")
	await frames(int(ceil(HitSpark.STREAK_LIFE * 60.0)) + 1)
	check(s.streak() == 0.0 and s.streak_drawn == 0.0, "and is gone by %s s" % HitSpark.STREAK_LIFE)

	var l := HitSpark.spawn(arena, Vector2(100, 100), Vector2.LEFT)
	await frames(1)
	check(l.streak_axis().x < -0.3 and l.streak_axis().y < -0.3, "a cut to the left mirrors it")
	check(l.streak_center().x < 0.0, "with its middle on the left")

	var heavy := HitSpark.spawn(arena, Vector2(100, 100), Vector2.RIGHT, 1.6)
	await frames(1)
	check(heavy.streak_center().length() > s.streak_center().length(), "the heavy finisher's streak is bigger")

	# Both looks lay it: the code rays as well as the sheet.
	HitSpark.trial = "code"
	var c := HitSpark.spawn(arena, Vector2(100, 100), Vector2.RIGHT)
	await frames(1)
	check(c.streak_drawn == 1.0, "the code look draws it too")
	HitSpark.trial = ""


## Pass 820 (bible 12.239): the burst stood round the contact, and five grades running read
## it as a small orange star. It is a fan now, thrown the way of the blow from behind the foe.
func test_a_spark_throws_a_fan_the_way_of_the_blow() -> void:
	var s := HitSpark.spawn(arena, Vector2(100, 100), Vector2.RIGHT)
	await frames(1)
	var rays := s.burst_rays()
	check(s.burst() == 1.0 and s.burst_drawn == 1.0, "the burst is drawn at full the moment the blade bites")
	check(rays.size() == HitSpark.BURST_RAYS and rays.size() <= 3, "it throws %d spikes, not a crown of them (12.269)" % rays.size())
	var reach := 0.0
	var inner := INF
	var angles: Array[float] = []
	for r: Array in rays:
		reach = maxf(reach, (r[1] as Vector2).length())
		inner = minf(inner, (r[0] as Vector2).length())
		angles.append((r[1] as Vector2).angle())
	check(reach >= 50.0, "it reaches %.0f px out, past a 40 px foe" % reach)
	check(inner >= 9.0, "and leaves the contact point open (%.0f px)" % inner)
	check(angles.all(func(a: float) -> bool: return cos(a) > 0.0), "every spike goes the way of the blow (%s)" % [angles])
	check(not s.streak_layer.z_as_relative and s.streak_layer.z_index < 0, "from behind the foe, so it covers no part of it")
	check(HitSpark.BURST_CORE.v > 0.9 and HitSpark.BURST_CORE.s > 0.6, "in a full amber: the struck foe alone is white (12.261)")
	var left := HitSpark.spawn(arena, Vector2(100, 100), Vector2.LEFT)
	await frames(1)
	check(left.burst_rays().all(func(r: Array) -> bool: return (r[1] as Vector2).x < (r[0] as Vector2).x), "a cut to the left throws it left")
	var lengths := rays.map(func(r: Array) -> float: return ((r[1] as Vector2) - (r[0] as Vector2)).length())
	check(lengths.max() > lengths.min() * 1.8, "one is the large spark, the others small beside it")
	check(lengths[1] == lengths.max() and absf((rays[1][1] as Vector2).angle()) < 0.05, "and the large one goes straight along the blow")
	check(reach >= 80.0, "far enough past a foe's body to be seen whole (%.0f px)" % reach)
	var heavy := HitSpark.spawn(arena, Vector2(100, 100), Vector2.RIGHT, 1.6)
	await frames(1)
	var hr: Array = heavy.burst_rays()
	var heavy_reach: float = hr.map(func(r: Array) -> float: return (r[1] as Vector2).length()).max()
	check(heavy_reach > reach * 1.4, "the heavy finisher's burst is bigger (%.0f px)" % heavy_reach)
	check(s.burst() == 1.0, "it holds at full for the first half of its life")
	await frames(int(ceil(HitSpark.BURST_LIFE * 60.0)) + 1)
	check(s.burst() == 0.0 and s.burst_drawn == 0.0 and s.burst_rays().is_empty(), "and is gone by %s s" % HitSpark.BURST_LIFE)
	HitSpark.trial = "code"
	var c := HitSpark.spawn(arena, Vector2(100, 100), Vector2.RIGHT)
	await frames(1)
	check(c.burst_drawn == 1.0, "the code look draws it too")
	HitSpark.trial = ""


func test_a_struck_foe_leans_away_from_the_blow() -> void:
	var h := _hornet()
	await frames(2)
	check(h.lean_drawn() == 0.0, "a hornet at rest is drawn upright")
	h.take_hit(1, Vector2(1, 0))
	await frames(1)
	check(h.recoil() > 0.8, "the frame after a blow it is deep in its recoil (%s)" % h.recoil())
	check(h.lean_drawn() > 0.4, "and drawn leaning right, the way the blow pushed it (%s)" % h.lean_drawn())
	var first := h.lean_drawn()
	await frames(5)
	check(h.lean_drawn() > 0.0 and h.lean_drawn() < first, "it eases back as the hitstun runs (%s)" % h.lean_drawn())
	await frames(int(ceil(Enemy.HITSTUN * 60.0)) + 2)
	check(h.lean_drawn() == 0.0, "and stands upright again when the hitstun is over")

	h.take_hit(1, Vector2(-1, 0))
	await frames(1)
	check(h.lean_drawn() < -0.4, "a blow from the right throws it leaning left (%s)" % h.lean_drawn())
	await frames(int(ceil(Enemy.HITSTUN * 60.0)) + 2)

	# A blow its guard turns, or no blow at all, leaves it upright.
	h.stagger()
	await frames(2)
	check(h.lean_drawn() == 0.0, "a stagger with no blow behind it does not lean")


## Pass 848 (bible 12.271): the grades read the spark as "a spear or a beak". It is torn now,
## with barbs, a hot heart and pieces broken off, and the blade's bite throws a small flare.
func test_the_spark_is_torn_and_the_bite_flares() -> void:
	var s := HitSpark.spawn(arena, Vector2(100, 100), Vector2.RIGHT)
	await frames(1)
	var ray: Array = s.burst_rays()[1]
	var half := float(ray[2]) * 0.5
	var shape := HitSpark.torn(ray[0], ray[1], half, 0.0)
	check(shape.size() >= 13, "its outline is broken (%d corners), where a wedge has three" % shape.size())
	check(not Geometry2D.triangulate_polygon(shape).is_empty(), "and it fills")
	for edge: Array in [HitSpark.TORN_UPPER, HitSpark.TORN_LOWER]:
		var barbs := 0
		for i in range(1, edge.size()):
			check(float(edge[i][0]) > float(edge[i - 1][0]), "an edge never doubles back")
			if float(edge[i][1]) < float(edge[i - 1][1]) - 0.25:
				barbs += 1
		check(barbs >= 3, "%d barbs down an edge" % barbs)
	# Whole all the way down to a thread, whichever way it is thrown.
	var broken := 0
	for turn in 12:
		var v := Vector2.from_angle(TAU * turn / 12.0)
		for w: float in [0.6, 1.0, 3.0, 7.5, 12.0]:
			if Geometry2D.triangulate_polygon(HitSpark.torn(v * 14.0, v * 72.0, w, 0.0)).is_empty():
				broken += 1
	check(broken == 0, "it fills at every width and turn (%d did not)" % broken)
	check(HitSpark.TORN_UPPER != HitSpark.TORN_LOWER, "no two alike across it")
	var past := false
	for bit: PackedVector2Array in HitSpark.scraps(ray[0], ray[1], half, 0.0):
		past = past or bit[2].x > (ray[1] as Vector2).x
	check(past, "a piece has broken off past its tip")
	check(HitSpark.BURST_HOT.s > 0.4 and HitSpark.BURST_HOT.r > HitSpark.BURST_HOT.b + 0.3, "its heart is hot yellow, not the foe's white")
	var flare := s.flare_rays()
	check(flare.size() == HitSpark.FLARE.size(), "the bite throws %d points" % flare.size())
	for r: Array in flare:
		var v := (r[1] as Vector2) - (r[0] as Vector2)
		check(absf(v.y) > absf(v.x) * 2.0, "they stand across the blow (%s)" % v)
		check((r[0] as Vector2).x > 0.0 and v.length() < (ray[1] as Vector2).length() * 0.5, "short, and from the foe's edge, not the hero's side")
	var left := HitSpark.spawn(arena, Vector2(100, 100), Vector2.LEFT)
	await frames(1)
	check((left.flare_rays()[0][1] as Vector2).y < 0.0 and (left.flare_rays()[0][0] as Vector2).x < 0.0, "a cut to the left mirrors it: the tall one still stands up")
	await frames(int(ceil(HitSpark.BURST_LIFE * 60.0)) + 1)
	check(s.flare_rays().is_empty(), "and it goes with the burst")


## Pass 848 (bible 12.271): a lean hardly showed on a foe wider than it is tall. The blow tips
## it over its far foot, which keeps its place while the near side leaves the floor.
func test_a_blow_tips_a_foe_over_its_far_foot() -> void:
	var h := _hornet()
	await frames(2)
	var half := h.body_size.x * 0.5
	check(h.recoil_tip() == 0.0, "at rest it stands level")
	for side: float in [1.0, -1.0]:
		h.take_hit(1, Vector2(side, 0))
		check(signf(h.recoil_tip()) == side and absf(h.recoil_tip()) > 0.25, "struck, it tips the way of the blow (%.2f)" % h.recoil_tip())
		var t := h._sheet_transform(Vector2.ZERO)
		# The sheet's own x is mirrored by the facing.
		var far := t * Vector2(side * half * h.facing, 0.0)
		var near := t * Vector2(-side * half * h.facing, 0.0)
		check(absf(far.y) < 1.0 and absf(far.x - side * half) < 2.0, "its far foot keeps its place (%s)" % far)
		check(near.y < -half * 0.4, "and its near side is off the floor (%s)" % near)
		check((h._sheet_transform(Vector2(3, 2)).origin - t.origin).is_equal_approx(Vector2(3, 2)), "an offset still slides it whole")
		await frames(int(ceil(Enemy.HITSTUN * 60.0)) + 2)
		check(h.recoil_tip() == 0.0, "it is level again when the hitstun is over")


## Pass 657 (bible 12.133): the pass 655 grade found the burst covered a small foe.
## A small foe's burst reaches less far, in proportion, and a full-sized one's is the same.
func test_a_small_foes_burst_leaves_it_in_sight() -> void:
	var full := HitSpark.spawn(arena, Vector2(100, 100), Vector2.RIGHT, 1.0, 40.0)
	var none := HitSpark.spawn(arena, Vector2(100, 100), Vector2.RIGHT)
	var grub := HitSpark.spawn(arena, Vector2(100, 100), Vector2.RIGHT, 1.0, 10.0)
	var mid := HitSpark.spawn(arena, Vector2(100, 100), Vector2.RIGHT, 1.0, 25.0)
	await frames(1)
	var reach := func(s: HitSpark) -> float:
		return s.burst_rays().map(func(r: Array) -> float: return (r[1] as Vector2).length()).max()
	var inner := func(s: HitSpark) -> float:
		return s.burst_rays().map(func(r: Array) -> float: return (r[0] as Vector2).length()).min()
	check(reach.call(full) == reach.call(none), "a foe 40 px tall gets the full burst (%.0f px)" % reach.call(full))
	check(reach.call(grub) <= reach.call(full) * 0.72, "a 10 px grub's reaches %.0f px, not %.0f" % [reach.call(grub), reach.call(full)])
	check(reach.call(grub) < reach.call(mid) and reach.call(mid) < reach.call(full), "and a foe between gets a burst between (%.0f px)" % reach.call(mid))
	check(reach.call(grub) >= HitSpark.BURST_REACH * HitSpark.BURST_FIT_MIN - 1.0, "but never so small it is lost (%.0f px)" % reach.call(grub))
	check(inner.call(grub) >= 9.0, "the contact stays open for a small foe (%.0f px)" % inner.call(grub))
	for r: Array in grub.burst_rays():
		check(((r[1] as Vector2) - (r[0] as Vector2)).length() >= 3.0, "every spike still has length")
	var h := _hornet()
	await frames(2)
	check(is_equal_approx(Player._half_extent(h, Vector2.DOWN) * 2.0, h.body_size.y), "a blow measures the foe it lands on by its box (%s)" % h.body_size.y)


## Pass 854 (bible 12.279): amber showed between a struck foe's legs and broke up its shape. The
## burst starts past the foe, however deep it is, and no point of the flare leans back.
func test_the_burst_starts_past_the_foe() -> void:
	for blow: Vector2 in [Vector2.RIGHT, Vector2.LEFT]:
		for deep: float in [20.0, 48.0, 90.0]:
			var s := HitSpark.spawn(arena, Vector2(100, 100), blow, 1.0, 40.0, deep)
			await frames(1)
			for r: Array in s.burst_rays():
				var on := (r[0] as Vector2).dot(blow)
				check(on >= deep * 0.85, "a spike starts %.0f px on, through a foe %.0f deep" % [on, deep])
				check(((r[1] as Vector2) - (r[0] as Vector2)).length() >= 20.0, "at its full length")
			for r: Array in s.flare_rays():
				check(((r[1] as Vector2) - (r[0] as Vector2)).dot(blow) > 0.0, "the flare leans on with the blow")
			s.queue_free()


## Pass 838 (bible 12.261): the blow lit the room behind it (12.172), and the pale foe stood
## on a pale disc. For the burst's life it darkens the room instead: stepped discs of
## near-black under every actor, so the hero and the foe stay drawn whole over them.
func test_a_blow_hushes_the_room_behind_it() -> void:
	var s := HitSpark.spawn(arena, Vector2(100, 100), Vector2.RIGHT)
	await frames(1)
	var bands := s.hush_bands()
	check(s.hush_drawn == 1.0, "the hush is drawn at full the moment the blade bites")
	check(bands.size() == HitSpark.HUSH_BANDS and bands.size() >= 3, "in %d stepped bands" % bands.size())
	var widest: float = bands[0][0]
	check(widest >= 40.0, "it reaches %.0f px, past the burst's %.0f" % [widest, HitSpark.BURST_REACH])
	var radii := bands.map(func(b: Array) -> float: return b[0])
	var stepped := true
	for i in range(1, radii.size()):
		stepped = stepped and radii[i] < radii[i - 1] - 5.0 and radii[i] == roundf(radii[i])
	check(stepped, "each band a whole-pixel step inside the last (%s)" % [radii])
	var heart := 0.0
	for b: Array in bands:
		heart += (b[1] as Color).a
	var rim: float = (bands[0][1] as Color).a
	check(heart >= 0.45 and heart <= 0.7, "the heart darkens the room (%.2f) without blanking it" % heart)
	check(HitSpark.HUSH.v < 0.1, "in near-black")
	check(rim > 0.01 and rim < heart * 0.25, "and fades out to the rim (%.2f), with no hard edge" % rim)
	check(not s.streak_layer.z_as_relative and s.streak_layer.z_index < 0, "drawn under the actors (z %d)" % s.streak_layer.z_index)
	check(s.hush_center().x > 0.0 and s.hush_center().x < s.streak_center().x + 0.5, "between the contact and the cut, over the foe's near side")
	var heavy := HitSpark.spawn(arena, Vector2(100, 100), Vector2.RIGHT, 1.6)
	await frames(1)
	check(float(heavy.hush_bands()[0][0]) > widest * 1.4, "the heavy finisher's hush is bigger")
	await frames(int(ceil(HitSpark.BURST_LIFE * 60.0)) + 1)
	check(s.hush_bands().is_empty() and s.hush_drawn == 0.0, "and it is gone with the burst, by %s s" % HitSpark.BURST_LIFE)
	HitSpark.trial = "code"
	var c := HitSpark.spawn(arena, Vector2(100, 100), Vector2.RIGHT)
	await frames(1)
	check(c.hush_drawn == 1.0, "the code look draws it too")
	HitSpark.trial = ""


## Pass 599 (bible 6.7): the pass 595 grade read the slash and spark as covering
## the struck foe. The streak now runs behind the actors and comes out past the
## body, and a foe in its hit flash draws above the swing's smear.
func test_the_cut_runs_behind_the_struck_foe() -> void:
	var s := HitSpark.spawn(arena, Vector2(100, 100), Vector2.RIGHT)
	await frames(1)
	check(not s.streak_layer.z_as_relative and s.streak_layer.z_index < 0, "the streak draws on its own layer, under the actors (z %d)" % s.streak_layer.z_index)
	check(s.streak_drawn == 1.0, "and is drawn there at full")
	check(s.z_index < Enemy.STRUCK_Z and s.z_index >= SlashFx.Z, "the spark's spray too: nothing crosses a struck foe (z %d, 12.269)" % s.z_index)
	check(HitChips.Z < Enemy.STRUCK_Z, "nor do the chips off it")
	for c: Color in [HitSpark.STREAK, HitSpark.STREAK_GLOW]:
		check(c.b > c.r + 0.3 and c.s > 0.4, "the cut is blue: white is the struck foe's alone (%s)" % c)
	var tip := s.streak_center() + s.streak_axis() * HitSpark.STREAK_LEN * 0.5
	check(tip.x >= 30.0 and tip.y <= -18.0, "its far tip comes out past a foe's body, up and on (%s)" % tip)
	check(SlashFx.Z < Enemy.STRUCK_Z, "the swing's smear draws under a struck foe")

	var h := _hornet()
	await frames(2)
	var rest := h.z_index
	check(not h.drawn_struck() and rest < SlashFx.Z, "a hornet at rest draws under the smear (z %d)" % rest)
	h.take_hit(1, Vector2(1, 0))
	await frames(1)
	check(h.drawn_struck() and h.z_index == Enemy.STRUCK_Z, "struck, it draws above the smear (z %d)" % h.z_index)
	await frames(int(ceil(Enemy.STRUCK_TIME * 60.0)) + 2)
	check(not h.drawn_struck() and h.z_index == rest, "and goes back to its own z when the blow has played (z %d)" % h.z_index)

	# A foe with a z of its own gets it back.
	h.z_index = 1
	h.take_hit(1, Vector2(-1, 0))
	await frames(1)
	check(h.z_index == Enemy.STRUCK_Z, "a raised foe is raised again when struck")
	await frames(int(ceil(Enemy.STRUCK_TIME * 60.0)) + 2)
	check(h.z_index == 1, "and comes back to its own z of 1 (%d)" % h.z_index)

	# A tell is not a blow: winding up never raises a foe.
	h.set_state("windup")
	await frames(3)
	check(not h.drawn_struck() and h.z_index == 1, "a tell leaves it where it was")


## Pass 686 (bible 12.163): the pass 685 grade read the Spires hit frame as the hero,
## the spark, the beetle and the 2 piled in one 80 px spot. A foe's damage number is
## held through the impact (hidden for its first WAIT, the burst's length) and stands
## on the foe's head, a little past it along the blow, not over its middle.
func test_a_number_waits_out_the_impact_over_the_foes_head() -> void:
	Settings.damage_numbers = true
	var h := _hornet()
	h.set_physics_process(false)
	h.max_hp = 99
	h.hp = 99
	await frames(2)
	h.take_hit(1, Vector2.RIGHT)
	var nums: Array = h.get_parent().get_children().filter(func(c: Node) -> bool: return c is DamageNumber)
	check(nums.size() == 1, "a blow that lands shows one number (%d)" % nums.size())
	if nums.size() != 1:
		Settings.damage_numbers = false
		return
	var n: DamageNumber = nums[0]
	check(not n.shown(), "it is hidden the moment the blade bites")
	check(is_equal_approx(DamageNumber.WAIT, HitSpark.BURST_LIFE), "for as long as the burst lasts (%.2f s)" % DamageNumber.WAIT)
	check(n.global_position.y <= h.box_top() - 4.0, "its baseline stands over the foe's head, clear of its box (%.1f over %.1f)" % [n.global_position.y, h.box_top()])
	check(n.global_position.x >= h.center().x + 6.0, "past the foe's middle along a rightward blow (%.1f against %.1f)" % [n.global_position.x, h.center().x])
	await frames(int(ceil(DamageNumber.WAIT * 60.0)) + 2)
	check(n.shown(), "it shows once the burst has gone")
	check(n.offset().y < 0.0, "and rises from there")
	h.take_hit(1, Vector2.LEFT)
	nums = h.get_parent().get_children().filter(func(c: Node) -> bool: return c is DamageNumber)
	check(nums.size() == 2 and nums[1].global_position.x <= h.center().x - 6.0, "a leftward blow's number stands past the foe to the left")
	Settings.damage_numbers = false


## Pass 687 (bible 12.164): the pass 685 grade read the canopy bridge's hit frame as the
## red hero inside the mantis under a loud 24. The hero's own loss stood 44 px over his
## feet, in his hair, over the middle of the blow. It now stands over his drawn head,
## past him along the knock, away from what struck him; a tick from no side, over his head.
func test_the_heros_loss_stands_over_his_head_away_from_the_blow() -> void:
	Settings.damage_numbers = true
	var rows := grid_rows(30, 14)
	put_tiles(rows, 0, 12, "#", 30, 2)
	put_tiles(rows, 14, 11, "P")
	var w := make_world({"test/a": room_text(["name: A", "zone: test"], rows)})
	var p := w.player
	await frames(3)
	check(p.head_top() <= p.global_position.y - 46.0, "his drawn head tops out over his box (%.1f px over his feet)" % (p.global_position.y - p.head_top()))
	# Struck from the left: the knock drives him right.
	p.take_damage(4, false, 1)
	var nums: Array = w.room.get_children().filter(func(c: Node) -> bool: return c is DamageNumber and c.kind == "hurt")
	check(nums.size() == 1, "a hit shows one number (%d)" % nums.size())
	if nums.size() == 1:
		var n: DamageNumber = nums[0]
		check(n.global_position.y <= p.head_top() - 4.0, "its baseline stands over his head, clear of his hair (%.1f over %.1f)" % [n.global_position.y, p.head_top()])
		check(n.global_position.x >= p.global_position.x + 6.0, "past him along the knock, away from the foe (%.1f against %.1f)" % [n.global_position.x, p.global_position.x])
		check(not n.shown(), "and it waits out the impact like a foe's")
	await frames(2)
	p._invuln_timer = 0.0
	var x0 := p.global_position.x
	p.take_damage(4, false, -1)
	nums = w.room.get_children().filter(func(c: Node) -> bool: return c is DamageNumber and c.kind == "hurt")
	check(nums.size() == 2 and nums[1].global_position.x <= x0 - 6.0, "struck from the right, it stands past him to the left")
	await frames(2)
	p._invuln_timer = 0.0
	var x1 := p.global_position.x
	p.take_damage(4)
	nums = w.room.get_children().filter(func(c: Node) -> bool: return c is DamageNumber and c.kind == "hurt")
	check(nums.size() == 3 and absf(nums[2].global_position.x - x1) < 0.5 and nums[2].global_position.y <= p.head_top() - 4.0, "a blow from no side stands over the middle of his head")
	Settings.damage_numbers = false


## Pass 702 (bible 12.179): the pass 700 grade read the Spires hit frame as a tangle of
## hero, arc, burst and beetle in orange and gold, and the canopy bridge's damage number
## as chunky. The cut is drawn in the cold light of steel, the burst is smaller, and a
## number is drawn in the half pixels every sprite is drawn in, with a thin outline.
func test_the_cut_reads_apart_from_the_burst_and_the_number_is_fine() -> void:
	var slash := SlashFx.new()
	arena.add_child(slash)
	slash.setup("side", 1)
	var tint := SlashFx.COLOR
	if SlashFx.uses_sheet():
		# The sheet's own commonest tone past its white edge and its dark line.
		var img := (HitSpark.load_sheet(SlashFx.SHEET).frames[1] as Texture2D).get_image()
		var seen := {}
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				if c.a > 0.0 and c.v > 0.3 and c.s > 0.1:
					seen[c] = seen.get(c, 0) + 1
		for c: Color in seen:
			if seen[c] == seen.values().max():
				tint = c
	check(tint.b > tint.r + 0.1 and tint.b > tint.g, "the cut is a cool steel, not the burst's cream and gold (%s)" % tint.to_html(false))
	check(SlashFx.HEAVY.b > SlashFx.HEAVY.r and SlashFx.EDGE.b >= SlashFx.EDGE.r, "and so are its edge and the heavy cut")
	var spark := HitSpark.spawn(arena, Vector2(100, 100), Vector2.RIGHT)
	await frames(1)
	var reach: float = spark.burst_rays().map(func(r: Array) -> float: return (r[1] as Vector2).length()).max()
	check(reach >= 50.0, "the burst flies on past the foe (%.0f px; 12.239)" % reach)
	var was := Settings.damage_numbers
	Settings.damage_numbers = true
	var n := DamageNumber.spawn(arena, Vector2(100, 60), 14, "heavy")
	var cut := DamageNumber.spawn(arena, Vector2(140, 60), 6, "hit")
	Settings.damage_numbers = was
	await frames(1)
	check(is_equal_approx(n.scale.x, 1.0 / GameCamera.DETAIL), "a number is drawn in half pixels (scale %.2f)" % n.scale.x)
	var glyph := func(d: DamageNumber) -> float:
		return 7.0 * PixelFont.scale_for(d.draw_size()) * d.scale.y
	check(glyph.call(n) <= 14.0, "a heavy blow's glyph is %.1f world px tall, not 21" % glyph.call(n))
	check(glyph.call(cut) >= 10.0 and glyph.call(cut) < glyph.call(n), "a cut's is %.1f, still readable and smaller" % glyph.call(cut))
	check(DamageNumber.OUTLINE_PX * n.scale.x <= 1.0, "its outline is one world pixel, not a font texel")
	n.queue_free()
	cut.queue_free()
	slash.queue_free()

