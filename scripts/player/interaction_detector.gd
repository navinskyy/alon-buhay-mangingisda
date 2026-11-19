class_name InteractionDetector
extends Area2D
## Finds the best Interactable in reach of its owner and keeps it "focused".

signal focus_changed(target: Interactable)

## The node passed to Interactable.can_interact()/interact() (usually the player).
var actor: Node = null
var focused: Interactable = null

var _candidates: Array[Interactable] = []


func _ready() -> void:
	collision_layer = 0
	collision_mask = PhysicsLayers.INTERACTABLE
	monitorable = false
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)


func _physics_process(_delta: float) -> void:
	_refresh_focus()


func interact_focused() -> bool:
	if focused != null and is_instance_valid(focused) and focused.can_interact(actor):
		focused.interact(actor)
		return true
	return false


func set_active(active: bool) -> void:
	set_deferred("monitoring", active)
	if not active:
		_candidates.clear()
		_set_focus(null)


func _refresh_focus() -> void:
	var best: Interactable = null
	var best_score: float = INF
	for candidate: Interactable in _candidates:
		if not is_instance_valid(candidate) or not candidate.can_interact(actor):
			continue
		var score: float = global_position.distance_squared_to(candidate.global_position)
		score -= float(candidate.interaction_priority) * 10000.0
		if score < best_score:
			best_score = score
			best = candidate
	_set_focus(best)


func _set_focus(target: Interactable) -> void:
	if target == focused:
		return
	focused = target
	focus_changed.emit(focused)


func _on_area_entered(area: Area2D) -> void:
	var interactable: Interactable = area as Interactable
	if interactable != null and not _candidates.has(interactable):
		_candidates.append(interactable)


func _on_area_exited(area: Area2D) -> void:
	var interactable: Interactable = area as Interactable
	if interactable != null:
		_candidates.erase(interactable)
