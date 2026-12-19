extends IntegrationTest
## End-to-end Phase 2 fishing playthrough with simulated input.
##
##   godot --headless --path . res://tests/integration/phase2_fishing.tscn
##
## A simple "auto-angler" plays the reeling minigame by holding the cast
## action whenever the fish is above the catch zone.

var _game: Node
var _region: Region
var _fishing: FishingController
var _hud: HUD


func run() -> void:
	SaveManager.save_dir = "user://test_saves"
	clear_dir(SaveManager.save_dir)
	SettingsManager.touch_controls = "off"
	SettingsManager.apply()
	await wait_frames(5)
	await start_new_game(0)
	_bind()
	FishingManager.rng.seed = 20261206

	# --- Starting kit ----------------------------------------------------------
	check(InventoryManager.bag.count_item(&"bait_tinapay") == 10, "start with 10 tinapay")
	check(InventoryManager.bag.count_item(&"bait_bulate") == 10 and InventoryManager.bag.count_item(&"bait_hipon") == 3,
			"start with worms and shrimp")
	check(InventoryManager.get_rod() != null and InventoryManager.get_rod().id == &"rod_kawayan", "bamboo rod equipped")
	check(InventoryManager.get_bait().id == &"bait_tinapay", "tinapay equipped as bait")
	check(_hud.bait_label.text == "x10", "HUD shows bait count (%s)" % _hud.bait_label.text)
	check(_hud.time_label.text.begins_with("Day 1  ·  6:"), "HUD shows the clock (%s)" % _hud.time_label.text)

	# --- Facing land: no cast ---------------------------------------------------
	var player: Player = _region.player
	player.global_position = _region.player_spawn.global_position
	player.face(Vector2.UP)
	await wait_frames(4)
	await press(&"cast")
	await wait_frames(2)
	check(_fishing.state == FishingController.State.IDLE, "can't cast when not facing water")

	# --- Beach: keep a catch ------------------------------------------------------
	await _stand_at_shore(player)
	check(_hud.fishing_hint.text.contains("Hold to cast"), "fishing hint near the water: '%s'" % _hud.fishing_hint.text)
	await screenshot("p2_01_shore_hint")
	# Reel in before any bite: no bait used.
	await _cast(0.5)
	check(_fishing.state == FishingController.State.WAITING, "cast lands and waits for a bite")
	check(_region.is_water_at(_fishing._landing), "bobber lands on water")
	check(_fishing._spot.get("habitat") == &"coastal", "beach casts reach the coastal shallows")
	await screenshot("p2_02_waiting")
	await press(&"cast")
	await wait_frames(2)
	check(_fishing.state == FishingController.State.IDLE, "pressing again reels in early")
	check(InventoryManager.bag.count_item(&"bait_tinapay") == 10, "reeling in early keeps the bait")

	await _cast(0.8)
	check(await wait_until(func() -> bool: return _fishing.state == FishingController.State.BITE, 15.0), "a fish bites")
	check(InventoryManager.bag.count_item(&"bait_tinapay") == 9, "the bite uses one bait")
	await screenshot("p2_03_bite")
	await press(&"cast")
	await wait_frames(2)
	check(_fishing.state == FishingController.State.REELING, "hooking starts the reeling minigame")
	check((_game.get_node("%ReelingMinigame") as Control).visible, "minigame visible")
	await wait_frames(30)
	await screenshot("p2_04_reeling")
	var landed: bool = await _auto_reel(40.0)
	check(landed, "auto-angler lands the fish")
	var result: CatchResult = _game.get_node("%CatchResult")
	check(result.is_open(), "catch result shows")
	var caught_species: StringName = _fishing._species.id if _fishing._species != null else &""
	check(caught_species in [&"bangus", &"galunggong"], "a coastal fish was caught (%s)" % caught_species)
	await screenshot("p2_05_catch_result")
	result.keep_button.pressed.emit()
	await wait_frames(3)
	check(InventoryManager.bag.fish_count() == 1, "kept fish goes into the bag")
	check(FishingManager.times_caught(caught_species) == 1, "catch log records it")
	check(_fishing.state == FishingController.State.IDLE and GameManager.is_gameplay_input_allowed(),
			"control returns after the catch")

	# --- Missing the hook --------------------------------------------------------
	await _cast(0.8)
	await wait_until(func() -> bool: return _fishing.state == FishingController.State.BITE, 15.0)
	await wait_until(func() -> bool: return _fishing.state == FishingController.State.IDLE, 3.0)
	check(_fishing.state == FishingController.State.IDLE, "a fish not hooked in time swims off")
	check(InventoryManager.bag.count_item(&"bait_tinapay") == 8, "...and takes the bait")

	# --- Release ------------------------------------------------------------------
	await _cast(0.8)
	await wait_until(func() -> bool: return _fishing.state == FishingController.State.BITE, 15.0)
	await press(&"cast")
	if await _auto_reel(40.0):
		var released_species: StringName = _fishing._species.id
		result.release_button.pressed.emit()
		await wait_frames(3)
		check(InventoryManager.bag.fish_count() == 1, "released fish is not stored")
		check(int(FishingManager.catch_log[String(released_species)]["released"]) >= 1, "release is logged")
	else:
		check(false, "second fish landed for the release test")

	# --- The pond --------------------------------------------------------------------
	var pond_edge: Vector2 = _find_shore_facing(Vector2.RIGHT, &"freshwater", Vector2(9 * 16, 18 * 16))
	check(pond_edge != Vector2.INF, "found a spot beside the pond")
	player.global_position = pond_edge
	player.face(Vector2.RIGHT)
	InventoryManager.equip_bait(&"bait_bulate")
	await wait_frames(6)
	await _cast(0.4)
	check(_fishing._spot.get("habitat") == &"freshwater", "pond casts reach fresh water")
	await press(&"cast")
	await wait_frames(2)

	# --- Reef zone and protected species ------------------------------------------------
	var reef_point: Vector2 = Vector2(63 * 16 + 8, 34 * 16 + 8)
	check(_region.get_fishing_spot(reef_point).get("habitat") == &"reef", "water near the islet is reef")
	var kugtong: FishData = ContentRegistry.get_fish(&"kugtong")
	var giant := FishGenerator.generate(kugtong, FishingManager.rng, 1.0)
	result.open(kugtong, giant, {"protected": true, "has_room": true, "new_species": true})
	await wait_frames(2)
	check(result.keep_button.disabled and result.notice_label.text.contains("Protected"),
			"protected fish can only be released")
	await screenshot("p2_06_protected")
	_fishing.state = FishingController.State.RESULT
	_fishing._species = kugtong
	_fishing._fish = giant
	_fishing._spot = {"habitat": &"reef"}
	GameManager.push_input_block(&"fishing")
	var rep_before: int = ProgressionManager.points
	result.keep_button.pressed.emit()  # disabled button: emitting directly must still not keep it
	_fishing.resolve_catch(true)
	result.hide()
	await wait_frames(2)
	check(ProgressionManager.points == rep_before + FishingManager.RELEASE_PROTECTED_REPUTATION
			+ FishingManager.DISCOVERY_REPUTATION, "releasing a protected fish earns reputation")
	check(InventoryManager.bag.fish_count() == 1, "protected fish is never stored")

	# --- Fishing from the bangka -------------------------------------------------------------
	var boat: Boat = _region.get_boat(&"bangka")
	player.global_position = (_region.get_node("Docks/Pantalan/Mooring0") as MooringPoint).get_landing_position()
	player.face(Vector2.RIGHT)
	await wait_frames(6)
	await press(&"interact")
	await wait_frames(4)
	check(boat.is_piloted(), "boarded the bangka")
	await hold(&"move_down", 150)
	check(_hud.fishing_hint.text.contains("Hold to cast"), "can fish from the boat")
	InventoryManager.equip_bait(&"bait_hipon")
	await _cast(0.9)
	check(_fishing.state == FishingController.State.WAITING, "cast from the boat")
	await screenshot("p2_07_boat_fishing")
	var boat_landed: bool = false
	if await wait_until(func() -> bool: return _fishing.state == FishingController.State.BITE, 20.0):
		await press(&"cast")
		boat_landed = await _auto_reel(60.0)
	if boat_landed:
		result.keep_button.pressed.emit()
		await wait_frames(3)
		check(InventoryManager.get_storage(&"bangka").fish_count() == 1, "catch from the boat goes to boat storage")
	else:
		check(false, "landed a fish from the boat (state %d)" % _fishing.state)
		_fishing.cancel()

	# --- Inventory screen ---------------------------------------------------------------------
	await wait_frames(3)
	await press(&"open_inventory")
	await wait_frames(3)
	var menu: InventoryMenu = _game.get_node("%InventoryMenu")
	check(menu.is_open() and get_tree().paused, "inventory opens and pauses")
	check(menu.boat_grid.visible, "boat storage shown while aboard")
	var fish_slot: SlotButton = null
	for slot: SlotButton in menu.bag_grid.get_children():
		if slot.stack != null and slot.stack.is_fish():
			fish_slot = slot
	if fish_slot != null:
		fish_slot.grab_focus()
		await wait_frames(2)
		check(menu.detail_stats.text.contains("kg") and menu.detail_stats.text.contains("Worth"), "fish details shown")
		await screenshot("p2_08_inventory")
		menu.move_button.pressed.emit()
		await wait_frames(2)
		check(InventoryManager.get_storage(&"bangka").fish_count() == 2, "moved a fish from bag to bangka")
	else:
		check(false, "found a fish slot in the bag")
	await press(&"open_inventory")
	await wait_frames(3)
	check(not menu.is_open() and not get_tree().paused, "inventory closes")

	# --- Freshness and time --------------------------------------------------------------------
	var minutes_before: float = TimeManager.total_minutes
	TimeManager.advance(600.0)
	await wait_frames(2)
	var stale: bool = InventoryManager.get_storage(&"bangka").all_fish().all(_is_stale)
	check(stale, "fish lose freshness over time")
	check(TimeManager.total_minutes >= minutes_before + 600.0, "clock advances")

	# --- Mang Isko helps when you run out of bait -----------------------------------------------
	boat.moor_at(_region.get_node("Docks/Pantalan/Mooring0") as MooringPoint)
	await wait_frames(4)
	for bait_id: StringName in [&"bait_tinapay", &"bait_bulate", &"bait_hipon"]:
		InventoryManager.bag.remove_item(bait_id, InventoryManager.bag.count_item(bait_id))
	InventoryManager.consume_bait()
	check(not InventoryManager.has_any_bait(), "out of bait")
	var isko: NPC = _region.get_node("Entities/MangIsko")
	player.global_position = isko.global_position + Vector2(-14, 0)
	player.face(Vector2.RIGHT)
	await wait_frames(6)
	await press(&"interact")
	var dialogue: DialogueBox = _game.get_node("%DialogueBox")
	await wait_frames(4)
	var guard: int = 0
	while dialogue.is_open() and guard < 20:
		await press(&"interact")
		await wait_frames(3)
		guard += 1
	check(InventoryManager.bag.count_item(&"bait_bulate") == 5 and InventoryManager.get_bait() != null,
			"Mang Isko gives 5 worms when you have no bait")

	# --- Save and load ---------------------------------------------------------------------------
	var log_before: Dictionary = FishingManager.catch_log.duplicate(true)
	var bag_fish: int = InventoryManager.bag.fish_count()
	var boat_fish: int = InventoryManager.get_storage(&"bangka").fish_count()
	var time_before: float = TimeManager.total_minutes
	check(SaveManager.save_game(0), "save with fish and bait")
	InventoryManager.bag.clear()
	FishingManager.catch_log.clear()
	check(await continue_game(0), "load the save")
	_bind()
	check(InventoryManager.bag.fish_count() == bag_fish, "bag fish restored")
	check(InventoryManager.get_storage(&"bangka").fish_count() == boat_fish, "boat storage restored")
	check(InventoryManager.bag.count_item(&"bait_bulate") == 5, "bait restored")
	# Compare the saved form: tiny float differences (100.70000000000002 vs 100.7) don't matter.
	check(JSON.stringify(FishingManager.catch_log) == JSON.stringify(log_before), "catch log restored")
	check(absf(TimeManager.total_minutes - time_before) < 1.0, "clock restored")
	check(SaveManager.get_slot_summary(0)["fish_caught"] >= 3, "slot summary counts catches")

	clear_dir(SaveManager.save_dir)


