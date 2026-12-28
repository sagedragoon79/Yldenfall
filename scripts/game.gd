extends Node2D
## Entry point: builds the pixel-art viewport, the World (rooms, player,
## camera) and the UI layer (HUD, dialog box, map, fades).
##
## The world renders into a SubViewport at 962x542 world pixels (one spare
## pixel per side) times GameCamera.DETAIL, shown upscaled with sharp
## bilinear filtering (shaders/sharp_pixels.gdshader) and shifted by the
## camera's sub-pixel remainder, so scrolling is smooth while pixels stay
## crisp. The UI draws in the main viewport at native resolution, laid out at
## UI_SIZE and scaled up by UI_SCALE so it keeps its size on screen.
##
## Command-line options after `--`:
## With no options it shows the title menu (continue or new game).
##   --room=ID|PATH             start a fresh game in a room: an id like "hearthroot/plaza",
##                              "gym/gym" for the movement gym, or a .room path
##   --continue                 load the journey last rested in and skip the title
##   --journeys                 with --title: open the three flasks (--cursor=N focuses one)
##   --shot=PATH                save a screenshot and quit
##   --shot-frames=N            frames to wait before the screenshot (default 30)
##   --shot-at=X,Y              place the player at tile X,Y first
##   --shot-climb=1|-1          hold Up (1) or Down (-1) from the start, to climb a ladder
##   --shot-pogo                play a simple pogo hand: run right, jump off edges, strike down
##                              whenever falling (as the Ring of Thorns test does)
##   --shot-attack=N            press Attack every N frames (a sword combo, for captures)
##   --film=DIR                 save every frame up to --shot-frames as DIR/0000.png ... (with
##                              --film-every=N, every Nth), for animated captures
##   --map[=RIGHT,DOWN,ZOOM]    open the map before the screenshot, panned and zoomed
##   --walked=ZONE,...          mark those zones' rooms walked ("all" for every room)
##   --say=NPC                  open the dialog box on that NPC's lines (data/npcs.json)
##   --open=shop:ID|ringreader|trials|title|skills|pause|options|controls|journey|equipment|inventory
##                              (title: the nearest Ringreader names your rank; pair with --xp)
##   --xp=N                     earn N experience first
##                              open a menu before the screenshot
##   --cursor=N                 with --open: put the menu's cursor on row N
##   --carry=A,B                carry rings (elf), keys (copper_key) and shards (potion_shard), for screenshots
##   --feel=lab|lab-b           start on a feel lab setting (F8 cycles the game's, lab A, lab B)
##   --gold=N                   start with N gold (for screenshots)
##   --dye=ID                   wear a cloak dye (data/items.json, kind "dye")
##   --hair=ID                  color the hair (PlayerVisual.HAIR, e.g. copper)
##   --armor=ID                 wear an armor (data/items.json, kind "armor"), and its body set
##   --wear=A,B                 own and wear gear (blades, armor, shields, helmets), e.g. for --open=equipment
##   --throw=ID                 have the Rune Dagger and all you can carry of a counted thrown weapon (hawthorn_spikes)
##   --hp=N                     start with N health (for screenshots)
##   --ointments=N, --use-ointment   carry N Barkbalms, and rub one on
##   --reflect                  fling a Warding Shield shot of sap-light from in front of the player
##   --drops                    drop a loaf of bread, a mana orb, a poison flask, a War Glove and an Barkbalm ahead of the player
##   --coins                    lay a 1, 5, 25 and 100 gold coin ahead of the player (pass 199)
##   --glove                    wear a War Glove (a rare drop) from the start
##   --shot-thrust=N            thrust (the Blade skill) on frame N
##   --wyrm-drawn               the Haar Wyrm's code-drawn heads and necks, in place of its skeleton (WyrmRig), to compare
##   --wyrm-seed=N              the Haar Wyrm's breaths in the same order every run (to film the two side by side)
##   --storm-at=T               start Carillon's storm clock at T seconds, so a capture can catch a stroke of lightning (RainLanding)
##   --wyrm-reel                walk the Haar Wyrm through every state for a film: a doused head, the rage,
##                              a head falling limp, and its death
##                              (the hero stands on the cistern's grate, and drops through it for each breath)
##   --wyrm-reel=fog            instead, a third of water and a whole round: he rides the fog out under the
##                              grate, then jumps out and strikes up at the middle head as it sags
##   --wyrm-reel=pipes          instead, each head rearing as its pipe fills, then, with the fog head
##                              dead, a third of the cistern steaming away on its own
##   --wyrm-reel=turn           instead, set the hero down across the floor from west to east and back, so
##                              the heads turn through their views to watch him
##   --damage-numbers           show damage numbers (the option) for this run
##   --poisoned                 start poisoned
##   --flags=A,B                set world flags first, e.g. spring:heartwood
##   --trial=ID[,SECONDS]       run that Ringreader Trial's clock from here (SECONDS on it), e.g. walls,12.3
##                              on its own (no --room) it also runs the trial: its room, its start marker and
##                              the abilities its course is built for, as the Ringreader would hand them over
##   --rush=N[,SECONDS]         be on boss N (from 0) of a boss rush begun at the Ringreader (SECONDS on its clock)
##   --practice[=N]             show the title's Boss practice row (development); =N starts guardian N's practice
##                              (=list: the list, =report: a made-up report, for screenshots)
##   --title                    with --shot: capture the title screen
##   --boss-hp=F                set a boss's health to fraction F when it appears
##   --conduits=N               wake every conduit in the room at frame N (Skyrend's grounding)
##   --cast=SPELL               learn SPELL and cast it on frame 10 (e.g. fire)
##   --glide=FRAME              glide with Feather Fall from FRAME on, drifting right
##   --dash=FRAME               dash right on this frame (Elven Stride)
##   --ending=SECONDS[,PART]    play the ending on frame 2 and run it SECONDS in (PART:
##                              epilogue, credits or thanks to start there)
##   --secret                   with --ending: the secret ending (no deaths, the Elven Plate)

