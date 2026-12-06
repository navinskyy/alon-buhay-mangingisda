extends RefCounted
## Inventory, ItemStack and FishInstance.


func _limits(item_id: StringName) -> int:
	return 5 if item_id == &"bait" else 99


func _fish(species: StringName = &"bangus", weight: float = 1.0) -> FishInstance:
	var fish := FishInstance.new()
	fish.species_id = species
	fish.weight_kg = weight
	fish.length_cm = 40.0
	return fish


func test_items_stack_up_to_limit() -> String:
	var inv := Inventory.new(4, _limits)
	var left: int = inv.add_item(&"bait", 12)
	if left != 0:
		return "expected everything to fit, %d left" % left
	if inv.get_slot(0).quantity != 5 or inv.get_slot(1).quantity != 5 or inv.get_slot(2).quantity != 2:
		return "unexpected stacks: %s" % [inv.to_array()]
	return ""


func test_overflow_is_returned() -> String:
	var inv := Inventory.new(2, _limits)
	var left: int = inv.add_item(&"bait", 13)
	return "" if left == 3 and inv.count_item(&"bait") == 10 else "left=%d count=%d" % [left, inv.count_item(&"bait")]


func test_tops_up_existing_stack_first() -> String:
	var inv := Inventory.new(3, _limits)
	inv.add_item(&"bait", 3)
	inv.add_item(&"bait", 2)
	return "" if inv.get_slot(0).quantity == 5 and inv.get_slot(1) == null else "did not top up: %s" % [inv.to_array()]


func test_fish_never_stack() -> String:
	var inv := Inventory.new(3, _limits)
	inv.add_fish(_fish())
	inv.add_fish(_fish())
	return "" if inv.fish_count() == 2 and inv.get_slot(1).is_fish() else "fish stacked"


func test_add_fish_fails_when_full() -> String:
	var inv := Inventory.new(1, _limits)
	inv.add_fish(_fish())
	return "" if not inv.add_fish(_fish()) and inv.is_full() else "accepted fish into a full bag"


func test_remove_is_all_or_nothing() -> String:
	var inv := Inventory.new(3, _limits)
	inv.add_item(&"bait", 7)
	if inv.remove_item(&"bait", 8):
		return "removed more than available"
	if not inv.remove_item(&"bait", 6) or inv.count_item(&"bait") != 1:
		return "count after removal: %d" % inv.count_item(&"bait")
	return ""


func test_transfer_fish_between_inventories() -> String:
	var bag := Inventory.new(2, _limits)
	var boat := Inventory.new(2, _limits)
	bag.add_fish(_fish(&"tilapia"))
	if not bag.transfer_slot(0, boat):
		return "transfer failed"
	return "" if bag.fish_count() == 0 and boat.fish_count() == 1 else "fish not moved"


func test_transfer_partial_items() -> String:
	var bag := Inventory.new(1, _limits)
	var boat := Inventory.new(1, _limits)
	bag.add_item(&"bait", 5)
	boat.add_item(&"bait", 3)
	var all_moved: bool = bag.transfer_slot(0, boat)
	if all_moved or bag.count_item(&"bait") != 3 or boat.count_item(&"bait") != 5:
		return "bag=%d boat=%d" % [bag.count_item(&"bait"), boat.count_item(&"bait")]
	return ""


func test_save_round_trip() -> String:
	var inv := Inventory.new(4, _limits)
	inv.add_item(&"bait", 4)
	var fish: FishInstance = _fish(&"maya_maya", 2.345)
	fish.quality = FishInstance.Quality.EXCELLENT
	fish.freshness = 0.5
	inv.add_fish(fish)
	var copy := Inventory.new(4, _limits)
	copy.load_array(JSON.parse_string(JSON.stringify(inv.to_array())))
	var loaded: FishInstance = copy.get_slot(1).fish
	if copy.count_item(&"bait") != 4 or loaded == null:
		return "contents lost: %s" % [copy.to_array()]
	if loaded.species_id != &"maya_maya" or not is_equal_approx(loaded.weight_kg, 2.345) \
			or loaded.quality != FishInstance.Quality.EXCELLENT or not is_equal_approx(loaded.freshness, 0.5):
		return "fish changed: %s" % [loaded.to_dict()]
	return ""


func test_freshness_decay_and_labels() -> String:
	var fish: FishInstance = _fish()
	fish.decay(60.0, 0.005)
	if not is_equal_approx(fish.freshness, 0.7) or fish.get_freshness_label() != "Okay":
		return "freshness %f (%s)" % [fish.freshness, fish.get_freshness_label()]
	fish.decay(1000.0, 0.005)
	return "" if fish.freshness == 0.0 and fish.get_freshness_label() == "Spoiled" else "did not clamp"


func test_value_estimate() -> String:
	var species := FishData.new()
	species.weight_kg = Vector2(1.0, 3.0)
	species.base_price = 100
	var fish: FishInstance = _fish(&"x", 2.0)
	var ordinary: int = fish.estimate_value(species)
	fish.quality = FishInstance.Quality.PERFECT
	var perfect: int = fish.estimate_value(species)
	if ordinary != 100 or perfect != 200:
		return "ordinary=%d perfect=%d" % [ordinary, perfect]
	species.protected = true
	return "" if fish.estimate_value(species) == 0 else "protected fish should have no value"
