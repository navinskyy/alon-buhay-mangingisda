extends RefCounted
## Cooking at the kalan: what goes into the pot, and meal buffs.


func _fish(species_id: StringName, performance: float = 0.5) -> FishInstance:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	return FishGenerator.generate(ContentRegistry.get_fish(species_id), rng, performance)


func _dish(dish_id: StringName) -> DishData:
	return ContentRegistry.get_item(dish_id) as DishData


func test_six_dishes_with_real_ingredients() -> String:
	var dishes: Array[DishData] = CookingManager.all_dishes()
	if dishes.size() != 6:
		return "expected 6 dishes, got %d" % dishes.size()
	for dish: DishData in dishes:
		if dish.icon == null or dish.description == "":
			return "%s has no icon or description" % dish.id
		for item_id: StringName in dish.ingredients.keys():
			if ContentRegistry.get_item(item_id) == null:
				return "%s needs unknown %s" % [dish.id, item_id]
	var store: ShopData = load("res://data/shops/sari_sari.tres")
	var stocked: Array = store.stock.map(func(row: ShopEntry) -> StringName: return row.item_id)
	for item_id: StringName in [&"bigas", &"kamatis", &"sampalok", &"suka", &"gata", &"kalamansi"]:
		if not stocked.has(item_id):
			return "Ate Liza doesn't sell %s" % item_id
	return ""


func test_pot_takes_cheap_fish_never_legendary_or_protected() -> String:
	var bag := Inventory.new(10)
	var big: FishInstance = _fish(&"lapu_lapu", 0.9)
	var small: FishInstance = _fish(&"galunggong", 0.1)
	bag.add_fish(big)
	bag.add_fish(_fish(&"malasugi"))
	bag.add_fish(small)
	var pot: Array[FishInstance] = Cooking.pot_fish(bag)
	if pot.size() != 2:
		return "the malasugi should never go into the pot (%d fish)" % pot.size()
	return "" if pot[0] == small else "the cheapest fish should go first"


func test_cook_uses_ingredients_and_fish() -> String:
	var bag := Inventory.new(10)
	var dish: DishData = _dish(&"sinigang_na_isda")
	if Cooking.missing(dish, bag).size() != 3:
		return "should miss tomato, tamarind and fish: %s" % Cooking.missing(dish, bag)
	bag.add_item(&"kamatis", 2)
	bag.add_item(&"sampalok", 1)
	bag.add_fish(_fish(&"galunggong"))
	bag.add_fish(_fish(&"galunggong"))
	bag.add_fish(_fish(&"lapu_lapu", 0.9))
	var error: String = Cooking.cook(dish, bag)
	if error != "":
		return error
	if bag.count_item(&"sinigang_na_isda") != 1 or bag.count_item(&"kamatis") != 1 or bag.count_item(&"sampalok") != 0:
		return "wrong items after cooking"
	return "" if bag.fish_count() == 1 and bag.count_fish(&"lapu_lapu") == 1 else "wrong fish used"


func test_full_bag_cooks_nothing() -> String:
	var bag := Inventory.new(1)
	bag.add_item(&"bigas", 2)  # the only slot, and the rice won't leave it empty
	bag.add_item(&"bigas", 1)
	var error: String = Cooking.cook(_dish(&"sinangag"), bag)
	return "" if error != "" and bag.count_item(&"bigas") == 3 else "cooked into a full bag (%s)" % error


func test_meal_buffs_and_wears_off() -> String:
	CookingManager.reset()
	var before: FishingStats = InventoryManager.get_fishing_stats()
	InventoryManager.bag.add_item(&"sinigang_na_isda", 1)
	if CookingManager.eat(&"sinigang_na_isda") != "":
		return "couldn't eat"
	var after: FishingStats = InventoryManager.get_fishing_stats()
	if not is_equal_approx(after.reel_power, before.reel_power + 0.2):
		return "sinigang should add reel power (%.2f -> %.2f)" % [before.reel_power, after.reel_power]
	var saved: Dictionary = CookingManager.to_save_data()
	TimeManager.total_minutes += 7 * 60
	if CookingManager.active_meal() != null:
		return "the meal should wear off after 6 hours"
	TimeManager.total_minutes -= 7 * 60
	CookingManager.reset()
	CookingManager.load_save_data(saved)
	if CookingManager.active_meal() == null or CookingManager.minutes_left() < 5 * 60:
		return "the meal didn't survive saving"
	InventoryManager.bag.add_item(&"sinangag", 1)
	CookingManager.eat(&"sinangag")  # a new meal replaces the old one
	var speed: float = CookingManager.walk_multiplier()
	var replaced: bool = is_equal_approx(InventoryManager.get_fishing_stats().reel_power, before.reel_power)
	CookingManager.reset()
	return "" if is_equal_approx(speed, 1.2) and replaced else "sinangag should replace sinigang and speed you up"