const NEW_GAME_ROOM := "hearthroot/west_gate"
## The three journeys' save slots (Sean, 2026-10-31; bible 14). The title shows
## them as three flasks, never by number.
const SAVE_SLOTS := [1, 2, 3]
const BASE_SIZE := Vector2i(GameCamera.VIEW)
const MARGIN := 1
## The UI is laid out at the old 640x360 view and scaled up to fill the 960x540
## one, so the HUD, menus and screens keep the size they had (Sean, 2026-11-29).
const UI_SIZE := Vector2(640, 360)
const UI_SCALE := 1.5
## The title menu sits under the logo.
const TITLE_PANEL := Rect2(190, 140, 260, 212)
## The title's boss practice row (with --practice).
const PRACTICE_ROW := "Boss practice"
## The practice list and its reports: taller than the shops' panel.
const PRACTICE_PANEL := Rect2(130, 16, 380, 328)

var view: SubViewport
var display: Sprite2D
var world: World
var hud: GameHud
var dialog: DialogBox
var map_screen: MapScreen
var menu: ListMenu
var title_screen: TitleScreen
var picker: SlotPicker
var ending: EndingScreen
var fader: ColorRect
var debug_hud: DebugHud
## Which movement the hero is on (set_feel): 0 the game's (lab A since 2026-12-10),
## 1 lab B. And the lab's tag on screen.
var feel := 0
var _feel_tag: Label

var room: Room:
	get: return world.room if world else null
var player: Player:
	get: return world.player if world else null
var camera: GameCamera:
	get: return world.camera if world else null

var _args := {}
var _cistern_filled := false
var _frames := 0


func _ready() -> void:
	# The game node keeps running while paused (map, menus); the world does not.
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.bring_old_saves()
	Settings.load_settings()
	Settings.apply()
	for arg in OS.get_cmdline_user_args():
		var kv := arg.trim_prefix("--").split("=", true, 1)
		_args[kv[0]] = kv[1] if kv.size() > 1 else ""
	if _args.has("damage-numbers"):
		Settings.damage_numbers = true
	# Trial (pass 498): draw Carillon's rain from the PixelLab sheet for this capture.
	World.sheet_rain_trial = _args.has("sheet-rain")
	# Trial (pass 529): force the code or the sheet hit spark for a capture.
	HitSpark.trial = String(_args.get("spark-look", ""))
	SlashFx.trial = String(_args.get("slash-look", ""))

	view = SubViewport.new()
	view.size = (BASE_SIZE + Vector2i(MARGIN, MARGIN) * 2) * GameCamera.DETAIL
	view.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	view.snap_2d_transforms_to_pixel = true
	view.snap_2d_vertices_to_pixel = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(view)

	display = Sprite2D.new()
	display.texture = view.get_texture()
	display.centered = false
	display.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var sharp := ShaderMaterial.new()
	sharp.shader = load("res://shaders/sharp_pixels.gdshader")
	display.material = sharp
	display.position = -Vector2(MARGIN, MARGIN)
	display.scale = Vector2.ONE / GameCamera.DETAIL
	add_child(display)

	var ui_layer := CanvasLayer.new()
	ui_layer.layer = 5
	add_child(ui_layer)
	# Every UI node anchors to this 640x360 frame, scaled to the view.
	var ui := Control.new()
	ui.name = "UI"
	ui.size = UI_SIZE
	ui.scale = Vector2.ONE * UI_SCALE
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(ui)
	hud = GameHud.new()
	ui.add_child(hud)
	dialog = DialogBox.new()
	ui.add_child(dialog)
	title_screen = TitleScreen.new()
	title_screen.visible = false
	ui.add_child(title_screen)
	picker = SlotPicker.new()
	picker.slots = SAVE_SLOTS
	ui.add_child(picker)
	menu = ListMenu.new()
	ui.add_child(menu)
	map_screen = MapScreen.new()
	ui.add_child(map_screen)
	ending = EndingScreen.new()
	ending.visible = false
	ending.finished.connect(_end_of_ending)
	ui.add_child(ending)
	GameState.ending_started.connect(_play_ending)
	fader = ColorRect.new()
	fader.color = Color(0.07, 0.06, 0.11, 0.0)
	fader.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fader.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(fader)

	PlayerVisual.forced = _args.get("shot-pose", "")
	HaarWyrm.use_rig = not _args.has("wyrm-drawn")
	HaarWyrm.seed_with = int(_args.get("wyrm-seed", "0"))
	RainLanding.clock_from = float(_args.get("storm-at", "0"))
	if _args.has("room"):
		var room_id: String = _args["room"]
		if room_id.begins_with("res://"):
			room_id = room_id.trim_prefix("res://levels/").trim_suffix(".room")
		var at := Vector2.INF
		if _args.has("shot-at"):
			var xy: PackedStringArray = _args["shot-at"].split(",")
			at = Vector2(int(xy[0]) * Room.TILE + 8, int(xy[1]) * Room.TILE + 16)
		GameState.new_game()
		for flag: String in String(_args.get("flags", "")).split(",", false):
			GameState.set_flag(flag)
		_start(room_id, at)
	elif _args.has("trial") and not Trials.find(String(_args["trial"]).split(",")[0]).is_empty():
		# Run a trial from the command line, standing in for the walk to the Ringreader:
		# its own room, its start marker, and the abilities its course is built for
		# (Trials.LIST `needs`), so a course can be played without a save that has them.
		var trial := Trials.find(String(_args["trial"]).split(",")[0])
		GameState.new_game()
		for flag: String in String(_args.get("flags", "")).split(",", false):
			GameState.set_flag(flag)
		for a: String in trial.get("needs", ["glove"]):
			GameState.data.abilities[a] = true
		_start(String(trial.room), Trials.start_pos(FileAccess.get_file_as_string(World.room_path(String(trial.room)))))
	elif String(_args.get("practice", "")).is_valid_int():
		_practice_fight(clampi(int(_args["practice"]), 0, BossRush.ORDER.size() - 1))
	elif _args.get("practice", "") == "list":
		# Screenshots: the practice list.
		_title()
		_practice_list(int(_args.get("cursor", "0")))
	elif _args.get("practice", "") == "report":
		# Screenshots: a made-up report for the Haar Wyrm.
		BossPractice.begin(4)
		var s := BossPractice.stats.duplicate(true)
		BossPractice.abandon()
		s.merge({"result": "lost", "time": 151.4, "boss_left": 0.38, "dealt": 412, "landed": 37, "taken": 168, "hits_taken": 9,
			"by_attack": {"HaarWyrm: geyser head lunge": 4, "HydraGeyser": 3, "HydraFog": 2}, "flasks": 2, "mp": 90.0, "spells": 6,
			"parries": 3, "guards": 2, "dashes": 14, "dodged": 2}, true)
		_title()
		_practice_report(s)
	elif _args.has("continue") and latest_slot() > 0 and GameState.load_game(latest_slot()):
		_continue()
	elif _args.has("shot") and not _args.has("title"):
		GameState.new_game()
		_start(NEW_GAME_ROOM)
	else:
		_title()
		if _args.has("journeys"):
			# Screenshots: the three flasks, one focused.
			menu.close()
			_journeys()
			if _args.has("cursor"):
				picker.cursor = clampi(int(_args["cursor"]), 0, SAVE_SLOTS.size() - 1)


