extends Node
## Cooking at the kalan and the meal you last ate. One meal's buff is active
## at a time; it lasts a number of in-game hours, then fades.

signal meal_changed
signal cooked(dish: DishData)

var meal_id: StringName = &""
## TimeManager.total_minutes when the meal wears off.
var meal_ends: float = 0.0


func _ready() -> void:
	TimeManager.minute_changed.connect(_on_minute_changed)


## The dish whose buff is active, or null.
func active_meal() -> DishData:
	if meal_id == &"" or TimeManager.total_minutes >= meal_ends:
		return null
	return ContentRegistry.get_item(meal_id) as DishData


## In-game minutes until the meal wears off (0 if none).
func minutes_left() -> float:
	return maxf(0.0, meal_ends - TimeManager.total_minutes) if active_meal() != null else 0.0


func all_dishes() -> Array[DishData]:
	var result: Array[DishData] = []
	for item: ItemData in ContentRegistry.all_items():
		if item is DishData:
			result.append(item)
	result.sort_custom(func(a: DishData, b: DishData) -> bool: return a.base_price < b.base_price)
	return result


## Cooks a dish into the bag. Returns "" on success or the reason it failed.
func cook(dish: DishData) -> String:
	var error: String = Cooking.cook(dish, InventoryManager.bag)
	if error == "":
		InventoryManager.bag_changed.emit()
		AudioManager.play_sfx(&"sizzle")
		cooked.emit(dish)
	return error


## Eats a dish from the bag. Returns "" on success or the reason it failed.
func eat(dish_id: StringName) -> String:
	var dish := ContentRegistry.get_item(dish_id) as DishData
	if dish == null:
		return "You can't eat that"
	if not InventoryManager.bag.remove_item(dish_id, 1):
		return "It's not in your bag"
	meal_id = dish_id
	meal_ends = TimeManager.total_minutes + dish.hours * 60.0 * HouseManager.meal_multiplier()
	InventoryManager.bag_changed.emit()
	InventoryManager.equipment_changed.emit()  # fishing stats changed
	meal_changed.emit()
	AudioManager.play_sfx(&"eat")
	return ""


## Adds the active meal's buff to the fishing stats.
func apply_to(stats: FishingStats) -> void:
	var dish: DishData = active_meal()
	if dish != null:
		dish.apply_to(stats)


func walk_multiplier() -> float:
	var dish: DishData = active_meal()
	return 1.0 + dish.strength if dish != null and dish.buff == DishData.Buff.SPEED else 1.0


func reset() -> void:
	meal_id = &""
	meal_ends = 0.0
	meal_changed.emit()


func to_save_data() -> Dictionary:
	return {"meal": String(meal_id), "ends": meal_ends}


func load_save_data(data: Dictionary) -> void:
	meal_id = StringName(data.get("meal", ""))
	meal_ends = float(data.get("ends", 0.0))
	meal_changed.emit()


func _on_minute_changed(_minutes: float) -> void:
	if meal_id != &"" and TimeManager.total_minutes >= meal_ends:
		meal_id = &""
		InventoryManager.equipment_changed.emit()
		meal_changed.emit()
		GameManager.notify("Your meal has worn off.")
