extends RefCounted
## Bantay: feeding the stray, adoption, his bark and his morning finds.


func _at(day: int) -> void:
	TimeManager.total_minutes = (day - 1) * TimeManager.MINUTES_PER_DAY + 9 * 60.0


func _give_fish(count: int) -> void:
	var rng := RandomNumberGenerator.new()
	for i: int in count:
		InventoryManager.bag.add_fish(FishGenerator.generate(ContentRegistry.get_fish(&"galunggong"), rng, 0.3))


func test_three_days_of_fish_to_adopt() -> String:
	PetManager.reset()
	InventoryManager.reset_for_new_game()
	_at(1)
	if not "\n".join(PetManager.feed()).contains("fish to give"):
		return "with no fish, he only sniffs"
	_give_fish(5)
	PetManager.feed()
	PetManager.feed()
	if PetManager.feedings != 1 or InventoryManager.bag.fish_count() != 4:
		return "one meal a day (fed %d)" % PetManager.feedings
	_at(2)
	PetManager.feed()
	_at(3)
	var lines: PackedStringArray = PetManager.feed()
	if not PetManager.adopted or not "\n".join(lines).contains("Bantay"):
		return "three days of fish should win him over"
	var saved: Dictionary = PetManager.to_save_data()
	PetManager.reset()
	PetManager.load_save_data(saved)
	InventoryManager.reset_for_new_game()
	return "" if PetManager.adopted else "adoption not saved"


func test_bark_bonus_and_morning_find() -> String:
	PetManager.reset()
	InventoryManager.reset_for_new_game()
	var before: float = InventoryManager.get_fishing_stats().hook_window_bonus
	PetManager.adopted = true
	var bonus: float = InventoryManager.get_fishing_stats().hook_window_bonus - before
	if not is_equal_approx(bonus, PetManager.HOOK_BONUS):
		return "Bantay should add hook time (%.2f)" % bonus
	_at(4)
	PetManager.pet()
	var items_before: int = 0
	for find: Array in PetManager.FINDS:
		items_before += InventoryManager.bag.count_item(find[0])
	PetManager._on_day_changed(5)
	var items_after: int = 0
	for find: Array in PetManager.FINDS:
		items_after += InventoryManager.bag.count_item(find[0])
	PetManager._on_day_changed(9)  # not petted for days: no treasure
	var items_later: int = 0
	for find: Array in PetManager.FINDS:
		items_later += InventoryManager.bag.count_item(find[0])
	PetManager.reset()
	InventoryManager.reset_for_new_game()
	if items_after <= items_before:
		return "a petted Bantay digs something up overnight"
	return "" if items_later == items_after else "he shouldn't dig if nobody pets him"
