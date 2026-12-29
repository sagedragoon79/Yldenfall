class_name Settings
extends RefCounted
## Player options (design bible 14, accessibility): screen shake, screen
## flashes, rumble, damage numbers, the mercy assist, music and sound volume, game speed, keyboard keys and pad buttons.
## Kept apart from save slots in user://settings.cfg. The game loads and
## applies them at start; tests never do, so they run on the defaults.

const PATH := "user://settings.cfg"
const SHAKE_STEPS := [1.0, 0.5, 0.0]
const SHAKE_NAMES := ["Full", "Half", "Off"]
const FLASH_STEPS := [1.0, 0.35, 0.0]
const FLASH_NAMES := ["Full", "Reduced", "Off"]
const SPEED_STEPS := [1.0, 0.9, 0.8, 0.7]
const VOLUME_MAX := 10
## The mercy assist (bible 14, pass 325): a hit's invulnerability lasts this many times as long.
const MERCY_MULT := 2.0
## Actions the player may rebind, by key and by pad button (pass 365).
const REBINDABLE := ["move_left", "move_right", "move_up", "move_down", "jump", "attack", "dash", "block", "spell", "spell_next", "heal", "stillstone", "throw", "belt_next", "belt_use", "map"]
const BUSES := ["Music", "Sfx"]

static var shake := 0          # index into SHAKE_STEPS
static var flashes := 0        # index into FLASH_STEPS
static var rumble := true
## Damage numbers over what a blow strikes (off by default; DamageNumber).
static var damage_numbers := false
## The mercy assist (off by default; Player.hurt_invuln).
static var mercy := false
static var music_volume := 8
static var sound_volume := 8
static var speed := 0          # index into SPEED_STEPS
## action -> physical keycode of its first key, for rebound actions only.
static var keys := {}
## action -> pad button index of its first button, for rebound actions only.
static var buttons := {}
## Where load() and save() go (tests point it elsewhere).
static var path := PATH


static func reset() -> void:
	shake = 0
	flashes = 0
	rumble = true
	damage_numbers = false
	mercy = false
	music_volume = 8
	sound_volume = 8
	speed = 0
	keys = {}
	buttons = {}


## Every option, by name (pass 327): what the test runner compares against a
## fresh reset() to catch a test that leaves one changed. A new option goes in
## here as well; `test_every_option_is_in_the_snapshot` reads this file's
## static vars to hold it.
static func snapshot() -> Dictionary:
	return {"shake": shake, "flashes": flashes, "rumble": rumble, "damage_numbers": damage_numbers, "mercy": mercy,
		"music_volume": music_volume, "sound_volume": sound_volume, "speed": speed, "keys": keys.duplicate(), "buttons": buttons.duplicate()}


static func load_settings() -> void:
	reset()
	# A damaged file falls back to its backup, then to the defaults (pass 109).
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		cfg = ConfigFile.new()
		if cfg.load(path + ".bak") != OK:
			return
	shake = _index(cfg.get_value("feel", "shake", shake), SHAKE_STEPS.size(), shake)
	flashes = _index(cfg.get_value("feel", "flashes", flashes), FLASH_STEPS.size(), flashes)
	var r: Variant = cfg.get_value("feel", "rumble", rumble)
	rumble = r if r is bool else rumble
	var dn: Variant = cfg.get_value("feel", "damage_numbers", damage_numbers)
	damage_numbers = dn if dn is bool else damage_numbers
	var m: Variant = cfg.get_value("assist", "mercy", mercy)
	mercy = m if m is bool else mercy
	speed = _index(cfg.get_value("feel", "speed", speed), SPEED_STEPS.size(), speed)
	music_volume = _index(cfg.get_value("audio", "music", music_volume), VOLUME_MAX + 1, music_volume)
	sound_volume = _index(cfg.get_value("audio", "sound", sound_volume), VOLUME_MAX + 1, sound_volume)
	for action: String in REBINDABLE:
		# A file from an older build lacks the newer actions. A null default
		# counts as none, and ConfigFile logs an error for each missing key.
		var key: Variant = cfg.get_value("keys", action, 0)
		if key is int and key > 0:
			keys[action] = key
		var button: Variant = cfg.get_value("buttons", action, -1)
		if button is int and button >= 0 and button < JOY_BUTTON_SDL_MAX:
			buttons[action] = button


