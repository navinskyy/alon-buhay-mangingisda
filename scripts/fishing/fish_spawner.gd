class_name FishSpawner
extends RefCounted
## Decides which fish can bite, how likely each is, and how long a bite takes.
## Pure static functions: everything they need is passed in.

const RARITY_WEIGHTS: Array[float] = [100.0, 35.0, 8.0, 2.0, 0.5]
const PREFERRED_BAIT_BONUS: float = 2.5
const OTHER_BAIT_FACTOR: float = 0.6
const OFF_WEATHER_FACTOR: float = 0.3
const BITE_DELAY_RANGE: Vector2 = Vector2(2.5, 9.0)
## Chance that a sea bite is debris (rope, bamboo, wire, shells) instead of a fish.
const DEBRIS_CHANCE: float = 0.08
const DEBRIS_TABLE: Dictionary = {&"lubid": 3.0, &"kawayan": 2.0, &"alambre": 1.0, &"kabibe": 3.0}
const SEA_HABITATS: Array[StringName] = [&"coastal", &"reef", &"deep_sea"]
## How much likelier a fish is to bite while an active quest asks for it.
const QUEST_BOOST: float = 12.0


## Returns [{"fish": FishData, "weight": float}, ...] for fish that can bite here and now.
## `rare_multiplier` (from the hook) scales the odds of everything rarer than common.
static func build_table(species: Array[FishData], habitat: StringName, hour: int,
		weather: StringName, bait_tag: StringName, rare_multiplier: float = 1.0,
		region_id: StringName = &"") -> Array[Dictionary]:
	var table: Array[Dictionary] = []
	if habitat == &"":
		return table
	for fish: FishData in species:
		if not fish.lives_in(habitat) or not fish.is_active_at(hour) or not fish.lives_in_region(region_id):
			continue
		var weight: float = RARITY_WEIGHTS[fish.rarity]
		if fish.rarity != FishData.Rarity.COMMON:
			weight *= rare_multiplier
		weight *= PREFERRED_BAIT_BONUS if fish.preferred_baits.has(bait_tag) else OTHER_BAIT_FACTOR
		if not fish.weather.is_empty() and not fish.weather.has(weather):
			weight *= OFF_WEATHER_FACTOR
		table.append({"fish": fish, "weight": weight})
	return table


## Makes the fish an active quest is looking for `factor` times likelier to bite.
static func boost(table: Array[Dictionary], species_ids: Array[StringName], factor: float) -> void:
	for entry: Dictionary in table:
		if species_ids.has((entry["fish"] as FishData).id):
			entry["weight"] = float(entry["weight"]) * factor


## Makes every fish of one rarity `factor` times likelier to bite.
static func boost_rarity(table: Array[Dictionary], rarity: FishData.Rarity, factor: float) -> void:
	if is_equal_approx(factor, 1.0):
		return
	for entry: Dictionary in table:
		if (entry["fish"] as FishData).rarity == rarity:
			entry["weight"] = float(entry["weight"]) * factor


## Weighted random pick. Returns null for an empty table.
static func pick(table: Array[Dictionary], rng: RandomNumberGenerator) -> FishData:
	var total: float = 0.0
	for entry: Dictionary in table:
		total += float(entry["weight"])
	if total <= 0.0:
		return null
	var roll: float = rng.randf() * total
	for entry: Dictionary in table:
		roll -= float(entry["weight"])
		if roll <= 0.0:
			return entry["fish"]
	return table.back()["fish"]


## Chance (0..1) of each species in a table, for UI and tests.
static func probabilities(table: Array[Dictionary]) -> Dictionary:
	var total: float = 0.0
	for entry: Dictionary in table:
		total += float(entry["weight"])
	var result: Dictionary = {}
	for entry: Dictionary in table:
		result[(entry["fish"] as FishData).id] = float(entry["weight"]) / total if total > 0.0 else 0.0
	return result


## Returns a debris item id when a sea bite turns out to be junk, else &"".
static func roll_debris(rng: RandomNumberGenerator, habitat: StringName) -> StringName:
	if not SEA_HABITATS.has(habitat) or rng.randf() >= DEBRIS_CHANCE:
		return &""
	var total: float = 0.0
	for weight: float in DEBRIS_TABLE.values():
		total += weight
	var roll: float = rng.randf() * total
	for item_id: StringName in DEBRIS_TABLE.keys():
		roll -= float(DEBRIS_TABLE[item_id])
		if roll <= 0.0:
			return item_id
	return DEBRIS_TABLE.keys().back()


## Seconds until a bite. Better bait attracts fish faster.
static func bite_delay(rng: RandomNumberGenerator, attraction: float) -> float:
	var base: float = rng.randf_range(BITE_DELAY_RANGE.x, BITE_DELAY_RANGE.y)
	return base / clampf(attraction, 0.1, 3.0)


## Seconds the player has to hook the fish after a bite.
static func hook_window(fish: FishData, bonus: float = 0.0) -> float:
	var base: float = lerpf(1.3, 0.7, (fish.difficulty - 1) / 9.0) if fish != null else 1.2
	return base + maxf(bonus, 0.0)
