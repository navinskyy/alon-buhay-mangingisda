extends IntegrationTest
## Phase 4 playthrough: day and night, weather, sleeping, and (as they land)
## boats, Isla Verde, quests and the journal.
##
##   godot --headless --path . res://tests/integration/phase4_world.tscn

var _game: Node
var _region: Region


func run() -> void:
	SaveManager.save_dir = "user://test_saves"
	clear_dir(SaveManager.save_dir)
	SettingsManager.touch_controls = "off"
	SettingsManager.apply()
	await wait_frames(5)
	await start_new_game(0)
	_bind()
	await _day_and_night()
	await _weather()
	await _sleeping()
	await _weather_saves()
	await _boat_shop()
	await _isla_verde()
	await _quests()
	await _journal()
	await _discoveries()
	await _kawayan()
	await _parola()
	clear_dir(SaveManager.save_dir)


func _bind() -> void:
	_game = get_tree().current_scene
	_region = GameManager.current_region


func _set_hour(hour: float) -> void:
	var day_start: float = (TimeManager.get_day() - 1) * TimeManager.MINUTES_PER_DAY
	TimeManager.total_minutes = day_start + hour * 60.0
	TimeManager.minute_changed.emit(TimeManager.total_minutes)


func _lit_lamps() -> int:
	var count: int = 0
	for node: Node in get_tree().get_nodes_in_group(&"night_lights"):
		var light := node as PointLight2D
		if light != null and light.enabled and light.energy > 0.3 and _region.is_ancestor_of(light):
			count += 1
	return count


func _close_dialogue() -> void:
	for i: int in 12:
		if GameManager.is_gameplay_input_allowed():
			return
		await press(&"interact")
		await wait_frames(4)


# --- Day and night ---------------------------------------------------------------

func _day_and_night() -> void:
	var day_night: DayNight = _game.get(&"day_night")
	var overlay: WeatherOverlay = _game.get(&"weather_overlay")
	check(day_night != null and day_night.get_parent() == _game.get_node("%World"), "day/night tint under the world")
	check(overlay != null and overlay.layer < (_game.get_node("UI") as CanvasLayer).layer, "weather layer below the UI")
	check(WeatherManager.current == Weather.Kind.CLEAR, "a new game starts with clear weather")
	_set_hour(12.0)
	WeatherManager.set_weather(Weather.Kind.CLEAR)
	await wait_frames(300)
	check(day_night.color.v > 0.95, "noon is bright (v=%.2f)" % day_night.color.v)
	check(_lit_lamps() == 0, "lamps are off at noon")
	_set_hour(21.0)
	WeatherManager.set_weather(Weather.Kind.CLEAR)  # the clock jump may have changed it
	await wait_frames(240)
	check(day_night.color.v < 0.65 and day_night.color.b > day_night.color.r, "night is dark and blue")
	check(_lit_lamps() >= 4, "lamps and windows light up at night (%d)" % _lit_lamps())
	var hud: HUD = _game.get_node("%HUD")
	check(hud.weather_icon.texture == HUD.WEATHER_ICONS["moon"], "the HUD shows the moon at night")
	check(_game.call(&"ambience_id") == &"night", "night ambience plays")
	await wait_frames(4)
	check(AudioManager.current_music() == &"baybay_night", "calm night music in Baybay")
	await screenshot("p4_01_night")
	_set_hour(18.4)
	await wait_frames(240)
	check(day_night.color.r > day_night.color.b, "dusk is warm")
	await screenshot("p4_02_dusk")
	_set_hour(10.0)
	await wait_frames(240)


# --- Weather ---------------------------------------------------------------------

func _weather() -> void:
	var overlay: WeatherOverlay = _game.get(&"weather_overlay")
	var hud: HUD = _game.get_node("%HUD")
	var water: ShaderMaterial = (_region.get_node("Water") as Sprite2D).material as ShaderMaterial
	WeatherManager.set_weather(Weather.Kind.RAIN)
	await wait_frames(260)
	check(overlay.rain_level() > 0.5, "rain falls (%.2f)" % overlay.rain_level())
	check(hud.weather_icon.texture == HUD.WEATHER_ICONS["rain"], "the HUD shows rain")
	check(_game.call(&"ambience_id") == &"rain", "rain ambience plays")
	check(float(water.get_shader_parameter(&"clarity")) < 0.8, "rain clouds the water")
	check(is_equal_approx(WeatherManager.bite_speed(), 1.25), "fish bite faster in the rain")
	check(WeatherManager.wind() > Weather.WIND[Weather.Kind.CLEAR], "plants sway harder in the rain")
	await screenshot("p4_03_rain")
	WeatherManager.set_weather(Weather.Kind.STORM)
	await wait_frames(260)
	check(hud.weather_icon.texture == HUD.WEATHER_ICONS["storm"], "the HUD shows a storm")
	check(float(water.get_shader_parameter(&"roughness")) > 1.7, "the sea gets rough in a storm")
	check(_lit_lamps() >= 4, "lamps come on in a daytime storm")
	await screenshot("p4_04_storm")
	WeatherManager.set_weather(Weather.Kind.CLEAR)
	await wait_frames(240)
	check(overlay.rain_level() < 0.05, "the rain stops")


