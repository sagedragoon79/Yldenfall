extends TestSuite
## Pass 796 (design bible 12.218): the marks on the ground are made of the guardian that
## makes them. The line of light still says how wide the blow is; nothing dressing it
## may say otherwise.

const ALL: Array[int] = [TellStuff.CRYSTAL, TellStuff.MIRROR, TellStuff.FEATHER, TellStuff.SILK, TellStuff.WATER, TellStuff.STONE, TellStuff.SAP]
const NAMES: Array[String] = ["crystal", "mirror", "feather", "silk", "water", "stone", "sap"]


func _box(parts: Array) -> Rect2:
	var out: Rect2 = parts[0][0]
	for part: Array in parts:
		out = out.merge(part[0])
	return out


func test_nothing_on_a_mark_stands_outside_the_blow() -> void:
	var col := Color("e05ad0")
	for stuff in ALL:
		for w: float in [40.0, 56.0, 72.0, 160.0]:
			for k: float in [0.0, 0.3, 1.0]:
				var ends: Array = []
				ends.append_array(TellStuff.end_parts(stuff, 100.0, 200.0, TellStuff.END_TALL, 1.0, col, k))
				ends.append_array(TellStuff.end_parts(stuff, 100.0 + w, 200.0, TellStuff.END_TALL, -1.0, col, k))
				var b := _box(ends)
				check(b.position.x >= 100.0 and b.end.x <= 100.0 + w, "%s: the ends of a %.0f px mark stay inside it (%.1f to %.1f)" % [NAMES[stuff], w, b.position.x - 100.0, b.end.x - 100.0])
				check(b.position.x <= 103.0 and b.end.x >= 97.0 + w, "%s: and stand at its ends" % NAMES[stuff])
				check(b.end.y <= 200.0, "%s: on the ground, not in it" % NAMES[stuff])
				for t: float in [0.0, 0.13, 0.41, 0.77]:
					var strewn := TellStuff.strew_parts(stuff, 100.0, 200.0, w, col, k, t)
					if strewn.is_empty():
						continue
					var s := _box(strewn)
					check(s.position.x >= 100.0 and s.end.x <= 100.0 + w, "%s: what is strewn stays inside a %.0f px mark" % [NAMES[stuff], w])
					check(200.0 - s.position.y <= TellStuff.STREW_TOP + 1.0 and s.end.y <= 200.0, "%s: and low enough to leave the feet clear (%.1f)" % [NAMES[stuff], 200.0 - s.position.y])


func test_every_guardians_mark_has_a_shape_of_its_own() -> void:
	var col := Color("e05ad0")
	var seen := {}
	for stuff in ALL:
		var parts := TellStuff.end_parts(stuff, 0.0, 0.0, TellStuff.END_TALL, 1.0, col, 1.0)
		var key := ""
		for part: Array in parts:
			key += str(part[0])
		check(not seen.has(key), "%s has ends of its own" % NAMES[stuff])
		seen[key] = true
	# Each guardian is made of the stuff it fights with.
	var wears := {
		"thane_vorrund": "CRYSTAL", "everbloom_avatar": "CRYSTAL", "everbloom_heart": "CRYSTAL",
		"likeness": "MIRROR", "skyrend": "FEATHER", "gloamweaver": "SILK", "drowned_warden": "WATER",
		"durgan": "STONE", "foreman": "STONE", "rubble": "STONE", "gnarlmaw": "SAP",
	}
	for who: String in wears:
		var src := FileAccess.get_file_as_string("res://scripts/bosses/%s.gd" % who)
		check(src.contains("TellStuff.%s" % wears[who]), "%s's mark is made of %s" % [who, wears[who]])
		for other: String in ["CRYSTAL", "MIRROR", "FEATHER", "SILK", "WATER", "STONE", "SAP"]:
			check(other == wears[who] or not src.contains("TellStuff.%s" % other), "%s's mark has no %s in it" % [who, other])
		check(not src.contains("TellMark.motes("), "%s sends no dotted crosses" % who)
	var bible := FileAccess.get_file_as_string("res://docs/design-bible.md")
	check(bible.contains("### 12.218"), "the bible has the rule")


func test_a_mark_grows_as_the_blow_nears() -> void:
	var col := Color("e05ad0")
	for stuff: int in [TellStuff.CRYSTAL, TellStuff.FEATHER, TellStuff.WATER, TellStuff.SAP]:
		var first := _box(TellStuff.end_parts(stuff, 0.0, 0.0, TellStuff.END_TALL, 1.0, col, 0.0)).size.y
		var last := _box(TellStuff.end_parts(stuff, 0.0, 0.0, TellStuff.END_TALL, 1.0, col, 1.0)).size.y
		check(first >= last * 0.4 and first >= 2.0, "%s can be seen from the tell's first frame (%.1f of %.1f px)" % [NAMES[stuff], first, last])
		check(last > first * 1.5, "%s comes up out of the ground through the tell" % NAMES[stuff])
	check(TellStuff.grown(TellStuff.GROWN_AT) == 1.0, "and stands whole before the blow lands")
	# In flight: small where it leaves the guardian, full size where it arrives.
	for stuff: int in [TellStuff.CRYSTAL, TellStuff.FEATHER, TellStuff.SAP, TellStuff.WATER]:
		var small := TellStuff.art_size(TellStuff.flown(stuff, false))
		var full := TellStuff.art_size(TellStuff.flown(stuff, true))
		check(full.x * full.y > small.x * small.y * 1.5, "%s grows on its way" % NAMES[stuff])
	# The pound still says how high the fists reach, and a rock's stones are the smaller.
	var pound := _box(TellStuff.end_parts(TellStuff.STONE, 0.0, 0.0, Foreman.POUND_REACH.y, 1.0, col, 0.0))
	check(absf(pound.size.y - Foreman.POUND_REACH.y) <= 2.0, "the pound's stones fly as high as the fists reach (%.1f of %.0f)" % [pound.size.y, Foreman.POUND_REACH.y])
	var rock := _box(TellStuff.end_parts(TellStuff.STONE, 0.0, 0.0, Rubble.MARK_POST, 1.0, col, 0.0))
	check(rock.end.x <= Rubble.RADIUS and rock.position.x >= 0.0, "a falling rock's stones keep to their half of its mark (%.1f)" % rock.end.x)


func test_every_painted_piece_is_whole() -> void:
	var pieces: Array = [TellStuff.FEATHER_BIG, TellStuff.FEATHER_SMALL, TellStuff.FEATHER_STOOD, TellStuff.MIRROR_BIG, TellStuff.MIRROR_SMALL, TellStuff.WAVE_BIG, TellStuff.WAVE_SMALL, TellStuff.SPLASH, TellStuff.DRIP_BIG, TellStuff.DRIP_SMALL, TellStuff.BLOB, TellStuff.BUBBLE, TellStuff.CHIP_BIG, TellStuff.CHIP_MID, TellStuff.CHIP_SMALL]
	for p in pieces.size():
		var art: Array[String] = pieces[p]
		var tones := {}
		for row in art:
			check(row.length() == art[0].length(), "piece %d is a full rectangle" % p)
			for ch in row:
				check(ch in ".#-o+", "piece %d uses only the four tones" % p)
				tones[ch] = true
		check(tones.has("#") and tones.has("o"), "piece %d has a contour and a light" % p)
