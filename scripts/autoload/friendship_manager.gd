extends Node
## Friendships with the people of the islands: 0 to 10 hearts each.
## Talking to someone once a day and giving gifts (one a day each) builds
## friendship. Everyone has favourite things; at 2, 5 and 8 hearts they give
## you a present of their own.
##
## Gift tags: an item or species id, or one of &"fish" (any fish), &"dish"
## (any cooked dish), &"trophy" (a tournament trophy).

signal changed(npc_id: StringName)

const POINTS_PER_HEART: int = 100
const MAX_HEARTS: int = 10
const TALK_POINTS: int = 10
const GIFT_POINTS: Dictionary = {&"loved": 80, &"liked": 45, &"neutral": 20, &"disliked": -20}
const MILESTONES: Array[int] = [2, 5, 8]

## npc_id -> {loved, liked, disliked: Array of tags, thanks: [[item, qty, line] x3]}
const PEOPLE: Dictionary = {
	&"mang_isko": {"loved": [&"paksiw_na_isda", &"bangus"], "liked": [&"dish", &"galunggong"],
		"disliked": [&"kabibe"], "thanks": [
			[&"bait_hipon", 10, "For you, anak. Your lolo always said shrimp catches what bread can't."],
			[&"hook_steel", 1, "Take this hook. I've been saving it for someone who deserves it."],
			[&"rod_fiberglass", 1, "My best rod. I'm too old to use it as it should be used. It's yours."]]},
	&"aling_rosa": {"loved": [&"lapu_lapu", &"tanigue"], "liked": [&"fish"], "disliked": [&"lubid"], "thanks": [
		[&"bigas", 4, "Here, take some rice home. A fisher needs to eat!"],
		[&"gata", 3, "Fresh gata from my sister's coconuts. Make ginataan!"],
		[&"bait_pusit", 15, "Squid from the morning boats. The big ones love it."]]},
	&"ate_liza": {"loved": [&"kabibe", &"sinangag"], "liked": [&"dish", &"kalamansi"], "disliked": [&"fish"],
		"thanks": [[&"kalamansi", 5, "Kalamansi from my little tree!"],
			[&"suka", 3, "My lola's coconut vinegar. Don't tell anyone where you got it."],
			[&"bait_hipon", 20, "On the house. Shh!"]]},
	&"mang_tomas": {"loved": [&"matigas_na_kahoy", &"alambre"], "liked": [&"kawayan", &"yantok"],
		"disliked": [&"dish"], "thanks": [[&"alambre", 3, "Good wire. Make yourself a hook."],
			[&"reel_kahoy", 1, "I carved this one on a slow afternoon. It spins true."],
			[&"reel_metal", 1, "My finest reel. Use it well."]]},
	&"kapitana_elena": {"loved": [&"trophy", &"sinigang_na_isda"], "liked": [&"dish"], "disliked": [&"galunggong"],
		"thanks": [[&"bigas", 3, "From the barangay pantry. For our best fisher."],
			[&"boat_fuel", 4, "Fuel from the barangay. Go see the islands, ha?"],
			[&"bait_pusit", 20, "With the compliments of the whole barangay."]]},
	&"junjun": {"loved": [&"boat_fuel", &"inihaw_na_isda"], "liked": [&"fish", &"alambre"], "disliked": [&"kabibe"],
		"thanks": [[&"boat_fuel", 3, "Gasolina! Don't tell my boss. I'm my own boss. Ha!"],
			[&"alambre", 2, "Spare wire from the shed."],
			[&"boat_fuel", 8, "A full tank, kuya. Take her far."]]},
	&"lola_mercing": {"loved": [&"ginataang_isda", &"kabibe"], "liked": [&"dish", &"gata"], "disliked": [&"alambre"],
		"thanks": [[&"gata", 2, "Coconut milk from my trees, apo."],
			[&"sampalok", 4, "Sampalok from the old tree by the spring."],
			[&"bait_hipon", 15, "Your lolo liked shrimp too. Here."]]},
	&"dodong": {"loved": [&"isdang_loro", &"kinilaw"], "liked": [&"fish"], "disliked": [&"bigas"],
		"thanks": [[&"bait_hipon", 8, "Shrimp from the reef. Fresh, pare."],
			[&"hook_kawad", 1, "A reef hook. Bent it myself."],
			[&"line_nylon", 1, "Good line. Don't lose it on the coral, ha?"]]},
	&"ka_berto": {"loved": [&"kawayan", &"sinangag"], "liked": [&"yantok", &"dish"], "disliked": [&"fish"],
		"thanks": [[&"kawayan", 4, "The straightest bamboo in the grove."],
			[&"yantok", 4, "Rattan, cut this morning."],
			[&"rod_yantok", 1, "A rattan rod I made. Light as a feather."]]},
	&"tatay_ramon": {"loved": [&"boat_fuel", &"malasugi"], "liked": [&"fish", &"dish"], "disliked": [&"kabibe"],
		"thanks": [[&"boat_fuel", 4, "Fuel. Out here, it's worth more than money."],
			[&"bait_pusit", 12, "Squid for the deep ones."],
			[&"line_nylon", 1, "Strong line. It held a malasugi once."]]},
	&"lolo_ambo": {"loved": [&"tawilis", &"sinigang_na_isda"], "liked": [&"ayungin", &"dish"],
		"disliked": [&"boat_fuel"], "thanks": [[&"bait_bulate", 10, "Lake worms. The ayungin can't resist them."],
			[&"line_abaca", 1, "My old abaca line. Strong as the day I twisted it."],
			[&"hook_steel", 1, "This hook nearly caught the Haring Dalag. Nearly. Your turn."]]},
	&"apo_tala": {"loved": [&"ginataang_isda", &"kabibe"], "liked": [&"dish"], "disliked": [&"fish"],
		"thanks": [[&"kabibe", 3, "Shells from the reef. Take only these, child."],
			[&"bait_hipon", 12, "The reef's shrimp, for your hook."],
			[&"gata", 4, "Coconut milk. My trees grow sweet out here."]]},
}

