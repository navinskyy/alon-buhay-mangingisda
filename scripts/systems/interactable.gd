class_name Interactable
extends Area2D
## Something the player can use: press "interact" (E) or the touch action button.
##
## Add as a child with a CollisionShape2D that marks its reach, then either
## connect to `interacted` or extend this class and override `_on_interact()`.

signal interacted(actor: Node)

## Text shown in the HUD prompt, e.g. "Talk to Mang Isko".
@export var prompt: String = "Interact"
@export var enabled: bool = true
## When several interactables are in reach, the higher priority wins.
@export var interaction_priority: int = 0


func _ready() -> void:
	collision_layer = PhysicsLayers.INTERACTABLE
	collision_mask = 0
	monitoring = false
	monitorable = true


func can_interact(_actor: Node) -> bool:
	return enabled


func get_prompt(_actor: Node) -> String:
	return prompt


func interact(actor: Node) -> void:
	if not can_interact(actor):
		return
	_on_interact(actor)
	interacted.emit(actor)


## Override in subclasses for built-in behavior.
func _on_interact(_actor: Node) -> void:
	pass
