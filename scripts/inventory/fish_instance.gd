class_name FishInstance
extends RefCounted
## One caught fish: its own weight, size, quality and freshness.
## References its species by id so saves stay small and survive data edits.

enum Quality { ORDINARY, FINE, EXCELLENT, PERFECT }

const QUALITY_NAMES: PackedStringArray = ["Ordinary", "Fine", "Excellent", "Perfect"]
## Sell-price multiplier per quality (used by the market in Phase 3).
const QUALITY_MULTIPLIERS: Array[float] = [1.0, 1.25, 1.5, 2.0]

var species_id: StringName
var weight_kg: float = 0.0
var length_cm: float = 0.0
var quality: Quality = Quality.ORDINARY
## 1.0 = just caught, 0.0 = spoiled.
var freshness: float = 1.0
## In-game minute (TimeManager.total_minutes) when it was caught.
var caught_at_minute: float = 0.0
var location_id: StringName = &""


func get_quality_name() -> String:
	return QUALITY_NAMES[quality]


func get_freshness_label() -> String:
	if freshness >= 0.75:
		return "Fresh"
	if freshness >= 0.4:
		return "Okay"
	if freshness > 0.0:
		return "Stale"
	return "Spoiled"


## Lowers freshness by `minutes` of game time. `rate_per_minute` is the fraction lost per minute.
func decay(minutes: float, rate_per_minute: float) -> void:
	freshness = clampf(freshness - minutes * rate_per_minute, 0.0, 1.0)


## Estimated market value in pesos (the market in Phase 3 adds demand).
func estimate_value(species: FishData) -> int:
	if species == null or species.protected:
		return 0
	var size_factor: float = pow(maxf(weight_kg, 0.01) / maxf(species.average_weight(), 0.01), 0.7)
	var fresh_factor: float = lerpf(0.3, 1.0, freshness)
	return maxi(1, roundi(species.base_price * size_factor * QUALITY_MULTIPLIERS[quality] * fresh_factor))


func to_dict() -> Dictionary:
	return {
		"species": String(species_id),
		"weight": snappedf(weight_kg, 0.001),
		"length": snappedf(length_cm, 0.1),
		"quality": int(quality),
		"freshness": snappedf(freshness, 0.0001),
		"caught_at": caught_at_minute,
		"location": String(location_id),
	}


static func from_dict(data: Dictionary) -> FishInstance:
	var fish := FishInstance.new()
	fish.species_id = StringName(data.get("species", ""))
	fish.weight_kg = float(data.get("weight", 0.0))
	fish.length_cm = float(data.get("length", 0.0))
	fish.quality = clampi(int(data.get("quality", 0)), 0, Quality.size() - 1) as Quality
	fish.freshness = clampf(float(data.get("freshness", 1.0)), 0.0, 1.0)
	fish.caught_at_minute = float(data.get("caught_at", 0.0))
	fish.location_id = StringName(data.get("location", ""))
	return fish
