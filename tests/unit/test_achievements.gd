extends RefCounted
## Achievement rules.


func _met(achievement_id: StringName, snapshot: Dictionary) -> bool:
	return Achievements.is_met(achievement_id, snapshot, ContentRegistry.all_fish())


func test_ids_are_unique_and_described() -> String:
	var seen: Dictionary = {}
	for def: Dictionary in Achievements.LIST:
		if seen.has(def["id"]) or String(def["title"]).is_empty() or String(def["desc"]).is_empty():
			return "bad definition %s" % def["id"]
		seen[def["id"]] = true
	return ""


func test_counts_and_thresholds() -> String:
	if _met(&"first_catch", {"caught": 0}) or not _met(&"first_catch", {"caught": 1}):
		return "first catch"
	if _met(&"fisher_25", {"caught": 24}) or not _met(&"fisher_25", {"caught": 25}):
		return "25 fish"
	if _met(&"big_one", {"heaviest": 9.9}) or not _met(&"big_one", {"heaviest": 10.0}):
		return "big one"
	if not _met(&"rich", {"money": 5000}) or _met(&"rich", {"money": 4999}):
		return "rich"
	return ""


func test_region_species_lists() -> String:
	var fish: Array[FishData] = ContentRegistry.all_fish()
	var baybay: Array[StringName] = Achievements.region_species(fish, &"barangay_baybay", true)
	var verde: Array[StringName] = Achievements.region_species(fish, &"isla_verde", false)
	if baybay.has(&"isdang_loro") or not baybay.has(&"bangus") or not verde.has(&"pawikan") or verde.has(&"bangus"):
		return "baybay %s / verde %s" % [baybay, verde]
	if _met(&"verde_species", {"species": verde.slice(1)}) or not _met(&"verde_species", {"species": verde}):
		return "verde collection rule"
	return ""


func test_story_and_travel() -> String:
	if not _met(&"island_hopper", {"visited": [&"barangay_baybay", &"isla_verde"]}):
		return "island hopper"
	if not _met(&"turtle_friend", {"released_species": [&"pawikan"]}):
		return "turtle friend"
	if _met(&"storyteller", {"quests_done": [&"a", &"b", &"c"]}) or not _met(&"legend", {"quests_done": [&"q_talakitok"]}):
		return "quest achievements"
	return ""
