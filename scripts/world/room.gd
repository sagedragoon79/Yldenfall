class_name Room
extends Node2D
## A room built from a text file: a header of `key: value` lines, a `---`
## separator, then an ASCII tile grid. See levels/README.md for the legend.

const TILE := TilesetFactory.TILE
## Props that lay a find, once: the World catalog counts them as treasures (pass 187).
const FOUND_PROPS := ["glass_key", "elven_helm", "pendant", "briar_wand"]
## One screen in tiles (640x360 px). Map cells and room sizes count in screens.
const SCREEN_TILES := Vector2(40, 22.5)
const DOOR_CHARS := "123456789"
## What each zone's ground is made of, for footsteps (design bible 11). A room's
## `surface:` header overrides it; platforms are planks and sap pools are sap.
const ZONE_SURFACES := {"gym": "stone", "hearthroot": "stone", "heartwood": "moss", "tower": "iron", "haar": "mud", "boughs": "plank", "spires": "stone", "vorrhallow": "stone", "evercrown": "moss", "sunken": "stone", "trials": "stone"}

## Room id: its path under res://levels without the extension, e.g. "hearthroot/gate".
## Cells a thorn bulb can grow from (pass 540): ground, mud, cracked stone and
## fake walls, which all look solid.
const THORN_HOLDS := ["#", "u", "C", "%"]

var id := ""
var title := ""
var zone := ""
var header := {}
var size_tiles := Vector2i.ZERO
var spawn_position := Vector2.ZERO
var tiles: TileMapLayer
## Tiles of solid tree drawn past each side of the room (see _build_fill).
var fill_margin := Vector2i.ZERO
var _fill: TileMapLayer
var secrets: TileMapLayer
## Hidden planks (legend `i`), seen only through the Seer's Lens.
var phantoms: TileMapLayer
## One-way floors a set piece lays and draws itself (`lay_grate`): the tiles are never seen.
var grates: TileMapLayer
## What draws the grates, and the spans it draws (`lay_grate`).
var grate_drawn: Node2D
var grate_spans: Array[Rect2] = []
var sheen: OnyxSheen
## Door number -> {rect: Rect2 (pixels), edge: "left"/"right"/"top"/"bottom"/"inner",
## target: room id, target_door: int}.
var doors := {}

var _one_way := {}
## Cells of the room's `-` planks (not ladder tops, boardwalks or hidden planks), for `PlankSupports`.
var _planks := {}
## Cells of `-` that a set piece draws itself (header `deck: x0, y0, x1, y1`): no plank, and
## no rope or leg under them. The Marsh Road's punt.
var _decked := {}
## Cells of a set piece's grate (`lay_grate`).
var _grates := {}
var _secret_cells := {}
var _deep_shade: DeepShade
## The grid the deep shade is built on: the room and its fill, from the fill's corner.
var _padded_solids := {}
var _padded_secrets := {}
var _padded_size := Vector2i.ZERO
var _floor_shade: FloorShade
## The deep and the floor shades on the secret's cover, or null.
var _cover_deep: DeepShade
var _cover_floor: FloorShade
var _soffit_shade: SoffitShade
var _top_lip: TopLip
var _broken_soffit: BrokenSoffit
var _broken_face: BrokenFace
## The open cells no piece of the wall swells into (`_break_faces`).
var _face_bare := {}
## Where Carillon's rain lands (design bible 12.107); null where it does not rain.
var _rain_landing: RainLanding
## Time-locked water cells (legend `f`), gathered into Waterfalls after the grid.
var _falls := {}
## Wrong-gravity cells (legend `v`), gathered into GravityDrifts after the grid.
var _drifts := {}
## Wind cells (legend `>` east, `<` west), by the way they blow as drawn.
var _winds_east := {}
var _winds_west := {}
## Deep water cells (legend `a`), one SwimWater for the room after the grid.
var _water := {}
## Where the room's broken towers and great mill stand (`BrokenTower`, `GreatMill`): a plank
## before one is its floor.
var towers: Array[Rect2] = []
## Vorrhallow's standing water (the `tide:` header), until Thane Vorrund is at rest.
var tide: Tide
## The stillglass's flesh across the way into its heart (legend `+`), gathered into HeartSeals.
var _seals := {}
## Ladder cells (legend `"`, bible 6.11). The top cell of each is also a plank.
var _ladders := {}
var _sap_cells := {}
var _sap_node: SapPool
## Where the sap has set hard: tile -> true.
var _amber_cells := {}
## Cells drawn as ground (real walls and fake ones), for picking autotiles.
var _solid_look := {}
## Counts up whenever holds_murk's answer changes, so the fog reads it again.
var look_version := 0
## Each ground cell's settled tier (`_depth`); empty until first asked for.
var _tiers := {}
## Slope cells (`/`, `\`): ground to their neighbours, but half open air, so
## the ground under a slope stays as light as any surface tile.
var _slope_cells := {}
## Key doors (`J`) that take another card than the Copper: cell -> kind (header `lock: x, y, kind`).
var _locks := {}
## Chests worth more than the room's `chest_gold`: cell -> gold (header `chest: x, y, gold`).
var _chest_gold := {}
var _secret_revealed := false
## People standing here and foes spawned here, for is_town().
var _people := 0
var _foes := 0
var _roots_open := false


func _ready() -> void:
	add_to_group("room")


func _physics_process(delta: float) -> void:
	if secrets == null:
		return
	var p := get_tree().get_first_node_in_group("player") as Player
	var inside := p != null and is_secret_at(p.global_position + Vector2(0, -12))
	var target := 0.25 if inside else 1.0
	secrets.modulate.a = move_toward(secrets.modulate.a, target, delta * 4.0)
	if inside and not _secret_revealed:
		_secret_revealed = true
		look_version += 1
		# The find chimes once in a journey (pass 465): coming back to a hidden
		# room you already know fades its cover as before, in silence.
		if not GameState.flag("secret:" + id):
			Sfx.play("secret", 0.0)
			GameState.set_flag("secret:" + id)


static func from_file(path: String, room_id := "") -> Room:
	var text := FileAccess.get_file_as_string(path)
	assert(text != "", "Room file missing or empty: " + path)
	var room := Room.new()
	room.id = room_id if room_id != "" else path.trim_prefix("res://levels/").trim_suffix(".room")
	room.build(text)
	return room


static func from_text(text: String, room_id := "") -> Room:
	var room := Room.new()
	room.id = room_id
	room.build(text)
	return room


## Splits room text into {header: Dictionary, lists: {key: [values]}, grid: Array[String]}.
## Keys that may repeat (label, door, sign, npc, secret, prop) are collected in `lists`.
static func parse(text: String) -> Dictionary:
	var lines := text.replace("\r", "").split("\n")
	var header := {}
	var lists := {}
	var grid: Array[String] = []
	var in_grid := not text.contains("\n---")
	for line in lines:
		if not in_grid:
			if line.strip_edges() == "---":
				in_grid = true
				continue
			var colon := line.find(":")
			if colon > 0:
				var key := line.substr(0, colon).strip_edges()
				var value := line.substr(colon + 1).strip_edges()
				if key in ["label", "door", "sign", "npc", "secret", "prop", "lock", "chest"]:
					if not lists.has(key):
						lists[key] = []
					lists[key].append(value)
				else:
					header[key] = value
			continue
		if line.strip_edges() != "":
			grid.append(line)
	return {"header": header, "lists": lists, "grid": grid}


## True when every space-separated condition in `conds` holds: "flag" is set,
## "!flag" is not.
static func flags_hold(conds: String) -> bool:
	for cond: String in conds.strip_edges().split(" ", false):
		if GameState.flag(cond.trim_prefix("!")) == cond.begins_with("!"):
			return false
	return true


## Finds door cells in a grid: door number -> {rect: Rect2i (tiles), edge}.
static func scan_doors(grid: Array[String]) -> Dictionary:
	var found := {}
	var width := 0
	for row in grid:
		width = maxi(width, row.length())
	for y in grid.size():
		for x in grid[y].length():
			var ch := grid[y][x]
			if DOOR_CHARS.contains(ch):
				var n := int(ch)
				var r := Rect2i(x, y, 1, 1)
				if found.has(n):
					r = r.merge(found[n])
				found[n] = r
	var out := {}
	for n: int in found:
		var r: Rect2i = found[n]
		var edge := "inner"
		if r.position.x == 0:
			edge = "left"
		elif r.end.x == width:
			edge = "right"
		elif r.position.y == 0:
			edge = "top"
		elif r.end.y == grid.size():
			edge = "bottom"
		out[n] = {"rect": r, "edge": edge}
	return out


## Room size in screens (for the map), at least 1x1.
static func screens_for(size: Vector2i) -> Vector2i:
	return Vector2i(maxi(1, roundi(size.x / SCREEN_TILES.x)), maxi(1, roundi(size.y / SCREEN_TILES.y)))


## A room's place on the map in screens: its header's `screens: w, h` if it has one,
## else screens_for its size. A room rebuilt to fill the 960x540 view (60x34 tiles,
## design bible 12.1) is larger than the 40x23 screen the map counts in, and the
## header lets it keep the cells it had, so one room can grow without moving its
## neighbours. The map places doors and the hero by their fraction of the room.
static func header_screens(header: Dictionary, size: Vector2i) -> Vector2i:
	var xy: PackedStringArray = String(header.get("screens", "")).split(",")
	if xy.size() == 2 and int(xy[0]) >= 1 and int(xy[1]) >= 1:
		return Vector2i(int(xy[0]), int(xy[1]))
	return screens_for(size)


