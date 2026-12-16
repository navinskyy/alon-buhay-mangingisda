class_name Achievements
extends RefCounted
## Achievement definitions and rules (pure). ProgressionManager builds a
## snapshot of the game and asks which achievements it satisfies.
##
## Snapshot keys: caught (int), released (int), species (Array of ids), heaviest (float kg),
## money (int), quests_done (Array of ids), motor (bool), visited (Array of region ids),
## level (int), released_species (Array of ids).

const LIST: Array[Dictionary] = [
	{"id": &"first_catch", "title": "Unang Huli", "desc": "Catch your first fish."},
	{"id": &"fisher_25", "title": "Mangingisda", "desc": "Catch 25 fish."},
	{"id": &"fisher_100", "title": "Batikang Mangingisda", "desc": "Catch 100 fish."},
	{"id": &"baybay_species", "title": "Kilala ang Baybay", "desc": "Discover every species around Barangay Baybay."},
	{"id": &"verde_species", "title": "Kaibigan ng Bahura", "desc": "Discover every species of Isla Verde."},
	{"id": &"big_one", "title": "Ang Malaking Isda", "desc": "Land a fish of 10 kg or more."},
	{"id": &"releaser", "title": "Bantay-Dagat", "desc": "Release 10 fish back to the sea."},
	{"id": &"turtle_friend", "title": "Kaibigan ng Pawikan", "desc": "Set a pawikan free."},
	{"id": &"rich", "title": "May Ipon", "desc": "Have ₱5,000 at once."},
	{"id": &"motor", "title": "Putt-Putt-Putt", "desc": "Have Junjun install an outboard motor."},
	{"id": &"island_hopper", "title": "Island Hopper", "desc": "Sail to Isla Verde."},
	{"id": &"storyteller", "title": "Kuwentista", "desc": "Complete 4 quests."},
	{"id": &"legend", "title": "Alamat ng Talakitok", "desc": "Complete Dodong's giant trevally challenge."},
	{"id": &"explorer", "title": "Manlalakbay", "desc": "Make 5 discoveries."},
	{"id": &"kaibigan", "title": "Kaibigan", "desc": "Reach 5 hearts with someone."},
	{"id": &"matalik", "title": "Matalik na Kaibigan", "desc": "Reach 10 hearts with someone."},
	{"id": &"kapitan", "title": "Kapitan", "desc": "Captain your own basnig."},
	{"id": &"bantay", "title": "Si Bantay", "desc": "Adopt the stray puppy."},
	{"id": &"bahay_na_bato", "title": "Bahay na Bato", "desc": "Rebuild your house in stone."},
	{"id": &"fiesta_champion", "title": "Kampeon ng Pista", "desc": "Win a fiesta fishing tournament."},
	{"id": &"reef_of_light", "title": "Bahura ng Liwanag", "desc": "Find the Reef of Light."},
	{"id": &"story_complete", "title": "Apo ng Dagat", "desc": "Finish your lolo's story."},
	{"id": &"all_discoveries", "title": "Tagatuklas", "desc": "Make every discovery in the islands."},
]


static func get_def(achievement_id: StringName) -> Dictionary:
	for def: Dictionary in LIST:
		if def["id"] == achievement_id:
			return def
	return {}


## The species ids that count for a region: those limited to it, or (for the
## home village) those with no region limit.
static func region_species(all_fish: Array[FishData], region_id: StringName, home: bool) -> Array[StringName]:
	var result: Array[StringName] = []
	for fish: FishData in all_fish:
		if fish.regions.has(region_id) or (home and fish.regions.is_empty()):
			result.append(fish.id)
	return result


static func is_met(achievement_id: StringName, s: Dictionary, all_fish: Array[FishData]) -> bool:
	var species: Array = s.get("species", [])
	match achievement_id:
		&"first_catch":
			return int(s.get("caught", 0)) >= 1
		&"fisher_25":
			return int(s.get("caught", 0)) >= 25
		&"fisher_100":
			return int(s.get("caught", 0)) >= 100
		&"baybay_species":
			return _has_all(species, region_species(all_fish, &"barangay_baybay", true))
		&"verde_species":
			return _has_all(species, region_species(all_fish, &"isla_verde", false))
		&"big_one":
			return float(s.get("heaviest", 0.0)) >= 10.0
		&"releaser":
			return int(s.get("released", 0)) >= 10
		&"turtle_friend":
			return (s.get("released_species", []) as Array).has(&"pawikan")
		&"rich":
			return int(s.get("money", 0)) >= 5000
		&"motor":
			return bool(s.get("motor", false))
		&"island_hopper":
			return (s.get("visited", []) as Array).has(&"isla_verde")
		&"storyteller":
			return (s.get("quests_done", []) as Array).size() >= 4
		&"legend":
			return (s.get("quests_done", []) as Array).has(&"q_talakitok")
		&"kaibigan":
			return int(s.get("best_hearts", 0)) >= 5
		&"matalik":
			return int(s.get("best_hearts", 0)) >= 10
		&"kapitan":
			return int(s.get("boat_tier", 0)) >= 2
		&"bantay":
			return bool(s.get("pet", false))
		&"bahay_na_bato":
			return int(s.get("house", 0)) >= 2
		&"fiesta_champion":
			return int(s.get("fiesta_wins", 0)) >= 1
		&"reef_of_light":
			return (s.get("visited", []) as Array).has(&"bahura_ng_liwanag")
		&"story_complete":
			return (s.get("quests_done", []) as Array).has(&"q_pag_uwi")
		&"explorer":
			return int(s.get("discoveries", 0)) >= 5
		&"all_discoveries":
			return int(s.get("discoveries_total", 0)) > 0 and int(s.get("discoveries", 0)) >= int(s["discoveries_total"])
	return false


static func _has_all(have: Array, need: Array[StringName]) -> bool:
	if need.is_empty():
		return false
	for id: StringName in need:
		if not have.has(id):
			return false
	return true
