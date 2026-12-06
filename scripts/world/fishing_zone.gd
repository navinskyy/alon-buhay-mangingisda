class_name FishingZone
extends Node2D
## A named fishing area that overrides the habitat of the water tiles inside it
## (e.g. the reef around the islet). Circular; no physics needed.

@export var zone_id: StringName = &"zone"
@export var display_name: String = "Fishing spot"
## &"coastal", &"reef", &"deep_sea", &"freshwater", &"mangrove"
@export var habitat: StringName = &"reef"
@export var radius: float = 64.0
## When zones overlap, the higher priority wins.
@export var priority: int = 0


func _ready() -> void:
	add_to_group(&"fishing_zones")


func contains(world_position: Vector2) -> bool:
	return global_position.distance_to(world_position) <= radius
