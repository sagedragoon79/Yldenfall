extends TestSuite
## The Everbloom's heart is its eye torn loose (pass 877, bible 12.302): the core's own lids and ball, in
## register with what was torn round them, and the Tree's painted roots, which never cover the crystal or
## the edge of its burst.

const PARTS: Array[Texture2D] = [EvilHeart.BODY_ART, EvilHeart.LIGHT_ART, EvilHeart.GRIP_ART, TreeRoot.ART]


## A heart over a floor, held still, with no clock but what the test gives it.
func _heart(state := "float") -> EvilHeart:
	var room := make_room(grid_rows(30, 20))
	var h := EvilHeart.new()
	room.add_child(h)
	h.arena = Rect2(16, 16, 448, 272)
	h.global_position = Vector2(240, 100)
	h.set_physics_process(false)
	h.state = state
	return h


func _shown(tex: Texture2D, i: int, columns: int) -> Image:
	return tex.get_image().get_region(Rect2i(EvilCore.cell(i, columns)))


func test_heart_parts_are_master_palette_pixels() -> void:
	var palette := {}
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://art/palette/master.json"))
	for c: String in data.colors:
		palette[Color(c).to_rgba32()] = true
	for tex in PARTS:
		var img := tex.get_image()
		img.convert(Image.FORMAT_RGBA8)
		var seen := {}
		for v in img.get_data().to_int32_array():
			seen[v] = true
		var stray := 0
		for v: int in seen:
			var c := Color8(v & 255, (v >> 8) & 255, (v >> 16) & 255, (v >> 24) & 255)
			if c.a8 != 0 and not palette.has(c.to_rgba32()):
				stray += 1
		check(stray == 0, "%s holds no blended or off-palette pixel (%d of %d tones)" % [tex.resource_path.get_file(), stray, seen.size()])


## It hangs from nothing: no vessel runs to the picture's edge, as the core's do, and the painted pupil is
## where its beams leave from.
func test_the_heart_is_torn_loose_and_looks_from_its_eye() -> void:
	var h := _heart()
	check((h.global_position + EvilHeart.AT + EvilCore.PUPIL_AT).distance_to(h.eye()) < 1.0, "the pupil lies at the eye")
	var spread := [0, 0]
	for i in EvilCore.FRILL_FRAMES * 2:
		var used := _shown(EvilHeart.BODY_ART, i, 4).get_used_rect()
		check(used.position.x > 0 and used.position.y > 0 and used.end.x < EvilCore.CELL.x, "frame %d is torn off all round (%s)" % [i, used])
		spread[i / EvilCore.FRILL_FRAMES] = maxi(spread[i / EvilCore.FRILL_FRAMES], used.size.x)
	check(spread[1] < spread[0] * 0.85, "and drawn in while a root holds it (%s)" % [spread])
	check(spread[1] / EvilCore.DENSITY > 48.0, "larger than the hero even then")


## What a root holds down has to be read: the crystal it is cut by, and the ring of its burst.
func test_the_roots_leave_the_crystal_and_the_bursts_edge_clear() -> void:
	var h := _heart("bound")
	h.global_position.y = h.floor_y() - EvilHeart.SIZE.y * 0.5
	h.phase = 3
	h.state_time = EvilHeart.HOLD - EvilHeart.BURST_TELL
	check_near(h.art_at().y + EvilHeart.GRIP_FLOOR, h.floor_y() - h.global_position.y, 0.51, "held, the painted floor is the floor")
	var last := 0
	for i in EvilHeart.GROWN:
		var n := 0
		var img := _shown(EvilHeart.GRIP_ART, i, 3)
		for y in EvilCore.CELL.y:
			for x in EvilCore.CELL.x:
				n += int(img.get_pixel(x, y).a > 0.0)
		check(n > last, "the roots have grown by picture %d (%d px)" % [i, n])
		last = n
	var grip := _shown(EvilHeart.GRIP_ART, EvilHeart.GROWN - 1, 3)
	var body := _shown(EvilHeart.BODY_ART, EvilCore.FRILL_FRAMES, 4)
	var wide := _shown(EvilCore.LIDS_ART, EvilCore.Lid.WIDE, 5)
	check(h.lids(h.aim()) == EvilCore.Lid.OPEN, "which shows all it will of it as it is about to burst")
	var crystal := 0
	var over := 0
	var out := 0
	for y in EvilCore.CELL.y:
		for x in EvilCore.CELL.x:
			var inside := Vector2((x - 160) / 72.0, (y - 113) / 62.0).length() < 1.0
			var root := grip.get_pixel(x, y).a > 0.0
			if inside and wide.get_pixel(x, y).a == 0.0:
				crystal += 1
				over += int(root)
			var at := h.art_at() + Vector2(x + 0.5, y + 0.5) / EvilCore.DENSITY
			if at.y < EvilHeart.SIZE.y * 0.5 and at.length() > EvilHeart.BURST_RADIUS - CrystalBlast.POINTS_SHOW and (root or body.get_pixel(x, y).a > 0.0):
				out += 1
	check(crystal > 5000 and over < crystal * 0.02, "the crystal is clear, flung wide (%d of %d px under a root)" % [over, crystal])
	check(out < 40, "and the ring of the burst stands outside all of it (%d px over it)" % out)


