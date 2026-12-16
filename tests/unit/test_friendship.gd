extends RefCounted
## Friendships: hearts, daily talks, gifts and thank-you presents.


func _at(day: int) -> void:
	TimeManager.total_minutes = (day - 1) * TimeManager.MINUTES_PER_DAY + 10 * 60.0


func test_everyone_has_tastes_and_presents() -> String:
	for npc_id: StringName in FriendshipManager.PEOPLE.keys():
		if not ResourceLoader.exists("res://data/npc/%s.tres" % npc_id):
			return "unknown person %s" % npc_id
		var person: Dictionary = FriendshipManager.PEOPLE[npc_id]
		for feeling: String in ["loved", "liked", "disliked"]:
			for tag: StringName in person[feeling]:
				var known: bool = tag in [&"fish", &"dish", &"trophy"] or ContentRegistry.get_item(tag) != null \
						or ContentRegistry.get_fish(tag) != null
				if not known:
					return "%s %s unknown %s" % [npc_id, feeling, tag]
		if (person["thanks"] as Array).size() != FriendshipManager.MILESTONES.size():
			return "%s needs a present per milestone" % npc_id
		for thanks: Array in person["thanks"]:
			if ContentRegistry.get_item(thanks[0]) == null:
				return "%s gives unknown %s" % [npc_id, thanks[0]]
	return ""


func test_reactions_specific_beats_kind() -> String:
	if FriendshipManager.reaction(&"ate_liza", &"galunggong") != &"disliked":
		return "Ate Liza dislikes fish"
	if FriendshipManager.reaction(&"aling_rosa", &"lapu_lapu") != &"loved":
		return "Aling Rosa loves lapu-lapu (over 'likes any fish')"
	if FriendshipManager.reaction(&"aling_rosa", &"galunggong") != &"liked":
		return "Aling Rosa likes any fish"
	if FriendshipManager.reaction(&"kapitana_elena", &"tropeo_pilak") != &"loved":
		return "Kapitana Elena loves trophies"
	return "" if FriendshipManager.reaction(&"mang_tomas", &"kabibe") == &"neutral" else "shells are neutral for Tomas"


func test_talks_and_gifts_build_hearts() -> String:
	FriendshipManager.reset()
	InventoryManager.bag.clear()
	_at(1)
	FriendshipManager.on_talk(&"mang_isko")
	FriendshipManager.on_talk(&"mang_isko")
	if FriendshipManager.points(&"mang_isko") != FriendshipManager.TALK_POINTS:
		return "talking counts once a day"
	InventoryManager.bag.add_item(&"paksiw_na_isda", 3)
	var result: Dictionary = FriendshipManager.give(&"mang_isko", 0)
	if not result["ok"] or result["reaction"] != &"loved" or InventoryManager.bag.count_item(&"paksiw_na_isda") != 2:
		return "gift not given: %s" % result
	if FriendshipManager.give(&"mang_isko", 0)["ok"]:
		return "two gifts in one day"
	_at(2)
	FriendshipManager.on_talk(&"mang_isko")
	result = FriendshipManager.give(&"mang_isko", 0)
	if FriendshipManager.hearts(&"mang_isko") != 1:
		return "should have 1 heart (%d points)" % FriendshipManager.points(&"mang_isko")
	_at(3)
	FriendshipManager.on_talk(&"mang_isko")
	result = FriendshipManager.give(&"mang_isko", 0)
	if FriendshipManager.hearts(&"mang_isko") != 2 or (result["reward"] as Array).is_empty():
		return "2 hearts should bring Mang Isko's first present (%s)" % result
	if InventoryManager.bag.count_item(&"bait_hipon") != 10:
		return "the present (10 shrimp) didn't arrive"
	var saved: Dictionary = FriendshipManager.to_save_data()
	FriendshipManager.reset()
	FriendshipManager.load_save_data(saved)
	InventoryManager.bag.clear()
	return "" if FriendshipManager.hearts(&"mang_isko") == 2 and FriendshipManager.knows(&"mang_isko") \
			else "friendship not saved"


func test_fish_gifts_and_disliked_gifts() -> String:
	FriendshipManager.reset()
	InventoryManager.bag.clear()
	_at(5)
	var rng := RandomNumberGenerator.new()
	InventoryManager.bag.add_fish(FishGenerator.generate(ContentRegistry.get_fish(&"galunggong"), rng, 0.5))
	FriendshipManager.give(&"ate_liza", 0)
	var fish_left: int = InventoryManager.bag.fish_count()
	var points: int = FriendshipManager.points(&"ate_liza")
	InventoryManager.bag.clear()
	return "" if fish_left == 0 and points == 0 else "a disliked fish: %d points, %d fish left" % [points, fish_left]
