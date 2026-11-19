class_name UISounds
extends RefCounted
## Adds standard focus/press sounds to every BaseButton under a node.


static func wire(root: Node) -> void:
	for node: Node in root.find_children("*", "BaseButton", true, false):
		var button: BaseButton = node as BaseButton
		if button.has_meta(&"ui_sounds_wired"):
			continue
		button.set_meta(&"ui_sounds_wired", true)
		button.focus_entered.connect(_on_focus)
		button.pressed.connect(_on_pressed)


static func _on_focus() -> void:
	AudioManager.play_sfx(&"ui_move")


static func _on_pressed() -> void:
	AudioManager.play_sfx(&"ui_confirm")
