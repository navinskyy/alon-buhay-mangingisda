extends SceneTree
## Creates the initial content Resources (fish, bait, rods) in data/.
##
##   godot --headless --path . --script res://tools/build/build_content.gd
##   godot --headless --path . --script res://tools/build/build_content.gd -- --force
##
## Existing .tres files are left alone unless --force is given, so the data can
## be tuned by hand in the Godot inspector after the first run.

const FISH: Array[Dictionary] = [
	{
		"id": "tilapia", "fil": "Tilapia", "en": "Nile tilapia", "rarity": FishData.Rarity.COMMON,
		"desc": "A hardy freshwater fish of ponds and lakes. Easy to catch and delicious fried.",
		"weight": Vector2(0.15, 1.2), "length": Vector2(12, 35), "price": 30,
		"baits": [&"bread", &"worm"], "habitats": [&"freshwater"], "hours": Vector2i(5, 20),
		"difficulty": 2, "behavior": FishData.Behavior.STEADY, "min_length": 12.0,
	},
	{
		"id": "bangus", "fil": "Bangus", "en": "Milkfish", "rarity": FishData.Rarity.COMMON,
		"desc": "The national fish of the Philippines. Silvery and quick, it loves calm, shallow water.",
		"weight": Vector2(0.3, 2.5), "length": Vector2(25, 65), "price": 55,
		"baits": [&"bread", &"shrimp"], "habitats": [&"coastal", &"mangrove"], "hours": Vector2i(6, 18),
		"difficulty": 3, "behavior": FishData.Behavior.DARTING, "min_length": 25.0,
	},
	{
		"id": "galunggong", "fil": "Galunggong", "en": "Round scad", "rarity": FishData.Rarity.COMMON,
		"desc": "A small schooling fish and the everyday ulam of many Filipino homes.",
		"weight": Vector2(0.06, 0.3), "length": Vector2(10, 25), "price": 15,
		"baits": [&"shrimp", &"worm"], "habitats": [&"coastal", &"reef"], "hours": Vector2i(0, 24),
		"difficulty": 1, "behavior": FishData.Behavior.STEADY, "min_length": 0.0,
	},
	{
		"id": "dalag", "fil": "Dalag", "en": "Mudfish", "rarity": FishData.Rarity.UNCOMMON,
		"desc": "A tough snakehead of ponds and swamps that hunts from dusk until morning. It pulls hard.",
		"weight": Vector2(0.3, 3.0), "length": Vector2(25, 70), "price": 70,
		"baits": [&"worm"], "habitats": [&"freshwater", &"mangrove"], "hours": Vector2i(17, 7),
		"difficulty": 5, "behavior": FishData.Behavior.DIVING, "min_length": 25.0,
	},
	{
		"id": "lapu_lapu", "fil": "Lapu-lapu", "en": "Orange-spotted grouper", "rarity": FishData.Rarity.UNCOMMON,
		"desc": "A reef grouper freckled with orange. It dives for cover the moment it is hooked.",
		"weight": Vector2(0.6, 6.0), "length": Vector2(25, 70), "price": 180,
		"baits": [&"shrimp", &"squid"], "habitats": [&"reef"], "hours": Vector2i(0, 24),
		"difficulty": 6, "behavior": FishData.Behavior.DIVING, "min_length": 30.0,
	},
	{
		"id": "maya_maya", "fil": "Maya-maya", "en": "Red snapper", "rarity": FishData.Rarity.UNCOMMON,
		"desc": "A prized red reef fish and the star of many fiesta tables. Livelier from late afternoon.",
		"weight": Vector2(0.5, 5.0), "length": Vector2(25, 70), "price": 160,
		"baits": [&"shrimp", &"squid"], "habitats": [&"reef", &"deep_sea"], "hours": Vector2i(15, 7),
		"difficulty": 5, "behavior": FishData.Behavior.DARTING, "min_length": 30.0,
	},
	{
		"id": "tambakol", "fil": "Tambakol", "en": "Yellowfin tuna", "rarity": FishData.Rarity.RARE,
		"desc": "A powerful open-ocean sprinter with bright yellow fins. Landing one on bamboo is a feat.",
		"weight": Vector2(3.0, 30.0), "length": Vector2(50, 120), "price": 650,
		"baits": [&"squid", &"shrimp"], "habitats": [&"deep_sea"], "hours": Vector2i(5, 19),
		"difficulty": 8, "behavior": FishData.Behavior.SPRINTER, "min_length": 55.0,
	},
	{
		"id": "kugtong", "fil": "Kugtong", "en": "Giant grouper", "rarity": FishData.Rarity.VERY_RARE,
		"desc": "An enormous, slow-growing grouper of deep reefs. Protected: if you catch one, let it go.",
		"weight": Vector2(20.0, 120.0), "length": Vector2(100, 200), "price": 0,
		"baits": [&"squid"], "habitats": [&"reef", &"deep_sea"], "hours": Vector2i(0, 24),
		"difficulty": 9, "behavior": FishData.Behavior.DIVING, "min_length": 0.0, "protected": true,
	},
]

