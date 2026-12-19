extends "res://tests/integration/test_phase4_world.gd"
## Life in the islands (v0.6): cooking, and — as they land — the fiesta,
## friendships, the house, a pet, Lawa ng Ulap and bigger boats.
##
##   godot --path . --rendering-driver opengl3 res://tests/integration/life.tscn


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
	_set_hour(9.0)
	await _cooking()
	await _fiesta()
	await _friends()
	await _house()
	await _pet()
	await _ulap()
	await _boats()
	await _lolo_rod()
	clear_dir(SaveManager.save_dir)


# --- Cooking ---------------------------------------------------------------------

func _cooking() -> void:
	var kalan: Kalan = null
	for node: Node in _region.get_node("InfoPoints").get_children():
		if node is Kalan:
			kalan = node
	check(kalan != null, "a kalan stands beside your house")
	var stove: Node = _region.find_child("Kalan*", true, false)
	check(stove != null and stove is Node2D, "and you can see it")
	var shop: ShopMenu = _game.get_node("%ShopMenu")
	EconomyManager.wallet.deposit(200)
	await _talk_to(&"AteLiza")
	await _close_dialogue()
	await wait_until(func() -> bool: return shop.is_open(), 2.0)
	check(shop.is_open(), "Ate Liza's store opens")
	shop._switch_tab(ShopMenu.Tab.BUY)
	var rows: Array = shop.get_rows().map(func(row: Dictionary) -> StringName:
		return (row["item"] as ItemData).id if row.get("item") != null else &"")
	check(rows.has(&"kamatis") and rows.has(&"sampalok"), "she sells ingredients (%s)" % [rows])
	await _buy(shop, &"kamatis")
	await _buy(shop, &"sampalok")
	check(InventoryManager.bag.count_item(&"kamatis") >= 1 and InventoryManager.bag.count_item(&"sampalok") >= 1,
			"bought tomato and tamarind")
	shop.close()
	await wait_frames(3)
	for i: int in 2:
		_catch(&"galunggong")

	var player: Player = _region.player
	player.global_position = kalan.global_position + Vector2(0, 14)
	player.reset_physics_interpolation()
	player.face(Vector2.UP)
	await wait_frames(8)
	check((_hud().find_child("PromptLabel", true, false) as Label).text.contains("Cook"),
			"the kalan offers to cook")
	await press(&"interact")
	await wait_frames(6)
	var menu: CookingMenu = _game.cooking_menu
	check(menu.is_open() and get_tree().paused, "the cooking screen opens and the world waits")
	var index: int = CookingManager.all_dishes().find(ContentRegistry.get_item(&"sinigang_na_isda"))
	menu.select(index)
	await wait_frames(3)
	var cook: Button = menu.find_child("CookButton", true, false)
	check(not cook.disabled, "you have everything for sinigang")
	await screenshot("l_01_cooking")
	cook.pressed.emit()
	await wait_frames(3)
	check(InventoryManager.bag.count_item(&"sinigang_na_isda") == 1, "cooked a sinigang")
	check(InventoryManager.bag.fish_count() == 0, "the two galunggong went into the pot")
	var reel_before: float = InventoryManager.get_fishing_stats().reel_power
	(menu.find_child("EatButton", true, false) as Button).pressed.emit()
	await wait_frames(3)
	check(CookingManager.active_meal() != null and CookingManager.active_meal().id == &"sinigang_na_isda",
			"ate the sinigang")
	check(InventoryManager.get_fishing_stats().reel_power > reel_before, "stronger arms while it lasts")
	await screenshot("l_02_ate")
	menu.close()
	await wait_frames(4)
	var badge: Control = _hud().find_child("MealBadge", true, false)
	check(badge.visible and (badge.find_child("MealLabel", true, false) as Label).text.begins_with("Sinigang"),
			"the HUD shows the meal and its time left")
	await screenshot("l_03_meal_badge")
	check(SaveManager.save_game(0), "save")
	CookingManager.reset()
	check(await continue_game(0), "load")
	_bind()
	check(CookingManager.active_meal() != null, "the meal is still with you after loading")
	_set_hour(TimeManager.get_hour_float() + 6.5)
	await wait_frames(4)
	check(CookingManager.active_meal() == null, "and it wears off after six hours")


func _hud() -> Control:
	return _game.find_child("HUD", true, false)


# --- Fiesta --------------------------------------------------------------------

