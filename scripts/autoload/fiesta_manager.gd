extends Node
## Fiesta day in Barangay Baybay, every 7th day: bunting, fiesta music and the
## Paligsahan, a fishing tournament run by Kapitana Elena. Join before 5 PM
## (₱20); your heaviest single fish of the day, from any water, counts. After
## 5 PM she announces the results against three rivals and hands out prizes
## and trophies.

signal changed

const EVERY_DAYS: int = 7
const HOST: StringName = &"kapitana_elena"
const ENTRY_FEE: int = 20
const CLOSES_HOUR: float = 17.0
const RIVALS: PackedStringArray = ["Dodong", "Junjun", "Ka Berto"]
const RIVAL_FISH: Array[StringName] = [&"galunggong", &"bangus", &"lapu_lapu", &"maya_maya", &"talakitok", &"tanigue"]
## [money, reputation, trophy item] for 1st, 2nd and 3rd.
const PRIZES: Array[Array] = [[600, 10, &"tropeo_ginto"], [250, 5, &"tropeo_pilak"], [100, 3, &"tropeo_tanso"]]

## The day you registered on (0 = not this fiesta).
var registered_day: int = 0
var best_species: StringName = &""
var best_weight: float = 0.0
var claimed_day: int = 0
## How many tournaments you've won (for the journal and trophies).
var wins: int = 0


func _ready() -> void:
	FishingManager.catch_recorded.connect(_on_catch_recorded)
	TimeManager.day_changed.connect(_on_day_changed)


static func is_fiesta(day: int) -> bool:
	return day > 0 and day % EVERY_DAYS == 0


func is_today() -> bool:
	return is_fiesta(TimeManager.get_day())


func next_fiesta_day() -> int:
	var day: int = TimeManager.get_day()
	return day if is_fiesta(day) else (day / EVERY_DAYS + 1) * EVERY_DAYS


func is_registered() -> bool:
	return registered_day == TimeManager.get_day() and is_today()


func is_open() -> bool:
	return is_today() and TimeManager.get_hour_float() >= 5.0 and TimeManager.get_hour_float() < CLOSES_HOUR


## The rivals' best fish on a given day: [{name, species, weight}], heaviest first.
## Deterministic per day, and they get better as your reputation grows.
static func rivals(day: int, level: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(day * 7919)
	var skill: float = 1.0 + 0.45 * clampi(level, 0, 6)
	var result: Array[Dictionary] = []
	for rival: String in RIVALS:
		var weight: float = snappedf(rng.randf_range(0.8, 3.2) * skill, 0.01)
		result.append({"name": rival, "species": RIVAL_FISH[rng.randi() % RIVAL_FISH.size()], "weight": weight})
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["weight"]) > float(b["weight"]))
	return result


## Everyone's entries, heaviest first; yours is marked "you": true.
func standings() -> Array[Dictionary]:
	var table: Array[Dictionary] = rivals(TimeManager.get_day(), ProgressionManager.get_level())
	if is_registered():
		table.append({"name": "You", "species": best_species, "weight": best_weight, "you": true})
	table.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["weight"]) > float(b["weight"]))
	return table


## Your place, 1-based (0 if not entered).
func place() -> int:
	var table: Array[Dictionary] = standings()
	for i: int in table.size():
		if table[i].get("you", false):
			return i + 1
	return 0


