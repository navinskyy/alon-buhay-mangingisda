extends RefCounted
## SaveData: versioning, migration and summaries.


func test_current_saves_are_unchanged() -> String:
	var data: Dictionary = {"save_format_version": SaveData.FORMAT_VERSION, "economy": {"money": 42}, "region": "x"}
	var migrated: Dictionary = SaveData.migrate(data)
	return "" if migrated == data else "migrated: %s" % migrated


func test_migrates_v0_money() -> String:
	var migrated: Dictionary = SaveData.migrate({"money": 250, "play_time": 12.0})
	if int(migrated.get("save_format_version", -1)) != SaveData.FORMAT_VERSION:
		return "version not bumped: %s" % migrated
	if migrated.has("money"):
		return "old money key kept"
	if int(migrated.get("economy", {}).get("money", -1)) != 250:
		return "money not moved into economy: %s" % migrated
	return "" if migrated.get("region") == "barangay_baybay" else "region default missing"


func test_migrate_does_not_mutate_input() -> String:
	var original: Dictionary = {"money": 5}
	SaveData.migrate(original)
	return "" if original == {"money": 5} else "input mutated: %s" % original


func test_summary_of_empty_data() -> String:
	var summary: Dictionary = SaveData.summarize({})
	return "" if summary == {"exists": false} else "got %s" % summary


func test_summary_fields() -> String:
	var summary: Dictionary = SaveData.summarize({
		"saved_at": 1000.0, "play_time": 3725.0, "economy": {"money": 340}, "region": "barangay_baybay"})
	if not summary["exists"] or summary["money"] != 340 or summary["region"] != "barangay_baybay":
		return "got %s" % summary
	return ""


func test_format_play_time() -> String:
	var text: String = SaveData.format_play_time(3725.9)
	return "" if text == "1:02:05" else "got %s" % text


func test_migrates_v1_with_starting_kit() -> String:
	var migrated: Dictionary = SaveData.migrate({"save_format_version": 1, "economy": {"money": 100}})
	if int(migrated["save_format_version"]) != SaveData.FORMAT_VERSION:
		return "not upgraded"
	var bag: Array = migrated.get("inventory", {}).get("bag", [])
	if bag.size() != 3 or migrated["inventory"]["rod"] != "rod_kawayan":
		return "starting kit missing: %s" % [migrated.get("inventory")]
	if float(migrated["time"]["total_minutes"]) != 360.0 or not migrated.has("fishing"):
		return "time or fishing missing"
	return ""


func test_summary_includes_day_and_catches() -> String:
	var summary: Dictionary = SaveData.summarize({
		"economy": {"money": 5}, "time": {"total_minutes": 1440.0 * 2 + 30.0},
		"fishing": {"catch_log": {"bangus": {"caught": 3}, "tilapia": {"caught": 2}}}})
	return "" if summary["day"] == 3 and summary["fish_caught"] == 5 else "got %s" % summary
