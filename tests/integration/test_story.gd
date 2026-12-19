extends "res://tests/integration/test_phase4_world.gd"
## The main story, from Lolo's logbook to the credits: the three lights, the
## sea route east of Parola, Apo Tala, the King of Light and the homecoming.
##
##   godot --path . --rendering-driver opengl3 res://tests/integration/story.tscn


func run() -> void:
	SaveManager.save_dir = "user://test_saves"
	clear_dir(SaveManager.save_dir)
	SettingsManager.touch_controls = "off"
	SettingsManager.apply()
	await wait_frames(5)
	await start_new_game(0)
	_bind()
	TutorialManager.skip()
	WeatherManager.set_weather(Weather.Kind.CLEAR)
	_set_hour(10.0)
	for quest: QuestData in ContentRegistry.all_quests():  # everything before the story's last act
		if quest.order <= 11:  # up to and including the malasugi
			QuestManager.log.start(quest)
			QuestManager.log.finish(quest)
	for part_id: StringName in [&"boat_motor", &"boat_outrigger"]:
		BoatManager.install(&"bangka", ContentRegistry.get_item(part_id))
	ProgressionManager.add(maxi(0, Reputation.THRESHOLDS[3] - ProgressionManager.points))
	ProgressionManager.add_discovery(&"kawayan_fireflies")  # found long before anyone asked
	await wait_frames(4)

	# Mang Isko hands over the logbook.
	await _talk_and_close(&"MangIsko")
	check(QuestManager.log.get_state(&"q_talaan") == QuestLog.State.ACTIVE, "Mang Isko gives you Lolo's logbook")
	check("\n".join(QuestManager.tracker_lines()).contains("Lola Mercing"), "the tracker points to Lola Mercing")

	# Lola Mercing reads it and sets you the three lights.
	await _go(&"isla_verde", &"verde_north")
	await _talk_and_close(&"LolaMercing")
	_close_shop()
	check(QuestManager.is_done(&"q_talaan"), "Lola Mercing takes the logbook")
	check(QuestManager.log.get_state(&"q_tatlong_ilaw") == QuestLog.State.ACTIVE, "...and tells of three lights")
	var lights: QuestData = ContentRegistry.get_quest(&"q_tatlong_ilaw")
	check(QuestManager.log.get_progress(lights.id, 0) == 1, "the fireflies, seen before, already count")
	ProgressionManager.add_discovery(&"parola_lighthouse")
	check(QuestManager.log.get_progress(lights.id, 1) == 1, "the lighthouse counts")

	# The east route stays closed until Tatay Ramon shows the way.
	await _go(&"pulo_ng_parola", &"parola_north")
	var boat: Boat = _region.get_boat(&"bangka")
	if not boat.is_piloted():
		_region.player.global_position = boat.global_position + Vector2(0, -16)
		boat.board(_region.player)
		await wait_frames(4)
	boat.global_position = _travel_point(&"parola_east").global_position + Vector2(-16, 8)
	boat.reset_physics_interpolation()
	await wait_frames(6)
	check(boat.get_prompt().contains("Tatay Ramon"), "the east buoy needs Tatay Ramon (%s)" % boat.get_prompt())
	var dolphins: DiscoverySpot = _spot(&"parola_dolphins")
	boat.global_position = dolphins.global_position + Vector2(30, 0)
	boat.reset_physics_interpolation()
	await wait_until(func() -> bool: return dolphins.is_found(), 3.0)
	await _close_dialogue()
	check(QuestManager.log.is_complete(lights, QuestManager._inventories()), "all three lights found")
	check("\n".join(QuestManager.tracker_lines()).contains("Go to Tatay Ramon"), "then go to Tatay Ramon")
	var mooring: MooringPoint = _region.get_node("Docks/PuloNgParolaPantalan/Mooring0")
	boat.global_position = mooring.global_position + Vector2(6, 0)
	boat.reset_physics_interpolation()
	await wait_frames(6)
	await press(&"interact")
	await wait_until(func() -> bool: return _region.player.is_on_foot(), 4.0)
	await _talk_and_close(&"TatayRamon")
	_close_shop()
	check(QuestManager.is_done(&"q_tatlong_ilaw"), "Tatay Ramon reads the last line")
	check(QuestManager.log.get_state(&"q_bahura") == QuestLog.State.ACTIVE, "...and marks the way east")

	# Sail to the Reef of Light.
	await _sail_through(&"parola_east", &"bahura_ng_liwanag")
	check(_region.region_id == &"bahura_ng_liwanag", "sailed to Bahura ng Liwanag")
	check(AudioManager.current_music() == &"bahura", "the reef has its own music")
	await wait_frames(30)
	await screenshot("s_01_bahura_arrival")
	boat = _region.get_boat(&"bangka")
	var marker: DiscoverySpot = _spot(&"bahura_lolo_marker")
	boat.global_position = marker.global_position + Vector2(-40, 30)
	boat.reset_physics_interpolation()
	await wait_until(func() -> bool: return marker.is_found(), 3.0)
	check(marker.is_found(), "found Lolo's marker on the sandbar")
	await screenshot("s_02_lolo_marker")
	await _close_dialogue()
	mooring = _region.get_node("Docks/BahuraNgLiwanagPantalan/Mooring0")
	boat.global_position = mooring.global_position + Vector2(6, 0)
	boat.reset_physics_interpolation()
	await wait_frames(6)
	await press(&"interact")
	await wait_until(func() -> bool: return _region.player.is_on_foot(), 4.0)
	await _talk_and_close(&"ApoTala")
	check(QuestManager.is_done(&"q_bahura"), "met Apo Tala, the reef keeper")
	check(QuestManager.log.get_state(&"q_haring_liwanag") == QuestLog.State.ACTIVE, "she tells you of the King of Light")
	check(ProgressionManager.has_achievement(&"reef_of_light"), "achievement: Bahura ng Liwanag")

	# Night: the reef wakes up, and the King of Light bites more often while you look for it.
	var glow: ReefGlow = _region.get_node("Entities/ReefGlow1")
	check(glow.level() < 0.3, "the reef is quiet by day")
	_set_hour(22.0)
	await wait_until(func() -> bool: return glow.level() > 0.8, 6.0)
	check(glow.level() > 0.8, "the reef glows at night")
	_region.player.global_position = mooring.global_position + Vector2(-60, 40)
	_region.player.reset_physics_interpolation()
	await wait_frames(20)
	await screenshot("s_03_reef_glows")
	check(QuestManager.sought_species().has(&"haring_liwanag"), "the quest makes the King of Light easier to find")
	_catch(&"haring_liwanag", true)
	check(QuestManager.log.get_progress(&"q_haring_liwanag", 0) == 0, "keeping it doesn't count")
	_catch(&"haring_liwanag", false)
	check(QuestManager.log.get_progress(&"q_haring_liwanag", 0) == 1, "letting it go does")
	check(not QuestManager.sought_species().has(&"haring_liwanag"), "...and the boost ends")
	await _talk_and_close(&"ApoTala")
	check(QuestManager.is_done(&"q_haring_liwanag"), "Apo Tala sees the reef shine")
	check(QuestManager.log.get_state(&"q_pag_uwi") == QuestLog.State.ACTIVE, "...and sends you home")
	_set_hour(10.0)

	# Home: Mang Isko hears it all, and the ending rolls.
	await _go(&"barangay_baybay", &"baybay_south")
	var ending: EndingScreen = _game.ending_screen
	await _talk_to(&"MangIsko")
	await wait_frames(4)
	check(not ending.playing, "the ending waits for Mang Isko to finish talking")
	for i: int in 12:
		if ending.playing:
			break
		await press(&"interact")
		await wait_frames(4)
	check(QuestManager.is_done(&"q_pag_uwi"), "the story is complete")
	check(ending.playing and get_tree().paused, "the ending plays, and the world waits")
	check(AudioManager.current_music() == &"ending", "to the ending theme")
	await wait_frames(150)
	check(AudioManager.current_music() == &"ending", "the ending theme keeps playing through the epilogue")
	await screenshot("s_04_epilogue")
	for i: int in EndingScreen.EPILOGUE.size() + 1:  # fast-forward the epilogue, a line at a time
		ending._process(EndingScreen.LINE_TIME)
	ending._process(8.0)
	await wait_frames(2)
	check(ending.stage == &"credits", "then the credits roll")
	var credits: Control = ending.find_child("Credits", true, false)
	check(credits.visible and get_viewport().get_visible_rect().intersects(credits.get_global_rect()),
			"the credits are on screen (%s)" % credits.get_global_rect())
	var line: Control = credits.get_child(3)
	check(get_viewport().get_visible_rect().encloses(line.get_global_rect()),
			"a credit line is in view (%s)" % line.get_global_rect())
	await screenshot("s_05_credits")
	(ending.find_child("Skip", true, false) as Button).pressed.emit()
	await wait_frames(20)
	check(ending.stage == &"end", "Skip jumps to the end")
	await screenshot("s_06_the_end")
	(ending.find_child("KeepFishing", true, false) as Button).pressed.emit()
	await wait_frames(10)
	check(not ending.playing and not get_tree().paused, "Keep fishing returns to the game")
	check(AudioManager.current_music() != &"ending", "the island's music comes back")
	check(ProgressionManager.has_achievement(&"story_complete"), "achievement: Apo ng Dagat")

	# It's remembered and never replays.
	check(SaveManager.save_game(0), "save")
	check(await continue_game(0), "load")
	_bind()
	check(QuestManager.is_done(&"q_pag_uwi"), "the finished story survives a reload")
	await _talk_and_close(&"MangIsko")
	check(not (_game.ending_screen as EndingScreen).playing, "talking to Mang Isko again doesn't replay it")
	clear_dir(SaveManager.save_dir)


