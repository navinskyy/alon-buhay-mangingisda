class_name SaveData
extends RefCounted
## Pure save-format logic: versioning, migration and slot summaries.
## No file access here, so it is easy to unit test.

## Bump when the save structure changes, and add a _migrate_N_to_N+1 step.
const FORMAT_VERSION: int = 1


## Upgrades save data from any older format to FORMAT_VERSION.
## Each step only knows how to go from version N to N + 1.
static func migrate(data: Dictionary) -> Dictionary:
	var result: Dictionary = data.duplicate(true)
	var version: int = int(result.get("save_format_version", 0))
	while version < FORMAT_VERSION:
		match version:
			0:
				result = _migrate_0_to_1(result)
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
	}


static func format_play_time(seconds: float) -> String:
	var total: int = int(seconds)
	return "%d:%02d:%02d" % [total / 3600, (total / 60) % 60, total % 60]


## Pre-release saves (v0) kept money at the top level.
static func _migrate_0_to_1(data: Dictionary) -> Dictionary:
	if data.has("money") and not data.has("economy"):
		data["economy"] = {"money": int(data["money"])}
		data.erase("money")
	if not data.has("region"):
		data["region"] = "barangay_baybay"
	return data
