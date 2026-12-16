extends RefCounted
## Fiesta days and the Paligsahan fishing tournament.


func _at(day: int, hour: float) -> void:
	TimeManager.total_minutes = (day - 1) * TimeManager.MINUTES_PER_DAY + hour * 60.0


func test_fiesta_every_seventh_day() -> String:
	if FiestaManager.is_fiesta(6) or not FiestaManager.is_fiesta(7) or not FiestaManager.is_fiesta(14):
		return "fiesta should fall on days 7, 14, 21..."
	_at(3, 10.0)
	var next: int = FiestaManager.next_fiesta_day()
	_at(7, 10.0)
	return "" if next == 7 and FiestaManager.next_fiesta_day() == 7 else "next fiesta wrong: %d" % next


func test_rivals_fixed_per_day_and_improve_with_you() -> String:
	var a: Array[Dictionary] = FiestaManager.rivals(7, 1)
	var b: Array[Dictionary] = FiestaManager.rivals(7, 1)
	if a.size() != 3 or a != b:
		return "rivals should be the same all day"
	if float(a[0]["weight"]) < float(a[2]["weight"]):
		return "rivals should be sorted heaviest first"
	var pros: Array[Dictionary] = FiestaManager.rivals(7, 5)
	return "" if float(pros[0]["weight"]) > float(a[0]["weight"]) else "rivals don't get better"


func test_tournament_from_entry_to_prize() -> String:
	FiestaManager.reset()
	EconomyManager.wallet.set_balance(100)
	_at(7, 9.0)
	if FiestaManager.talk_to(&"aling_rosa").size() > 0:
		return "only Kapitana Elena runs the tournament"
	FiestaManager.talk_to(FiestaManager.HOST)
	if not FiestaManager.is_registered() or EconomyManager.get_money() != 80:
		return "entering should cost ₱20"
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var small: FishInstance = FishGenerator.generate(ContentRegistry.get_fish(&"galunggong"), rng, 0.2)
	var big: FishInstance = FishGenerator.generate(ContentRegistry.get_fish(&"malasugi"), rng, 0.9)
	FishingManager.record_catch(big, false)
	FishingManager.record_catch(small, true)
	if FiestaManager.best_species != &"malasugi":
		return "your heaviest fish should count, kept or not"
	_at(7, 18.0)
	var lines: PackedStringArray = FiestaManager.talk_to(FiestaManager.HOST)
	if FiestaManager.place() != 1 or not "\n".join(lines).contains("gold"):
		return "a malasugi should win (%s)" % "\n".join(lines)
	if InventoryManager.bag.count_item(&"tropeo_ginto") != 1 or EconomyManager.get_money() != 680 \
			or FiestaManager.wins != 1:
		return "prize not given (₱%d)" % EconomyManager.get_money()
	FiestaManager.talk_to(FiestaManager.HOST)
	if InventoryManager.bag.count_item(&"tropeo_ginto") != 1:
		return "the prize was given twice"
	var saved: Dictionary = FiestaManager.to_save_data()
	FiestaManager.reset()
	FiestaManager.load_save_data(saved)
	InventoryManager.bag.remove_item(&"tropeo_ginto", 1)
	return "" if FiestaManager.wins == 1 and FiestaManager.claimed_day == 7 else "results not saved"


func test_late_catches_and_other_days_dont_count() -> String:
	FiestaManager.reset()
	EconomyManager.wallet.set_balance(100)
	_at(8, 9.0)
	if not FiestaManager.talk_to(FiestaManager.HOST).is_empty():
		return "no tournament on a normal day"
	_at(14, 16.0)
	FiestaManager.talk_to(FiestaManager.HOST)
	_at(14, 17.5)
	var rng := RandomNumberGenerator.new()
	var fish: FishInstance = FishGenerator.generate(ContentRegistry.get_fish(&"tanigue"), rng, 0.5)
	FishingManager.record_catch(fish, false)
	return "" if FiestaManager.best_weight == 0.0 else "a catch after 5 PM counted"
