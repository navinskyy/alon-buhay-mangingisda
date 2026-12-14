class_name FollowCamera
extends Camera2D
## Camera that follows a target smoothly and stays inside the map.
##
## The target moves in physics steps (60 per second). With physics
## interpolation on, the target is drawn between steps; the camera does the
## same by blending its last two physics samples every rendered frame, so the
## view glides on 120 Hz screens instead of stepping. A small look-ahead
## eases toward the direction of travel.

## How far ahead (px) to look in the direction the target is moving, at full speed.
@export var look_ahead: float = 14.0
## How quickly the look-ahead eases in and out (higher = snappier).
@export var look_ahead_speed: float = 3.0

@export var target: Node2D

var _previous: Vector2 = Vector2.ZERO
var _current: Vector2 = Vector2.ZERO
var _lead: Vector2 = Vector2.ZERO


func _ready() -> void:
	position_smoothing_enabled = false
	process_callback = Camera2D.CAMERA2D_PROCESS_IDLE
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	snap_to_target()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(target):
		return
	_previous = _current
	_current = target.global_position
	var speed: Vector2 = (_current - _previous) / maxf(delta, 0.0001)
	var wanted: Vector2 = (speed / 80.0).limit_length(1.0) * look_ahead
	_lead = _lead.lerp(wanted, 1.0 - exp(-look_ahead_speed * delta))


func _process(_delta: float) -> void:
	if not is_instance_valid(target):
		return
	var fraction: float = Engine.get_physics_interpolation_fraction()
	global_position = _previous.lerp(_current, fraction) + _lead


## Jumps straight to the target (after teleports, loading and travel).
func snap_to_target() -> void:
	if is_instance_valid(target):
		_current = target.global_position
		_previous = _current
		_lead = Vector2.ZERO
		global_position = _current
		reset_smoothing()


func set_bounds(bounds: Rect2i) -> void:
	limit_left = bounds.position.x
	limit_top = bounds.position.y
	limit_right = bounds.end.x
	limit_bottom = bounds.end.y
