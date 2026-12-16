extends Node
## The player's bag, boat storage and equipment (rod, line, hook, reel, bait).
## Also ages caught fish.

signal bag_changed
signal storage_changed(storage_id: StringName)
signal equipment_changed

const BAG_SIZE: int = 16
## Fish lose all freshness over 36 in-game hours (about 27 real minutes).
const FRESHNESS_LOSS_PER_MINUTE: float = 1.0 / (36.0 * 60.0)
const STARTING_ROD: StringName = &"rod_kawayan"
const STARTING_BAIT: StringName = &"bait_tinapay"
const STARTING_ITEMS: Dictionary = {
	&"bait_tinapay": 10,
	&"bait_bulate": 10,
	&"bait_hipon": 3,
}
## Storage slots per boat (upgrades come in Phase 4).

var bag: Inventory
var storages: Dictionary = {}
var equipped_rod: StringName = STARTING_ROD
var equipped_bait: StringName = STARTING_BAIT
## GearData.Slot -> item id (&"" = empty)
var equipped_gear: Dictionary = {GearData.Slot.LINE: &"", GearData.Slot.HOOK: &"", GearData.Slot.REEL: &""}

var _last_decay_minute: float = -1.0


func _ready() -> void:
	bag = Inventory.new(BAG_SIZE, ContentRegistry.stack_limit)
	bag.changed.connect(_on_bag_changed)
	TimeManager.minute_changed.connect(_on_minute_changed)
	BoatManager.boat_changed.connect(_on_boat_changed)


func reset_for_new_game() -> void:
	bag.reset(BAG_SIZE)  # a new game starts in the old hut, with the small bag
	storages.clear()  # recreated at the right size on next use
	for item_id: StringName in STARTING_ITEMS.keys():
		bag.add_item(item_id, STARTING_ITEMS[item_id])
	equipped_rod = STARTING_ROD
	equipped_bait = STARTING_BAIT
	for slot: int in equipped_gear.keys():
		equipped_gear[slot] = &""
	_last_decay_minute = TimeManager.total_minutes
	equipment_changed.emit()


func get_storage(storage_id: StringName) -> Inventory:
	if not storages.has(storage_id):
		var storage := Inventory.new(BoatManager.storage_capacity(storage_id), ContentRegistry.stack_limit)
		storage.changed.connect(func() -> void: storage_changed.emit(storage_id))
		storages[storage_id] = storage
	return storages[storage_id]


func get_rod() -> RodData:
	return ContentRegistry.get_rod(equipped_rod)


func get_gear(slot: GearData.Slot) -> GearData:
	return ContentRegistry.get_item(equipped_gear.get(slot, &"")) as GearData


func get_all_gear() -> Array[GearData]:
	var result: Array[GearData] = []
	for slot: int in equipped_gear.keys():
		var gear: GearData = get_gear(slot)
		if gear != null:
			result.append(gear)
	return result


## Combined rod + line + hook + reel stats used by fishing.
func get_fishing_stats() -> FishingStats:
	var stats: FishingStats = FishingStats.from_gear(get_rod(), get_all_gear())
	CookingManager.apply_to(stats)  # the meal you last ate
	PetManager.apply_to(stats)  # Bantay barks when a fish bites
	return stats


func is_equippable(item_id: StringName) -> bool:
	var item: ItemData = ContentRegistry.get_item(item_id)
	return item is RodData or item is GearData


## Equips a rod or gear item from the bag; the one it replaces goes back into the bag.
## Returns "" on success or the reason it failed.
func equip(item_id: StringName) -> String:
	var item: ItemData = ContentRegistry.get_item(item_id)
	if not (item is RodData or item is GearData):
		return "That can't be equipped"
	if bag.count_item(item_id) <= 0:
		return "It's not in your bag"
	var previous: StringName = equipped_rod if item is RodData else equipped_gear[(item as GearData).slot]
	bag.remove_item(item_id, 1)
	if previous != &"" and bag.add_item(previous, 1) > 0:
		bag.add_item(item_id, 1)
		return "No room in your bag for the old one"
	if item is RodData:
		equipped_rod = item_id
	else:
		equipped_gear[(item as GearData).slot] = item_id
	equipment_changed.emit()
	return ""


## Takes a line, hook or reel off and puts it in the bag.
func unequip_gear(slot: GearData.Slot) -> String:
	var current: StringName = equipped_gear.get(slot, &"")
	if current == &"":
		return "Nothing equipped there"
	if bag.add_item(current, 1) > 0:
		return "No room in your bag"
	equipped_gear[slot] = &""
	equipment_changed.emit()
	return ""


func get_bait() -> BaitData:
	return ContentRegistry.get_bait(equipped_bait) if bag.count_item(equipped_bait) > 0 else null


func bait_count() -> int:
	return bag.count_item(equipped_bait) if equipped_bait != &"" else 0


