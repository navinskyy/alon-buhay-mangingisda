extends Node
## Money and trade: the wallet, the fish market, Aling Rosa's orders, shop
## purchases, crafting fees and a transaction log.
##
## Every state change goes through a command method that validates, applies,
## logs and returns a result dictionary {"ok", "reason", ...}, so the UI never
## edits state directly (and a server could validate the same calls later).

signal money_changed(new_amount: int, delta: int)
signal market_changed
signal orders_changed
signal transaction_recorded(entry: Dictionary)

const STARTING_MONEY: int = 100
const SALES_PER_REPUTATION: int = 250
const MAX_LOG: int = 50

var wallet: Wallet = Wallet.new(STARTING_MONEY)
var market := Market.new()
var order_board := OrderBoard.new()
var transactions: Array[Dictionary] = []
var lifetime_sales: int = 0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()
	wallet.changed.connect(_on_wallet_changed)
	TimeManager.day_changed.connect(start_day)


func get_money() -> int:
	return wallet.balance


func reset() -> void:
	wallet.set_balance(STARTING_MONEY)
	market = Market.new()
	order_board = OrderBoard.new()
	transactions.clear()
	lifetime_sales = 0
	start_day(TimeManager.get_day())


func earn(amount: int) -> bool:
	return wallet.deposit(amount)


func spend(amount: int) -> bool:
	return wallet.withdraw(amount)


## New market day: demand recovers, a fish of the day is picked, orders refresh.
func start_day(day: int) -> void:
	if day <= market.day:
		return
	market.new_day(day, rng, sellable_species_ids())
	order_board.new_day(day, rng, sellable_species())
	market_changed.emit()
	orders_changed.emit()


func sellable_species() -> Array[FishData]:
	var result: Array[FishData] = []
	for fish: FishData in ContentRegistry.all_fish():
		if not fish.protected:
			result.append(fish)
	return result


func sellable_species_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for fish: FishData in sellable_species():
		ids.append(fish.id)
	return ids


# --- Selling ------------------------------------------------------------------

func fish_price(fish: FishInstance) -> int:
	return market.sell_price(ContentRegistry.get_fish(fish.species_id), fish)


## Sells the fish in `inventory` slot `index` at today's market price.
func sell_fish(inventory: Inventory, index: int) -> Dictionary:
	var stack: ItemStack = inventory.get_slot(index)
	if stack == null or not stack.is_fish():
		return {"ok": false, "reason": "That's not a fish", "price": 0}
	var species: FishData = ContentRegistry.get_fish(stack.item_id)
	var price: int = market.sell_price(species, stack.fish)
	if price <= 0:
		return {"ok": false, "reason": "Protected fish can't be sold", "price": 0}
	inventory.take_slot(index)
	market.record_sale(species.id)
	_credit_sale(price)
	_log(&"sell", species.id, 1, price)
	market_changed.emit()
	return {"ok": true, "reason": "", "price": price}


## Sells every sellable fish in the inventories. Returns {"ok", "count", "total"}.
func sell_all_fish(inventories: Array[Inventory]) -> Dictionary:
	var count: int = 0
	var total: int = 0
	for inventory: Inventory in inventories:
		for i: int in inventory.size():
			var stack: ItemStack = inventory.get_slot(i)
			if stack != null and stack.is_fish():
				var result: Dictionary = sell_fish(inventory, i)
				if result["ok"]:
					count += 1
					total += int(result["price"])
	return {"ok": count > 0, "count": count, "total": total, "reason": "" if count > 0 else "No fish to sell"}


## Sells a non-fish item a shop buys (e.g. shells at the sari-sari store).
func sell_item(shop: ShopData, inventory: Inventory, item_id: StringName, quantity: int) -> Dictionary:
	var price: int = int(shop.buy_prices.get(item_id, 0))
	if price <= 0:
		return {"ok": false, "reason": "%s doesn't buy that" % shop.owner_name, "total": 0}
	if not inventory.remove_item(item_id, quantity):
		return {"ok": false, "reason": "You don't have that many", "total": 0}
	wallet.deposit(price * quantity)
	_log(&"sell", item_id, quantity, price * quantity)
	return {"ok": true, "reason": "", "total": price * quantity}


# --- Buying and crafting ----------------------------------------------------------

func buy(entry: ShopEntry, quantity: int) -> Dictionary:
	var item: ItemData = ContentRegistry.get_item(entry.item_id)
	if item is BoatPartData:
		return _buy_boat_part(entry, item as BoatPartData, quantity)
	var result: Dictionary = ShopLogic.buy(entry, item, quantity, InventoryManager.bag, wallet,
			ProgressionManager.get_level())
	if result["ok"]:
		_log(&"buy", entry.item_id, quantity, -int(result["total"]))
	return result


