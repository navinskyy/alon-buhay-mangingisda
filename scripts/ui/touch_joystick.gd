class_name TouchJoystick
extends Control
## Floating on-screen joystick. Touch anywhere inside this control to place the
## stick; drag to move. Drives the same InputMap actions as the keyboard.

@export var radius: float = 20.0
@export_range(0.0, 0.9) var deadzone: float = 0.2
@export var action_left: StringName = &"move_left"
@export var action_right: StringName = &"move_right"
@export var action_up: StringName = &"move_up"
@export var action_down: StringName = &"move_down"

var output: Vector2 = Vector2.ZERO

var _touch_index: int = -1
var _center: Vector2 = Vector2.ZERO
var _rest_center: Vector2 = Vector2.ZERO

@onready var base: TextureRect = $Base
@onready var knob: TextureRect = $Base/Knob


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rest_center = base.position + base.size * 0.5
	_reset_visuals()


## Converts a touch offset from the stick center into a -1..1 input vector.
static func compute_output(offset: Vector2, stick_radius: float, dead: float) -> Vector2:
	if stick_radius <= 0.0:
		return Vector2.ZERO
	var v: Vector2 = (offset / stick_radius).limit_length(1.0)
	var length: float = v.length()
	if length < dead:
		return Vector2.ZERO
	return v.normalized() * inverse_lerp(dead, 1.0, length)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if touch != null:
		if touch.pressed and _touch_index == -1 and get_global_rect().has_point(touch.position):
			_touch_index = touch.index
			_center = touch.position - global_position
			_update(touch.position)
			get_viewport().set_input_as_handled()
		elif not touch.pressed and touch.index == _touch_index:
			release()
			get_viewport().set_input_as_handled()
		return
	var drag: InputEventScreenDrag = event as InputEventScreenDrag
	if drag != null and drag.index == _touch_index:
		_update(drag.position)
		get_viewport().set_input_as_handled()


func release() -> void:
	_touch_index = -1
	output = Vector2.ZERO
	_apply_actions()
	_reset_visuals()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree() and _touch_index != -1:
		release()


func _update(screen_position: Vector2) -> void:
	var offset: Vector2 = screen_position - global_position - _center
	output = TouchJoystick.compute_output(offset, radius, deadzone)
	base.position = (_center - base.size * 0.5).round()
	knob.position = (base.size * 0.5 + offset.limit_length(radius) - knob.size * 0.5).round()
	_apply_actions()


func _apply_actions() -> void:
	_set_action(action_left, maxf(0.0, -output.x))
	_set_action(action_right, maxf(0.0, output.x))
	_set_action(action_up, maxf(0.0, -output.y))
	_set_action(action_down, maxf(0.0, output.y))


func _set_action(action: StringName, strength: float) -> void:
	if strength > 0.0:
		Input.action_press(action, strength)
	else:
		Input.action_release(action)


func _reset_visuals() -> void:
	base.position = (_rest_center - base.size * 0.5).round()
	knob.position = ((base.size - knob.size) * 0.5).round()
