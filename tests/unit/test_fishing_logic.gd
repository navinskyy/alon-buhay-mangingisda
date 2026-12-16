extends RefCounted
## Fish availability, spawn tables, fish generation and the reeling minigame.


func _species(id: StringName, habitats: Array[StringName], baits: Array[StringName],
		rarity: FishData.Rarity = FishData.Rarity.COMMON, hours: Vector2i = Vector2i(0, 24)) -> FishData:
	var fish := FishData.new()
	fish.id = id
	fish.habitats = habitats
	fish.preferred_baits = baits
	fish.rarity = rarity
	fish.active_hours = hours
	fish.weight_kg = Vector2(1.0, 3.0)
	fish.length_cm = Vector2(20.0, 60.0)
	return fish


func _rng(seed_value: int = 7) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _rod() -> FishingStats:
	var rod := RodData.new()
	rod.catch_zone = 0.3
	rod.reel_power = 1.0
	rod.max_weight_kg = 8.0
	return FishingStats.from_gear(rod, [])


func test_active_hours_including_overnight() -> String:
	var day: FishData = _species(&"a", [&"coastal"], [], FishData.Rarity.COMMON, Vector2i(6, 18))
	var night: FishData = _species(&"b", [&"coastal"], [], FishData.Rarity.COMMON, Vector2i(17, 7))
	var always: FishData = _species(&"c", [&"coastal"], [])
	if not day.is_active_at(6) or day.is_active_at(18) or day.is_active_at(2):
		return "day window wrong"
	if not night.is_active_at(23) or not night.is_active_at(3) or night.is_active_at(12):
		return "overnight window wrong"
	return "" if always.is_active_at(0) and always.is_active_at(23) else "always window wrong"


func test_table_filters_habitat_and_time() -> String:
	var species: Array[FishData] = [
		_species(&"sea", [&"coastal"], []),
		_species(&"pond", [&"freshwater"], []),
		_species(&"night", [&"coastal"], [], FishData.Rarity.COMMON, Vector2i(20, 4)),
	]
	var table: Array[Dictionary] = FishSpawner.build_table(species, &"coastal", 12, &"clear", &"bread")
	if table.size() != 1 or (table[0]["fish"] as FishData).id != &"sea":
		return "unexpected table: %s" % [table.map(func(e: Dictionary) -> StringName: return e["fish"].id)]
	return "" if FishSpawner.build_table(species, &"", 12, &"clear", &"bread").is_empty() else "land had fish"


func test_preferred_bait_and_rarity_weighting() -> String:
	var species: Array[FishData] = [
		_species(&"likes_bread", [&"coastal"], [&"bread"]),
		_species(&"likes_worm", [&"coastal"], [&"worm"]),
		_species(&"rare", [&"coastal"], [&"bread"], FishData.Rarity.RARE),
	]
	var odds: Dictionary = FishSpawner.probabilities(FishSpawner.build_table(species, &"coastal", 12, &"clear", &"bread"))
	if not (odds[&"likes_bread"] > odds[&"likes_worm"] and odds[&"likes_worm"] > odds[&"rare"]):
		return "odds out of order: %s" % odds
	var total: float = 0.0
	for value: float in odds.values():
		total += value
	return "" if is_equal_approx(total, 1.0) else "odds sum to %f" % total


func test_pick_follows_weights() -> String:
	var species: Array[FishData] = [_species(&"common", [&"coastal"], []),
		_species(&"rare", [&"coastal"], [], FishData.Rarity.RARE)]
	var table: Array[Dictionary] = FishSpawner.build_table(species, &"coastal", 12, &"clear", &"none")
	var rng: RandomNumberGenerator = _rng()
	var counts: Dictionary = {&"common": 0, &"rare": 0}
	for i: int in 2000:
		counts[FishSpawner.pick(table, rng).id] += 1
	var rare_share: float = counts[&"rare"] / 2000.0
	return "" if rare_share > 0.04 and rare_share < 0.11 else "rare share %f" % rare_share


func test_generated_fish_within_ranges() -> String:
	var species: FishData = _species(&"bangus", [&"coastal"], [])
	var rng: RandomNumberGenerator = _rng(3)
	for i: int in 500:
		var fish: FishInstance = FishGenerator.generate(species, rng, rng.randf(), 100.0, &"spot")
		if fish.weight_kg < 1.0 or fish.weight_kg > 3.0 or fish.length_cm < 20.0 or fish.length_cm > 60.0:
			return "out of range: %s" % [fish.to_dict()]
		if fish.freshness != 1.0 or fish.location_id != &"spot" or fish.caught_at_minute != 100.0:
			return "metadata wrong"
	return ""


func test_quality_rewards_size_and_skill() -> String:
	if FishGenerator.quality_for(0.1, 0.2) != FishInstance.Quality.ORDINARY:
		return "small sloppy catch should be ordinary"
	if FishGenerator.quality_for(0.9, 0.8) != FishInstance.Quality.EXCELLENT:
		return "big clean catch should be excellent"
	if FishGenerator.quality_for(0.7, 1.0) != FishInstance.Quality.PERFECT:
		return "flawless catch should be perfect"
	return ""


