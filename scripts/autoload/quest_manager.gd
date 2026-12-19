extends Node
## Runs the quests: turns game events (catches, sales, talks, releases) into
## progress, and decides what a quest giver says when you talk to them.
## Pure state lives in QuestLog; quest content in data/quests/.

signal quest_started(quest: QuestData)
signal quest_updated(quest: QuestData)
signal quest_completed(quest: QuestData)
## The quest shown in the HUD tracker changed (or its progress did).
signal tracker_changed

var log := QuestLog.new()
## The quest shown in the HUD tracker ("" = none).
var tracked: StringName = &""


func _ready() -> void:
	FishingManager.catch_recorded.connect(_on_catch_recorded)
	EconomyManager.transaction_recorded.connect(_on_transaction)
	InventoryManager.bag_changed.connect(_emit_tracker)
	ProgressionManager.discovered.connect(_on_discovered)


func all_quests() -> Array[QuestData]:
	return ContentRegistry.all_quests()


func get_quest(quest_id: StringName) -> QuestData:
	return ContentRegistry.get_quest(quest_id)


func active_quests() -> Array[QuestData]:
	var result: Array[QuestData] = []
	for quest: QuestData in all_quests():
		if log.get_state(quest.id) == QuestLog.State.ACTIVE:
			result.append(quest)
	return result


func is_done(quest_id: StringName) -> bool:
	return log.get_state(quest_id) == QuestLog.State.DONE


func tracked_quest() -> QuestData:
	if tracked != &"" and log.get_state(tracked) == QuestLog.State.ACTIVE:
		return get_quest(tracked)
	var active: Array[QuestData] = active_quests()
	return active[0] if not active.is_empty() else null


## Species that active quests still need you to catch or release.
func sought_species() -> Array[StringName]:
	var result: Array[StringName] = []
	for quest: QuestData in active_quests():
		for i: int in quest.objectives.size():
			var objective: QuestObjective = quest.objectives[i]
			var wanted: bool = objective.kind == QuestObjective.Kind.CATCH or objective.kind == QuestObjective.Kind.RELEASE
			if wanted and objective.target != &"" and log.get_progress(quest.id, i) < objective.count:
				result.append(objective.target)
	return result


## Tracker text: the title, then one line per objective.
func tracker_lines() -> PackedStringArray:
	var quest: QuestData = tracked_quest()
	var lines := PackedStringArray()
	if quest == null:
		return lines
	lines.append(quest.title)
	var inventories: Array[Inventory] = _inventories()
	for i: int in quest.objectives.size():
		lines.append("· " + log.describe(quest, i, inventories))
	if log.is_complete(quest, inventories):
		lines.append("· %s %s" % ["Return to" if quest.receiver() == quest.giver else "Go to",
			_npc_name(quest.receiver())])
	return lines


## What happens when the player talks to `npc_id`. Returns {} when no quest is
## involved, otherwise {"lines": PackedStringArray, "event": "offer"|"waiting"|"done"}.
func talk_to(npc_id: StringName) -> Dictionary:
	_record({"kind": QuestObjective.Kind.TALK, "target": npc_id, "region": GameManager.current_region_id})
	var inventories: Array[Inventory] = _inventories()
	for quest: QuestData in active_quests():
		if quest.receiver() == npc_id and log.is_complete(quest, inventories):
			var lines: PackedStringArray = _complete(quest)
			# The story carries straight on (but nothing follows the last words before the credits).
			var next: Dictionary = {} if quest.id == EndingScreen.STORY_QUEST else _offer_from(npc_id, inventories)
			if not next.is_empty():
				lines.append_array(next["lines"])
			return {"lines": lines, "event": "done", "quest": quest}
	var offer: Dictionary = _offer_from(npc_id, inventories)
	if not offer.is_empty():
		return offer
	for quest: QuestData in active_quests():
		if quest.giver == npc_id and not quest.waiting_lines.is_empty():
			return {"lines": quest.waiting_lines, "event": "waiting", "quest": quest}
	return {}


## "₱50, +2 reputation, Hipon x5".
func reward_text(quest: QuestData) -> String:
	var parts: PackedStringArray = []
	if quest.reward_money > 0:
		parts.append(Wallet.format_pesos(quest.reward_money))
	if quest.reward_reputation > 0:
		parts.append("+%d reputation" % quest.reward_reputation)
	for item_id: StringName in quest.reward_items.keys():
		parts.append("%s x%d" % [ContentRegistry.display_name(item_id).get_slice(" (", 0), quest.reward_items[item_id]])
	for part_id: StringName in quest.reward_boat_parts:
		parts.append(ContentRegistry.display_name(part_id))
	return ", ".join(parts)