## The journey last rested in (the newest save), or 0 when no flask holds one.
func latest_slot() -> int:
	var best := 0
	var newest := -1
	for slot: int in SAVE_SLOTS:
		var t := GameState.slot_time(slot)
		if t > 0 and t >= newest and not GameState.read_slot(slot).is_empty():
			newest = t
			best = slot
	return best


## Title menu: the three journeys (as flasks), the options, or quit.
func _title() -> void:
	var any := false
	for slot: int in SAVE_SLOTS:
		any = any or GameState.has_save(slot)
	title_screen.visible = true
	menu.panel = TITLE_PANEL
	Music.play("title")
	# Boss practice (Sean, 2026-11-24) is a development tool: its row shows
	# only when the game is launched with --practice.
	var practice := _args.has("practice")
	var rows := func() -> Array:
		var out := [
			{"label": "Journeys", "detail": "Three flasks, a journey in each. Take one up, or begin anew in an empty one." if any else "Three empty flasks. Choose one to begin a journey."},
			{"label": "Options", "detail": Menus.OPTIONS_DETAIL},
			{"label": "Controls", "detail": Menus.CONTROLS_DETAIL},
			{"label": "Quit", "detail": ""},
		]
		if practice:
			out.insert(1, {"label": PRACTICE_ROW, "detail": "Development: fight any guardian with the kit you would have then. Nothing is saved."})
		return out
	var pick := func(i: int) -> void:
		var label := String(menu.rows[i].label)
		match label:
			"Journeys":
				menu.close()
				_journeys()
			PRACTICE_ROW:
				_practice_list()
			"Options":
				Menus.open_options(get_tree(), _title_on.bind(i))
			"Controls":
				Menus.open_controls(get_tree(), _title_on.bind(i))
			"Quit":
				get_tree().quit()
	menu.open("A wanderer returns", "The Ylden's springs have run dry.", rows, pick)
	menu.cursor = 0


## Boss practice (BossPractice; --practice): the guardians, in the rush's order.
func _practice_list(at := 0) -> void:
	title_screen.visible = true
	menu.panel = ListMenu.PANEL
	Music.play("title")
	var count := BossRush.ORDER.size()
	var rows := func() -> Array:
		var out := []
		for i in count:
			out.append({"label": BossPractice.boss_name(BossPractice.boss_at(i)), "detail": BossPractice.kit_line(i)})
		out.append({"label": "Back", "detail": "To the title."})
		return out
	var back := func() -> void:
		_title()
		menu.cursor = 1
	var pick := func(i: int) -> void:
		if i >= count:
			back.call()
			return
		menu.close()
		_practice_fight(i)
	menu.open("Boss practice", "Any guardian, with the kit you would have then. Nothing is saved.", rows, pick)
	menu.panel = PRACTICE_PANEL
	menu.on_back = back
	menu.cursor = at


## Wakes at guardian `index`'s arena door with its kit, its practice begun.
func _practice_fight(index: int) -> void:
	_end_world()
	title_screen.visible = false
	menu.panel = ListMenu.PANEL
	get_tree().paused = false
	GameState.new_game()
	BossPractice.running = true
	BossPractice.dress(index)
	_start(BossPractice.arena_at(index))
	world.place_at_door(BossRush.ENTRY_DOOR)
	BossPractice.begin(index)
	BossPractice.on_end = _practice_over
	GameState.banner.emit(BossPractice.boss_name(BossPractice.boss_at(index)), "Boss practice")


## A practice fight is over: the report once its banner has shown.
func _practice_over(s: Dictionary) -> void:
	if player != null:
		player.frozen = true
		player.velocity = Vector2.ZERO
	var delay := 0.0 if s.result == "left" else BossPractice.REPORT_DELAY
	get_tree().create_timer(delay, true).timeout.connect(_practice_report.bind(s))