# --- Sleeping --------------------------------------------------------------------

func _sleeping() -> void:
	var home: Home = null
	for node: Node in _region.get_node("InfoPoints").get_children():
		if node is Home:
			home = node
	check(home != null, "your house is a Home")
	var player: Player = _region.player
	player.global_position = home.global_position + Vector2(0, 10)
	player.face(Vector2.UP)
	await wait_frames(8)
	_set_hour(10.0)
	var day: int = TimeManager.get_day()
	await press(&"interact")
	await wait_frames(6)
	check(not GameManager.is_gameplay_input_allowed(), "daytime: the house just talks")
	await _close_dialogue()
	check(TimeManager.get_day() == day, "no sleeping in the daytime")
	_set_hour(21.5)
	await wait_frames(4)
	await press(&"interact")
	await wait_until(func() -> bool: return TimeManager.get_day() == day + 1, 6.0)
	await wait_until(func() -> bool: return GameManager.is_gameplay_input_allowed(), 6.0)
	check(TimeManager.get_day() == day + 1 and TimeManager.get_hour() == 6, "slept until 6 AM the next day")
	check(SaveManager.get_slot_summary(0).get("exists", false), "sleeping autosaves")
	await wait_frames(30)
	await screenshot("p4_05_morning")


# --- Saving ----------------------------------------------------------------------

func _weather_saves() -> void:
	WeatherManager.set_weather(Weather.Kind.CLOUDY)
	var next_change: float = WeatherManager.next_change
	check(SaveManager.save_game(0), "save")
	WeatherManager.set_weather(Weather.Kind.STORM)
	check(await continue_game(0), "load")
	_bind()
	check(WeatherManager.current == Weather.Kind.CLOUDY, "weather restored")
	check(is_equal_approx(WeatherManager.next_change, next_change), "next weather change restored")


# --- Junjun's boat shop ----------------------------------------------------------

func _talk_to(npc_name: StringName) -> void:
	var npc: NPC = _region.get_node("Entities/%s" % npc_name)
	var player: Player = _region.player
	player.global_position = npc.global_position + Vector2(-14, 0)
	player.face(Vector2.RIGHT)
	await wait_frames(8)
	await press(&"interact")
	await wait_frames(3)


func _buy(shop: ShopMenu, item_id: StringName, extra: int = 0) -> void:
	var rows: Array[Dictionary] = shop.get_rows()
	for i: int in rows.size():
		if rows[i].get("item") != null and (rows[i]["item"] as ItemData).id == item_id:
			shop.select_row(i)
			for k: int in extra:
				shop.plus_button.pressed.emit()
			shop.action_button.pressed.emit()
			await wait_frames(2)
			return


func _boat_shop() -> void:
	_set_hour(10.0)
	WeatherManager.set_weather(Weather.Kind.CLEAR)
	var shop: ShopMenu = _game.get_node("%ShopMenu")
	var boat: Boat = _region.get_boat(&"bangka")
	EconomyManager.earn(5000)
	await _talk_to(&"Junjun")
	check(shop.is_open() and shop.shop.id == &"boat_shop", "Junjun opens his boat shed")
	await screenshot("p4_06_boat_shop")
	var storage_before: int = InventoryManager.get_storage(&"bangka").size()
	var money: int = EconomyManager.get_money()
	await _buy(shop, &"boat_rack")
	check(InventoryManager.get_storage(&"bangka").size() == storage_before + 4, "the storage rack adds 4 slots")
	check(EconomyManager.get_money() == money - 350 and InventoryManager.bag.count_item(&"boat_rack") == 0,
			"parts are paid for and go on the boat, not in the bag")
	await _buy(shop, &"boat_fuel")
	check(BoatManager.get_fuel(&"bangka") == 0.0, "no fuel without a motor")
	await _buy(shop, &"boat_motor")
	check(not BoatManager.has_motor(&"bangka"), "the motor needs reputation level 2")
	ProgressionManager.add(Reputation.THRESHOLDS[2] - ProgressionManager.points)
	shop.close()
	await wait_frames(2)
	await _talk_to(&"Junjun")
	await _buy(shop, &"boat_motor")
	check(BoatManager.has_motor(&"bangka") and BoatManager.get_fuel(&"bangka") > 0.0,
			"Junjun installs the motor with a little fuel")
	await _buy(shop, &"boat_fuel", 9)
	var liters: float = BoatManager.get_fuel(&"bangka")
	check(is_equal_approx(liters, 15.0), "bought 10 L of fuel (%.1f)" % liters)
	await _buy(shop, &"boat_fuel", 9)
	check(is_equal_approx(BoatManager.get_fuel(&"bangka"), 15.0), "the 20 L tank can't overflow")
	shop.close()
	await wait_frames(2)

	# Take her out with the motor.
	var mooring: MooringPoint = _region.get_node("Docks/Pantalan/Mooring0")
	_region.player.global_position = mooring.get_landing_position()
	await wait_frames(6)
	boat.board(_region.player)
	await wait_frames(4)
	check((boat.get_node("Sprite/Motor") as Sprite2D).visible, "the motor shows on the bangka")
	var start: Vector2 = boat.global_position
	var fuel: float = BoatManager.get_fuel(&"bangka")
	await hold(&"move_down", 90)
	var motored: float = boat.global_position.distance_to(start)
	check(BoatManager.get_fuel(&"bangka") < fuel, "motoring burns fuel")
	check((boat.get_node("Wake") as CPUParticles2D).emitting or motored > 0.0, "a wake trails the motor")
	await screenshot("p4_07_motor")
	BoatManager.fuel[&"bangka"] = 0.0
	start = boat.global_position
	await hold(&"move_up", 90)
	var rowed: float = boat.global_position.distance_to(start)
	check(motored > rowed * 1.4, "the motor is much faster than rowing (%.0f vs %.0f px)" % [motored, rowed])
	BoatManager.add_fuel(&"bangka", 10.0)

	# Storms shove boats without the reinforced outrigger.
	WeatherManager.set_weather(Weather.Kind.STORM)
	boat.velocity = Vector2.ZERO
	start = boat.global_position
	await wait_frames(150)
	check(boat.global_position.distance_to(start) > 2.0, "the storm pushes the boat around")
	await _talk_parts_install(&"boat_outrigger")
	boat.velocity = Vector2.ZERO
	await wait_frames(30)
	start = boat.global_position
	await wait_frames(120)
	check(boat.global_position.distance_to(start) < 1.0, "a reinforced outrigger keeps her steady")
	WeatherManager.set_weather(Weather.Kind.CLEAR)

	# Saving keeps parts and fuel.
	var fuel_saved: float = BoatManager.get_fuel(&"bangka")
	check(SaveManager.save_game(0), "save with upgrades")
	BoatManager.reset()
	check(await continue_game(0), "load with upgrades")
	_bind()
	check(BoatManager.has_motor(&"bangka") and BoatManager.has_part(&"bangka", &"boat_outrigger"), "parts restored")
	check(is_equal_approx(BoatManager.get_fuel(&"bangka"), fuel_saved), "fuel restored")
	check(InventoryManager.get_storage(&"bangka").size() == 10, "bigger storage restored")