## A whole number in 0..count-1 from whatever the file held, else `default`.
static func _index(v: Variant, count: int, default: int) -> int:
	if not (v is int or v is float) or not is_finite(float(v)):
		return default
	return clampi(int(v), 0, count - 1)


static func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("feel", "shake", shake)
	cfg.set_value("feel", "flashes", flashes)
	cfg.set_value("feel", "rumble", rumble)
	cfg.set_value("feel", "damage_numbers", damage_numbers)
	cfg.set_value("assist", "mercy", mercy)
	cfg.set_value("feel", "speed", speed)
	cfg.set_value("audio", "music", music_volume)
	cfg.set_value("audio", "sound", sound_volume)
	for action: String in keys:
		cfg.set_value("keys", action, keys[action])
	for action: String in buttons:
		cfg.set_value("buttons", action, buttons[action])
	GameState.write_safely(path, cfg.encode_to_text())


## Pushes the settings into Feel, the audio buses and the input map.
static func apply() -> void:
	Feel.shake_scale = SHAKE_STEPS[shake]
	Feel.flash_scale = FLASH_STEPS[flashes]
	Feel.rumble_enabled = rumble
	Feel.set_game_speed(SPEED_STEPS[speed])
	ensure_buses()
	_set_volume("Music", music_volume)
	_set_volume("Sfx", sound_volume)
	Controls.restore_defaults()
	for action: String in keys:
		Controls.rebind(action, keys[action])
	for action: String in buttons:
		Controls.rebind_button(action, buttons[action])


## Changes one option by `step` (wrapping lists, clamping volumes), applies and saves.
static func adjust(option: String, step: int) -> void:
	match option:
		"shake": shake = wrapi(shake + step, 0, SHAKE_STEPS.size())
		"flashes": flashes = wrapi(flashes + step, 0, FLASH_STEPS.size())
		"rumble": rumble = not rumble
		"numbers": damage_numbers = not damage_numbers
		"mercy": mercy = not mercy
		"speed": speed = wrapi(speed + step, 0, SPEED_STEPS.size())
		"music": music_volume = clampi(music_volume + step, 0, VOLUME_MAX)
		"sound": sound_volume = clampi(sound_volume + step, 0, VOLUME_MAX)
	apply()
	save()


## Binds `action` to a key (swapping with any action that had it), applies and saves.
static func bind_key(action: String, keycode: int) -> void:
	for other: String in REBINDABLE:
		if other != action and Controls.primary_key(other) == keycode:
			keys[other] = Controls.primary_key(action)
	keys[action] = keycode
	apply()
	save()


## Binds `action` to a pad button, swapping with any action that had it, then
## applies and saves. An action with no button of its own (the heal, on a
## trigger) may take only a free one, so no action is left without a button;
## it returns false and changes nothing for a taken one. Nor does it take a
## button from an action the page doesn't list (Start pauses), so that is never lost from the pad.
static func bind_button(action: String, button: int) -> bool:
	var mine := Controls.primary_button(action)
	for other: String in Controls.BINDINGS:
		if not other in REBINDABLE and Controls.primary_button(other) == button:
			return false
	for other: String in REBINDABLE:
		if other != action and Controls.primary_button(other) == button:
			if mine < 0:
				return false
			buttons[other] = mine
	buttons[action] = button
	apply()
	save()
	return true


## Puts every key and pad button back.
static func reset_keys() -> void:
	keys = {}
	buttons = {}
	apply()
	save()


## The Music and Sfx buses, created once under Master.
static func ensure_buses() -> void:
	for bus: String in BUSES:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus)
			AudioServer.set_bus_send(i, "Master")


static func _set_volume(bus: String, level: int) -> void:
	var i := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(i, level <= 0)
	# A gentle curve: each step is about 3 dB, 8 of 10 is a little under full.
	AudioServer.set_bus_volume_db(i, (level - VOLUME_MAX) * 3.0)


static func value_text(option: String) -> String:
	match option:
		"shake": return SHAKE_NAMES[shake]
		"flashes": return FLASH_NAMES[flashes]
		"rumble": return "On" if rumble else "Off"
		"numbers": return "On" if damage_numbers else "Off"
		"mercy": return "On" if mercy else "Off"
		"speed": return "%d%%" % roundi(SPEED_STEPS[speed] * 100.0)
		"music": return _bar(music_volume)
		"sound": return _bar(sound_volume)
	return ""


static func _bar(level: int) -> String:
	return "|".repeat(level) + ".".repeat(VOLUME_MAX - level)