func test_undersized_detection() -> String:
	var species: FishData = _species(&"x", [&"coastal"], [])
	species.min_legal_length_cm = 25.0
	var fish := FishInstance.new()
	fish.length_cm = 20.0
	return "" if FishGenerator.is_undersized(species, fish) else "20 cm should be undersized"


func test_idle_player_loses_the_fish() -> String:
	var species: FishData = _species(&"x", [&"coastal"], [])
	species.difficulty = 5
	var sim := ReelingSimulation.new(species, _rod(), 2.0, _rng())
	sim.fish_position = 0.9
	sim.fish_target = 0.9
	for i: int in 60 * 20:
		if sim.step(1.0 / 60.0, false) != ReelingSimulation.Outcome.ONGOING:
			break
	return "" if sim.outcome == ReelingSimulation.Outcome.ESCAPED else "outcome %d" % sim.outcome


func test_tracking_player_lands_easy_fish() -> String:
	var species: FishData = _species(&"x", [&"coastal"], [])
	species.difficulty = 2
	var sim := ReelingSimulation.new(species, _rod(), 1.0, _rng(11))
	for i: int in 60 * 30:
		var zone_center: float = sim.zone_position + sim.zone_size * 0.5
		var holding: bool = sim.fish_position > zone_center or sim.zone_velocity < -0.4
		if sim.step(1.0 / 60.0, holding) != ReelingSimulation.Outcome.ONGOING:
			break
	if sim.outcome != ReelingSimulation.Outcome.CAUGHT:
		return "outcome %d, progress %f" % [sim.outcome, sim.progress]
	return "" if sim.get_performance() > 0.5 else "performance %f" % sim.get_performance()


func test_heavy_fish_shrink_the_catch_zone() -> String:
	var species: FishData = _species(&"x", [&"deep_sea"], [])
	var light := ReelingSimulation.new(species, _rod(), 2.0, _rng())
	var heavy := ReelingSimulation.new(species, _rod(), 40.0, _rng())
	return "" if heavy.zone_size < light.zone_size else "zone %f vs %f" % [heavy.zone_size, light.zone_size]


func test_clock_formatting() -> String:
	var cases: Dictionary = {0.0: "Day 1  ·  12:00 AM", 365.0: "Day 1  ·  6:05 AM", 1440.0 + 13 * 60: "Day 2  ·  1:00 PM"}
	for minutes: float in cases.keys():
		if TimeManager.format_time(minutes) != cases[minutes]:
			return "%f -> %s" % [minutes, TimeManager.format_time(minutes)]
	return ""


func test_registry_has_all_content() -> String:
	var registry: Node = Engine.get_main_loop().root.get_node("ContentRegistry")
	var ids: Array = registry.all_fish().map(func(f: FishData) -> StringName: return f.id)
	for id: StringName in [&"tilapia", &"bangus", &"galunggong", &"dalag", &"lapu_lapu", &"maya_maya",
			&"tambakol", &"kugtong"]:
		if not ids.has(id):
			return "missing fish %s" % id
	if registry.get_rod(&"rod_kawayan") == null or registry.get_bait(&"bait_hipon") == null:
		return "missing rod or bait"
	var kugtong: FishData = registry.get_fish(&"kugtong")
	return "" if kugtong.protected else "kugtong must be protected"


func test_gear_stacks_on_rod_stats() -> String:
	var rod := RodData.new()
	rod.cast_distance = 60.0
	rod.reel_power = 1.0
	rod.max_weight_kg = 8.0
	var line := GearData.new()
	line.slot = GearData.Slot.LINE
	line.max_weight_bonus = 4.0
	line.tension_bonus = 0.2
	var reel := GearData.new()
	reel.slot = GearData.Slot.REEL
	reel.reel_power_bonus = 0.3
	var hook := GearData.new()
	hook.slot = GearData.Slot.HOOK
	hook.hook_window_bonus = 0.35
	hook.rare_multiplier = 1.25
	var stats: FishingStats = FishingStats.from_gear(rod, [line, reel, hook])
	if not is_equal_approx(stats.max_weight_kg, 12.0) or not is_equal_approx(stats.reel_power, 1.3):
		return "weight %f reel %f" % [stats.max_weight_kg, stats.reel_power]
	if not is_equal_approx(stats.loss_multiplier, 0.8) or not is_equal_approx(stats.hook_window_bonus, 0.35):
		return "loss %f hook %f" % [stats.loss_multiplier, stats.hook_window_bonus]
	return "" if is_equal_approx(stats.rare_multiplier, 1.25) and stats.cast_distance == 60.0 else "rare/cast wrong"