## Installs a part directly (as Junjun would) while the player is out at sea.
func _talk_parts_install(part_id: StringName) -> void:
	var part: BoatPartData = ContentRegistry.get_item(part_id)
	ProgressionManager.add(maxi(0, Reputation.THRESHOLDS[3] - ProgressionManager.points))
	check(BoatManager.install(&"bangka", part) == "", "install %s" % part_id)
	await wait_frames(2)


# --- Isla Verde --------------------------------------------------------------------

func _travel_point(point_id: StringName) -> TravelPoint:
	for node: Node in get_tree().get_nodes_in_group(&"travel_points"):
		if node is TravelPoint and _region.is_ancestor_of(node) and (node as TravelPoint).travel_id == point_id:
			return node
	return null


func _isla_verde() -> void:
	WeatherManager.set_weather(Weather.Kind.CLEAR)
	_set_hour(9.0)
	ProgressionManager.reset_for_new_game()
	var boat: Boat = _region.get_boat(&"bangka")
	if not boat.is_piloted():
		boat.board(_region.player)
		await wait_frames(4)
	var buoy: TravelPoint = _travel_point(&"baybay_south")
	check(buoy != null and buoy.target_region == &"isla_verde", "a buoy marks the route to Isla Verde")
	boat.global_position = buoy.global_position + Vector2(-20, 0)
	await wait_frames(6)
	check(boat.get_prompt().contains("needs reputation"), "the route is locked at reputation 0 (%s)" % boat.get_prompt())
	await press(&"interact")
	await wait_frames(20)
	check(GameManager.current_region_id == &"barangay_baybay", "can't sail there yet")
	ProgressionManager.add(Reputation.THRESHOLDS[1])
	await wait_frames(2)
	check(boat.get_prompt() == "Sail to Isla Verde", "the route opens at level 1")
	var minutes: float = TimeManager.total_minutes
	await press(&"interact")
	await wait_until(func() -> bool: return GameManager.current_region_id == &"isla_verde", 8.0)
	await wait_until(func() -> bool: return GameManager.is_gameplay_input_allowed(), 8.0)
	_bind()
	check(_region.region_id == &"isla_verde", "arrived at Isla Verde")
	check(AudioManager.current_music() == &"verde_day", "Isla Verde has its own music")
	var verde_boat: Boat = _region.get_boat(&"bangka")
	check(verde_boat != null and verde_boat.is_piloted(), "arrived aboard the bangka")
	check(verde_boat.global_position.distance_to(_travel_point(&"verde_north").global_position) < 120.0,
			"arrived by the island's buoy")
	check(TimeManager.total_minutes >= minutes + Game.TRAVEL_MINUTES - 1.0, "the crossing takes time")
	await wait_frames(30)
	await screenshot("p4_08_isla_verde_arrival")

	# Moor at the island dock and walk ashore.
	var mooring: MooringPoint = _region.get_node("Docks/VerdePantalan/Mooring0")
	verde_boat.global_position = mooring.global_position + Vector2(6, 0)
	await wait_frames(6)
	check(verde_boat.can_dock(), "can dock at the island pantalan")
	await press(&"interact")
	await wait_until(func() -> bool: return _region.player.is_on_foot(), 4.0)
	check(_region.player.is_on_foot(), "walked ashore on Isla Verde")
	var lola: NPC = _region.get_node("Entities/LolaMercing")
	_region.player.global_position = lola.global_position + Vector2(0, 14)
	_region.player.face(Vector2.UP)
	await wait_frames(8)
	await press(&"interact")
	await wait_frames(6)
	check(not GameManager.is_gameplay_input_allowed(), "Lola Mercing talks")
	await screenshot("p4_09_lola_mercing")
	await _close_dialogue()

	# Island fish live at the reefs here.
	var spot: Dictionary = _region.get_fishing_spot(_region.get_node("FishingZones/VerdeReefEast").global_position)
	check(spot.get("habitat") == &"reef", "the east reef is a reef fishing spot")
	var table: Array[Dictionary] = FishSpawner.build_table(ContentRegistry.all_fish(), &"reef", 10, &"clear",
			&"shrimp", 1.0, GameManager.current_region_id)
	var names: Array = table.map(func(row: Dictionary) -> StringName: return (row["fish"] as FishData).id)
	check(names.has(&"isdang_loro") and names.has(&"labahita") and names.has(&"pawikan"), "reef fish of Isla Verde")

	# Save on the island and come back to it.
	check(SaveManager.save_game(0), "save on Isla Verde")
	check(await continue_game(0), "load")
	_bind()
	check(_region.region_id == &"isla_verde", "the save remembers Isla Verde")
	await wait_frames(20)
	await screenshot("p4_10_isla_verde_village")

	# Sail home.
	var home_boat: Boat = _region.get_boat(&"bangka")
	var verde_mooring: MooringPoint = _region.get_node("Docks/VerdePantalan/Mooring0")
	_region.player.global_position = verde_mooring.get_landing_position()
	await wait_frames(6)
	home_boat.board(_region.player)
	await wait_frames(4)
	home_boat.global_position = _travel_point(&"verde_north").global_position + Vector2(10, 10)
	await wait_frames(6)
	await press(&"interact")
	await wait_until(func() -> bool: return GameManager.current_region_id == &"barangay_baybay", 8.0)
	await wait_until(func() -> bool: return GameManager.is_gameplay_input_allowed(), 8.0)
	_bind()
	check(_region.region_id == &"barangay_baybay" and _region.get_boat(&"bangka").is_piloted(), "sailed home to Baybay")


