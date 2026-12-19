class_name Player
extends CharacterBody2D
## The player on foot: 4-direction movement, animation, and interaction.
## While aboard a boat the player is hidden and the boat takes over control.

signal focus_changed(target: Interactable)

## Where the rod tip is (relative to the feet) while holding the line out, per facing.
## Matches the "hold" pose drawn in tools/art/generate_art.py.
const ROD_TIPS: Dictionary = {
	&"down": Vector2(7, -1),
	&"up": Vector2(6, -29),
	&"left": Vector2(-8, -17),
	&"right": Vector2(7, -17),
}

## Pixels between footstep dust puffs.
const STEP_LENGTH: float = 18.0

@export var walk_speed: float = 72.0
@export var acceleration: float = 900.0
@export var friction: float = 1200.0

var facing: Vector2 = Vector2.DOWN
## The boat the player is currently aboard, or null when on foot.
var vehicle: Node2D = null
## Fishing pose override: &"cast", &"fish" or &"" for normal animation.
var pose: StringName = &""
## Pixels walked since the last footstep puff.
var _stride: float = 0.0
var _left_foot: bool = false

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var collision: CollisionShape2D = $Collision
@onready var detector: InteractionDetector = $InteractionDetector


func _ready() -> void:
	add_to_group(&"player")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = PhysicsLayers.PLAYER
	collision_mask = PhysicsLayers.WORLD | PhysicsLayers.WATER
	detector.actor = self
	detector.focus_changed.connect(_on_detector_focus_changed)
	_play_animation(false)


func _physics_process(delta: float) -> void:
	if vehicle != null:
		return
	var input: Vector2 = Vector2.ZERO
	if GameManager.is_gameplay_input_allowed():
		input = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if input != Vector2.ZERO:
		velocity = velocity.move_toward(input * walk_speed * CookingManager.walk_multiplier(), acceleration * delta)
		facing = Direction.to_cardinal(input)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
	var before: Vector2 = global_position
	move_and_slide()
	detector.position = facing * 10.0 + Vector2(0.0, -6.0)
	_play_animation(input != Vector2.ZERO)
	_footsteps(global_position.distance_to(before))


func _footsteps(moved: float) -> void:
	_stride += moved
	if _stride < STEP_LENGTH or moved < 0.1:
		return
	_stride = 0.0
	var region: Region = GameManager.current_region
	if region == null or not region.is_ancestor_of(self):
		return
	var ground: String = region.ground_kind(global_position)
	FX.dust(get_parent(), global_position + Vector2(0, -1), ground)
	if ground == "sand":  # a pair of prints, one per foot, that fade behind you
		_left_foot = not _left_foot
		FX.footprint(get_parent(), global_position, facing, _left_foot)
		FX.footprint(get_parent(), global_position - facing * STEP_LENGTH * 0.5, facing, not _left_foot)


func _unhandled_input(event: InputEvent) -> void:
	if vehicle != null or not GameManager.is_gameplay_input_allowed():
		return
	if event.is_action_pressed(&"interact") and detector.interact_focused():
		get_viewport().set_input_as_handled()


func face(direction: Vector2) -> void:
	var cardinal: Vector2 = Direction.to_cardinal(direction)
	if cardinal != Vector2.ZERO:
		facing = cardinal
		_play_animation(false)


func set_pose(new_pose: StringName) -> void:
	pose = new_pose
	_play_animation(false)


func get_rod_tip() -> Vector2:
	return global_position + ROD_TIPS[Direction.facing_name(facing)]


func enter_vehicle(boat: Node2D) -> void:
	vehicle = boat
	velocity = Vector2.ZERO
	visible = false
	collision.set_deferred(&"disabled", true)
	detector.set_active(false)


## A little hop (stepping off a boat): only the sprite jumps; the body stays put.
func hop(height: float = 7.0, time: float = 0.3) -> void:
	var tween: Tween = create_tween()
	tween.tween_method(func(k: float) -> void: sprite.position.y = -roundf(sin(k * PI) * height), 0.0, 1.0, time)
	tween.tween_callback(func() -> void:
		var region: Region = GameManager.current_region
		if region != null and region.is_ancestor_of(self):
			FX.dust(get_parent(), global_position + Vector2(0, -1), region.ground_kind(global_position)))


func exit_vehicle(landing_position: Vector2, face_direction: Vector2 = Vector2.UP) -> void:
	vehicle = null
	global_position = landing_position
	reset_physics_interpolation()
	visible = true
	collision.set_deferred(&"disabled", false)
	detector.set_active(true)
	face(face_direction)


func is_on_foot() -> bool:
	return vehicle == null


func to_save_data() -> Dictionary:
	return {
		"x": global_position.x,
		"y": global_position.y,
		"facing": String(Direction.facing_name(facing)),
	}


func load_save_data(data: Dictionary) -> void:
	global_position = Vector2(float(data.get("x", global_position.x)), float(data.get("y", global_position.y)))
	reset_physics_interpolation()
	face(Direction.facing_vector(StringName(data.get("facing", "down"))))


func _play_animation(moving: bool) -> void:
	var prefix: String = ("walk_" if moving else "idle_") if pose == &"" else String(pose) + "_"
	var anim: StringName = StringName(prefix + Direction.facing_name(facing))
	if sprite.animation != anim:
		sprite.play(anim)


func _on_detector_focus_changed(target: Interactable) -> void:
	focus_changed.emit(target)
