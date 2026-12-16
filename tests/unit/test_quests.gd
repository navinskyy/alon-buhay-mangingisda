extends RefCounted
## QuestLog rules and the storyline content.


func _quest(id: StringName, objectives: Array[QuestObjective], requires: Array[StringName] = [],
		min_level: int = 0) -> QuestData:
	var quest := QuestData.new()
	quest.id = id
	quest.objectives = objectives
	quest.requires = requires
	quest.min_level = min_level
	return quest


func _objective(kind: QuestObjective.Kind, target: StringName = &"", count: int = 1, region: StringName = &"",
		min_weight: float = 0.0) -> QuestObjective:
	var objective := QuestObjective.new()
	objective.kind = kind
	objective.target = target
	objective.count = count
	objective.region = region
	objective.min_weight = min_weight
	return objective


func test_availability_needs_prerequisites_and_level() -> String:
	var log := QuestLog.new()
	var first: QuestData = _quest(&"a", [_objective(QuestObjective.Kind.TALK, &"x")])
	var second: QuestData = _quest(&"b", [_objective(QuestObjective.Kind.TALK, &"y")], [&"a"], 1)
	if not log.is_available(first, 0) or log.is_available(second, 5):
		return "prerequisites ignored"
	log.start(first)
	log.finish(first)
	if log.is_available(second, 0) or not log.is_available(second, 1):
		return "level gate ignored"
	return "" if not log.is_available(first, 9) else "a finished quest is offered again"


func test_catch_any_and_specific() -> String:
	var log := QuestLog.new()
	var quest: QuestData = _quest(&"q", [_objective(QuestObjective.Kind.CATCH, &"", 3),
		_objective(QuestObjective.Kind.CATCH, &"bangus", 1, &"", 1.0)])
	log.start(quest)
	var catch_tilapia := {"kind": QuestObjective.Kind.CATCH, "target": &"tilapia", "weight": 0.5}
	var small_bangus := {"kind": QuestObjective.Kind.CATCH, "target": &"bangus", "weight": 0.6}
	var big_bangus := {"kind": QuestObjective.Kind.CATCH, "target": &"bangus", "weight": 1.4}
	for event: Dictionary in [catch_tilapia, small_bangus, catch_tilapia, catch_tilapia]:
		log.record([quest], event)
	if log.get_progress(&"q", 0) != 3 or log.get_progress(&"q", 1) != 0:
		return "any/specific counted wrong (%d, %d)" % [log.get_progress(&"q", 0), log.get_progress(&"q", 1)]
	log.record([quest], big_bangus)
	return "" if log.is_complete(quest, []) else "not complete after a big bangus"


func test_region_filter() -> String:
	var log := QuestLog.new()
	var quest: QuestData = _quest(&"q", [_objective(QuestObjective.Kind.CATCH, &"", 1, &"isla_verde")])
	log.start(quest)
	log.record([quest], {"kind": QuestObjective.Kind.CATCH, "target": &"bisugo", "region": &"barangay_baybay"})
	if log.get_progress(&"q", 0) != 0:
		return "counted a catch in the wrong region"
	log.record([quest], {"kind": QuestObjective.Kind.CATCH, "target": &"bisugo", "region": &"isla_verde"})
	return "" if log.get_progress(&"q", 0) == 1 else "missed the right region"


func test_sell_amount_caps() -> String:
	var log := QuestLog.new()
	var quest: QuestData = _quest(&"q", [_objective(QuestObjective.Kind.SELL, &"", 200)])
	log.start(quest)
	log.record([quest], {"kind": QuestObjective.Kind.SELL, "amount": 150})
	log.record([quest], {"kind": QuestObjective.Kind.SELL, "amount": 150})
	return "" if log.get_progress(&"q", 0) == 200 else "progress %d" % log.get_progress(&"q", 0)


func test_delivery_checks_inventory() -> String:
	var log := QuestLog.new()
	var quest: QuestData = _quest(&"q", [_objective(QuestObjective.Kind.DELIVER, &"lubid", 3)])
	log.start(quest)
	var bag := Inventory.new(8)
	bag.add_item(&"lubid", 2)
	if log.is_complete(quest, [bag]):
		return "complete with 2 of 3"
	bag.add_item(&"lubid", 1)
	return "" if log.is_complete(quest, [bag]) else "not complete with 3"


func test_save_round_trip() -> String:
	var log := QuestLog.new()
	var done: QuestData = _quest(&"done", [_objective(QuestObjective.Kind.TALK)])
	var active: QuestData = _quest(&"active", [_objective(QuestObjective.Kind.SELL, &"", 100)])
	log.start(done)
	log.finish(done)
	log.start(active)
	log.record([active], {"kind": QuestObjective.Kind.SELL, "amount": 40})
	var copy := QuestLog.new()
	copy.load_dict(JSON.parse_string(JSON.stringify(log.to_dict())))
	if copy.get_state(&"done") != QuestLog.State.DONE or copy.get_progress(&"active", 0) != 40:
		return "round trip lost data"
	return ""


