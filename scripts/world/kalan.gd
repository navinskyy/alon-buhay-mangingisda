class_name Kalan
extends InfoPoint
## The clay stove beside your house. Using it opens the cooking screen.


func _on_interact(_actor: Node) -> void:
	GameManager.request_cooking()