## Boat parts are installed on the player's boat instead of going into the bag.
func _buy_boat_part(entry: ShopEntry, part: BoatPartData, quantity: int) -> Dictionary:
	var total: int = ShopLogic.unit_price(entry, part) * quantity
	if not ShopLogic.is_available(entry, ProgressionManager.get_level()):
		return {"ok": false, "reason": "Needs reputation level %d" % entry.min_level, "total": total}
	var problem: String = BoatManager.install_problem(BoatManager.PLAYER_BOAT, part, quantity)
	if problem != "":
		return {"ok": false, "reason": problem, "total": total}
	if not wallet.can_afford(total):
		return {"ok": false, "reason": "Not enough pesos", "total": total}
	wallet.withdraw(total)
	BoatManager.install(BoatManager.PLAYER_BOAT, part, quantity)
	_log(&"buy", part.id, quantity, -total)
	return {"ok": true, "reason": "", "total": total}


func craft(recipe: RecipeData) -> Dictionary:
	var reason: String = Crafting.craft(recipe, InventoryManager.bag, wallet, ProgressionManager.get_level())
	if reason.is_empty():
		_log(&"craft", recipe.output_id, recipe.output_quantity, -recipe.fee)
		return {"ok": true, "reason": ""}
	return {"ok": false, "reason": reason}


# --- Orders -------------------------------------------------------------------------

## Delivers an order using fish from the given inventories.
func deliver_order(order_id: int, inventories: Array[Inventory]) -> Dictionary:
	var order: Dictionary = order_board.get_order(order_id)
	if order.is_empty():
		return {"ok": false, "reason": "That order is gone"}
	var fish_list: Array[FishInstance] = OrderBoard.pick_fish(order, inventories)
	if fish_list.is_empty():
		return {"ok": false, "reason": "You don't have the right fish yet"}
	for fish: FishInstance in fish_list:
		for inventory: Inventory in inventories:
			var index: int = inventory.find_fish(fish)
			if index >= 0:
				inventory.take_slot(index)
				break
	order_board.remove(order_id)
	var reward: int = int(order["reward"])
	wallet.deposit(reward)
	ProgressionManager.add(int(order["reputation"]))
	_log(&"order", StringName(order["species"]), int(order["count"]), reward)
	orders_changed.emit()
	return {"ok": true, "reason": "", "reward": reward, "reputation": int(order["reputation"])}


func can_deliver(order_id: int, inventories: Array[Inventory]) -> bool:
	var order: Dictionary = order_board.get_order(order_id)
	return not order.is_empty() and not OrderBoard.pick_fish(order, inventories).is_empty()


# --- Save -------------------------------------------------------------------------------

func to_save_data() -> Dictionary:
	return {
		"money": wallet.balance,
		"market": market.to_dict(),
		"orders": order_board.to_dict(),
		"transactions": transactions.duplicate(true),
		"lifetime_sales": lifetime_sales,
	}


func load_save_data(data: Dictionary) -> void:
	wallet.set_balance(int(data.get("money", STARTING_MONEY)))
	market = Market.new()
	market.load_dict(data.get("market", {}))
	order_board = OrderBoard.new()
	order_board.load_dict(data.get("orders", {}))
	transactions.clear()
	for entry: Variant in data.get("transactions", []):
		if entry is Dictionary:
			transactions.append(entry)
	lifetime_sales = int(data.get("lifetime_sales", 0))
	start_day(TimeManager.get_day())
	market_changed.emit()
	orders_changed.emit()


func _credit_sale(price: int) -> void:
	var before: int = lifetime_sales / SALES_PER_REPUTATION
	lifetime_sales += price
	wallet.deposit(price)
	ProgressionManager.add(lifetime_sales / SALES_PER_REPUTATION - before)


func _log(kind: StringName, item_id: StringName, quantity: int, pesos: int) -> void:
	var entry: Dictionary = {
		"day": TimeManager.get_day(), "kind": String(kind), "item": String(item_id),
		"quantity": quantity, "pesos": pesos,
	}
	transactions.append(entry)
	if transactions.size() > MAX_LOG:
		transactions.pop_front()
	transaction_recorded.emit(entry)


func _on_wallet_changed(new_balance: int, delta: int) -> void:
	money_changed.emit(new_balance, delta)
