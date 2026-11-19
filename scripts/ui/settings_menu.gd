class_name SettingsMenu
extends Control
## Volume, display and control settings. Used by the main and pause menus.

signal closed

@onready var master_slider: HSlider = %MasterSlider
@onready var music_slider: HSlider = %MusicSlider
@onready var sfx_slider: HSlider = %SfxSlider
@onready var ambience_slider: HSlider = %AmbienceSlider
@onready var fullscreen_button: Button = %FullscreenButton
@onready var touch_button: Button = %TouchButton
@onready var back_button: Button = %BackButton


func _ready() -> void:
	hide()
	for slider: HSlider in [master_slider, music_slider, sfx_slider, ambience_slider]:
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
	master_slider.value_changed.connect(_on_volume_changed.bind(&"master"))
	music_slider.value_changed.connect(_on_volume_changed.bind(&"music"))
	sfx_slider.value_changed.connect(_on_volume_changed.bind(&"sfx"))
	ambience_slider.value_changed.connect(_on_volume_changed.bind(&"ambience"))
	fullscreen_button.pressed.connect(_on_fullscreen_pressed)
	touch_button.pressed.connect(_on_touch_pressed)
	back_button.pressed.connect(close)
	fullscreen_button.visible = not (OS.has_feature("mobile") or OS.has_feature("web"))
	UISounds.wire(self)


func open() -> void:
	master_slider.set_value_no_signal(SettingsManager.master_volume)
	music_slider.set_value_no_signal(SettingsManager.music_volume)
	sfx_slider.set_value_no_signal(SettingsManager.sfx_volume)
	ambience_slider.set_value_no_signal(SettingsManager.ambience_volume)
	_refresh_labels()
	show()
	master_slider.grab_focus()


func close() -> void:
	SettingsManager.save_and_apply()
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if visible and (event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause")):
		get_viewport().set_input_as_handled()
		AudioManager.play_sfx(&"ui_back")
		close()


func _on_volume_changed(value: float, which: StringName) -> void:
	match which:
		&"master":
			SettingsManager.master_volume = value
		&"music":
			SettingsManager.music_volume = value
		&"sfx":
			SettingsManager.sfx_volume = value
			AudioManager.play_sfx(&"ui_move")
		&"ambience":
			SettingsManager.ambience_volume = value
	SettingsManager.apply()


func _on_fullscreen_pressed() -> void:
	SettingsManager.fullscreen = not SettingsManager.fullscreen
	SettingsManager.save_and_apply()
	_refresh_labels()


func _on_touch_pressed() -> void:
	SettingsManager.cycle_touch_controls()
	_refresh_labels()


func _refresh_labels() -> void:
	fullscreen_button.text = "Fullscreen: %s" % ("On" if SettingsManager.fullscreen else "Off")
	touch_button.text = "Touch controls: %s" % SettingsManager.touch_controls.capitalize()
