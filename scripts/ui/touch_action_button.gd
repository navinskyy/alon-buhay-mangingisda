class_name TouchActionButton
extends Control
## Round touch button that fires an InputMap action (default: interact) and
## shows a short context label ("Talk", "Board", "Dock"...).

@export var action: StringName = &"interact"

var _touch_index: int = -1

@onready var icon: TextureRect = $Icon
@onready var label: Label = $Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_context("")


func set_context(text: String) -> void:
	label.text = text
	icon.modulate = Color(1, 1, 1, 1.0 if not text.is_empty() else 0.55)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if touch == null:
		return
	if touch.pressed and _touch_index == -1 and _hit(touch.position):
		_touch_index = touch.index
		icon.position.y += 1
		get_viewport().set_input_as_handled()
		_send(true)
	elif not touch.pressed and touch.index == _touch_index:
		_touch_index = -1
		icon.position.y -= 1
		get_viewport().set_input_as_handled()
		_send(false)


func _hit(point: Vector2) -> bool:
	var rect: Rect2 = get_global_rect()
	return point.distance_to(rect.get_center()) <= rect.size.x * 0.5 + 6.0


func _send(pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)
