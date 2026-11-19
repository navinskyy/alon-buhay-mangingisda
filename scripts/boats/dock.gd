class_name Dock
extends Area2D
## A docking zone. Boats inside it can moor at the nearest MooringPoint child.

@export var dock_id: StringName = &"dock"
@export var display_name: String = "Dock"


func _ready() -> void:
	collision_layer = 0
	collision_mask = PhysicsLayers.BOAT
	monitorable = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func get_moorings() -> Array[MooringPoint]:
	var result: Array[MooringPoint] = []
	for child: Node in get_children():
		if child is MooringPoint:
			result.append(child as MooringPoint)
	return result


func get_nearest_mooring(from_position: Vector2) -> MooringPoint:
	var best: MooringPoint = null
	var best_distance: float = INF
	for mooring: MooringPoint in get_moorings():
		var distance: float = from_position.distance_squared_to(mooring.global_position)
		if distance < best_distance:
			best_distance = distance
			best = mooring
	return best


func _on_body_entered(body: Node2D) -> void:
	if body.has_method(&"set_nearby_dock"):
		body.call(&"set_nearby_dock", self)


func _on_body_exited(body: Node2D) -> void:
	if body.has_method(&"clear_nearby_dock"):
		body.call(&"clear_nearby_dock", self)
