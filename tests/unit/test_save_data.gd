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