# --- Quests, hours and greetings ------------------------------------------------------

func _catch(species_id: StringName, kept: bool = true, performance: float = 0.5) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var fish: FishInstance = FishGenerator.generate(ContentRegistry.get_fish(species_id), rng, performance)
	if kept:
		InventoryManager.bag.add_fish(fish)
	FishingManager.record_catch(fish, kept)


func _talk_and_close(npc_name: StringName) -> void:
	await _talk_to(npc_name)
	await wait_frames(4)
	await _close_dialogue()
	await wait_frames(4)


func _quests() -> void:
	_set_hour(9.0)
	WeatherManager.set_weather(Weather.Kind.CLEAR)
	QuestManager.reset()
	var hud: HUD = _game.get_node("%HUD")
	var boat: Boat = _region.get_boat(&"bangka")
	if boat.is_piloted():
		var mooring: MooringPoint = _region.get_node("Docks/Pantalan/Mooring0")
		boat.global_position = mooring.global_position + Vector2(6, 0)
		await wait_frames(4)
		await press(&"interact")
		await wait_until(func() -> bool: return _region.player.is_on_foot(), 4.0)
	check(not hud.quest_panel.visible, "no quest tracker before any quest")

	# Mang Isko's first quest.
	await _talk_to(&"MangIsko")
	check(not GameManager.is_gameplay_input_allowed(), "Mang Isko offers a quest")
	await _close_dialogue()
	check(QuestManager.log.get_state(&"q_unang_huli") == QuestLog.State.ACTIVE, "First Catch is active")
	check(hud.quest_panel.visible and hud.quest_label.text.contains("(0/3)"), "the tracker shows the objective")
	await screenshot("p4_11_quest_tracker")
	for i: int in 3:
		_catch(&"galunggong")
	await wait_frames(2)
	check(hud.quest_label.text.contains("Return to Mang Isko"), "the tracker says to go back")
	var money: int = EconomyManager.get_money()
	var shrimp: int = InventoryManager.bag.count_item(&"bait_hipon")
	await _talk_and_close(&"MangIsko")
	check(QuestManager.is_done(&"q_unang_huli"), "First Catch is complete")
	check(EconomyManager.get_money() == money + 50 and InventoryManager.bag.count_item(&"bait_hipon") == shrimp + 5,
			"rewarded ₱50 and 5 shrimp")

	# Junjun's delivery (the rack is already installed, so he pays its value).
	await _talk_and_close(&"Junjun")
	check(QuestManager.log.get_state(&"q_lumang_bangka") == QuestLog.State.ACTIVE, "Junjun offers The Old Bangka")
	InventoryManager.bag.add_item(&"lubid", 3)
	InventoryManager.bag.add_item(&"kawayan", 2)
	money = EconomyManager.get_money()
	await _talk_and_close(&"Junjun")
	check(QuestManager.is_done(&"q_lumang_bangka"), "delivered twine and bamboo")
	check(InventoryManager.bag.count_item(&"lubid") == 0 and InventoryManager.bag.count_item(&"kawayan") == 0,
			"the delivered items are taken")
	check(EconomyManager.get_money() == money + 350, "already had a rack: paid its value instead")
	(_game.get_node("%ShopMenu") as ShopMenu).close()
	await wait_frames(2)

	# Kapitana's quest shows waiting lines (she has no shop).
	await _talk_and_close(&"KapitanaElena")
	check(QuestManager.log.get_state(&"q_ulam") == QuestLog.State.ACTIVE, "Kapitana Elena offers Food for the Barangay")

	# Villagers keep hours.
	var rosa: NPC = _region.get_node("Entities/AlingRosa")
	_set_hour(22.0)
	await wait_frames(60)
	check(not rosa.visible and not rosa.talk_interactable.enabled, "Aling Rosa goes home at night")
	_set_hour(9.0)
	WeatherManager.set_weather(Weather.Kind.CLEAR)
	await wait_frames(60)
	check(rosa.visible and rosa.talk_interactable.enabled, "and is back at her stall in the morning")
	WeatherManager.set_weather(Weather.Kind.RAIN)
	var isko: NPC = _region.get_node("Entities/MangIsko")
	check(isko.greeting()[0] == isko.data.rain_line, "villagers mention the rain")
	WeatherManager.set_weather(Weather.Kind.CLEAR)

	# Quests are saved.
	check(SaveManager.save_game(0), "save with quests")
	QuestManager.reset()
	check(await continue_game(0), "load with quests")
	_bind()
	check(QuestManager.is_done(&"q_unang_huli") and QuestManager.log.get_state(&"q_ulam") == QuestLog.State.ACTIVE,
			"quest progress restored")


