class_name Boat
extends CharacterBody2D
## A rowable bangka. Moored at a dock until the player boards it; then it
## reads movement input, drifts with water drag, and can moor at any Dock.

signal boarded(pilot: Player)
signal disembarked(pilot: Player)
## Emitted when the contextual action while piloting changes ("" = none).
signal prompt_changed(prompt: String)

enum State { MOORED, PILOTED, DOCKING }

const HEADING_VECTORS: Dictionary = {
	&"north": Vector2.UP, &"south": Vector2.DOWN, &"east": Vector2.RIGHT, &"west": Vector2.LEFT}
## How far behind the boat's center the motor sits, by heading.
const MOTOR_DISTANCE: float = 17.0

@export var boat_id: StringName = &"bangka"
@export var display_name: String = "bangka"
@export var max_speed: float = 58.0
@export var acceleration: float = 80.0
## Fraction of speed lost per second when not rowing.
@export_range(0.0, 5.0) var water_drag: float = 1.4
@export var stroke_interval: float = 0.6
@export var heading: StringName = &"south"

var state: State = State.MOORED
var pilot: Player = null
var nearby_dock: Dock = null

var _stroke_timer: float = 0.0
var _last_prompt: String = ""
var _motor_sprite: Sprite2D
var _wake: CPUParticles2D
## How far the hull is pushed down by someone stepping in or out (decays to 0).
var _dip: float = 0.0
var _storm_warned: bool = false
var _gust: Vector2 = Vector2.ZERO
var _gust_timer: float = 0.0
var _bob_time: float = 0.0


@onready var sprite: AnimatedSprite2D = $Sprite
@onready var board_interactable: Interactable = $BoardInteractable


func _ready() -> void:
	add_to_group(&"boats")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = PhysicsLayers.BOAT
	collision_mask = PhysicsLayers.WORLD | PhysicsLayers.SHORE
	board_interactable.prompt = "Board %s" % display_name
	board_interactable.interacted.connect(_on_board_requested)
	_build_motor_visuals()
	BoatManager.boat_changed.connect(_on_boat_changed)
	_update_animation(false)


func _physics_process(delta: float) -> void:
	if state != State.PILOTED:
		return
	var input: Vector2 = Vector2.ZERO
	if GameManager.is_gameplay_input_allowed():
		input = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var motoring: bool = input != Vector2.ZERO and BoatManager.motor_running(boat_id)
	var top_speed: float = max_speed * (BoatManager.speed_multiplier(boat_id) if motoring else 1.0)
	var accel: float = acceleration * (1.6 if motoring else 1.0)
	velocity = Boat.step_velocity(velocity, input, accel, top_speed, water_drag, delta)
	velocity += _storm_push(delta)
	if input != Vector2.ZERO:
		heading = Direction.heading_name(input)
		_stroke_timer -= delta
		if _stroke_timer <= 0.0:
			_stroke_timer = 0.16 if motoring else stroke_interval
			AudioManager.play_sfx(&"motor" if motoring else &"paddle", 0.08 if motoring else 0.15)
			if not motoring:
				var side: Vector2 = HEADING_VECTORS.get(heading, Vector2.DOWN).orthogonal() * 11.0
				FX.splash(get_parent(), global_position + (side if randf() < 0.5 else -side))
	else:
		_stroke_timer = 0.0
	if motoring and BoatManager.burn_fuel(boat_id, delta):
		GameManager.notify("Out of fuel! Back to rowing. Junjun sells gasolina.")
	move_and_slide()
	_update_animation(input != Vector2.ZERO and not motoring)
	_update_motor_visuals(motoring)
	_update_prompt()


## In a storm, gusts shove boats without a reinforced outrigger around.
func _storm_push(delta: float) -> Vector2:
	if not WeatherManager.is_stormy() or BoatManager.is_storm_safe(boat_id):
		_storm_warned = false
		return Vector2.ZERO
	if not _storm_warned:
		_storm_warned = true
		GameManager.notify("The storm tosses your bangka around! Junjun can reinforce the outrigger.")
	_gust_timer -= delta
	if _gust_timer <= 0.0:
		_gust_timer = randf_range(0.8, 2.0)
		_gust = Vector2.from_angle(randf() * TAU) * randf_range(25.0, 55.0)
	return _gust * delta