func _fiesta() -> void:
	var start_day: int = TimeManager.get_day()
	var day: int = FiestaManager.next_fiesta_day()
	if day == start_day:
		day += FiestaManager.EVERY_DAYS
	TimeManager.total_minutes = (day - 1) * TimeManager.MINUTES_PER_DAY + 8 * 60.0
	TimeManager.day_changed.emit(day)
	TimeManager.minute_changed.emit(TimeManager.total_minutes)
	await wait_frames(40)
	var bunting: Node2D = _region.find_child("Bunting1", true, false)
	check(bunting != null and bunting.visible, "banderitas go up on fiesta day")
	check(AudioManager.current_music() == &"fiesta", "the fiesta music plays")
	var elena: NPC = _region.get_node("Entities/KapitanaElena")
	var money: int = EconomyManager.get_money()
	await _talk_and_close(&"KapitanaElena")
	check(FiestaManager.is_registered() and EconomyManager.get_money() == money - FiestaManager.ENTRY_FEE,
			"Kapitana Elena signs you up for the Paligsahan")
	_region.player.global_position = Vector2(33 * 16, 13 * 16)
	_region.player.reset_physics_interpolation()
	await wait_frames(20)
	await screenshot("l_04_fiesta")
	_catch(&"tanigue", false, 1.0)
	check(FiestaManager.best_species == &"tanigue", "a big tanigue counts for the tournament")
	_set_hour(17.5)
	await _talk_and_close(&"KapitanaElena")
	check(FiestaManager.claimed_day == day, "the results are announced after 5 PM")
	check(FiestaManager.place() == 1 and InventoryManager.bag.count_item(&"tropeo_ginto") == 1,
			"first place wins the gold trophy")
	check(ProgressionManager.has_achievement(&"fiesta_champion"), "achievement: Kampeon ng Pista")
	TimeManager.total_minutes += TimeManager.MINUTES_PER_DAY
	TimeManager.minute_changed.emit(TimeManager.total_minutes)
	await wait_frames(4)
	check(not bunting.visible and elena.is_around(), "the bunting comes down the next day")


# --- Friendships -------------------------------------------------------------------

func _friends() -> void:
	_set_hour(10.0)
	await wait_frames(4)
	InventoryManager.bag.add_item(&"paksiw_na_isda", 1)
	var isko: NPC = _region.get_node("Entities/MangIsko")
	await _talk_and_close(&"MangIsko")
	check(FriendshipManager.points(&"mang_isko") >= FriendshipManager.TALK_POINTS, "a chat with Mang Isko counts")
	var before: int = FriendshipManager.points(&"mang_isko")
	_region.player.global_position = isko.global_position + Vector2(-14, 0)
	await wait_frames(4)
	_game.open_inventory()
	await wait_frames(3)
	var menu: InventoryMenu = _game.get_node("%InventoryMenu")
	for slot: SlotButton in menu.bag_grid.get_children():
		if slot.stack != null and slot.stack.item_id == &"paksiw_na_isda":
			slot.grab_focus()
			await wait_frames(1)
			break
	var give: Button = menu.find_child("GiveButton", true, false)
	check(give.visible and give.text == "Give to Mang Isko", "the bag offers to give it to Mang Isko (%s)" % give.text)
	await screenshot("l_05_give")
	give.pressed.emit()
	await wait_frames(6)
	check(not menu.is_open() and not GameManager.is_gameplay_input_allowed(), "he answers")
	check(FriendshipManager.points(&"mang_isko") == before + 80, "he loves paksiw (+80)")
	await screenshot("l_06_loved_it")
	await _close_dialogue()
	_game.open_journal(JournalMenu.Tab.FRIENDS)
	await wait_frames(4)
	var text: Label = _game.journal_menu.find_child("FriendsText", true, false)
	check(text != null and text.text.contains("Mang Isko") and text.text.contains("♡"), "the journal lists friends")
	await screenshot("l_07_journal_friends")
	_game.journal_menu.close()
	await wait_frames(3)


# --- House -------------------------------------------------------------------------