func _practice_report(s: Dictionary) -> void:
	BossPractice.abandon()
	_end_world()
	title_screen.visible = true
	menu.panel = ListMenu.PANEL
	var rows := func() -> Array:
		return BossPractice.report_rows(s)
	var pick := func(i: int) -> void:
		var label := String(menu.rows[i].label)
		if label == "Again":
			menu.close()
			_practice_fight(int(s.index))
		elif label == "Back to the list":
			_practice_list(int(s.index))
	var title := "%s: %s" % [BossPractice.boss_name(String(s.boss)), {"won": "won", "lost": "fallen", "left": "left"}.get(s.result, s.result)]
	menu.open(title, "Added to the practice log (its row says where).", rows, pick)
	menu.panel = PRACTICE_PANEL
	menu.on_back = _practice_list.bind(int(s.index))


## Takes down the world (a practice fight's) and its HUD hooks.
func _end_world() -> void:
	BossPractice.running = false
	if world != null:
		world.queue_free()
		world = null
	if debug_hud != null:
		debug_hud.queue_free()
		debug_hud = null
	hud.player = null
	map_screen.world = null


## Back to the title from Options or Controls, on the row that opened it (pass 467).
func _title_on(row: int) -> void:
	_title()
	menu.cursor = row


## The three flasks (bible 14): take a journey up, or begin one.
func _journeys() -> void:
	title_screen.visible = true
	get_tree().paused = true
	for c: Dictionary in picker.chosen.get_connections():
		picker.chosen.disconnect(c.callable)
	for c: Dictionary in picker.cancelled.get_connections():
		picker.cancelled.disconnect(c.callable)
	picker.chosen.connect(_take_up, CONNECT_ONE_SHOT)
	picker.cancelled.connect(_title, CONNECT_ONE_SHOT)
	picker.open()


func _take_up(slot: int, fresh: bool) -> void:
	if picker.cancelled.is_connected(_title):
		picker.cancelled.disconnect(_title)
	get_tree().paused = false
	title_screen.visible = false
	menu.panel = ListMenu.PANEL
	if not fresh and GameState.load_game(slot):
		_continue()
		return
	GameState.new_game()
	GameState.slot = slot
	_start(NEW_GAME_ROOM)
	if fresh:
		GameState.banner.emit("Hearthroot", "The root town")
	else:
		# Nothing in the flask could be read (pass 109): start over rather than fail.
		GameState.toast.emit("The old journey could not be read. A new one begins.")


func _continue() -> void:
	var at := Vector2(float(GameState.data.save_pos[0]), float(GameState.data.save_pos[1]))
	var room := String(GameState.data.save_room)
	if not World.room_exists(room):
		# A rest in a room this build doesn't have: wake at the new-game spot.
		room = NEW_GAME_ROOM
		at = Vector2.INF
	_start(room, at)
	GameState.toast.emit("Welcome back. %s, rank %s." % [world.room.title, GameState.rank_name()])
	var notice := GameState.take_load_notice()
	if not notice.is_empty():
		GameState.banner.emit(notice[0], notice[1])


## Builds the World in the viewport and hooks the UI to its player.
## Rooms under gym/ give every ability and keep no save data.
func _start(room_id: String, at := Vector2.INF) -> void:
	world = World.new()
	world.use_game_state = not room_id.begins_with("gym/")
	GameState.active = world.use_game_state
	view.add_child(world)
	world.build_catalog()
	world.view_size = Vector2(view.size) / GameCamera.DETAIL
	world.fader = fader
	world.start(room_id, at)
	if _args.has("shot-move"):
		# Screenshots: hold a direction from the start (e.g. to catch a room transition).
		world.player.input.scripted = true
		world.player.input.move_x = int(_args["shot-move"])
	if _args.has("shot-climb"):
		# Screenshots: hold Up (1) or Down (-1) from the start, to climb a ladder.
		world.player.input.scripted = true
		world.player.input.up = int(_args["shot-climb"]) > 0
		world.player.input.down = int(_args["shot-climb"]) < 0
	hud.player = player
	map_screen.world = world
	debug_hud = DebugHud.new()
	debug_hud.player = player
	debug_hud.visible = not world.use_game_state
	add_child(debug_hud)


