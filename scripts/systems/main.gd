extends Node
## Boot entry scene. Global managers are ready by now (autoloads), so this
## simply hands off to the main menu. Later it can show studio splash screens.


func _ready() -> void:
	SceneManager.change_scene.call_deferred(GameManager.MAIN_MENU_SCENE)