# --- Journal, map and achievements ----------------------------------------------------

func _journal() -> void:
	var journal: JournalMenu = _game.get(&"journal_menu")
	check(journal != null and not journal.is_open(), "the journal exists and starts closed")
	ProgressionManager.check_achievements()
	check(ProgressionManager.has_achievement(&"first_catch"), "achievement: first catch")
	check(ProgressionManager.has_achievement(&"island_hopper"), "achievement: sailed to Isla Verde")
	check(ProgressionManager.has_achievement(&"motor"), "achievement: outboard motor")
	await press(&"open_journal")
	await wait_frames(4)
	check(journal.is_open() and get_tree().paused, "J opens the journal and pauses")
	check(journal.discovered_count() == FishingManager.catch_log.size(), "discovered count matches the catch log")
	check(journal.fish_text(&"talakitok").begins_with("???"), "uncaught fish stay a mystery")
	check(journal.fish_text(&"galunggong").contains("Caught"), "caught fish show records")
	await screenshot("p4_12_journal_fish")
	journal.switch_tab(JournalMenu.Tab.QUESTS)
	await wait_frames(2)
	check(journal.quests_text().contains("✓ Unang Huli"), "finished quests are listed")
	check(journal.quests_text().contains("Ulam para sa Barangay"), "active quests are listed")
	await screenshot("p4_13_journal_quests")
	journal.switch_tab(JournalMenu.Tab.MAP)
	await wait_frames(2)
	var map: JournalMap = journal.find_child("Map", true, false) as JournalMap
	var kinds: Array = map.markers.map(func(m: Dictionary) -> String: return String(m["kind"]))
	check(kinds.has("you") and kinds.has("npc") and kinds.has("dock") and kinds.has("route") and kinds.has("reef"),
			"the map marks you, villagers, docks, routes and reefs")
	await screenshot("p4_14_journal_map")
	map.show_region(&"isla_verde")
	var names: Array = map.markers.map(func(m: Dictionary) -> String: return String(m.get("name", "")))
	check(names.has("Lola Mercing") and not map.markers.any(func(m: Dictionary) -> bool: return m["kind"] == "you"),
			"the other island's map comes from its scene")
	journal.switch_tab(JournalMenu.Tab.ACHIEVEMENTS)
	await wait_frames(2)
	await screenshot("p4_15_journal_achievements")
	await press(&"open_journal")
	await wait_frames(4)
	check(not journal.is_open() and not get_tree().paused, "J closes it again")
	await press(&"open_map")
	await wait_frames(4)
	check(journal.is_open() and journal.current_tab == JournalMenu.Tab.MAP, "M opens the map")
	journal.close()
	await wait_frames(2)
	var bag: InventoryMenu = _game.get_node("%InventoryMenu")
	await press(&"open_inventory")
	await wait_frames(4)
	(bag.find_child("JournalButton", true, false) as Button).pressed.emit()
	await wait_frames(4)
	check(journal.is_open() and not bag.is_open(), "the bag's Journal button opens it (for touch)")
	journal.close()
	await wait_frames(2)
	var earned: int = ProgressionManager.achievements.size()
	check(SaveManager.save_game(0), "save with achievements")
	ProgressionManager.achievements.clear()
	check(await continue_game(0), "load with achievements")
	check(ProgressionManager.achievements.size() == earned, "achievements restored")


