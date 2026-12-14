class_name SaveData
extends RefCounted
## Pure save-format logic: versioning, migration and slot summaries.
## No file access here, so it is easy to unit test.

## Bump when the save structure changes, and add a _migrate_N_to_N+1 step.
const FORMAT_VERSION: int = 4


## Upgrades save data from any older format to FORMAT_VERSION.
## Each step only knows how to go from version N to N + 1.
static func migrate(data: Dictionary) -> Dictionary:
	var result: Dictionary = data.duplicate(true)
	var version: int = int(result.get("save_format_version", 0))
	while version < FORMAT_VERSION:
		match version:
			0:
				result = _migrate_0_to_1(result)
			1:
				result = _migrate_1_to_2(result)
			2:
				result = _migrate_2_to_3(result)
			3:
				result = _migrate_3_to_4(result)
		version += 1
		result["save_format_version"] = version
	return result


## A small dictionary used by the slot list UI.
static func summarize(data: Dictionary) -> Dictionary:
	if data.is_empty():
		return {"exists": false}
	var economy: Dictionary = data.get("economy", {})
	return {
		"exists": true,
		"saved_at": float(data.get("saved_at", 0.0)),
		"play_time": float(data.get("play_time", 0.0)),
		"money": int(economy.get("money", 0)),
		"region": String(data.get("region", "")),
		"day": int(float(data.get("time", {}).get("total_minutes", 360.0)) / 1440.0) + 1,
		"fish_caught": _count_caught(data.get("fishing", {})),
		"reputation_level": Reputation.level_for(int(data.get("progression", {}).get("reputation", 0))),
	}


static func format_play_time(seconds: float) -> String:
	var total: int = int(seconds)
	return "%d:%02d:%02d" % [total / 3600, (total / 60) % 60, total % 60]


static func _count_caught(fishing: Dictionary) -> int:
	var total: int = 0
	var catch_log: Dictionary = fishing.get("catch_log", {})
	for entry: Variant in catch_log.values():
		if entry is Dictionary:
			total += int((entry as Dictionary).get("caught", 0))
	return total


## v0.2 saves (v2) kept reputation in "fishing" and had no gear slots or market.
## The market and orders are rebuilt for the current day when loaded.
## v0.4 added weather, boat upgrades and quests. Older saves start with clear
## skies, a plain bangka and no quests taken yet.
static func _migrate_3_to_4(data: Dictionary) -> Dictionary:
	if not data.has("weather"):
		data["weather"] = {"current": "clear", "next_change": 0.0}
	if not data.has("boats"):
		data["boats"] = {"installed": {}, "fuel": {}}
	if not data.has("quests"):
		data["quests"] = {"log": {}, "tracked": ""}
	return data


static func _migrate_2_to_3(data: Dictionary) -> Dictionary:
	var fishing: Dictionary = data.get("fishing", {})
	if not data.has("progression"):
		data["progression"] = {"reputation": int(fishing.get("reputation", 0))}
	fishing.erase("reputation")
	data["fishing"] = fishing
	var inventory: Dictionary = data.get("inventory", {})
	if not inventory.has("gear"):
		inventory["gear"] = {"line": "", "hook": "", "reel": ""}
	data["inventory"] = inventory
	return data


## v0.1 saves (v1) had no clock, inventory or fishing records: start them with
## the same kit a new game gets.
static func _migrate_1_to_2(data: Dictionary) -> Dictionary:
	if not data.has("time"):
		data["time"] = {"total_minutes": 360.0}
	if not data.has("inventory"):
		data["inventory"] = {
			"bag": [
				{"item": "bait_tinapay", "quantity": 10},
				{"item": "bait_bulate", "quantity": 10},
				{"item": "bait_hipon", "quantity": 3},
			],
			"storages": {},
			"rod": "rod_kawayan",
			"bait": "bait_tinapay",
		}
	if not data.has("fishing"):
		data["fishing"] = {"reputation": 0, "catch_log": {}}
	return data


## Pre-release saves (v0) kept money at the top level.
static func _migrate_0_to_1(data: Dictionary) -> Dictionary:
	if data.has("money") and not data.has("economy"):
		data["economy"] = {"money": int(data["money"])}
		data.erase("money")
	if not data.has("region"):
		data["region"] = "barangay_baybay"
	return data
