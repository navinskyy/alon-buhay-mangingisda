extends IntegrationTest
## End-to-end Phase 3 economy playthrough: market, orders, shops, crafting,
## equipment, reputation, a new day and saving.
##
##   godot --headless --path . res://tests/integration/phase3_economy.tscn

var _game: Node
var _region: Region
var _shop: ShopMenu
var _rng := RandomNumberGenerator.new()


func run() -> void:
	SaveManager.save_dir = "user://test_saves"
	clear_dir(SaveManager.save_dir)
	SettingsManager.touch_controls = "off"
	SettingsManager.apply()
	_rng.seed = 314
	await wait_frames(5)
	await start_new_game(0)
	_bind()
	TimeManager.advance(3 * 60)  # 9 AM: every shop is open (Mang Tomas opens at 7)
	WeatherManager.set_weather(Weather.Kind.CLEAR)

	check(EconomyManager.get_money() == 100, "start with ₱100")
	check(EconomyManager.order_board.orders.size() == OrderBoard.ORDERS_PER_DAY, "day 1 has orders posted")
	check(EconomyManager.market.featured != &"", "a fish of the day is picked")
	check(ProgressionManager.points == 0 and ProgressionManager.get_level() == 0, "start at reputation 0")

	# --- Aling Rosa's fish stall: sell -----------------------------------------
	for species_id: StringName in [&"bangus", &"bangus", &"galunggong", &"tilapia"]:
		InventoryManager.bag.add_fish(_make_fish(species_id, 0.5))
	await _talk_to(&"AlingRosa")
	check(_shop.is_open() and get_tree().paused, "talking to Aling Rosa opens her stall")
	check(_shop.shop.id == &"palengke", "it's the fish market")
	check(_tab_visible("Sell") and _tab_visible("Orders") and not _tab_visible("Buy") and not _tab_visible("Craft"),
			"the market shows Sell and Orders tabs")
	check(_shop.get_rows().size() == 4, "all 4 fish are listed for sale (%d)" % _shop.get_rows().size())
	await screenshot("p3_01_market_sell")
	var bangus_row: int = _find_row(_is_fish_row.bind(&"bangus"))
	var price: int = int(_shop.get_rows()[bangus_row]["price"])
	var demand_before: float = EconomyManager.market.get_demand(&"bangus")
	_shop.select_row(bangus_row)
	_shop.action_button.pressed.emit()
	await wait_frames(2)
	check(EconomyManager.get_money() == 100 + price, "selling a bangus pays %s" % Wallet.format_pesos(price))
	check(EconomyManager.market.get_demand(&"bangus") < demand_before, "selling lowers bangus demand")
	check(InventoryManager.bag.fish_count() == 3, "the sold fish leaves the bag")
	check(EconomyManager.transactions.back()["kind"] == "sell", "the sale is logged")

	_shop.sell_all_button.pressed.emit()
	await wait_frames(2)
	check(InventoryManager.bag.fish_count() == 0, "sell all empties the bag of fish")

	# --- Orders ---------------------------------------------------------------------
	_switch_tab("Orders")
	await wait_frames(2)
	var order: Dictionary = EconomyManager.order_board.orders[0]
	_shop.select_row(0)
	check(_shop.action_button.disabled, "can't deliver without the right fish")
	var wanted: FishData = ContentRegistry.get_fish(StringName(order["species"]))
	for i: int in int(order["count"]):
		InventoryManager.bag.add_fish(_make_fish(wanted.id, 1.0))
	_switch_tab("Orders")
	_shop.select_row(0)
	await wait_frames(2)
	check(not _shop.action_button.disabled, "deliver enabled with the right fish")
	await screenshot("p3_02_orders")
	var money_before_order: int = EconomyManager.get_money()
	var rep_before: int = ProgressionManager.points
	_shop.action_button.pressed.emit()
	await wait_frames(2)
	check(EconomyManager.get_money() == money_before_order + int(order["reward"]), "order pays its reward")
	check(ProgressionManager.points == rep_before + int(order["reputation"]), "order adds reputation")
	check(EconomyManager.order_board.get_order(int(order["id"])).is_empty(), "delivered order is removed")

	_shop.close_button.pressed.emit()
	await wait_frames(2)
	check(not _shop.is_open() and not get_tree().paused, "the stall closes")

	# --- Ate Liza: buy bait, sell shells ---------------------------------------------------
	EconomyManager.earn(500)
	InventoryManager.bag.add_item(&"kabibe", 2)
	await _talk_to(&"AteLiza")
	check(_shop.shop.id == &"sari_sari" and _tab_visible("Buy") and _tab_visible("Sell"), "Ate Liza's store opens")
	_switch_tab("Buy")
	var hipon_row: int = _find_row(_is_item_row.bind(&"bait_hipon"))
	_shop.select_row(hipon_row)
	for i: int in 4:
		_shop.plus_button.pressed.emit()
	check(_highlighted_row() == hipon_row, "the highlighted row matches the details after switching tabs")
	check(_pressed_tabs() == ["Buy"], "only the Buy tab is highlighted (%s)" % [_pressed_tabs()])
	await screenshot("p3_03_sari_sari")
	var money_before_buy: int = EconomyManager.get_money()
	var hipon_before: int = InventoryManager.bag.count_item(&"bait_hipon")
	_shop.action_button.pressed.emit()
	await wait_frames(2)
	check(InventoryManager.bag.count_item(&"bait_hipon") == hipon_before + 5, "bought 5 hipon")
	check(EconomyManager.get_money() == money_before_buy - 30, "paid ₱30 for 5 hipon")
	var pusit_row: int = _find_row(_is_item_row.bind(&"bait_pusit"))
	check(ProgressionManager.get_level() >= 1 or _shop.get_rows()[pusit_row].get("locked", false),
			"squid is locked until reputation level 1")
	_switch_tab("Sell")
	_shop.select_row(0)
	_shop.plus_button.pressed.emit()
	var money_before_shells: int = EconomyManager.get_money()
	_shop.action_button.pressed.emit()
	await wait_frames(2)
	check(EconomyManager.get_money() == money_before_shells + 16 and InventoryManager.bag.count_item(&"kabibe") == 0,
			"sold 2 shells to Ate Liza for ₱16")
	_shop.close()
	await wait_frames(2)

	# --- Mang Tomas: buy materials, craft, locked items ----------------------------------------
	await _talk_to(&"MangTomas")
	check(_shop.shop.id == &"workshop" and _tab_visible("Buy") and _tab_visible("Craft"), "Mang Tomas's workshop opens")
	_switch_tab("Buy")
	for item_id: StringName in [&"kawayan", &"yantok", &"lubid"]:
		_shop.select_row(_find_row(_is_item_row.bind(item_id)))
		_shop.plus_button.pressed.emit()
		if item_id == &"lubid":
			for i: int in 3:
				_shop.plus_button.pressed.emit()
		_shop.action_button.pressed.emit()
		await wait_frames(1)
	check(InventoryManager.bag.count_item(&"kawayan") == 2 and InventoryManager.bag.count_item(&"lubid") == 5,
			"bought rod materials")
	var fiberglass_row: int = _find_row(_is_item_row.bind(&"rod_fiberglass"))
	_shop.select_row(fiberglass_row)
	check(_shop.action_button.disabled, "fiberglass rod is locked below reputation level 3")
	_switch_tab("Craft")
	var rod_row: int = _find_row(_is_recipe_row.bind(&"rod_yantok"))
	if ProgressionManager.get_level() < 1:
		_shop.select_row(rod_row)
		check(_shop.action_button.disabled, "rattan rod needs reputation level 1")
		ProgressionManager.add(Reputation.THRESHOLDS[1] - ProgressionManager.points)
		_switch_tab("Craft")
	_shop.select_row(rod_row)
	await wait_frames(2)
	check(not _shop.action_button.disabled, "can craft the rattan rod at level 1")
	await screenshot("p3_04_workshop_craft")
	var money_before_craft: int = EconomyManager.get_money()
	_shop.action_button.pressed.emit()
	await wait_frames(2)
	check(InventoryManager.bag.count_item(&"rod_yantok") == 1, "crafted a rattan rod")
	check(InventoryManager.bag.count_item(&"kawayan") == 0 and InventoryManager.bag.count_item(&"lubid") == 3,
			"crafting used the materials")
	check(EconomyManager.get_money() == money_before_craft - 60, "paid Mang Tomas ₱60 for the work")
	var line_row: int = _find_row(_is_recipe_row.bind(&"line_abaca"))
	_shop.select_row(line_row)
	_shop.action_button.pressed.emit()
	await wait_frames(2)
	check(InventoryManager.bag.count_item(&"line_abaca") == 1, "crafted an abaca line")
	_shop.close()
	await wait_frames(2)

	# --- Equip gear ----------------------------------------------------------------------------
	var base_stats: FishingStats = InventoryManager.get_fishing_stats()
	await press(&"open_inventory")
	await wait_frames(3)
	var menu: InventoryMenu = _game.get_node("%InventoryMenu")
	check(menu.is_open(), "inventory opens")
	for item_id: StringName in [&"rod_yantok", &"line_abaca"]:
		for slot: SlotButton in menu.bag_grid.get_children():
			if slot.stack != null and slot.stack.item_id == item_id:
				slot.grab_focus()
				await wait_frames(1)
				break
		check(menu.equip_button.visible, "equip button shown for %s" % item_id)
		menu.equip_button.pressed.emit()
		await wait_frames(2)
	check(InventoryManager.equipped_rod == &"rod_yantok", "rattan rod equipped")
	check(InventoryManager.bag.count_item(&"rod_kawayan") == 1, "the bamboo rod goes back into the bag")
	check(InventoryManager.get_gear(GearData.Slot.LINE) != null, "abaca line equipped")
	var stats: FishingStats = InventoryManager.get_fishing_stats()
	check(stats.cast_distance > base_stats.cast_distance and stats.max_weight_kg >= base_stats.max_weight_kg + 6.0,
			"gear improves fishing stats (%s)" % stats.summary())
	await screenshot("p3_05_inventory_gear")
	await press(&"open_inventory")
	await wait_frames(3)

	# --- Debris: sometimes the sea gives you materials ----------------------------------------------
	var fishing: FishingController = _game.get_node("%Fishing")
	var mooring: MooringPoint = _region.get_node("Docks/Pantalan/Mooring0")
	_region.player.global_position = mooring.get_landing_position()
	_region.player.face(Vector2.LEFT)
	await wait_frames(20)
	send_action(&"cast", true)
	await wait_frames(30)
	send_action(&"cast", false)
	await wait_until(func() -> bool: return fishing.state == FishingController.State.WAITING, 3.0)
	check(fishing.state == FishingController.State.WAITING, "cast from the dock")
	fishing._debris = &"kabibe"
	await wait_until(func() -> bool: return fishing.state == FishingController.State.BITE, 15.0)
	await press(&"cast")
	await wait_frames(3)
	check(InventoryManager.bag.count_item(&"kabibe") == 1 and fishing.state == FishingController.State.IDLE,
			"a debris bite lands a shell without the minigame")

	# --- A new day -------------------------------------------------------------------------------
	var sold_demand: float = EconomyManager.market.get_demand(&"bangus")
	var featured_day: int = EconomyManager.market.day
	TimeManager.advance(TimeManager.MINUTES_PER_DAY)
	await wait_frames(2)
	check(EconomyManager.market.day == featured_day + 1, "the market opens a new day")
	check(EconomyManager.market.get_demand(&"bangus") > sold_demand or sold_demand >= 1.0, "demand recovers overnight")
	check(EconomyManager.order_board.orders.size() >= OrderBoard.ORDERS_PER_DAY, "new orders are posted")

	# --- Save and load ---------------------------------------------------------------------------
	var money: int = EconomyManager.get_money()
	var points: int = ProgressionManager.points
	var orders: String = JSON.stringify(EconomyManager.order_board.orders)
	var market: String = JSON.stringify(EconomyManager.market.to_dict())
	check(SaveManager.save_game(0), "save")
	EconomyManager.earn(999)
	ProgressionManager.add(50)
	InventoryManager.equipped_rod = &"rod_kawayan"
	check(await continue_game(0), "load")
	_bind()
	check(EconomyManager.get_money() == money, "money restored")
	check(ProgressionManager.points == points, "reputation restored")
	check(InventoryManager.equipped_rod == &"rod_yantok" and InventoryManager.get_gear(GearData.Slot.LINE) != null,
			"equipment restored")
	check(JSON.stringify(EconomyManager.order_board.orders) == orders, "orders restored")
	check(JSON.stringify(EconomyManager.market.to_dict()) == market, "market restored")
	check(int(SaveManager.get_slot_summary(0)["reputation_level"]) == ProgressionManager.get_level(),
			"slot summary shows the reputation level")

	clear_dir(SaveManager.save_dir)