# --- Discoveries ---------------------------------------------------------------------

func _spot(discovery_id: StringName) -> DiscoverySpot:
	for node: Node in get_tree().get_nodes_in_group(&"discovery_spots"):
		var spot := node as DiscoverySpot
		if spot != null and _region.is_ancestor_of(spot) and spot.discovery_id == discovery_id:
			return node
	return null


func _discoveries() -> void:
	_bind()
	_set_hour(10.0)
	WeatherManager.set_weather(Weather.Kind.CLEAR)
	ProgressionManager.discoveries.clear()
	var player: Player = _region.player
	var boat: Boat = _region.get_boat(&"bangka")
	if not player.is_on_foot():
		boat.dock_and_disembark()
		await wait_until(func() -> bool: return player.is_on_foot(), 4.0)
	var balete: DiscoverySpot = _spot(&"baybay_balete")
	check(balete != null and not balete.is_found(), "the old balete is waiting to be found")
	var points: int = ProgressionManager.points
	player.global_position = balete.global_position + Vector2(0, 60)
	player.reset_physics_interpolation()
	await wait_frames(4)
	check(not balete.is_found(), "not found from far away")
	await hold(&"move_up", 50)
	await wait_until(func() -> bool: return balete.is_found(), 3.0)
	check(balete.is_found(), "walking up to it discovers it")
	check(not GameManager.is_gameplay_input_allowed(), "its story is told")
	await screenshot("p4_16_discovery")
	await _close_dialogue()
	check(ProgressionManager.points == points + ContentRegistry.get_discovery(&"baybay_balete").reputation,
			"discoveries give reputation")

	# The islet wreck is found from the boat.
	var wreck: DiscoverySpot = _spot(&"baybay_islet_wreck")
	var mooring: MooringPoint = _region.get_node("Docks/Pantalan/Mooring0")
	player.global_position = mooring.get_landing_position()
	await wait_frames(4)
	boat.board(player)
	await wait_frames(4)
	boat.global_position = wreck.global_position + Vector2(-40, 0)
	boat.reset_physics_interpolation()
	await wait_until(func() -> bool: return wreck.is_found(), 3.0)
	check(wreck.is_found(), "sailing close discovers the wreck")
	await _close_dialogue()

	var journal: JournalMenu = _game.get(&"journal_menu")
	check(journal.finds_text().contains("★ Lolo Andres's Balete") and journal.finds_text().contains("???"),
			"the journal lists found places and hints for the rest")
	await press(&"open_journal")
	await wait_frames(3)
	journal.switch_tab(JournalMenu.Tab.FINDS)
	await wait_frames(3)
	await screenshot("p4_17_journal_finds")
	journal.switch_tab(JournalMenu.Tab.MAP)
	await wait_frames(2)
	var map: JournalMap = journal.find_child("Map", true, false) as JournalMap
	check(map.markers.any(func(m: Dictionary) -> bool: return m["kind"] == "find"), "found places show on the map")
	journal.close()
	await wait_frames(2)
	check(SaveManager.save_game(0), "save with discoveries")
	ProgressionManager.discoveries.clear()
	check(await continue_game(0), "load with discoveries")
	_bind()
	check(ProgressionManager.has_discovery(&"baybay_islet_wreck") and _spot(&"baybay_balete").is_found(),
			"discoveries restored")


# --- Isla ng Kawayan ---------------------------------------------------------------------

func _sail_through(point_id: StringName, target_region: StringName) -> void:
	var boat: Boat = _region.get_boat(&"bangka")
	if not boat.is_piloted():
		var player: Player = _region.player
		player.global_position = boat.global_position + Vector2(0, -16)
		boat.board(player)
		await wait_frames(4)
	boat.global_position = _travel_point(point_id).global_position + Vector2(-16, 8)
	boat.reset_physics_interpolation()
	await wait_frames(6)
	await press(&"interact")
	await wait_until(func() -> bool: return GameManager.current_region_id == target_region, 8.0)
	await wait_until(func() -> bool: return GameManager.is_gameplay_input_allowed(), 8.0)
	_bind()


