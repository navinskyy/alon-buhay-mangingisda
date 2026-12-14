class_name ShopLogic
extends RefCounted
## Buying from a shop, as pure logic over a Wallet and an Inventory.


static func unit_price(entry: ShopEntry, item: ItemData) -> int:
	if entry.price > 0:
		return entry.price
	return item.base_price if item != null else 0


static func is_available(entry: ShopEntry, level: int) -> bool:
	return level >= entry.min_level


## Buys `quantity`. Returns {"ok": bool, "reason": String, "total": int}. All or nothing.
static func buy(entry: ShopEntry, item: ItemData, quantity: int, inventory: Inventory, wallet: Wallet,
		level: int) -> Dictionary:
	var total: int = unit_price(entry, item) * quantity
	if item == null or quantity <= 0:
		return {"ok": false, "reason": "Nothing to buy", "total": 0}
	if not is_available(entry, level):
		return {"ok": false, "reason": "Needs reputation level %d" % entry.min_level, "total": total}
	if not wallet.can_afford(total):
		return {"ok": false, "reason": "Not enough pesos", "total": total}
	if inventory.space_for(item.id) < quantity:
		return {"ok": false, "reason": "No room in your bag", "total": total}
	inventory.add_item(item.id, quantity)
	wallet.withdraw(total)
	return {"ok": true, "reason": "", "total": total}