func build(text: String) -> void:
	var parsed := Room.parse(text)
	header = parsed.header
	var grid: Array[String] = parsed.grid
	var lists: Dictionary = parsed.lists

	title = header.get("name", "Untitled room")
	zone = header.get("zone", "")
	var width := 0
	for row in grid:
		width = maxi(width, row.length())
	size_tiles = Vector2i(width, grid.size())

	tiles = TilesetFactory.layer(zone)
	tiles.name = "Tiles"
	add_child(tiles)

	# The cap grows past its tile: hummocks and drapes (design bible 12.103). Added
	# here, so it lies under the room's light and every actor; set up once the
	# ground is known.
	_top_lip = TopLip.new()
	_top_lip.name = "TopLip"
	add_child(_top_lip)
	# And the ceiling breaks below its own (design bible 12.223).
	_broken_soffit = BrokenSoffit.new()
	_broken_soffit.name = "BrokenSoffit"
	add_child(_broken_soffit)
	# And its upright faces swell past theirs (design bible 12.260).
	_broken_face = BrokenFace.new()
	_broken_face.name = "BrokenFace"
	add_child(_broken_face)

	# Emissive light pools from the room's fixed sources, drawn just over the raw
	# tiles and under every actor (design bible 12.10). Added here, before the
	# sources and the decor, so it sits beneath them; it gathers them once the
	# room is in the tree (its decor is handed to it after the Decor is built).
	var room_light := RoomLight.new()
	room_light.name = "RoomLight"
	room_light.room = self
	add_child(room_light)

	# Volumetric light shafts raking down the open air (design bible 12.17), drawn
	# behind the tiles so solid geometry occludes them and in front of the backdrop.
	# None fall under a whole vault (header `shafts: none`, 12.275): no gap lets them in.
	if String(header.get("shafts", "")) != "none":
		var shaft := LightShaft.new()
		shaft.name = "LightShaft"
		shaft.zone = zone
		shaft.room_size = Vector2(size_tiles * TILE)
		shaft.seed = id.hash()
		add_child(shaft)

	# Which cells look like ground, so each wall tile can match its neighbours.
	var amber := _amber_on()
	for y in grid.size():
		for x in grid[y].length():
			if grid[y][x] in ["#", "%", "u", "/", "\\", "`", "'"]:
				_solid_look[Vector2i(x, y)] = true
			if grid[y][x] in ["/", "\\", "`", "'"]:
				_slope_cells[Vector2i(x, y)] = true
	for spec: String in lists.get("lock", []):
		var l := spec.split(",")
		if l.size() == 3:
			_locks[Vector2i(int(l[0]), int(l[1]))] = l[2].strip_edges()
	for spec: String in lists.get("chest", []):
		var c := spec.split(",")
		if c.size() == 3:
			_chest_gold[Vector2i(int(c[0]), int(c[1]))] = int(c[2])
	var deck := String(header.get("deck", "")).split(",")
	if deck.size() == 4:
		for y in range(int(deck[1]), int(deck[3]) + 1):
			for x in range(int(deck[0]), int(deck[2]) + 1):
				_decked[Vector2i(x, y)] = true
	# Hidden rooms: a rectangle of fake wall hides the contents until the player walks in.
	var covers := {}
	for spec: String in lists.get("secret", []):
		var r := spec.split(",")
		if r.size() == 4:
			for y in range(int(r[1]), int(r[3]) + 1):
				for x in range(int(r[0]), int(r[2]) + 1):
					var ch := _char_at(grid, Vector2i(x, y))
					if ch not in ["#", "-"] and not (ch == "~" and amber):
						covers[Vector2i(x, y)] = true
						_solid_look[Vector2i(x, y)] = true

	for y in grid.size():
		var row := grid[y]
		for x in row.length():
			_place(row[x], Vector2i(x, y), grid)
	# Something set in the water (a chest, a figure) is under
	# it, not in a dry pocket of its own (12.142).
	for c: Vector2i in Room.water_holes(grid, _water):
		_water[c] = true
	_place_basins(grid)
	_place_falls()
	for cell: Vector2i in covers:
		if not _secret_cells.has(cell):
			_place_secret(cell)
	if secrets != null or phantoms != null:
		sheen = OnyxSheen.new()
		sheen.room = self
		sheen.cells = _secret_cells
		add_child(sheen)
	var decor := Decor.new()
	decor.name = "Decor"
	add_child(decor)
	# A one-way floor some set piece draws itself (header `grate: x0, y0, x1, y1`): the
	# Haar Spring's cistern grate.
	if header.has("grate"):
		var g := String(header.grate).split(",")
		if g.size() == 4:
			var floored: Array[Vector2i] = []
			for y in range(int(g[1]), int(g[3]) + 1):
				for x in range(int(g[0]), int(g[2]) + 1):
					floored.append(Vector2i(x, y))
			lay_grate(floored)
	# Cells the room keeps bare of scattered decor (header `bare: x0, y0, x1, y1`): the
	# Haar Spring's dressed cistern, which fills with water.
	var no_decor := covers.duplicate()
	if header.has("bare"):
		var b := String(header.bare).split(",")
		if b.size() == 4:
			for y in range(int(b[1]), int(b[3]) + 1):
				for x in range(int(b[0]), int(b[2]) + 1):
					no_decor[Vector2i(x, y)] = true
	decor.build(id, zone, grid, no_decor)
	# The decor's candle and fungus glows pool their light onto the floor too.
	room_light.decor = decor

	_grow_lip()
	_build_fill()
	_lay_stone()

	# Rain lands on the tops it can reach, and lightning lights them (design bible 12.107).
	if RainLanding.falls_in(zone):
		_rain_landing = RainLanding.new()
		_rain_landing.name = "RainLanding"
		add_child(_rain_landing)
		_land_rain()

	# Ambient-occlusion rim shading where solid edges meet open air.
	var shade := EdgeShade.new()
	shade.name = "EdgeShade"
	add_child(shade)
	shade.setup(_solid_look, size_tiles, _haunch_cells(), _plain_slopes())

	# Mass that hangs over open air is in shadow (design bible 12.102).
	_soffit_shade = SoffitShade.new()
	_soffit_shade.name = "SoffitShade"
	add_child(_soffit_shade)
	_shade_soffits()
	if secrets != null and not _secret_cells.is_empty():
		var under := SoffitShade.new()
		under.name = "SoffitShade"
		_lay_on_cover(under)
		_shade_soffit(under, _secret_cells, {})

	# The interior of solid mass falls off into darkness (design bible 12.38). A
	# second shade on the secret layer fades with the fake wall.
	_deep_shade = DeepShade.new()
	_deep_shade.name = "DeepShade"
	add_child(_deep_shade)
	if secrets != null and not _secret_cells.is_empty():
		_cover_deep = DeepShade.new()
		_cover_deep.name = "DeepShade"
		_lay_on_cover(_cover_deep)
	_setup_deep_shade()

	# A floor sinks into the ground under it (design bible 12.157).
	_floor_shade = FloorShade.new()
	_floor_shade.name = "FloorShade"
	add_child(_floor_shade)
	if _cover_deep != null:
		_cover_floor = FloorShade.new()
		_cover_floor.name = "FloorShade"
		_lay_on_cover(_cover_floor)
	_shade_floors()

	# The faces of the ground a lamp or a candle looks at are lit (design bible
	# 12.211): over the shades, under the actors, and on a secret's cover as on the
	# rock beside it. RoomLight lights them once it has gathered the room's lights.
	var lips := WallLight.new()
	lips.name = "WallLight"
	add_child(lips)
	var ramps := {}
	for c: Vector2i in _slope_cells:
		var kind := _char_at(grid, c)
		ramps[c] = kind == "/" if kind in ["/", "\\"] else kind
	lips.setup(_solid_look, ramps, {}, _secret_cells)
	room_light.walls.append(lips)
	if secrets != null and not _secret_cells.is_empty():
		var cover_lips := WallLight.new()
		cover_lips.name = "WallLight"
		_lay_on_cover(cover_lips)
		cover_lips.setup(_solid_look, ramps, _secret_cells)
		room_light.walls.append(cover_lips)

	# Pieces of the wall hang below each flat roof (design bible 12.223): what overlaps the
	# roof lies over its shades, and what hangs lies under every actor.
	add_child(_broken_soffit.make_root())
	_break_soffits(grid, decor)
	add_child(_broken_face.make_root())
	if secrets != null and not _secret_cells.is_empty():
		_lay_on_cover(_broken_face.make_cover())
	for y in grid.size():
		for x in grid[y].length():
			if grid[y][x] != "." or _water.has(Vector2i(x, y)):
				_face_bare[Vector2i(x, y)] = true
	# What grows on a wall lies behind the wall's pieces, and spans two cells.
	for piece: Array in decor.pieces:
		if int(piece[0]) >= 2:
			_face_bare[piece[2]] = true
			_face_bare[Vector2i(piece[2]) + Vector2i.DOWN] = true
	_break_faces()

	# What holds each plank run up: a brace, a post or hangers (design bible 12.30).
	if not _planks.is_empty():
		var holds := PlankSupports.new()
		holds.name = "PlankSupports"
		add_child(holds)
		# The Everbloom's stalk, where the room has one: the Evercrown's shelves grow from it (12.166).
		var stalk := Vector2.INF
		for spec: String in lists.get("prop", []):
			var parts := spec.split(",")
			if parts.size() == 3 and parts[2].strip_edges() == "bloom_stalk":
				stalk = Vector2(int(parts[0]) * TILE + TILE * 0.5 + BloomStalk.AXIS, (int(parts[1]) + 1) * TILE)
		towers = BrokenTower.boxes(lists.get("prop", []))
		towers.append_array(GreatMill.boxes(lists.get("prop", [])))
		holds.setup(zone, _planks, _solid_look, size_tiles, id.hash(), stalk, towers)

	# The play plane stands off the backdrop: the air at every edge darkens toward
	# it (design bible 12.129).
	var deck_cells := {}
	var shade_haunches := _haunch_cells()
	var raft_cells := {}
	var held := get_node_or_null("PlankSupports") as PlankSupports
	if held != null:
		for d: Dictionary in held.decks:
			var first := int(d.left) / TILE
			var last := int(d.right) / TILE - 1
			for x in range(first, last + 1):
				deck_cells[Vector2i(x, int(d.y) / TILE)] = true
			# A deck's underside draws in at its ends (12.180, pass 703), so its end cells cast
			# from a diagonal, as a haunch does, and the shade under it is not a square box.
			if last - first >= 2:
				var row := int(d.y) / TILE
				deck_cells.erase(Vector2i(first, row))
				deck_cells.erase(Vector2i(last, row))
				shade_haunches[Vector2i(first, row)] = false
				shade_haunches[Vector2i(last, row)] = true
		# A raft's logs stop short of their cell's foot, and its shade starts there (12.206).
		if String((PlankSupports.LOOKS.get(zone, {}) as Dictionary).get("deck", "")) == "raft":
			raft_cells = deck_cells
			deck_cells = {}
		# A grown shelf is no box (12.281): its tread casts, and the air shows round what hangs under it.
		if GrownShelf.has(zone):
			deck_cells = {}
			shade_haunches = _haunch_cells()
	var air_shade := AirShade.new()
	air_shade.name = "AirShade"
	add_child(air_shade)
	air_shade.setup(_deep_solids(), _planks, deck_cells, size_tiles, shade_haunches, raft_cells)

	# A chest is set down on its floor with a few things beside it (design bible 12.114).
	_seat_chests()

	# A floating stone hangs on a keel of the rock it tore free with (design bible 12.82).
	if zone in StoneKeel.ZONES:
		var blocked := _solid_look.duplicate()
		blocked.merge(_planks)
		var keel := StoneKeel.new()
		keel.name = "StoneKeel"
		add_child(keel)
		keel.setup(_solid_look, blocked, size_tiles, id.hash(), _haunch_cells())

	var found := Room.scan_doors(grid)
	# A side exit is the mouth of a passage under the wall above it (design bible 12.125).
	var mouth := ExitMouth.new()
	mouth.name = "ExitMouth"
	add_child(mouth)
	mouth.setup(found, _solid_look, size_tiles)
	for spec: String in lists.get("door", []):
		var parts := spec.split(",")
		if parts.size() < 3:
			push_warning("Bad door line in %s: %s" % [id, spec])
			continue
		var n := int(parts[0])
		if not found.has(n):
			push_warning("Door %d in %s has no cells in the grid" % [n, id])
			continue
		var r: Rect2i = found[n].rect
		doors[n] = {
			"rect": Rect2(Vector2(r.position * TILE), Vector2(r.size * TILE)),
			"edge": found[n].edge,
			"target": parts[1].strip_edges(),
			"target_door": int(parts[2]),
		}
		if found[n].edge == "inner":
			var marker := DoorMarker.new()
			marker.zone = zone
			marker.door = n
			marker.leads_to = parts[1].strip_edges()
			_spawn(marker, Vector2((r.position.x + r.size.x * 0.5) * TILE, r.end.y * TILE))

	for spec: String in lists.get("label", []):
		_add_label(spec)
	# Several sign lines on one cell are one tablet that reads whichever holds
	# when it is read (pass 251): "[spring:heartwood] The falls have set." first.
	var tablets := {}
	for spec: String in lists.get("sign", []):
		var parts := spec.split(",", true, 2)
		if parts.size() == 3:
			var cell := Vector2i(int(parts[0]), int(parts[1]))
			if not tablets.has(cell):
				tablets[cell] = LoreTablet.new()
				(tablets[cell] as LoreTablet).zone = zone
				_spawn(tablets[cell], Vector2(cell.x * TILE + TILE * 0.5, (cell.y + 1) * TILE))
			(tablets[cell] as LoreTablet).add_variant(parts[2])

	if not _amber_cells.is_empty():
		var hard := HardAmber.new()
		hard.cells = _amber_cells
		add_child(hard)
	if not _sap_cells.is_empty():
		_sap_pool()
		_sap_node.stone = func(c: Vector2i) -> bool: return _solid_look.has(c)
		_sap_node.falls = SapPool.find_falls(_sap_cells, _sap_node.stone)

	# A boss rush's arenas hold only their boss: no one stands in the fight.
	for spec: String in ([] if BossRush.active() else lists.get("npc", [])):
		var parts := spec.split(",")
		# An optional fourth field shows the person only once a world flag is set,
		# or ("!flag") only until it is. Several, space-separated, must all hold
		# (pass 178: "boss:thane_vorrund !boss:clockwork_alpha").
		if parts.size() == 4:
			if not flags_hold(parts[3]):
				continue
			parts.resize(3)
		if parts.size() == 3:
			var npc := Npc.new()
			npc.npc_id = parts[2].strip_edges()
			_people += 1
			_spawn(npc, Vector2(int(parts[0]) * TILE + TILE * 0.5, (int(parts[1]) + 1) * TILE))

	for spec: String in lists.get("prop", []):
		var parts := spec.split(",")
		# A fourth field works as a person's does (pass 829): the lamps a woken town lights.
		if parts.size() == 4 and not flags_hold(parts[3]):
			continue
		if parts.size() >= 3:
			_add_prop(parts[2].strip_edges(), Vector2(int(parts[0]) * TILE + TILE * 0.5, (int(parts[1]) + 1) * TILE))

	if header.has("boss"):
		var arena := BossArena.new()
		arena.boss_id = header.boss
		arena.room = self
		add_child(arena)

	_restore_purse()


