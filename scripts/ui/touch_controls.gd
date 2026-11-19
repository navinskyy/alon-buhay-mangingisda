class_name TouchControls
extends Control
## Mobile control overlay: joystick, context action button, pause button.
## Shown according to SettingsManager.touch_controls ("auto", "on", "off").

signal pause_pressed

@onready var joystick: TouchJoystick = %Joystick
@onready var action_button: TouchActionButton = %ActionButton
@onready var pause_button: TextureButton = %PauseButton


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	SettingsManager.settings_changed.connect(_refresh_visibility)
	pause_button.pressed.connect(func() -> void: pause_pressed.emit())
	_refresh_visibility()


## Short label for the action button, derived from the HUD prompt.
func set_prompt(prompt: String) -> void:
	action_button.set_context(TouchControls.short_label(prompt))


static func short_label(prompt: String) -> String:
	if prompt.is_empty():
		return ""
	return prompt.get_slice(" ", 0)


func _refresh_visibility() -> void:
	visible = SettingsManager.touch_controls_visible()
	if not visible:
		joystick.release()
