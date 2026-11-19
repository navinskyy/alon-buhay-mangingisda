class_name FollowCamera
extends Camera2D
## Pixel-snapped camera that follows a target and stays inside the map.

@export var target: Node2D


func _ready() -> void:
	position_smoothing_enabled = false
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS


func _physics_process(_delta: float) -> void:
	snap_to_target()


func snap_to_target() -> void:
	if is_instance_valid(target):
		global_position = target.global_position.round()


func set_bounds(bounds: Rect2i) -> void:
	limit_left = bounds.position.x
	limit_top = bounds.position.y
	limit_right = bounds.end.x
	limit_bottom = bounds.end.y
