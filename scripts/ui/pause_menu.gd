class_name PauseMenu
extends Control
## Pause overlay: resume, save, settings, quit to title.

signal resume_requested
signal save_requested
signal quit_requested

@onready var panel: PanelContainer = %Panel
@onready var resume_button: Button = %ResumeButton
@onready var save_button: Button = %SaveButton
@onready var settings_button: Button = %SettingsButton
@onready var quit_button: Button = %QuitButton
@onready var status_label: Label = %StatusLabel
@onready var settings_menu: SettingsMenu = %SettingsMenu


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	resume_button.pressed.connect(func() -> void: resume_requested.emit())
	save_button.pressed.connect(func() -> void: save_requested.emit())
	quit_button.pressed.connect(func() -> void: quit_requested.emit())
	settings_button.pressed.connect(_open_settings)
	settings_menu.closed.connect(_on_settings_closed)
	UISounds.wire(self)


func open() -> void:
	status_label.text = ""
	panel.show()
	settings_menu.hide()
	show()
	UIAnim.pop_in(get_node(^"Panel") as Control)
	resume_button.grab_focus()


func close() -> void:
	settings_menu.hide()
	hide()


func is_settings_open() -> bool:
	return settings_menu.visible


func set_status(text: String) -> void:
	status_label.text = text


func _open_settings() -> void:
	panel.hide()
	settings_menu.open()


func _on_settings_closed() -> void:
	panel.show()
	settings_button.grab_focus()