## npc_id -> {"points": int, "talked": day, "gifted": day, "milestones": int}
var friends: Dictionary = {}


func points(npc_id: StringName) -> int:
	return int((friends.get(npc_id, {}) as Dictionary).get("points", 0))


func hearts(npc_id: StringName) -> int:
	return mini(MAX_HEARTS, points(npc_id) / POINTS_PER_HEART)


func knows(npc_id: StringName) -> bool:
	return friends.has(npc_id)


func can_gift_today(npc_id: StringName) -> bool:
	return PEOPLE.has(npc_id) and int((friends.get(npc_id, {}) as Dictionary).get("gifted", 0)) != TimeManager.get_day()


## How someone feels about a gift: &"loved", &"liked", &"neutral" or &"disliked".
## A specific item they named wins over its kind (Ate Liza dislikes fish, but…).
static func reaction(npc_id: StringName, item_id: StringName) -> StringName:
	var person: Dictionary = PEOPLE.get(npc_id, {})
	var kinds: Array[StringName] = []
	if ContentRegistry.get_fish(item_id) != null:
		kinds.append(&"fish")
	if ContentRegistry.get_item(item_id) is DishData:
		kinds.append(&"dish")
	if String(item_id).begins_with("tropeo_"):
		kinds.append(&"trophy")
	for tags: Array in [[item_id], kinds]:
		for feeling: StringName in [&"loved", &"disliked", &"liked"]:
			for tag: StringName in tags:
				if (person.get(feeling, []) as Array).has(tag):
					return feeling
	return &"neutral"


## The first chat of the day counts a little.
func on_talk(npc_id: StringName) -> void:
	if not PEOPLE.has(npc_id):
		return
	var entry: Dictionary = _entry(npc_id)
	if int(entry["talked"]) == TimeManager.get_day():
		return
	entry["talked"] = TimeManager.get_day()
	_add(npc_id, TALK_POINTS)


## Gives one of `item_id` (or the fish in `slot` of the bag) to someone.
## Returns {"ok": bool, "lines": PackedStringArray, "reaction": StringName, "reward": [item, qty] or []}.
func give(npc_id: StringName, slot: int) -> Dictionary:
	var stack: ItemStack = InventoryManager.bag.get_slot(slot)
	if stack == null or not PEOPLE.has(npc_id):
		return {"ok": false, "lines": PackedStringArray(["They can't take that."])}
	if not can_gift_today(npc_id):
		return {"ok": false, "lines": PackedStringArray(["One gift a day is plenty, salamat!"])}
	var item_id: StringName = stack.item_id
	var feeling: StringName = reaction(npc_id, item_id)
	if stack.is_fish():
		InventoryManager.bag.take_slot(slot)
	else:
		InventoryManager.bag.remove_item(item_id, 1)
	var entry: Dictionary = _entry(npc_id)
	entry["gifted"] = TimeManager.get_day()
	var before: int = hearts(npc_id)
	_add(npc_id, int(GIFT_POINTS[feeling]))
	var lines := PackedStringArray([_reaction_line(feeling)])
	var reward: Array = []
	for i: int in MILESTONES.size():
		if before < MILESTONES[i] and hearts(npc_id) >= MILESTONES[i] and int(entry["milestones"]) <= i:
			var thanks: Array = PEOPLE[npc_id]["thanks"][i]
			entry["milestones"] = i + 1
			lines.append(String(thanks[2]))
			InventoryManager.bag.add_item(thanks[0], int(thanks[1]))
			reward = [thanks[0], int(thanks[1])]
	InventoryManager.bag_changed.emit()
	AudioManager.play_sfx(&"catch" if feeling == &"loved" else &"ui_confirm")
	return {"ok": true, "lines": lines, "reaction": feeling, "reward": reward}


static func _reaction_line(feeling: StringName) -> String:
	match feeling:
		&"loved":
			return "Ay! For me? I love this! Salamat talaga!"
		&"liked":
			return "Oh, how kind of you. Salamat!"
		&"disliked":
			return "...Ah. Thank you, I suppose."
		_:
			return "Salamat! That's thoughtful of you."


func _entry(npc_id: StringName) -> Dictionary:
	if not friends.has(npc_id):
		friends[npc_id] = {"points": 0, "talked": 0, "gifted": 0, "milestones": 0}
	return friends[npc_id]


func _add(npc_id: StringName, amount: int) -> void:
	var entry: Dictionary = _entry(npc_id)
	entry["points"] = clampi(int(entry["points"]) + amount, 0, MAX_HEARTS * POINTS_PER_HEART)
	changed.emit(npc_id)
	ProgressionManager.check_achievements()


## Best friendship, for achievements.
func best_hearts() -> int:
	var best: int = 0
	for npc_id: StringName in friends.keys():
		best = maxi(best, hearts(npc_id))
	return best


func reset() -> void:
	friends.clear()


func to_save_data() -> Dictionary:
	var out: Dictionary = {}
	for npc_id: StringName in friends.keys():
		out[String(npc_id)] = friends[npc_id].duplicate()
	return out


func load_save_data(data: Dictionary) -> void:
	friends.clear()
	for key: String in data.keys():
		var raw: Dictionary = data[key]
		friends[StringName(key)] = {"points": int(raw.get("points", 0)), "talked": int(raw.get("talked", 0)),
			"gifted": int(raw.get("gifted", 0)), "milestones": int(raw.get("milestones", 0))}
