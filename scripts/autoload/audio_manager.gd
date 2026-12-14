extends Node
## Plays sound effects and ambience on dedicated buses
## (Master > Music, SFX, Ambience; see default_bus_layout.tres).

const SFX_PATHS: Dictionary = {
	&"ui_move": "res://assets/audio/sfx/ui_move.wav",
	&"ui_confirm": "res://assets/audio/sfx/ui_confirm.wav",
	&"ui_back": "res://assets/audio/sfx/ui_back.wav",
	&"dialogue": "res://assets/audio/sfx/dialogue_blip.wav",
	&"paddle": "res://assets/audio/sfx/paddle.wav",
	&"board": "res://assets/audio/sfx/board.wav",
	&"save": "res://assets/audio/sfx/save.wav",
	&"thunder": "res://assets/audio/sfx/thunder.wav",
	&"motor": "res://assets/audio/sfx/motor.wav",
}
const AMBIENCE_PATHS: Dictionary = {
	&"waves": "res://assets/audio/ambience/waves.wav",
	&"rain": "res://assets/audio/ambience/rain.wav",
	&"night": "res://assets/audio/ambience/night.wav",
}
const SFX_VOICES: int = 8

var _sfx: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _next_voice: int = 0
var _ambience_player: AudioStreamPlayer
var _music_player: AudioStreamPlayer
var _current_ambience: StringName = &""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for id: StringName in SFX_PATHS.keys():
		var stream: AudioStream = load(SFX_PATHS[id]) as AudioStream
		if stream != null:
			_sfx[id] = stream
	for i: int in SFX_VOICES:
		var player := AudioStreamPlayer.new()
		player.bus = &"SFX"
		add_child(player)
		_sfx_players.append(player)
	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.bus = &"Ambience"
	_ambience_player.finished.connect(_on_ambience_finished)
	add_child(_ambience_player)
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = &"Music"
	add_child(_music_player)


func _exit_tree() -> void:
	# Release streams so nothing is still playing when the engine shuts down.
	for player: AudioStreamPlayer in _sfx_players:
		player.stop()
		player.stream = null
	_ambience_player.stop()
	_ambience_player.stream = null


func play_sfx(id: StringName, pitch_variance: float = 0.0) -> void:
	var stream: AudioStream = _sfx.get(id)
	if stream == null:
		return
	var player: AudioStreamPlayer = _sfx_players[_next_voice]
	_next_voice = (_next_voice + 1) % _sfx_players.size()
	player.stream = stream
	player.pitch_scale = 1.0 + randf_range(-pitch_variance, pitch_variance)
	player.play()


func play_ambience(id: StringName) -> void:
	if id == _current_ambience and _ambience_player.playing:
		return
	_current_ambience = id
	var path: String = AMBIENCE_PATHS.get(id, "")
	_ambience_player.stream = load(path) as AudioStream if not path.is_empty() else null
	if _ambience_player.stream != null:
		_ambience_player.play()


func stop_ambience() -> void:
	_current_ambience = &""
	_ambience_player.stop()


## Sets a bus volume from 0.0 (silent) to 1.0 (full).
func set_bus_volume(bus_name: StringName, linear: float) -> void:
	var index: int = AudioServer.get_bus_index(bus_name)
	if index < 0:
		return
	var value: float = clampf(linear, 0.0, 1.0)
	AudioServer.set_bus_mute(index, value <= 0.001)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(value, 0.001)))


func _on_ambience_finished() -> void:
	if _current_ambience != &"":
		_ambience_player.play()