# --- Helpers ---------------------------------------------------------------------------------------

func _bind() -> void:
	_game = get_tree().current_scene
	_region = GameManager.current_region
	_fishing = _game.get_node("%Fishing")
	_hud = _game.get_node("%HUD")


## Holds cast for a power of roughly `power` (0..1), then releases.
func _cast(power: float) -> void:
	send_action(&"cast", true)
	await wait_frames(maxi(1, int(power * FishingController.CHARGE_PERIOD * 60.0)))
	send_action(&"cast", false)
	await wait_until(_cast_settled, 2.0)


func _is_stale(fish: FishInstance) -> bool:
	return fish.freshness < 0.8


func _cast_settled() -> bool:
	return _fishing.state != FishingController.State.CASTING and _fishing.state != FishingController.State.CHARGING


## Plays the minigame: hold when the fish is above the middle of the zone.
func _auto_reel(timeout: float) -> bool:
	var elapsed: float = 0.0
	while _fishing.state == FishingController.State.REELING and elapsed < timeout:
		var sim: ReelingSimulation = _fishing._simulation
		if sim != null:
			var center: float = sim.zone_position + sim.zone_size * 0.5
			if (sim.fish_position - center) * 3.0 - sim.zone_velocity * 0.8 + 0.25 > 0.0:
				Input.action_press(&"cast")
			else:
				Input.action_release(&"cast")
		await get_tree().physics_frame
		elapsed += 1.0 / 60.0
	Input.action_release(&"cast")
	if _fishing.state != FishingController.State.RESULT:
		return false
	var card: CatchResult = _game.get_node("%CatchResult")
	await wait_until(func() -> bool: return card.is_open(), 3.0)  # after the hold-up moment
	return true


