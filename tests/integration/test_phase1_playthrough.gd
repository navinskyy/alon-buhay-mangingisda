extends Node
## End-to-end Phase 1 playthrough with simulated input.
##
## Run headless:
##   godot --headless --path . res://tests/integration/phase1_playthrough.tscn
## Run with a renderer (e.g. under xvfb) to also save screenshots to
## user://test_screens/ at each checkpoint.
##
## Exit code 0 when every check passes.

const SCREEN_DIR: String = "user://test_screens"

var _checks: int = 0
var _failures: int = 0
var _game: Node = null
var _region: Region = null


func _ready() -> void:
	# Detach from get_tree().current_scene so scene changes during the test don't free us.
	get_tree().current_scene = null
	_run.call_deferred()


func _run() -> void:
	SaveManager.save_dir = "user://test_saves"
	_clear_dir(SaveManager.save_dir)
	DirAccess.make_dir_recursive_absolute(SCREEN_DIR)
	SettingsManager.touch_controls = "off"
	SettingsManager.apply()
	await _wait_frames(5)

	# --- Main menu -----------------------------------------------------------
	SceneManager.change_scene(GameManager.MAIN_MENU_SCENE)
	await _wait_until(_menu_ready, 5.0)
	_check(get_tree().current_scene.name == "MainMenu", "main menu loads")
	await _wait_frames(20)
	await _screenshot("01_main_menu")

	# --- New game --------------------------------------------------------------
	GameManager.start_new_game(0)
	await _wait_until(_first_region_ready, 6.0)
	_game = get_tree().current_scene
	_region = GameManager.current_region
	_check(_region != null and _region.region_id == &"barangay_baybay", "new game loads Barangay Baybay")
	_check(EconomyManager.get_money() == 100, "player starts with ₱100")
	var hud: HUD = _game.get_node("%HUD")
	_check(hud.money_label.text == "₱100", "HUD shows ₱100 (got %s)" % hud.money_label.text)
	var player: Player = _region.player
	var spawn: Vector2 = _region.player_spawn.global_position
	_check(player.global_position.distance_to(spawn) < 1.0, "player starts at spawn")
	await _wait_frames(30)
	await _screenshot("02_village_start")

	# --- Walking -------------------------------------------------------------
	var start: Vector2 = player.global_position
	await _hold(&"move_right", 40)
	var walked: float = player.global_position.x - start.x
	_check(walked > 20.0, "player walks right (%.1f px)" % walked)
	_check(player.sprite.animation == &"idle_right", "player faces right after walking")

	# Buildings block movement: walk up into the home from below.
	player.global_position = spawn + Vector2(13, 0)
	await _wait_frames(2)
	await _hold(&"move_up", 60)
	_check(player.global_position.y > spawn.y - 22.0, "home blocks walking through (y=%.1f)" % player.global_position.y)

	# Water blocks walking: from the beach, walk south into the sea.
	player.global_position = Vector2(20 * 16 + 8, 25 * 16 + 8)
	await _wait_frames(2)
	await _hold(&"move_down", 120)
	# The collision box ends at the feet, so the feet may touch the water's edge.
	_check(not _is_water_at(player.global_position + Vector2(0, -1)), "player cannot walk into the sea")
	_check(player.global_position.y > 25 * 16 + 8, "player walked down the beach first")

	# --- Talking to an NPC ----------------------------------------------------
	var isko: NPC = _region.get_node("Entities/MangIsko")
	player.global_position = isko.global_position + Vector2(-14, 0)
	player.face(Vector2.RIGHT)
	await _wait_frames(6)
	_check(_region.current_prompt() == "Talk to Mang Isko", "prompt: '%s'" % _region.current_prompt())
	_check(hud.prompt_panel.visible and hud.prompt_label.text == "Talk to Mang Isko", "HUD shows the talk prompt")
	await _press(&"interact")
	await _wait_frames(4)
	var dialogue: DialogueBox = _game.get_node("%DialogueBox")
	_check(dialogue.is_open(), "dialogue opens")
	_check(not GameManager.is_gameplay_input_allowed(), "gameplay input blocked during dialogue")
	await _wait_frames(40)
	await _screenshot("03_dialogue")
	var guard: int = 0
	while dialogue.is_open() and guard < 30:
		await _press(&"interact")
		await _wait_frames(3)
		guard += 1
	_check(not dialogue.is_open(), "dialogue closes after all lines")
	_check(GameManager.is_gameplay_input_allowed(), "gameplay input restored")

	# --- Boarding the bangka ---------------------------------------------------
	var boat: Boat = _region.get_boat(&"bangka")
	var mooring: MooringPoint = _region.get_node("Docks/Pantalan/Mooring0")
	player.global_position = mooring.get_landing_position()
	player.face(Vector2.RIGHT)
	await _wait_frames(6)
	_check(_region.current_prompt() == "Board bangka", "prompt near boat: '%s'" % _region.current_prompt())
	await _screenshot("04_dock")
	await _press(&"interact")
	await _wait_frames(4)
	_check(boat.is_piloted(), "player boards the bangka")
	_check(not player.visible and not player.is_on_foot(), "player hidden while aboard")
	_check(_region.camera.target == boat, "camera follows the boat")
	_check(_region.current_prompt() == "Dock at the pantalan",
			"dock prompt while at the dock: '%s'" % _region.current_prompt())

	# --- Rowing ------------------------------------------------------------------
	var boat_start: Vector2 = boat.global_position
	await _hold(&"move_down", 220)
	var rowed: float = boat.global_position.y - boat_start.y
	_check(rowed > 60.0, "boat rows south (%.1f px)" % rowed)
	_check(boat.heading == &"south", "boat heading south")
	_check(_region.current_prompt() == "", "no dock prompt out at sea")
	await _hold(&"move_right", 60)
	await _wait_frames(10)
	await _screenshot("05_rowing")

	# Shore blocks the boat: row north toward the beach east of the dock.
	await _hold(&"move_up", 400)
	_check(_is_water_at(boat.global_position), "boat stays on water at the shore")

	# --- Docking -------------------------------------------------------------------
	boat.global_position = mooring.global_position + Vector2(24, 40)
	boat.velocity = Vector2.ZERO
	await _wait_frames(6)
	_check(boat.can_dock(), "boat can dock inside the dock zone")
	await _press(&"interact")
	await _wait_until(func() -> bool: return player.is_on_foot(), 2.0)
	_check(player.is_on_foot() and player.visible, "player disembarks")
	_check(player.global_position.distance_to(mooring.get_landing_position()) < 1.0, "player lands on the dock")
	_check(boat.global_position.distance_to(mooring.global_position) < 1.0, "boat moors at the mooring point")
	_check(not boat.is_piloted() and boat.board_interactable.enabled, "boat can be boarded again")
	_check(_region.camera.target == player, "camera follows the player again")

	# --- Saving and loading -------------------------------------------------------
	var saved_position: Vector2 = player.global_position
	_check(SaveManager.save_game(0), "manual save succeeds")
	_check(FileAccess.file_exists(SaveManager.slot_path(0)), "save file written")
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SaveManager.slot_path(0)))
	_check(int(raw.get("save_format_version", 0)) == SaveData.FORMAT_VERSION, "save is versioned")
	_check(SaveManager.save_game(0, true), "second save succeeds")
	_check(FileAccess.file_exists(SaveManager.slot_path(0) + ".bak"), "previous save kept as .bak")
	EconomyManager.earn(50)
	player.global_position += Vector2(30, 0)
	_check(GameManager.continue_game(0), "continue loads the slot")
	await _wait_until(_new_region_ready, 6.0)
	_region = GameManager.current_region
	_game = get_tree().current_scene
	_check(EconomyManager.get_money() == 100, "money restored from save (%d)" % EconomyManager.get_money())
	_check(_region.player.global_position.distance_to(saved_position) < 1.0, "player position restored")

	# --- Saving while aboard restores the boat state -----------------------------
	var boat2: Boat = _region.get_boat(&"bangka")
	boat2.board(_region.player)
	await _wait_frames(2)
	boat2.global_position += Vector2(0, 50)
	SaveManager.save_game(1)
	GameManager.continue_game(1)
	await _wait_until(_new_region_ready, 6.0)
	_region = GameManager.current_region
	_game = get_tree().current_scene
	_check(_region.get_boat(&"bangka").is_piloted(), "loading a save made at sea puts the player back aboard")

	# --- Pause menu ----------------------------------------------------------------------
	await _press(&"pause")
	await _wait_frames(3)
	var pause_menu: PauseMenu = _game.get_node("%PauseMenu")
	_check(get_tree().paused and pause_menu.visible, "pause opens the pause menu")
	await _screenshot("06_pause")
	await _press(&"pause")
	await _wait_frames(3)
	_check(not get_tree().paused and not pause_menu.visible, "pause again resumes")

	# --- Touch controls ------------------------------------------------------------------
	SettingsManager.touch_controls = "on"
	SettingsManager.apply()
	await _wait_frames(3)
	var touch: TouchControls = _game.get_node("%TouchControls")
	_check(touch.visible, "touch controls visible when enabled")
	var joystick_rect: Rect2 = touch.joystick.get_global_rect()
	var center: Vector2 = joystick_rect.position + Vector2(50, joystick_rect.size.y - 50)
	var boat3: Boat = _region.get_boat(&"bangka")
	var before: Vector2 = boat3.global_position
	_touch(0, center, true)
	await _wait_frames(1)
	_drag(0, center + Vector2(30, 0))
	await _wait_frames(60)
	_check(Input.get_action_strength(&"move_right") > 0.9, "joystick drives move_right")
	_check(boat3.global_position.x > before.x + 10.0, "joystick moves the boat")
	await _screenshot("07_touch_controls")
	_touch(0, center + Vector2(30, 0), false)
	await _wait_frames(2)
	_check(Input.get_action_strength(&"move_right") == 0.0, "joystick release stops input")
	SettingsManager.touch_controls = "off"
	SettingsManager.apply()

	# --- Back to title ---------------------------------------------------------------------
	GameManager.return_to_title()
	await _wait_until(_menu_ready, 6.0)
	_check(get_tree().current_scene.name == "MainMenu", "returns to the main menu")
	_check(SaveManager.has_any_save() and SaveManager.most_recent_slot() >= 0, "menu sees saved games")
	var menu: Control = get_tree().current_scene
	_check((menu.get_node("%ContinueButton") as Button).visible, "Continue button shown when saves exist")
	await _wait_frames(20)
	await _screenshot("08_menu_continue")
	(menu.get_node("%SettingsButton") as Button).pressed.emit()
	await _wait_frames(5)
	_check((menu.get_node("%SettingsMenu") as Control).visible, "settings menu opens from the title screen")
	await _screenshot("09_settings")

	_clear_dir(SaveManager.save_dir)
	print("\n%d/%d integration checks passed" % [_checks - _failures, _checks])
	get_tree().quit(1 if _failures > 0 else 0)


