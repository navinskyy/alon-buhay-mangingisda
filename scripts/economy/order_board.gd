class_name OrderBoard
extends RefCounted
## Aling Rosa's fish orders: "bring me 2 Bangus" or "1 Lapu-lapu of 2 kg or more".
## Orders pay above market price and build reputation. They expire after a few days.

const ORDERS_PER_DAY: int = 2
const MAX_ORDERS: int = 3
const DAYS_TO_EXPIRE: int = 2
## Reward multiplier over the base price, and reputation, by rarity.
const REWARD_FACTOR: Array[float] = [1.5, 1.6, 1.8, 2.0, 2.0]
const REPUTATION: Array[int] = [2, 4, 6, 8, 8]
const PICK_WEIGHTS: Array[float] = [6.0, 3.0, 1.0, 0.0, 0.0]

## Each order: {id, species, count, min_weight, reward, reputation, expires_day}
var orders: Array[Dictionary] = []
var _next_id: int = 1


## Removes expired orders and posts new ones from `species` (sellable fish only).
func new_day(day: int, rng: RandomNumberGenerator, species: Array[FishData]) -> void:
	orders = orders.filter(func(order: Dictionary) -> bool: return int(order["expires_day"]) >= day)
	var posted: int = 0
	while posted < ORDERS_PER_DAY and orders.size() < MAX_ORDERS:
		var order: Dictionary = make_order(day, rng, species)
		if order.is_empty():
			break
		orders.append(order)
		posted += 1


func make_order(day: int, rng: RandomNumberGenerator, species: Array[FishData]) -> Dictionary:
	var choices: Array[FishData] = []
	var weights: Array[float] = []
	for fish: FishData in species:
		var weight: float = PICK_WEIGHTS[fish.rarity]
		if fish.protected or weight <= 0.0 or _has_order_for(fish.id):
			continue
		choices.append(fish)
		weights.append(weight)
	if choices.is_empty():
		return {}
	var picked: FishData = choices[rng.rand_weighted(PackedFloat32Array(weights))]
	var count: int = rng.randi_range(1, 3) if picked.rarity == FishData.Rarity.COMMON else 1
	var min_weight: float = 0.0
	if picked.rarity != FishData.Rarity.COMMON and rng.randf() < 0.5:
		min_weight = snappedf(lerpf(picked.weight_kg.x, picked.weight_kg.y, 0.3), 0.1)
	var factor: float = REWARD_FACTOR[picked.rarity] * (1.25 if min_weight > 0.0 else 1.0)
	var order: Dictionary = {
		"id": _next_id,
		"species": String(picked.id),
		"count": count,
		"min_weight": min_weight,
		"reward": roundi(picked.base_price * count * factor),
		"reputation": REPUTATION[picked.rarity] + (2 if min_weight > 0.0 else 0),
		"expires_day": day + DAYS_TO_EXPIRE,
	}
	_next_id += 1
	return order


func get_order(order_id: int) -> Dictionary:
	for order: Dictionary in orders:
		if int(order["id"]) == order_id:
			return order
	return {}


func remove(order_id: int) -> void:
	orders = orders.filter(func(order: Dictionary) -> bool: return int(order["id"]) != order_id)


static func fish_matches(order: Dictionary, fish: FishInstance) -> bool:
	return fish != null and String(fish.species_id) == String(order["species"]) \
			and fish.weight_kg >= float(order["min_weight"]) and fish.freshness > 0.0


## Picks matching fish from the inventories, lightest first (keeps the trophies).
## Returns [] if there aren't enough.
static func pick_fish(order: Dictionary, inventories: Array[Inventory]) -> Array[FishInstance]:
	var matches: Array[FishInstance] = []
	for inventory: Inventory in inventories:
		for fish: FishInstance in inventory.all_fish():
			if OrderBoard.fish_matches(order, fish):
				matches.append(fish)
	if matches.size() < int(order["count"]):
		return []
	matches.sort_custom(func(a: FishInstance, b: FishInstance) -> bool: return a.weight_kg < b.weight_kg)
	return matches.slice(0, int(order["count"]))


## "2 x Bangus" or "1 x Lapu-lapu (2.3 kg+)".
static func describe(order: Dictionary, species: FishData) -> String:
	var fish_name: String = species.name_fil if species != null else String(order["species"])
	var text: String = "%d x %s" % [int(order["count"]), fish_name]
	if float(order["min_weight"]) > 0.0:
		text += " (%.1f kg+)" % float(order["min_weight"])
	return text


func to_dict() -> Dictionary:
	return {"orders": orders.duplicate(true), "next_id": _next_id}


func load_dict(data: Dictionary) -> void:
	orders.clear()
	for raw: Variant in data.get("orders", []):
		if raw is Dictionary:
			var order: Dictionary = raw
			orders.append({
				"id": int(order.get("id", 0)),
				"species": String(order.get("species", "")),
				"count": int(order.get("count", 1)),
				"min_weight": float(order.get("min_weight", 0.0)),
				"reward": int(order.get("reward", 0)),
				"reputation": int(order.get("reputation", 0)),
				"expires_day": int(order.get("expires_day", 0)),
			})
	_next_id = int(data.get("next_id", 1))


func _has_order_for(species_id: StringName) -> bool:
	for order: Dictionary in orders:
		if String(order["species"]) == String(species_id):
			return true
	return false