const BAITS: Array[Dictionary] = [
	{"id": "bait_tinapay", "name": "Tinapay (Bread)", "tag": &"bread", "attraction": 1.0, "price": 2,
		"desc": "Little balls of pandesal. Tilapia and bangus can't resist them."},
	{"id": "bait_bulate", "name": "Bulate (Worms)", "tag": &"worm", "attraction": 1.1, "price": 3,
		"desc": "Wriggly earthworms dug from the garden. Freshwater fish love them."},
	{"id": "bait_hipon", "name": "Hipon (Shrimp)", "tag": &"shrimp", "attraction": 1.25, "price": 6,
		"desc": "Small fresh shrimp. Reef fish come running."},
	{"id": "bait_pusit", "name": "Pusit (Squid)", "tag": &"squid", "attraction": 1.3, "price": 10,
		"desc": "Strips of squid for the big fish of the deep."},
]

const RODS: Array[Dictionary] = [
	{"id": "rod_kawayan", "name": "Kawayang Pamingwit (Bamboo Rod)", "tier": 1, "cast": 56.0,
		"zone": 0.3, "power": 1.0, "max_weight": 8.0, "price": 0,
		"desc": "Your lolo's old bamboo rod. Light and honest, but it struggles with big fish."},
]

var _force: bool = false
var _errors: int = 0


func _initialize() -> void:
	_force = OS.get_cmdline_user_args().has("--force")
	for entry: Dictionary in FISH:
		_make_fish(entry)
	for entry: Dictionary in BAITS:
		_make_bait(entry)
	for entry: Dictionary in RODS:
		_make_rod(entry)
	print("build_content: done with %d error(s)" % _errors)
	quit(0 if _errors == 0 else 1)


func _should_write(path: String) -> bool:
	if FileAccess.file_exists(path) and not _force:
		print("kept     ", path)
		return false
	return true


func _save(resource: Resource, path: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var error: Error = ResourceSaver.save(resource, path)
	if error != OK:
		_errors += 1
		push_error("Could not save %s (%d)" % [path, error])
	else:
		print("saved    ", path)


func _make_fish(entry: Dictionary) -> void:
	var path: String = "res://data/fish/%s.tres" % entry["id"]
	if not _should_write(path):
		return
	var fish := FishData.new()
	fish.id = StringName(entry["id"])
	fish.name_fil = entry["fil"]
	fish.name_en = entry["en"]
	fish.description = entry["desc"]
	fish.rarity = entry["rarity"]
	fish.icon = load("res://assets/sprites/fish/fish_%s.png" % entry["id"])
	fish.weight_kg = entry["weight"]
	fish.length_cm = entry["length"]
	fish.base_price = entry["price"]
	fish.preferred_baits.assign(entry["baits"])
	fish.habitats.assign(entry["habitats"])
	fish.active_hours = entry["hours"]
	fish.difficulty = entry["difficulty"]
	fish.behavior = entry["behavior"]
	fish.min_legal_length_cm = entry["min_length"]
	fish.protected = entry.get("protected", false)
	_save(fish, path)


func _make_bait(entry: Dictionary) -> void:
	var path: String = "res://data/items/%s.tres" % entry["id"]
	if not _should_write(path):
		return
	var bait := BaitData.new()
	bait.id = StringName(entry["id"])
	bait.display_name = entry["name"]
	bait.description = entry["desc"]
	bait.category = ItemData.Category.BAIT
	bait.icon = load("res://assets/sprites/items/%s.png" % entry["id"])
	bait.max_stack = 99
	bait.base_price = entry["price"]
	bait.bait_tag = entry["tag"]
	bait.attraction = entry["attraction"]
	_save(bait, path)


func _make_rod(entry: Dictionary) -> void:
	var path: String = "res://data/rods/%s.tres" % entry["id"]
	if not _should_write(path):
		return
	var rod := RodData.new()
	rod.id = StringName(entry["id"])
	rod.display_name = entry["name"]
	rod.description = entry["desc"]
	rod.category = ItemData.Category.ROD
	rod.icon = load("res://assets/sprites/items/%s.png" % entry["id"])
	rod.max_stack = 1
	rod.base_price = entry["price"]
	rod.tier = entry["tier"]
	rod.cast_distance = entry["cast"]
	rod.catch_zone = entry["zone"]
	rod.reel_power = entry["power"]
	rod.max_weight_kg = entry["max_weight"]
	_save(rod, path)