func _process(_delta: float) -> void:
	_frames += 1
	if camera == null:
		_take_shot()
		return
	# Shift the upscaled world by the camera's fractional position.
	display.position = (-Vector2(MARGIN, MARGIN) - camera.subpixel)
	if _args.has("ending") and _frames == 2:
		var parts: PackedStringArray = String(_args["ending"]).split(",")
		if _args.has("secret"):
			GameState.data.equipment.armor = "elven_plate"
			GameState.data.deaths = 0
		GameState.begin_ending()
		if parts.size() > 1 and parts[1] == "thanks":
			ending.skip()
		elif parts.size() > 1 and parts[1] == "credits":
			ending._to("credits")
		ending.tick(float(parts[0]))
	if _args.has("cast") and _frames == 10:
		var spell := String(_args["cast"])
		player.abilities[spell] = true
		player.equipped_spell = spell
		player.mp = player.max_mp
		player.input.scripted = true
		player.input.spell_pressed = true
	if _args.has("give") and _frames == 2:
		# Screenshots: hand the player abilities (e.g. --give=onyx,glove).
		for a: String in String(_args["give"]).split(","):
			player.abilities[a] = true
	if _args.has("carry") and _frames == 2:
		# Screenshots: rings, keys and shards (e.g. --carry=elf,ruby,copper_key,copper_key,potion_shard).
		for c: String in String(_args["carry"]).split(","):
			if c.ends_with("_key"):
				GameState.add_key(c.trim_suffix("_key"))
			elif c.ends_with("_shard"):
				GameState.data[c + "s"] = int(GameState.data[c + "s"]) + 1
			elif not Array(GameState.data.rings).has(c):
				GameState.data.rings.append(c)
	if _args.has("equip") and _frames == 2:
		# Screenshots: equip gear (e.g. --equip=dwarvish_broad_sword,magic_shield).
		for id: String in String(_args["equip"]).split(","):
			GameState.obtain_gear(id, player)
		if menu.is_open:
			menu.refresh()
	if _args.has("hair") and _frames == 2:
		GameState.data.hair = String(_args["hair"])
	if _args.has("dye") and _frames == 2:
		# Screenshots: wear a cloak dye (e.g. --dye=lord_dye).
		GameState.data.dye = String(_args["dye"])
	if _args.has("armor") and _frames == 2:
		# Screenshots: wear an armor (e.g. --armor=full_plate).
		GameState.data.equipment.armor = String(_args["armor"])
		GameState.refresh_stats(world.player)
	if _args.has("wear") and _frames == 2:
		# Screenshots: own and wear gear (e.g. --wear=elven_plate,magic_shield,elven_helm).
		for id: String in String(_args["wear"]).split(","):
			GameState.obtain_gear(id, world.player)
	if _args.has("throw") and _frames == 2:
		# Screenshots: the projectile slot (e.g. --throw=hawthorn_spikes).
		world.player.abilities["rune_dagger"] = true
		GameState.data.abilities.rune_dagger = true
		GameState.take_projectile(String(_args["throw"]), 999)
	if _args.has("skills") and _frames == 2:
		# Screenshots: learn skills (e.g. --skills=wisplight_swarm).
		for id: String in String(_args["skills"]).split(","):
			GameState.data.skills.append(id)
		GameState.refresh_stats(player)
	if _frames == 2:
		_debug_open()  # after the gear, finds and skills above, so a menu shows them
	if _args.has("glide") and _frames >= int(_args["glide"]):
		# Screenshots: glide from this frame on (Feather Fall, double jump spent).
		player.feather_fall = true
		player.abilities["boots"] = true
		player.has_double_jump = false
		player.input.scripted = true
		player.input.jump_held = true
		player.input.move_x = 1
	if _args.has("dash") and _frames == int(_args["dash"]):
		# Screenshots: dash right on this frame.
		player.abilities["stride"] = true
		player.input.scripted = true
		player.input.move_x = 1
		player.input.dash_pressed = true
	if _args.has("swing") and _frames == int(_args["swing"]):
		# Screenshots: swing the blade on this frame.
		player.input.scripted = true
		player.input.attack_pressed = true
	if _args.has("timestop") and _frames == int(_args["timestop"]):
		TimeStop.start()
	if _args.has("conduits") and _frames == int(_args["conduits"]):
		for c in get_tree().get_nodes_in_group("conductor"):
			(c as Conduit).power()
	if _args.has("fill-tanks") and _frames == 2:
		# Screenshots: fill the room's first N dry tanks, west to east.
		var tanks := get_tree().get_nodes_in_group("dry_basin")
		tanks.sort_custom(func(a: DryBasin, b: DryBasin) -> bool: return a.x0 < b.x0)
		for i in mini(int(_args["fill-tanks"]), tanks.size()):
			(tanks[i] as DryBasin).douse()

	if _args.has("fill-tanks") and not _cistern_filled:
		# Screenshots: the Haar Spring's cistern, an intake at a time, once it is built.
		var intakes := get_tree().get_nodes_in_group("hydra_intake")
		if not intakes.is_empty():
			_cistern_filled = true
			for i in mini(int(_args["fill-tanks"]), intakes.size()):
				(intakes[i] as HydraIntake).douse()
	if _args.has("boss-hp"):
		var boss := get_tree().get_first_node_in_group("boss")
		if boss is Gnarlmaw and boss.state == "intro":
			boss.hp = roundi(Gnarlmaw.MAX_HP * float(_args["boss-hp"]))
		elif boss is Durgan and boss.state == "intro":
			boss.set_health_fraction(float(_args["boss-hp"]))
		elif boss is HaarWyrm and boss.state == "intro" and boss.hp == HaarWyrm.MAX_HP:
			# Each head to that share of its health.
			boss.hp = 0
			for h: HydraHead in boss.heads:
				h.hp = roundi(HaarWyrm.HEAD_HP * float(_args["boss-hp"]))
				boss.hp += h.hp
		elif boss is Skyrend and boss.state == "intro" and boss.hp == Skyrend.MAX_HP:
			boss.hp = roundi(Skyrend.MAX_HP * float(_args["boss-hp"]))
			boss._check_phase()
		elif boss is ThaneVorrund and boss.state == "intro" and boss.hp == ThaneVorrund.MAX_HP:
			boss.hp = roundi(ThaneVorrund.MAX_HP * float(_args["boss-hp"]))
			if boss.health_fraction() <= ThaneVorrund.PHASES[1]:
				boss.phase = 3
			elif boss.health_fraction() <= ThaneVorrund.PHASES[0]:
				boss.phase = 2
		elif boss is Gloamweaver and boss.state == "intro" and boss.hp == Gloamweaver.MAX_HP:
			boss.hp = roundi(Gloamweaver.MAX_HP * float(_args["boss-hp"]))
			if boss.health_fraction() <= Gloamweaver.PHASES[1]:
				boss.phase = 3
			elif boss.health_fraction() <= Gloamweaver.PHASES[0]:
				boss.phase = 2
				boss._start_climb()
		elif boss is BarkCaptain and boss.state == "intro" and boss.hp == BarkCaptain.MAX_HP:
			boss.hp = roundi(BarkCaptain.MAX_HP * float(_args["boss-hp"]))
			if boss.health_fraction() <= BarkCaptain.PHASES[0]:
				# Below half his bark has been cut away too.
				boss.phase = 2
				boss.bark = 2
		elif boss is ClockworkAlpha and boss.state == "intro" and boss.hp == ClockworkAlpha.MAX_HP:
			boss.hp = roundi(ClockworkAlpha.MAX_HP * float(_args["boss-hp"]))
			if boss.health_fraction() <= ClockworkAlpha.PHASES[0]:
				boss.phase = 2
		elif boss is DrownedWarden and boss.state == "intro" and boss.hp == DrownedWarden.MAX_HP:
			boss.hp = roundi(DrownedWarden.MAX_HP * float(_args["boss-hp"]))
			while boss.phase <= DrownedWarden.PHASES.size() and boss.health_fraction() <= DrownedWarden.PHASES[boss.phase - 1]:
				boss.phase += 1
		elif boss is Likeness and boss.state == "intro" and boss.hp == Likeness.MAX_HP:
			boss.hp = roundi(Likeness.MAX_HP * float(_args["boss-hp"]))
			if boss.health_fraction() <= Likeness.PHASES[0]:
				boss._break_free()
			if boss.health_fraction() <= Likeness.PHASES[1]:
				boss.phase = 3
				boss._split()
		elif boss is EvilHeart and boss.state == "intro" and boss.hp == EvilHeart.MAX_HP:
			# Its phase follows the lights a cut has freed, so set those too (pass 737).
			boss.hp = roundi(EvilHeart.MAX_HP * float(_args["boss-hp"]))
			while boss.phase <= EvilHeart.PHASES.size() and boss.health_fraction() <= EvilHeart.PHASES[boss.phase - 1]:
				boss.lights[boss.phase - 1].light()
				boss.phase += 1
		elif boss is Snapcrown and boss.state == "intro" and boss.hp == Snapcrown.MAX_HP:
			boss.hp = roundi(Snapcrown.MAX_HP * float(_args["boss-hp"]))
			if boss.health_fraction() <= Snapcrown.PHASES[1]:
				boss.phase = 3
			elif boss.health_fraction() <= Snapcrown.PHASES[0]:
				boss.phase = 2
	_check_pause()
	_take_shot()


