class_name IntegrationTest
extends Node
## Base class for scene-based playthrough tests: checks, waiting, simulated
## input and screenshots. Subclasses implement run() and are started from a
## one-node .tscn so autoloads compile normally.

const SCREEN_DIR: String = "user://test_screens"

var _checks: int = 0
var _failures: int = 0


func _ready() -> void:
	# Detach from current_scene so scene changes during the test don't free us.
	get_tree().current_scene = null
	DirAccess.make_dir_recursive_absolute(SCREEN_DIR)
	_start.call_deferred()


func _start() -> void:
	await run()
	print("\n%d/%d integration checks passed" % [_checks - _failures, _checks])
	get_tree().quit(1 if _failures > 0 else 0)


## Override in subclasses.
func run() -> void:
	pass


func check(condition: bool, label: String) -> void:
	_checks += 1
	if condition:
		print("PASS  ", label)
	else:
		_failures += 1
		printerr("FAIL  ", label)


func wait_frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func wait_until(condition: Callable, timeout: float) -> bool:
	var elapsed: float = 0.0
	while not condition.call() and elapsed < timeout:
		await get_tree().process_frame
		elapsed += get_process_delta_time()
	return condition.call()


func hold(action: StringName, frames: int) -> void:
	Input.action_press(action)
	await wait_frames(frames)
	Input.action_release(action)
	await wait_frames(2)


func press(action: StringName) -> void:
	send_action(action, true)
	await get_tree().process_frame
	send_action(action, false)
	await get_tree().process_frame


func send_action(action: StringName, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)


func touch(index: int, position: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = position
	event.pressed = pressed
	get_tree().root.push_input(event, true)


func drag(index: int, position: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = position
	get_tree().root.push_input(event, true)


func start_new_game(slot: int) -> void:
	GameManager.start_new_game(slot)
	await wait_until(func() -> bool: return GameManager.current_region != null and not SceneManager.is_busy(), 6.0)


func continue_game(slot: int) -> bool:
	var previous_id: int = GameManager.current_region.get_instance_id() if GameManager.current_region else 0
	if not GameManager.continue_game(slot):
		return false
	return await wait_until(_region_replaced.bind(previous_id), 6.0)


func _region_replaced(previous_id: int) -> bool:
	var current: Region = GameManager.current_region
	return current != null and is_instance_valid(current) and current.get_instance_id() != previous_id \
			and not SceneManager.is_busy()


func screenshot(screen_name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png(SCREEN_DIR.path_join(screen_name + ".png"))


func clear_dir(path: String) -> void:
	var dir: DirAccess = DirAccess.open(path)
	if dir == null:
		return
	for file_name: String in dir.get_files():
		dir.remove(file_name)
