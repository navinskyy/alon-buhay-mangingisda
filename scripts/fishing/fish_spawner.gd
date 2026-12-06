class_name FishSpawner
extends RefCounted
## Decides which fish can bite, how likely each is, and how long a bite takes.
## Pure static functions: everything they need is passed in.

const RARITY_WEIGHTS: Array[float] = [100.0, 35.0, 8.0, 2.0, 0.5]
const PREFERRED_BAIT_BONUS: float = 2.5
const OTHER_BAIT_FACTOR: float = 0.6
const OFF_WEATHER_FACTOR: float = 0.3
const BITE_DELAY_RANGE: Vector2 = Vector2(2.5, 9.0)


## Returns [{"fish": FishData, "weight": float}, ...] for fish that can bite here and now.
static func build_table(species: Array[FishData], habitat: StringName, hour: int,
		weather: StringName, bait_tag: StringName) -> Array[Dictionary]:
	var table: Array[Dictionary] = []
	if habitat == &"":
		return table
	for fish: FishData in species:
		if not fish.lives_in(habitat) or not fish.is_active_at(hour):
			continue
		var weight: float = RARITY_WEIGHTS[fish.rarity]
		weight *= PREFERRED_BAIT_BONUS if fish.preferred_baits.has(bait_tag) else OTHER_BAIT_FACTOR
		if not fish.weather.is_empty() and not fish.weather.has(weather):
			weight *= OFF_WEATHER_FACTOR
		table.append({"fish": fish, "weight": weight})
	return table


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


## Seconds until a bite. Better bait attracts fish faster.
static func bite_delay(rng: RandomNumberGenerator, attraction: float) -> float:
	var base: float = rng.randf_range(BITE_DELAY_RANGE.x, BITE_DELAY_RANGE.y)
	return base / clampf(attraction, 0.1, 3.0)


## Seconds the player has to hook the fish after a bite.
static func hook_window(fish: FishData) -> float:
	return lerpf(1.3, 0.7, (fish.difficulty - 1) / 9.0)