## True once this room's Root Heart has been struck (on this visit or an earlier one).
func root_gates_open() -> bool:
	return _roots_open or (id != "" and GameState.flag("roots:" + id))


## The Root Heart was struck: every root-gate in the room withers open, for good.
func open_root_gates() -> void:
	_roots_open = true
	if id != "":
		GameState.set_flag("roots:" + id)
	for c in get_children():
		if c is RootGate:
			(c as RootGate).retract()
	Sfx.play("crumble", 0.0)


func _add_prop(kind: String, pos: Vector2) -> void:
	match kind:
		"fountain":
			_spawn(Fountain.new(), pos)
		"spring_wall":
			_spawn(SpringWall.new(), pos)
		"spring_heartwood":
			var spring := Spring.new()
			spring.spring_id = "heartwood"
			spring.spring_name = "Heartwood Spring"
			_spawn(spring, pos)
		"spring_haar":
			# the Haar Wyrm lies coiled around it: it can be cleared once he is beaten.
			var spring := Spring.new()
			spring.spring_id = "haar"
			spring.spring_name = "Haar Spring"
			spring.text = "The fog thins. Water returns to Hearthroot."
			spring.needs_flag = "boss:haar_wyrm"
			_spawn(spring, pos)
		"spring_sky":
			# The roc nested on it: it can be cleared once Skyrend falls.
			var spring := Spring.new()
			spring.spring_id = "sky"
			spring.spring_name = "Sky Spring"
			spring.text = "The storm breaks. Hearthroot's fountain runs full."
			spring.needs_flag = "boss:skyrend"
			_spawn(spring, pos)
		"lamp":
			# The lantern hangs off the post's arm, over the tile's center.
			_spawn(TownLamp.new(), pos + Vector2(8, -TownLamp.HEIGHT))
		"taproot":
			_spawn(Taproot.new(), pos)
		"crucible":
			_spawn(Crucible.new(), pos)
		"great_furnace", "great_furnace_cold":
			_spawn(GreatFurnace.new(kind == "great_furnace"), pos)
		"fallen_bell":
			_spawn(FallenBell.new(), pos)
		"gear_train":
			_spawn(GearTrain.new(), pos)
		"ore_road":
			_spawn(OreRoad.new(), pos)
		"ore_bin":
			_spawn(OreBin.new(), pos)
		"hornet_nest":
			_spawn(HornetNest.new(), pos)
		"high_seat":
			_spawn(HighSeat.new(), pos)
		"great_bud":
			_spawn(GreatBud.new(), pos - Vector2(0, TILE))
		"root_cradle":
			_spawn(RootCradle.new(), pos)
		"scribes_punt":
			_spawn(ScribesPunt.new(), pos)
		"lesser_heart":
			_spawn(LesserHeart.new(), pos)
		"great_scale":
			_spawn(GreatScale.new(), pos)
		"still_flood":
			_spawn(StillFlood.new(), pos)
		"still_mere":
			var mere := StillMere.new()
			mere.wide = size_tiles.x * TILE
			_spawn(mere, pos)
		"kings_throne":
			_spawn(KingsThrone.new(), pos)
		"hung_shard":
			_spawn(HungShard.new(), pos)
		"great_mill":
			_spawn(GreatMill.new(), pos)
		"bridge_bearer":
			_spawn(BridgeBearer.new(), pos)
		"great_belfry":
			_spawn(GreatBelfry.new(), pos)
		"broken_tower_west", "broken_tower_east":
			_spawn(BrokenTower.new(kind), BrokenTower.place(kind, Vector2i(((pos - Vector2(0, 1)) / TILE).floor())).position)
		"bloom_stalk":
			_spawn(BloomStalk.new(), pos)
		"heart_vault":
			_spawn(HeartVault.new(), pos)
		"winch":
			_spawn(Winch.new(), pos)
		"forge":
			_spawn(Forge.new(), pos)
		"water_clock":
			_spawn(WaterClock.new(), pos)
		"drowned_statue":
			_spawn(DrownedStatue.new(), pos)
		"aqueduct_spill":
			_spawn(AqueductSpill.new(), pos)
		"evercrown_gate":
			_spawn(CrownGate.new(), pos)
		"trial_goal":
			_spawn(TrialGoal.new(), pos)
		"glass_key", "elven_helm", "pendant", "briar_wand":
			# Found once, never sold: the one Glass Key, the Elven Helm and the
			# original's two relics, the Acorn Charm and the Briar Wand (pass 201;
			# FOUND_PROPS: the World catalog counts them as treasures).
			var item_id := _pickup_id(Vector2i(int(pos.x / TILE), int(pos.y / TILE) - 1))
			if not GameState.is_collected(item_id):
				var item := ItemPickup.new()
				item.kind = kind
				item.pickup_id = item_id
				_spawn(item, pos - Vector2(0, TILE * 0.5))
		"lift":
			var cage := LiftCage.new()
			cage.room_id = id
			_spawn(cage, pos)
		_:
			if kind.begins_with("house_") and Sheet.exists(kind):
				var house := HouseFront.new()
				house.look = kind.trim_prefix("house_")
				_spawn(house, pos)
			elif kind in SetPiece.NAMES or (kind.begins_with("scatter_") and Sheet.exists(kind)):
				var piece := SetPiece.new()
				piece.sheet = kind
				_spawn(piece, pos)
			else:
				push_warning("Unknown prop in %s: %s" % [id, kind])


