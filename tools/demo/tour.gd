extends "res://tests/integration/test_phase2_fishing.gd"
## A scripted tour of the game, for recording a video with Godot's movie maker:
##
##   godot --path . --write-movie /tmp/tour.avi --fixed-fps 30 res://tools/demo/tour.tscn
##
## Drives the real game with simulated input: the village, fishing, a quest,
## the motor bangka, night and rain, Isla Verde, the Kawayan mangroves and
## fireflies, the Parola lighthouse, and the journal map. Not a test: no checks.

const FPS: int = 30


func mark(label: String) -> void:
	var boat: Boat = _region.get_boat(&"bangka") if _region != null else null
	print("TOUR frame %d  %s  | %s | %s | on foot %s | boat piloted %s | fade busy %s" % [
		Engine.get_process_frames(), label, GameManager.current_region_id, TimeManager.format_clock(),
		_region.player.is_on_foot(), boat.is_piloted() if boat else false, SceneManager.is_busy()])


func seconds(s: float) -> void:
	await wait_frames(int(s * FPS))


func set_hour(hour: float) -> void:
	var day_start: float = (TimeManager.get_day() - 1) * TimeManager.MINUTES_PER_DAY
	TimeManager.total_minutes = day_start + hour * 60.0
	TimeManager.minute_changed.emit(TimeManager.total_minutes)


func cut(action: Callable) -> void:
	await SceneManager.fade_through(action)
	await wait_frames(2)


func close_dialogue() -> void:
	for i: int in 16:
		if GameManager.is_gameplay_input_allowed():
			return
		await press(&"interact")
		await wait_frames(6)


func teleport(node: Node2D, at: Vector2) -> void:
	node.global_position = at
	node.reset_physics_interpolation()
	_region.camera.snap_to_target()


## Brings the boat to a mooring and steps ashore (waits for the dock to notice the boat).
func ashore(boat: Boat, mooring: MooringPoint) -> void:
	if not boat.is_piloted():
		return
	teleport(boat, mooring.global_position + Vector2(4, 0))
	for i: int in 10:
		await get_tree().physics_frame
		if boat.can_dock():
			break
	boat.dock_and_disembark()
	await wait_until(func() -> bool: return _region.player.is_on_foot(), 3.0)
	_region.camera.target = _region.player
	_region.camera.snap_to_target()


func travel(region_id: StringName, point_id: StringName) -> void:
	await _game.travel_to(region_id, point_id)
	await wait_until(func() -> bool: return GameManager.current_region_id == region_id, 10.0)
	await wait_until(func() -> bool: return GameManager.is_gameplay_input_allowed(), 10.0)
	_bind()


func spot(discovery_id: StringName) -> DiscoverySpot:
	for node: Node in get_tree().get_nodes_in_group(&"discovery_spots"):
		var found := node as DiscoverySpot
		if found != null and _region.is_ancestor_of(found) and found.discovery_id == discovery_id:
			return found
	return null


