class_name Cooking
extends RefCounted
## Cooking rules: what's missing for a dish, which fish go into the pot, and
## cooking it safely (nothing is used up unless the dish fits in the bag).


## Fish that may be cooked: never legendary or protected ones. Least valuable first.
static func pot_fish(inventory: Inventory) -> Array[FishInstance]:
	var result: Array[FishInstance] = []
	for fish: FishInstance in inventory.all_fish():
		var species: FishData = ContentRegistry.get_fish(fish.species_id)
		if species == null or species.protected or species.rarity == FishData.Rarity.LEGENDARY:
			continue
		result.append(fish)
	result.sort_custom(func(a: FishInstance, b: FishInstance) -> bool:
		return a.estimate_value(ContentRegistry.get_fish(a.species_id)) \
				< b.estimate_value(ContentRegistry.get_fish(b.species_id)))
	return result


## Human-readable reasons the dish can't be cooked. Empty = can cook.
static func missing(dish: DishData, inventory: Inventory) -> PackedStringArray:
	var problems: PackedStringArray = []
	for item_id: StringName in dish.ingredients.keys():
		var need: int = int(dish.ingredients[item_id]) - inventory.count_item(item_id)
		if need > 0:
			var item: ItemData = ContentRegistry.get_item(item_id)
			problems.append("Need %d more %s" % [need, item.display_name if item != null else String(item_id)])
	var fish_short: int = dish.fish_needed - pot_fish(inventory).size()
	if fish_short > 0:
		problems.append("Need %d more fish" % fish_short)
	return problems


## Cooks once. Returns "" on success, or the reason it failed (nothing changes then).
static func cook(dish: DishData, inventory: Inventory) -> String:
	var problems: PackedStringArray = missing(dish, inventory)
	if not problems.is_empty():
		return problems[0]
	var fish: Array[FishInstance] = pot_fish(inventory).slice(0, dish.fish_needed)
	for one: FishInstance in fish:
		inventory.take_slot(inventory.find_fish(one))
	for item_id: StringName in dish.ingredients.keys():
		inventory.remove_item(item_id, int(dish.ingredients[item_id]))
	if inventory.add_item(dish.id, 1) > 0:
		for item_id: StringName in dish.ingredients.keys():  # roll back
			inventory.add_item(item_id, int(dish.ingredients[item_id]))
		for one: FishInstance in fish:
			inventory.add_fish(one)
		return "No room in your bag"
	return ""
