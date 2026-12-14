class_name DialogueBox
extends Control
## Shows lines of dialogue one at a time with a typewriter effect.
## Advance with interact (E), a click, or a tap anywhere.

signal closed

const CHARS_PER_SECOND: float = 48.0

var _lines: PackedStringArray = PackedStringArray()
var _index: int = 0
var _typing: bool = false
var _shown: float = 0.0

@onready var name_tag: PanelContainer = %NameTag
@onready var name_label: Label = %NameLabel
@onready var text_label: Label = %TextLabel
@onready var continue_hint: Label = %ContinueHint


func _ready() -> void:
	hide()


func is_open() -> bool:
	return visible


func open(speaker: String, lines: PackedStringArray) -> void:
	if lines.is_empty():
		GameManager.finish_dialogue()
		return
	_lines = lines
	_index = 0
	name_label.text = speaker
	name_tag.visible = not speaker.is_empty()
	show()
	UIAnim.pop_in(get_node(^"Panel") as Control)
	GameManager.push_input_block(&"dialogue")
	_show_line()


func advance() -> void:
	if _typing:
		_finish_typing()
		return
	_index += 1
	if _index >= _lines.size():
		close()
	else:
		AudioManager.play_sfx(&"ui_move")
		_show_line()


func close() -> void:
	hide()
	_typing = false
	GameManager.pop_input_block(&"dialogue")
	GameManager.finish_dialogue()
	closed.emit()


func _process(delta: float) -> void:
	if not _typing:
		continue_hint.visible = visible and fmod(Time.get_ticks_msec() / 400.0, 2.0) < 1.4
		return
	_shown += delta * CHARS_PER_SECOND
	var count: int = int(_shown)
	if count != text_label.visible_characters:
		text_label.visible_characters = count
		if count % 3 == 0:
			AudioManager.play_sfx(&"dialogue", 0.05)
	if count >= text_label.get_total_character_count():
		_finish_typing()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var pressed: bool = event.is_action_pressed(&"interact") or event.is_action_pressed(&"ui_accept")
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	if mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
		pressed = true
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if touch != null and touch.pressed:
		pressed = true
	if pressed:
		get_viewport().set_input_as_handled()
		advance()


func _show_line() -> void:
	text_label.text = _lines[_index]
	text_label.visible_characters = 0
	_shown = 0.0
	_typing = true
	continue_hint.hide()


func _finish_typing() -> void:
	_typing = false
	text_label.visible_characters = -1