# --- Helpers -------------------------------------------------------------------------------------

func _bind() -> void:
	_game = get_tree().current_scene
	_region = GameManager.current_region
	_shop = _game.get_node("%ShopMenu")


func _make_fish(species_id: StringName, performance: float) -> FishInstance:
	return FishGenerator.generate(ContentRegistry.get_fish(species_id), _rng, performance)


func _talk_to(npc_name: StringName) -> void:
	var npc: NPC = _region.get_node("Entities/%s" % npc_name)
	var player: Player = _region.player
	player.global_position = npc.global_position + Vector2(0, 14)
	player.face(Vector2.UP)
	await wait_frames(8)
	await press(&"interact")
	await wait_frames(3)


func _tab_visible(tab_name: String) -> bool:
	for button: Node in _shop.tab_row.get_children():
		if button is Button and (button as Button).text == tab_name:
			return (button as Button).visible
	return false


func _switch_tab(tab_name: String) -> void:
	for button: Node in _shop.tab_row.get_children():
		if button is Button and (button as Button).text == tab_name:
			(button as Button).pressed.emit()
			return


func _is_fish_row(row: Dictionary, species_id: StringName) -> bool:
	return row.get("fish") != null and (row["fish"] as FishInstance).species_id == species_id


func _is_item_row(row: Dictionary, item_id: StringName) -> bool:
	return row.get("item") != null and (row["item"] as ItemData).id == item_id


func _is_recipe_row(row: Dictionary, output_id: StringName) -> bool:
	return row.get("recipe") != null and (row["recipe"] as RecipeData).output_id == output_id


func _pressed_tabs() -> Array[String]:
	var names: Array[String] = []
	for button: Node in _shop.tab_row.get_children():
		if button is Button and (button as Button).visible and (button as Button).button_pressed:
			names.append((button as Button).text)
	return names


## Index of the single highlighted row, or -1 if none or several are.
func _highlighted_row() -> int:
	var found: int = -1
	for i: int in _shop.list.get_child_count():
		if (_shop.list.get_child(i) as Button).button_pressed:
			if found != -1:
				return -1
			found = i
	return found


func _find_row(matcher: Callable) -> int:
	var rows: Array[Dictionary] = _shop.get_rows()
	for i: int in rows.size():
		if matcher.call(rows[i]):
			return i
	return -1