func _house() -> void:
	_set_hour(10.0)
	var shelf: TrophyShelf = null
	for node: Node in _region.get_node("InfoPoints").get_children():
		if node is TrophyShelf:
			shelf = node
	check(shelf != null and not shelf.visible, "no trophy shelf at the old hut")
	var home_sprite: Sprite2D = _region.find_child("PlayerHome", true, false).get_node("Sprite")
	check(home_sprite.texture.resource_path.ends_with("nipa_hut.png"), "it starts as Lolo's bahay kubo")
	ProgressionManager.add(maxi(0, Reputation.THRESHOLDS[4] - ProgressionManager.points))
	EconomyManager.wallet.deposit(6000)
	for item_id: StringName in [&"kawayan", &"lubid", &"matigas_na_kahoy", &"alambre"]:
		InventoryManager.bag.add_item(item_id, 10)
	var shop: ShopMenu = _game.get_node("%ShopMenu")
	await _talk_to(&"MangTomas")
	await _close_dialogue()
	await wait_until(func() -> bool: return shop.is_open(), 2.0)
	check(shop._tab_buttons[ShopMenu.Tab.HOUSE].visible, "Mang Tomas's workshop has a House tab")
	shop._switch_tab(ShopMenu.Tab.HOUSE)
	await wait_frames(2)
	shop.select_row(0)
	await wait_frames(2)
	await screenshot("l_08_house_tab")
	shop.action_button.pressed.emit()
	await wait_frames(3)
	check(HouseManager.level == 1, "he builds the porch")
	shop.select_row(1)
	await wait_frames(2)
	shop.action_button.pressed.emit()
	await wait_frames(3)
	check(HouseManager.level == 2, "then the bahay na bato")
	shop.close()
	await wait_frames(4)
	check(home_sprite.texture.resource_path.ends_with("house_bato.png"), "the house looks the part")
	check(InventoryManager.bag.size() == InventoryManager.BAG_SIZE + 8, "the bag holds 8 more things")
	check(shelf.visible, "a trophy shelf stands by the door")
	var trophies: int = InventoryManager.bag.count_item(&"tropeo_ginto")
	_region.player.global_position = shelf.global_position + Vector2(0, 12)
	_region.player.reset_physics_interpolation()
	_region.player.face(Vector2.UP)
	await wait_frames(8)
	await press(&"interact")
	await wait_frames(6)
	check(HouseManager.trophies.size() == trophies and trophies > 0, "the fiesta trophy goes on the shelf")
	await _close_dialogue()
	_region.player.global_position = shelf.global_position + Vector2(40, 40)
	await wait_frames(20)
	await screenshot("l_09_bahay_na_bato")
	check(ProgressionManager.has_achievement(&"bahay_na_bato"), "achievement: Bahay na Bato")
	check(SaveManager.save_game(0), "save")
	check(await continue_game(0), "load")
	_bind()
	var reloaded: Sprite2D = _region.find_child("PlayerHome", true, false).get_node("Sprite")
	await wait_frames(4)
	check(HouseManager.level == 2 and reloaded.texture.resource_path.ends_with("house_bato.png"),
			"the stone house is still there after loading")


# --- Pet --------------------------------------------------------------------------

func _pet() -> void:
	_set_hour(9.0)
	await wait_frames(4)
	var pet: Pet = _region.find_child("Bantay", true, false)
	check(pet != null and pet.stray, "a stray puppy waits by Aling Rosa's stall")
	for day: int in 3:
		for i: int in 2:
			_catch(&"galunggong")
		var player: Player = _region.player
		player.global_position = pet.global_position + Vector2(-12, 0)
		player.reset_physics_interpolation()
		player.face(Vector2.RIGHT)
		await wait_frames(8)
		await press(&"interact")
		await wait_frames(4)
		if day == 0:
			await screenshot("l_10_stray")
		await _close_dialogue()
		check(PetManager.feedings == day + 1, "fed the puppy on day %d" % (day + 1))
		if day < 2:
			TimeManager.total_minutes += TimeManager.MINUTES_PER_DAY
			TimeManager.minute_changed.emit(TimeManager.total_minutes)
			await wait_frames(4)
	check(PetManager.adopted and not pet.stray, "Bantay comes home with you")
	check(ProgressionManager.has_achievement(&"bantay"), "achievement: Si Bantay")
	var player: Player = _region.player
	player.global_position += Vector2(90, 0)
	player.reset_physics_interpolation()
	await wait_frames(60)
	check(pet.global_position.distance_to(player.global_position) < 40.0, "he trots after you")
	PetManager.on_bite()
	await wait_frames(2)
	check(String(pet.get_node("Sprite").animation).begins_with("bark"), "he barks when a fish bites")
	await screenshot("l_11_bantay_follows")
	await _game.travel_to(&"isla_verde", &"verde_north")
	await wait_until(func() -> bool: return GameManager.current_region_id == &"isla_verde", 8.0)
	await wait_until(func() -> bool: return GameManager.is_gameplay_input_allowed(), 8.0)
	_bind()
	var verde_pet: Pet = _region.find_child("Bantay", true, false)
	check(verde_pet != null and not verde_pet.visible, "he rides along in the bangka")
	var boat: Boat = _region.get_boat(&"bangka")
	var mooring: MooringPoint = _region.find_children("Mooring0", "MooringPoint", true, false)[0]
	boat.global_position = mooring.global_position + Vector2(6, 0)
	boat.reset_physics_interpolation()
	await wait_frames(6)
	await press(&"interact")
	await wait_until(func() -> bool: return _region.player.is_on_foot(), 4.0)
	await wait_frames(30)
	check(verde_pet.visible and verde_pet.global_position.distance_to(_region.player.global_position) < 60.0,
			"and hops out with you on Isla Verde")
	await screenshot("l_12_bantay_verde")
	check(SaveManager.save_game(0), "save")
	check(await continue_game(0), "load")
	_bind()
	check(PetManager.adopted and _region.find_child("Bantay", true, false) != null, "Bantay is still yours after loading")


