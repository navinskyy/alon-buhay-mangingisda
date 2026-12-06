extends Node
## Fishing rules and records: the catch log (seed of the Phase 4 journal),
## conservation reputation, and the shared random generator.
##
## Reputation lives here until the progression system arrives in Phase 3.

signal catch_recorded(fish: FishInstance, kept: bool, result: Dictionary)
signal reputation_changed(new_value: int)

## Reputation for releasing fish (protected species earn the most).
const RELEASE_PROTECTED_REPUTATION: int = 3
const RELEASE_UNDERSIZED_REPUTATION: int = 1

var rng := RandomNumberGenerator.new()
var reputation: int = 0
## species id (String) -> {"caught": int, "released": int, "best_weight": float, "best_length": float}
var catch_log: Dictionary = {}
## Current weather until WeatherManager arrives in Phase 4.
var weather: StringName = &"clear"


func _ready() -> void:
	rng.randomize()


func reset_for_new_game() -> void:
	reputation = 0
	catch_log.clear()
	reputation_changed.emit(reputation)


func is_discovered(species_id: StringName) -> bool:
	return catch_log.has(String(species_id))


func times_caught(species_id: StringName) -> int:
	return int(catch_log.get(String(species_id), {}).get("caught", 0))


## Records a landed fish. Returns {"new_species", "new_record", "reputation_gained"}.
func record_catch(fish: FishInstance, kept: bool) -> Dictionary:
	var key: String = String(fish.species_id)
	var species: FishData = ContentRegistry.get_fish(fish.species_id)
	var is_new: bool = not catch_log.has(key)
	var entry: Dictionary = catch_log.get(key, {"caught": 0, "released": 0, "best_weight": 0.0, "best_length": 0.0})
	var new_record: bool = not is_new and fish.weight_kg > float(entry["best_weight"])
	entry["caught"] = int(entry["caught"]) + 1
	entry["best_weight"] = maxf(float(entry["best_weight"]), fish.weight_kg)
	entry["best_length"] = maxf(float(entry["best_length"]), fish.length_cm)
	var gained: int = 0
	if not kept:
		entry["released"] = int(entry["released"]) + 1
		if species != null and species.protected:
			gained = RELEASE_PROTECTED_REPUTATION
		elif species != null and FishGenerator.is_undersized(species, fish):
			gained = RELEASE_UNDERSIZED_REPUTATION
	catch_log[key] = entry
	if gained != 0:
		reputation += gained
		reputation_changed.emit(reputation)
	var result: Dictionary = {"new_species": is_new, "new_record": new_record, "reputation_gained": gained}
	catch_recorded.emit(fish, kept, result)
	return result


func to_save_data() -> Dictionary:
	return {"reputation": reputation, "catch_log": catch_log.duplicate(true)}


func load_save_data(data: Dictionary) -> void:
	reputation = int(data.get("reputation", 0))
	catch_log.clear()
	var saved_log: Dictionary = data.get("catch_log", {})
	for species_id: String in saved_log.keys():
		var entry: Dictionary = saved_log[species_id]
		# JSON stores every number as a float; restore the proper types.
		catch_log[species_id] = {
			"caught": int(entry.get("caught", 0)),
			"released": int(entry.get("released", 0)),
			"best_weight": float(entry.get("best_weight", 0.0)),
			"best_length": float(entry.get("best_length", 0.0)),
		}
	reputation_changed.emit(reputation)
