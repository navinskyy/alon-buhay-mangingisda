class_name ItemStack
extends RefCounted
## The contents of one inventory slot: a quantity of an item, or one fish.

var item_id: StringName = &""
var quantity: int = 0
## Set when this slot holds a fish (quantity is then always 1).
var fish: FishInstance = null


static func of_item(id: StringName, amount: int) -> ItemStack:
	var stack := ItemStack.new()
	stack.item_id = id
	stack.quantity = amount
	return stack


static func of_fish(caught: FishInstance) -> ItemStack:
	var stack := ItemStack.new()
	stack.item_id = caught.species_id
	stack.quantity = 1
	stack.fish = caught
	return stack


func is_fish() -> bool:
	return fish != null


func to_dict() -> Dictionary:
	if is_fish():
		return {"fish": fish.to_dict()}
	return {"item": String(item_id), "quantity": quantity}


static func from_dict(data: Dictionary) -> ItemStack:
	if data.has("fish"):
		return ItemStack.of_fish(FishInstance.from_dict(data["fish"]))
	return ItemStack.of_item(StringName(data.get("item", "")), int(data.get("quantity", 0)))
