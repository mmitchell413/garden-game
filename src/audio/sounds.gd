extends Node
## Every sound in the game goes through here. Autoloaded as Sounds.
##
## Files are in assets/sounds. A name like "dig" stands for dig_1, dig_2 and so on, and one
## of them is picked each time. To swap a sound, replace the files and keep their names.

const FOLDER := "res://assets/sounds/"
const VERSIONS := 4
## Loudness of each kind of sound is a setting of its own.
const BUSES := {"Effects": "effects_volume", "Nature": "nature_volume", "Music": "music_volume"}
## How far a sound in the garden carries.
const REACH := 24.0
const FLAT_PLAYERS := 8
const PLACED_PLAYERS := 16
## Seconds in which a held note dies away.
const NOTE_FADE := 0.16

var music := Music.new()

var _streams: Dictionary[String, AudioStream] = {}
var _last_version: Dictionary[String, int] = {}
var _flat: Array[AudioStreamPlayer] = []
var _placed: Array[AudioStreamPlayer3D] = []
## The fade that will end a held note.
var _endings: Dictionary[Node, Tween] = {}
var _next_flat := 0
var _next_placed := 0
var _is_quiet := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus: String in BUSES:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	for i in FLAT_PLAYERS:
		var player := AudioStreamPlayer.new()
		add_child(player)
		_flat.append(player)
	for i in PLACED_PLAYERS:
		var player := AudioStreamPlayer3D.new()
		player.max_distance = REACH
		player.unit_size = 4.0
		player.panning_strength = 0.6
		add_child(player)
		_placed.append(player)
	add_child(music)
	Settings.changed.connect(_match_settings)
	_match_settings()
	# Every button in every menu answers with the same soft tap.
	get_tree().node_added.connect(func(node: Node) -> void:
		if node is BaseButton:
			(node as BaseButton).pressed.connect(play.bind("tap")))


## Plays a sound that is not anywhere in particular, such as a page turning.
func play(sound: String, louder := 0.0) -> void:
	var player := _flat[_next_flat]
	_next_flat = (_next_flat + 1) % _flat.size()
	_start(player, sound, louder)


## Plays a sound somewhere in the garden. False when that is too far off to hear.
func play_at(sound: String, at: Vector3, louder := 0.0, bus := "Effects", pitch := 1.0) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera and camera.global_position.distance_to(at) > REACH:
		return false
	var player := _placed[_next_placed]
	_next_placed = (_next_placed + 1) % _placed.size()
	player.position = at
	_start(player, sound, louder, bus, pitch)
	return true


## One note of an instrument, so many half steps from middle C. Always exactly in tune.
## A bowed or blown note stops after "lasts" seconds. At 0 it rings until it fades by itself.
func play_note(sound: String, at: Vector3, steps: float, louder := 0.0, lasts := 0.0) -> void:
	var player := _placed[_next_placed]
	if not play_at(sound, at, louder):
		return
	player.pitch_scale = pow(2.0, steps / 12.0)
	if lasts > 0.0:
		var ending := create_tween()
		_endings[player] = ending
		ending.tween_property(player, "volume_db", player.volume_db - 40.0, NOTE_FADE).set_delay(lasts).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		ending.tween_callback(player.stop)


## A neighbor's murmur, in a voice of their own.
func speak(neighbor: String, at: Vector3) -> void:
	play_at("voice", at, 0.0, "Effects", lerpf(0.8, 1.25, float(absi(hash(neighbor)) % 100) / 100.0))


func _start(player: Node, sound: String, louder: float, bus := "Effects", pitch := 1.0) -> void:
	var stream := find(sound)
	if stream == null:
		return
	if _endings.has(player):
		_endings[player].kill()
		_endings.erase(player)
	player.set("stream", stream)
	player.set("bus", bus)
	player.set("volume_db", louder + randf_range(-1.5, 0.5))
	# A few percent up or down, so nothing sounds copied.
	player.set("pitch_scale", pitch * randf_range(0.95, 1.05))
	player.call("play")


## One version of a sound, never the same twice in a row. Null when there is no such file.
func find(sound: String) -> AudioStream:
	var only := _load(sound)
	if only:
		return only
	var version := randi_range(1, VERSIONS)
	if version == _last_version.get(sound, 0):
		version = version % VERSIONS + 1
	_last_version[sound] = version
	return _load("%s_%d" % [sound, version])


## How many numbered versions of a sound there are, from _1 on.
func versions(sound: String) -> int:
	var count := 0
	while _load("%s_%d" % [sound, count + 1]):
		count += 1
	return count


func _load(file: String) -> AudioStream:
	if not _streams.has(file):
		var found: AudioStream = null
		for ending: String in [".wav", ".ogg", ".mp3"]:
			if ResourceLoader.exists(FOLDER + file + ending):
				found = load(FOLDER + file + ending)
				break
		_streams[file] = found
	return _streams[file]


## A long sound that starts over by itself.
func find_loop(sound: String) -> AudioStream:
	var stream := _load("loop_" + sound)
	if stream is AudioStreamOggVorbis or stream is AudioStreamMP3:
		stream.set("loop", true)
	return stream


## Quiet while the game is in another window, if the player likes.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_is_quiet = what == NOTIFICATION_APPLICATION_FOCUS_OUT
		_match_settings()


func _match_settings() -> void:
	AudioServer.set_bus_mute(0, _is_quiet and Settings.quiet_in_background)
	AudioServer.set_bus_volume_linear(0, Settings.main_volume)
	for bus: String in BUSES:
		AudioServer.set_bus_volume_linear(AudioServer.get_bus_index(bus), Settings.get(BUSES[bus]))
