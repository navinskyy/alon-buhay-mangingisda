extends RefCounted
## House renovations and the trophy shelf.


func _ready_for(level: int) -> void:
	var plan: Dictionary = HouseManager.LEVELS[level]
	ProgressionManager.points = Reputation.THRESHOLDS[int(plan["reputation"])]
	EconomyManager.wallet.set_balance(int(plan["price"]) + 50)
	for item_id: StringName in (plan["materials"] as Dictionary).keys():
		InventoryManager.bag.add_item(item_id, int(plan["materials"][item_id]))


func test_renovations_cost_and_give() -> String:
	HouseManager.reset()
	InventoryManager.reset_for_new_game()
	EconomyManager.wallet.set_balance(0)
	if HouseManager.problems().size() < 2:
		return "a poor fisher shouldn't afford a renovation"
	if HouseManager.upgrade() == "" or HouseManager.level != 0:
		return "renovated for free"
	_ready_for(1)
	var error: String = HouseManager.upgrade()
	if error != "" or HouseManager.level != 1:
		return "porch not built: %s" % error
	if EconomyManager.get_money() != 50 or InventoryManager.bag.count_item(&"kawayan") != 0:
		return "materials or money not taken"
	if InventoryManager.bag.size() != InventoryManager.BAG_SIZE + 4 or not HouseManager.has_shelf():
		return "the porch should add 4 bag slots and the shelf"
	_ready_for(2)
	HouseManager.upgrade()
	if HouseManager.level != 2 or HouseManager.meal_multiplier() != 1.5 or not HouseManager.is_max():
		return "bahay na bato not built"
	return "" if InventoryManager.bag.size() == InventoryManager.BAG_SIZE + 8 else "bag should have 24 slots"


func test_trophies_and_saving() -> String:
	HouseManager.reset()
	InventoryManager.reset_for_new_game()
	InventoryManager.bag.add_item(&"tropeo_pilak", 2)
	if HouseManager.display_trophies() != 0:
		return "no shelf yet, nothing to display"
	_ready_for(1)
	HouseManager.upgrade()
	if HouseManager.display_trophies() != 2 or InventoryManager.bag.count_item(&"tropeo_pilak") != 0:
		return "trophies not moved to the shelf"
	for i: int in InventoryManager.bag.size():  # fill the bigger bag, then reload it
		InventoryManager.bag.add_item(&"kabibe", 99)
	var house: Dictionary = HouseManager.to_save_data()
	var bag_data: Dictionary = InventoryManager.to_save_data()
	HouseManager.reset()
	InventoryManager.reset_for_new_game()
	InventoryManager.load_save_data(bag_data)
	HouseManager.load_save_data(house)
	var ok: bool = HouseManager.level == 1 and HouseManager.trophies.size() == 2 \
			and InventoryManager.bag.size() == 20 and InventoryManager.bag.get_slot(19) != null
	HouseManager.reset()
	InventoryManager.reset_for_new_game()
	return "" if ok else "house or the bigger bag didn't survive saving"