func test_storyline_content() -> String:
	var quests: Array[QuestData] = ContentRegistry.all_quests()
	if quests.size() < 7:
		return "only %d quests" % quests.size()
	for i: int in quests.size():
		var quest: QuestData = quests[i]
		if i > 0 and quest.order <= quests[i - 1].order:
			return "quests out of order"
		for npc_id: StringName in [quest.giver, quest.receiver()]:
			if not ResourceLoader.exists("res://data/npc/%s.tres" % npc_id):
				return "%s: unknown NPC %s" % [quest.id, npc_id]
		for item_id: StringName in quest.reward_items.keys():
			if not ContentRegistry.has_item(item_id):
				return "%s: unknown reward %s" % [quest.id, item_id]
		for required: StringName in quest.requires:
			if ContentRegistry.get_quest(required) == null:
				return "%s: unknown prerequisite %s" % [quest.id, required]
		if quest.offer_lines.is_empty() or quest.done_lines.is_empty():
			return "%s has no dialogue" % quest.id
	return ""


func test_npc_hours_wrap_past_midnight() -> String:
	var data := NPCData.new()
	data.hours = Vector2(20, 2)
	if not data.is_around_at(23.0) or not data.is_around_at(1.0) or data.is_around_at(12.0):
		return "wrapping hours wrong"
	data.hours = Vector2(7, 18)
	return "" if data.is_around_at(7.0) and not data.is_around_at(18.0) else "day hours wrong"


func test_discover_objectives_count_earlier_finds() -> String:
	var quest: QuestData = _quest(&"t_three_lights", [_objective(QuestObjective.Kind.DISCOVER, &"spot_a"),
		_objective(QuestObjective.Kind.DISCOVER, &"spot_b")])
	var log := QuestLog.new()
	log.start(quest)
	log.record([quest], {"kind": QuestObjective.Kind.DISCOVER, "target": &"spot_b"})
	log.record([quest], {"kind": QuestObjective.Kind.DISCOVER, "target": &"spot_c"})
	if log.get_progress(quest.id, 0) != 0 or log.get_progress(quest.id, 1) != 1:
		return "wrong discovery counted"
	log.record([quest], {"kind": QuestObjective.Kind.DISCOVER, "target": &"spot_a"})
	return "" if log.is_complete(quest, []) else "all found but not complete"


func test_release_objective_for_one_species() -> String:
	var quest: QuestData = _quest(&"t_release", [_objective(QuestObjective.Kind.RELEASE, &"haring_liwanag", 1,
		&"bahura_ng_liwanag")])
	var log := QuestLog.new()
	log.start(quest)
	log.record([quest], {"kind": QuestObjective.Kind.RELEASE, "target": &"mameng", "region": &"bahura_ng_liwanag"})
	if log.get_progress(quest.id, 0) != 0:
		return "another species counted"
	log.record([quest], {"kind": QuestObjective.Kind.RELEASE, "target": &"haring_liwanag",
		"region": &"bahura_ng_liwanag"})
	return "" if log.is_complete(quest, []) else "the right release didn't count"


func test_main_story_chain() -> String:
	var chain: Array[StringName] = [&"q_malasugi", &"q_talaan", &"q_tatlong_ilaw", &"q_bahura",
		&"q_haring_liwanag", &"q_pag_uwi"]
	for i: int in range(1, chain.size()):
		var quest: QuestData = ContentRegistry.get_quest(chain[i])
		if quest == null:
			return "missing %s" % chain[i]
		if not quest.requires.has(chain[i - 1]):
			return "%s doesn't follow %s" % [chain[i], chain[i - 1]]
	var finale: QuestData = ContentRegistry.get_quest(&"q_haring_liwanag")
	var fish: FishData = ContentRegistry.get_fish(&"haring_liwanag")
	if fish == null or not fish.protected or not fish.regions.has(&"bahura_ng_liwanag"):
		return "the King of Light must be protected and live at the reef"
	if finale.objectives[0].kind != QuestObjective.Kind.RELEASE:
		return "the finale should be a release"
	if ContentRegistry.get_quest(&"q_pag_uwi").receiver() != &"mang_isko":
		return "the homecoming should end with Mang Isko"
	return "" if ContentRegistry.get_quest(&"q_pag_uwi").id == EndingScreen.STORY_QUEST else "ending quest mismatch"
