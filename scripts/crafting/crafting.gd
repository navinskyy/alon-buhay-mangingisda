class_name Crafting
extends RefCounted
## Crafting rules: what's missing for a recipe, and crafting it safely
## (all inputs and the fee are taken only if the output fits).


## Human-readable reasons the recipe can't be crafted. Empty = can craft.
static func missing(recipe: RecipeData, inventory: Inventory, wallet: Wallet, level: int) -> PackedStringArray:
	var problems: PackedStringArray = []
	if level < recipe.required_level:
		problems.append("Needs reputation level %d" % recipe.required_level)
	for item_id: StringName in recipe.inputs.keys():
		var have: int = inventory.count_item(item_id)
		var need: int = int(recipe.inputs[item_id])
		if have < need:
			problems.append("Need %d more %s" % [need - have, item_id])
	for species_id: StringName in recipe.fish_inputs.keys():
		var have_fish: int = inventory.count_fish(species_id)
		var need_fish: int = int(recipe.fish_inputs[species_id])
		if have_fish < need_fish:
			problems.append("Need %d more %s" % [need_fish - have_fish, species_id])
	if not wallet.can_afford(recipe.fee):
		problems.append("Need ₱%d for the work" % recipe.fee)
	return problems


static func can_craft(recipe: RecipeData, inventory: Inventory, wallet: Wallet, level: int) -> bool:
	return missing(recipe, inventory, wallet, level).is_empty()


## Crafts once. Returns "" on success, or the reason it failed (nothing changes then).
static func craft(recipe: RecipeData, inventory: Inventory, wallet: Wallet, level: int) -> String:
	var problems: PackedStringArray = missing(recipe, inventory, wallet, level)
	if not problems.is_empty():
		return problems[0]
	var removed_fish: Array[FishInstance] = []
	for item_id: StringName in recipe.inputs.keys():
		inventory.remove_item(item_id, int(recipe.inputs[item_id]))
	for species_id: StringName in recipe.fish_inputs.keys():
		removed_fish.append_array(inventory.remove_fish(species_id, int(recipe.fish_inputs[species_id])))
	var leftover: int = inventory.add_item(recipe.output_id, recipe.output_quantity)
	if leftover > 0:
		# Roll back: take out what did fit, and give every input back.
		inventory.remove_item(recipe.output_id, recipe.output_quantity - leftover)
		for item_id: StringName in recipe.inputs.keys():
			inventory.add_item(item_id, int(recipe.inputs[item_id]))
		for fish: FishInstance in removed_fish:
			inventory.add_fish(fish)
		return "No room in your bag"
	wallet.withdraw(recipe.fee)
	return ""