## Gentle bobbing on the swell: smooth sub-pixel motion, faster and deeper in rough weather.
func _process(delta: float) -> void:
	var rough: float = Weather.ROUGHNESS[WeatherManager.current]
	_bob_time += delta * (1.6 + rough * 0.6)
	var phase: float = _bob_time + global_position.x * 0.02
	_dip = move_toward(_dip, 0.0, delta * 5.0)
	var settle: float = _dip * sin(_dip * 4.0 + 1.2)  # dips, then rocks back up
	sprite.position = Vector2(sin(phase * 0.5) * 0.4 * rough, sin(phase) * (0.8 + rough * 0.5) + settle)


func _build_motor_visuals() -> void:
	_motor_sprite = Sprite2D.new()
	_motor_sprite.name = "Motor"
	_motor_sprite.texture = load("res://assets/sprites/boats/motor.png")
	sprite.add_child(_motor_sprite)  # rides the bobbing hull
	_wake = CPUParticles2D.new()
	_wake.name = "Wake"
	_wake.amount = 24
	_wake.lifetime = 0.9
	_wake.emitting = false
	_wake.local_coords = false
	_wake.direction = Vector2.ZERO
	_wake.spread = 180.0
	_wake.initial_velocity_min = 4.0
	_wake.initial_velocity_max = 10.0
	_wake.gravity = Vector2.ZERO
	_wake.scale_amount_min = 1.0
	_wake.scale_amount_max = 2.0
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(0.95, 1, 1, 0.9), Color(0.85, 0.95, 1, 0)])
	_wake.color_ramp = fade
	_wake.show_behind_parent = true
	add_child(_wake)
	_on_boat_changed(boat_id)


func _update_motor_visuals(motoring: bool) -> void:
	if _motor_sprite == null or not _motor_sprite.visible:
		return
	var back: Vector2 = -HEADING_VECTORS.get(heading, Vector2.DOWN)
	_motor_sprite.position = back * MOTOR_DISTANCE + Vector2(0, -2)
	_motor_sprite.rotation = back.angle() - PI / 2.0
	_motor_sprite.offset = Vector2(randf_range(-0.4, 0.4), 0) if motoring else Vector2.ZERO
	_wake.position = back * (MOTOR_DISTANCE + 5.0)
	_wake.emitting = motoring


func _on_boat_changed(changed_id: StringName) -> void:
	if changed_id != boat_id or _motor_sprite == null:
		return
	# A lantsa or basnig has its own engine inside; the outboard is only for the bangka.
	_motor_sprite.visible = BoatManager.get_part(boat_id, BoatPartData.Slot.MOTOR) != null \
			and BoatManager.vessel(boat_id) == null
	var frames_path: String = "res://assets/animations/%s_frames.tres" % BoatManager.look(boat_id)
	if sprite.sprite_frames.resource_path != frames_path and ResourceLoader.exists(frames_path):
		var animation: StringName = sprite.animation
		sprite.sprite_frames = load(frames_path)
		sprite.play(animation)
	_update_motor_visuals(false)


func _unhandled_input(event: InputEvent) -> void:
	if state != State.PILOTED or not GameManager.is_gameplay_input_allowed():
		return
	if event.is_action_pressed(&"interact") and can_dock():
		get_viewport().set_input_as_handled()
		dock_and_disembark()
	elif event.is_action_pressed(&"interact") and nearby_travel_point() != null:
		get_viewport().set_input_as_handled()
		var point: TravelPoint = nearby_travel_point()
		if point.is_open():
			GameManager.request_travel(point.target_region, point.target_point)
		else:
			GameManager.notify("%s: the crossing %s." % [point.label, point.lock_reason()])


## The sea-route buoy the boat is floating next to, if any.
func nearby_travel_point() -> TravelPoint:
	for node: Node in get_tree().get_nodes_in_group(&"travel_points"):
		var point := node as TravelPoint
		if point != null and point.contains(global_position):
			return point
	return null


