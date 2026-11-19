extends RefCounted
## Direction helpers, boat physics step and joystick math.


func test_to_cardinal() -> String:
	var cases: Array = [
		[Vector2(1, 0.2), Vector2.RIGHT], [Vector2(-0.9, 0.3), Vector2.LEFT],
		[Vector2(0.1, -1), Vector2.UP], [Vector2(0.5, 0.5), Vector2.DOWN], [Vector2.ZERO, Vector2.ZERO]]
	for case: Array in cases:
		var result: Vector2 = Direction.to_cardinal(case[0])
		if result != case[1]:
			return "%s -> %s, expected %s" % [case[0], result, case[1]]
	return ""


func test_facing_and_heading_names() -> String:
	if Direction.facing_name(Vector2.LEFT) != &"left" or Direction.facing_name(Vector2.UP) != &"up":
		return "facing names wrong"
	if Direction.heading_name(Vector2.RIGHT) != &"east" or Direction.heading_name(Vector2.UP) != &"north":
		return "heading names wrong"
	if Direction.facing_vector(&"right") != Vector2.RIGHT or Direction.facing_vector(&"nonsense") != Vector2.DOWN:
		return "facing_vector wrong"
	return ""


func test_boat_accelerates_toward_input() -> String:
	var v: Vector2 = Boat.step_velocity(Vector2.ZERO, Vector2.RIGHT, 80.0, 58.0, 1.4, 0.1)
	return "" if v.x > 0.0 and is_zero_approx(v.y) else "got %s" % v


func test_boat_respects_top_speed() -> String:
	var v: Vector2 = Vector2.ZERO
	for i: int in 600:
		v = Boat.step_velocity(v, Vector2(1, 1).normalized(), 80.0, 58.0, 1.4, 1.0 / 60.0)
	return "" if v.length() <= 58.0 + 0.001 else "speed %f exceeds max" % v.length()


func test_boat_drifts_to_a_stop() -> String:
	var v: Vector2 = Vector2(50, 0)
	for i: int in 600:
		v = Boat.step_velocity(v, Vector2.ZERO, 80.0, 58.0, 1.4, 1.0 / 60.0)
	return "" if v.length() < 0.5 else "still moving at %f" % v.length()


func test_joystick_deadzone() -> String:
	var v: Vector2 = TouchJoystick.compute_output(Vector2(2, 0), 20.0, 0.2)
	return "" if v == Vector2.ZERO else "got %s" % v


func test_joystick_full_tilt() -> String:
	var v: Vector2 = TouchJoystick.compute_output(Vector2(0, -50), 20.0, 0.2)
	return "" if v.is_equal_approx(Vector2(0, -1)) else "got %s" % v


func test_joystick_partial_tilt_is_rescaled() -> String:
	var v: Vector2 = TouchJoystick.compute_output(Vector2(12, 0), 20.0, 0.2)
	return "" if is_equal_approx(v.x, 0.5) and is_zero_approx(v.y) else "got %s" % v


func test_touch_label_shortening() -> String:
	if TouchControls.short_label("Talk to Mang Isko") != "Talk" or TouchControls.short_label("") != "":
		return "unexpected short labels"
	return ""
