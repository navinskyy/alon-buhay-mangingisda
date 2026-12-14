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
	check(is_equal_approx(BoatManager.get_fuel(&"bangka"), 15.0), "bought 10 L of fuel (%.1f)" % BoatManager.get_fuel(&"bangka"))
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
	check((boat.get_node("Motor") as Sprite2D).visible, "the motor shows on the bangka")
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
