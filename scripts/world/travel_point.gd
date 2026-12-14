class_name TravelPoint
extends Node2D
## A buoy marking a sea route to another region. Sail the boat close and press
## the action button to travel. Also the arrival spot for boats coming the other way.

@export var travel_id: StringName = &""
@export var target_region: StringName = &""
@export var target_point: StringName = &""
@export var label: String = ""
@export var min_level: int = 0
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
	return ProgressionManager.get_level() >= min_level


func get_prompt() -> String:
	if is_open():
		return "Sail to %s" % label
	return "%s (needs reputation Lv %d)" % [label, min_level]


## Where an arriving boat appears: a little toward the region's center from the buoy.
func arrival_position(map_size: Vector2) -> Vector2:
	var inward: Vector2 = (map_size / 2.0 - global_position).normalized()
	return global_position + inward * (radius + 24.0)
