extends IntegrationTest
## End-to-end Phase 1 playthrough with simulated input.
##
## Run headless:
##   godot --headless --path . res://tests/integration/phase1_playthrough.tscn
## Run with a renderer (e.g. under xvfb) to also save screenshots to
## user://test_screens/ at each checkpoint.
##
## Exit code 0 when every check passes.

var _game: Node = null
var _region: Region = null


func run() -> void:
	SaveManager.save_dir = "user://test_saves"
	clear_dir(SaveManager.save_dir)
	SettingsManager.touch_controls = "off"
	SettingsManager.apply()
	await wait_frames(5)

	# --- Main menu -----------------------------------------------------------
	SceneManager.change_scene(GameManager.MAIN_MENU_SCENE)
	await wait_until(_menu_ready, 5.0)
	check(get_tree().current_scene.name == "MainMenu", "main menu loads")
	await wait_frames(20)
	await screenshot("01_main_menu")

	# --- New game --------------------------------------------------------------
	GameManager.start_new_game(0)
	await wait_until(_first_region_ready, 6.0)
	_game = get_tree().current_scene
	_region = GameManager.current_region
	check(_region != null and _region.region_id == &"barangay_baybay", "new game loads Barangay Baybay")
	check(EconomyManager.get_money() == 100, "player starts with ₱100")
	var hud: HUD = _game.get_node("%HUD")
	check(hud.money_label.text == "₱100", "HUD shows ₱100 (got %s)" % hud.money_label.text)
	var player: Player = _region.player
	var spawn: Vector2 = _region.player_spawn.global_position
	check(player.global_position.distance_to(spawn) < 1.0, "player starts at spawn")
	await wait_frames(30)
	await screenshot("02_village_start")

	# --- Walking -------------------------------------------------------------
	var start: Vector2 = player.global_position
	await hold(&"move_right", 40)
	var walked: float = player.global_position.x - start.x
	check(walked > 20.0, "player walks right (%.1f px)" % walked)
	check(player.sprite.animation == &"idle_right", "player faces right after walking")

	# Buildings block movement: walk up into the home from below.
	player.global_position = spawn + Vector2(13, 0)
	await wait_frames(2)
	await hold(&"move_up", 60)
	check(player.global_position.y > spawn.y - 22.0, "home blocks walking through (y=%.1f)" % player.global_position.y)

	# Water blocks walking: from the beach, walk south into the sea.
	player.global_position = Vector2(20 * 16 + 8, 25 * 16 + 8)
	await wait_frames(2)
	await hold(&"move_down", 120)
	# The collision box ends at the feet, so the feet may touch the water's edge.
	check(not _is_water_at(player.global_position + Vector2(0, -1)), "player cannot walk into the sea")
	check(player.global_position.y > 25 * 16 + 8, "player walked down the beach first")

	# --- Talking to an NPC ----------------------------------------------------
	var isko: NPC = _region.get_node("Entities/MangIsko")
	player.global_position = isko.global_position + Vector2(-14, 0)
	player.face(Vector2.RIGHT)
	await wait_frames(6)
	check(_region.current_prompt() == "Talk to Mang Isko", "prompt: '%s'" % _region.current_prompt())
	check(hud.prompt_panel.visible and hud.prompt_label.text == "Talk to Mang Isko", "HUD shows the talk prompt")
	await press(&"interact")
	await wait_frames(4)
	var dialogue: DialogueBox = _game.get_node("%DialogueBox")
	check(dialogue.is_open(), "dialogue opens")
	check(not GameManager.is_gameplay_input_allowed(), "gameplay input blocked during dialogue")
	await wait_frames(40)
	await screenshot("03_dialogue")
	var guard: int = 0
	while dialogue.is_open() and guard < 30:
		await press(&"interact")
		await wait_frames(3)
		guard += 1
	check(not dialogue.is_open(), "dialogue closes after all lines")
	check(GameManager.is_gameplay_input_allowed(), "gameplay input restored")

	# --- Boarding the bangka ---------------------------------------------------
	var boat: Boat = _region.get_boat(&"bangka")
	var mooring: MooringPoint = _region.get_node("Docks/Pantalan/Mooring0")
	player.global_position = mooring.get_landing_position()
	player.face(Vector2.RIGHT)
	await wait_frames(6)
	check(_region.current_prompt() == "Board bangka", "prompt near boat: '%s'" % _region.current_prompt())
	await screenshot("04_dock")
	await press(&"interact")
	await wait_frames(4)
	check(boat.is_piloted(), "player boards the bangka")
	check(not player.visible and not player.is_on_foot(), "player hidden while aboard")
	check(_region.camera.target == boat, "camera follows the boat")
	check(_region.current_prompt() == "Dock at the pantalan",
			"dock prompt while at the dock: '%s'" % _region.current_prompt())

	# --- Rowing ------------------------------------------------------------------
	var boat_start: Vector2 = boat.global_position
	await hold(&"move_down", 220)
	var rowed: float = boat.global_position.y - boat_start.y
	check(rowed > 60.0, "boat rows south (%.1f px)" % rowed)
	check(boat.heading == &"south", "boat heading south")
	check(_region.current_prompt() == "", "no dock prompt out at sea")
	await hold(&"move_right", 60)
	await wait_frames(10)
	await screenshot("05_rowing")

	# Shore blocks the boat: row north toward the beach east of the dock.
	await hold(&"move_up", 400)
	check(_is_water_at(boat.global_position), "boat stays on water at the shore")

	# --- Docking -------------------------------------------------------------------
	boat.global_position = mooring.global_position + Vector2(24, 40)
	boat.velocity = Vector2.ZERO
	await wait_frames(6)
	check(boat.can_dock(), "boat can dock inside the dock zone")
	await press(&"interact")
	await wait_until(func() -> bool: return player.is_on_foot(), 2.0)
	check(player.is_on_foot() and player.visible, "player disembarks")
	check(player.global_position.distance_to(mooring.get_landing_position()) < 1.0, "player lands on the dock")
	check(boat.global_position.distance_to(mooring.global_position) < 1.0, "boat moors at the mooring point")
	check(not boat.is_piloted() and boat.board_interactable.enabled, "boat can be boarded again")
	check(_region.camera.target == player, "camera follows the player again")

	# --- Saving and loading -------------------------------------------------------
	var saved_position: Vector2 = player.global_position
	check(SaveManager.save_game(0), "manual save succeeds")
	check(FileAccess.file_exists(SaveManager.slot_path(0)), "save file written")
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SaveManager.slot_path(0)))
	check(int(raw.get("save_format_version", 0)) == SaveData.FORMAT_VERSION, "save is versioned")
	check(SaveManager.save_game(0, true), "second save succeeds")
	check(FileAccess.file_exists(SaveManager.slot_path(0) + ".bak"), "previous save kept as .bak")
	EconomyManager.earn(50)
	player.global_position += Vector2(30, 0)
	check(GameManager.continue_game(0), "continue loads the slot")
	await wait_until(_new_region_ready, 6.0)
	_region = GameManager.current_region
	_game = get_tree().current_scene
	check(EconomyManager.get_money() == 100, "money restored from save (%d)" % EconomyManager.get_money())
	check(_region.player.global_position.distance_to(saved_position) < 1.0, "player position restored")

	# --- Saving while aboard restores the boat state -----------------------------
	var boat2: Boat = _region.get_boat(&"bangka")
	boat2.board(_region.player)
	await wait_frames(2)
	boat2.global_position += Vector2(0, 50)
	SaveManager.save_game(1)
	GameManager.continue_game(1)
	await wait_until(_new_region_ready, 6.0)
	_region = GameManager.current_region
	_game = get_tree().current_scene
	check(_region.get_boat(&"bangka").is_piloted(), "loading a save made at sea puts the player back aboard")

	# --- Pause menu ----------------------------------------------------------------------
	await press(&"pause")
	await wait_frames(3)
	var pause_menu: PauseMenu = _game.get_node("%PauseMenu")
	check(get_tree().paused and pause_menu.visible, "pause opens the pause menu")
	await screenshot("06_pause")
	await press(&"pause")
	await wait_frames(3)
	check(not get_tree().paused and not pause_menu.visible, "pause again resumes")

	# --- Touch controls ------------------------------------------------------------------
	SettingsManager.touch_controls = "on"
	SettingsManager.apply()
	await wait_frames(3)
	var touch: TouchControls = _game.get_node("%TouchControls")
	check(touch.visible, "touch controls visible when enabled")
	var joystick_rect: Rect2 = touch.joystick.get_global_rect()
	var center: Vector2 = joystick_rect.position + Vector2(50, joystick_rect.size.y - 50)
	var boat3: Boat = _region.get_boat(&"bangka")
	var before: Vector2 = boat3.global_position
	touch(0, center, true)
	await wait_frames(1)
	drag(0, center + Vector2(30, 0))
	await wait_frames(60)
	check(Input.get_action_strength(&"move_right") > 0.9, "joystick drives move_right")
	check(boat3.global_position.x > before.x + 10.0, "joystick moves the boat")
	await screenshot("07_touch_controls")
	touch(0, center + Vector2(30, 0), false)
	await wait_frames(2)
	check(Input.get_action_strength(&"move_right") == 0.0, "joystick release stops input")
	SettingsManager.touch_controls = "off"
	SettingsManager.apply()

	# --- Back to title ---------------------------------------------------------------------
	GameManager.return_to_title()
	await wait_until(_menu_ready, 6.0)
	check(get_tree().current_scene.name == "MainMenu", "returns to the main menu")
	check(SaveManager.has_any_save() and SaveManager.most_recent_slot() >= 0, "menu sees saved games")
	var menu: Control = get_tree().current_scene
	check((menu.get_node("%ContinueButton") as Button).visible, "Continue button shown when saves exist")
	await wait_frames(20)
	await screenshot("08_menu_continue")
	(menu.get_node("%SettingsButton") as Button).pressed.emit()
	await wait_frames(5)
	check((menu.get_node("%SettingsMenu") as Control).visible, "settings menu opens from the title screen")
	await screenshot("09_settings")

	clear_dir(SaveManager.save_dir)


# --- Helpers -------------------------------------------------------------------------------

func _first_region_ready() -> bool:
	return GameManager.current_region != null and not SceneManager.is_busy()


func _new_region_ready() -> bool:
	return GameManager.current_region != null and GameManager.current_region != _region \
			and not SceneManager.is_busy()


func _menu_ready() -> bool:
	return get_tree().current_scene != null and get_tree().current_scene.name == "MainMenu" and not SceneManager.is_busy()


func _is_water_at(world_position: Vector2) -> bool:
	var ground: TileMapLayer = _region.get_node("Ground")
	var coords: Vector2i = ground.local_to_map(ground.to_local(world_position))
	var atlas: Vector2i = ground.get_cell_atlas_coords(coords)
	return atlas.y == 1
