extends Node
## Music and ambience. Tracks live in res://assets/music/<name>.(ogg|mp3|wav);
## a file Sean supplies replaces the generated placeholder of the same name
## (tools/audio/musicgen.py). Changing track crossfades; ambience is a separate
## looping bed under the music.
##
## What plays where: the zone's track (`zone` header) unless a room sets
## `music:`, the boss theme during a boss fight, and the title theme on the
## title screen. Ambience is "amb_<zone>" if it exists.

const DIR := "res://assets/music/"
## The order a track's file is looked for in. The generated placeholders are
## .ogg, so a supplied .mp3 or .wav of the same name comes first (pass 214: with
## .ogg first, the placeholder had kept playing over a supplied file).
const EXTENSIONS := ["mp3", "wav", "ogg"]
const FADE := 1.2
const MUSIC_DB := -8.3
const AMBIENCE_DB := -18.0
const SILENT_DB := -60.0
## Each boss phase raises the music a semitone (and its tempo with it), the
## old "key change" lift (design bible 13.3, Audio).
const PHASE_STEP := 1.0594631
const PHASE_SHIFT_TIME := 0.8

var track := ""
## How many phase lifts the playing track has taken (0 = as written).
var intensity := 0
var ambience_track := ""

## True with no sound device (the Dummy driver: headless tests and CI). Nothing
## is started then: the dummy driver never mixes, so the audio server would keep
## every playback to the end and report them as leaks at exit.
var silent := false

var _players: Array[AudioStreamPlayer] = []
var _active := 0
var _amb: AudioStreamPlayer
var _streams := {}

## The move running on each player's volume and pitch: [player, property] to Tween.
var _moves := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	silent = AudioServer.get_driver_name() == "Dummy"
	Settings.ensure_buses()
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = "Music"
		p.volume_db = SILENT_DB
		add_child(p)
		_players.append(p)
	_amb = AudioStreamPlayer.new()
	_amb.bus = "Music"
	_amb.volume_db = SILENT_DB
	add_child(_amb)


## Crossfades to `name` ("" fades to silence). Asking for the playing track does nothing.
func play(name: String, fade := FADE) -> void:
	if name == track:
		return
	track = name
	intensity = 0
	var old := _players[_active]
	_active = 1 - _active
	var next := _players[_active]
	_stop_tween(next, "pitch_scale")
	next.pitch_scale = 1.0
	_fade(old, SILENT_DB, fade, true)
	var stream := stream_for(name)
	if stream == null:
		return
	next.stream = stream
	next.volume_db = SILENT_DB
	if not silent:
		next.play()
	_fade(next, MUSIC_DB, fade, false)


## Dips the music for `time` seconds so a fanfare can be heard, then brings it back.
func duck(time: float, depth_db := 14.0) -> void:
	var p := _players[_active]
	if not p.playing:
		return
	var tw := _tween(p, "volume_db")
	tw.tween_property(p, "volume_db", MUSIC_DB - depth_db, 0.15)
	tw.tween_interval(maxf(time - 0.8, 0.0))
	tw.tween_property(p, "volume_db", MUSIC_DB, 0.65)


## Lifts the playing track to `level` phase steps (a semitone each) over
## PHASE_SHIFT_TIME. A new track starts back at 0.
func intensify(level: int) -> void:
	if level == intensity:
		return
	intensity = level
	var tw := _tween(_players[_active], "pitch_scale")
	tw.tween_property(_players[_active], "pitch_scale", pitch_for(level), PHASE_SHIFT_TIME)


## The pitch (and tempo) scale for a number of phase steps.
static func pitch_for(level: int) -> float:
	return pow(PHASE_STEP, level)


func ambience(name: String, fade := FADE) -> void:
	if name == ambience_track:
		return
	ambience_track = name
	var stream := stream_for(name)
	if stream == null:
		_fade(_amb, SILENT_DB, fade, true)
		return
	_amb.stream = stream
	_amb.volume_db = SILENT_DB
	if not silent:
		_amb.play()
	_fade(_amb, AMBIENCE_DB, fade, false)