## What the host says. Empty when there's no fiesta business (use her usual lines).
func talk_to(npc_id: StringName) -> PackedStringArray:
	if npc_id != HOST or not is_today():
		return PackedStringArray()
	var hour: float = TimeManager.get_hour_float()
	if hour < CLOSES_HOUR:
		if is_registered():
			var leader: Dictionary = rivals(TimeManager.get_day(), ProgressionManager.get_level())[0]
			return PackedStringArray(["Your heaviest fish so far: %s." % _entry_text(best_species, best_weight),
				"%s is leading the others with %s. Results at 5 PM, right here!" % [leader["name"],
					_entry_text(leader["species"], float(leader["weight"]))]])
		if not EconomyManager.wallet.can_afford(ENTRY_FEE):
			return PackedStringArray(["Maligayang pista! The Paligsahan costs ₱%d to enter. Come back with it!" % ENTRY_FEE])
		EconomyManager.spend(ENTRY_FEE)
		registered_day = TimeManager.get_day()
		best_species = &""
		best_weight = 0.0
		changed.emit()
		return PackedStringArray(["Maligayang pista! Joining the Paligsahan? ₱%d, thank you!" % ENTRY_FEE,
			"The rules: your heaviest single fish caught today, from any water, until 5 PM.",
			"Dodong, Junjun and Ka Berto are already out there. Galingan mo!"])
	if not is_registered():
		return PackedStringArray(["The Paligsahan is over for today. The next fiesta is on Day %d!" % (
			TimeManager.get_day() + EVERY_DAYS)])
	if claimed_day == TimeManager.get_day():
		return PackedStringArray(["What a fiesta! See you at the next one, on Day %d." % (
			TimeManager.get_day() + EVERY_DAYS)])
	return _announce()


func _announce() -> PackedStringArray:
	var lines := PackedStringArray(["Attention, everyone! The results of the Paligsahan!"])
	var table: Array[Dictionary] = standings()
	var places: PackedStringArray = ["First", "Second", "Third", "Fourth"]
	for i: int in range(table.size() - 1, -1, -1):  # from last to first, for the drama
		var entry: Dictionary = table[i]
		lines.append("%s place: %s, with %s!" % [places[i], entry["name"], _entry_text(entry["species"],
			float(entry["weight"]))])
	var spot: int = place()
	claimed_day = TimeManager.get_day()
	if spot >= 1 and spot <= PRIZES.size():
		var prize: Array = PRIZES[spot - 1]
		if spot == 1:
			wins += 1
		EconomyManager.earn(int(prize[0]))
		ProgressionManager.add(int(prize[1]))
		InventoryManager.bag.add_item(prize[2], 1)
		InventoryManager.bag_changed.emit()
		lines.append("Congratulations! ₱%d and a %s trophy for you!" % [int(prize[0]),
			["gold", "silver", "bronze"][spot - 1]])
	else:
		ProgressionManager.add(1)
		lines.append("Not this time, but the whole barangay saw you try. Next fiesta!")
	ProgressionManager.check_achievements()
	changed.emit()
	return lines


static func _entry_text(species_id: StringName, weight: float) -> String:
	if species_id == &"":
		return "nothing yet"
	var fish: FishData = ContentRegistry.get_fish(species_id)
	return "a %.2f kg %s" % [weight, fish.name_fil if fish != null else String(species_id)]


func _on_catch_recorded(fish: FishInstance, _kept: bool, _result: Dictionary) -> void:
	if is_registered() and TimeManager.get_hour_float() < CLOSES_HOUR and fish.weight_kg > best_weight:
		best_weight = fish.weight_kg
		best_species = fish.species_id
		changed.emit()
		GameManager.notify("New best for the Paligsahan: %.2f kg!" % best_weight)


func _on_day_changed(day: int) -> void:
	if is_fiesta(day):
		GameManager.notify("Fiesta today in Barangay Baybay! Fishing tournament until 5 PM.")


func reset() -> void:
	registered_day = 0
	best_species = &""
	best_weight = 0.0
	claimed_day = 0
	wins = 0
	changed.emit()


func to_save_data() -> Dictionary:
	return {"registered": registered_day, "species": String(best_species), "weight": best_weight,
		"claimed": claimed_day, "wins": wins}


func load_save_data(data: Dictionary) -> void:
	registered_day = int(data.get("registered", 0))
	best_species = StringName(data.get("species", ""))
	best_weight = float(data.get("weight", 0.0))
	claimed_day = int(data.get("claimed", 0))
	wins = int(data.get("wins", 0))
	changed.emit()
