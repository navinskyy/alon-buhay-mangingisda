class_name Market
extends RefCounted
## Fish prices at the market. Each species has a demand multiplier that drops
## as you sell it and recovers a little every day. One "fish of the day" sells
## for a bonus. Pure logic: no nodes, no autoloads.

const MIN_DEMAND: float = 0.5
const MAX_DEMAND: float = 1.15
const DROP_PER_SALE: float = 0.05
const DAILY_RECOVERY: float = 0.15
const FEATURED_BONUS: float = 1.3

## species id (String) -> demand multiplier. Missing = 1.0.
var demand: Dictionary = {}
var featured: StringName = &""
var day: int = 0


func get_demand(species_id: StringName) -> float:
	return float(demand.get(String(species_id), 1.0))


func price_multiplier(species_id: StringName) -> float:
	var bonus: float = FEATURED_BONUS if species_id == featured else 1.0
	return get_demand(species_id) * bonus


## What the market pays for this fish right now. Protected fish can't be sold (0).
func sell_price(species: FishData, fish: FishInstance) -> int:
	if species == null or species.protected:
		return 0
	return maxi(1, roundi(fish.estimate_value(species) * price_multiplier(species.id)))


func record_sale(species_id: StringName, count: int = 1) -> void:
	var value: float = get_demand(species_id) - DROP_PER_SALE * count
	demand[String(species_id)] = snappedf(clampf(value, MIN_DEMAND, MAX_DEMAND), 0.001)


## Starts a new market day: demand drifts back toward normal and a new fish of the day is picked.
func new_day(new_day_number: int, rng: RandomNumberGenerator, sellable: Array[StringName]) -> void:
	day = new_day_number
	for key: String in demand.keys():
		var value: float = float(demand[key])
		var recovered: float = minf(value + DAILY_RECOVERY, 1.0) if value < 1.0 else maxf(value - DAILY_RECOVERY, 1.0)
		demand[key] = snappedf(recovered, 0.001)
	featured = sellable[rng.randi_range(0, sellable.size() - 1)] if not sellable.is_empty() else &""


func demand_label(species_id: StringName) -> String:
	if species_id == featured:
		return "Fish of the day!"
	var value: float = get_demand(species_id)
	if value >= 0.95:
		return "Good demand"
	if value >= 0.75:
		return "Fair demand"
	return "Low demand"


func to_dict() -> Dictionary:
	return {"demand": demand.duplicate(), "featured": String(featured), "day": day}


func load_dict(data: Dictionary) -> void:
	demand.clear()
	var saved: Dictionary = data.get("demand", {})
	for key: String in saved.keys():
		demand[key] = clampf(float(saved[key]), MIN_DEMAND, MAX_DEMAND)
	featured = StringName(data.get("featured", ""))
	day = int(data.get("day", 0))
