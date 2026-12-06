class_name TouchControls
extends Control
## Mobile control overlay: joystick, context action button, pause button.
## Shown according to SettingsManager.touch_controls ("auto", "on", "off").

signal pause_pressed
signal bag_pressed

@onready var joystick: TouchJoystick = %Joystick
@onready var action_button: TouchActionButton = %ActionButton
@onready var pause_button: TextureButton = %PauseButton
@onready var fish_button: TouchActionButton = %FishButton
@onready var bag_button: TextureButton = %BagButton


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	SettingsManager.settings_changed.connect(_refresh_visibility)
	pause_button.pressed.connect(func() -> void: pause_pressed.emit())
	bag_button.pressed.connect(func() -> void: bag_pressed.emit())
	set_fishing_hint("")
	_refresh_visibility()


## Short label for the action button, derived from the HUD prompt.
func set_prompt(prompt: String) -> void:
	action_button.set_context(TouchControls.short_label(prompt))


## Lights up the Fish button when there's water to cast into, or during a fishing attempt.
func set_fishing_hint(hint: String) -> void:
	if hint.is_empty():
		fish_button.set_context("")
	elif hint.begins_with("Hold to cast"):
		fish_button.set_context("Fish")
	elif hint.begins_with("BITE"):
		fish_button.set_context("Hook!")
	elif hint.begins_with("Hold to reel"):
		fish_button.set_context("Reel")
	else:
		fish_button.set_context("Fish")


static func short_label(prompt: String) -> String:
	if prompt.is_empty():
		return ""
	return prompt.get_slice(" ", 0)


func _refresh_visibility() -> void:
	visible = SettingsManager.touch_controls_visible()
	if not visible:
		joystick.release()
