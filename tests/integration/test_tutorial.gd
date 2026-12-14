extends "res://tests/integration/test_phase2_fishing.gd"
## The first-time tutorial, followed from a new game to the end, then skipped.
##
##   godot --headless --path . res://tests/integration/tutorial.tscn


func _step() -> StringName:
	return TutorialManager.current_id()


func _close() -> void:
	for i: int in 16:
		if GameManager.is_gameplay_input_allowed():
			return
		await press(&"interact")
		await wait_frames(6)


func run() -> void:
	SaveManager.save_dir = "user://test_saves"
	clear_dir(SaveManager.save_dir)
	SettingsManager.touch_controls = "off"
	SettingsManager.apply()
	await wait_frames(5)
	await start_new_game(0)
	_bind()
	FishingManager.rng.seed = 99
	var tip: PanelContainer = _hud.tip_panel
	var player: Player = _region.player
	check(TutorialManager.is_active() and _step() == &"move", "a new game starts the tutorial")
	await wait_frames(10)
	check(tip.visible and _hud.tip_label.text.contains("WASD"), "the first tip explains walking")
	await screenshot("t_01_first_tip")
	await hold(&"move_down", 70)
	await wait_frames(12)
	check(_step() == &"talk_isko", "walking moves on to meeting Mang Isko")

	var isko: NPC = _region.get_node("Entities/MangIsko")
	player.global_position = isko.global_position + Vector2(-16, 0)
	player.reset_physics_interpolation()
	player.face(Vector2.RIGHT)
	await wait_frames(10)
	await press(&"interact")
	await wait_frames(6)
	await _close()
	await wait_frames(12)
	check(_step() == &"cast", "meeting him moves on to casting")

	await _stand_at_shore(player)
	await _cast(0.8)
	await wait_frames(12)
	check(_step() == &"hook", "casting moves on to hooking")
	if _fishing.state == FishingController.State.WAITING:
		_fishing._timer = 0.3
	await wait_until(func() -> bool: return _fishing.state == FishingController.State.BITE, 10.0)
	await press(&"cast")
	await wait_frames(12)
	check(_step() == &"reel", "hooking moves on to reeling")
	await screenshot("t_02_reel_tip")
	await _auto_reel(40.0)
	await wait_frames(12)
	check(_step() == &"keep", "landing it moves on to keeping")
	var result: CatchResult = _game.get_node("%CatchResult")
	if result.is_open():
		result.keep_button.pressed.emit()
	await wait_frames(12)
	check(_step() == &"quest", "keeping it moves on to Mang Isko's quest")

	var rng := RandomNumberGenerator.new()
	for i: int in 3:
		var fish: FishInstance = FishGenerator.generate(ContentRegistry.get_fish(&"galunggong"), rng, 0.5)
		InventoryManager.bag.add_fish(fish)
		FishingManager.record_catch(fish, true)
	player.global_position = isko.global_position + Vector2(-16, 0)
	player.reset_physics_interpolation()
	player.face(Vector2.RIGHT)
	await wait_frames(10)
	await press(&"interact")
	await wait_frames(6)
	await _close()
	await wait_frames(12)
	check(_step() == &"sell", "finishing the quest moves on to selling")
	EconomyManager.sell_all_fish([InventoryManager.bag])
	await wait_frames(12)
	check(_step() == &"boat", "selling moves on to the boat")
	var mooring: MooringPoint = _region.get_node("Docks/Pantalan/Mooring0")
	player.global_position = mooring.get_landing_position()
	player.reset_physics_interpolation()
	await wait_frames(6)
	_region.get_boat(&"bangka").board(player)
	await wait_frames(12)
	check(_step() == &"journal", "boarding moves on to the journal")
	await press(&"open_journal")
	await wait_frames(12)
	check(not TutorialManager.is_active(), "opening the journal finishes the tutorial")
	(_game.get(&"journal_menu") as JournalMenu).close()
	await wait_frames(4)
	check(not tip.visible, "the tip goes away when it's done")

	# Skipping, and saving the choice.
	await start_new_game(0)
	_bind()
	check(TutorialManager.is_active() and _hud.tip_panel.visible, "another new game shows the tips again")
	(_hud.tip_panel.find_child("SkipTips", true, false) as Button).pressed.emit()
	await wait_frames(3)
	check(not TutorialManager.is_active() and not _hud.tip_panel.visible, "Skip tips hides them")
	check(SaveManager.save_game(0), "save")
	TutorialManager.reset()
	check(await continue_game(0), "load")
	check(not TutorialManager.is_active(), "skipping is remembered")
	TutorialManager.load_save_data({})
	check(not TutorialManager.is_active(), "saves from before the tutorial don't show it")
	clear_dir(SaveManager.save_dir)