func test_better_gear_wins_more_often() -> String:
	var species: FishData = _species(&"tuna", [&"deep_sea"], [])
	species.difficulty = 8
	species.behavior = FishData.Behavior.SPRINTER
	var basic: FishingStats = _rod()
	var good: FishingStats = _rod()
	good.catch_zone = 0.35
	good.reel_power = 1.5
	good.max_weight_kg = 35.0
	good.loss_multiplier = 0.75
	var wins: Array[int] = [0, 0]
	for setup: int in 2:
		var rng: RandomNumberGenerator = _rng(99)
		for trial: int in 60:
			var sim := ReelingSimulation.new(species, basic if setup == 0 else good, 12.0, rng)
			for i: int in 60 * 40:
				var center: float = sim.zone_position + sim.zone_size * 0.5
				var holding: bool = (sim.fish_position - center) * 3.0 - sim.zone_velocity * 0.8 + 0.1 > 0.0
				if sim.step(1.0 / 60.0, holding) != ReelingSimulation.Outcome.ONGOING:
					break
			if sim.outcome == ReelingSimulation.Outcome.CAUGHT:
				wins[setup] += 1
	return "" if wins[1] > wins[0] else "basic %d vs good %d" % wins


func test_hook_raises_rare_odds() -> String:
	var species: Array[FishData] = [_species(&"common", [&"reef"], []),
		_species(&"uncommon", [&"reef"], [], FishData.Rarity.UNCOMMON)]
	var plain: Dictionary = FishSpawner.probabilities(FishSpawner.build_table(species, &"reef", 12, &"clear", &""))
	var hooked: Dictionary = FishSpawner.probabilities(
			FishSpawner.build_table(species, &"reef", 12, &"clear", &"", 1.5))
	return "" if hooked[&"uncommon"] > plain[&"uncommon"] else "rare multiplier had no effect"


func test_debris_only_at_sea() -> String:
	var rng: RandomNumberGenerator = _rng(5)
	var sea_debris: int = 0
	for i: int in 2000:
		if FishSpawner.roll_debris(rng, &"freshwater") != &"":
			return "debris in the pond"
		if FishSpawner.roll_debris(rng, &"coastal") != &"":
			sea_debris += 1
	var share: float = sea_debris / 2000.0
	return "" if share > 0.05 and share < 0.11 else "debris share %f" % share


func test_island_fish_stay_on_their_island() -> String:
	var all_fish: Array[FishData] = ContentRegistry.all_fish()
	var at_baybay: Array[Dictionary] = FishSpawner.build_table(all_fish, &"reef", 10, &"clear", &"shrimp", 1.0,
			&"barangay_baybay")
	var at_verde: Array[Dictionary] = FishSpawner.build_table(all_fish, &"reef", 10, &"clear", &"shrimp", 1.0,
			&"isla_verde")
	var ids_baybay: Array = at_baybay.map(func(row: Dictionary) -> StringName: return (row["fish"] as FishData).id)
	var ids_verde: Array = at_verde.map(func(row: Dictionary) -> StringName: return (row["fish"] as FishData).id)
	if ids_baybay.has(&"isdang_loro") or not ids_verde.has(&"isdang_loro"):
		return "parrotfish in the wrong place (%s / %s)" % [ids_baybay, ids_verde]
	if not ids_verde.has(&"lapu_lapu"):
		return "fish without a region should live everywhere"
	return ""


func test_trevally_prefers_grey_weather() -> String:
	var all_fish: Array[FishData] = ContentRegistry.all_fish()
	var clear: float = _weight_of(FishSpawner.build_table(all_fish, &"reef", 10, &"clear", &"cutbait", 1.0,
			&"isla_verde"), &"talakitok")
	var rain: float = _weight_of(FishSpawner.build_table(all_fish, &"reef", 10, &"rain", &"cutbait", 1.0,
			&"isla_verde"), &"talakitok")
	return "" if rain > clear * 2.0 else "clear %.2f vs rain %.2f" % [clear, rain]


func _weight_of(table: Array[Dictionary], fish_id: StringName) -> float:
	for row: Dictionary in table:
		if (row["fish"] as FishData).id == fish_id:
			return float(row["weight"])
	return 0.0


func test_quest_fish_bite_more_often() -> String:
	var table: Array[Dictionary] = [{"fish": ContentRegistry.get_fish(&"danggit"), "weight": 100.0},
		{"fish": ContentRegistry.get_fish(&"haring_liwanag"), "weight": 1.0}]
	FishSpawner.boost(table, [&"haring_liwanag"], FishSpawner.QUEST_BOOST)
	if float(table[0]["weight"]) != 100.0 or float(table[1]["weight"]) != FishSpawner.QUEST_BOOST:
		return "boost applied to the wrong fish"
	var night: Array[Dictionary] = FishSpawner.build_table(ContentRegistry.all_fish(), &"reef", 22, &"clear",
			&"shrimp", 1.0, &"bahura_ng_liwanag")
	var day: Array[Dictionary] = FishSpawner.build_table(ContentRegistry.all_fish(), &"reef", 12, &"clear",
			&"shrimp", 1.0, &"bahura_ng_liwanag")
	var at_night: Array = night.map(func(e: Dictionary) -> StringName: return (e["fish"] as FishData).id)
	var by_day: Array = day.map(func(e: Dictionary) -> StringName: return (e["fish"] as FishData).id)
	if not at_night.has(&"haring_liwanag") or by_day.has(&"haring_liwanag"):
		return "the King of Light should only swim at night: %s / %s" % [at_night, by_day]
	return "" if not at_night.has(&"isdang_loro") else "other islands' fish at the reef"