## The Everbloom is dead: freeze the world and play the ending over it.
func _play_ending() -> void:
	get_tree().paused = true
	menu.close()
	hud.visible = false
	Music.play("ending", 2.0)
	# The last room's bed (the Everbloom's heartbeat) does not play on under the
	# ending and the title (pass 468).
	Music.ambience("", 2.0)
	ending.start(GameState.rank_name(), GameState.total_play_time(), GameState.secret_ending(), int(GameState.data.get("deaths", 0)),
		_completion())


## The completion card's numbers: the world's tally, plus the clears so far.
func _completion() -> Dictionary:
	if world == null:
		return {}
	var c := Completion.tally(world.catalog)
	c.clears = int(GameState.data.get("clears", 0))
	Completion.award(c)
	return c


## The ending is over: keep the cleared save and go back to the title.
func _end_of_ending() -> void:
	if world != null and world.use_game_state:
		GameState.save_game()
	if world != null:
		world.queue_free()
		world = null
	if debug_hud != null:
		debug_hud.queue_free()
		debug_hud = null
	hud.player = null
	hud.visible = true
	map_screen.world = null
	get_tree().paused = false
	_title()


## Pause opens the pause menu during play, unless another screen is up or the
## press just closed one.
func _check_pause() -> void:
	if not Input.is_action_just_pressed("pause") or player == null or player.dead or ending.visible:
		return
	if menu.is_open or menu.closed_frame == Engine.get_process_frames() or map_screen.is_open or map_screen.closed_frame == Engine.get_process_frames() or dialog.is_open:
		return
	Menus.open_pause(get_tree(), player, func() -> void: get_tree().quit())


func _take_shot() -> void:
	if _args.has("shot-kill") and _frames == int(_args["shot-kill"]):
		# Screenshots: strike down every foe in the room on this frame (to catch the dissolve).
		for e in get_tree().get_nodes_in_group("enemy"):
			if e is Enemy and not e.is_in_group("boss") and not e.dead:
				(e as Enemy).take_hit(9999, Vector2.RIGHT)
	if _args.has("shot-thrust") and _frames == int(_args["shot-thrust"]):
		# Screenshots: a Thrust from the floor on this frame (to catch the lunge).
		player.thrust = true
		player._thrust(player.is_on_floor())
	if _args.has("shot-throw") and _frames == int(_args["shot-throw"]):
		# Screenshots: throw the Rune Dagger on this frame (to catch it in flight).
		player.throw_dagger()
	if _args.has("shot-attack") and player != null and _frames > 20:
		player.input.scripted = true
		player.input.attack_pressed = _frames % int(_args["shot-attack"]) == 0
	if _args.has("shot-pogo") and player != null:
		_pogo_hand()
	if _args.has("wyrm-reel"):
		_wyrm_reel()
	if _args.has("film") and _frames % int(_args.get("film-every", "1")) == 0:
		var dir := String(_args["film"])
		DirAccess.make_dir_recursive_absolute(dir)
		get_viewport().get_texture().get_image().save_png("%s/%04d.png" % [dir, _frames])
		if _frames >= int(_args.get("shot-frames", "30")):
			get_tree().quit()
	if _args.has("shot") and _frames == int(_args.get("shot-frames", "30")):
		var img := get_viewport().get_texture().get_image()
		img.save_png(_args["shot"])
		get_tree().quit()


