extends Node2D
## Phase 0 entry scene.
##
## Confirms the project boots with the correct resolution and settings.
## It will be replaced by the boot flow and main menu in Phase 1.

const TEXT_COLOR: Color = Color("f4e9cf")


func _ready() -> void:
	var viewport_size: Vector2 = get_viewport_rect().size

	var label := Label.new()
	label.text = "%s\nv%s  ·  Phase 0 foundation" % [GameManager.GAME_TITLE, GameManager.get_version()]
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.position = Vector2.ZERO
	label.size = viewport_size
	label.add_theme_color_override("font_color", TEXT_COLOR)
	add_child(label)
