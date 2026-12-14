extends RefCounted
## Smooth animation: frame counts, interpolation and effects.


func test_walk_and_idle_cycles_have_8_frames() -> String:
	var paths: Array[String] = ["res://assets/animations/player_frames.tres",
		"res://assets/animations/npcs/mang_isko_frames.tres"]
	for path: String in paths:
		var frames: SpriteFrames = load(path)
		for dir: String in ["down", "up", "left", "right"]:
			var walk: int = frames.get_frame_count(StringName("walk_" + dir))
			var idle: int = frames.get_frame_count(StringName("idle_" + dir))
			if walk != 8 or idle != 8:
				return "%s %s: walk %d, idle %d" % [path, dir, walk, idle]
	return ""


func test_physics_interpolation_is_on() -> String:
	return "" if ProjectSettings.get_setting("physics/common/physics_interpolation", false) else "interpolation off"


func test_camera_blends_between_physics_steps() -> String:
	var target := Node2D.new()
	var camera := FollowCamera.new()
	camera.target = target
	camera.look_ahead = 0.0
	Engine.get_main_loop().root.add_child(target)
	Engine.get_main_loop().root.add_child(camera)
	camera.snap_to_target()
	target.global_position = Vector2(16, 0)
	camera._physics_process(1.0 / 60.0)
	var stepped: Vector2 = camera._current
	var previous: Vector2 = camera._previous
	camera.free()
	target.free()
	return "" if stepped == Vector2(16, 0) and previous == Vector2.ZERO else "samples %s -> %s" % [previous, stepped]


func test_effects_free_themselves() -> String:
	var parent := Node2D.new()
	Engine.get_main_loop().root.add_child(parent)
	FX.splash(parent, Vector2.ZERO, true)
	FX.dust(parent, Vector2.ZERO, "sand")
	var count: int = parent.get_child_count()
	for child: Node in parent.get_children():
		if child is CPUParticles2D and not (child as CPUParticles2D).one_shot:
			parent.free()
			return "a particle burst isn't one-shot"
	parent.free()
	return "" if count >= 3 else "only %d effect nodes" % count