## A guardian tears the floor (Gnarlmaw's phase 3, the Bloom's bites): removes
## floor rows `row_from`..`row_to` between the columns, and lines the new pit's
## floor with spikes.
func tear_floor(col_from: int, col_to: int, row_from: int, row_to: int) -> void:
	_keep_set_back_off(col_from, col_to, row_from)
	for x in range(col_from, col_to + 1):
		for y in range(row_from, row_to + 1):
			tiles.erase_cell(Vector2i(x, y))
			_solid_look.erase(Vector2i(x, y))
		_tiers.clear()
		var below := Vector2i(x, row_to + 1)
		if tiles.get_cell_source_id(below) != -1:
			_spawn(Spikes.new(), Vector2((x + 0.5) * TILE, below.y * TILE))
	look_version += 1
	if _deep_shade != null:
		_setup_deep_shade()
	if _floor_shade != null:
		_shade_floors()
	if _soffit_shade != null:
		_shade_soffits()
	if _top_lip != null:
		_grow_lip()
	if _rain_landing != null:
		_land_rain()
	if _broken_face != null:
		_break_faces()
	# The ground around the pit gets new edges.
	for x in range(col_from - 3, col_to + 4):
		for y in range(row_from - 3, row_to + 4):
			var cell := Vector2i(x, y)
			if _solid_look.has(cell) and tiles.get_cell_source_id(cell) != -1:
				tiles.set_cell(cell, TilesetFactory.SOURCE_ID, _ground_tile(cell))
	_lay_stone()


## The spot a spike sets the player back to (bible 6.13, pass 292) is never over
## floor just torn away: it was the tile they stood on, so a bite that tore the
## leaf from under them had them set back over its thorns until they died. It
## moves to the nearer tile beside the pit. So does a purse lying there (bible
## 5.4, pass 300): left from a death earlier in the fight, it would hang over
## the thorns, and taking it back would cost a mask.
func _keep_set_back_off(col_from: int, col_to: int, row: int) -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	if p != null:
		var x := _beside_pit(p.safe_position, col_from, col_to, row)
		if not is_nan(x):
			p.safe_position = Vector2(x, row * TILE)
	for c in get_children():
		if not c is GoldPurse or c.is_queued_for_deletion():
			continue
		var bag := c as GoldPurse
		var x := _beside_pit(bag.position, col_from, col_to, row)
		if is_nan(x):
			continue
		bag.position = Vector2(x, row * TILE)
		var kept: Dictionary = GameState.data.get("purse", {})
		if kept.get("room", "") == id:
			kept.x = bag.position.x
			kept.y = bag.position.y


## Where a spot standing on floor about to be torn from `col_from` to `col_to`
## on `row` moves to: the x of the nearer solid tile beside the pit, or NAN if
## the spot is not over the tear (or no tile is left beside it).
func _beside_pit(at: Vector2, col_from: int, col_to: int, row: int) -> float:
	if at.x < col_from * TILE or at.x >= (col_to + 1) * TILE or absf(at.y - row * TILE) > TILE * 0.5:
		return NAN
	var left := (col_from - 0.5) * TILE
	var right := (col_to + 1.5) * TILE
	var sides := [left, right] if at.x - left <= right - at.x else [right, left]
	for x: float in sides:
		if is_solid_at(Vector2(x, row * TILE + TILE * 0.5)):
			return x
	return NAN


func _amber_on() -> bool:
	return zone == "heartwood" and GameState.flag("spring:heartwood")


const _NEIGHBOURS := [
	[Vector2i(0, -1), TilesetFactory.N], [Vector2i(1, -1), TilesetFactory.NE],
	[Vector2i(1, 0), TilesetFactory.E], [Vector2i(1, 1), TilesetFactory.SE],
	[Vector2i(0, 1), TilesetFactory.S], [Vector2i(-1, 1), TilesetFactory.SW],
	[Vector2i(-1, 0), TilesetFactory.W], [Vector2i(-1, -1), TilesetFactory.NW],
]


## The room's haunches (bible 12.78): cell -> true for a west one (`` ` ``),
## false for an east one (`'`). None in a zone whose atlas has no haunch row.
func _haunch_cells() -> Dictionary:
	var out := {}
	if not TilesetFactory.has_haunches(zone):
		return out
	for c: Vector2i in _slope_cells:
		var coords := tiles.get_cell_atlas_coords(c)
		if TilesetFactory.is_haunch(coords):
			out[c] = coords == TilesetFactory.HAUNCH_WEST
	return out


## The half-open cells that are not haunches: walking slopes, which the soffit
## shade leaves alone.
func _plain_slopes() -> Dictionary:
	var out := {}
	var haunches := _haunch_cells()
	for c: Vector2i in _slope_cells:
		if not haunches.has(c):
			out[c] = true
	return out


## The lip takes no secret's cover and no ground under water.
func _grow_lip() -> void:
	var skip := _secret_cells.duplicate()
	skip.merge(_water)
	_top_lip.setup(zone, _solid_look, size_tiles, _slope_cells, skip)


## The roofs break over plain open air: not over a door, a foe's perch, water or wind,
## nor beside a secret's cover, nor where a light of the decor hangs. The Spires' floating stones have
## their keels (12.82).
func _break_soffits(grid: Array[String], decor: Decor) -> void:
	var bare := {}
	for y in grid.size():
		for x in grid[y].length():
			var cell := Vector2i(x, y)
			if grid[y][x] != "." or _water.has(cell):
				bare[cell] = true
	for at: Vector2 in decor.glows:
		bare[Vector2i((at / TILE).floor())] = true
	for cell: Vector2i in _secret_cells:
		bare[cell + Vector2i.DOWN] = true
	if zone in StoneKeel.ZONES:
		for mass: Array[Vector2i] in StoneKeel.floating(_solid_look, size_tiles):
			for cell: Vector2i in mass:
				bare[cell + Vector2i.DOWN] = true
	_broken_soffit.setup(zone, _solid_look, _haunch_cells(), _plain_slopes(), bare, _planks, size_tiles, id.hash())


## The walls swell into plain open air: not over a door, a pod, a ladder, water or wind.
func _break_faces() -> void:
	_broken_face.setup(zone, _solid_look, _slope_cells, _face_bare, _planks, _secret_cells, size_tiles, id.hash())


## Rain reaches no secret's cover and no ground under water.
func _land_rain() -> void:
	var skip := _secret_cells.duplicate()
	skip.merge(_water)
	_rain_landing.setup(_solid_look, _planks, size_tiles, _slope_cells, skip)


func _shade_soffits() -> void:
	_shade_soffit(_soffit_shade, {}, _secret_cells)


## Lays a soffit's shade over the room. Behind bark it runs on over the fill on every side
## (design bible 12.243): it ended at the room's edge on a ruled line, which the busy tiles had hidden.
func _shade_soffit(shade: SoffitShade, only: Dictionary, skip: Dictionary) -> void:
	if not zone in StoneWall.GROWN:
		shade.setup(_solid_look, size_tiles, _haunch_cells(), _plain_slopes(), only, skip)
		return
	var m := fill_margin
	var solids := {}
	for y in range(-m.y, size_tiles.y + m.y):
		for x in range(-m.x, size_tiles.x + m.x):
			if looks_solid(Vector2i(x, y)):
				solids[Vector2i(x, y) + m] = true
	var moved: Array[Dictionary] = []
	for from: Dictionary in [_haunch_cells(), _plain_slopes(), only, skip]:
		var to := {}
		for c: Vector2i in from:
			to[c + m] = from[c]
		moved.append(to)
	shade.position = -Vector2(m * TILE) / (shade.get_parent() as Node2D).scale
	shade.setup(solids, size_tiles + m * 2, moved[0], moved[1], moved[2], moved[3])


## Spare tiles of fill past a room the view already covers, for screen shake.
const FILL_SPARE := 2


## How many tiles of fill a room of `size` tiles needs past each side: enough to
## cover the view (GameCamera.VIEW) when the camera centres a smaller room, and
## FILL_SPARE more.
static func margin_for(size: Vector2i) -> Vector2i:
	var view := GameCamera.VIEW / float(TILE)
	return Vector2i(
		maxi(0, ceili((view.x - size.x) * 0.5)) + FILL_SPARE,
		maxi(0, ceili((view.y - size.y) * 0.5)) + FILL_SPARE)


