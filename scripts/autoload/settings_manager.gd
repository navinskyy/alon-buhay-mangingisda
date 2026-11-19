extends Node
## Player preferences, stored in user://settings.cfg (separate from saves).

signal settings_changed

const SETTINGS_PATH: String = "user://settings.cfg"
const TOUCH_MODES: PackedStringArray = ["auto", "on", "off"]

var master_volume: float = 0.8
var music_volume: float = 0.7
var sfx_volume: float = 0.8
var ambience_volume: float = 0.6
var fullscreen: bool = false
## "auto" shows touch controls only on touchscreen devices.
var touch_controls: String = "auto"


func _ready() -> void:
	load_settings()
	apply()


func touch_controls_visible() -> bool:
	match touch_controls:
		"on":
			return true
		"off":
			return false
	return DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")


func cycle_touch_controls() -> void:
	var index: int = TOUCH_MODES.find(touch_controls)
	touch_controls = TOUCH_MODES[(index + 1) % TOUCH_MODES.size()]
	save_and_apply()


func save_and_apply() -> void:
	save_settings()
	apply()


func apply() -> void:
	AudioManager.set_bus_volume(&"Master", master_volume)
	AudioManager.set_bus_volume(&"Music", music_volume)
	AudioManager.set_bus_volume(&"SFX", sfx_volume)
	AudioManager.set_bus_volume(&"Ambience", ambience_volume)
	if _can_change_window_mode():
		var mode: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen \
				else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != mode:
			DisplayServer.window_set_mode(mode)
	settings_changed.emit()


func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	master_volume = float(config.get_value("audio", "master", master_volume))
	music_volume = float(config.get_value("audio", "music", music_volume))
	sfx_volume = float(config.get_value("audio", "sfx", sfx_volume))
	ambience_volume = float(config.get_value("audio", "ambience", ambience_volume))
	fullscreen = bool(config.get_value("display", "fullscreen", fullscreen))
	var mode: String = str(config.get_value("controls", "touch_controls", touch_controls))
	touch_controls = mode if TOUCH_MODES.has(mode) else "auto"


func save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "master", master_volume)
	config.set_value("audio", "music", music_volume)
	config.set_value("audio", "sfx", sfx_volume)
	config.set_value("audio", "ambience", ambience_volume)
	config.set_value("display", "fullscreen", fullscreen)
	config.set_value("controls", "touch_controls", touch_controls)
	config.save(SETTINGS_PATH)


func _can_change_window_mode() -> bool:
	return DisplayServer.get_name() != "headless" and not OS.has_feature("mobile") \
			and not OS.has_feature("web")
