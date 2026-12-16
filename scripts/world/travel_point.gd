class_name TravelPoint
extends Node2D
## A buoy marking a sea route to another region. Sail the boat close and press
## the action button to travel. Also the arrival spot for boats coming the other way.

@export var travel_id: StringName = &""
@export var target_region: StringName = &""
@export var target_point: StringName = &""
@export var label: String = ""
@export var min_level: int = 0
## A boat part the player's boat needs for this crossing (e.g. &"boat_motor"), or empty.
@export var required_part: StringName = &""
## A quest that must be started (or done) before this route opens, or empty.
@export var required_quest: StringName = &""
## Who to ask about a route that's still closed.
@export var quest_hint: String = ""
@export var radius: float = 56.0

var _time: float = 0.0
var _sprite: Sprite2D


func _ready() -> void:
	add_to_group(&"travel_points")
	_sprite = Sprite2D.new()
	_sprite.texture = load("res://assets/sprites/props/buoy.png")
	_sprite.hframes = 2
	_sprite.offset = Vector2(0, -10)
	add_child(_sprite)


func _process(delta: float) -> void:
	_time += delta
	_sprite.frame = int(_time * 1.6) % 2


func contains(world_position: Vector2) -> bool:
	return global_position.distance_to(world_position) <= radius


func is_open() -> bool:
	return lock_reason() == ""


## Why the route is closed ("" = open).
func lock_reason() -> String:
	if ProgressionManager.get_level() < min_level:
		return "needs reputation Lv %d" % min_level
	if required_quest != &"" and QuestManager.log.get_state(required_quest) == QuestLog.State.NOT_STARTED:
		return quest_hint if quest_hint != "" else "the way is unknown"
	if required_part != &"" and not BoatManager.has_part(BoatManager.PLAYER_BOAT, required_part):
		return "needs a %s" % ContentRegistry.display_name(required_part).to_lower()
	return ""


func get_prompt() -> String:
	if is_open():
		return "Sail to %s" % label
	return "%s (%s)" % [label, lock_reason()]


## Where an arriving boat appears: a little toward the region's center from the buoy.
func arrival_position(map_size: Vector2) -> Vector2:
	var inward: Vector2 = (map_size / 2.0 - global_position).normalized()
	return global_position + inward * (radius + 24.0)
