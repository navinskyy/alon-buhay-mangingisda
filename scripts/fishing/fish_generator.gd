class_name FishGenerator
extends RefCounted
## Rolls the weight, length and quality of a caught fish.

## Higher = more small fish, fewer trophies.
const SIZE_SKEW: float = 1.8


## `performance` (0..1) is how cleanly the fish was reeled in (time spent in the catch zone).
static func generate(species: FishData, rng: RandomNumberGenerator, performance: float,
		caught_at_minute: float = 0.0, location: StringName = &"") -> FishInstance:
	var size_roll: float = pow(rng.randf(), SIZE_SKEW)
	var length_roll: float = clampf(size_roll + rng.randfn(0.0, 0.04), 0.0, 1.0)
	var fish := FishInstance.new()
	fish.species_id = species.id
	fish.weight_kg = snappedf(lerpf(species.weight_kg.x, species.weight_kg.y, size_roll), 0.01)
	fish.length_cm = snappedf(lerpf(species.length_cm.x, species.length_cm.y, length_roll), 0.1)
	fish.quality = FishGenerator.quality_for(size_roll, performance)
	fish.freshness = 1.0
	fish.caught_at_minute = caught_at_minute
	fish.location_id = location
	return fish


static func quality_for(size_roll: float, performance: float) -> FishInstance.Quality:
	var score: float = 0.55 * clampf(size_roll, 0.0, 1.0) + 0.45 * clampf(performance, 0.0, 1.0)
	if performance >= 0.999 and score >= 0.6:
		return FishInstance.Quality.PERFECT
	if score >= 0.7:
		return FishInstance.Quality.EXCELLENT
	if score >= 0.45:
		return FishInstance.Quality.FINE
	return FishInstance.Quality.ORDINARY


static func is_undersized(species: FishData, fish: FishInstance) -> bool:
	return species.min_legal_length_cm > 0.0 and fish.length_cm < species.min_legal_length_cm