func _kawayan() -> void:
	_set_hour(10.0)
	WeatherManager.set_weather(Weather.Kind.CLEAR)
	var boat: Boat = _region.get_boat(&"bangka")
	if not boat.is_piloted():
		boat.board(_region.player)
		await wait_frames(4)
	var motor: StringName = (BoatManager.installed[&"bangka"] as Dictionary)["motor"]
	(BoatManager.installed[&"bangka"] as Dictionary).erase("motor")
	boat.global_position = _travel_point(&"baybay_east").global_position + Vector2(-16, 8)
	boat.reset_physics_interpolation()
	await wait_frames(6)
	check(boat.get_prompt().contains("needs a outboard motor") or boat.get_prompt().contains("motor"),
			"the Kawayan crossing needs a motor (%s)" % boat.get_prompt())
	await press(&"interact")
	await wait_frames(20)
	check(GameManager.current_region_id == &"barangay_baybay", "no motor, no crossing")
	(BoatManager.installed[&"bangka"] as Dictionary)["motor"] = motor
	BoatManager.add_fuel(&"bangka", 10.0)
	await _sail_through(&"baybay_east", &"isla_ng_kawayan")
	check(_region.region_id == &"isla_ng_kawayan" and _region.get_boat(&"bangka").is_piloted(),
			"motored to Isla ng Kawayan")
	await wait_frames(30)
	await screenshot("p4_18_kawayan_arrival")

	# Mangroves stand in the water and block boats.
	var mangroves: int = 0
	var blocking: bool = true
	for child: Node in _region.get_node("Entities").get_children():
		if child.name.begins_with("MangroveTree") and _region.is_water_at((child as Node2D).global_position):
			mangroves += 1
			blocking = blocking and (child as StaticBody2D).collision_layer & PhysicsLayers.WORLD != 0
	check(mangroves >= 30, "a mangrove maze in the lagoon (%d trees in the water)" % mangroves)
	check(blocking, "mangroves block boats")

	# Lagoon fish.
	var lagoon: Vector2 = (_region.get_node("FishingZones/KawayanLagoon") as Node2D).global_position
	check(_region.get_fishing_spot(lagoon).get("habitat") == &"mangrove", "the lagoon is a mangrove fishing spot")
	var dusk: Array[Dictionary] = FishSpawner.build_table(ContentRegistry.all_fish(), &"mangrove", 17, &"clear",
			&"shrimp", 1.0, &"isla_ng_kawayan")
	var names: Array = dusk.map(func(row: Dictionary) -> StringName: return (row["fish"] as FishData).id)
	check(names.has(&"kitang") and names.has(&"apahap") and names.has(&"bulan_bulan"), "mangrove fish at dusk")
	var night: Array[Dictionary] = FishSpawner.build_table(ContentRegistry.all_fish(), &"mangrove", 22, &"clear",
			&"worm", 1.0, &"isla_ng_kawayan")
	check(night.any(func(row: Dictionary) -> bool: return (row["fish"] as FishData).id == &"igat"), "eels at night")

	# The herons, found by boat.
	var herons: DiscoverySpot = _spot(&"kawayan_herons")
	var verde_boat: Boat = _region.get_boat(&"bangka")
	verde_boat.global_position = herons.global_position + Vector2(30, 0)
	verde_boat.reset_physics_interpolation()
	await wait_until(func() -> bool: return herons.is_found(), 3.0)
	check(herons.is_found(), "found the heron shallows by boat")
	await screenshot("p4_19_kawayan_herons")
	await _close_dialogue()

	# Ashore: Ka Berto's stall and quest.
	var mooring: MooringPoint = _region.get_node("Docks/IslaNgKawayanPantalan/Mooring0")
	verde_boat.global_position = mooring.global_position + Vector2(6, 0)
	verde_boat.reset_physics_interpolation()
	await wait_frames(6)
	await press(&"interact")
	await wait_until(func() -> bool: return _region.player.is_on_foot(), 4.0)
	check(_region.player.is_on_foot(), "walked ashore on Isla ng Kawayan")
	await _talk_to(&"KaBerto")
	await wait_frames(4)
	check(QuestManager.log.get_state(&"q_apahap") == QuestLog.State.ACTIVE, "Ka Berto asks for an apahap")
	await _close_dialogue()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var apahap: FishInstance = null
	for i: int in 200:
		apahap = FishGenerator.generate(ContentRegistry.get_fish(&"apahap"), rng, 1.0)
		if apahap.weight_kg >= 3.0:
			break
	InventoryManager.bag.add_fish(apahap)
	FishingManager.record_catch(apahap, true)
	await wait_frames(2)
	var money: int = EconomyManager.get_money()
	await _talk_and_close(&"KaBerto")
	check(QuestManager.is_done(&"q_apahap") and EconomyManager.get_money() == money + 300,
			"the lagoon is alive: quest done")
	(_game.get_node("%ShopMenu") as ShopMenu).close()
	await wait_frames(2)
	await _talk_to(&"KaBerto")
	await wait_frames(3)
	var shop: ShopMenu = _game.get_node("%ShopMenu")
	check(shop.is_open() and shop.shop.id == &"bamboo_stall", "Ka Berto sells bamboo and rattan")
	shop.close()
	await wait_frames(2)

	# Fireflies after dark.
	_set_hour(20.5)
	WeatherManager.set_weather(Weather.Kind.CLEAR)
	await wait_frames(120)
	var lit: int = 0
	for child: Node in _region.get_node("Entities").get_children():
		if child is Critter and (child as Critter).kind == Critter.Kind.FIREFLY and (child as Critter).visible:
			lit += 1
	check(lit >= 8, "fireflies come out at night (%d)" % lit)
	var tree: DiscoverySpot = _spot(&"kawayan_fireflies")
	_region.player.global_position = tree.global_position + Vector2(0, 24)
	_region.player.reset_physics_interpolation()
	await wait_until(func() -> bool: return tree.is_found(), 3.0)
	await _close_dialogue()
	await wait_frames(20)
	await screenshot("p4_20_kawayan_fireflies")
	_set_hour(10.0)