## Films (--wyrm-reel): the states of the Haar Wyrm that a scripted hand can't reach. The
## frames count from the start of the run.
func _wyrm_reel() -> void:
	var z: HaarWyrm = null
	for b in get_tree().get_nodes_in_group("boss"):
		if b is HaarWyrm:
			z = b
	if z == null:
		return
	if z.state != "fight":
		return
	if String(_args["wyrm-reel"]) == "turn":
		# Across the floor and back: far west, under the west head, the cistern, under
		# the east head, far east.
		var stops := {520: 4, 640: 17, 760: 30, 880: 43, 1000: 56, 1120: 43, 1240: 30, 1360: 17, 1480: 4}
		if stops.has(_frames):
			player.teleport(Vector2(int(stops[_frames]) * Room.TILE + 8, 20 * Room.TILE))
		return
	_wyrm_reel_hand(z)
	if String(_args["wyrm-reel"]) == "pipes":
		# Each head answering its pipe as it fills; then, with the fog head dead, a third
		# steaming away on its own (the clock moved on to its last seconds).
		match _frames:
			480, 600:
				var k: int = {480: 1, 600: 0}[_frames]
				var intake: HydraIntake = z.cistern.intakes[k]
				var bolt := TorrentBolt.new()
				bolt.velocity = Vector2(-intake.facing * 300.0, 0)
				world.room.add_child(bolt)
				bolt.global_position = intake.global_position + Vector2(intake.facing * 110.0, 0)
			720:
				z._kill_head(z.heads[1])
			740:
				z.drain_time = HaarWyrm.DRAIN_EVERY - HaarWyrm.DRAIN_WARN - 0.5
		return
	if String(_args["wyrm-reel"]) == "fog":
		# One third of water and nothing else: the round plays out to the fog, he rides
		# it out under the grate, and the middle head sags over it.
		if _frames == 480:
			z.cistern.intakes[0].douse()
		return
	match _frames:
		480, 520, 560:
			# Deluge into each intake's mouth in turn: a third of a cistern apiece.
			var intake: HydraIntake = z.cistern.intakes[(_frames - 480) / 40]
			var bolt := TorrentBolt.new()
			bolt.velocity = Vector2(-intake.facing * 300.0, 0)
			world.room.add_child(bolt)
			bolt.global_position = intake.global_position + Vector2(intake.facing * 110.0, 0)
		600, 1650:
			# A full cistern: the head that breathed last droops on the lip, doused.
			if not z.cistern.full():
				z.cistern.fill_now()
		2050:
			z._kill_head(z.heads[0])
		2170:
			z._kill_head(z.heads[2])
		2290:
			z._kill_head(z.heads[1])


## The hero's part in the reel: he stands on the cistern's grate, drops through it
## (Down + Jump) when a head winds up, jumps back out when the breath is over, and
## strikes up at the middle head as it sags.
func _wyrm_reel_hand(z: HaarWyrm) -> void:
	var p := player
	var i := p.input
	i.scripted = true
	i.move_x = 0
	i.down = false
	i.up = false
	i.jump_pressed = false
	i.attack_pressed = false
	var pit := z.cistern.inside
	var below := p.global_position.y > pit.position.y + 8.0
	var mid: HydraHead = z.heads[1]
	var open := not mid.dead and mid.mode == "sag"
	var winding := false
	for h in z.heads:
		winding = winding or (not h.dead and h.mode in ["tell", "breathe"])
	# A breath is not over while its cloud, jet or heat is still in the room.
	for c in world.room.get_children():
		winding = winding or c is SteamBreath or c is HydraGeyser or c is HydraFog
	if p.is_on_floor():
		i.jump_held = false
		if winding and not below:
			i.down = true
			i.jump_pressed = true
		elif not winding and (below or open):
			i.jump_pressed = true
			i.jump_held = true
	elif open and not below:
		# In the air over the grate: strike up at it near the top of the jump.
		i.up = true
		i.attack_pressed = absf(p.velocity.y) < 60.0


## Screenshots (--shot-pogo): run right, jump off each edge and strike down just above the floor,
## so a capture shows the Delver's Pick's pogo along a spike corridor.
func _pogo_hand() -> void:
	var p := player
	p.input.scripted = true
	p.input.move_x = 1
	var on := p.is_on_floor()
	var off_edge := on and not world.room.is_solid_at(p.global_position + Vector2(10, 4))
	p.input.jump_pressed = off_edge
	p.input.jump_held = off_edge
	var falling := not on and p.velocity.y > 0.0
	p.input.down = falling
	# Strike just above whatever lies below (the spikes sit on solid stone a tile down).
	p.input.attack_pressed = falling and world.room.is_solid_at(p.global_position + Vector2(0, 40))


