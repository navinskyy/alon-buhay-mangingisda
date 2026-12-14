class_name DiscoverySpot
extends Node2D
## Marks a discovery in the world with a soft twinkle. When the player (on foot
## or in their boat) comes within `radius`, it's discovered: the story is told,
## reputation is awarded and the journal is updated.

@export var discovery_id: StringName = &""
@export var radius: float = 40.0

var _sparkle: Sprite2D
var _time: float = 0.0
var _busy: bool = false


func _ready() -> void:
	add_to_group(&"discovery_spots")
	_sparkle = Sprite2D.new()
	_sparkle.texture = load("res://assets/sprites/fx/sparkle.png")
	_sparkle.hframes = 4
	_sparkle.z_index = 25
	add_child(_sparkle)
	_sparkle.visible = not is_found()


func is_found() -> bool:
	return ProgressionManager.has_discovery(discovery_id)


func _process(delta: float) -> void:
	if not _sparkle.visible:
		return
	_time += delta
	_sparkle.frame = int(_time * 6.0) % 4
	_sparkle.position = Vector2(sin(_time * 1.3) * 3.0, -10.0 + sin(_time * 2.1) * 2.0)
	_sparkle.modulate.a = 0.55 + 0.45 * sin(_time * 3.0)


func _physics_process(_delta: float) -> void:
	if _busy or is_found() or not GameManager.is_gameplay_input_allowed():
		return
	var region: Region = GameManager.current_region
	if region == null or not region.is_ancestor_of(self):
		return
	var seeker: Node2D = region.player
	if not region.player.is_on_foot():
		seeker = region.get_boat(BoatManager.PLAYER_BOAT)
	if seeker != null and seeker.global_position.distance_to(global_position) <= radius:
		discover()


func discover() -> void:
	var data: DiscoveryData = ContentRegistry.get_discovery(discovery_id)
	if data == null or is_found():
		return
	_busy = true
	ProgressionManager.add_discovery(discovery_id)
	_sparkle.visible = false
	if GameManager.current_region.is_water_at(global_position):
		FX.splash(get_parent(), global_position, true)
	AudioManager.play_sfx(&"catch")
	var lines := PackedStringArray(data.lines)
	lines.append("Discovery! +%d reputation. Written in your journal." % data.reputation)
	await GameManager.request_dialogue(data.title, lines)
	_busy = false
