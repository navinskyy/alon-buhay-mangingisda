extends Control
## Title screen: continue, new game, load, settings, quit.

enum SlotMode { NEW_GAME, LOAD_GAME }

var _slot_mode: SlotMode = SlotMode.NEW_GAME
var _confirm_slot: int = -1

@onready var main_buttons: VBoxContainer = %MainButtons
@onready var continue_button: Button = %ContinueButton
@onready var new_game_button: Button = %NewGameButton
@onready var load_button: Button = %LoadButton
@onready var settings_button: Button = %SettingsButton
@onready var quit_button: Button = %QuitButton
@onready var slot_panel: PanelContainer = %SlotPanel
@onready var slot_title: Label = %SlotTitle
@onready var slot_buttons: VBoxContainer = %SlotButtons
@onready var slot_back_button: Button = %SlotBackButton
@onready var settings_menu: SettingsMenu = %SettingsMenu
@onready var version_label: Label = %VersionLabel


func _ready() -> void:
	get_tree().paused = false
	AudioManager.stop_ambience()
	AudioManager.play_music(&"title")
	version_label.text = "v%s" % GameManager.get_version()
	continue_button.pressed.connect(_on_continue)
	new_game_button.pressed.connect(_open_slots.bind(SlotMode.NEW_GAME))
	load_button.pressed.connect(_open_slots.bind(SlotMode.LOAD_GAME))
	settings_button.pressed.connect(_on_settings)
	quit_button.pressed.connect(func() -> void: get_tree().quit())
	quit_button.visible = not (OS.has_feature("mobile") or OS.has_feature("web"))
	slot_back_button.pressed.connect(_close_slots)
	settings_menu.closed.connect(_show_main)
	for i: int in SaveManager.SLOT_COUNT:
		var button := Button.new()
		button.custom_minimum_size = Vector2(220, 22)
		button.pressed.connect(_on_slot_pressed.bind(i))
		slot_buttons.add_child(button)
	UISounds.wire(self)
	_show_main()


func _unhandled_input(event: InputEvent) -> void:
	if slot_panel.visible and event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		AudioManager.play_sfx(&"ui_back")
		_close_slots()


func _show_main() -> void:
	var has_save: bool = SaveManager.has_any_save()
	continue_button.visible = has_save
	load_button.disabled = not has_save
	slot_panel.hide()
	main_buttons.show()
	(continue_button if has_save else new_game_button).grab_focus()


func _on_continue() -> void:
	var slot: int = SaveManager.most_recent_slot()
	if slot >= 0:
		GameManager.continue_game(slot)


func _on_settings() -> void:
	main_buttons.hide()
	settings_menu.open()


func _open_slots(mode: SlotMode) -> void:
	_slot_mode = mode
	_confirm_slot = -1
	slot_title.text = "Choose a slot for your new game" if mode == SlotMode.NEW_GAME else "Load which game?"
	_refresh_slots()
	main_buttons.hide()
	slot_panel.show()
	(slot_buttons.get_child(0) as Button).grab_focus()


func _close_slots() -> void:
	_show_main()


func _refresh_slots() -> void:
	for i: int in SaveManager.SLOT_COUNT:
		var button: Button = slot_buttons.get_child(i) as Button
		var summary: Dictionary = SaveManager.get_slot_summary(i)
		if summary.get("exists", false):
			button.text = "Slot %d   Day %d   %s   %s" % [i + 1, int(summary["day"]),
					Wallet.format_pesos(int(summary["money"])), SaveData.format_play_time(float(summary["play_time"]))]
		else:
			button.text = "Slot %d   - empty -" % (i + 1)
		button.disabled = _slot_mode == SlotMode.LOAD_GAME and not summary.get("exists", false)
		if i == _confirm_slot:
			button.text = "Overwrite slot %d? Press again" % (i + 1)


func _on_slot_pressed(slot: int) -> void:
	if _slot_mode == SlotMode.LOAD_GAME:
		GameManager.continue_game(slot)
		return
	if SaveManager.has_save(slot) and _confirm_slot != slot:
		_confirm_slot = slot
		_refresh_slots()
		return
	GameManager.start_new_game(slot)
