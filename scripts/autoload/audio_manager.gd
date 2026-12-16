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
	&"sizzle": "res://assets/audio/sfx/sizzle.wav",
	&"eat": "res://assets/audio/sfx/eat.wav",
	&"bark": "res://assets/audio/sfx/bark.wav",
}
const AMBIENCE_PATHS: Dictionary = {
	&"waves": "res://assets/audio/ambience/waves.wav",
	&"rain": "res://assets/audio/ambience/rain.wav",
	&"night": "res://assets/audio/ambience/night.wav",
}
## Looping soundtrack (tools/art/generate_music.py).
const MUSIC_PATHS: Dictionary = {
	&"title": "res://assets/audio/music/title.ogg",
	&"baybay_day": "res://assets/audio/music/baybay_day.ogg",
	&"baybay_night": "res://assets/audio/music/baybay_night.ogg",
	&"verde_day": "res://assets/audio/music/verde_day.ogg",
	&"kawayan_day": "res://assets/audio/music/kawayan_day.ogg",
	&"parola_day": "res://assets/audio/music/parola_day.ogg",
	&"islands_night": "res://assets/audio/music/islands_night.ogg",
	&"bahura": "res://assets/audio/music/bahura.ogg",
	&"ulap": "res://assets/audio/music/ulap.ogg",
	&"fiesta": "res://assets/audio/music/fiesta.ogg",
	&"ending": "res://assets/audio/music/ending.ogg",
}
const MUSIC_FADE: float = 2.5
const SILENT_DB: float = -60.0
const SFX_VOICES: int = 8

var _sfx: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _next_voice: int = 0
var _ambience_player: AudioStreamPlayer
var _music_player: AudioStreamPlayer
## Two players so one track can fade out while the next fades in.
var _music_players: Array[AudioStreamPlayer] = []
var _music_active: int = 0
var _current_music: StringName = &""
var _music_tweens: Array[Tween] = [null, null]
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
	for i: int in 2:
		var player := AudioStreamPlayer.new()
		player.bus = &"Music"
		player.volume_db = SILENT_DB
		add_child(player)
		_music_players.append(player)
	_music_player = _music_players[0]


func _exit_tree() -> void:
	# Release streams so nothing is still playing when the engine shuts down.
	for player: AudioStreamPlayer in _sfx_players:
		player.stop()
		player.stream = null
	_ambience_player.stop()
	_ambience_player.stream = null
	for player: AudioStreamPlayer in _music_players:
		player.stop()
		player.stream = null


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


## Crossfades to a music track (no-op if it's already playing).
func play_music(id: StringName, fade: float = MUSIC_FADE) -> void:
	if id == _current_music:
		return
	_current_music = id
	var path: String = MUSIC_PATHS.get(id, "")
	var stream: AudioStream = load(path) as AudioStream if not path.is_empty() else null
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	var old: int = _music_active
	_music_active = 1 - _music_active
	_fade_player(old, SILENT_DB, fade, true)
	if stream != null:
		var player: AudioStreamPlayer = _music_players[_music_active]
		player.stream = stream
		player.volume_db = SILENT_DB
		player.play()
		_fade_player(_music_active, 0.0, fade, false)


func stop_music(fade: float = MUSIC_FADE) -> void:
	_current_music = &""
	_fade_player(_music_active, SILENT_DB, fade, true)


func current_music() -> StringName:
	return _current_music


func _fade_player(index: int, to_db: float, time: float, stop_after: bool) -> void:
	if _music_tweens[index] != null:
		_music_tweens[index].kill()
	var player: AudioStreamPlayer = _music_players[index]
	var tween: Tween = create_tween()
	tween.tween_property(player, ^"volume_db", to_db, maxf(time, 0.01)).set_trans(Tween.TRANS_SINE)
	if stop_after:
		tween.tween_callback(player.stop)
	_music_tweens[index] = tween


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