func run() -> void:
	SaveManager.save_dir = "user://demo_saves"
	clear_dir(SaveManager.save_dir)
	SettingsManager.touch_controls = "off"
	SettingsManager.apply()
	await wait_frames(5)
	await start_new_game(0)
	_bind()
	FishingManager.rng.seed = 7
	WeatherManager.set_weather(Weather.Kind.CLEAR)
	set_hour(7.5)
	await seconds(2.5)  # the banner: Barangay Baybay

	# 1. A morning walk through the village.
	mark("1")
	var player: Player = _region.player
	await hold(&"move_down", 10)
	await hold(&"move_right", int(3.5 * FPS))
	await seconds(0.5)

	# 2. Fishing from the beach: cast, bite, reel, keep.
	mark("2")
	await cut(func() -> void:
		player.global_position = _find_shore_facing(Vector2.DOWN, &"coastal", Vector2(30 * 16, 27 * 16))
		player.face(Vector2.DOWN)
		player.reset_physics_interpolation())
	await seconds(1.0)
	await _cast(0.8)
	await seconds(1.2)
	if _fishing.state == FishingController.State.WAITING:
		_fishing._timer = 0.4
	await wait_until(func() -> bool: return _fishing.state == FishingController.State.BITE, 10.0)
	await seconds(0.3)
	await press(&"cast")
	await _auto_reel(30.0)
	await seconds(2.0)
	var result: CatchResult = _game.get_node("%CatchResult")
	if result.is_open():
		result.keep_button.pressed.emit()
	await seconds(0.8)

	# 3. Mang Isko's first quest.
	mark("3")
	var isko: NPC = _region.get_node("Entities/MangIsko")
	await cut(func() -> void:
		player.global_position = isko.global_position + Vector2(-16, 0)
		player.face(Vector2.RIGHT)
		player.reset_physics_interpolation())
	await wait_frames(10)
	await press(&"interact")
	await seconds(3.0)
	await close_dialogue()
	await seconds(1.0)

	# 4. Out on the bangka with a motor.
	mark("4")
	BoatManager.install(&"bangka", ContentRegistry.get_item(&"boat_motor") as BoatPartData)
	BoatManager.install(&"bangka", ContentRegistry.get_item(&"boat_outrigger") as BoatPartData)
	BoatManager.add_fuel(&"bangka", 20.0)
	ProgressionManager.add(Reputation.THRESHOLDS[3])
	var boat: Boat = _region.get_boat(&"bangka")
	var mooring: MooringPoint = _region.get_node("Docks/Pantalan/Mooring0")
	await cut(func() -> void:
		player.global_position = mooring.get_landing_position()
		player.reset_physics_interpolation()
		boat.board(player)
		_region.camera.snap_to_target())
	await seconds(0.5)
	await hold(&"move_down", int(2.0 * FPS))
	await hold(&"move_right", int(3.0 * FPS))
	await seconds(1.5)

	# 5. Night falls on the village; then a rainy morning.
	mark("5")
	await cut(func() -> void:
		await ashore(boat, mooring)
		set_hour(20.5)
		WeatherManager.set_weather(Weather.Kind.CLEAR)
		teleport(player, Vector2(37 * 16, 14 * 16)))
	await seconds(1.5)
	await hold(&"move_left", int(2.5 * FPS))
	await seconds(1.0)
	await cut(func() -> void:
		set_hour(9.0)
		WeatherManager.set_weather(Weather.Kind.RAIN))
	await hold(&"move_right", int(2.5 * FPS))
	await seconds(1.0)

	# 6. Isla Verde: arriving by sea.
	mark("6")
	WeatherManager.set_weather(Weather.Kind.CLEAR)
	if player.is_on_foot():
		teleport(player, mooring.get_landing_position())
		await wait_frames(3)
		boat.board(player)
	await travel(&"isla_verde", &"verde_north")
	await seconds(1.0)
	await hold(&"move_down", int(2.0 * FPS))
	await hold(&"move_right", int(1.5 * FPS))
	await seconds(1.5)

	# 7. Isla ng Kawayan: the mangrove lagoon, then fireflies at night.
	mark("7")
	await travel(&"isla_ng_kawayan", &"kawayan_west")
	var herons: DiscoverySpot = spot(&"kawayan_herons")
	await cut(func() -> void:
		teleport(_region.get_boat(&"bangka"), herons.global_position + Vector2(90, 10)))
	await hold(&"move_left", int(1.5 * FPS))
	await seconds(3.0)
	await close_dialogue()
	await seconds(1.0)
	var fireflies: DiscoverySpot = spot(&"kawayan_fireflies")
	ProgressionManager.add_discovery(&"kawayan_fireflies")
	await cut(func() -> void:
		await ashore(_region.get_boat(&"bangka"), _region.get_node("Docks/IslaNgKawayanPantalan/Mooring0"))
		set_hour(20.6)
		teleport(_region.player, fireflies.global_position + Vector2(40, 30)))
	await seconds(1.0)
	await hold(&"move_left", int(1.2 * FPS))
	await seconds(2.5)

	# 8. Pulo ng Parola: the lighthouse sweeping the night sea.
	mark("8")
	set_hour(10.0)
	var kboat2: Boat = _region.get_boat(&"bangka")
	var kmooring: MooringPoint = _region.get_node("Docks/IslaNgKawayanPantalan/Mooring0")
	teleport(_region.player, kmooring.get_landing_position())
	await wait_frames(3)
	kboat2.board(_region.player)
	await travel(&"isla_verde", &"verde_north")
	await travel(&"pulo_ng_parola", &"parola_north")
	await seconds(1.5)
	QuestManager.log.start(QuestManager.get_quest(&"q_parola_ilaw"))
	QuestManager.log.finish(QuestManager.get_quest(&"q_parola_ilaw"))
	ProgressionManager.add_discovery(&"parola_lighthouse")
	var beacon: Node2D = _region.get_node("Entities/LighthouseBeacon")
	await cut(func() -> void:
		await ashore(_region.get_boat(&"bangka"), _region.get_node("Docks/PuloNgParolaPantalan/Mooring0"))
		set_hour(21.0)
		teleport(_region.player, beacon.global_position + Vector2(-30, 150)))
	await seconds(1.0)
	await hold(&"move_up", int(1.0 * FPS))
	await seconds(4.0)

	# 9. The journal map.
	mark("9")
	set_hour(10.0)
	await press(&"open_map")
	await seconds(3.0)
	var journal: JournalMenu = _game.get(&"journal_menu")
	journal.switch_tab(JournalMenu.Tab.FISH)
	await seconds(2.5)
	journal.close()
	await seconds(0.5)
	clear_dir(SaveManager.save_dir)
