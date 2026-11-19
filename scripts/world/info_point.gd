class_name InfoPoint
extends Interactable
## Shows a few lines of text when used (signs, doors, landmarks).

@export var speaker: String = ""
@export var lines: PackedStringArray = PackedStringArray()


func _on_interact(_actor: Node) -> void:
	GameManager.request_dialogue(speaker, lines)
