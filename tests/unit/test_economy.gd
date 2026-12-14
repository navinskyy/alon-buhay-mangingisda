extends RefCounted
## Market prices, orders, shop purchases, crafting and reputation levels.


func _rng(seed_value: int = 3) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _species(id: StringName, price: int, rarity: FishData.Rarity = FishData.Rarity.COMMON) -> FishData:
	var fish := FishData.new()
	fish.id = id
	fish.name_fil = String(id).capitalize()
	fish.base_price = price
	fish.rarity = rarity
	fish.weight_kg = Vector2(1.0, 3.0)
	return fish


func _fish(species: StringName, weight: float = 2.0) -> FishInstance:
	var fish := FishInstance.new()
	fish.species_id = species
	fish.weight_kg = weight
	fish.length_cm = 40.0
	return fish


func _limits(_item_id: StringName) -> int:
	return 99


func _item(id: StringName, price: int, max_stack: int = 99) -> ItemData:
	var item := ItemData.new()
	item.id = id
	item.base_price = price
	item.max_stack = max_stack
	return item


# --- Market --------------------------------------------------------------------

func test_sale_price_follows_demand() -> String:
	var market := Market.new()
	var bangus: FishData = _species(&"bangus", 50)
	var fish: FishInstance = _fish(&"bangus")
	var first: int = market.sell_price(bangus, fish)
	if first != 50:
		return "average fresh bangus should sell for 50, got %d" % first
	for i: int in 5:
		market.record_sale(&"bangus")
	var after: int = market.sell_price(bangus, fish)
	return "" if after < first and after == roundi(50 * 0.75) else "after 5 sales: %d" % after


func test_demand_has_a_floor_and_recovers() -> String:
	var market := Market.new()
	for i: int in 100:
		market.record_sale(&"x")
	if not is_equal_approx(market.get_demand(&"x"), Market.MIN_DEMAND):
		return "demand fell to %f" % market.get_demand(&"x")
	market.new_day(2, _rng(), [] as Array[StringName])
	return "" if market.get_demand(&"x") > Market.MIN_DEMAND else "no recovery"


func test_fish_of_the_day_bonus() -> String:
	var market := Market.new()
	market.new_day(1, _rng(), [&"bangus"] as Array[StringName])
	var price: int = market.sell_price(_species(&"bangus", 50), _fish(&"bangus"))
	if market.featured != &"bangus" or price != 65:
		return "featured %s price %d" % [market.featured, price]
	return "" if market.demand_label(&"bangus") == "Fish of the day!" else "label wrong"


func test_protected_fish_cannot_be_sold() -> String:
	var kugtong: FishData = _species(&"kugtong", 0)
	kugtong.protected = true
	return "" if Market.new().sell_price(kugtong, _fish(&"kugtong")) == 0 else "protected fish had a price"


func test_market_round_trip() -> String:
	var market := Market.new()
	market.record_sale(&"tilapia", 3)
	market.new_day(4, _rng(), [&"bangus"] as Array[StringName])
	var copy := Market.new()
	copy.load_dict(JSON.parse_string(JSON.stringify(market.to_dict())))
	var same_demand: bool = is_equal_approx(copy.get_demand(&"tilapia"), market.get_demand(&"tilapia"))
	if copy.day != 4 or copy.featured != &"bangus" or not same_demand:
		return "copy differs: %s" % [copy.to_dict()]
	return ""


# --- Orders --------------------------------------------------------------------

func test_orders_posted_and_expire() -> String:
	var board := OrderBoard.new()
	var species: Array[FishData] = [_species(&"bangus", 50), _species(&"tilapia", 30),
		_species(&"lapu", 180, FishData.Rarity.UNCOMMON)]
	board.new_day(1, _rng(), species)
	if board.orders.size() != OrderBoard.ORDERS_PER_DAY:
		return "posted %d orders" % board.orders.size()
	for order: Dictionary in board.orders:
		if int(order["reward"]) <= 0 or int(order["reputation"]) <= 0 or int(order["expires_day"]) != 3:
			return "bad order %s" % order
	board.new_day(2, _rng(4), species)
	if board.orders.size() != OrderBoard.MAX_ORDERS:
		return "board should cap at %d, has %d" % [OrderBoard.MAX_ORDERS, board.orders.size()]
	board.new_day(10, _rng(5), species)
	for order: Dictionary in board.orders:
		if int(order["expires_day"]) < 10:
			return "expired order kept"
	return ""


func test_orders_never_ask_for_protected_fish() -> String:
	var kugtong: FishData = _species(&"kugtong", 0, FishData.Rarity.UNCOMMON)
	kugtong.protected = true
	var board := OrderBoard.new()
	for day: int in range(1, 30):
		board.new_day(day, _rng(day), [kugtong, _species(&"bangus", 50)] as Array[FishData])
		for order: Dictionary in board.orders:
			if order["species"] == "kugtong":
				return "asked for a protected fish"
	return ""


func test_order_matching_and_picking() -> String:
	var order: Dictionary = {"id": 1, "species": "lapu", "count": 2, "min_weight": 2.0, "reward": 100,
		"reputation": 4, "expires_day": 3}
	var bag := Inventory.new(5, _limits)
	bag.add_fish(_fish(&"lapu", 1.5))
	bag.add_fish(_fish(&"lapu", 4.0))
	if not OrderBoard.pick_fish(order, [bag] as Array[Inventory]).is_empty():
		return "one heavy fish shouldn't satisfy a 2-fish order"
	var boat := Inventory.new(5, _limits)
	boat.add_fish(_fish(&"lapu", 2.5))
	var picked: Array[FishInstance] = OrderBoard.pick_fish(order, [bag, boat] as Array[Inventory])
	if picked.size() != 2 or picked[0].weight_kg != 2.5 or picked[1].weight_kg != 4.0:
		return "picked %s" % [picked.map(func(f: FishInstance) -> float: return f.weight_kg)]
	var spoiled: FishInstance = _fish(&"lapu", 5.0)
	spoiled.freshness = 0.0
	return "" if not OrderBoard.fish_matches(order, spoiled) else "spoiled fish accepted"


