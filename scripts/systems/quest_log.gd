class_name QuestLog
extends RefCounted
## Quest state and progress (pure logic). QuestManager feeds it game events.
##
## Each quest is NOT_STARTED, ACTIVE or DONE. Active quests keep a progress
## count per objective. DELIVER objectives aren't counted here: they're checked
## against the inventory when the player talks to the giver.

enum State { NOT_STARTED, ACTIVE, DONE }

## quest id -> State
var states: Dictionary = {}
## quest id -> Array[int] (progress per objective)
var progress: Dictionary = {}


func get_state(quest_id: StringName) -> State:
	return states.get(quest_id, State.NOT_STARTED)


func is_available(quest: QuestData, level: int) -> bool:
	if get_state(quest.id) != State.NOT_STARTED or level < quest.min_level:
		return false
	for required: StringName in quest.requires:
		if get_state(required) != State.DONE:
			return false
	return true


func start(quest: QuestData) -> void:
	states[quest.id] = State.ACTIVE
	var counts: Array[int] = []
	counts.resize(quest.objectives.size())
	counts.fill(0)
	progress[quest.id] = counts


func finish(quest: QuestData) -> void:
	states[quest.id] = State.DONE
	progress.erase(quest.id)


func get_progress(quest_id: StringName, index: int) -> int:
	var counts: Array = progress.get(quest_id, [])
	return int(counts[index]) if index < counts.size() else 0


## Records an event for every active quest. Returns the ids of quests whose progress changed.
## Events: {"kind": QuestObjective.Kind, "target": StringName, "amount": int, "region": StringName,
##          "weight": float}
func record(quests: Array[QuestData], event: Dictionary) -> Array[StringName]:
	var changed: Array[StringName] = []
	for quest: QuestData in quests:
		if get_state(quest.id) != State.ACTIVE:
			continue
		var counts: Array = progress[quest.id]
		for i: int in quest.objectives.size():
			var objective: QuestObjective = quest.objectives[i]
			if objective.kind == QuestObjective.Kind.DELIVER or not QuestLog.matches(objective, event):
				continue
			var before: int = counts[i]
			counts[i] = mini(objective.count, before + int(event.get("amount", 1)))
			if counts[i] != before and not changed.has(quest.id):
				changed.append(quest.id)
	return changed


static func matches(objective: QuestObjective, event: Dictionary) -> bool:
	if int(event.get("kind", -1)) != objective.kind:
		return false
	if objective.target != &"" and StringName(event.get("target", &"")) != objective.target:
		return false
	if objective.region != &"" and StringName(event.get("region", &"")) != objective.region:
		return false
	return float(event.get("weight", 0.0)) >= objective.min_weight


## True when every counted objective is done and the deliveries are in `inventories`.
func is_complete(quest: QuestData, inventories: Array[Inventory]) -> bool:
	if get_state(quest.id) != State.ACTIVE:
		return false
	for i: int in quest.objectives.size():
		var objective: QuestObjective = quest.objectives[i]
		if objective.kind == QuestObjective.Kind.DELIVER:
			if QuestLog.count_owned(objective.target, inventories) < objective.count:
				return false
		elif get_progress(quest.id, i) < objective.count:
			return false
	return true


## How many of an item or fish species the player has across `inventories`.
static func count_owned(target: StringName, inventories: Array[Inventory]) -> int:
	var total: int = 0
	for inventory: Inventory in inventories:
		total += inventory.count_item(target) + inventory.count_fish(target)
	return total


## "Catch 3 fish (2/3)" for the tracker.
func describe(quest: QuestData, index: int, inventories: Array[Inventory]) -> String:
	var objective: QuestObjective = quest.objectives[index]
	var done: int = get_progress(quest.id, index)
	if objective.kind == QuestObjective.Kind.DELIVER:
		done = mini(objective.count, QuestLog.count_owned(objective.target, inventories))
	if objective.kind == QuestObjective.Kind.SELL:
		return "%s (%s/%s)" % [objective.text, Wallet.format_pesos(done), Wallet.format_pesos(objective.count)]
	if objective.count <= 1:
		return objective.text + (" ✓" if done >= 1 else "")
	return "%s (%d/%d)" % [objective.text, done, objective.count]


func to_dict() -> Dictionary:
	var out: Dictionary = {}
	for quest_id: StringName in states.keys():
		out[String(quest_id)] = {"state": int(states[quest_id]), "progress": progress.get(quest_id, [])}
	return out


func load_dict(data: Dictionary) -> void:
	states.clear()
	progress.clear()
	for quest_id: String in data.keys():
		var entry: Dictionary = data[quest_id]
		states[StringName(quest_id)] = int(entry.get("state", 0)) as State
		if states[StringName(quest_id)] == State.ACTIVE:
			var counts: Array[int] = []
			for value: Variant in entry.get("progress", []):
				counts.append(int(value))
			progress[StringName(quest_id)] = counts
