extends Node
## Reputation points and levels, achievements and the regions you've visited.
## Levels unlock shop goods, recipes and sea routes.
##
## Sources: first catch of a species (+1), releasing protected (+3) or
## undersized (+1) fish, completing orders (+2..+10), and every ₱250 of sales (+1).

signal reputation_changed(points: int, level: int)
signal level_up(new_level: int)
signal achievement_unlocked(achievement_id: StringName)
signal discovered(discovery_id: StringName)

var points: int = 0
## Achievement ids in the order they were earned.
var achievements: Array[StringName] = []
var visited_regions: Array[StringName] = []
## Discovery ids in the order they were found.
var discoveries: Array[StringName] = []
var _connected: bool = false


func _ready() -> void:
	_connect_signals.call_deferred()


func _connect_signals() -> void:
	if _connected:
		return
	_connected = true
	FishingManager.catch_recorded.connect(func(_f: FishInstance, _k: bool, _r: Dictionary) -> void: check_achievements())
	EconomyManager.money_changed.connect(func(_m: int, _d: int) -> void: check_achievements())
	BoatManager.boat_changed.connect(func(_id: StringName) -> void: check_achievements())
	QuestManager.quest_completed.connect(func(_q: QuestData) -> void: check_achievements())
	level_up.connect(func(_level: int) -> void: check_achievements())


func has_discovery(discovery_id: StringName) -> bool:
	return discoveries.has(discovery_id)


func add_discovery(discovery_id: StringName) -> void:
	if discoveries.has(discovery_id):
		return
	discoveries.append(discovery_id)
	var data: DiscoveryData = ContentRegistry.get_discovery(discovery_id)
	add(data.reputation if data != null else 1)
	discovered.emit(discovery_id)
	check_achievements()


func has_achievement(achievement_id: StringName) -> bool:
	return achievements.has(achievement_id)


func visit_region(region_id: StringName) -> void:
	if not visited_regions.has(region_id):
		visited_regions.append(region_id)
		check_achievements()


## The state Achievements are judged on.
func snapshot() -> Dictionary:
	var caught: int = 0
	var released: int = 0
	var heaviest: float = 0.0
	var species: Array[StringName] = []
	var released_species: Array[StringName] = []
	for key: String in FishingManager.catch_log.keys():
		var entry: Dictionary = FishingManager.catch_log[key]
		caught += int(entry.get("caught", 0))
		released += int(entry.get("released", 0))
		heaviest = maxf(heaviest, float(entry.get("best_weight", 0.0)))
		species.append(StringName(key))
		if int(entry.get("released", 0)) > 0:
			released_species.append(StringName(key))
	var quests_done: Array[StringName] = []
	for quest: QuestData in QuestManager.all_quests():
		if QuestManager.is_done(quest.id):
			quests_done.append(quest.id)
	return {"caught": caught, "released": released, "species": species, "heaviest": heaviest,
		"money": EconomyManager.get_money(), "quests_done": quests_done, "visited": visited_regions,
		"motor": BoatManager.has_motor(BoatManager.PLAYER_BOAT), "level": get_level(),
		"released_species": released_species, "discoveries": discoveries.size(),
		"discoveries_total": ContentRegistry.all_discoveries().size(), "fiesta_wins": FiestaManager.wins,
		"best_hearts": FriendshipManager.best_hearts(), "house": HouseManager.level,
		"pet": PetManager.adopted, "boat_tier": BoatManager.tier(BoatManager.PLAYER_BOAT)}


## Unlocks any achievements the current state meets. Returns the new ones.
func check_achievements() -> Array[StringName]:
	var unlocked: Array[StringName] = []
	if not GameManager.in_game:
		return unlocked
	var state: Dictionary = snapshot()
	var fish: Array[FishData] = ContentRegistry.all_fish()
	for def: Dictionary in Achievements.LIST:
		var achievement_id: StringName = def["id"]
		if not achievements.has(achievement_id) and Achievements.is_met(achievement_id, state, fish):
			achievements.append(achievement_id)
			unlocked.append(achievement_id)
			achievement_unlocked.emit(achievement_id)
			GameManager.notify("Achievement: %s!" % def["title"])
	return unlocked


func get_level() -> int:
	return Reputation.level_for(points)


func add(amount: int) -> void:
	if amount <= 0:
		return
	var old_level: int = get_level()
	points += amount
	reputation_changed.emit(points, get_level())
	if get_level() > old_level:
		level_up.emit(get_level())


func reset_for_new_game() -> void:
	points = 0
	achievements.clear()
	visited_regions.clear()
	discoveries.clear()
	reputation_changed.emit(points, 0)


func to_save_data() -> Dictionary:
	return {"reputation": points, "achievements": achievements.map(func(a: StringName) -> String: return String(a)),
		"visited": visited_regions.map(func(r: StringName) -> String: return String(r)),
		"discoveries": discoveries.map(func(d: StringName) -> String: return String(d))}


func load_save_data(data: Dictionary) -> void:
	points = maxi(0, int(data.get("reputation", 0)))
	achievements.clear()
	for raw: Variant in data.get("achievements", []):
		achievements.append(StringName(raw))
	visited_regions.clear()
	for raw: Variant in data.get("visited", []):
		visited_regions.append(StringName(raw))
	discoveries.clear()
	for raw: Variant in data.get("discoveries", []):
		discoveries.append(StringName(raw))
	reputation_changed.emit(points, get_level())
