class_name Inventory
extends RefCounted
## A fixed number of slots holding ItemStacks. Pure logic (no nodes).
##
## Items stack up to their max stack size; fish never stack.
## Stack limits come from a Callable so tests don't need the content registry.

signal changed

var slots: Array[ItemStack] = []
var _stack_limit: Callable


## `stack_limit` is called as stack_limit(item_id) -> int. Defaults to 99 for everything.
func _init(size: int = 16, stack_limit: Callable = Callable()) -> void:
	slots.resize(maxi(size, 0))
	_stack_limit = stack_limit


## Adds empty slots up to `new_size`. Never shrinks (nothing is ever lost).
func grow(new_size: int) -> void:
	if new_size > slots.size():
		slots.resize(new_size)
		changed.emit()


## Empties the inventory and sets its size (a new game's fresh bag).
func reset(new_size: int) -> void:
	slots.clear()
	slots.resize(maxi(new_size, 0))
	changed.emit()


func size() -> int:
	return slots.size()


func get_slot(index: int) -> ItemStack:
	return slots[index] if index >= 0 and index < slots.size() else null


func is_full() -> bool:
	return first_empty_slot() == -1


func first_empty_slot() -> int:
	for i: int in slots.size():
		if slots[i] == null:
			return i
	return -1


func count_item(item_id: StringName) -> int:
	var total: int = 0
	for stack: ItemStack in slots:
		if stack != null and not stack.is_fish() and stack.item_id == item_id:
			total += stack.quantity
	return total


func fish_count() -> int:
	var total: int = 0
	for stack: ItemStack in slots:
		if stack != null and stack.is_fish():
			total += 1
	return total


## How many of `item_id` could still be added.
func space_for(item_id: StringName) -> int:
	var limit: int = _limit(item_id)
	var space: int = 0
	for stack: ItemStack in slots:
		if stack == null:
			space += limit
		elif not stack.is_fish() and stack.item_id == item_id:
			space += maxi(0, limit - stack.quantity)
	return space


## Adds up to `amount`, topping up existing stacks first. Returns how many did NOT fit.
func add_item(item_id: StringName, amount: int) -> int:
	if amount <= 0 or item_id == &"":
		return maxi(amount, 0)
	var remaining: int = amount
	var limit: int = _limit(item_id)
	for stack: ItemStack in slots:
		if remaining == 0:
			break
		if stack != null and not stack.is_fish() and stack.item_id == item_id and stack.quantity < limit:
			var moved: int = mini(limit - stack.quantity, remaining)
			stack.quantity += moved
			remaining -= moved
	while remaining > 0:
		var empty: int = first_empty_slot()
		if empty == -1:
			break
		var moved_new: int = mini(limit, remaining)
		slots[empty] = ItemStack.of_item(item_id, moved_new)
		remaining -= moved_new
	if remaining != amount:
		changed.emit()
	return remaining


## Removes `amount` if available (all or nothing). Returns true on success.
func remove_item(item_id: StringName, amount: int) -> bool:
	if amount <= 0 or count_item(item_id) < amount:
		return false
	var remaining: int = amount
	for i: int in range(slots.size() - 1, -1, -1):
		var stack: ItemStack = slots[i]
		if stack == null or stack.is_fish() or stack.item_id != item_id:
			continue
		var taken: int = mini(stack.quantity, remaining)
		stack.quantity -= taken
		remaining -= taken
		if stack.quantity == 0:
			slots[i] = null
		if remaining == 0:
			break
	changed.emit()
	return true


## Puts a fish in the first empty slot. Returns false when full.
func add_fish(fish: FishInstance) -> bool:
	var empty: int = first_empty_slot()
	if empty == -1 or fish == null:
		return false
	slots[empty] = ItemStack.of_fish(fish)
	changed.emit()
	return true


## Empties a slot and returns what was in it.
func take_slot(index: int) -> ItemStack:
	var stack: ItemStack = get_slot(index)
	if stack != null:
		slots[index] = null
		changed.emit()
	return stack


## Moves a whole slot into another inventory. Returns true if everything moved.
func transfer_slot(index: int, target: Inventory) -> bool:
	var stack: ItemStack = get_slot(index)
	if stack == null or target == null:
		return false
	if stack.is_fish():
		if not target.add_fish(stack.fish):
			return false
		slots[index] = null
		changed.emit()
		return true
	var left: int = target.add_item(stack.item_id, stack.quantity)
	if left == stack.quantity:
		return false
	stack.quantity = left
	if left == 0:
		slots[index] = null
	changed.emit()
	return left == 0


func count_fish(species_id: StringName) -> int:
	var total: int = 0
	for stack: ItemStack in slots:
		if stack != null and stack.is_fish() and stack.item_id == species_id:
			total += 1
	return total


## Removes `count` fish of a species (all or nothing), freshest-last, and returns them.
func remove_fish(species_id: StringName, count: int) -> Array[FishInstance]:
	var removed: Array[FishInstance] = []
	if count <= 0 or count_fish(species_id) < count:
		return removed
	for i: int in slots.size():
		var stack: ItemStack = slots[i]
		if stack != null and stack.is_fish() and stack.item_id == species_id:
			removed.append(stack.fish)
			slots[i] = null
			if removed.size() == count:
				break
	changed.emit()
	return removed


## Index of the slot holding exactly this fish, or -1.
func find_fish(fish: FishInstance) -> int:
	for i: int in slots.size():
		if slots[i] != null and slots[i].fish == fish:
			return i
	return -1


func all_fish() -> Array[FishInstance]:
	var result: Array[FishInstance] = []
	for stack: ItemStack in slots:
		if stack != null and stack.is_fish():
			result.append(stack.fish)
	return result


func clear() -> void:
	for i: int in slots.size():
		slots[i] = null
	changed.emit()


func to_array() -> Array:
	var result: Array = []
	for stack: ItemStack in slots:
		result.append(null if stack == null else stack.to_dict())
	return result


func load_array(data: Array) -> void:
	for i: int in slots.size():
		slots[i] = null
		if i < data.size() and data[i] is Dictionary:
			var stack: ItemStack = ItemStack.from_dict(data[i])
			if stack.item_id != &"" and stack.quantity > 0:
				slots[i] = stack
	changed.emit()


func _limit(item_id: StringName) -> int:
	if _stack_limit.is_valid():
		return maxi(1, int(_stack_limit.call(item_id)))
	return 99