func _go(region_id: StringName, point_id: StringName) -> void:
	await _game.travel_to(region_id, point_id)
	await wait_until(func() -> bool: return GameManager.current_region_id == region_id, 8.0)
	await wait_until(func() -> bool: return GameManager.is_gameplay_input_allowed(), 8.0)
	_bind()
	await _ashore()


## Docks at the island's pier and steps off the boat.
func _ashore() -> void:
	var boat: Boat = _region.get_boat(&"bangka")
	if boat == null or not boat.is_piloted():
		return
	var mooring: MooringPoint = _region.find_children("Mooring0", "MooringPoint", true, false)[0]
	boat.global_position = mooring.global_position + Vector2(6, 0)
	boat.reset_physics_interpolation()
	await wait_frames(6)
	await press(&"interact")
	await wait_until(func() -> bool: return _region.player.is_on_foot(), 4.0)
	await wait_frames(4)


func _close_shop() -> void:
	var shop: ShopMenu = _game.get_node("%ShopMenu")
	if shop.is_open():
		shop.close()
	await wait_frames(2)


## The story's speeches are long: keep pressing until the box is gone.
func _close_dialogue() -> void:
	for i: int in 40:
		if GameManager.is_gameplay_input_allowed():
			return
		await press(&"interact")
		await wait_frames(4)