## Tracks that change once the game is cleared: track -> its post-game self.
const AFTER_THE_END := {"hearthroot": "hearthroot_bloom", "evercrown": "evercrown_still", "amb_evercrown": "amb_evercrown_still"}


## Picks the music and ambience for a room. A spring restored in the room calls
## it again with a slow fade, so the zone's music turns as the water comes back.
func for_room(room: Room, fade := FADE) -> void:
	if room == null:
		return
	var zone_track: String = room.header.get("music", room.zone)
	if room.zone == "gym" or room.zone == "test" or room.zone == "":
		zone_track = ""
	if BossRush.active():
		# A boss rush's arenas wait under the trials' theme (pass 157).
		zone_track = BossRush.MUSIC
	play(after_the_end(restored(zone_track)), fade)
	# A room can name its own bed (`ambience: heights` plays amb_heights).
	ambience(after_the_end(restored("amb_" + room.header.get("ambience", room.zone))), fade)


## The track a room's music or bed becomes once the Everbloom is dead and the
## Tree blooms (`cleared`, design bible 4.4): Hearthroot plays its festival, and the
## dead stillglass goes still, with no heartbeat (pass 143).
static func after_the_end(track: String) -> String:
	if GameState.flag("cleared"):
		return String(AFTER_THE_END.get(track, track))
	return track


## Tracks that change once their zone's spring flows again (design bible 13.3,
## pass 150): track -> [the spring's flag, the restored track].
const RESTORED := {
	"heartwood": ["spring:heartwood", "heartwood_restored"],
	"haar": ["spring:haar", "haar_restored"],
	"spires": ["spring:sky", "spires_restored"],
	"amb_spires": ["spring:sky", "amb_spires_restored"],
}


## The track a zone's music or bed becomes once its spring is restored: the
## Heartwood opens up over the amber, the Haar is heard through half the fog, and
## the storm over Carillon breaks.
static func restored(track: String) -> String:
	if RESTORED.has(track) and GameState.flag(String(RESTORED[track][0])):
		return String(RESTORED[track][1])
	return track


## The loaded, looping stream for a track name, or null if there is no file.
## The file track `name` plays from ("" for none). `exists` stands in for
## ResourceLoader.exists in tests.
static func path_for(name: String, exists := Callable()) -> String:
	for ext: String in EXTENSIONS:
		var path := DIR + name + "." + ext
		if exists.call(path) if exists.is_valid() else ResourceLoader.exists(path):
			return path
	return ""


func stream_for(name: String) -> AudioStream:
	if name == "":
		return null
	if _streams.has(name):
		return _streams[name]
	var path := path_for(name)
	var stream: AudioStream = load(path) if path != "" else null
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	elif stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
	_streams[name] = stream
	return stream


## Music moves in real time (pass 476): its fades, ducks and phase lifts
## ignore the game's time scale, so the Game speed option, a boss's slow
## motion and hitstop never stretch or stall them.
func _fade(p: AudioStreamPlayer, to_db: float, time: float, stop_after: bool) -> void:
	var tw := _tween(p, "volume_db")
	tw.tween_property(p, "volume_db", to_db, maxf(time, 0.01))
	if stop_after:
		tw.tween_callback(p.stop)


## A new move of a player's `property`, in place of the one still running: the two
## players take turns, so a track that starts inside the last fade-out would
## otherwise be pulled quiet, and stopped, by it.
func _tween(p: AudioStreamPlayer, property: String) -> Tween:
	_stop_tween(p, property)
	var tw := create_tween().set_ignore_time_scale(true)
	_moves[[p, property]] = tw
	return tw


func _stop_tween(p: AudioStreamPlayer, property: String) -> void:
	var old: Tween = _moves.get([p, property])
	if old != null and old.is_valid():
		old.kill()