func start(quest: QuestData) -> void:
	log.start(quest)
	for i: int in quest.objectives.size():  # places found before the quest still count
		var objective: QuestObjective = quest.objectives[i]
		if objective.kind == QuestObjective.Kind.DISCOVER and ProgressionManager.has_discovery(objective.target):
			log.record([quest], {"kind": QuestObjective.Kind.DISCOVER, "target": objective.target})
	tracked = quest.id
	quest_started.emit(quest)
	GameManager.notify("New quest: %s" % quest.title)
	_emit_tracker()


func reset() -> void:
	log = QuestLog.new()
	tracked = &""
	_emit_tracker()


## Starts the next quest `npc_id` has for the player, if any.
func _offer_from(npc_id: StringName, inventories: Array[Inventory]) -> Dictionary:
	for quest: QuestData in all_quests():
		if quest.giver == npc_id and log.is_available(quest, ProgressionManager.get_level()):
			start(quest)
			if quest.receiver() == npc_id and log.is_complete(quest, inventories):  # a story beat: told and done
				var lines := PackedStringArray(quest.offer_lines)
				lines.append_array(_complete(quest))
				return {"lines": lines, "event": "done", "quest": quest}
			return {"lines": quest.offer_lines, "event": "offer", "quest": quest}
	return {}


func _complete(quest: QuestData) -> PackedStringArray:
	for objective: QuestObjective in quest.objectives:
		if objective.kind == QuestObjective.Kind.DELIVER:
			_take(objective.target, objective.count)
	log.finish(quest)
	if quest.reward_money > 0:
		EconomyManager.earn(quest.reward_money)
	for item_id: StringName in quest.reward_items.keys():
		InventoryManager.bag.add_item(item_id, int(quest.reward_items[item_id]))
	for part_id: StringName in quest.reward_boat_parts:
		var part: BoatPartData = ContentRegistry.get_item(part_id) as BoatPartData
		if BoatManager.install(BoatManager.PLAYER_BOAT, part) != "" and part != null:
			EconomyManager.earn(part.base_price)  # already had one: pay its value instead
	ProgressionManager.add(quest.reward_reputation)
	AudioManager.play_sfx(&"catch")
	if tracked == quest.id:
		tracked = &""
	quest_completed.emit(quest)
	_emit_tracker()
	var lines := PackedStringArray(quest.done_lines)
	lines.append("Quest complete: %s!  Reward: %s." % [quest.title, reward_text(quest)])
	return lines


## Removes delivered items or fish (bag first, then boat storage).
func _take(target: StringName, count: int) -> void:
	var left: int = count
	for inventory: Inventory in _inventories():
		if left <= 0:
			return
		var items: int = mini(left, inventory.count_item(target))
		if items > 0:
			inventory.remove_item(target, items)
			left -= items
		var fish: int = mini(left, inventory.count_fish(target))
		if fish > 0:
			inventory.remove_fish(target, fish)
			left -= fish


func _inventories() -> Array[Inventory]:
	var result: Array[Inventory] = [InventoryManager.bag]
	for storage: Inventory in InventoryManager.storages.values():
		result.append(storage)
	return result


func _npc_name(npc_id: StringName) -> String:
	var data: NPCData = load("res://data/npc/%s.tres" % npc_id) as NPCData
	return data.display_name if data != null else String(npc_id).capitalize()


func _record(event: Dictionary) -> void:
	var changed: Array[StringName] = log.record(active_quests(), event)
	for quest_id: StringName in changed:
		quest_updated.emit(get_quest(quest_id))
	if not changed.is_empty():
		_emit_tracker()


func _on_catch_recorded(fish: FishInstance, kept: bool, _result: Dictionary) -> void:
	var species: FishData = ContentRegistry.get_fish(fish.species_id)
	if kept:
		_record({"kind": QuestObjective.Kind.CATCH, "target": fish.species_id,
			"region": GameManager.current_region_id, "weight": fish.weight_kg})
	elif species != null and (species.protected or FishGenerator.is_undersized(species, fish)):
		_record({"kind": QuestObjective.Kind.RELEASE, "target": fish.species_id,
			"region": GameManager.current_region_id})


func _on_discovered(discovery_id: StringName) -> void:
	_record({"kind": QuestObjective.Kind.DISCOVER, "target": discovery_id})


func _on_transaction(entry: Dictionary) -> void:
	if String(entry.get("kind", "")) == "sell" and int(entry.get("pesos", 0)) > 0:
		_record({"kind": QuestObjective.Kind.SELL, "target": &"", "amount": int(entry["pesos"])})


func _emit_tracker() -> void:
	tracker_changed.emit()


func to_save_data() -> Dictionary:
	return {"log": log.to_dict(), "tracked": String(tracked)}


func load_save_data(data: Dictionary) -> void:
	log = QuestLog.new()
	log.load_dict(data.get("log", {}))
	tracked = StringName(data.get("tracked", ""))
	_emit_tracker()
