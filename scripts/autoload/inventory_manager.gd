extends Node
## The player's bag, boat storage and equipped rod/bait. Also ages caught fish.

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
const BOAT_CAPACITY: Dictionary = {&"bangka": 6}

var bag: Inventory
var storages: Dictionary = {}
var equipped_rod: StringName = STARTING_ROD
var equipped_bait: StringName = STARTING_BAIT

var _last_decay_minute: float = -1.0


func _ready() -> void:
	bag = Inventory.new(BAG_SIZE, ContentRegistry.stack_limit)
	bag.changed.connect(_on_bag_changed)
	TimeManager.minute_changed.connect(_on_minute_changed)


func reset_for_new_game() -> void:
	bag.clear()
	for storage: Inventory in storages.values():
		storage.clear()
	for item_id: StringName in STARTING_ITEMS.keys():
		bag.add_item(item_id, STARTING_ITEMS[item_id])
	equipped_rod = STARTING_ROD
	equipped_bait = STARTING_BAIT
	_last_decay_minute = TimeManager.total_minutes
	equipment_changed.emit()


func get_storage(storage_id: StringName) -> Inventory:
	if not storages.has(storage_id):
		var storage := Inventory.new(int(BOAT_CAPACITY.get(storage_id, 6)), ContentRegistry.stack_limit)
		storage.changed.connect(func() -> void: storage_changed.emit(storage_id))
		storages[storage_id] = storage
	return storages[storage_id]


func get_rod() -> RodData:
	return ContentRegistry.get_rod(equipped_rod)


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


func age_fish(minutes: float) -> void:
	if minutes <= 0.0:
		return
	var inventories: Array[Inventory] = [bag]
	for storage: Inventory in storages.values():
		inventories.append(storage)
	for inventory: Inventory in inventories:
		for fish: FishInstance in inventory.all_fish():
			fish.decay(minutes, FRESHNESS_LOSS_PER_MINUTE)


func to_save_data() -> Dictionary:
	var storage_data: Dictionary = {}
	for storage_id: StringName in storages.keys():
		storage_data[String(storage_id)] = (storages[storage_id] as Inventory).to_array()
	return {
		"bag": bag.to_array(),
		"storages": storage_data,
		"rod": String(equipped_rod),
		"bait": String(equipped_bait),
	}


func load_save_data(data: Dictionary) -> void:
	bag.load_array(data.get("bag", []))
	for storage: Inventory in storages.values():
		storage.clear()
	var storage_data: Dictionary = data.get("storages", {})
	for storage_id: String in storage_data.keys():
		get_storage(StringName(storage_id)).load_array(storage_data[storage_id])
	equipped_rod = StringName(data.get("rod", String(STARTING_ROD)))
	equipped_bait = StringName(data.get("bait", String(STARTING_BAIT)))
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
