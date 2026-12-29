extends TestSuite
## The townspeople's sheets (design bible 12.212): drawn at the hero's pixel density by
## tools/art/people_paint.py, each person a figure of their own, standing on the ground.

const GARBS := ["gown", "robe", "tunic", "coat"]
const OVERS := ["apron", "shawl", "cloak", "plate", "satchel"]
const POSES := ["rest", "hip", "clasp", "hold"]
const STYLES := ["short", "long", "bun", "braid", "bald"]


func _frame(npc_id: String, i: int) -> Image:
	var s := Sheet.get_sheet("npc_" + npc_id)
	return (s.tex as Texture2D).get_image().get_region(Rect2i(Sheet.region("npc_" + npc_id, "idle", i)))


## Pixels that differ between two frames, as the box that holds them.
func _changed(a: Image, b: Image) -> Rect2i:
	var box := Rect2i()
	for y in a.get_height():
		for x in a.get_width():
			if a.get_pixel(x, y) != b.get_pixel(x, y):
				box = Rect2i(x, y, 1, 1) if box.size == Vector2i.ZERO else box.merge(Rect2i(x, y, 1, 1))
	return box


func test_townspeople_are_drawn_as_finely_as_the_hero() -> void:
	var hero: float = Sheet.get_sheet("player").density
	var bad: Array[String] = []
	for id: String in GameData.table("npcs"):
		var look: Dictionary = GameData.npc(id).get("look", {})
		if Sheet.get_sheet("npc_" + id).density != hero:
			bad.append("%s: density" % id)
		if not look.get("garb", "") in GARBS or not look.get("pose", "rest") in POSES or not look.get("style", "short") in STYLES:
			bad.append("%s: no such garb, pose or style" % id)
		for o: String in look.get("over", []):
			if not o in OVERS:
				bad.append("%s: %s" % [id, o])
	check(bad.is_empty(), "every person is dressed, and drawn at the hero's density (%s)" % [bad])


## The hero grew to 59 px and the townspeople stayed at 46 (Sean, 2026-12-27). Whoever
## carries nothing over their head stands within a head's height of him; a dwarf comes
## to his chest and no higher than his chin.
func test_townspeople_are_the_heros_size() -> void:
	var hero := _stands("hero128")
	check(hero > 55.0, "the hero's own height is read (%.1f)" % hero)
	for id: String in GameData.table("npcs"):
		var look: Dictionary = GameData.npc(id).look
		if look.get("hold", "") in ["staff", "spear", "pole", "lamp_pole"]:
			continue
		var share := _stands("npc_" + id) / hero
		if look.get("build", "") == "dwarf":
			check(share > 0.62 and share < 0.8, "%s is a dwarf beside the hero (%.2f)" % [id, share])
		else:
			check(share > 0.85 and share < 1.08, "%s is the hero's size (%.2f)" % [id, share])


## How tall a sheet's first idle frame stands over its feet, in world pixels.
func _stands(sheet: String) -> float:
	var s := Sheet.get_sheet(sheet)
	var img := (s.tex as Texture2D).get_image().get_region(Rect2i(Sheet.region(sheet, "idle", 0)))
	return ((s.origin as Vector2).y - img.get_used_rect().position.y) / float(s.density)


## The soles are on the ground line, and nothing (a spear, a staff) is cut off by the cell.
func test_townspeople_stand_on_the_ground_in_their_cells() -> void:
	var bad: Array[String] = []
	for id: String in GameData.table("npcs"):
		var ground := int(Sheet.get_sheet("npc_" + id).origin.y)
		for i in 4:
			var img := _frame(id, i)
			var used := img.get_used_rect()
			if absi(used.end.y - ground) > 1:
				bad.append("%s: feet at %d, ground at %d" % [id, used.end.y, ground])
			if used.position.x < 1 or used.position.y < 1 or used.end.x > img.get_width() - 1:
				bad.append("%s: cut off (%s)" % [id, used])
	check(bad.is_empty(), "everyone stands whole, on the ground (%s)" % [bad])


## They were one bell-shaped gown in different colors: now no two people share an outline.
func test_no_two_townspeople_share_an_outline() -> void:
	var seen := {}
	var same: Array[String] = []
	for id: String in GameData.table("npcs"):
		if id.ends_with("_glad"):
			continue
		var s := Sheet.get_sheet("npc_" + id)
		var shape := (s.mask as Texture2D).get_image().get_region(Rect2i(Sheet.region("npc_" + id, "idle", 0))).get_data().hex_encode()
		if seen.has(shape):
			same.append("%s and %s" % [id, seen[shape]])
		seen[shape] = id
	check(seen.size() > 40 and same.is_empty(), "each person has an outline of their own (%s)" % [same])


## The same person, glad or not, wears the same clothes.
func test_a_glad_person_is_the_same_person() -> void:
	for id: String in GameData.table("npcs"):
		if id.ends_with("_glad"):
			check(GameData.npc(id).look == GameData.npc(id.trim_suffix("_glad")).look, "%s looks as before" % id)


## Everyone is painted (design bible 12.255) and breathes: the picture moves from frame to
## frame, comes to rest between breaths, and the feet stay where they are.
func test_townspeople_breathe_with_their_feet_planted() -> void:
	for id: String in GameData.table("npcs"):
		var idle: Dictionary = Sheet.get_sheet("npc_" + id).animations.idle
		check((idle.frames as Array).size() == 8, "%s is painted, not drawn by code" % id)
		var rest := _frame(id, 0)
		var breath := _frame(id, 4)
		check(rest.get_data() != breath.get_data(), "%s breathes" % id)
		check((idle.seq as Array).count(0.0) >= 5, "%s rests between breaths" % id)
		var ground := int(Sheet.get_sheet("npc_" + id).origin.y)
		check(absf(_soles(rest, ground) - _soles(breath, ground)) <= 6.0, "%s: the feet stay put (%.1f, %.1f)" % [id, _soles(rest, ground), _soles(breath, ground)])


## The middle of what touches the ground, in pixels of the sheet.
func _soles(img: Image, ground: int) -> float:
	var lo := img.get_width()
	var hi := 0
	for y in range(ground - 6, ground):
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.5:
				lo = mini(lo, x)
				hi = maxi(hi, x)
	return (lo + hi) / 2.0