# --- Lawa ng Ulap --------------------------------------------------------------------

func _ulap() -> void:
	_set_hour(10.0)
	WeatherManager.set_weather(Weather.Kind.CLEAR)
	BoatManager.install(&"bangka", ContentRegistry.get_item(&"boat_motor"))
	ProgressionManager.add(maxi(0, Reputation.THRESHOLDS[4] - ProgressionManager.points))
	await _game.travel_to(&"isla_ng_kawayan", &"kawayan_west")
	await wait_until(func() -> bool: return GameManager.current_region_id == &"isla_ng_kawayan", 8.0)
	await wait_until(func() -> bool: return GameManager.is_gameplay_input_allowed(), 8.0)
	_bind()
	await _sail_through(&"kawayan_east", &"lawa_ng_ulap")
	check(_region.region_id == &"lawa_ng_ulap", "sailed east to Lawa ng Ulap")
	await wait_frames(40)
	check(AudioManager.current_music() == &"ulap", "the lake has its own music")
	var mist: Mist = _region.get_node("Entities/Mist")
	_set_hour(5.5)
	await wait_until(func() -> bool: return mist.density() > 0.7, 8.0)
	check(mist.density() > 0.7, "thick mist at dawn")
	await screenshot("l_13_ulap_dawn")
	var mooring: MooringPoint = _region.find_children("Mooring0", "MooringPoint", true, false)[0]
	var boat: Boat = _region.get_boat(&"bangka")
	boat.global_position = mooring.global_position + Vector2(6, 0)
	boat.reset_physics_interpolation()
	await wait_frames(6)
	await press(&"interact")
	await wait_until(func() -> bool: return _region.player.is_on_foot(), 4.0)
	_set_hour(9.0)
	await _talk_and_close(&"LoloAmbo")
	check(QuestManager.log.get_state(&"q_ayungin") == QuestLog.State.ACTIVE, "Lolo Ambo asks for five ayungin")
	for i: int in 5:
		_catch(&"ayungin")
	await _talk_and_close(&"LoloAmbo")
	check(QuestManager.is_done(&"q_ayungin"), "sinigang na ayungin for Lolo Ambo")
	var canoe: DiscoverySpot = _spot(&"ulap_lumang_bangka")
	_region.player.global_position = canoe.global_position + Vector2(-16, 0)
	_region.player.reset_physics_interpolation()
	await wait_until(func() -> bool: return canoe.is_found(), 3.0)
	check(canoe.is_found(), "found the old dugout by the lake")
	await _close_dialogue()
	_set_hour(13.0)
	await wait_until(func() -> bool: return mist.density() < 0.3, 10.0)
	_region.player.global_position = canoe.global_position + Vector2(-90, 10)
	_region.player.reset_physics_interpolation()
	await wait_frames(30)
	await screenshot("l_14_ulap_noon")
	check(mist.density() < 0.3, "by noon the mist has lifted")


# --- Bigger boats ---------------------------------------------------------------------

