extends RefCounted
## Guards the Phase 0 technical standards so they can't drift silently.

const REQUIRED_ACTIONS: Array[StringName] = [
	&"move_up", &"move_down", &"move_left", &"move_right",
	&"interact", &"cast", &"open_inventory", &"open_map",
	&"open_journal", &"pause",
]


func test_base_resolution_is_640x360() -> String:
	var width: int = ProjectSettings.get_setting("display/window/size/viewport_width")
	var height: int = ProjectSettings.get_setting("display/window/size/viewport_height")
	if width != 640 or height != 360:
		return "expected 640x360, got %dx%d" % [width, height]
	return ""


func test_textures_use_nearest_filtering() -> String:
	var filter: int = ProjectSettings.get_setting(
		"rendering/textures/canvas_textures/default_texture_filter"
	)
	if filter != 0:
		return "default texture filter should be Nearest (0), got %d" % filter
	return ""


func test_stretch_is_pixel_perfect() -> String:
	var mode: String = ProjectSettings.get_setting("display/window/stretch/mode")
	var scale_mode: String = ProjectSettings.get_setting("display/window/stretch/scale_mode")
	if mode != "viewport" or scale_mode != "integer":
		return "expected viewport stretch with integer scaling, got %s/%s" % [mode, scale_mode]
	return ""


func test_input_actions_exist() -> String:
	for action: StringName in REQUIRED_ACTIONS:
		if not InputMap.has_action(action):
			return "missing input action: %s" % action
	return ""


func test_main_scene_exists() -> String:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	if not ResourceLoader.exists(path):
		return "main scene not found at %s" % path
	return ""