func _inside(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < size_tiles.x and cell.y < size_tiles.y


## True if a cell looks like ground. In the room, its own look; past the edge, the
## look of the nearest edge cell, so a wall carries on as wall and a door, shaft or
## pit as an open tunnel.
func looks_solid(cell: Vector2i) -> bool:
	if _inside(cell):
		return _solid_look.has(cell)
	var edge := Vector2i(clampi(cell.x, 0, size_tiles.x - 1), clampi(cell.y, 0, size_tiles.y - 1))
	return _solid_look.has(edge)


## True if the Haar's fog can hang in a cell: open air, a slope (half open), or a
## hidden room once it is found. Until then its cover keeps the fog out as the
## rock beside it does, so the fog gives no secret away.
func holds_murk(cell: Vector2i) -> bool:
	if _secret_cells.has(cell):
		return _secret_revealed
	return not looks_solid(cell) or _slope_cells.has(cell)


## Solid tree past the room's edges (design bible 12.1; Sean, 2026-11-29). The view
## grew to 960x540, 60 by 34 tiles, and most rooms were built one 640x360 screen
## (40 by 23) in size, so the camera centres them and shows past their edges. Out
## there each edge cell carries on outward (looks_solid), drawn with the zone's own
## ground tiles on a layer with no collision, under the deep shade, so a small room
## reads as a chamber carved into the trunk, never a hole into nothing.
func _build_fill() -> void:
	fill_margin = margin_for(size_tiles)
	_fill = TilesetFactory.layer(zone, false)
	_fill.name = "Fill"
	_fill.collision_enabled = false
	add_child(_fill)
	move_child(_fill, tiles.get_index())
	# The look of every cell out to two past the margin, read once: 0 open,
	# 1 solid, 2 a slope (open to _fill_depth, as _raw_depth counts it).
	var pad := fill_margin + Vector2i(2, 2)
	var w := size_tiles.x + pad.x * 2
	var h := size_tiles.y + pad.y * 2
	var look := PackedByteArray()
	look.resize(w * h)
	for y in h:
		for x in w:
			var c := Vector2i(x, y) - pad
			if looks_solid(c):
				look[y * w + x] = 2 if _slope_cells.has(c) else 1
	var edges := TilesetFactory.has_edges(zone)
	# Each cell's tier where the lit rock reaches unevenly (design bible 12.238).
	var tier := PackedByteArray()
	if zone in DeepShade.UNEVEN:
		var mass := {}
		for i in look.size():
			if look[i] == 1:
				mass[Vector2i(i % w, i / w)] = true
		var far := DeepShade.distance_field(mass, Vector2i(w, h))
		tier.resize(far.size())
		for i in far.size():
			tier[i] = _tier_at(far[i], Vector2i(i % w, i / w) - pad) if look[i] == 1 else 0
	var blends := not tier.is_empty() and TilesetFactory.has_blends(zone)
	for y in range(-fill_margin.y, size_tiles.y + fill_margin.y):
		for x in range(-fill_margin.x, size_tiles.x + fill_margin.x):
			var cell := Vector2i(x, y)
			var i := (y + pad.y) * w + x + pad.x
			if look[i] == 0 or _inside(cell):
				continue
			var m := 0
			for d: Array in _NEIGHBOURS:
				var o: Vector2i = d[0]
				if look[i + o.y * w + o.x] != 0:
					m |= int(d[1])
			var depth := tier[i] if not tier.is_empty() else _fill_depth(look, w, i)
			var blend := false
			if blends and depth > 1:
				# As in the room (12.99): a tier ends stone by stone, not on the grid.
				for n: int in [i - 1, i + 1, i - w, i + w]:
					blend = blend or (tier[n] > 0 and tier[n] < depth)
			_fill.set_cell(cell, TilesetFactory.SOURCE_ID, TilesetFactory.ground(m, cell, depth, edges, blend))


## The inside of a laid-stone zone's walls, over the room's ground, the fill past its edges
## and a secret's cover (design bible 12.227).
func _lay_stone() -> void:
	if not StoneWall.stands_in(zone):
		return
	var tiers := {}
	var layers: Array[TileMapLayer] = [tiles, _fill]
	if secrets != null:
		layers.append(secrets)
	for l in layers:
		StoneWall.read_tiers(l, tiers)
	for l in layers:
		StoneWall.on(l, zone).lay(l, tiers)


## How far the fill cell at `i` in `look` (w wide) is from open air, in tiles (1 to
## 3), as _raw_depth counts it: a slope counts as open.
static func _fill_depth(look: PackedByteArray, w: int, i: int) -> int:
	for r in [1, 2]:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if look[i + dy * w + dx] != 1:
					return r
	return 3


## The deep shade over the room and its fill: the room's solid cells and the fill's,
## on a grid fill_margin larger each way, so the mass past the edges sinks into the
## dark as the room's own deep mass does.
func _setup_deep_shade() -> void:
	var m := fill_margin
	var solids := {}
	for c: Vector2i in _deep_solids():
		solids[c + m] = true
	for y in range(-m.y, size_tiles.y + m.y):
		for x in range(-m.x, size_tiles.x + m.x):
			var c := Vector2i(x, y)
			if not _inside(c) and looks_solid(c):
				solids[c + m] = true
	var skip := {}
	for c: Vector2i in _secret_cells:
		skip[c + m] = true
	_padded_solids = solids
	_padded_secrets = skip
	_padded_size = size_tiles + m * 2
	_deep_shade.position = -Vector2(m * TILE)
	_deep_shade.origin = -m
	_deep_shade.uneven = zone in DeepShade.UNEVEN
	_deep_shade.foot = size_tiles.y
	_deep_shade.setup(solids, size_tiles + m * 2, {}, skip, zone, hash(id), true)
	if _cover_deep != null:
		# The same ground, so the cover and the rock beside it are one mass (12.209).
		_cover_deep.position = _deep_shade.position / secrets.scale
		_cover_deep.origin = -m
		_cover_deep.uneven = _deep_shade.uneven
		_cover_deep.foot = size_tiles.y
		_cover_deep.setup(solids, size_tiles + m * 2, skip, {}, zone, hash(id), true)


## Shades the ground under the floors, and the ground a secret's cover hides.
func _shade_floors() -> void:
	if zone in DeepShade.UNEVEN:
		# Over the fill as well, on the deep shade's own grid (design bible 12.227, 12.238).
		_floor_shade.feet = true
		_floor_shade.position = _deep_shade.position
		_floor_shade.setup(_padded_solids, _padded_size, _padded_secrets, _deep_shade.field())
		if _cover_floor != null:
			_cover_floor.feet = true
			_cover_floor.position = _deep_shade.position / secrets.scale
			_cover_floor.setup(_padded_solids, _padded_size, _padded_secrets, _deep_shade.field(), true)
		return
	var solids := _deep_solids()
	var deep := _room_deep_field()
	_floor_shade.setup(solids, size_tiles, _secret_cells, deep)
	if _cover_floor != null:
		_cover_floor.setup(solids, size_tiles, _secret_cells, deep, true)


## The deep shade's field over the room alone, cut from the padded grid it is
## built on (_setup_deep_shade), for the floor shade.
func _room_deep_field() -> PackedFloat32Array:
	var full := _deep_shade.field()
	var w := size_tiles.x + fill_margin.x * 2
	var out := PackedFloat32Array()
	out.resize(size_tiles.x * size_tiles.y)
	for y in size_tiles.y:
		for x in size_tiles.x:
			out[y * size_tiles.x + x] = full[(y + fill_margin.y) * w + x + fill_margin.x]
	return out


## The cells the deep shade treats as solid: the ground look, less the slopes
## (half open, as `_depth` counts them).
func _deep_solids() -> Dictionary:
	var out := _solid_look.duplicate()
	for c: Vector2i in _slope_cells:
		out.erase(c)
	return out


## A ground cell's tier (1 to 3): how far it is from open air, once the specks
## have settled (design bible 12.95). Worked out for the whole room at once and
## kept until the ground changes.
func _depth(cell: Vector2i) -> int:
	if _tiers.is_empty():
		# `_raw_depth` of every ground cell, from the deep shade's one sweep over the
		# room: a slope, open itself, is a tier 1 cell (pass 798).
		var raw := {}
		var far := DeepShade.distance_field(_deep_solids(), size_tiles)
		for c: Vector2i in _solid_look:
			raw[c] = _tier_at(far[c.y * size_tiles.x + c.x], c) if _inside(c) else _raw_depth(c)
		_tiers = TilesetFactory.settle_tiers(raw)
	# Not `_tiers.get(cell, _raw_depth(cell))`: that works the fallback out on
	# every call, and a blend asks for five cells' depths (design bible 12.99).
	if _tiers.has(cell):
		return int(_tiers[cell])
	return _raw_depth(cell)


## The tier (1 to 3) of a ground cell `far` tiles from open air. The lit tiers reach
## unevenly into the wall, as the deep shade does (design bible 12.238).
func _tier_at(far: int, cell: Vector2i) -> int:
	if zone in DeepShade.UNEVEN:
		return clampi(roundi(DeepShade.drawn_depth(far, cell, hash(id), size_tiles.y)), 1, 3)
	return clampi(far, 1, 3)


## How far a ground cell is from open air, in tiles (1 to 3).
func _raw_depth(cell: Vector2i) -> int:
	for r in [1, 2]:
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var n := cell + Vector2i(dx, dy)
				var inside := n.x >= 0 and n.y >= 0 and n.x < size_tiles.x and n.y < size_tiles.y
				if inside and (not _solid_look.has(n) or _slope_cells.has(n)):
					return r
	return 3


## The atlas tile of a ground cell: its edges by its neighbours, its tier by its
## depth, and inside a wall a patch of other stone where the zone has one
## (design bible 12.91).
func _ground_tile(cell: Vector2i) -> Vector2i:
	if _in_patch(cell):
		return TilesetFactory.patch(cell, _depth(cell), not _in_patch(cell + Vector2i.LEFT), not _in_patch(cell + Vector2i.RIGHT))
	var mask := _ground_mask(cell)
	# Under a slope the air on the cell's upper corner is the slope's own, not the foot of
	# a wall: a level trim there drew the slope as stairs (design bible 12.242).
	var above := tiles.get_cell_atlas_coords(cell + Vector2i.UP)
	if above == TilesetFactory.SLOPE_EAST or above == TilesetFactory.SLOPE_WEST:
		var under := TilesetFactory.under_slope(above, mask, zone)
		if under.x >= 0:
			return under
		mask |= TilesetFactory.NE | TilesetFactory.NW
	return TilesetFactory.ground(mask, cell, _depth(cell), TilesetFactory.has_edges(zone), _blends(cell))


## True if a ground cell draws the blend of its tier and the one above (design
## bible 12.99): the zone's atlas has blends, and the cell stands edge to edge
## with a ground cell of a lighter tier. So a tier ends block by block, not
## along the tile grid.
func _blends(cell: Vector2i) -> bool:
	if not TilesetFactory.has_blends(zone) or not _solid_look.has(cell) or _slope_cells.has(cell):
		return false
	var depth := _depth(cell)
	if depth < 2:
		return false
	for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var n := cell + d
		if _solid_look.has(n) and not _slope_cells.has(n) and _depth(n) < depth:
			return true
	return false


## True if a cell is drawn as a patch tile: the zone's atlas has patches, the
## slow noise is high there, and the cell is inside a wall (solid on all eight
## sides) and not where two tiers blend (design bible 12.99). Outside the room
## the noise alone decides, so a patch runs off-screen.
func _in_patch(cell: Vector2i) -> bool:
	if not TilesetFactory.has_patches(zone) or not TilesetFactory.in_patch(cell):
		return false
	if cell.x < 0 or cell.y < 0 or cell.x >= size_tiles.x or cell.y >= size_tiles.y:
		return true
	if not _solid_look.has(cell) or _slope_cells.has(cell) or _blends(cell):
		return false
	return TilesetFactory.reduce_mask(_ground_mask(cell)) == TilesetFactory.FULL


## Which of a cell's 8 neighbours look like ground. Past the room's edge a cell
## looks as its nearest edge cell does (looks_solid), so a wall beside a door turns
## its lit face to the tunnel the fill carries on outward.
func _ground_mask(cell: Vector2i) -> int:
	var m := 0
	for d: Array in _NEIGHBOURS:
		var n: Vector2i = cell + d[0]
		if looks_solid(n):
			m |= int(d[1])
	return m


func _place(ch: String, cell: Vector2i, grid: Array[String]) -> void:
	var cell_origin := Vector2(cell * TILE)
	var bottom_center := cell_origin + Vector2(TILE * 0.5, TILE)
	var center := cell_origin + Vector2(TILE, TILE) * 0.5
	match ch:
		"#", "u":
			tiles.set_cell(cell, TilesetFactory.SOURCE_ID, _ground_tile(cell))
		"-":
			_one_way[cell] = true
			if _decked.has(cell):
				_unseen_layer().set_cell(cell, TilesetFactory.SOURCE_ID, TilesetFactory.ONE_WAY)
			elif GrownShelf.has(zone):
				# `PlankSupports` draws the whole shelf as one picture (bible 12.281).
				_unseen_layer().set_cell(cell, TilesetFactory.SOURCE_ID, TilesetFactory.ONE_WAY)
				_planks[cell] = true
			else:
				tiles.set_cell(cell, TilesetFactory.SOURCE_ID, TilesetFactory.ONE_WAY)
				_planks[cell] = true
		"\"":
			_ladders[cell] = true
			if cell.y == 0 or grid[cell.y - 1].substr(cell.x, 1) != "\"":
				# The ladder's top is a plank: stand on it, Down to climb back on.
				tiles.set_cell(cell, TilesetFactory.SOURCE_ID, TilesetFactory.ONE_WAY)
				_one_way[cell] = true
		"/":
			tiles.set_cell(cell, TilesetFactory.SOURCE_ID, TilesetFactory.SLOPE_EAST)
		"\\":
			tiles.set_cell(cell, TilesetFactory.SOURCE_ID, TilesetFactory.SLOPE_WEST)
		"`", "'":
			# A haunch (bible 12.78): the vault's slope down into its wall. A zone
			# whose atlas has none (Hearthroot's PixelLab set) lays plain ground.
			if TilesetFactory.has_haunches(zone):
				tiles.set_cell(cell, TilesetFactory.SOURCE_ID, TilesetFactory.HAUNCH_WEST if ch == "`" else TilesetFactory.HAUNCH_EAST)
			else:
				tiles.set_cell(cell, TilesetFactory.SOURCE_ID, _ground_tile(cell))
		"b":
			# A drowned boardwalk: it rises once the Haar Spring flows.
			if GameState.flag(Fog.SPRING_FLAG):
				tiles.set_cell(cell, TilesetFactory.SOURCE_ID, TilesetFactory.ONE_WAY)
				_one_way[cell] = true
		"%":
			_place_secret(cell)
		"i":
			_place_phantom(cell)
		"f":
			_falls[cell] = true
		"v":
			_drifts[cell] = true
		">":
			_winds_east[cell] = true
		"<":
			_winds_west[cell] = true
		"a":
			_water[cell] = true
		"+":
			_seals[cell] = true
		"~":
			if _amber_on():
				# The restored spring hardens the Heartwood's sap into walkable amber.
				tiles.set_cell(cell, TilesetFactory.SOURCE_ID, TilesetFactory.AMBER)
				_amber_cells[cell] = true
			else:
				_sap_cells[cell] = true
		"^":
			_spawn(Spikes.new(), bottom_center)
		"@":
			_spawn(BouncePod.new(), bottom_center)
		"r":
			_spawn(StrideSeed.new(), center)
		"o":
			var bulb := ThornBulb.new()
			var wall := func(c: Vector2i) -> bool: return _char_at(grid, c) in THORN_HOLDS
			bulb.anchor = ThornBulb.anchor_for(cell, wall)
			if bulb.anchor != Vector2i.ZERO:
				for d: Vector2i in ThornBulb.along(bulb.anchor):
					if _char_at(grid, cell + d) == "o" and ThornBulb.anchor_for(cell + d, wall) == bulb.anchor:
						bulb.links.append(d)
			_spawn(bulb, center)
		"C":
			var block := CrackedBlock.new()
			if zone != "gym" and zone != "":
				# In the real world a broken wall stays broken.
				block.respawns = false
				block.persist_id = _pickup_id(cell)
				if GameState.is_collected(block.persist_id):
					block.free()
					return
			_spawn(block, center)
		"E":
			_spawn(TrainingDummy.new(), bottom_center)
		"M":
			_spawn_enemy(Blinkhop.new(), bottom_center)
		"H":
			_spawn_enemy(Hornet.new(), center)
		"D":
			_spawn_enemy(RotDwarf.new(), bottom_center)
		"T":
			_spawn_enemy(SapSpitter.new(), bottom_center)
		"U":
			_spawn_enemy(GrubLump.new(), center)
		"I":
			_spawn_enemy(IronDwarf.new(), bottom_center)
		"B":
			_spawn_enemy(GearBat.new(), center)
		"K":
			_spawn_enemy(MinecartRider.new(), bottom_center)
		"A":
			_spawn_enemy(LanternGhost.new(), center)
		"V":
			_spawn_enemy(BogPuffcap.new(), bottom_center)
		"p":
			_spawn_enemy(DrownedDwarf.new(), bottom_center)
		"m":
			_spawn_enemy(LeafMantis.new(), bottom_center)
		"!":
			_spawn_enemy(BarkKnight.new(), bottom_center)
		";":
			_spawn_enemy(SeedBomber.new(), center)
		"?":
			_spawn_enemy(MarshHag.new(), bottom_center)
		"t":
			_spawn_enemy(ThunderBeetle.new(), bottom_center)
		"y":
			_spawn_enemy(StormHarpy.new(), center)
		"]":
			_spawn_enemy(SpireSentinel.new(), bottom_center)
		"q":
			_spawn_enemy(CrystalDwarf.new(), bottom_center)
		"e":
			_spawn_enemy(ShadeKnight.new(), bottom_center)
		"j":
			_spawn_enemy(ClockworkHound.new(), bottom_center)
		"s":
			_spawn_enemy(GlassSlug.new(), bottom_center)
		"l":
			# A Spring Eel, in a cell of the water it never leaves.
			_water[cell] = true
			_spawn_enemy(SpringEel.new(), center)
		")":
			_spawn_enemy(SiltAdder.new(), center)
		"R":
			var gate := RootGate.new()
			_spawn(gate, center)
			if root_gates_open():
				gate.retract(true)
		"Q":
			_spawn(FlueDamper.new(), center)
		"|":
			_spawn(StrideVeil.new(), center)
		"Y":
			var curtain := MistCurtain.new()
			curtain.flag_id = "curtain:" + id
			_spawn(curtain, center)
		"c":
			var conduit := Conduit.new()
			if not header.has("boss"):
				# A boss room's conduits are part of the fight and wake afresh each time.
				conduit.flag_id = "conduit:%s:%d,%d" % [id, cell.x, cell.y]
				conduit.room_flag = "conduits:" + id
			_spawn(conduit, bottom_center)
		"k":
			var cgate := ConduitGate.new()
			cgate.flag_id = "conduits:" + id
			_spawn(cgate, center)
		"w":
			var bramble := BrambleWall.new()
			bramble.persist_id = _pickup_id(cell)
			_spawn(bramble, center)
			if GameState.is_collected(bramble.persist_id):
				bramble.set_burnt()
		"Z":
			var seal := FireSeal.new()
			seal.flag_id = "seal:" + id
			_spawn(seal, center)
		"[":
			# A cracked stone seal: only a Lithic Fracture cast breaks it, and it
			# only ever hides an optional cache. It stays broken once shattered.
			var stone := StoneSeal.new()
			stone.persist_id = _pickup_id(cell)
			_spawn(stone, center)
		"N":
			var heart := RootHeart.new()
			heart.room = self
			heart.struck = root_gates_open()
			_spawn(heart, bottom_center)
		"S":
			_spawn(SaveShrine.new(), bottom_center)
		"J", "g":
			var door_id := _pickup_id(cell)
			if not GameState.is_collected(door_id):
				var key_door := KeyDoor.new()
				key_door.persist_id = door_id
				if ch == "g":
					# Vorrhallow's upper gate: Skyrend's Sky Key opens it.
					key_door.kind = "sky"
				elif _locks.has(cell):
					key_door.kind = _locks[cell]
				_spawn(key_door, bottom_center)
		"$":
			var chest := Chest.new()
			chest.pickup_id = _pickup_id(cell)
			chest.zone = zone
			chest.value = _chest_gold.get(cell, int(header.get("chest_gold", "100")))
			_spawn(chest, bottom_center)
		"G", "X", "O", "d", "h", "n", "z", "L", "W", "F", "*", "&", "{", "(", "}", ":":
			var item_id := _pickup_id(cell)
			if not GameState.is_collected(item_id):
				var item := ItemPickup.new()
				item.kind = ItemPickup.KIND_BY_CHAR[ch]
				item.pickup_id = item_id
				_spawn(item, center)
		"x":
			var vein := LightVein.new()
			# Once the core is starved its veins stay dark.
			vein.is_cut = GameState.flag("boss:everbloom_veins")
			_spawn(vein, center)
		"P":
			spawn_position = bottom_center


## True where row `y` is in the room and open all the way across under `box`.
func _open_row(box: Rect2i, y: int) -> bool:
	if y >= size_tiles.y:
		return false
	for x in range(box.position.x, box.end.x):
		if _solid_look.has(Vector2i(x, y)) or _one_way.has(Vector2i(x, y)):
			return false
	return true


## Each connected block of `f` cells becomes one Waterfall over its bounding box.
func _place_falls() -> void:
	for box in _blocks(_falls):
		var fall := Waterfall.new()
		fall.cells = box
		fall.roofed = _solid_look.has(box.position + Vector2i.UP)
		fall.stone = func(c: Vector2i) -> bool: return _solid_look.has(c)
		# On down through a pit's spikes to its floor.
		while fall.below < 3 and _open_row(box, box.end.y + fall.below):
			fall.below += 1
		add_child(fall)
	if not _ladders.is_empty():
		var ladders := Ladders.new()
		ladders.cells = _ladders
		ladders.style = Ladders.STYLES.get(zone, "wood")
		ladders.stone = func(c: Vector2i) -> bool: return _solid_look.has(c)
		add_child(ladders)
	for box in _blocks(_drifts):
		var drift := GravityDrift.new()
		drift.cells = box
		add_child(drift)
	for pair: Array in [[_winds_east, 1], [_winds_west, -1]]:
		for box in _blocks(pair[0]):
			var wind := WindCurrent.new()
			wind.cells = box
			wind.drawn_dir = pair[1]
			add_child(wind)
	if not _water.is_empty():
		var water := SwimWater.new()
		water.cells = _water
		for c: Vector2i in _water:
			if _solid_look.has(c + Vector2i.UP):
				water.roofed[c] = true
		water.stone = _square_stone()
		add_child(water)
	if header.has("tide"):
		_place_tide(int(header.tide))
	for box in _blocks(_seals):
		var seal := HeartSeal.new()
		seal.cells = box
		seal.persist_id = _pickup_id(box.position)
		add_child(seal)


## The cells of square stone (no slopes): what water laps and darkens (12.97).
func _square_stone() -> Dictionary:
	var out := {}
	for c: Vector2i in _solid_look:
		if not _slope_cells.has(c):
			out[c] = true
	return out


## Standing water (design bible 4.4): from row `row` down to the first tile
## in every column open at that row.
func _place_tide(row: int) -> void:
	tide = Tide.new()
	tide.row = row
	tide.stone = _square_stone()
	for x in size_tiles.x:
		var y := row
		while y < size_tiles.y and tiles.get_cell_source_id(Vector2i(x, y)) == -1:
			tide.cells[Vector2i(x, y)] = true
			y += 1
	add_child(tide)


## The bounding boxes of each connected block of `cells`.
func _blocks(cells: Dictionary) -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	var seen := {}
	for start: Vector2i in cells:
		if seen.has(start):
			continue
		var box := Rect2i(start, Vector2i.ONE)
		var todo: Array[Vector2i] = [start]
		seen[start] = true
		while not todo.is_empty():
			var c: Vector2i = todo.pop_back()
			box = box.merge(Rect2i(c, Vector2i.ONE))
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if cells.has(c + d) and not seen.has(c + d):
					seen[c + d] = true
					todo.append(c + d)
		out.append(box)
	return out


## A hidden plank: a one-way platform that is always there but drawn only
## faintly, and only for a player carrying the Seer's Lens (design bible A7).
func _place_phantom(cell: Vector2i) -> void:
	if phantoms == null:
		phantoms = TilesetFactory.layer(zone)
		phantoms.name = "Phantoms"
		phantoms.modulate.a = 0.0
		add_child(phantoms)
	phantoms.set_cell(cell, TilesetFactory.SOURCE_ID, TilesetFactory.ONE_WAY)
	_one_way[cell] = true


## Lays a shade on the secret's cover, so the two fade as one. The cover's tiles are
## drawn at the render density and the layer is scaled down to fit; a shade is drawn in
## world pixels, so it takes that scale back off (design bible 12.209, pass 787). Until
## then it stood at half its size, halfway to the room's corner: a dark square in the sky.
func _lay_on_cover(shade: Node2D) -> void:
	shade.scale = Vector2.ONE / secrets.scale
	secrets.add_child(shade)


func _place_secret(cell: Vector2i) -> void:
	if secrets == null:
		secrets = TilesetFactory.layer(zone, false)
		secrets.name = "Secrets"
		secrets.z_index = 3
		add_child(secrets)
	secrets.set_cell(cell, TilesetFactory.SOURCE_ID, _ground_tile(cell))
	_secret_cells[cell] = true


func _pickup_id(cell: Vector2i) -> String:
	return "%s:%d,%d" % [id, cell.x, cell.y]


func _spawn(node: Node2D, pos: Vector2) -> void:
	node.position = pos
	add_child(node)


func _spawn_enemy(enemy: Enemy, pos: Vector2) -> void:
	# `calm: flag`: once the flag is set the room is a town again, and its foes
	# are gone (the Drowned Market after Thane Vorrund falls, pass 159).
	if header.has("calm") and GameState.flag(String(header.calm)):
		enemy.free()
		return
	_foes += 1
	enemy.respawn_time = float(header.get("enemy_respawn", "0"))
	# Everything that lives in the Everbloom is grown through with its crystal.
	enemy.corrupted = str(header.get("corrupted", "true" if zone == "evercrown" else "false")) == "true"
	_spawn(enemy, pos)


## A town: people live here and no foe or boss does (a calm room counts once
## its flag is set). The hero's hood is down in one.
func is_town() -> bool:
	return _people > 0 and _foes == 0 and not header.has("boss")


## Puts back the gold purse dropped in this room on the last death.
func _restore_purse() -> void:
	var purse: Dictionary = GameState.data.get("purse", {})
	if id == "" or purse.get("room", "") != id:
		return
	var bag := GoldPurse.new()
	bag.value = int(purse.value)
	_spawn(bag, Vector2(float(purse.x), float(purse.y)))


## What holds water at its side or under it: stone, a slope, a board, and a door
## (the water goes on through it into the next room).
static func holds_water(ch: String) -> bool:
	return ch in WATER_HOLDS or ch.is_valid_int()


const WATER_HOLDS := ["#", "-", "%", "u", "/", "\\", "`", "'"]


## The open cells inside a room's swim water (design bible 12.142): under water
## and walled at each side and under by water or by what holds it. The room
## fills them, so nothing set in the water stands in a dry pocket. It grows down
## from the water first (sides held), then lets go of any cell left open at a
## side or under, or under one let go, so a pocket two cells deep fills whole.
static func water_holes(grid: Array[String], water: Dictionary) -> Array[Vector2i]:
	if water.is_empty():
		return []
	var wet := water.duplicate()
	var added := {}
	var at := func(c: Vector2i) -> String:
		if c.y < 0 or c.y >= grid.size() or c.x < 0 or c.x >= grid[c.y].length():
			return "#"
		return grid[c.y][c.x]
	var held := func(c: Vector2i) -> bool: return wet.has(c) or Room.holds_water(at.call(c))
	var changed := true
	while changed:
		changed = false
		for y in grid.size():
			for x in grid[y].length():
				var c := Vector2i(x, y)
				if wet.has(c) or Room.holds_water(at.call(c)) or not wet.has(c + Vector2i.UP):
					continue
				if held.call(c + Vector2i.LEFT) and held.call(c + Vector2i.RIGHT):
					wet[c] = true
					added[c] = true
					changed = true
	changed = true
	while changed:
		changed = false
		for c: Vector2i in added.keys():
			var keep: bool = wet.has(c + Vector2i.UP)
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
				keep = keep and held.call(c + d)
			if not keep:
				wet.erase(c)
				added.erase(c)
				changed = true
	var out: Array[Vector2i] = []
	for c: Vector2i in added:
		out.append(c)
	return out


## The swim water's cells whose side or floor stands open (design bible 12.142): a
## wall of water held up by nothing. A room should have none.
static func unheld_water(grid: Array[String], water: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c: Vector2i in water:
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
			var n := c + d
			var ch := "#" if n.y < 0 or n.y >= grid.size() or n.x < 0 or n.x >= grid[n.y].length() else grid[n.y][n.x]
			if not water.has(n) and not Room.holds_water(ch):
				out.append(c)
				break
	return out


func _char_at(grid: Array[String], cell: Vector2i) -> String:
	if cell.y < 0 or cell.y >= grid.size() or cell.x < 0 or cell.x >= grid[cell.y].length():
		return "."
	return grid[cell.y][cell.x]


func _add_label(spec: String) -> void:
	var parts := spec.split(",", true, 2)
	if parts.size() < 3:
		return
	var label := Label.new()
	label.text = parts[2].strip_edges()
	label.position = Vector2(int(parts[0]) * TILE, int(parts[1]) * TILE)
	label.add_theme_font_size_override("font_size", 8)
	label.add_theme_color_override("font_color", Color("d8cfb4"))
	label.add_theme_color_override("font_outline_color", Color("1d1a2b"))
	label.add_theme_constant_override("outline_size", 2)
	label.z_index = -2
	add_child(label)


func pixel_rect() -> Rect2:
	return Rect2(Vector2.ZERO, Vector2(size_tiles * TILE))


func cell_at(world_pos: Vector2) -> Vector2i:
	return Vector2i(floori(world_pos.x / TILE), floori(world_pos.y / TILE))


## Each run of `=` tiles is a dry basin's water line; its mud bed (`u`) lies
## below it. See DryBasin.
func _place_basins(grid: Array[String]) -> void:
	for y in grid.size():
		var x := 0
		while x < grid[y].length():
			if grid[y][x] != "=":
				x += 1
				continue
			var start := x
			while x < grid[y].length() and grid[y][x] == "=":
				x += 1
			var bed := y + 1
			while bed < grid.size() and _char_at(grid, Vector2i(start, bed)) != "u":
				bed += 1
			var basin := DryBasin.new()
			basin.room = self
			basin.x0 = start
			basin.x1 = x - 1
			basin.water_row = y
			basin.bed_row = bed
			if header.has("boss"):
				# A boss arena's basins are part of the fight: dry again on every
				# try, and full for good once the boss is beaten.
				basin.start_full = GameState.flag("boss:" + str(header.boss))
			else:
				basin.flag_id = "basin:%s:%d" % [id, start]
			add_child(basin)


## A filled basin's raft: the `=` row from x0 to x1 becomes a one-way platform.
func float_raft(x0: int, x1: int, row: int) -> void:
	for x in range(x0, x1 + 1):
		var cell := Vector2i(x, row)
		tiles.set_cell(cell, TilesetFactory.SOURCE_ID, TilesetFactory.ONE_WAY)
		_one_way[cell] = true


## How many cells of floor run on from a chest to each side (bible 12.114),
## at most `SEAT_CELLS`: a cell counts while it is open and the cell under it is
## a flat top (ground or a plank), not a slope or a gap.
const SEAT_CELLS := 3


func _seat_chests() -> void:
	for n in get_children():
		if n is Chest:
			var chest: Chest = n
			var cell := cell_at(chest.position - Vector2(0, TILE * 0.5))
			chest.reach_left = Chest.HALF_CELL + 2 * Chest.HALF_CELL * floor_run(cell, -1)
			chest.reach_right = Chest.HALF_CELL + 2 * Chest.HALF_CELL * floor_run(cell, 1)


## How many open cells with a flat top under them run on from `cell` in
## direction `dx` (at most `SEAT_CELLS`).
func floor_run(cell: Vector2i, dx: int) -> int:
	var n := 0
	while n < SEAT_CELLS:
		var c := cell + Vector2i(dx * (n + 1), 0)
		var under := c + Vector2i.DOWN
		if _solid_look.has(c) or _slope_cells.has(c) or _one_way.has(c):
			break
		var flat := (_solid_look.has(under) and not _slope_cells.has(under)) or _one_way.has(under)
		if not flat:
			break
		n += 1
	return n


## How hard this room's foes and guardians hit (CombatTuning.ZONE_THREAT,
## design bible 5.5; a boss's arena too since pass 196).
func threat() -> float:
	return float(CombatTuning.ZONE_THREAT.get(zone, 1.0))


## True if the tile under `world_pos` is solid ground (not a one-way platform).
func is_solid_at(world_pos: Vector2) -> bool:
	var cell := cell_at(world_pos)
	if tiles.get_cell_source_id(cell) == -1:
		return false
	var coords := tiles.get_cell_atlas_coords(cell)
	if TilesetFactory.is_slope(coords):
		var local := world_pos - Vector2(cell * TILE)
		# A haunch is solid above its diagonal (bible 12.78).
		if coords == TilesetFactory.HAUNCH_WEST:
			return local.y <= TILE - local.x
		if coords == TilesetFactory.HAUNCH_EAST:
			return local.y <= local.x
		# A floor slope is solid below it.
		var floor_y := TILE - local.x if coords == TilesetFactory.SLOPE_EAST else local.x
		return local.y >= floor_y
	return coords != TilesetFactory.ONE_WAY


## True if `world_pos` is on a ladder (bible 6.11).
func is_ladder_at(world_pos: Vector2) -> bool:
	return _ladders.has(cell_at(world_pos))


## The x of the middle of the ladder at `world_pos`.
func ladder_x(world_pos: Vector2) -> float:
	return (cell_at(world_pos).x + 0.5) * TILE


## The y of the top of the ladder at `world_pos` (the top of its highest rung's
## cell, where its plank is), or -INF if there is no ladder there.
func ladder_top(world_pos: Vector2) -> float:
	var cell := cell_at(world_pos)
	if not _ladders.has(cell):
		return -INF
	while _ladders.has(cell + Vector2i.UP):
		cell += Vector2i.UP
	return float(cell.y * TILE)


## The layer of the one-way floors that set pieces draw themselves: it holds, and shows nothing.
func _unseen_layer() -> TileMapLayer:
	if grates == null:
		grates = TilesetFactory.layer(zone)
		grates.name = "Grates"
		grates.modulate.a = 0.0
		add_child(grates)
	return grates


## Lays a one-way floor over the open `cells` for a set piece that draws it itself (the
## Haar Spring's cistern grate; header `grate:`): jump up through it, Down + Jump to
## drop, and it rings as iron underfoot. The room's grid keeps those cells open.
func lay_grate(cells: Array[Vector2i]) -> void:
	_unseen_layer()
	for cell in cells:
		grates.set_cell(cell, TilesetFactory.SOURCE_ID, TilesetFactory.ONE_WAY)
		_one_way[cell] = true
		_grates[cell] = true
	# It holds from this frame on, not the next: someone may be standing there.
	grates.update_internals()
	# And it shows from this frame on: before a fight brings the cistern, a grate that
	# held the hero without being drawn left him standing on air over the pit. Drawn over
	# the cistern's water (`HydraCistern` is at 2), one span per row of cells.
	var rows := {}
	for cell: Vector2i in _grates:
		var r: Vector2i = rows.get(cell.y, Vector2i(cell.x, cell.x))
		rows[cell.y] = Vector2i(mini(r.x, cell.x), maxi(r.y, cell.x))
	var spans: Array[Rect2] = []
	for y: int in rows:
		var r: Vector2i = rows[y]
		spans.append(Rect2(r.x * TILE, y * TILE, (r.y - r.x + 1) * TILE, TILE))
	if grate_drawn == null:
		grate_drawn = Node2D.new()
		grate_drawn.name = "GrateDrawn"
		grate_drawn.z_index = 3
		add_child(grate_drawn)
		grate_drawn.draw.connect(func() -> void:
			for s: Rect2 in grate_spans:
				HydraCistern.draw_grate(grate_drawn, s))
	grate_spans = spans
	grate_drawn.queue_redraw()


func is_one_way_at(world_pos: Vector2) -> bool:
	return _one_way.has(cell_at(world_pos))


## The ground under `world_pos` (a point just below the feet) for footsteps:
## "stone", "moss", "mud", "plank", "iron", "sap" or "wade" (standing water),
## or "" in mid-air.
func surface_at(world_pos: Vector2) -> String:
	if is_sap_at(world_pos + Vector2(0, -TILE * 0.5)):
		return "sap"
	if _grates.has(cell_at(world_pos)):
		return "iron"
	if is_one_way_at(world_pos):
		return "plank"
	if tide != null and tide.has_point(world_pos + Vector2(0, -TILE * 0.5)):
		# Wading Vorrhallow's standing water (its own slosh since pass 262).
		return "wade"
	var cell := cell_at(world_pos)
	if tiles.get_cell_source_id(cell) == -1:
		return ""
	return str(header.get("surface", ZONE_SURFACES.get(zone, "stone")))


## True if `world_pos` is inside a fake wall (a secret passage).
func is_secret_at(world_pos: Vector2) -> bool:
	return _secret_cells.has(cell_at(world_pos))


## True if `world_pos` is inside a sap pool (slows the player).
func is_sap_at(world_pos: Vector2) -> bool:
	return _sap_cells.has(cell_at(world_pos))


## A Sap Spitter's glob lands: a puddle of sap, up to three tiles wide, on the
## floor around `world_pos`, that slows like a pool and dries after `seconds`.
## Returns the cells it covered (none in mid-air or where sap already is).
func splash_sap(world_pos: Vector2, seconds: float) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var at := cell_at(world_pos)
	for dx in [0, -1, 1]:
		var c: Vector2i = at + Vector2i(dx, 0)
		if _sap_cells.has(c) or tiles.get_cell_source_id(c) != -1 or not is_solid_at(Vector2(c + Vector2i.DOWN) * TILE + Vector2(8, 8)):
			continue
		_sap_cells[c] = true
		out.append(c)
	if out.is_empty():
		return out
	_sap_pool()
	get_tree().create_timer(seconds, false).timeout.connect(func() -> void:
		for c in out:
			_sap_cells.erase(c))
	return out


func _sap_pool() -> SapPool:
	if _sap_node == null:
		_sap_node = SapPool.new()
		_sap_node.cells = _sap_cells
		add_child(_sap_node)
	return _sap_node


## True when the header asks for the wide camera (`camera: wide`, design bible 6.7).
func wide_camera() -> bool:
	return str(header.get("camera", "")) == "wide"
