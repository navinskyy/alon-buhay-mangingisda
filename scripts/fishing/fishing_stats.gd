class_name FishingStats
extends RefCounted
## The combined effect of the rod and the equipped line, hook and reel.

var cast_distance: float = 56.0
var catch_zone: float = 0.28
var reel_power: float = 1.0
var max_weight_kg: float = 8.0
## Multiplies how fast the catch meter drains (lower = more forgiving).
var loss_multiplier: float = 1.0
var hook_window_bonus: float = 0.0
## Multiplies the odds of uncommon and rarer fish.
var rare_multiplier: float = 1.0


static func from_gear(rod: RodData, gear: Array[GearData]) -> FishingStats:
	var stats := FishingStats.new()
	if rod != null:
		stats.cast_distance = rod.cast_distance
		stats.catch_zone = rod.catch_zone
		stats.reel_power = rod.reel_power
		stats.max_weight_kg = rod.max_weight_kg
	for item: GearData in gear:
		if item == null:
			continue
		stats.max_weight_kg += item.max_weight_bonus
		stats.loss_multiplier *= 1.0 - clampf(item.tension_bonus, 0.0, 0.6)
		stats.hook_window_bonus += item.hook_window_bonus
		stats.reel_power += item.reel_power_bonus
		stats.rare_multiplier *= maxf(item.rare_multiplier, 0.1)
	return stats


## "Cast 68 · Zone 32% · Max 12 kg" style summary for the UI.
func summary() -> String:
	return "Cast %d · Zone %d%% · Reel %.2f · Max %d kg" % [
		roundi(cast_distance), roundi(catch_zone * 100.0), reel_power, roundi(max_weight_kg)]
