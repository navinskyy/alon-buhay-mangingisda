class_name MooringPoint
extends Marker2D
## Where a boat ties up at a dock, and where the player steps off.

## Heading the boat faces while moored ("north", "east", "south", "west").
@export var heading: StringName = &"south"
## Where the player stands after disembarking, relative to this marker.
@export var landing_offset: Vector2 = Vector2.ZERO
## Direction the player faces after disembarking.
@export var landing_facing: Vector2 = Vector2.UP


func get_landing_position() -> Vector2:
	return global_position + landing_offset
