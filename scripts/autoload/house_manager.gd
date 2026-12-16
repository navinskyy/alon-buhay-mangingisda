extends Node
## Your house in Barangay Baybay, and the trophy shelf by its door.
## Mang Tomas renovates it in two steps (his workshop's House tab):
##   1. Bahay Kubo na may Balkonahe: a porch and the trophy shelf, +4 bag slots.
##   2. Bahay na Bato: stone and capiz, meals last 50% longer, +4 more bag slots.

signal changed

const LEVELS: Array[Dictionary] = [
	{"name": "Bahay Kubo", "desc": "Lolo's old nipa hut. Small, but it's home.", "price": 0, "materials": {},
		"reputation": 0, "bag": 0},
	{"name": "Bahay Kubo na may Balkonahe", "price": 1200, "materials": {&"kawayan": 10, &"lubid": 6},
		"reputation": 2, "bag": 4,
		"desc": "A fresh nipa roof, a bamboo porch and a trophy shelf by the door. Room for 4 more things in your bag."},
	{"name": "Bahay na Bato", "price": 4000, "materials": {&"matigas_na_kahoy": 8, &"alambre": 6},
		"reputation": 4, "bag": 8,
		"desc": "A stone ground floor, a wooden upper storey and capiz-shell windows. A real kitchen: your meals "
			+ "last 50% longer. And 4 more bag slots."},
]
const TROPHY_PREFIX: String = "tropeo_"

var level: int = 0
## Trophy item ids standing on the shelf.
var trophies: Array[StringName] = []


func house_name() -> String:
	return LEVELS[level]["name"]


func is_max() -> bool:
	return level >= LEVELS.size() - 1


func next_level() -> Dictionary:
	return {} if is_max() else LEVELS[level + 1]


## Reasons the next renovation can't happen yet. Empty = Mang Tomas can start.
func problems() -> PackedStringArray:
	var result: PackedStringArray = []
	if is_max():
		result.append("Your house is finished!")
		return result
	var next: Dictionary = next_level()
	if ProgressionManager.get_level() < int(next["reputation"]):
		result.append("Needs reputation level %d" % int(next["reputation"]))
	if not EconomyManager.wallet.can_afford(int(next["price"])):
		result.append("Needs %s" % Wallet.format_pesos(int(next["price"])))
	for item_id: StringName in (next["materials"] as Dictionary).keys():
		var short: int = int(next["materials"][item_id]) - InventoryManager.bag.count_item(item_id)
		if short > 0:
			result.append("Need %d more %s" % [short, ContentRegistry.display_name(item_id).get_slice(" (", 0)])
	return result


## Renovates one step. Returns "" on success or the first problem.
func upgrade() -> String:
	var reasons: PackedStringArray = problems()
	if not reasons.is_empty():
		return reasons[0]
	var next: Dictionary = next_level()
	EconomyManager.spend(int(next["price"]))
	for item_id: StringName in (next["materials"] as Dictionary).keys():
		InventoryManager.bag.remove_item(item_id, int(next["materials"][item_id]))
	level += 1
	_apply()
	AudioManager.play_sfx(&"save")
	GameManager.notify("Your house is now a %s!" % house_name())
	ProgressionManager.check_achievements()
	return ""


func bag_slots() -> int:
	return InventoryManager.BAG_SIZE + int(LEVELS[level]["bag"])


func meal_multiplier() -> float:
	return 1.5 if level >= 2 else 1.0


func has_shelf() -> bool:
	return level >= 1


## Puts every trophy from the bag on the shelf. Returns how many were placed.
func display_trophies() -> int:
	if not has_shelf():
		return 0
	var placed: int = 0
	for item: ItemData in ContentRegistry.all_items():
		if not String(item.id).begins_with(TROPHY_PREFIX):
			continue
		var count: int = InventoryManager.bag.count_item(item.id)
		if count > 0 and InventoryManager.bag.remove_item(item.id, count):
			for i: int in count:
				trophies.append(item.id)
			placed += count
	if placed > 0:
		InventoryManager.bag_changed.emit()
		changed.emit()
	return placed


## Your heaviest catches, [{species, weight}], heaviest first (for the mounted fish).
static func best_catches(count: int = 3) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for species_id: String in FishingManager.catch_log.keys():
		var weight: float = float((FishingManager.catch_log[species_id] as Dictionary).get("best_weight", 0.0))
		if weight > 0.0:
			result.append({"species": StringName(species_id), "weight": weight})
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["weight"]) > float(b["weight"]))
	return result.slice(0, count)


func _apply() -> void:
	InventoryManager.bag.grow(bag_slots())
	InventoryManager.bag_changed.emit()
	changed.emit()


func reset() -> void:
	level = 0
	trophies.clear()
	changed.emit()


func to_save_data() -> Dictionary:
	return {"level": level, "trophies": trophies.map(func(id: StringName) -> String: return String(id))}


func load_save_data(data: Dictionary) -> void:
	level = clampi(int(data.get("level", 0)), 0, LEVELS.size() - 1)
	trophies.clear()
	for raw: Variant in data.get("trophies", []):
		trophies.append(StringName(String(raw)))
	_apply()