# --- Pulo ng Parola ------------------------------------------------------------------------

func _parola() -> void:
	_set_hour(10.0)
	WeatherManager.set_weather(Weather.Kind.CLEAR)
	await _game.travel_to(&"isla_verde", &"verde_north")
	await wait_until(func() -> bool: return GameManager.current_region_id == &"isla_verde", 8.0)
	await wait_until(func() -> bool: return GameManager.is_gameplay_input_allowed(), 8.0)
	_bind()
	var boat: Boat = _region.get_boat(&"bangka")
	var points: int = ProgressionManager.points
	ProgressionManager.points = Reputation.THRESHOLDS[2]
	boat.global_position = _travel_point(&"verde_south").global_position + Vector2(-16, -8)
	boat.reset_physics_interpolation()
	await wait_frames(6)
	check(boat.get_prompt().contains("reputation Lv 3"), "the Parola crossing needs reputation 3 (%s)" % boat.get_prompt())
	ProgressionManager.points = maxi(points, Reputation.THRESHOLDS[3])
	check(boat.get_prompt() == "Sail to Pulo ng Parola", "open with level 3 and the outrigger")
	await _sail_through(&"verde_south", &"pulo_ng_parola")
	check(_region.region_id == &"pulo_ng_parola", "sailed to Pulo ng Parola")
	await wait_frames(30)
	await screenshot("p4_21_parola_arrival")

	# The San Rafael, found by boat.
	var wreck: DiscoverySpot = _spot(&"parola_shipwreck")
	boat = _region.get_boat(&"bangka")
	boat.global_position = wreck.global_position + Vector2(50, 0)
	boat.reset_physics_interpolation()
	await wait_until(func() -> bool: return wreck.is_found(), 3.0)
	check(wreck.is_found(), "found the San Rafael")
	await screenshot("p4_22_parola_shipwreck")
	await _close_dialogue()
	var dolphins: int = 0
	for child: Node in _region.get_node("Entities").get_children():
		if child is Critter and (child as Critter).kind == Critter.Kind.DOLPHIN:
			dolphins += 1
	check(dolphins >= 3, "dolphins play in the deep")
	var grey: Array[Dictionary] = FishSpawner.build_table(ContentRegistry.all_fish(), &"deep_sea", 10, &"cloudy",
			&"squid", 1.0, &"pulo_ng_parola")
	var names: Array = grey.map(func(row: Dictionary) -> StringName: return (row["fish"] as FishData).id)
	check(names.has(&"tanigue") and names.has(&"lamadang") and names.has(&"malasugi"), "deep-sea fish of Parola")

	# Ashore: the keeper, his lamp and his legend.
	var mooring: MooringPoint = _region.get_node("Docks/PuloNgParolaPantalan/Mooring0")
	boat.global_position = mooring.global_position + Vector2(6, 0)
	boat.reset_physics_interpolation()
	await wait_frames(6)
	await press(&"interact")
	await wait_until(func() -> bool: return _region.player.is_on_foot(), 4.0)
	var beacon: LighthouseBeacon = _region.get_node("Entities/LighthouseBeacon")
	_set_hour(21.0)
	await wait_frames(10)
	check(not beacon.is_lit(), "the broken lamp stays dark at night")
	_set_hour(10.0)
	await _talk_and_close(&"TatayRamon")
	check(QuestManager.log.get_state(&"q_parola_ilaw") == QuestLog.State.ACTIVE, "Tatay Ramon asks for wire and twine")
	InventoryManager.bag.add_item(&"alambre", 3)
	InventoryManager.bag.add_item(&"lubid", 2)
	await _talk_and_close(&"TatayRamon")
	check(QuestManager.is_done(&"q_parola_ilaw"), "the lamp is repaired")
	(_game.get_node("%ShopMenu") as ShopMenu).close()
	await wait_frames(2)
	await _talk_and_close(&"TatayRamon")
	check(QuestManager.log.get_state(&"q_malasugi") == QuestLog.State.ACTIVE, "then he tells you of the malasugi")
	(_game.get_node("%ShopMenu") as ShopMenu).close()
	await wait_frames(2)
	_set_hour(21.0)
	WeatherManager.set_weather(Weather.Kind.CLEAR)
	_region.player.global_position = beacon.global_position + Vector2(0, 120)
	_region.player.reset_physics_interpolation()
	await wait_frames(150)
	check(beacon.is_lit(), "the lighthouse shines at night")
	await screenshot("p4_23_parola_lighthouse_night")
	_set_hour(10.0)
