extends RefCounted
## Lawa ng Ulap: the route, the lake's fish and the mist.


func _ids(table: Array[Dictionary]) -> Array:
	return table.map(func(row: Dictionary) -> StringName: return (row["fish"] as FishData).id)


func test_route_from_kawayan_needs_level_4_and_the_motor() -> String:
	var scene: Node = (load("res://scenes/world/isla_ng_kawayan.tscn") as PackedScene).instantiate()
	var found: TravelPoint = null
	for node: Node in scene.find_children("*", "TravelPoint", true, false):
		if (node as TravelPoint).target_region == &"lawa_ng_ulap":
			found = node
	var ok: bool = found != null and found.min_level == 4 and found.required_part == &"boat_motor"
	scene.free()
	return "" if ok else "Kawayan's east buoy should lead to Lawa ng Ulap (Lv 4 + motor)"


func test_lake_fish() -> String:
	var dawn: Array = _ids(FishSpawner.build_table(ContentRegistry.all_fish(), &"freshwater", 6, &"clear", &"bread",
			1.0, &"lawa_ng_ulap"))
	var noon: Array = _ids(FishSpawner.build_table(ContentRegistry.all_fish(), &"freshwater", 13, &"clear", &"worm",
			1.0, &"lawa_ng_ulap"))
	if not dawn.has(&"tawilis") or noon.has(&"tawilis"):
		return "tawilis rise only in the morning (%s / %s)" % [dawn, noon]
	if not noon.has(&"ayungin") or not noon.has(&"biya"):
		return "ayungin and biya all day: %s" % [noon]
	var pond: Array = _ids(FishSpawner.build_table(ContentRegistry.all_fish(), &"freshwater", 13, &"clear", &"worm",
			1.0, &"barangay_baybay"))
	return "" if not pond.has(&"ayungin") else "lake fish shouldn't swim in the village pond"


func test_mist_thickest_at_dawn() -> String:
	var day_start: float = (TimeManager.get_day() - 1) * TimeManager.MINUTES_PER_DAY
	WeatherManager.set_weather(Weather.Kind.CLEAR)
	TimeManager.total_minutes = day_start + 5 * 60.0
	var dawn: float = Mist.target_density()
	TimeManager.total_minutes = day_start + 13 * 60.0
	var noon: float = Mist.target_density()
	return "" if dawn > 0.8 and noon < 0.3 else "mist dawn %.2f, noon %.2f" % [dawn, noon]