## Pure movement step, kept static so it can be unit tested.
static func step_velocity(current: Vector2, input: Vector2, accel: float, top_speed: float,
		drag: float, delta: float) -> Vector2:
	var result: Vector2 = current
	if input != Vector2.ZERO:
		result += input.limit_length(1.0) * accel * delta
	result *= maxf(0.0, 1.0 - drag * delta)
	return result.limit_length(top_speed)


func is_piloted() -> bool:
	return state == State.PILOTED


func can_dock() -> bool:
	return state == State.PILOTED and nearby_dock != null


func board(player: Player) -> void:
	if state != State.MOORED or player == null:
		return
	pilot = player
	state = State.PILOTED
	board_interactable.enabled = false
	player.enter_vehicle(self)
	_dip = 3.0  # the hull settles under your weight
	FX.ripple(get_parent(), global_position, 16.0)
	AudioManager.play_sfx(&"board")
	_update_animation(false)
	boarded.emit(player)
	_update_prompt()


## Moors at the nearest mooring point of the current dock and lets the pilot off.
func dock_and_disembark() -> void:
	if not can_dock():
		return
	var mooring: MooringPoint = nearby_dock.get_nearest_mooring(global_position)
	if mooring == null:
		return
	state = State.DOCKING
	velocity = Vector2.ZERO
	GameManager.push_input_block(&"docking")
	heading = mooring.heading
	_update_animation(false)
	var tween: Tween = create_tween()
	tween.tween_property(self, ^"global_position", mooring.global_position, 0.35)
	await tween.finished
	GameManager.pop_input_block(&"docking")
	_finish_mooring(mooring)


## Places the boat at a mooring and the pilot (if any) on land, immediately.
func moor_at(mooring: MooringPoint) -> void:
	velocity = Vector2.ZERO
	global_position = mooring.global_position
	reset_physics_interpolation()
	heading = mooring.heading
	_finish_mooring(mooring)


func set_nearby_dock(dock: Dock) -> void:
	nearby_dock = dock
	_update_prompt()


func clear_nearby_dock(dock: Dock) -> void:
	if nearby_dock == dock:
		nearby_dock = null
	_update_prompt()


func get_prompt() -> String:
	if can_dock():
		return "Dock at %s" % nearby_dock.display_name
	if state == State.PILOTED:
		var point: TravelPoint = nearby_travel_point()
		if point != null:
			return point.get_prompt()
	return ""


func to_save_data() -> Dictionary:
	return {
		"x": global_position.x,
		"y": global_position.y,
		"heading": String(heading),
		"piloted": state != State.MOORED,
	}


func load_save_data(data: Dictionary) -> void:
	global_position = Vector2(float(data.get("x", global_position.x)), float(data.get("y", global_position.y)))
	reset_physics_interpolation()
	heading = StringName(data.get("heading", String(heading)))
	_update_animation(false)


func _finish_mooring(mooring: MooringPoint) -> void:
	var former_pilot: Player = pilot
	state = State.MOORED
	pilot = null
	board_interactable.enabled = true
	_update_animation(false)
	_update_prompt()
	if former_pilot != null:
		former_pilot.exit_vehicle(mooring.get_landing_position(), mooring.landing_facing)
		former_pilot.hop()
		_dip = 2.5  # the hull rocks as you step off
		AudioManager.play_sfx(&"board")
		disembarked.emit(former_pilot)


func _update_animation(rowing: bool) -> void:
	var prefix: String = "moored_"
	if state != State.MOORED:
		prefix = "row_" if rowing else "idle_"
	var anim: StringName = StringName(prefix + String(heading))
	if sprite.animation != anim:
		sprite.play(anim)


func _update_prompt() -> void:
	var prompt: String = get_prompt()
	if prompt != _last_prompt:
		_last_prompt = prompt
		prompt_changed.emit(prompt)


func _on_board_requested(actor: Node) -> void:
	var player: Player = actor as Player
	if player != null:
		board(player)