func _stand_at_shore(player: Player) -> void:
	player.global_position = _find_shore_facing(Vector2.DOWN, &"coastal", Vector2(34 * 16, 27 * 16))
	player.face(Vector2.DOWN)
	await wait_frames(20)


## The walkable land tile closest to `near` whose neighbour in `direction` is water of the given habitat.
func _find_shore_facing(direction: Vector2, habitat: StringName, near: Vector2 = Vector2.ZERO) -> Vector2:
	var ground: TileMapLayer = _region.get_ground()
	var cells: Array[Vector2i] = ground.get_used_cells()
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return Vector2(a * 16).distance_squared_to(near) < Vector2(b * 16).distance_squared_to(near))
	for cell: Vector2i in cells:
		var world: Vector2 = ground.to_global(ground.map_to_local(cell))
		if _region.is_water_at(world) or cell.x < 3 or cell.y < 3:
			continue
		var ahead: Vector2 = world + direction * 24.0
		if _region.get_fishing_spot(ahead).get("habitat") != habitat:
			continue
		var space: PhysicsDirectSpaceState2D = _region.get_world_2d().direct_space_state
		var query := PhysicsPointQueryParameters2D.new()
		query.position = world + Vector2(0, -3)
		query.collision_mask = PhysicsLayers.WORLD | PhysicsLayers.WATER
		if space.intersect_point(query).is_empty():
			return world + Vector2(0, 4)
	return Vector2.INF