func _boats() -> void:
	_set_hour(10.0)
	WeatherManager.set_weather(Weather.Kind.CLEAR)
	await _game.travel_to(&"barangay_baybay", &"baybay_south")
	await wait_until(func() -> bool: return GameManager.current_region_id == &"barangay_baybay", 8.0)
	await wait_until(func() -> bool: return GameManager.is_gameplay_input_allowed(), 8.0)
	_bind()
	var boat: Boat = _region.get_boat(&"bangka")
	if boat.is_piloted():
		var mooring: MooringPoint = _region.get_node("Docks/Pantalan/Mooring0")
		boat.global_position = mooring.global_position + Vector2(6, 0)
		boat.reset_physics_interpolation()
		await wait_frames(6)
		await press(&"interact")
		await wait_until(func() -> bool: return _region.player.is_on_foot(), 4.0)
	ProgressionManager.add(maxi(0, Reputation.THRESHOLDS[7] - ProgressionManager.points))
	EconomyManager.wallet.deposit(25000)
	var shop: ShopMenu = _game.get_node("%ShopMenu")
	await _talk_to(&"Junjun")
	await _close_dialogue()
	await wait_until(func() -> bool: return shop.is_open(), 2.0)
	shop._switch_tab(ShopMenu.Tab.BUY)
	await wait_frames(2)
	await _buy(shop, &"boat_lantsa")
	check(BoatManager.look(&"bangka") == &"lantsa", "Junjun builds you a lantsa")
	await screenshot("l_15_boat_shop")
	shop.close()
	await wait_frames(4)
	check(boat.sprite.sprite_frames.resource_path.ends_with("lantsa_frames.tres"), "the lantsa waits at the pantalan")
	var player: Player = _region.player
	player.global_position = boat.global_position + Vector2(0, -16)
	boat.board(player)
	await wait_frames(4)
	send_action(&"move_down", true)
	await wait_frames(150)  # 2.5 s under way, heading out to sea
	var speed: float = boat.velocity.length()
	send_action(&"move_down", false)
	check(speed > boat.max_speed * 1.3, "she's fast: %.0f px/s (a paddled bangka tops out at %.0f)" % [speed,
		boat.max_speed])
	await screenshot("l_16_lantsa")
	BoatManager.install(&"bangka", ContentRegistry.get_item(&"boat_basnig"))
	await wait_frames(3)
	check(boat.sprite.sprite_frames.resource_path.ends_with("basnig_frames.tres"), "and later, a deep-sea basnig")
	check(ProgressionManager.has_achievement(&"kapitan"), "achievement: Kapitan")
	await hold(&"move_right", 40)
	await screenshot("l_17_basnig")
	check(SaveManager.save_game(0), "save")
	check(await continue_game(0), "load")
	_bind()
	await wait_frames(4)
	var reloaded: Boat = _region.get_boat(&"bangka")
	check(BoatManager.tier(&"bangka") == 2 and reloaded.sprite.sprite_frames.resource_path.ends_with("basnig_frames.tres"),
			"the basnig is still yours after loading")


# --- Lolo's rod -------------------------------------------------------------------------

func _lolo_rod() -> void:
	_set_hour(10.0)
	for quest: QuestData in ContentRegistry.all_quests():  # up to the relit lighthouse
		if quest.order <= 9 and not QuestManager.is_done(quest.id):
			QuestManager.log.start(quest)
			QuestManager.log.finish(quest)
	var boat: Boat = _region.get_boat(&"bangka")
	if boat.is_piloted():  # the last section left you aboard the basnig
		boat.global_position = _region.get_node("Docks/Pantalan/Mooring0").global_position + Vector2(6, 0)
		boat.reset_physics_interpolation()
		await wait_frames(6)
		await press(&"interact")
		await wait_until(func() -> bool: return _region.player.is_on_foot(), 4.0)
	await _talk_and_close(&"MangIsko")
	check(QuestManager.log.get_state(&"q_bingwit") == QuestLog.State.ACTIVE, "Mang Isko brings out Lolo's cracked rod")
	InventoryManager.bag.add_item(&"matigas_na_kahoy", 3)
	InventoryManager.bag.add_item(&"lubid", 3)
	var shop: ShopMenu = _game.get_node("%ShopMenu")
	await _talk_and_close(&"MangTomas")
	if shop.is_open():
		shop.close()
	await wait_frames(3)
	check(QuestManager.is_done(&"q_bingwit") and InventoryManager.bag.count_item(&"rod_lolo") == 1,
			"Mang Tomas mends it and hands it over")
	check(InventoryManager.equip(&"rod_lolo") == "", "you can fish with it")
	check(InventoryManager.get_fishing_stats().summary().contains("Legends x3"), "legendary fish bite 3x as often")
	_game.open_inventory()
	await wait_frames(3)
	var menu: InventoryMenu = _game.get_node("%InventoryMenu")
	var rod_slot: SlotButton = menu.find_child("RodSlot", true, false)
	if rod_slot != null:
		rod_slot.grab_focus()
	await wait_frames(2)
	await screenshot("l_18_lolo_rod")
	menu.close()
	await wait_frames(3)