## The eye is a tell here too: narrow for a beam and a wave, forced open for the burst, and no blink or
## flinch comes between.
func test_the_hearts_eye_tells_its_blows() -> void:
	var h := _heart("gather")
	for step in EvilCore.BLINK_EVERY:
		h.clock = (step + 0.5) / EvilCore.STEP_FPS
		h._flinch = EvilHeart.FLINCH if step % 2 else 0.0
		h.state = "gather"
		h.state_time = h.tell() * 0.5
		var gathers := h.lids(h.aim())
		h.state = "bound"
		h.phase = 3
		h.state_time = EvilHeart.HOLD - EvilHeart.BURST_TELL + 0.01
		var bursts := h.lids(h.aim())
		h.phase = 1
		if gathers != EvilCore.Lid.HALF or bursts != EvilCore.Lid.OPEN:
			check(false, "narrow as the wave gathers and open as it bursts, step %d (%d, %d)" % [step, gathers, bursts])
			return
	h._flinch = 0.0
	h.state_time = 1.0
	check(h.lids(h.aim()) == EvilCore.Lid.HALF, "a root squeezes it half shut, so the burst is a change")
	h._flinch = EvilHeart.FLINCH
	check(h.lids(h.aim()) == EvilCore.Lid.SHUT, "a cut makes it flinch")
	h._flinch = 0.0
	h.state = "float"
	var b := CoreBeam.new()
	b.direction = Vector2.DOWN
	b.tell = 0.6
	h.get_parent().add_child(b)
	b.set_physics_process(false)
	b._t = 0.3
	check(h.lids(h.aim()) == EvilCore.Lid.HALF, "it narrows on a beam's line")
	b._t = 0.65
	check(h.lids(h.aim()) == EvilCore.Lid.WIDE, "and is flung wide as it burns")


## Its light goes out to the shell before the burst (pass 878, 12.303): the crystal is dark, so the pale edge
## of the hero who is cutting it is read against it, and its cracks are still lit, so it is no dead eye.
func test_the_crystal_goes_dark_before_the_burst() -> void:
	var h := _heart("bound")
	h.phase = 3
	h.state_time = EvilHeart.HOLD - EvilHeart.BURST_TELL - 0.02
	check(h.ball(h.lids(h.aim()), h.aim()) == EvilCore.Ball.REST, "held, it is lit")
	h.state_time += 0.03
	check(h.ball(h.lids(h.aim()), h.aim()) == EvilCore.Ball.BRINK, "and dark from the tell's first frame")
	h.state = "rise"
	h.state_time = 0.0
	check(h.ball(h.lids(h.aim()), h.aim()) == EvilCore.Ball.REST, "the light is back as the shell goes off")
	var of := Vector2i(EvilCore.BALL, EvilCore.BALL)
	var img := EvilCore.BALL_ART.get_image()
	var lit := img.get_region(Rect2i(EvilCore.cell(EvilCore.Ball.REST, 4, of)))
	var dark := img.get_region(Rect2i(EvilCore.cell(EvilCore.Ball.BRINK, 4, of)))
	var was := 0.0
	var now := 0.0
	var cracks := 0
	var n := 0
	for y in range(30, 106):
		for x in range(30, 106):
			n += 1
			was += FoeLight.luma(lit.get_pixel(x, y))
			now += FoeLight.luma(dark.get_pixel(x, y))
			cracks += int(FoeLight.luma(dark.get_pixel(x, y)) > 0.6)
	check(now < was * 0.65, "far darker than at rest (%.2f against %.2f)" % [now / n, was / n])
	check(cracks > n * 0.02 and cracks < n * 0.3, "with its cracks alight (%d of %d px)" % [cracks, n])


## The roots stay on the floor: they spring up once it is down, and it leaves them there.
func test_the_grip_stays_on_the_floor() -> void:
	var h := _heart("bound")
	h.state_time = EvilHeart.DRAG * 0.9
	check(h.gripped() == 0.0, "nothing winds over it in the air")
	h.state_time = EvilHeart.DRAG + EvilHeart.WIND
	check(h.gripped() == 1.0 and EvilHeart.DRAG + EvilHeart.WIND < EvilHeart.HOLD * 0.3, "once down, it is held at once")
	h.state = "rise"
	h.state_time = EvilHeart.LET_GO
	check(h.gripped() == 0.0, "and let go as it tears free")
	var src := FileAccess.get_file_as_string("res://scripts/bosses/everbloom_heart.gd")
	check(src.contains("floor_y() - global_position.y - GRIP_FLOOR"), "on the floor, wherever it is")


## The lashing root comes up out of the floor by as much as it reaches, pixel for pixel, and is long enough.
func test_the_root_slides_out_of_the_floor() -> void:
	for up: float in [0.0, 37.3, 120.0, 226.0]:
		var at := TreeRoot.shown(up)
		check(at[0].size == at[1].size * TreeRoot.DENSITY, "at %.0f px it is drawn at its own grain" % up)
		check(at[1].end.y == 0.0 and at[0].position == Vector2.ZERO, "tip first, and cut off at the floor")
		check_near(at[1].size.y, up, 0.5, "as far as it reaches")


## The dash's ghost stands back from a blast's warning, and comes back with the burst.
func test_no_afterimage_lies_over_a_warning() -> void:
	var room := make_room(grid_rows(30, 12))
	var p := make_player(room, Vector2i(10, 8))
	await frames(2)
	var b := CrystalBlast.make(EvilHeart.BURST_RADIUS, 0.5, 0.3)
	room.add_child(b)
	b.set_physics_process(false)
	b.global_position = p.global_position + Vector2(40, -20)
	var near := Afterimage.new()
	room.add_child(near)
	near.setup(p)
	check(not near.visible, "a ghost inside a shell's warning is not drawn")
	b.global_position.x += 200.0
	check(not near.in_warning(), "away from it, it is")
	b.global_position.x -= 200.0
	b._t = b.tell + 0.01
	check(not near.in_warning(), "nor does a burst hide it")