# --- Shops and crafting ----------------------------------------------------------

func test_buying_checks_money_space_and_level() -> String:
	var entry := ShopEntry.new()
	entry.item_id = &"rod"
	entry.min_level = 2
	var item: ItemData = _item(&"rod", 300, 1)
	var bag := Inventory.new(1, func(_id: StringName) -> int: return 1)
	var wallet := Wallet.new(1000)
	if ShopLogic.buy(entry, item, 1, bag, wallet, 1)["ok"]:
		return "bought below the required level"
	wallet.set_balance(100)
	if ShopLogic.buy(entry, item, 1, bag, wallet, 2)["ok"]:
		return "bought without enough money"
	wallet.set_balance(1000)
	var result: Dictionary = ShopLogic.buy(entry, item, 1, bag, wallet, 2)
	if not result["ok"] or wallet.balance != 700 or bag.count_item(&"rod") != 1:
		return "purchase failed: %s" % result
	var refused: bool = not ShopLogic.buy(entry, item, 1, bag, wallet, 2)["ok"]
	return "" if refused and wallet.balance == 700 else "bought into a full bag"


func _recipe() -> RecipeData:
	var recipe := RecipeData.new()
	recipe.output_id = &"rod_yantok"
	recipe.inputs = {&"kawayan": 2, &"yantok": 1}
	recipe.fee = 60
	recipe.required_level = 1
	return recipe


func test_crafting_consumes_inputs_and_fee() -> String:
	var bag := Inventory.new(4, _limits)
	bag.add_item(&"kawayan", 3)
	bag.add_item(&"yantok", 1)
	var wallet := Wallet.new(100)
	if Crafting.can_craft(_recipe(), bag, wallet, 0):
		return "crafted below the required level"
	var reason: String = Crafting.craft(_recipe(), bag, wallet, 1)
	if not reason.is_empty():
		return "craft failed: %s" % reason
	if bag.count_item(&"kawayan") != 1 or bag.count_item(&"yantok") != 0 or bag.count_item(&"rod_yantok") != 1:
		return "inventory wrong: %s" % [bag.to_array()]
	return "" if wallet.balance == 40 else "fee not paid: %d" % wallet.balance


func test_crafting_reports_missing_inputs() -> String:
	var bag := Inventory.new(4, _limits)
	bag.add_item(&"kawayan", 1)
	var problems: PackedStringArray = Crafting.missing(_recipe(), bag, Wallet.new(10), 1)
	return "" if problems.size() == 3 else "problems: %s" % problems


func test_crafting_rolls_back_when_bag_is_full() -> String:
	var recipe := RecipeData.new()
	recipe.output_id = &"bait_hiwa"
	recipe.output_quantity = 4
	recipe.fish_inputs = {&"galunggong": 1}
	var bag := Inventory.new(2, func(_id: StringName) -> int: return 2)
	bag.add_fish(_fish(&"galunggong"))
	bag.add_item(&"lubid", 2)
	var wallet := Wallet.new(10)
	var reason: String = Crafting.craft(recipe, bag, wallet, 0)
	if reason.is_empty():
		return "should not fit 4 bait into one 2-stack slot"
	if bag.count_fish(&"galunggong") != 1 or bag.count_item(&"bait_hiwa") != 0 or bag.count_item(&"lubid") != 2:
		return "not rolled back: %s" % [bag.to_array()]
	return ""


func test_crafting_from_fish() -> String:
	var recipe := RecipeData.new()
	recipe.output_id = &"bait_hiwa"
	recipe.output_quantity = 4
	recipe.fish_inputs = {&"galunggong": 1}
	var bag := Inventory.new(3, _limits)
	bag.add_fish(_fish(&"galunggong"))
	var reason: String = Crafting.craft(recipe, bag, Wallet.new(0), 0)
	return "" if reason.is_empty() and bag.count_item(&"bait_hiwa") == 4 and bag.fish_count() == 0 else reason


# --- Reputation ----------------------------------------------------------------------

func test_reputation_levels() -> String:
	var cases: Dictionary = {0: 0, 9: 0, 10: 1, 49: 2, 50: 3, 469: 9, 470: 10, 9999: 10}
	for points: int in cases.keys():
		if Reputation.level_for(points) != cases[points]:
			return "%d points -> level %d" % [points, Reputation.level_for(points)]
	if Reputation.next_threshold(12) != 25 or Reputation.next_threshold(500) != -1:
		return "next threshold wrong"
	return "" if Reputation.describe(12) == "Lv 1 (12/25)" else Reputation.describe(12)


func test_save_migration_to_v3() -> String:
	var migrated: Dictionary = SaveData.migrate({"save_format_version": 2, "fishing": {"reputation": 7, "catch_log": {}},
		"inventory": {"bag": [], "rod": "rod_kawayan"}})
	if int(migrated["save_format_version"]) != SaveData.FORMAT_VERSION:
		return "not upgraded"
	if int(migrated["progression"]["reputation"]) != 7 or migrated["fishing"].has("reputation"):
		return "reputation not moved: %s" % migrated
	return "" if migrated["inventory"].has("gear") else "gear slots missing"
