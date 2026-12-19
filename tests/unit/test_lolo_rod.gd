extends RefCounted
## Lolo's rod: legendary fish bite more often and fight weaker against it.


func test_rod_and_its_quest() -> String:
	var rod: RodData = ContentRegistry.get_item(&"rod_lolo") as RodData
	if rod == null or rod.legendary_multiplier < 2.9 or rod.legendary_power <= 0.0:
		return "Lolo's rod should favour legends"
	var fiberglass: RodData = ContentRegistry.get_item(&"rod_fiberglass") as RodData
	if rod.max_weight_kg < fiberglass.max_weight_kg or rod.tier <= fiberglass.tier:
		return "it should be the best rod in the islands"
	var quest: QuestData = ContentRegistry.get_quest(&"q_bingwit")
	if quest == null or not quest.requires.has(&"q_parola_ilaw") or quest.receiver() != &"mang_tomas" \
			or int(quest.reward_items.get(&"rod_lolo", 0)) != 1:
		return "Mang Isko's quest should end with Mang Tomas handing you the rod"
	return ""


func test_legends_bite_three_times_as_often() -> String:
	var table: Array[Dictionary] = FishSpawner.build_table(ContentRegistry.all_fish(), &"deep_sea", 12, &"cloudy",
			&"squid", 1.0, &"pulo_ng_parola")
	var weights: Dictionary = {}
	for row: Dictionary in table:
		weights[(row["fish"] as FishData).id] = float(row["weight"])
	if not weights.has(&"malasugi"):
		return "no malasugi in the Parola deep on a cloudy noon"
	FishSpawner.boost_rarity(table, FishData.Rarity.LEGENDARY, 3.0)
	for row: Dictionary in table:
		var fish: FishData = row["fish"]
		var expected: float = float(weights[fish.id]) * (3.0 if fish.rarity == FishData.Rarity.LEGENDARY else 1.0)
		if not is_equal_approx(float(row["weight"]), expected):
			return "%s should weigh %.2f, not %.2f" % [fish.id, expected, float(row["weight"])]
	return ""


func test_stronger_against_legends_only() -> String:
	var stats := FishingStats.from_gear(ContentRegistry.get_item(&"rod_lolo") as RodData, [])
	var legend: FishingStats = stats.for_species(ContentRegistry.get_fish(&"malasugi"))
	var common: FishingStats = stats.for_species(ContentRegistry.get_fish(&"galunggong"))
	if not is_equal_approx(legend.reel_power, stats.reel_power + 0.3) or legend.catch_zone <= stats.catch_zone:
		return "more reel power and a wider zone against legends"
	if not is_equal_approx(common.reel_power, stats.reel_power) or not stats.summary().contains("Legends x3"):
		return "no bonus against ordinary fish; the summary should mention legends"
	var plain := FishingStats.from_gear(ContentRegistry.get_item(&"rod_fiberglass") as RodData, [])
	return "" if is_equal_approx(plain.for_species(ContentRegistry.get_fish(&"malasugi")).reel_power, plain.reel_power) \
			else "other rods have no legendary bonus"
