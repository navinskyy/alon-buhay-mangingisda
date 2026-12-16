extends Node
## Indexes all content Resources under data/ by id, so systems look things up
## by id ("bangus", "bait_bulate") instead of by file path.

const FISH_DIR: String = "res://data/fish"
const ITEM_DIRS: PackedStringArray = [
	"res://data/items", "res://data/rods", "res://data/gear", "res://data/boat_parts", "res://data/dishes"]
const SHOP_DIR: String = "res://data/shops"
const QUEST_DIR: String = "res://data/quests"
const DISCOVERY_DIR: String = "res://data/discoveries"

var _fish: Dictionary = {}
var _items: Dictionary = {}
var _shops: Dictionary = {}
var _quests: Array[QuestData] = []
var _discoveries: Array[DiscoveryData] = []


func _ready() -> void:
	reload()


func reload() -> void:
	_fish.clear()
	_items.clear()
	_shops.clear()
	for resource: Resource in _load_dir(FISH_DIR):
		var fish: FishData = resource as FishData
		if fish != null:
			_fish[fish.id] = fish
	for dir_path: String in ITEM_DIRS:
		for resource: Resource in _load_dir(dir_path):
			var item: ItemData = resource as ItemData
			if item != null:
				_items[item.id] = item
	for resource: Resource in _load_dir(SHOP_DIR):
		var shop: ShopData = resource as ShopData
		if shop != null:
			_shops[shop.id] = shop
	_quests.clear()
	for resource: Resource in _load_dir(QUEST_DIR):
		if resource is QuestData:
			_quests.append(resource as QuestData)
	_quests.sort_custom(func(a: QuestData, b: QuestData) -> bool: return a.order < b.order)
	_discoveries.clear()
	for resource: Resource in _load_dir(DISCOVERY_DIR):
		if resource is DiscoveryData:
			_discoveries.append(resource as DiscoveryData)
	_discoveries.sort_custom(func(a: DiscoveryData, b: DiscoveryData) -> bool: return a.order < b.order)


func get_fish(id: StringName) -> FishData:
	return _fish.get(id)


func all_fish() -> Array[FishData]:
	var result: Array[FishData] = []
	for fish: FishData in _fish.values():
		result.append(fish)
	result.sort_custom(func(a: FishData, b: FishData) -> bool: return String(a.id) < String(b.id))
	return result


func get_item(id: StringName) -> ItemData:
	return _items.get(id)


## Every item (bait, rods, gear, materials, boat parts, dishes), by id.
func all_items() -> Array[ItemData]:
	var result: Array[ItemData] = []
	for item: ItemData in _items.values():
		result.append(item)
	result.sort_custom(func(a: ItemData, b: ItemData) -> bool: return String(a.id) < String(b.id))
	return result


func get_bait(id: StringName) -> BaitData:
	return _items.get(id) as BaitData


func get_rod(id: StringName) -> RodData:
	return _items.get(id) as RodData


## All discoveries, in journal order.
func all_discoveries() -> Array[DiscoveryData]:
	return _discoveries.duplicate()


func get_discovery(id: StringName) -> DiscoveryData:
	for discovery: DiscoveryData in _discoveries:
		if discovery.id == id:
			return discovery
	return null


## All quests in story order.
func all_quests() -> Array[QuestData]:
	return _quests.duplicate()


func get_quest(id: StringName) -> QuestData:
	for quest: QuestData in _quests:
		if quest.id == id:
			return quest
	return null


func get_shop(id: StringName) -> ShopData:
	return _shops.get(id)


func has_item(id: StringName) -> bool:
	return _items.has(id)


func stack_limit(id: StringName) -> int:
	var item: ItemData = get_item(id)
	return item.max_stack if item != null else 1


func display_name(id: StringName) -> String:
	var item: ItemData = get_item(id)
	if item != null:
		return item.display_name
	var fish: FishData = get_fish(id)
	return fish.get_display_name() if fish != null else String(id)


func icon(id: StringName) -> Texture2D:
	var item: ItemData = get_item(id)
	if item != null:
		return item.icon
	var fish: FishData = get_fish(id)
	return fish.icon if fish != null else null


func _load_dir(dir_path: String) -> Array[Resource]:
	var result: Array[Resource] = []
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		return result
	for file_name: String in dir.get_files():
		# Exported builds list "x.tres.remap" instead of "x.tres".
		var clean: String = file_name.trim_suffix(".remap")
		if not (clean.ends_with(".tres") or clean.ends_with(".res")):
			continue
		var resource: Resource = load(dir_path.path_join(clean))
		if resource != null:
			result.append(resource)
	return result