func _debug_open() -> void:
	if world == null:
		return
	if _args.has("gold"):
		player.gold = int(_args["gold"])
	if _args.has("feel"):
		set_feel(1 if String(_args["feel"]) == "lab-b" else 0)
	if _args.has("hp"):
		player.hp = int(_args["hp"])
	if _args.has("ointments"):
		player.ointments = int(_args["ointments"])
	if _args.has("use-ointment"):
		player.use_ointment()
	if _args.has("drops"):
		for i in 6:
			var d := Drop.new()
			d.kind = ["bread", "mana", "poison", "glove", "ointment", "loaf"][i]
			d.velocity = Vector2(0, 1)
			world.room.add_child(d)
			d.global_position = player.global_position + Vector2(36 + i * 24, -8)
	if _args.has("coins"):
		for i in 4:
			var c := Coin.new()
			c.value = [1, 5, 25, 100][i]
			c.velocity = Vector2(0, 1)
			world.room.add_child(c)
			c.global_position = player.global_position + Vector2(140 + i * 16, -8)
	if _args.has("glove"):
		player.put_on_glove()
	if _args.has("reflect"):
		var src := Node2D.new()
		world.room.add_child(src)
		src.global_position = player.global_position + Vector2(player.facing * 14, -22)
		ReflectedShot.spawn(player, src, SapGlob.SAP)
		src.queue_free()
	if _args.has("xp"):
		GameState.add_xp(int(_args["xp"]))
	if _args.has("poisoned"):
		player.poison()
	for zone: String in String(_args.get("charts", "")).split(",", false):
		GameState.data.charts[zone] = true
	if _args.has("pin"):
		GameState.toggle_pin(world.room.id, player.global_position)
	# Rooms walked already, by zone, or "all" (a full map for a screenshot).
	for zone: String in String(_args.get("walked", "")).split(",", false):
		for id: String in world.catalog:
			if zone == "all" or String(world.catalog[id].zone) == zone:
				GameState.visit(id)
	if _args.has("map"):
		map_screen.toggle()
		# --map=RIGHT,DOWN,ZOOM pans it by UI pixels and zooms it.
		var view := String(_args["map"]).split_floats(",", false)
		if view.size() == 3:
			map_screen.zoom_by(view[2])
			map_screen.pan(Vector2(view[0], view[1]))
			map_screen.settle()
	if _args.has("say"):
		var npc: Dictionary = GameData.npc(_args["say"])
		GameState.say(npc.get("name", ""), Npc.lines(npc, "lines") if npc.has("lines") else [npc.get("greeting", "")])
	if _args.has("trial"):
		var spec := String(_args["trial"]).split(",")
		Trials.begin(spec[0], Trials.TEMPLE, Vector2(29 * Room.TILE, 30 * Room.TILE))
		if spec.size() > 1:
			Trials.run.time = float(spec[1])
	if _args.has("rush"):
		var spec := String(_args["rush"]).split(",")
		BossRush.begin(Trials.TEMPLE, Vector2(29 * Room.TILE, 30 * Room.TILE))
		BossRush.run.index = int(spec[0])
		if spec.size() > 1:
			BossRush.run.time = float(spec[1])
	var what: String = _args.get("open", "")
	if what.begins_with("shop:"):
		Menus.open_shop(get_tree(), what.trim_prefix("shop:"), player)
	elif what == "trials":
		Menus.open_trials(get_tree(), player)
	elif what == "ringreader":
		Menus.open_ringreader(get_tree(), Npc.ringreader_greeting(GameData.npc("ringreader")), player, null)
	elif what == "title":
		for n in get_tree().get_nodes_in_group("interactable"):
			if n is Npc and n.info.get("role", "") == "ringreader":
				n.interact(player)
				break
	elif what == "skills":
		Menus.open_skills(get_tree(), player)
	elif what == "pause":
		Menus.open_pause(get_tree(), player, func() -> void: pass)
	elif what == "options":
		Menus.open_options(get_tree(), func() -> void: pass)
	elif what == "controls":
		Menus.open_controls(get_tree(), func() -> void: pass)
	elif what == "journey":
		Menus.open_journey(get_tree(), func() -> void: pass)
	elif what == "equipment":
		Menus.open_equipment(get_tree(), player, func() -> void: pass)
	elif what == "inventory":
		Menus.open_inventory(get_tree(), player, func() -> void: pass)
	var menu := get_tree().get_first_node_in_group("list_menu") as ListMenu
	if _args.has("cursor") and menu != null:
		menu.cursor = int(_args["cursor"])


func _unhandled_input(event: InputEvent) -> void:
	if is_fullscreen_toggle(event):
		toggle_fullscreen()
		get_viewport().set_input_as_handled()
		return
	if world == null or not OS.is_debug_build():
		return
	if event.is_action_pressed("debug_glove"):
		_toggle("glove")
	elif event.is_action_pressed("debug_delvers_pick"):
		_toggle("delvers_pick")
	elif event.is_action_pressed("debug_boots"):
		_toggle("boots")
	elif event.is_action_pressed("debug_stride"):
		_toggle("stride")
	elif event.is_action_pressed("debug_torrent"):
		_toggle("torrent")
	elif event.is_action_pressed("debug_feel"):
		set_feel((feel + 1) % 2)
	elif event.is_action_pressed("debug_reset"):
		debug_reset()
	elif event.is_action_pressed("debug_hud"):
		debug_hud.visible = not debug_hud.visible


## The feel lab (F8, or `--feel=lab-b`): the hero moves on MovementTuning.feel_lab_b()
## in place of the game's own numbers (lab A, design bible 6.16), to play them side by side.
func set_feel(which: int) -> void:
	feel = which
	if player != null:
		player.tuning = [MovementTuning.new, MovementTuning.feel_lab_b][which].call()
		player.link = ""
	Sfx.play("land" if which == 0 else "pogo")
	if _feel_tag == null:
		var layer := CanvasLayer.new()
		layer.layer = 11
		add_child(layer)
		_feel_tag = Label.new()
		_feel_tag.position = Vector2(8, 512)
		_feel_tag.add_theme_font_size_override("font_size", 16)
		_feel_tag.add_theme_color_override("font_color", Color("f0c02e"))
		_feel_tag.add_theme_color_override("font_outline_color", Color("1d1a2b"))
		_feel_tag.add_theme_constant_override("outline_size", 4)
		layer.add_child(_feel_tag)
	_feel_tag.text = ["", "FEEL LAB B: snappy jump, slow wall creep  (F8: the game's feel)"][which]
	_feel_tag.visible = which != 0


## The debug reset (F5): health, magic and Sapflasks refilled, and the hero
## stood where a fresh arrival in the room stands (World.arrival_point).
func debug_reset() -> void:
	player.hp = player.max_hp
	player.mp = player.max_mp
	player.flask_charges = player.flask_max
	var pos := World.arrival_point(room)
	player.teleport(pos)
	player.safe_position = pos
	camera.snap_to_target()


## F11 or Alt+Enter switches between a window and fullscreen.
static func is_fullscreen_toggle(event: InputEvent) -> bool:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return false
	return key.physical_keycode == KEY_F11 or (key.physical_keycode == KEY_ENTER and key.alt_pressed)


static func toggle_fullscreen() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _toggle(ability: String) -> void:
	player.abilities[ability] = not player.abilities[ability]
	Sfx.play("pogo" if player.abilities[ability] else "land")