func has_any_bait() -> bool:
	return not available_baits().is_empty()


## Bait item ids currently in the bag, in a stable order.
func available_baits() -> Array[StringName]:
	var result: Array[StringName] = []
	for stack: ItemStack in bag.slots:
		if stack == null or stack.is_fish() or result.has(stack.item_id):
			continue
		if ContentRegistry.get_bait(stack.item_id) != null:
			result.append(stack.item_id)
	return result


func equip_bait(item_id: StringName) -> bool:
	if ContentRegistry.get_bait(item_id) == null or bag.count_item(item_id) <= 0:
		return false
	equipped_bait = item_id
	equipment_changed.emit()
	return true


func cycle_bait() -> void:
	var baits: Array[StringName] = available_baits()
	if baits.is_empty():
		return
	var index: int = baits.find(equipped_bait)
	equip_bait(baits[(index + 1) % baits.size()])


## Uses one of the equipped bait. Switches to another bait when it runs out.
func consume_bait() -> bool:
	if not bag.remove_item(equipped_bait, 1):
		return false
	if bag.count_item(equipped_bait) == 0:
		var baits: Array[StringName] = available_baits()
		equipped_bait = baits[0] if not baits.is_empty() else &""
	equipment_changed.emit()
	return true


## Stores a fish, preferring the given boat's storage when aboard.
## Returns where it went: &"boat", &"bag", or &"" when there was no room.
func store_fish(fish: FishInstance, boat_id: StringName = &"") -> StringName:
	if boat_id != &"" and get_storage(boat_id).add_fish(fish):
		return &"boat"
	if bag.add_fish(fish):
		return &"bag"
	return &""


func has_room_for_fish(boat_id: StringName = &"") -> bool:
	if boat_id != &"" and not get_storage(boat_id).is_full():
		return true
	return not bag.is_full()


func _on_boat_changed(boat_id: StringName) -> void:
	if storages.has(boat_id):
		(storages[boat_id] as Inventory).grow(BoatManager.storage_capacity(boat_id))
		storage_changed.emit(boat_id)


func age_fish(minutes: float) -> void:
	if minutes <= 0.0:
		return
	for fish: FishInstance in bag.all_fish():
		fish.decay(minutes, FRESHNESS_LOSS_PER_MINUTE)
	for storage_id: StringName in storages.keys():
		var rate: float = FRESHNESS_LOSS_PER_MINUTE * BoatManager.freshness_multiplier(storage_id)
		for fish: FishInstance in (storages[storage_id] as Inventory).all_fish():
			fish.decay(minutes, rate)


func to_save_data() -> Dictionary:
	var storage_data: Dictionary = {}
	for storage_id: StringName in storages.keys():
		storage_data[String(storage_id)] = (storages[storage_id] as Inventory).to_array()
	return {
		"bag": bag.to_array(),
		"storages": storage_data,
		"rod": String(equipped_rod),
		"bait": String(equipped_bait),
		"gear": {
			"line": String(equipped_gear[GearData.Slot.LINE]),
			"hook": String(equipped_gear[GearData.Slot.HOOK]),
			"reel": String(equipped_gear[GearData.Slot.REEL]),
		},
	}


func load_save_data(data: Dictionary) -> void:
	bag.grow((data.get("bag", []) as Array).size())  # a renovated house carries a bigger bag
	bag.load_array(data.get("bag", []))
	storages.clear()  # recreated at each boat's current capacity (BoatManager loads first)
	var storage_data: Dictionary = data.get("storages", {})
	for storage_id: String in storage_data.keys():
		get_storage(StringName(storage_id)).load_array(storage_data[storage_id])
	equipped_rod = StringName(data.get("rod", String(STARTING_ROD)))
	equipped_bait = StringName(data.get("bait", String(STARTING_BAIT)))
	var gear: Dictionary = data.get("gear", {})
	equipped_gear[GearData.Slot.LINE] = StringName(gear.get("line", ""))
	equipped_gear[GearData.Slot.HOOK] = StringName(gear.get("hook", ""))
	equipped_gear[GearData.Slot.REEL] = StringName(gear.get("reel", ""))
	if bag.count_item(equipped_bait) == 0:
		var baits: Array[StringName] = available_baits()
		equipped_bait = baits[0] if not baits.is_empty() else &""
	_last_decay_minute = TimeManager.total_minutes
	equipment_changed.emit()


func _on_minute_changed(total_minutes: float) -> void:
	if _last_decay_minute < 0.0 or total_minutes < _last_decay_minute:
		_last_decay_minute = total_minutes
		return
	var elapsed: float = total_minutes - _last_decay_minute
	if elapsed >= 5.0:  # age in 5-minute steps; cheap and precise enough
		age_fish(elapsed)
		_last_decay_minute = total_minutes


func _on_bag_changed() -> void:
	bag_changed.emit()