# --- Helpers -------------------------------------------------------------------------------

func _first_region_ready() -> bool:
	return GameManager.current_region != null and not SceneManager.is_busy()


func _new_region_ready() -> bool:
	return GameManager.current_region != null and GameManager.current_region != _region \
			and not SceneManager.is_busy()


func _menu_ready() -> bool:
	return get_tree().current_scene != null and get_tree().current_scene.name == "MainMenu" and not SceneManager.is_busy()


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if condition:
		print("PASS  ", label)
	else:
		_failures += 1
		printerr("FAIL  ", label)


func _wait_frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _wait_until(condition: Callable, timeout: float) -> void:
	var elapsed: float = 0.0
	while not condition.call() and elapsed < timeout:
		await get_tree().process_frame
		elapsed += 1.0 / 60.0


func _hold(action: StringName, frames: int) -> void:
	Input.action_press(action)
	await _wait_frames(frames)
	Input.action_release(action)
	await _wait_frames(2)


func _press(action: StringName) -> void:
	var down := InputEventAction.new()
	down.action = action
	down.pressed = true
	Input.parse_input_event(down)
	await get_tree().process_frame
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event(up)
	await get_tree().process_frame


func _touch(index: int, position: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = position
	event.pressed = pressed
	get_tree().root.push_input(event, true)


func _drag(index: int, position: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = position
	get_tree().root.push_input(event, true)


func _is_water_at(world_position: Vector2) -> bool:
	var ground: TileMapLayer = _region.get_node("Ground")
	var coords: Vector2i = ground.local_to_map(ground.to_local(world_position))
	var atlas: Vector2i = ground.get_cell_atlas_coords(coords)
	return atlas.y == 1


func _screenshot(screen_name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image: Image = get_tree().root.get_texture().get_image()
	image.save_png(SCREEN_DIR.path_join(screen_name + ".png"))


func _clear_dir(path: String) -> void:
	var dir: DirAccess = DirAccess.open(path)
	if dir == null:
		return
	for file_name: String in dir.get_files():
		dir.remove(file_name)
