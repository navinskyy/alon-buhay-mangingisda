extends RefCounted
## Discovery content and placement.

const REGION_SCENES: Dictionary = {
	&"barangay_baybay": "res://scenes/world/barangay_baybay.tscn",
	&"isla_verde": "res://scenes/world/isla_verde.tscn",
	&"isla_ng_kawayan": "res://scenes/world/isla_ng_kawayan.tscn",
	&"pulo_ng_parola": "res://scenes/world/pulo_ng_parola.tscn",
	&"bahura_ng_liwanag": "res://scenes/world/bahura_ng_liwanag.tscn",
	&"lawa_ng_ulap": "res://scenes/world/lawa_ng_ulap.tscn",
}


func _spots_by_region() -> Dictionary:
	var result: Dictionary = {}
	for region_id: StringName in REGION_SCENES.keys():
		if not ResourceLoader.exists(REGION_SCENES[region_id]):
			continue
		var region: Node = (load(REGION_SCENES[region_id]) as PackedScene).instantiate()
		var ids: Array[StringName] = []
		for child: Node in region.get_node("Entities").get_children():
			if child is DiscoverySpot:
				ids.append((child as DiscoverySpot).discovery_id)
		result[region_id] = ids
		region.free()
	return result


func test_every_discovery_is_placed_once_in_its_region() -> String:
	var spots: Dictionary = _spots_by_region()
	for discovery: DiscoveryData in ContentRegistry.all_discoveries():
		if not spots.has(discovery.region):
			continue
		var count: int = (spots[discovery.region] as Array).count(discovery.id)
		if count != 1:
			return "%s is placed %d times in %s" % [discovery.id, count, discovery.region]
	for region_id: StringName in spots.keys():
		for id: StringName in spots[region_id]:
			var data: DiscoveryData = ContentRegistry.get_discovery(id)
			if data == null or data.region != region_id:
				return "spot %s in %s has no matching discovery" % [id, region_id]
	return ""


func test_discoveries_have_stories_and_hints() -> String:
	if ContentRegistry.all_discoveries().size() < 6:
		return "only %d discoveries" % ContentRegistry.all_discoveries().size()
	for discovery: DiscoveryData in ContentRegistry.all_discoveries():
		if discovery.lines.is_empty() or discovery.hint.is_empty() or discovery.title.is_empty():
			return "%s is missing text" % discovery.id
		if discovery.reputation <= 0:
			return "%s gives no reputation" % discovery.id
	return ""


func test_discovery_achievements() -> String:
	var fish: Array[FishData] = ContentRegistry.all_fish()
	var four: bool = Achievements.is_met(&"explorer", {"discoveries": 4}, fish)
	if four or not Achievements.is_met(&"explorer", {"discoveries": 5}, fish):
		return "explorer threshold"
	if Achievements.is_met(&"all_discoveries", {"discoveries": 5, "discoveries_total": 6}, fish):
		return "all discoveries too early"
	return "" if Achievements.is_met(&"all_discoveries", {"discoveries": 6, "discoveries_total": 6}, fish) else "all"
